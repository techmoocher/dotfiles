#!/usr/bin/env python3

import json
import math
import os
import subprocess
import sys
import tempfile
import time
from html import escape
from pathlib import Path


SUPPLY = Path("/sys/class/power_supply")
UPOWER = ("org.freedesktop.UPower", "/org/freedesktop/UPower")
DEVICE = "org.freedesktop.UPower.Device"
BUSES = (
    ("org.freedesktop.UPower.PowerProfiles", "/org/freedesktop/UPower/PowerProfiles"),
    ("net.hadess.PowerProfiles", "/net/hadess/PowerProfiles"),
)
SIGNAL = 9
CACHE_DIR = Path(os.environ.get("XDG_CACHE_HOME") or Path.home() / ".cache") / "waybar"
STATE_FILE = CACHE_DIR / "power-profile-last"
METADATA_FILE = CACHE_DIR / "battery-metadata.json"
METADATA_TTL = 300
METADATA_RETRY = 30
METADATA_VERSION = 2
EXTREMES = ("performance", "power-saver")

ORDER = [ "power-saver", "balanced", "performance" ]
NAMES = {
    "performance": "Performance",
    "balanced": "Balanced",
    "power-saver": "Power Saver"
}
LEAF = "\U000F032A"
ROCKET = "\U000F14DE"
BALANCED = "\U000F05D1"
PROFILE_ICONS = {
    "performance": ROCKET,
    "balanced": BALANCED,
    "power-saver": LEAF
}
CHARGING = " "
PLUGGED = "\U000F0084 "
LEVELS = [
    "\U000F0083 ", "\U000F007B ", "\U000F007C ", "\U000F007D ", "\U000F007E ",
    "\U000F007F ", "\U000F0080 ", "\U000F0081 ", "\U000F0082 ", "\U000F0079 "
]
WARNING = 30
CRITICAL = 15

ACCENT = "#FFB6C1"
COLORS = { "warning": "#F6C177", "critical": "#E95678" }
LABEL_WIDTH = 13
SEPARATOR_MIN = 28

UPOWER_STATES = {
    1: "charging", 2: "discharging", 3: "discharging",
    4: "full", 5: "not-charging", 6: "discharging"
}
HEADINGS = {
    "charging": "Charging", "discharging": "Discharging", "full": "Fully charged",
    "not-charging": "Not charging", "plugged": "Plugged in", "unknown": "Battery"
}
SYSFS_RANK = {
    "Charging": 0,
    "Discharging": 1,
    "Not charging": 2,
    "Full": 3,
    "Unknown": 4
}


def busctl(*args, timeout=3):
    try:
        result = subprocess.run(
            ["busctl", "--system", "--json=short", *args],
            capture_output=True, text=True, timeout=timeout,
        )

        if result.returncode != 0:
            return None

        return json.loads(result.stdout)["data"]

    except (OSError, subprocess.SubprocessError, ValueError, KeyError, TypeError):
        return None


def properties(name, path, interface):
    data = busctl("call", name, path, "org.freedesktop.DBus.Properties", "GetAll", "s", interface)

    if not data or not isinstance(data[0], dict):
        return None

    return {key: value.get("data") for key, value in data[0].items() if isinstance(value, dict)}


def profiles():
    for name, path in BUSES:
        props = properties(name, path, name)

        if props and isinstance(props.get("ActiveProfile"), str):
            listed = [p.get("Profile", {}).get("data") for p in props.get("Profiles") or [] if isinstance(p, dict)]
            available = [p for p in ORDER if p in listed]

            if props.get("PerformanceDegraded") and props["ActiveProfile"] != "performance":
                available = [p for p in available if p != "performance"]

            return props["ActiveProfile"], available, (name, path)

    return None, [], None


def last_extreme():
    try:
        value = STATE_FILE.read_text(encoding="utf-8").strip()
    except (OSError, ValueError):
        return None

    return value if value in EXTREMES else None


def remember(active):
    if active not in EXTREMES or last_extreme() == active:
        return

    tmp = None
    try:
        STATE_FILE.parent.mkdir(parents=True, exist_ok=True)
        fd, tmp = tempfile.mkstemp(dir=STATE_FILE.parent, prefix=".power-profile-", suffix=".tmp")
        with os.fdopen(fd, "w", encoding="utf-8") as handle:
            handle.write(active + "\n")
        os.replace(tmp, STATE_FILE)

    except OSError:
        if tmp:
            try:
                os.unlink(tmp)
            except OSError:
                pass


def next_profile(active, available, last=None):
    if not available:
        return None

    extremes = [p for p in EXTREMES if p in available]
    if active in extremes:
        if "balanced" in available:
            return "balanced"

        others = [p for p in extremes if p != active]
        return others[0] if others else None

    if active == "balanced":
        if not extremes:
            return None

        opposite = [p for p in extremes if p != last]
        return opposite[0] if last in extremes and opposite else extremes[0]

    return "balanced" if "balanced" in available else available[0]


def battery_nodes():
    try:
        nodes = sorted(SUPPLY.iterdir())
    except OSError:
        return []

    return [
        node for node in nodes
        if read(node / "type") == "Battery"
        and (read(node / "scope") or "").lower() != "device"
        and read_int(node / "present") != 0
    ]


def valid_number(value):
    return type(value) in (int, float) and math.isfinite(value) and value >= 0


def load_metadata(inventory):
    try:
        cached = json.loads(METADATA_FILE.read_text(encoding="utf-8"))
    except (OSError, ValueError):
        return None

    if not isinstance(cached, dict) or cached.get("version") != METADATA_VERSION:
        return None

    age = time.time() - cached["fetched"] if valid_number(cached.get("fetched")) else -1
    paths, cycles, complete = cached.get("paths"), cached.get("cycles"), cached.get("complete")
    if (
        type(complete) is not bool
        or not 0 <= age < (METADATA_TTL if complete else METADATA_RETRY)
        or cached.get("inventory") != inventory
        or not isinstance(paths, list) or not all(isinstance(path, str) for path in paths)
        or not valid_number(cached.get("full")) or not valid_number(cached.get("design"))
        or type(cycles) is not int or cycles < -1
    ):
        return None

    return cached


def save_metadata(metadata):
    tmp = None
    try:
        METADATA_FILE.parent.mkdir(parents=True, exist_ok=True)
        fd, tmp = tempfile.mkstemp(dir=METADATA_FILE.parent, prefix=".battery-metadata-", suffix=".tmp")
        with os.fdopen(fd, "w", encoding="utf-8") as handle:
            json.dump(metadata, handle)
        os.replace(tmp, METADATA_FILE)

    except OSError:
        if tmp:
            try:
                os.unlink(tmp)
            except OSError:
                pass


def query_metadata(inventory):
    listed = busctl("call", *UPOWER, "org.freedesktop.UPower", "EnumerateDevices")
    paths, batteries, failed = [], [], False
    for path in (listed[0] if listed else []):
        if "/battery_" in path:
            props = properties(UPOWER[0], path, DEVICE)
            failed = failed or props is None
            if props and props.get("Type") == 2 and props.get("PowerSupply") and props.get("IsPresent"):
                paths.append(path)
                batteries.append(props)

    main = max(batteries, key=lambda b: float(b.get("EnergyFullDesign") or 0), default={})
    metadata = {
        "version": METADATA_VERSION,
        "fetched": time.time(),
        "complete": not failed and (bool(paths) or not inventory),
        "inventory": inventory,
        "paths": paths,
        "full": sum(float(b.get("EnergyFull") or 0) for b in batteries),
        "design": sum(float(b.get("EnergyFullDesign") or 0) for b in batteries),
        "cycles": cycles if type(cycles := main.get("ChargeCycles")) is int and cycles >= 0 else -1,
    }

    if listed is not None:
        save_metadata(metadata)

    return metadata


def battery_metadata():
    inventory = [node.name for node in battery_nodes()]
    return load_metadata(inventory) or query_metadata(inventory)


def upower_battery():
    display = properties(UPOWER[0], f"{UPOWER[1]}/devices/DisplayDevice", DEVICE)

    if not display or not display.get("IsPresent") or display.get("Type") != 2:
        return None

    metadata = battery_metadata()

    percent = min(100, math.floor(float(display.get("Percentage") or 0) + 0.5))
    state = UPOWER_STATES.get(display.get("State"), "unknown")
    if state == "charging" and percent >= 100:
        state = "full"

    return {
        "percent": percent,
        "state": state,
        "rate": float(display.get("EnergyRate") or 0),
        "time": int(display.get("TimeToFull" if state == "charging" else "TimeToEmpty") or 0),
        "full": metadata["full"],
        "design": metadata["design"],
        "cycles": metadata["cycles"],
    }


def read(path):
    try:
        return path.read_text(encoding="utf-8").strip()
    except (OSError, ValueError):
        return None

def read_int(path):
    try:
        return int(read(path))
    except (TypeError, ValueError):
        return None

def sysfs_battery():
    batteries, adapter = [], None
    try:
        nodes = sorted(SUPPLY.iterdir())
    except OSError:
        return None

    for node in nodes:
        kind = read(node / "type")
        if kind == "Battery" and (read(node / "scope") or "").lower() != "device" and read_int(node / "present") != 0:
            batteries.append(node)
        elif kind == "Mains" and adapter is None:
            adapter = node

    if not batteries:
        return None

    percent = None
    for now, full in (("energy_now", "energy_full"), ("charge_now", "charge_full")):
        values = [(read_int(b / now), read_int(b / full)) for b in batteries]
        if all(n is not None and f for n, f in values):
            percent = sum(n for n, _ in values) * 100 / sum(f for _, f in values)
            break

    if percent is None:
        levels = [lvl for lvl in (read_int(b / "capacity") for b in batteries) if lvl is not None]
        if not levels:
            return None
        percent = sum(levels) / len(levels)

    percent = min(100, math.floor(percent + 0.5))
    status = min((read(b / "status") or "Unknown" for b in batteries), key=lambda s: SYSFS_RANK.get(s, 4))
    online = adapter is not None and read_int(adapter / "online") == 1
    if status == "Charging":
        state = "full" if percent >= 100 else "charging"
    elif status == "Full":
        state = "full"
    elif status in ("Discharging", "Not charging") and online:
        state = "plugged"
    elif status == "Discharging":
        state = "discharging"
    elif status == "Not charging":
        state = "not-charging"
    else:
        state = "plugged" if online else "unknown"

    return {
        "percent": percent,
        "state": state,
        "rate": 0, "time": 0,
        "full": 0, "design": 0, "cycles": -1
    }


def format_time(seconds):
    hours, minutes = divmod(seconds // 60, 60)
    return f"{hours} hrs, {minutes:02d} mins"

def rows_block(rows):
    lines = [f"{label:<{LABEL_WIDTH}}{value}" for label, value in rows]
    rule = "─" * max(SEPARATOR_MIN, *(len(line) for line in lines))

    return "<tt>" + "\n".join([rule, *(escape(line, quote=False) for line in lines), rule]) + "</tt>"

def footer(target):
    return f"\n<i><span fgalpha='60%'>Click to switch to {NAMES.get(target, escape(target))}</span></i>" if target else ""

def profile_name(active):
    return NAMES.get(active, escape(active, quote=False)) if active else "Unavailable"

def render():
    active, available, _ = profiles()
    remember(active)
    target = next_profile(active, available, last_extreme())
    battery = upower_battery() or sysfs_battery()
    classes = [active or "no-profile"]

    if battery is None:
        if active is None:
            return {"text": "", "class": ["no-profile", "standalone"]}

        heading = f"<b><span foreground='{ACCENT}'>Power profile</span></b>"
        tooltip = heading + "\n" + rows_block([("Profile", profile_name(active))]) + footer(target)
        icon = PROFILE_ICONS.get(active, BALANCED)
        return {"text": icon, "tooltip": tooltip, "class": [*classes, "standalone"]}

    percent, state = battery["percent"], battery["state"]
    if active == "power-saver":
        icon = LEAF + " "
    elif active == "performance":
        icon = ROCKET + " "
    elif state == "charging":
        icon = CHARGING
    elif state in ("plugged", "not-charging"):
        icon = PLUGGED
    else:
        icon = LEVELS[min(percent // 10, len(LEVELS) - 1)]

    level = None
    if state == "discharging" and percent <= CRITICAL:
        level = "critical"
    elif state == "discharging" and percent <= WARNING:
        level = "warning"
    if level:
        classes.append(level)
        icon = f"<span foreground='{COLORS[level]}'>{icon}</span>"

    classes.append(state)

    rows = [ ("Status", f"{percent}% ({profile_name(active)})") ]
    if state in ("charging", "discharging"):
        charging = state == "charging"
        if battery["rate"] > 0:
            rows.append(("Charge rate" if charging else "Power draw", f"{battery['rate']:.1f} W"))
        if battery["time"] >= 60:
            rows.append(("Full in" if charging else "Time left", format_time(battery["time"])))

    if battery["design"] > 0 and battery["full"] > 0:
        health = math.floor(battery["full"] * 1000 / battery["design"]) / 10
        value = f"{health:.1f}% ({battery['full']:.2f} / {battery['design']:.2f} Wh)"
        rows.append(("Health", value))
    if battery["cycles"] >= 0:
        rows.append(("Cycle count", f"{battery['cycles']} cycles"))

    badge = PROFILE_ICONS.get(active)
    status = f"{badge}  {HEADINGS[state]}" if badge else HEADINGS[state]
    heading = f"<span foreground='{ACCENT}'><b>{status}</b></span>"
    tooltip = heading + "\n" + rows_block(rows) + footer(target)

    return {"text": f"{icon} {percent}%", "tooltip": tooltip, "class": classes}


def set_profile(bus, target):
    name, path = bus
    try:
        return subprocess.run(
            ["busctl", "--system", "set-property", name, path, name, "ActiveProfile", "s", target],
            capture_output=True, timeout=5,
        ).returncode == 0
    except (OSError, subprocess.SubprocessError):
        return False


def notify(message):
    try:
        subprocess.run(["notify-send", "-u", "normal", "Power profile", message], check=False, timeout=5)
    except (OSError, subprocess.SubprocessError):
        pass


def toggle():
    active, available, bus = profiles()
    remember(active)
    target = next_profile(active, available, last_extreme())
    if bus and target and target != active:
        name = NAMES.get(target, target)
        if set_profile(bus, target):
            deadline = time.monotonic() + 5
            while (current := profiles()[0]) != target and time.monotonic() < deadline:
                time.sleep(0.1)
            if current == target:
                remember(target)
            else:
                notify(f"Switch to {name} was not confirmed")
        else:
            notify(f"Failed to switch to {name}")
    try:
        subprocess.run(["pkill", f"-RTMIN+{SIGNAL}", "-x", "waybar"], check=False)
    except OSError:
        pass


def main():
    if sys.argv[1:] == ["toggle"]:
        toggle()
        return
    try:
        output = render()
    except Exception:
        output = {"text": "", "class": ["no-profile", "standalone"]}
    sys.stdout.write(json.dumps(output, ensure_ascii=False) + "\n")
    sys.stdout.flush()


if __name__ == "__main__":
    main()

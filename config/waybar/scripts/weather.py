#!/usr/bin/env python3

import json
import math
import os
import sys
import tempfile
import time
import urllib.parse
import urllib.request
from html import escape
from pathlib import Path


BASE_URL = "https://wttr.in/"
TIMEOUT = 5
FRESH_FOR = 1500
SEPARATOR_MIN = 28
LABEL_WIDTH = 15

HOME = Path.home()
CACHE_FILE = Path(os.environ.get("XDG_CACHE_HOME") or HOME / ".cache") / "waybar" / "weather.json"
REFRESH_FILE = CACHE_FILE.parent / "weather-refresh"
LOCATION_FILE = Path(os.environ.get("XDG_CONFIG_HOME") or HOME / ".config") / "waybar-weather" / "location"

ICONS = {
    "󰖙": {113},
    "󰖕": {116},
    "󰖐": {119, 122},
    "󰖑": {143, 248, 260},
    "󰖗": {176, 263, 266, 293, 296, 353},
    "󰖖": {299, 302, 305, 308, 356, 359},
    "󰙿": {179, 182, 185, 281, 284, 311, 314, 317, 350, 362, 365, 374, 377},
    "󰖘": {323, 326, 329, 332, 368},
    "󰼶": {227, 230, 335, 338, 371},
    "󰖓": {200, 392, 395},
    "󰙾": {386, 389},
}
ICON_BY_CODE = {code: icon for icon, codes in ICONS.items() for code in codes}
ICON_DEFAULT = "󰖐"
ICON_UNAVAILABLE = "󰼯"

US_STATES = {
    "Alabama": "AL", "Alaska": "AK", "Arizona": "AZ", "Arkansas": "AR", "California": "CA",
    "Colorado": "CO", "Connecticut": "CT", "Delaware": "DE", "District of Columbia": "DC",
    "Florida": "FL", "Georgia": "GA", "Hawaii": "HI", "Idaho": "ID", "Illinois": "IL",
    "Indiana": "IN", "Iowa": "IA", "Kansas": "KS", "Kentucky": "KY", "Louisiana": "LA",
    "Maine": "ME", "Maryland": "MD", "Massachusetts": "MA", "Michigan": "MI", "Minnesota": "MN",
    "Mississippi": "MS", "Missouri": "MO", "Montana": "MT", "Nebraska": "NE", "Nevada": "NV",
    "New Hampshire": "NH", "New Jersey": "NJ", "New Mexico": "NM", "New York": "NY",
    "North Carolina": "NC", "North Dakota": "ND", "Ohio": "OH", "Oklahoma": "OK", "Oregon": "OR",
    "Pennsylvania": "PA", "Rhode Island": "RI", "South Carolina": "SC", "South Dakota": "SD",
    "Tennessee": "TN", "Texas": "TX", "Utah": "UT", "Vermont": "VT", "Virginia": "VA",
    "Washington": "WA", "West Virginia": "WV", "Wisconsin": "WI", "Wyoming": "WY",
}


def read_override():
    try:
        text = LOCATION_FILE.read_text(encoding="utf-8")
    except (OSError, ValueError):
        return None
    location = next((line.strip() for line in text.splitlines() if line.strip()), "")
    if not location or len(location) > 100 or not location.isprintable():
        return None
    return location


def cache_key(override):
    return {"mode": "override", "location": override} if override else {"mode": "auto"}


def fetch(override):
    path = urllib.parse.quote(override, safe="") if override else ""
    request = urllib.request.Request(
        f"{BASE_URL}{path}?format=j2",
        headers={"User-Agent": "curl/8 (waybar-weather)", "Accept": "application/json"},
    )
    with urllib.request.urlopen(request, timeout=TIMEOUT) as response:
        if response.status != 200:
            raise ValueError("unexpected status")
        return json.loads(response.read().decode("utf-8"))


def place_name(area):
    name = area["areaName"][0]["value"].strip()
    region = area.get("region", [{}])[0].get("value", "").strip()
    country = area.get("country", [{}])[0].get("value", "").strip()
    if country in ("United States of America", "United States") and region in US_STATES:
        suffix = US_STATES[region]
    else:
        suffix = country or region
    return f"{name}, {suffix}" if suffix and suffix != name else name


def parse(payload):
    current = payload["current_condition"][0]
    reading = {
        "code": int(current["weatherCode"]),
        "condition": current["weatherDesc"][0]["value"].strip(),
        "temp_c": int(current["temp_C"]),
        "feels_c": int(current["FeelsLikeC"]),
        "humidity": int(current["humidity"]),
        "wind_dir": current["winddir16Point"].strip(),
        "wind_kmh": int(current["windspeedKmph"]),
        "pressure": int(current["pressure"]),
        "visibility": int(current["visibility"]),
    }
    try:
        reading["place"] = place_name(payload["nearest_area"][0])
    except (KeyError, IndexError, TypeError, AttributeError):
        reading["place"] = ""
    if not reading["condition"]:
        raise ValueError("empty condition")
    return reading


def load_cache(key):
    try:
        cached = json.loads(CACHE_FILE.read_text(encoding="utf-8"))
    except (OSError, ValueError):
        return None
    if (
        isinstance(cached, dict)
        and cached.get("key") == key
        and isinstance(cached.get("reading"), dict)
        and isinstance(cached.get("fetched"), (int, float))
    ):
        return cached
    return None


def save_cache(key, reading, fetched):
    tmp = None
    try:
        CACHE_FILE.parent.mkdir(parents=True, exist_ok=True)
        fd, tmp = tempfile.mkstemp(dir=CACHE_FILE.parent, prefix=".weather-", suffix=".tmp")
        with os.fdopen(fd, "w", encoding="utf-8") as handle:
            json.dump({"key": key, "fetched": fetched, "reading": reading}, handle)
        os.replace(tmp, CACHE_FILE)
    except OSError:
        if tmp:
            try:
                os.unlink(tmp)
            except OSError:
                pass


def fahrenheit(celsius):
    return math.floor(celsius * 9 / 5 + 32 + 0.5)


def signed(value):
    return f"{value:+d}" if value else "0"


def temps(celsius):
    return f"{celsius}°C / {fahrenheit(celsius)}°F"


def location_line(override):
    return f"Location: {escape(override, quote=False)} (manual)" if override else "Location: Automatic"


def render(reading, fetched, override, stale):
    rows = [
        ("Temperature", temps(reading["temp_c"])),
        ("Feels like", temps(reading["feels_c"])),
        ("Humidity", f"{reading['humidity']}%"),
        ("Wind", f"{reading['wind_dir']} {reading['wind_kmh']} km/h".strip()),
        ("Pressure", f"{reading['pressure']} hPa"),
        ("Visibility", f"{reading['visibility']} km"),
    ]
    lines = [f"{label:<{LABEL_WIDTH}}{value}" for label, value in rows]
    rule = "─" * max(SEPARATOR_MIN, *(len(line) for line in lines))
    updated = "Updated at " + time.strftime("%I:%M %p", time.localtime(fetched)).lstrip("0")
    if stale:
        updated = f"<i><span foreground='#817C9C'>{updated} (stale)</span></i>"
    else:
        updated = f"<i><span fgalpha='60%'>{updated}</span></i>"
    location = location_line(override)

    tooltip = []
    if reading.get("place"):
        tooltip.append(f"<span foreground='#FFB6C1'><b>{escape(reading['place'], quote=False)}</b></span>")
    tooltip.append(escape(reading["condition"], quote=False))
    tooltip.append("<tt>" + "\n".join([rule, *(escape(line, quote=False) for line in lines), rule]) + "</tt>")
    tooltip.append(location)
    tooltip.append(updated)

    icon = ICON_BY_CODE.get(reading["code"], ICON_DEFAULT)
    return {
        "text": f"{icon}  {signed(reading['temp_c'])}°C",
        "tooltip": "\n".join(tooltip),
        "class": "stale" if stale else "fresh",
        "alt": "stale" if stale else "fresh",
    }


def unavailable(override):
    location = location_line(override)
    return {
        "text": f"{ICON_UNAVAILABLE}  N/A",
        "tooltip": "<span foreground='#817C9C'><b>Weather unavailable</b></span>\n"
                   f"Could not reach wttr.in\n{location}",
        "class": "unavailable",
        "alt": "unavailable",
    }


def refresh_requested():
    try:
        REFRESH_FILE.unlink()
    except OSError:
        return False
    return True


def fresh_output(key, override):
    cached = load_cache(key)
    if not cached or not 0 <= time.time() - cached["fetched"] < FRESH_FOR:
        return None
    try:
        return render(cached["reading"], cached["fetched"], override, stale=False)
    except Exception:
        return None


def main():
    override = read_override()
    key = cache_key(override)
    output = None if refresh_requested() else fresh_output(key, override)
    if output:
        sys.stdout.write(json.dumps(output, ensure_ascii=False) + "\n")
        sys.stdout.flush()
        return
    try:
        reading = parse(fetch(override))
        fetched = time.time()
        save_cache(key, reading, fetched)
        output = render(reading, fetched, override, stale=False)
    except Exception:
        cached = load_cache(key)
        try:
            output = render(cached["reading"], cached["fetched"], override, stale=True)
        except Exception:
            output = unavailable(override)
    sys.stdout.write(json.dumps(output, ensure_ascii=False) + "\n")
    sys.stdout.flush()


if __name__ == "__main__":
    main()

###### OPTIONS ######

# History
HISTFILE=$HOME/.zsh_history
HISTSIZE=5000
SAVEHIST=5000
HISTORY_IGNORE="(la|ls|cd|pwd|exit|clear|whoami|nvim|yazi)"

setopt HIST_IGNORE_SPACE
setopt HIST_IGNORE_DUPS
setopt HIST_IGNORE_ALL_DUPS
setopt HIST_FIND_NO_DUPS
setopt HIST_REDUCE_BLANKS
setopt HIST_VERIFY
setopt SHARE_HISTORY
setopt APPEND_HISTORY
setopt INC_APPEND_HISTORY

# Completion menu
zstyle ':completion:*' menu select
zstyle ':completion::complete:*' gain-privileges 1

zstyle ':completion:*:default' list-colors \
  'no=0;38;2;233;225;228' \
  'fi=0;38;2;233;225;228' \
  'di=0;38;2;143;174;235' \
  'ln=0;38;2;234;160;188' \
  'ex=0;38;2;134;217;161' \
  'or=0;38;2;255;92;124' \
  'mi=0;38;2;255;92;124' \
  'ma=0;1;38;2;255;183;207;48;2;75;45;62'

zstyle ':completion:*' verbose yes
zstyle ':completion:*' group-name 'matches'
zstyle ':completion:*:descriptions' format ''
zstyle ':completion:*:messages' format '%F{#928292}%d%f'
zstyle ':completion:*:warnings' format '%F{#FF5C7C}No matches for: %d%f'
zstyle ':completion:*' select-prompt '%F{#EAA0BC}Selection %m of %M%f  %F{#928292}(%p)%f'

zstyle ':fast-highlight:*' default         fg=white
zstyle ':fast-highlight:*' command         fg=cyan
zstyle ':fast-highlight:*' builtin         fg=blue
zstyle ':fast-highlight:*' string          fg=yellow
zstyle ':fast-highlight:*' variable        fg=green
zstyle ':fast-highlight:*' path            fg=yellow
zstyle ':fast-highlight:*' comment         fg=brightblack
zstyle ':fast-highlight:*' unknown-token   fg=red,bold

ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE='fg=#5c5c5c'

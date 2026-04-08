# ===========================================================
# gobbledygook / webstorm-tab-history.zsh
#
# Per-tab terminal history isolation for WebStorm + zsh.
#
# Source this file from ~/.zshrc — do NOT copy-paste inline.
# Managed by: https://github.com/<you>/gobbledygook
# ===========================================================

# --- Directories ---
_TAB_HIST_DIR="${HOME}/.zsh_tab_histories"
_SESSION_HIST_DIR="${HOME}/.zsh_session_histories"
[[ -d "$_TAB_HIST_DIR" ]] || mkdir -p "$_TAB_HIST_DIR"
[[ -d "$_SESSION_HIST_DIR" ]] || mkdir -p "$_SESSION_HIST_DIR"

# --- History settings ---
HISTSIZE=50000
SAVEHIST=50000
_GLOBAL_HISTFILE="${HOME}/.zsh_history"

# CRITICAL: no sharing between shells
unsetopt SHARE_HISTORY

setopt APPEND_HISTORY
setopt EXTENDED_HISTORY
setopt HIST_IGNORE_DUPS
setopt HIST_REDUCE_BLANKS
setopt HIST_IGNORE_SPACE
setopt HIST_FIND_NO_DUPS
setopt HIST_SAVE_NO_DUPS

# ===========================================================
# AUTOMATIC PER-SESSION ISOLATION
#
# Each WebStorm tab gets TERM_SESSION_ID (unique UUID).
# We use fc -p to push a BRAND NEW history context with its
# own file. This completely isolates this tab's history.
# The in-memory history starts EMPTY (no global leakage).
# ===========================================================
_CURRENT_TAB_NAME=""

if [[ -n "$TERM_SESSION_ID" ]]; then
  _SESSION_HISTFILE="${_SESSION_HIST_DIR}/${TERM_SESSION_ID}"
  [[ -f "$_SESSION_HISTFILE" ]] || touch "$_SESSION_HISTFILE"

  # fc -p pushes a completely fresh history context.
  # Only contents of _SESSION_HISTFILE are loaded.
  # Nothing from ~/.zsh_history leaks in.
  fc -p "$_SESSION_HISTFILE" $HISTSIZE $SAVEHIST
fi

# ===========================================================
# DUAL-WRITE HOOK: also append commands to global history
# ===========================================================
autoload -Uz add-zsh-hook

_LAST_HIST_NUM=""
_dual_write_history() {
  # Get the last history number to detect new commands
  local hist_num
  hist_num=$(fc -l -1 2>/dev/null | awk '{print $1}')
  [[ -n "$hist_num" ]] || return
  [[ "$hist_num" == "$_LAST_HIST_NUM" ]] && return
  _LAST_HIST_NUM="$hist_num"

  local last_cmd
  last_cmd="${$(fc -ln -1 2>/dev/null)##[[:space:]]}"
  [[ -n "$last_cmd" ]] || return

  # Write to global history as backup
  local ts="${EPOCHSECONDS:-$(date +%s)}"
  print -r -- ": ${ts}:0;${last_cmd}" >> "$_GLOBAL_HISTFILE" 2>/dev/null
}
add-zsh-hook precmd _dual_write_history

# ===========================================================
# `tab <name>` — switch to named persistent history
#
# Type once per tab. History survives WebStorm restarts.
# After typing `tab dev`, ONLY dev's history appears on Up/Down.
# ===========================================================
tab() {
  local name="$1"

  if [[ -z "$name" ]]; then
    if [[ -n "$_CURRENT_TAB_NAME" ]]; then
      echo "Current tab: $_CURRENT_TAB_NAME  (HISTFILE=$HISTFILE)"
    else
      echo "No named tab. Session: $HISTFILE"
      echo "Usage: tab <name>"
    fi
    return
  fi

  # Sanitize
  name="${name//[^a-zA-Z0-9_-]/}"
  if [[ -z "$name" ]]; then
    echo "Invalid tab name."
    return 1
  fi

  local tab_file="${_TAB_HIST_DIR}/${name}"
  [[ -f "$tab_file" ]] || touch "$tab_file"

  _CURRENT_TAB_NAME="$name"

  # fc -p pushes a FRESH history context loaded ONLY from tab_file.
  # This completely replaces what's in memory.
  # Nothing from the session file or global file leaks in.
  fc -p "$tab_file" $HISTSIZE $SAVEHIST

  local cmd_count
  cmd_count=$(grep -c '^:' "$tab_file" 2>/dev/null || echo 0)
  echo "✓ Tab: ${name}  (${cmd_count} commands)"
  echo "  History: ${tab_file}"
}

# ===========================================================
# `tabs` — list saved named histories
# ===========================================================
tabs() {
  echo "Named tab histories:"
  local f nm cnt marker found=0
  for f in "${_TAB_HIST_DIR}"/*; do
    [[ -f "$f" ]] || continue
    nm="${f##*/}"
    cnt=$(grep -c '^:' "$f" 2>/dev/null || echo 0)
    marker=""
    [[ "$nm" == "$_CURRENT_TAB_NAME" ]] && marker=" ← active"
    echo "  ${nm}  (${cnt} commands)${marker}"
    found=1
  done
  [[ $found -eq 0 ]] && echo "  (none)"
}

# ===========================================================
# `histall [pattern]` — search global history
# ===========================================================
histall() {
  if [[ -n "$1" ]]; then
    grep -a -- "$1" "$_GLOBAL_HISTFILE" 2>/dev/null | sed 's/^: [0-9]*:[0-9]*;//' | tail -30
  else
    tail -30 "$_GLOBAL_HISTFILE" | sed 's/^: [0-9]*:[0-9]*;//'
  fi
}

# ===========================================================
# CLEANUP: remove session files older than 7 days
# ===========================================================
find "$_SESSION_HIST_DIR" -type f -mtime +7 -delete 2>/dev/null &!

# ===========================================================
# ARROW KEYS — prefix-based history search
# ===========================================================
autoload -Uz up-line-or-beginning-search down-line-or-beginning-search
zle -N up-line-or-beginning-search
zle -N down-line-or-beginning-search
bindkey '\e[A'  up-line-or-beginning-search
bindkey '\e[B'  down-line-or-beginning-search
bindkey '\eOA'  up-line-or-beginning-search
bindkey '\eOB'  down-line-or-beginning-search


#!/usr/bin/env zsh
# ===========================================================
# gobbledygook install.sh
#
# Sets up dev helpers managed by this repo.
# Currently installs:
#   - Per-tab terminal history for WebStorm + zsh
#
# Safe to re-run — idempotent.
# ===========================================================
set -euo pipefail

SCRIPT_DIR="${0:A:h}"
ZSHRC="${HOME}/.zshrc"
SOURCE_LINE="source \"${SCRIPT_DIR}/zsh/webstorm-tab-history.zsh\""
MARKER="# gobbledygook: per-tab history"
FULL_LINE="${SOURCE_LINE}  ${MARKER}"

# --- Colors ---
green=$'\e[32m'
yellow=$'\e[33m'
red=$'\e[31m'
bold=$'\e[1m'
reset=$'\e[0m'

echo ""
echo "${bold}gobbledygook installer${reset}"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# --- 1. Verify the zsh module file exists ---
if [[ ! -f "${SCRIPT_DIR}/zsh/webstorm-tab-history.zsh" ]]; then
  echo "${red}ERROR: zsh/webstorm-tab-history.zsh not found relative to install.sh${reset}"
  echo "Make sure you're running this from the gobbledygook repo."
  exit 1
fi

# --- 2. Create history directories ---
mkdir -p "${HOME}/.zsh_tab_histories"
mkdir -p "${HOME}/.zsh_session_histories"
echo "${green}✓${reset} History directories exist"

# --- 3. Backup ~/.zshrc ---
BACKUP="${ZSHRC}.bak.$(date +%Y%m%d_%H%M%S)"
if [[ -f "$ZSHRC" ]]; then
  cp "$ZSHRC" "$BACKUP"
  echo "${green}✓${reset} Backed up ~/.zshrc → ${BACKUP}"
else
  touch "$ZSHRC"
  echo "${yellow}!${reset} No existing ~/.zshrc — created empty one"
fi

# --- 4. Remove old inline history block if present ---
if grep -q 'PER-TAB HISTORY FOR WEBSTORM' "$ZSHRC" 2>/dev/null; then
  echo "${yellow}!${reset} Found old inline history block — removing it..."

  # Remove everything from the first marker comment to end of file,
  # since the history block was always the last thing in .zshrc.
  # We match the start marker and delete from there to EOF.
  sed -i '' '/^# ==*$/,/^# ==*/{
    /PER-TAB HISTORY FOR WEBSTORM/{
      # Found the block — delete from 2 lines before (the === line) to EOF
    }
  }' "$ZSHRC" 2>/dev/null || true

  # More reliable approach: find the line number and truncate
  local start_line
  start_line=$(grep -n 'PER-TAB HISTORY FOR WEBSTORM' "$ZSHRC" | head -1 | cut -d: -f1)
  if [[ -n "$start_line" ]]; then
    # The === border is 1 line before the comment
    local block_start=$(( start_line - 1 ))
    if (( block_start < 1 )); then block_start=1; fi
    # Keep only lines before the block
    head -n $(( block_start - 1 )) "$ZSHRC" > "${ZSHRC}.tmp"
    mv "${ZSHRC}.tmp" "$ZSHRC"
    echo "${green}✓${reset} Removed old inline history block"
  fi
fi

# --- 5. Add source line (idempotent) ---
if grep -qF "gobbledygook: per-tab history" "$ZSHRC" 2>/dev/null; then
  echo "${green}✓${reset} Source line already present — skipping"
else
  # Ensure there's a blank line before our addition
  echo "" >> "$ZSHRC"
  echo "$FULL_LINE" >> "$ZSHRC"
  echo "${green}✓${reset} Added source line to ~/.zshrc"
fi

# --- Done ---
echo ""
echo "${bold}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
echo "${green}${bold}Done!${reset}"
echo ""
echo "Your ~/.zshrc now sources the history module from this repo:"
echo "  ${SCRIPT_DIR}/zsh/webstorm-tab-history.zsh"
echo ""
echo "${bold}Usage:${reset}"
echo "  tab dev      — name a terminal tab (history persists across restarts)"
echo "  tab mongo    — name another tab"
echo "  tabs         — list all named tab histories"
echo "  histall      — search global history"
echo ""
echo "${yellow}Restart your terminal tabs or run:  source ~/.zshrc${reset}"
echo ""


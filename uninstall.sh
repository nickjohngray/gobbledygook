#!/usr/bin/env zsh
# ===========================================================
# gobbledygook uninstall.sh
#
# Removes the gobbledygook source line from ~/.zshrc.
# Does NOT delete history directories (your data is yours).
# ===========================================================
set -euo pipefail

ZSHRC="${HOME}/.zshrc"

green=$'\e[32m'
yellow=$'\e[33m'
bold=$'\e[1m'
reset=$'\e[0m'

echo ""
echo "${bold}gobbledygook uninstaller${reset}"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

if [[ ! -f "$ZSHRC" ]]; then
  echo "No ~/.zshrc found. Nothing to do."
  exit 0
fi

if grep -qF "gobbledygook: per-tab history" "$ZSHRC" 2>/dev/null; then
  # Backup first
  cp "$ZSHRC" "${ZSHRC}.bak.$(date +%Y%m%d_%H%M%S)"

  # Remove the source line
  grep -vF "gobbledygook: per-tab history" "$ZSHRC" > "${ZSHRC}.tmp"
  mv "${ZSHRC}.tmp" "$ZSHRC"
  echo "${green}✓${reset} Removed gobbledygook source line from ~/.zshrc"
else
  echo "${yellow}!${reset} No gobbledygook source line found in ~/.zshrc — already clean"
fi

echo ""
echo "Your tab history files are still at:"
echo "  ~/.zsh_tab_histories/"
echo "  ~/.zsh_session_histories/"
echo ""
echo "Delete them manually if you want:"
echo "  rm -rf ~/.zsh_tab_histories ~/.zsh_session_histories"
echo ""
echo "${yellow}Restart your terminal tabs or run:  source ~/.zshrc${reset}"
echo ""


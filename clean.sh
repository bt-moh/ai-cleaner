#!/usr/bin/env bash
set -uo pipefail

# name: "detection|remove_command|data_dirs"
declare -A AGENTS=(
  [claude-code]="which claude|rm -f ~/.local/bin/claude && rm -rf ~/.local/share/claude|~/.claude|~/.claude.json|~/.cache/claude-cli-nodejs"
  [codex]="which codex|rm -f ~/.local/bin/codex && rm -rf ~/.local/share/codex|~/.codex"
  [gemini-cli]="which gemini|rm -f ~/.local/bin/gemini && rm -rf ~/.local/share/gemini-cli|~/.gemini"
  [copilot]="which copilot|rm -f ~/.local/bin/copilot && rm -rf ~/.local/share/copilot|~/.copilot"
  [opencode]="which opencode|npm uninstall -g opencode-ai 2>/dev/null; rm -f ~/.local/bin/opencode|~/.opencode|~/.config/opencode"
  [aider]="which aider|pip uninstall -y aider-chat 2>/dev/null; rm -f ~/.local/bin/aider|~/.aider"
)

echo "=== Scanning for AI coding agents ==="
found=()
for name in "${!AGENTS[@]}"; do
  IFS='|' read -ra parts <<< "${AGENTS[$name]}"
  detect="${parts[0]}"
  # Primary: is the binary on PATH?
  if command -v "$name" &>/dev/null || eval "$detect" &>/dev/null; then
    found+=("$name")
    echo "  [binary] $name → $(command -v "$name" 2>/dev/null || eval "$detect" 2>/dev/null)"
    continue
  fi
  # Secondary: config/data dirs exist (installed but not on PATH)
  for d in "${parts[@]:3}"; do
    [[ -e "$HOME/${d#\~}" ]] && {
      found+=("$name")
      echo "  [data] $name → ${d}"
      break
    }
  done
done

[[ ${#found[@]} -eq 0 ]] && { echo "Nothing found."; exit 0; }

echo ""
printf "  %-15s\n" "${found[@]}"
echo ""
read -rp "Remove all listed? [y/N] " confirm
[[ "$confirm" =~ ^[yY] ]] || exit 0

for name in "${found[@]}"; do
  IFS='|' read -ra parts <<< "${AGENTS[$name]}"
  echo "→ Removing $name..."
  eval "${parts[1]}" 2>/dev/null
  for d in "${parts[@]:3}"; do
    path="$HOME/${d#\~}"
    [[ -e "$path" ]] && rm -rf "$path" && echo "  removed $path"
  done
done

# Shell profiles: remove PATH additions & aliases
for profile in ~/.bashrc ~/.zshrc ~/.profile ~/.bash_profile; do
  [[ -f "$profile" ]] && sed -i.bak '/\.local\/bin.*claude\|claude.*\.local\/bin\|alias claude\|alias codex/d' "$profile" 2>/dev/null && mv -f "$profile.bak" "$profile"
done

# Git: remove any hooks/aliases agents may have planted
git config --global --unset-all alias.claude 2>/dev/null
git config --global --unset-all alias.codex 2>/dev/null
[[ -d ~/.claude ]] && rm -rf ~/.claude  # catch-all

echo ""
echo "=== Verify ==="
if command -v claude codex gemini copilot opencode aider 2>/dev/null | grep -q .; then
  echo "STILL PRESENT:"
  command -v claude codex gemini copilot opencode aider 2>/dev/null
else
  echo "All clear."
fi   

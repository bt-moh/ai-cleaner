#!/usr/bin/env bash
set -euo pipefail

declare -A AGENTS=(
  [claude-code]="@anthropic-ai/claude-code|~/.claude|~/.claude.json|~/.local/share/claude-code"
  [codex]="@openai/codex|~/.codex|~/.local/share/codex|~/.local/bin/codex"
  [gemini-cli]="@google/gemini-cli|~/.gemini|~/.local/share/gemini-cli"
  [copilot]="@github/copilot|~/.copilot|~/.local/share/copilot"
  [opencode]="opencode-ai|~/.opencode|~/.config/opencode"
  [aider]="aider-chat|~/.aider"
)

echo "=== Scanning for AI coding agents ==="
found=()
for name in "${!AGENTS[@]}"; do
  IFS='|' read -ra parts <<< "${AGENTS[$name]}"
  pkg="${parts[0]}"
  # Check npm
  if npm list -g "$pkg" --depth=0 2>/dev/null | grep -q "$pkg"; then
    found+=("$name"); echo "  [npm] $name ($pkg)"
  fi
  # Check pip
  if pip show "${pkg//-/_}" 2>/dev/null | grep -q "^Name"; then
    found+=("$name"); echo "  [pip] $name ($pkg)"
  fi
  # Check config dirs
  for d in "${parts[@]:1}"; do
    [[ -e "$HOME/${d#\~}" || -e "${d/#\~/$HOME}" ]] && {
      [[ " ${found[*]:-} " != *" $name "* ]] && found+=("$name")
      echo "  [data] $name → $d"
    }
  done
done

[[ ${#found[@]} -eq 0 ]] && { echo "Nothing found."; exit 0; }

echo ""
echo "Found: ${found[*]}"
read -rp "Remove ALL? [y/N] " confirm
[[ "$confirm" =~ ^[yY] ]] || exit 0

for name in "${found[@]}"; do
  IFS='|' read -ra parts <<< "${AGENTS[$name]}"
  echo "→ Uninstalling $name..."
  npm uninstall -g "${parts[0]}" 2>/dev/null || true
  pip uninstall -y "${parts[0]//-/_}" 2>/dev/null || true
  for d in "${parts[@]:1}"; do
    path="${d/#\~/$HOME}"
    rm -rf "$path" && echo "  removed $path"
  done
done

# Clean shell profiles & gitconfig
for profile in ~/.bashrc ~/.zshrc ~/.profile ~/.bash_profile; do
  [[ -f "$profile" ]] && sed -i.bak '/claude\|codex\|gemini\|copilot\|opencode/d' "$profile" && mv -f "$profile.bak" "$profile"
done
git config --global --unset-all alias.claude 2>/dev/null || true
git config --global --unset-all core.hooksPath 2>/dev/null || true

# Shared agent dir
rm -rf ~/.agents

echo ""
echo "=== Verify ==="
which claude codex gemini copilot opencode aider 2>/dev/null && echo "STILL PRESENT" || echo "All clear."   

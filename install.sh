#!/bin/bash
#
# Installer for update-ios-dev-apps (for people not using Homebrew).
#
#   From a clone:     ./install.sh
#   Without a clone:  curl -fsSL https://raw.githubusercontent.com/amirabdullahi1/update-ios-dev-apps/main/install.sh | bash
#
# Copies the tool to ~/.local/share/update-ios-dev-apps, links the command into
# ~/.local/bin, adds ~/.local/bin to your PATH if needed, then runs
# `update-ios-dev-apps setup`.
#
# Options (with curl, pass them as:  … | bash -s -- --no-setup):
#   --no-setup        install only; run `update-ios-dev-apps setup` yourself later
#   --no-modify-path  don't touch your shell startup file
#   --uninstall       remove everything this installer and setup added

set -e
REPO="amirabdullahi1/update-ios-dev-apps"
BRANCH="main"
NAME="update-ios-dev-apps"
DEST="$HOME/.local/share/$NAME"
BIN_DIR="$HOME/.local/bin"
PATH_MARKER="# Added by the $NAME installer"

# --------------------------------------------------------- PATH handling ---
# The startup file of the user's login shell ($SHELL, not the shell running this
# script, which is bash when piped from curl).
shell_rc_file() {
  case "$(basename "${SHELL:-/bin/zsh}")" in
    zsh)  echo "${ZDOTDIR:-$HOME}/.zshrc" ;;
    bash) echo "$HOME/.bash_profile" ;;
    fish) echo "$HOME/.config/fish/conf.d/$NAME.fish" ;;
    *)    echo "" ;;
  esac
}

tilde() { echo "${1/#$HOME/~}"; }

add_to_path() {
  local rc; rc="$(shell_rc_file)"
  if [ -z "$rc" ]; then
    echo "Note: add $BIN_DIR to your PATH to use the '$NAME' command."
    return
  fi
  if [ -f "$rc" ] && grep -q '\.local/bin' "$rc"; then
    echo "✓ ~/.local/bin is already in $(tilde "$rc")"
    return
  fi
  mkdir -p "$(dirname "$rc")"
  case "$rc" in
    *.fish) printf '%s\nfish_add_path "%s"\n' "$PATH_MARKER" "$BIN_DIR" > "$rc" ;;
    *)      printf '\n%s\nexport PATH="$HOME/.local/bin:$PATH"\n' "$PATH_MARKER" >> "$rc" ;;
  esac
  echo "✓ Added ~/.local/bin to your PATH in $(tilde "$rc")"
  echo "  Open a new Terminal window (or run: source $(tilde "$rc")) to use the '$NAME' command."
}

remove_from_path() {
  local rc; rc="$(shell_rc_file)"
  [ -n "$rc" ] && [ -f "$rc" ] && grep -qF "$PATH_MARKER" "$rc" || return 0
  case "$rc" in
    *.fish) rm -f "$rc" ;;
    *)  # Drop our marker line, the line after it, and the blank line we added before it.
        awk -v m="$PATH_MARKER" '
          { lines[NR] = $0 }
          END {
            for (i = 1; i <= NR; i++) {
              if (lines[i] == m) { skip[i] = 1; skip[i+1] = 1; if (i > 1 && lines[i-1] == "") skip[i-1] = 1 }
            }
            for (i = 1; i <= NR; i++) if (!skip[i]) print lines[i]
          }' "$rc" > "$rc.tmp.$$" && cat "$rc.tmp.$$" > "$rc" && rm -f "$rc.tmp.$$" ;;
  esac
  echo "✓ Removed the PATH line from $(tilde "$rc")"
}

# --------------------------------------------------------------- options ---
run_setup=1; modify_path=1
for arg in "$@"; do
  case "$arg" in
    --no-setup) run_setup=0 ;;
    --no-modify-path) modify_path=0 ;;
    --uninstall)
      if [ -x "$BIN_DIR/$NAME" ]; then "$BIN_DIR/$NAME" uninstall --purge || true; fi
      rm -rf "$DEST" "$BIN_DIR/$NAME"
      echo "✓ Removed $DEST and $BIN_DIR/$NAME"
      remove_from_path
      exit 0 ;;
    *) echo "usage: install.sh [--no-setup] [--no-modify-path] | --uninstall" >&2; exit 2 ;;
  esac
done

[ "$(uname)" = "Darwin" ] || { echo "update-ios-dev-apps only runs on macOS." >&2; exit 1; }

# ---------------------------------------------------------------- install ---
# Use the files next to this script if we're in a clone, otherwise download them.
src=""
here="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")" 2>/dev/null && pwd || true)"
if [ -n "$here" ] && [ -f "$here/bin/$NAME" ] && [ -d "$here/share/$NAME" ]; then
  src="$here"
else
  tmp="$(mktemp -d)"
  trap 'rm -rf "$tmp"' EXIT
  echo "Downloading $REPO ($BRANCH)…"
  curl -fsSL "https://github.com/$REPO/archive/refs/heads/$BRANCH.tar.gz" | tar -xz -C "$tmp"
  src="$(find "$tmp" -mindepth 1 -maxdepth 1 -type d | head -1)"
fi

rm -rf "$DEST"
mkdir -p "$DEST/bin" "$DEST/share" "$BIN_DIR"
cp "$src/bin/$NAME" "$DEST/bin/"
cp -R "$src/share/$NAME" "$DEST/share/"
chmod +x "$DEST/bin/$NAME"
ln -sf "$DEST/bin/$NAME" "$BIN_DIR/$NAME"
echo "✓ Installed $("$DEST/bin/$NAME" version) to $DEST"
echo "✓ Linked $BIN_DIR/$NAME"

case ":$PATH:" in
  *":$BIN_DIR:"*) ;;
  *) if [ $modify_path -eq 1 ]; then
       add_to_path
     else
       echo "Note: $BIN_DIR is not on your PATH. Add it with:"
       echo "  echo 'export PATH=\"\$HOME/.local/bin:\$PATH\"' >> ~/.zshrc"
     fi
     export PATH="$BIN_DIR:$PATH" ;;
esac

if [ $run_setup -eq 1 ]; then
  echo
  "$BIN_DIR/$NAME" setup
fi

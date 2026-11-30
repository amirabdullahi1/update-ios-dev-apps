#!/bin/bash
#
# Installer for update-ios-dev-apps (for people not using Homebrew).
#
#   From a clone:     ./install.sh
#   Without a clone:  curl -fsSL https://raw.githubusercontent.com/amirabdullahi1/update-ios-dev-apps/main/install.sh | bash
#
# Copies the tool to ~/.local/share/update-ios-dev-apps, links the command into
# ~/.local/bin, then runs `update-ios-dev-apps setup` (skip that with --no-setup).
# Remove it again with:  ./install.sh --uninstall

set -e
REPO="amirabdullahi1/update-ios-dev-apps"
BRANCH="main"
NAME="update-ios-dev-apps"
DEST="$HOME/.local/share/$NAME"
BIN_DIR="$HOME/.local/bin"

run_setup=1
case "${1:-}" in
  --no-setup) run_setup=0 ;;
  --uninstall)
    if [ -x "$BIN_DIR/$NAME" ]; then "$BIN_DIR/$NAME" uninstall --purge || true; fi
    rm -rf "$DEST" "$BIN_DIR/$NAME"
    echo "✓ Removed $DEST and $BIN_DIR/$NAME"
    exit 0 ;;
  "") ;;
  *) echo "usage: install.sh [--no-setup | --uninstall]" >&2; exit 2 ;;
esac

[ "$(uname)" = "Darwin" ] || { echo "update-ios-dev-apps only runs on macOS." >&2; exit 1; }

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
  *) echo
     echo "Note: $BIN_DIR is not on your PATH. Add it by running:"
     echo "  echo 'export PATH=\"\$HOME/.local/bin:\$PATH\"' >> ~/.zshrc && source ~/.zshrc"
     export PATH="$BIN_DIR:$PATH" ;;
esac

if [ $run_setup -eq 1 ]; then
  echo
  "$BIN_DIR/$NAME" setup
fi

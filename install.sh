#!/usr/bin/env bash
#
# Valhalla installer — stand on the shoulders of failed research.
#
#   curl -fsSL https://raw.githubusercontent.com/lezhang7/Autoresearch-Valhalla/main/install.sh | bash
#
# This clones Valhalla, puts the `valhalla` CLI on your PATH, and installs the
# Claude Code skill so any session can consult the experience base. It is
# idempotent — re-running updates an existing install.
#
# Env overrides:
#   VALHALLA_HOME   where to clone        (default: ~/.valhalla)
#   VALHALLA_REPO   git URL to clone from (default: the public repo)
#   VALHALLA_REF    branch/tag to track   (default: main)

set -euo pipefail

REPO="${VALHALLA_REPO:-https://github.com/lezhang7/Autoresearch-Valhalla.git}"
HOME_DIR="${VALHALLA_HOME:-$HOME/.valhalla}"
REF="${VALHALLA_REF:-main}"
BIN_DIR="$HOME/.local/bin"
SKILLS_DIR="$HOME/.claude/skills"

say()  { printf '\033[1m⚔  %s\033[0m\n' "$*"; }
info() { printf '   %s\n' "$*"; }
warn() { printf '\033[33m   ! %s\033[0m\n' "$*"; }
die()  { printf '\033[31m✗  %s\033[0m\n' "$*" >&2; exit 1; }

command -v git >/dev/null 2>&1 || die "git is required but not found on PATH."
command -v python3 >/dev/null 2>&1 || warn "python3 not found — the CLI needs Python 3.8+."

# 1. clone or update --------------------------------------------------------------
if [ -d "$HOME_DIR/.git" ]; then
  say "Updating Valhalla in $HOME_DIR"
  git -C "$HOME_DIR" pull --ff-only || warn "could not fast-forward; leaving as-is"
else
  if [ -e "$HOME_DIR" ] && [ -n "$(ls -A "$HOME_DIR" 2>/dev/null || true)" ]; then
    die "$HOME_DIR exists and is not a Valhalla checkout. Remove it or set VALHALLA_HOME."
  fi
  say "Cloning Valhalla into $HOME_DIR"
  git clone --depth 1 --branch "$REF" "$REPO" "$HOME_DIR" \
    || git clone --depth 1 "$REPO" "$HOME_DIR"
fi

chmod +x "$HOME_DIR/bin/valhalla" 2>/dev/null || true

# 2. put `valhalla` on PATH -------------------------------------------------------
mkdir -p "$BIN_DIR"
ln -sf "$HOME_DIR/bin/valhalla" "$BIN_DIR/valhalla"
say "Linked CLI → $BIN_DIR/valhalla"

ensure_on_path() {
  case ":$PATH:" in
    *":$BIN_DIR:"*) return 0 ;;
  esac
  local rc="" line='export PATH="$HOME/.local/bin:$PATH"'
  case "${SHELL##*/}" in
    zsh)  rc="$HOME/.zshrc" ;;
    bash) rc="$HOME/.bashrc" ;;
    *)    rc="$HOME/.profile" ;;
  esac
  if [ -n "$rc" ] && ! grep -qsF "$BIN_DIR" "$rc" 2>/dev/null; then
    {
      echo ""
      echo "# Added by Valhalla installer"
      echo "$line"
    } >> "$rc"
    warn "Added $BIN_DIR to PATH in $rc — open a new shell or: source $rc"
  else
    warn "Add $BIN_DIR to your PATH to use the \`valhalla\` command directly."
  fi
}
ensure_on_path

# 3. install the Claude Code skill (symlink so it stays fresh on update) ---------
mkdir -p "$SKILLS_DIR"
if [ -e "$SKILLS_DIR/valhalla" ] && [ ! -L "$SKILLS_DIR/valhalla" ]; then
  warn "$SKILLS_DIR/valhalla exists and is not a symlink; skipping skill install."
else
  ln -sfn "$HOME_DIR/skills/valhalla" "$SKILLS_DIR/valhalla"
  say "Installed Claude Code skill → $SKILLS_DIR/valhalla"
fi

# 4. done -------------------------------------------------------------------------
echo
say "Valhalla is ready."
info "Try it:        valhalla stats"
info "Search:        valhalla search \"learning rate warmup loss spike\""
info "Contribute:    valhalla add"
echo
info "In Claude Code, the skill now loads automatically during research tasks."
info "Prefer the native plugin instead? In Claude Code run:"
info "    /plugin marketplace add lezhang7/Autoresearch-Valhalla"
info "    /plugin install valhalla@valhalla"
echo
info "Don't walk a failed research path twice. ⚔"

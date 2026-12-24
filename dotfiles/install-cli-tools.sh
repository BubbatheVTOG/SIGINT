#!/bin/sh
# Install the modern CLI toolkit referenced by dotfiles/common/AGENTS.md and
# wired up (existence-guarded) in dotfiles/common/.zshrc.local.
#
# Idempotent: safe to re-run. Maps package names per distro:
#   Fedora (sigint) -> dnf       Arch (matt) -> pacman
set -eu

# intentional word splitting on the package lists
# shellcheck disable=SC2086
# NOTE: starship is not packaged in Fedora; it comes from the upstream
# installer into ~/.local/bin. procs was dropped from Fedora 45 (all arches),
# so --skip-unavailable below skips it instead of aborting the transaction.
FEDORA_PKGS="fd-find atuin git-delta tldr gh direnv just hyperfine duf procs fzf ripgrep bat eza zoxide btop ncdu jq asahi-audio"
# shellcheck disable=SC2086
ARCH_PKGS="fd atuin git-delta tldr github-cli direnv just hyperfine duf procs fzf ripgrep bat eza zoxide starship btop ncdu jq"

if command -v dnf >/dev/null 2>&1; then
    echo "==> Fedora: dnf install"
    # --skip-unavailable keeps release-to-release package drops (e.g. procs in
    # Fedora 45) from aborting the whole transaction. --skip-broken also covers
    # vendor-change conflicts such as eza (alternateved COPR vs Fedora).
    sudo dnf install -y --skip-unavailable --skip-broken $FEDORA_PKGS
elif command -v pacman >/dev/null 2>&1; then
    echo "==> Arch: pacman install (--needed skips up-to-date packages)"
    # --noconfirm matches `dnf -y` above; without it the script blocks on the
    # transaction prompt whenever it runs non-interactively.
    sudo pacman -S --needed --noconfirm $ARCH_PKGS
else
    echo "install-cli-tools.sh: no dnf or pacman found; add a mapping for this distro" >&2
    exit 1
fi

# hunk (hunk.dev) — terminal diff viewer for agent-authored changesets. Not in a
# package manager; the official script installs a checksum-verified standalone
# binary into ~/.hunk/bin and manages its own PATH entry in the shell rc.
if command -v hunk >/dev/null 2>&1 || [ -x "$HOME/.hunk/bin/hunk" ]; then
    echo "==> hunk: already installed, skipping"
else
    echo "==> hunk: install script (telemetry off)"
    # Download first: in `curl | sh` a failed download still exits 0.
    hunk_installer=$(mktemp)
    trap 'rm -f "$hunk_installer"' EXIT
    curl -fsSL -o "$hunk_installer" https://hunk.dev/install.sh
    DO_NOT_TRACK=1 sh "$hunk_installer"
fi

# Surface the bundled hunk-review skill to pi. Symlink (not a copy) so
# `hunk update` stays authoritative; refuse if a real dir is already there
# (two copies would conflict, same class of bug as the frozen agent-voice copy).
if [ -d "$HOME/.pi/agent/skills/hunk-review" ] && [ ! -L "$HOME/.pi/agent/skills/hunk-review" ]; then
    echo "==> hunk skill: real directory at ~/.pi/agent/skills/hunk-review; not touching" >&2
elif [ -d "$HOME/.hunk/skills/hunk-review" ]; then
    mkdir -p "$HOME/.pi/agent/skills"
    ln -sfn "$HOME/.hunk/skills/hunk-review" "$HOME/.pi/agent/skills/hunk-review"
    echo "==> hunk skill: linked ~/.hunk/skills/hunk-review into ~/.pi/agent/skills/"
fi

echo "==> done. Editor-side binaries (ctags, maven, gradle, tree-sitter, pynvim)"
echo "    live in Nvim-Config/install-editor-tools.sh; this script stays shell/CLI."
echo "    Shell init lives in dotfiles/common/.zshrc.local (guarded, so"
echo "    hosts missing a tool still boot clean). Restart the shell to pick up"
echo "    starship/zoxide/atuin/direnv/fzf/herdr integrations."

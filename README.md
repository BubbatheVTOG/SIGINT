# SIGINT Dotfiles

GNU stow manages these dotfiles for two Hyprland hosts: `sigint` (Asahi/Fedora
ARM laptop) and `matt` (Arch x86_64 desktop).

## Layout

```text
dotfiles/
├── common/    # Shared configs (stowed on both hosts). Only host-safe content:
│              #   identical files, or existence-guarded logic (see below).
├── sigint/         # Laptop-specific (Asahi, lid, battery, eDP-1)
├── matt/           # Desktop-specific (3 monitors, GPU passthrough, no laptop keys)
├── system-sigint/  # sigint system-wide configs. Copied to / as root (see Install).
└── system-matt/    # matt system-wide configs. Copied to / as root (see Install).
```

> **Why two system packages?** The greetd software differs by OS. Fedora Asahi
> runs the greeter as user `greetd`. Arch uses user `greeter`. Both start
> Hyprland via the `start-hyprland` wrapper. A single shared `system/` package would break one
> host.

### The common/ rule

These two hosts use different operating systems (Arch x86_64 vs Fedora Asahi
ARM). Each file in `common/` must be one of the following:

1. **Identical on both hosts**, or
2. **Guarded** — e.g. `[ -f "$HOME/.cargo/env" ] && . "$HOME/.cargo/env"`, or a
   `case "$(hostname)"` branch (see `toggle-theme.sh`).

Put host-specific paths, binaries, workarounds, and hardware quirks in the
host package (`matt/` or `sigint/`). Do not put them in `common/`. Example:
`OPENCODE_BIN_PATH` is a matt-only workaround. Set it conditionally in
`common/.zshrc.local` only when the binary exists.

## Install

1. Install the prerequisites: `git`, `git-lfs`, `stow`, `zsh`, `greetd`, tuigreet
   (`tuigreet` on Fedora, `greetd-tuigreet` on Arch), and the desktop packages
   the configs use (Hyprland, hypridle, hyprlock, hyprpaper, waybar, rofi,
   dunst, kitty).
2. Clone this repo to `~/git/SIGINT`. Clone `pi-config` to `~/git/pi-config`
   too: the opencode skills in `common/` are symlinks into it and dangle
   without it.
3. Move aside any files the distro already put in your home directory
   (`.bashrc`, `.bash_profile`, `.bash_logout`, `.zshrc`). Stow stops if they
   are real files.
4. Stow the home packages from `dotfiles/`:

```bash
cd ~/git/SIGINT/dotfiles
stow --no-folding -R -t ~ common sigint   # on sigint
stow --no-folding -R -t ~ common matt     # on matt
```

Always pass `--no-folding`. Without it, stow links a whole directory such as
`~/.pi` into this public repo, and apps then write credentials and state there.

### System files

Copy the system files as root-owned files. Do not stow them: root would then
run or trust files that your user can write. Repeat this after they change.

On **sigint**:

```bash
sudo install -D -o root -g root -m 0644 system-sigint/etc/greetd/config.toml /etc/greetd/config.toml
sudo install -D -o root -g root -m 0644 system-sigint/etc/systemd/system/kbd-backlight-daemon.service /etc/systemd/system/kbd-backlight-daemon.service
sudo install -D -o root -g root -m 0755 system-sigint/usr/local/bin/kbd-backlight-daemon.py /usr/local/bin/kbd-backlight-daemon.py
sudo restorecon -v /etc/greetd/config.toml /etc/systemd/system/kbd-backlight-daemon.service /usr/local/bin/kbd-backlight-daemon.py
sudo systemctl daemon-reload
sudo systemctl enable --now kbd-backlight-daemon.service
```

On **matt**:

```bash
sudo install -D -o root -g root -m 0644 system-matt/etc/greetd/config.toml /etc/greetd/config.toml
```

If an older setup stowed these files, `install` replaces the symlinks. Then run
`sudo systemctl enable greetd`.

## CLI Toolkit

`common/.zshrc.local` configures modern CLI tools (starship, zoxide, atuin, fzf,
eza, bat, fd, duf, procs, direnv, herdr completions). `common/AGENTS.md`
(stowed to `~/AGENTS.md`) tells agents to use them instead of GNU defaults.

Install everything on either host:

```bash
cd ~/git/SIGINT/dotfiles && ./install-cli-tools.sh
```

Package names differ per distro (`fd-find`/`fd`, `gh`/`github-cli`, …). The
script maps them. Every init line and alias in `.zshrc.local` uses an
existence guard. Thus, hosts that lack a tool still boot cleanly.

## Theme Toggle

`SUPER + SHIFT + R` cycles through the themes teal, red, green, yellow,
orange, purple, and white. Each theme applies to Hyprland, Waybar, Kitty,
Rofi, Tmux, and the Hyprpaper wallpaper.

Each theme has a wallpaper in `common/.config/hypr/wallpapers/` (`teal.jpg`,
`red.jpg`, `green.jpg`, `yellow.jpg`, `orange.jpg`, `purple.jpg`,
`white.jpg`). You can also use `teal_web.jpg` as an extra option there.

## Per-host reference

### sigint (Asahi MacBook Air)

- **Speaker safety (critical)**: The `asahi-audio` package (includes
  `speakersafetyd`) **must** be installed and running on all Apple Silicon
  (M-series) Mac hardware. Without it, the speaker amplifiers can be driven
  past safe thermal limits and cause **permanent physical damage** to the
  speakers. The daemon monitors voice-coil temperature and reduces output
  before damage occurs. It also provides kernel-side interlocks that limit
  volume if the daemon is not running. Install it:
  `sudo dnf install asahi-audio` (included in `install-cli-tools.sh`).
  Verify it is active: `systemctl status speakersafetyd`.
- **Screen auto-dim**: `screen-dim.sh` and `screen-restore.sh`
  (`sigint/.local/bin/`) run from `hypridle.conf`. After 2.5 minutes of
  inactivity, the screen dims to 10% over 0.8 seconds. If the brightness is
  at or below 10%, the dim does not occur. On resume, the screen restores to
  its prior brightness instantly.
- **ALS auto-brightness**: the standalone daemon lives in
  `~/git/asahi-auto-brightness` (stowed wrapper in `sigint/.local/bin/`,
  user unit `auto-brightness.service` in `sigint/.config/systemd/user/`).
  It drives the backlight from the ambient light sensor and treats manual
  brightness changes as a preference rather than pausing.
  The backlight has one owner at a time: while `auto-brightness.service` is
  active, `screen-dim.sh` and `screen-restore.sh` hand idle dimming to the
  daemon (`auto-brightness dim` / `undim`); otherwise they dim it themselves.
  Switch with `systemctl --user enable --now auto-brightness.service` or
  `systemctl --user disable --now auto-brightness.service`. The daemon is
  installed from its own repo, so a fresh clone also needs
  `~/git/asahi-auto-brightness` present for the stowed wrapper to resolve,
  plus its udev rule (see that repo's README).
- **Keyboard backlight auto-dim**: `kbd-backlight-daemon.service`
  (`system-sigint/`) runs as a root systemd service. When you press a key,
  the keyboard backlight brightens to level 26. After 10 seconds of
  inactivity, the backlight dims to level 5 over 0.8 seconds. The daemon
  reads the keyboard evdev node and writes the sysfs brightness file
  directly. It has no external dependencies.
- **Lid and battery**: `hyprland.lua` binds the lid switch to `lid_handler.sh`. Closing the lid
  locks the session. Waybar shows the battery level; there is no low-battery
  notification.
- **Monitor**: The single display is `eDP-1`.
- **Greeter**: The user is `greetd`. `start-hyprland` (the Asahi GPU wrapper)
  starts Hyprland.
- **Memory**: 8 GiB zram (`/etc/systemd/zram-generator.conf`) is the primary
  swap tier, with the 8 GiB swapfile as fallback.

### matt (Arch desktop)

- **Monitors**: Three displays, matched by description and serial because
  the DP-N names change between boots. The two outer HP displays are rotated;
  the center LG is not. See `matt/.config/hypr/hyprland.lua`.
- **GPU passthrough**: A dedicated GPU passes through to a virtual machine.
- **Greeter**: The user is `greeter`. `start-hyprland` starts Hyprland.
- **OPENCODE_BIN_PATH**: This variable works around a Bun crash on the Ryzen
  5800X3D. Set it conditionally in `common/.zshrc.local` only when the binary
  exists.
- **No laptop hardware**: matt has no lid, no battery, and no keyboard
  backlight. The screen auto-dim and keyboard backlight scripts do not apply.

## Secrets

Secrets (API keys, tokens) are in `~/.config/secrets` (gitignored). The
shell sources this file. Configs reference the values via opencode's
`{env:VAR_NAME}` substitution. Required variables:

```bash
export HTB_TOKEN="..."      # HackTheBox MCP bearer token
export VLLM_API_KEY="..."   # vllm provider key
export JOSH_API_KEY="..."   # josh provider key
```

## Notes

- The opencode config is per-host (`matt/.config/opencode/`,
  `sigint/.config/opencode/`): `opencode.json` + `package.json`. `bun.lock`
  is gitignored (`bun install` regenerates it).
- `bun.lock`, `.zdirs`, `.zcompdump*`, `*.bak`, and `.config/secrets` are
  gitignored.
- After you pull changes, re-run the `stow` command for your host. This
  refreshes the symlinks.

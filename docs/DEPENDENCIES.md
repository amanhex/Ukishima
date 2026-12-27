# Dependencies

Package names are Arch's; install advice uses your distribution's package manager. Ukishima runs on **Hyprland** and **niri**.

## Required

Install these or the shell starts but breaks in places.

| Tool | Package | Used for |
| --- | --- | --- |
| `quickshell` | `quickshell` | the shell runtime itself — nothing starts without it |
| Hyprland: `hyprctl`; niri: `niri` | Hyprland: `hyprland`; niri: `niri` | IPC for the active compositor |
| `notify-send` | `libnotify` | desktop notifications for timers, events, recordings and night light |
| `jq` | `jq` | JSON parsing in the helper scripts, and for reading the manifest |
| `xdg-open` | `xdg-utils` | opening files and links, including the dependency report page |
| `upower` | `upower` | the UPower daemon behind battery status and charge reporting |
| `bluetoothctl` | `bluez-utils` | the bluetooth surface |
| `nmcli` | `networkmanager` | the wifi surface |
| `brightnessctl` | `brightnessctl` | internal laptop backlight control |
| `awww + awww-daemon` | `awww` | the wallpaper backend (client and daemon) |
| `curl + magick + python3 + ffmpeg` | `curl`, `imagemagick`, `python`, `ffmpeg` | wallpaper download, thumbnails, palette generation, video-wallpaper stills and Hacker News widget |
| `cava` | `cava` | the rest-pill audio visualiser |
| `cliphist + wl-paste` | `cliphist`, `wl-clipboard` | the clipboard history surface, and the copy after a screenshot or colour pick |
| `slurp` | `slurp` | the region/window picker for screen recording and the screenshot/colour tools |

## Optional

None of these are needed to run the shell. They add features, so install the
ones you actually want.

| Package | Adds |
| --- | --- |
| `hyprsunset` | the night light on Hyprland; niri night light is not implemented yet |
| `gpu-screen-recorder` | the screen-recording backend — recording cannot start without it |
| `mpvpaper` | animated / video wallpapers |
| `matugen` | the dynamic wallpaper palette and the terminal colour theme |
| `ddcutil` | monitor brightness via DDC (external display faders) |
| `kdialog` / `zenity` | the native folder picker for the record output directory and the screenshot folder |
| `power-profiles-daemon` | the power-profile picker on the battery hover — the row shows "Not installed" without it, and it isn't needed on desktops |
| `hyprlock` (Hyprland only) | optional external lock backend; the Quickshell lockscreen remains available without it |
| `swaylock` (niri only) | optional external niri lock backend; the Quickshell lockscreen remains available without it |
| `grim` | the screen capture behind the lock's capture backdrop and the utilities screenshot/colour tools — without it those report a failure |
| `qrencode` | the Wi-Fi share QR card — without it the card reports the missing dependency |
| `kitty` | live terminal palette reload via `kitty @ set-colors` (needs `allow_remote_control yes`, and `include ~/.cache/ukishima/kitty-colors` for persistence) |
| `ghostty` | live terminal palette reload over D-Bus |
| `fastfetch` | the recoloured system readout (needs `~/.config/fastfetch/config.jsonc.in`) |
| `pipewire` | the audio EQ — it runs a dedicated filter-chain instance; playback and the mixer work without it |
| `hypridle` | idle / DPMS lock integration alongside the built-in keep-awake (Hyprland) |
| `fprintd` | fingerprint unlock on the lockscreen — install `fprintd` (plus `fprintd-pam` / `libpam-fprintd` if your distro splits the PAM module), enroll with `fprintd-enroll`, verify with `fprintd-verify`, then enable the lock-screen toggle (see [Biometric unlock](../README.md#biometric-unlock)) |
| `gaze` (`gaze-bin` on Arch) | face unlock on the lockscreen — install from the Gundu Labs repos or `gaze-bin` from the AUR on Arch (without TPM 2.0 pass `--plaintext-templates` to the installer), enable `gazed.service`, enroll with `gaze add-face default` or `gaze setup`, check with `gaze test` and `gaze doctor`, then enable the lock-screen toggle (see [Biometric unlock](../README.md#biometric-unlock)) |

## Compositor notes

- **Hyprland** has the full feature set: special workspaces and the minimized
  tray, workspace rules, the keyboard-layout readout, global media shortcuts,
  the game-mode strip, and the night light.
- **niri** uses the generic Wayland protocol provider for workspaces and
  windows. Keyboard layout reads its initial state and live changes from niri's
  IPC event stream. Hyprland-only rows are hidden; night light and global media
  shortcuts are not implemented for niri.
- Lock settings offer Hyprlock and Quickshell on Hyprland, and swaylock and
  Quickshell on niri. The external lockers are optional; choosing an unavailable
  one warns and falls back to the Quickshell lock.
- The dependency checker filters compositor-specific entries for the detected
  session, so it does not ask niri users for Hyprland tools or vice versa.

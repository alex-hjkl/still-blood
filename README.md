# Still Blood

[![CI](https://github.com/alex-hjkl/still-blood/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/alex-hjkl/still-blood/actions/workflows/ci.yml)

A native, keyboard-first desktop music player and Navidrome client written in [Blood](https://blood-lang.org/).

Inspired by [Still](https://github.com/alex-hjkl/still) and [Yazi](https://yazi-rs.github.io/), Still Blood combines a fast local library index, three-column keyboard navigation, [blood-subsonic](https://github.com/alex-hjkl/blood-subsonic) for OpenSubsonic / Navidrome integration, [blood-mpv](https://github.com/alex-hjkl/blood-mpv) for gapless media playback, and Blood's native `ui` framework.

![Still Blood browsing the demo library](docs/screenshot.png)

**Supported platform:** macOS on Apple Silicon. Linux and Windows are untested.

## Features

- **Multi-column Yazi-style browsing**: Browse Artists, Albums, Songs, Folders, and Liked songs across parent, current, and preview columns. Albums under an artist are sorted oldest first; tracks under an album are sorted by disc and track number; track selections show metadata and cover art in the preview pane.
- **Instant local search**: Searches artists, albums, and songs across the entire indexed library as you type. Words can match the title and the artist in any order, such as `fenn blue hour`. Clearing the search restores your previous page and selection.
- **Gapless playback & queue controls**: Streams authenticated tracks via `libmpv` with next-track prefetching, shuffle without restarting the current track, seek/scrubbing, volume slider, and mute.
- **macOS Now Playing** shows the current title, artist, album, cover and timeline. Use Control Center, media keys or a headset to control playback while the app is in the background.
- **Favorites synchronization**: Like or unlike tracks from lists, folders, or the player bar with live Subsonic `star`/`unstar` sync.
- **Persistent sessions & Keychain storage**: Saves preferences (`settings.json`), per-account playback queue/position/navigation trail (`queue-<id>.json`), and optional login credentials in the macOS Keychain.
- **Themes & responsive layout**: Dark and light palettes synced with native window chrome, plus compact and expanded sidebar modes.
- **Demo mode**: Explore the full interface and playback controls offline with a generated 23-artist catalog (`--demo`).

## System playback controls

Start a track to activate [blood-media-controls](https://github.com/alex-hjkl/blood-media-controls).
Browsing, restoring a saved queue and simulated demo playback leave the system controls alone.
Pausing keeps the session available for resume. Stop, end of queue, playback failure,
sign-out and quit release it. macOS decides which player receives hardware commands
and which controls appear. If the system service is unavailable, the app keeps playing.

Play, pause, skip and previous follow the player bar. Skipping while paused stays
paused. Previous restarts the current track after three seconds. Seekable tracks support scrubbing and interval
skips. Shuffle and Like work where the system offers them. Like adds a favorite
and never removes one.

Track details and artwork may appear on the lock screen. Still Blood shares
display metadata and a re-encoded cover, with no server, file or stream URLs
from your library. The cover lives in a private temporary directory until the
cover changes or the session closes. A forced exit can leave a temporary image behind.

## Install

On an Apple Silicon Mac with [Homebrew](https://brew.sh), install `libmpv`:

```sh
brew install mpv
```

Then download the app from [Releases](https://github.com/alex-hjkl/still-blood/releases), unzip it and move `StillBlood.app` to Applications.

The app is not notarized, so macOS blocks the first launch. Open **System Settings → Privacy & Security** and choose **Open Anyway**.

## Build Prerequisites

- macOS on Apple Silicon with the Xcode Command Line Tools (`xcode-select --install`)
- [Blood 0.0.28](https://github.com/anomalyco/blood/releases/tag/v0.0.28)
- `libmpv` (`brew install mpv`) and Python 3 for the bundle build
- Network access on the first build. Blood downloads the packages and a checksummed AWS-LC archive, which is linked statically for library requests over HTTPS

The manifest and lockfile pin exact Git revisions of blood-media-controls 0.1.0, blood-mpv 0.4.2 and blood-subsonic 0.5.2. No sibling checkouts are required.

## Build and Run

```sh
git clone https://github.com/alex-hjkl/still-blood.git
cd still-blood
./scripts/build-macos.sh

# Try the demo library: no server needed, no sound
open build/StillBlood.app --args --demo

# Connect to a Navidrome server
open build/StillBlood.app
```

The script writes the app to `build/StillBlood.app` and the bare executable to `build/StillBlood`. The app is ad hoc signed, not notarized, and loads `libmpv` from Homebrew. Pass `--silent` instead of `--demo` to connect to a server without audio output.

On first launch (outside `--demo`), enter your Navidrome URL, username, and password. Enable **Remember connection in Keychain** to store credentials securely in the macOS Keychain, or use **Disconnect & forget** in the sidebar to clear saved credentials, the account’s session and its library cache.

## Development and diagnostics

Start with `just demo` for offline UI work or `just mock` for an isolated
Subsonic session. See the [development guide](docs/development.md) for
failure scenarios, local libraries, tests, architecture and releases.

Run `build/StillBlood --diagnostics` for build information, the player
version, aggregate cache size and saved queue count. No credentials, account
names or server URLs are read from Keychain. Use `--help` for launch modes.

## Keyboard Controls

Letter shortcuts and the previous/next keys also work at their usual physical positions on the Russian keyboard layout. While editing search or login fields, unmodified letters enter text.

| Shortcut | Action |
| --- | --- |
| `j` / `k`, `Up` / `Down` | Move selection down / up |
| `h` / `l`, `Backspace` / `Enter` | Go back / open or play |
| `Shift+Enter` | Play selected artist, album, folder, or song |
| `gg` / `G`, `Home` / `End` | Jump to first / last item |
| `Ctrl+D` / `Ctrl+U` | Half page down / up |
| `Ctrl+F` / `Ctrl+B`, `PageDown` / `PageUp` | Full page down / up |
| `/` or `Cmd+F` | Focus library search |
| `Enter` / `Esc` (in search) | Leave search field, keeping results |
| `Esc` | Close help, clear search, or go back |
| `Space` | Play / pause (or open selection when queue is empty) |
| `[` / `]` | Previous / next track (`[` restarts after 3 seconds) |
| `Left` / `Right`, `Shift+H` / `Shift+L` | Seek backward / forward 10 seconds |
| `-` / `+` (or `=`) | Decrease / increase volume by 5% |
| `m` | Toggle mute |
| `s` | Toggle shuffle |
| `f` / `Shift+F` | Toggle like for the current song (or selected song when idle) |
| `Cmd+1` – `Cmd+5` | Switch sections (Artists, Albums, Songs, Folders, Liked songs) |
| `Tab` / `Shift+Tab` | Cycle sections |
| `r` | Refresh library from Navidrome |
| `Cmd+B` | Toggle compact / expanded sidebar |
| `?` or `F1` | Toggle keyboard shortcuts help |
| `Cmd+Q` | Quit |

Clicking the now-playing track info in the player bar reveals the playing track in **Songs**. Dragging the timeline scrubs on release; dragging the volume bar adjusts gain continuously.

## Storage Locations

- **macOS preferences & queues**: `~/Library/Application Support/Still Blood/`
  - `settings.json` — theme, volume, shuffle, sidebar mode, window dimensions, last section
  - `library-v1-<hash>.jsonl` — local metadata for remembered connections, including server file paths and favorite status. It contains no audio, login credentials or stream URLs.
  - `queue-<hash>.json` — saved queue, shuffle order, playback position, and navigation trail per account
- **Credentials**: macOS Keychain (`service: "still-blood"`, `account: "credentials"`) via `ui.desktop.CredentialHost`
- **Diagnostic log**: `~/Library/Logs/StillBlood/still.log` (JSONL with 2 MB rotation via Blood's `pkg/log`; `~/.local/state/still-blood/still.log` on Linux)
- **Linux (untested)**: `~/.config/still-blood/`

On automatic sign-in, a worker rebuilds the browser from cached metadata while refreshing from Navidrome. Cached results may be stale until the refresh completes. Streaming still requires a server. Tracks with missing or relative paths remain in Songs without hiding valid folders.

StillBlood checks playback progress every 30 seconds and saves changed sessions. It also saves on normal exit. Files are replaced atomically with owner-only permissions on macOS. Demo mode leaves these files alone.

## License

[MIT](LICENSE). The app also contains AWS-LC under its [own license](assets/licenses/LICENSE.aws-lc).

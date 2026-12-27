# Still Blood

A native, keyboard-first desktop music player and Navidrome client written in [Blood](https://blood-lang.org/).

Inspired by [Still](https://github.com/alex-hjkl/still) and [Yazi](https://yazi-rs.github.io/), Still Blood combines a fast local library index, three-column keyboard navigation, [blood-subsonic](https://github.com/alex-hjkl/blood-subsonic) for OpenSubsonic / Navidrome integration, [blood-mpv](https://github.com/alex-hjkl/blood-mpv) for gapless media playback, and Blood's native `ui` framework.

**Primary target:** macOS on Apple Silicon. Platform-specific storage (macOS Keychain via `Security.framework`) is isolated behind a small FFI boundary so Linux and Windows backends can be added cleanly.

## Features

- **Multi-column Yazi-style browsing**: Browse Artists, Albums, Songs, Folders, and Liked songs across parent, current, and preview columns. Albums under an artist are sorted oldest first; tracks under an album are sorted by disc and track number; track selections show metadata and cover art in the preview pane.
- **Instant local search**: Searches artists, albums, and songs across the entire indexed library as you type, and restores your previous page and selection when cleared.
- **Gapless playback & queue controls**: Streams authenticated tracks via `libmpv` with next-track prefetching, shuffle without restarting the current track, seek/scrubbing, volume slider, and mute.
- **Favorites synchronization**: Like or unlike tracks from lists, folders, or the player bar with live Subsonic `star`/`unstar` sync.
- **Persistent sessions & Keychain storage**: Saves preferences (`settings.json`), per-account playback queue/position/navigation trail (`queue-<id>.json`), and optional login credentials in the macOS Keychain.
- **Themes & responsive layout**: Dark and light palettes synced with native window chrome, plus compact and expanded sidebar modes.
- **Demo mode**: Explore the full interface and playback controls offline with a generated 23-artist catalog (`--demo`).

## Prerequisites

- [Blood](https://blood-lang.org/) `0.0.25`
- `libmpv` (on macOS: `brew install mpv`)
- Xcode Command Line Tools on macOS

The manifest and lockfile pin exact Git revisions of blood-mpv 0.2.0 and blood-subsonic 0.3.0. No sibling checkouts are required.

## Build and Run

```sh
# Check, lint, and run tests
blood check
blood lint
blood test

# Build release binary
blood build --release -o build/StillBlood

# Or package a signed macOS .app bundle with the StillBlood icon
./scripts/build-macos.sh
open build/StillBlood.app

# Run against a Navidrome server
./build/StillBlood

# Run in offline demo mode (no server or audio output required)
./build/StillBlood --demo

# Run with null audio output (useful for testing against a server)
./build/StillBlood --silent
```

On first launch (outside `--demo`), enter your Navidrome URL, username, and password. Enable **Remember connection in Keychain** to store credentials securely in the macOS Keychain, or use **Disconnect & forget** in the sidebar to clear saved credentials, the account’s session and its library cache.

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
- **Linux fallback**: `~/.config/still-blood/`

On automatic sign-in, a worker rebuilds the browser from cached metadata while refreshing from Navidrome. Cached results may be stale until the refresh completes. Streaming still requires a server. Tracks with missing or relative paths remain in Songs without hiding valid folders.

StillBlood checks playback progress every 30 seconds and saves changed sessions. It also saves on normal exit. Files are replaced atomically with owner-only permissions on macOS. Demo mode leaves these files alone.

## Architecture

- [`src/main.blood`](src/main.blood) — Application entry point, background worker supervision, native window event loop, and `libmpv` lifecycle.
- [`src/library.blood`](src/library.blood) — Flat indexed library graph (`Artists`, `Albums`, `Songs`, `Folders`, `Liked songs`, `Search`), deterministic sorting, search, and demo catalog generator.
- [`src/state.blood`](src/state.blood) — Pure application state, selection/scroll window math, queue/shuffle management, and track liking.
- [`src/input.blood`](src/input.blood) — Keyboard shortcut bindings and message reducer (`on`).
- [`src/view.blood`](src/view.blood) & [`src/shell.blood`](src/shell.blood) — Declarative native UI using Blood's `ui` package (sidebar, 3-column browser, track details, cover art, header, login form, help overlay, and player bar).
- [`src/server.blood`](src/server.blood) — Separate workers for library scans, cover art and favorites. The song cursor requests 500 rows at a time and advances even when every row is filtered out. Late cover and favorite responses are scoped to their login session.
- [`src/runtime.blood`](src/runtime.blood) — Channel synchronization, debounced cover art cache with retries, and `libmpv` transport state machine.
- [`src/audio.blood`](src/audio.blood) — Gapless playback adapter over `blood-mpv` (per-entry offsets, native playlist identities and position events).
- [`src/session.blood`](src/session.blood) — Atomic JSON persistence for settings and per-account playback sessions.
- [`src/vault.blood`](src/vault.blood) — Secure credential storage via Blood's `ui.desktop.CredentialHost` (macOS Keychain).
- [`src/still_tests.blood`](src/still_tests.blood) — Unit and `libmpv` integration tests.
- [`tests/server.py`](tests/server.py) — Local loopback Subsonic fixture for end-to-end streaming, cover art, and favorite verification.

## Testing

Run the Blood test suite (includes library indexing, search, navigation, queue/shuffle, session serialization, and `libmpv` null-output playback tests):

```sh
blood check && blood lint && blood test
blood test --asan
blood test --ubsan
# Synthetic library indexing, ranked search and queue restore at 10k, 50k and 100k songs
blood bench --samples 3
```

To test end-to-end against the local loopback Subsonic server (serves generated silence and a test PNG cover):

```sh
python3 tests/server.py
# In another terminal, connect to http://127.0.0.1:14533 with any username/password:
./build/still --silent
```

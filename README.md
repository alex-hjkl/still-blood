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
- **Favorites synchronization**: Like or unlike tracks from lists, folders, or the player bar with live Subsonic `star`/`unstar` sync.
- **Persistent sessions & Keychain storage**: Saves preferences (`settings.json`), per-account playback queue/position/navigation trail (`queue-<id>.json`), and optional login credentials in the macOS Keychain.
- **Themes & responsive layout**: Dark and light palettes synced with native window chrome, plus compact and expanded sidebar modes.
- **Demo mode**: Explore the full interface and playback controls offline with a generated 23-artist catalog (`--demo`).

## Install

On an Apple Silicon Mac with [Homebrew](https://brew.sh), install `libmpv`:

```sh
brew install mpv
```

Then download the app from [Releases](https://github.com/alex-hjkl/still-blood/releases), unzip it and move `StillBlood.app` to Applications.

The app is not notarized, so macOS blocks the first launch. Open **System Settings → Privacy & Security** and choose **Open Anyway**.

## Build Prerequisites

- macOS on Apple Silicon with the Xcode Command Line Tools (`xcode-select --install`)
- [Blood 0.0.26](https://github.com/anomalyco/blood/releases/tag/v0.0.26)
- `libmpv`: `brew install mpv`

The manifest and lockfile pin exact Git revisions of blood-mpv 0.3.0 and blood-subsonic 0.4.0. No sibling checkouts are required.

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

## Development

Install [just](https://just.systems) and Python 3 for the development commands.
On macOS run `brew install just pkgconf` if needed. Run `just setup` with Blood
and libmpv installed. `just` lists the available commands.

| Command | What it does |
| --- | --- |
| `just dev` | Run the development build with normal account storage |
| `just demo` | Browse the synthetic library without a server |
| `just mock` | Start an ephemeral loopback server and connect using dummy credentials, memory Keychain and silent playback. Closing the app stops the server |
| `just check` | Run Blood type, ownership and lint checks |
| `just test --tag playback` | Select a test group. Other groups are unit, network and integration |
| `just test --failed` | Rerun failed Blood tests |
| `just bench` | Measure indexing, queue restore and search |
| `just ci` | Check pins, lint, test in both modes and build the app |

### Working on all three projects

Place `still-blood`, `blood-mpv` and `blood-subsonic` under the same parent.
Run `just test-local` or `just dev-local --demo`. Each invocation copies the app
and current library sources into a temporary Blood workspace. Its app uses
`.Path` dependencies, so saved edits work before committing. Rerun after edits.
Only the app tests run here. Run each library's own tests in its checkout.
The temporary workspace is removed on exit. Normal builds use the pinned commits.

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

## Architecture

- [`src/main.blood`](src/main.blood) — Application entry point, background worker supervision, native window event loop, and `libmpv` lifecycle.
- [`src/library.blood`](src/library.blood) — Flat indexed library graph (`Artists`, `Albums`, `Songs`, `Folders`, `Liked songs`, `Search`), deterministic sorting, search, and demo catalog generator.
- [`src/state.blood`](src/state.blood) — Pure application state, selection/scroll window math, queue/shuffle management, and track liking.
- [`src/input.blood`](src/input.blood) — Keyboard shortcut bindings and message reducer (`on`).
- [`src/view.blood`](src/view.blood) & [`src/shell.blood`](src/shell.blood) — Declarative native UI using Blood's `ui` package (sidebar, 3-column browser, track details, cover art, header, login form, help overlay, and player bar).
- [`src/server.blood`](src/server.blood) — Separate workers for library scans, cover art and favorites. The song cursor requests 500 rows at a time and advances even when every row is filtered out. Late cover and favorite responses are scoped to their login session. Quitting waits up to two seconds for a pending favorite and cancels everything else.
- [`src/runtime.blood`](src/runtime.blood) — Channel synchronization, debounced cover art cache with retries, and `libmpv` transport state machine.
- [`src/audio.blood`](src/audio.blood) — Gapless playback adapter over `blood-mpv` (per-entry offsets, native playlist identities and position events).
- [`src/session.blood`](src/session.blood) — Atomic JSON persistence for settings and per-account playback sessions.
- [`src/cache.blood`](src/cache.blood) — Local library metadata cache for remembered connections.
- [`src/vault.blood`](src/vault.blood) — Secure credential storage via Blood's `ui.desktop.CredentialHost` (macOS Keychain).
- Tests live in `src/*_tests.blood` beside each domain. Shared fixtures are in [helpers_tests.blood](src/helpers_tests.blood).
- [`src/bench_tests.blood`](src/bench_tests.blood) — Synthetic large-library benchmarks.
- [`tests/server.py`](tests/server.py) — Local loopback Subsonic fixture for end-to-end streaming, cover art, and favorite verification.

## Testing

Run the Blood test suite (includes library indexing, search, navigation, queue/shuffle, session serialization, and `libmpv` null-output playback tests):

```sh
blood pkg fetch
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
./build/StillBlood --silent
```

## Releasing

After publishing library changes, run `just update-libs` with GitHub CLI access.
It resolves the latest releases to commits, checks and tests a staging copy,
then updates package.blood, package.lock and README.md. Review and commit the diff.

Run `just release-check` for local verification. On a clean main branch,
`just release X.Y.Z` runs the checks and pushes main and the new tag together.
The tag workflow creates a draft. Try its downloaded app before publishing it.

## License

[MIT](LICENSE)

# Developing Still Blood

[Build prerequisites](../README.md#build-prerequisites) · [Code map](#architecture) · [Release](#releasing)

Install Python 3 and `just` (`brew install just pkgconf` on macOS). Run
`just setup` from the checkout. Only Still Blood is required for everyday work.
Run `just` for the command list.

## Choose a data source

| Command | Data and side effects |
| --- | --- |
| `just dev` | Normal credentials, saved sessions and audio |
| `just demo` | Built-in catalog, simulated playback, no account |
| `just demo 100000` | Exact track count from 1 to 100000, same generator as the benchmarks |
| `just mock` | Five tracks served in short pages, silent WAV playback, range requests, favorites and cover art |
| `just mock slow` | Delay each HTTP request by 600 ms |
| `just mock offline` | Close the loopback listener before connecting |
| `just mock errors` | Return HTTP 503 |
| `just mock large` | Serve 100000 songs in pages of 500 |

Mock sessions use a random loopback port, dummy credentials and a memory-only
credential store. They bypass saved sessions. Closing the app ends the server.
For a quick playback check, start a track, seek, toggle its heart and refresh.

## System media checks

Run `just media-smoke` on macOS to briefly use the native command and Now Playing
centers. This checks acquisition failure, retry timing, pause, seeking, stop and
reacquisition. Ordinary test runs leave the desktop session alone.

Run `just media-integration` to drive silent libmpv playback over loopback with
all sibling libraries. A test build of the macOS adapter puts commands in its
real inbox and checks Apple's Now Playing values for artwork, pause, seeking,
rapid skips, a stale seek, gapless advance and teardown. The wrapper lives in
`scripts/probe` and only enters a temporary workspace. It starts after macOS
routing, so physical keys and headsets still need the manual checks below.

Use `just mock` to exercise real libmpv playback with silent loopback audio.
Start the first song and compare its title, cover and progress with Control Center.
Hide the window, pause, scrub, resume and skip twice quickly. Seek near the end
and check that the next song starts at zero. Check the last song disables Next,
then let it finish and confirm the session clears. Repeat with an audible stream
for headset and hardware keys. Start a second player while Still Blood is paused
to check system routing. Silent apps may receive different treatment from macOS.

## Working with local libraries

| Command | Sources |
| --- | --- |
| `just local dev --demo` | All three direct siblings |
| `just local mpv --demo` | Only ../blood-mpv, pinned Subsonic |
| `just local subsonic --mock` | Only ../blood-subsonic, pinned mpv |
| `just local media-controls --mock` | Only ../blood-media-controls, with its pinned blood-bus |
| `just local test` | App tests against all three direct siblings |
| `just local test mpv --tag playback` | Playback tests against local mpv |

Each command takes a fresh snapshot of saved files and builds a temporary
Blood workspace with `.Path` dependencies. When the local media package supports
embedded artwork, `scripts/media` replaces the file-based adapter used with the
published pin. Rerun after edits. The original
manifests and locks stay intact. Run library tests in their own checkouts.

## Checks and upgrades

Use `just check` and `just test`. Filter with `--tag unit`, `--tag integration`,
`--tag playback` or `--tag network`. Rerun failures with `blood test --failed`.
`just ci` checks the pinned build in both test modes and signs a local bundle.
`just bench` measures indexing, queue restore and search at 10k, 50k and 100k.

`just upgrade-blood X.Y.Z` installs the requested compiler, then runs
`blood pkg update` and previews `blood rewrite` in a temporary copy. It leaves the global default, package and lock intact. Review
the migration notes, update the compiler pin and setup action together, run
`blood pkg update` and repeat the checks before committing. When the AWS-LC
archive changes, refresh `assets/licenses` from the `licenses` directory of the
downloaded archive in Blood's package cache.

## Architecture

- [`src/main.blood`](../src/main.blood) — Application entry point, background worker supervision, native window event loop, and `libmpv` lifecycle.
- TLS is chosen once in `main`: `tls.awslc` serves library requests, while tests use `tls.Disabled` so that an accidental HTTPS call fails. Streaming uses libmpv's own TLS.
- [`src/library.blood`](../src/library.blood) — Flat indexed library graph (`Artists`, `Albums`, `Songs`, `Folders`, `Liked songs`, `Search`), deterministic sorting, search, and demo catalog generator.
- [`src/state.blood`](../src/state.blood) — Pure application state, selection/scroll window math, queue/shuffle management, and track liking.
- [`src/input.blood`](../src/input.blood) — Keyboard shortcut bindings and message reducer (`on`).
- [`src/view.blood`](../src/view.blood) & [`src/shell.blood`](../src/shell.blood) — Declarative native UI using Blood's `ui` package (sidebar, 3-column browser, track details, cover art, header, login form, help overlay, and player bar).
- [`src/server.blood`](../src/server.blood) — Separate workers for library scans, cover art and favorites. The song cursor requests 500 rows at a time and advances even when every row is filtered out. Page requests are retried twice after brief failures. Late cover and favorite responses are scoped to their login session. Quitting waits up to two seconds for a pending favorite and cancels everything else.
- [`src/runtime.blood`](../src/runtime.blood) — Channel synchronization, debounced cover art cache with retries, and `libmpv` transport state machine.
- [`src/media.blood`](../src/media.blood) — Main-thread system session, timeline updates and command polling. Each replacement gets a fresh ID so the adapter can drop queued seeks for earlier tracks.
- [`src/media_adapter.blood`](../src/media_adapter.blood) — Temporary-file artwork and buffering for the pinned URL-only media package. Once a release with `artwork_bytes` is pinned, replace it and its test with the versions in `scripts/media` and drop the swap in `scripts/local.py`.
- [`src/audio.blood`](../src/audio.blood) — Gapless playback adapter over `blood-mpv` (per-entry offsets, native playlist identities and position events).
- [`src/session.blood`](../src/session.blood) — Atomic JSON persistence for settings and per-account playback sessions.
- [`src/cache.blood`](../src/cache.blood) — Local library metadata cache for remembered connections.
- [`src/vault.blood`](../src/vault.blood) — Secure credential storage via Blood's `ui.desktop.CredentialHost` (macOS Keychain).
- Tests live in `src/*_tests.blood` beside each domain. Shared fixtures are in [helpers_tests.blood](../src/helpers_tests.blood).
- [`src/bench_tests.blood`](../src/bench_tests.blood) — Synthetic large-library benchmarks.
- [`src/mock.blood`](../src/mock.blood) — Local loopback Subsonic fixture for end-to-end streaming, cover art, and favorite verification.

## Releasing

After publishing library changes, run `just update-libs` with GitHub CLI access.
It resolves the latest releases to commits, checks and tests a staging copy,
then updates package.blood, package.lock and README.md. Review and commit the diff.

Run `just release-check` to test and build without pushing. For a new release,
choose one command on a clean main branch. Both push main and the new tag
atomically. A Linux job detects the tag and skips the duplicate branch build.

- `just release X.Y.Z` lets GitHub Actions build and upload the tagged app.
- `just release-local X.Y.Z` requires an Apple Silicon Mac and an authenticated
  GitHub CLI. It runs the checks, builds the ad hoc signed app and verifies the
  extracted ZIP's signature, architecture and version before pushing. Its
  annotated tag tells Actions to skip the hosted build. The command uploads
  `build/StillBlood-vX.Y.Z-macos-arm64.zip` to a GitHub draft.

If the local upload fails after the push, keep the tag. Run
`gh release create vX.Y.Z build/StillBlood-vX.Y.Z-macos-arm64.zip --draft --verify-tag --generate-notes`
if no draft exists, or `gh release upload vX.Y.Z build/StillBlood-vX.Y.Z-macos-arm64.zip`
to attach the missing archive to an existing draft.

For either route, download the draft archive and try the app before publishing.
The target Mac needs libmpv as described in the README.

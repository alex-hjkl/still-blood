# Still Blood

Blood desktop app for macOS arm64. Use the compiler pinned in package.blood.
Run `just doctor`, `just check` and `just test`. For a narrow loop use
`just test --tag unit`, `just test --tag playback` or `blood test --failed`.
Run `just ci` for both test modes and the ad hoc signed app.

- Keep navigation and queue changes in state/input, UI rendering in view/shell,
  background requests in server, and native playback in audio/runtime.
- Keep secrets out of logs, errors and persisted session files. Exercise login
  with `just mock` or the in-memory credential host.
- Keep native resources scoped. Release uploaded images when evicted and close
  the player once. Exercise teardown and stale events after playback changes.
- Use `just local test` for working copies of sibling libraries. The ordinary
  build must pass with the committed Git pins. After publishing libraries use
  `just update-libs` and review the manifest, lock and README together.
- `just release-check` is local. `just release VERSION` pushes main and a tag.
  `just release-local VERSION` also pushes and uploads a locally built draft.
  Publish only when requested. Verify the downloaded bundle before publishing.

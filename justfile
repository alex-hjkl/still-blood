set positional-arguments
set shell := ["bash", "-eu", "-o", "pipefail", "-c"]

[private]
default:
    @just --list

# Fetch pinned packages. Blood installs a missing pinned compiler.
[group('tools')]
setup:
    BLOOD_TOOLCHAIN_AUTO=1 blood pkg fetch
    just doctor

[group('tools')]
doctor:
    blood version
    git --version
    python3 --version
    clang --version
    pkg-config --modversion mpv

# Check types, ownership and lint.
[group('verify')]
check:
    blood check
    blood lint

# Run Blood tests and forward filters.
[group('verify')]
test *args:
    blood test --timeout 30 "$@"

# Start the development build.
[group('run')]
dev *args:
    blood run --dev -- "$@"

# Browse the demo library or generate 1–100000 tracks.
[group('run')]
demo count="":
    if [[ -z "$1" ]]; then blood run --dev -- --demo; else blood run --dev -- --demo --songs "$1"; fi

# Run a loopback server and app. Modes include slow, large, offline and errors.
[group('run')]
mock mode="normal":
    blood run --dev -- --mock "$1"

# Run dev or test with sibling sources. Optionally select mpv or subsonic.
[group('run')]
local +args:
    python3 scripts/local.py "$@"

# Build the app bundle.
[group('run')]
build:
    ./scripts/build-macos.sh

[private]
dev-local *args:
    python3 scripts/local.py dev "$@"

[private]
test-local *args:
    python3 scripts/local.py test "$@"

[private]
app: build

# Measure performance.
[group('verify')]
bench *args:
    blood bench --samples 3 "$@"

[group('verify')]
test-all: test
    blood test --release --timeout 30

[group('verify')]
sanitize:
    blood test --asan
    blood test --ubsan

[group('tools')]
update-libs:
    python3 scripts/versions.py update

# Install a compiler and preview migration edits without applying them.
[group('tools')]
upgrade-blood target:
    #!/usr/bin/env bash
    set -euo pipefail
    [[ "$1" =~ ^[0-9]+[.][0-9]+[.][0-9]+$ ]]
    current=$(sed -n 's/.*toolchain: "\([^"]*\)".*/\1/p' package.blood)
    test -n "$current"
    blood toolchain install "$1"
    tmp=$(mktemp -d)
    trap 'rm -rf "$tmp"' EXIT
    cp -R package.blood package.lock src "$tmp/"
    cd "$tmp"
    export BLOOD_TOOLCHAIN="$1"
    blood pkg update
    blood rewrite --from "$current" --to "$1"

[private]
versions:
    @grep -Fq "setup-blood@v$(sed -n 's/.*toolchain: "\([^"]*\)".*/\1/p' package.blood)" .github/workflows/ci.yml
    python3 scripts/versions.py check

# Run the main CI checks locally.
[group('verify')]
ci: versions check test-all build

# Verify a release locally without pushing.
[group('release')]
release-check: ci sanitize

# Push a clean main commit and a version tag. CI builds the draft.
[confirm]
[group('release')]
release version: release-check
    #!/usr/bin/env bash
    set -euo pipefail
    [[ "$1" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]
    [[ "$(git branch --show-current)" == main && -z "$(git status --porcelain)" ]] || {
        echo "Release requires a clean main branch" >&2
        exit 1
    }
    tag="v$1"
    if git show-ref --verify --quiet "refs/tags/$tag" || [[ -n "$(git ls-remote origin "refs/tags/$tag")" ]]; then
        echo "Tag $tag already exists" >&2
        exit 1
    fi
    git push --atomic origin HEAD:refs/heads/main "HEAD:refs/tags/$tag"
    git fetch origin "refs/tags/$tag:refs/tags/$tag"

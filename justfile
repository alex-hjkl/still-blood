set positional-arguments
set shell := ["bash", "-eu", "-o", "pipefail", "-c"]

default:
    @just --list

# Fetch pinned packages. Blood installs a missing pinned compiler.
setup:
    BLOOD_TOOLCHAIN_AUTO=1 blood pkg fetch
    just doctor

doctor:
    blood version
    git --version
    python3 --version
    clang --version
    pkg-config --modversion mpv

check:
    blood check
    blood lint

test *args:
    blood test --timeout 30 "$@"

dev *args:
    blood run --dev -- "$@"

demo:
    blood run --dev -- --demo

mock:
    python3 tests/server.py --app

dev-local *args:
    python3 scripts/local.py dev "$@"

test-local *args:
    python3 scripts/local.py test "$@"

app:
    ./scripts/build-macos.sh

bench *args:
    blood bench --samples 3 "$@"

test-all: test
    blood test --release --timeout 30

sanitize:
    blood test --asan
    blood test --ubsan

update-libs:
    python3 scripts/versions.py update

versions:
    @grep -Fq "setup-blood@v$(sed -n 's/.*toolchain: "\([^"]*\)".*/\1/p' package.blood)" .github/workflows/ci.yml
    python3 scripts/versions.py check

ci: versions check test-all app

release-check: ci sanitize

# Push a clean main commit and a version tag. CI builds the draft.
[confirm]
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

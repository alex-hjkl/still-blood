#!/usr/bin/env bash
set -euo pipefail

mode=$1
version=$2
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "Expected X.Y.Z" >&2; exit 1; }
tag="v$version"
commit=$(git rev-parse HEAD)
check_main() {
    [[ "$(git branch --show-current)" == main && "$(git rev-parse HEAD)" == "$commit" && -z "$(git status --porcelain)" ]] || {
        echo "Release requires a clean, unchanged main branch" >&2
        exit 1
    }
}
check_main
remote=$(git ls-remote origin "refs/tags/$tag")
if git show-ref --verify --quiet "refs/tags/$tag" || [[ -n "$remote" ]]; then
    echo "Tag $tag already exists" >&2
    exit 1
fi

case "$mode" in
    local) gh auth status --active >/dev/null ;;
    ci) ;;
    *) exit 1 ;;
esac
export STILL_BLOOD_VERSION="$version"
just release-check
if [[ "$mode" == local ]]; then
    bash scripts/package-macos.sh "$version"
fi
check_main
if [[ "$mode" == local ]]; then
    git tag -a "$tag" "$commit" -m "Local Still release $tag"
    git push --atomic origin "$commit:refs/heads/main" "refs/tags/$tag"
    gh release create "$tag" "build/StillBlood-$tag-macos-arm64.zip" --draft --verify-tag --generate-notes
else
    git push --atomic origin "$commit:refs/heads/main" "$commit:refs/tags/$tag"
    git fetch origin "refs/tags/$tag:refs/tags/$tag"
fi

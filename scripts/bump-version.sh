#!/usr/bin/env bash
#
# Bump shamiTuner's version and build number.
#
# The version lives in the Xcode build settings MARKETING_VERSION (shown to
# users, e.g. 1.2.0) and CURRENT_PROJECT_VERSION (the build number, which App
# Store Connect requires to be unique and increasing). This script rewrites
# both in every target and configuration so they never drift apart.
#
# Usage:
#   scripts/bump-version.sh                 # print the current version
#   scripts/bump-version.sh build           # 1.2.0 (7) -> 1.2.0 (8)
#   scripts/bump-version.sh patch           # 1.2.0 (7) -> 1.2.1 (8)
#   scripts/bump-version.sh minor           # 1.2.0 (7) -> 1.3.0 (8)
#   scripts/bump-version.sh major           # 1.2.0 (7) -> 2.0.0 (8)
#   scripts/bump-version.sh set 2.1.0       # 1.2.0 (7) -> 2.1.0 (8)
#
# Add --commit to commit the change and tag it v<version>-<build>.

set -euo pipefail

cd "$(dirname "$0")/.."
PBXPROJ="shamiTuner.xcodeproj/project.pbxproj"

die() { echo "error: $*" >&2; exit 1; }

current_setting() {
    local values
    values=$(sed -nE "s/^[[:space:]]*$1 = \"?([^\";]*)\"?;/\1/p" "$PBXPROJ" | sort -u)
    [[ -n "$values" ]] || die "$1 not found in $PBXPROJ"
    [[ $(wc -l <<<"$values") -eq 1 ]] || die "$1 differs between targets: $(tr '\n' ' ' <<<"$values")"
    echo "$values"
}

set_setting() {
    sed -i '' -E "s/^([[:space:]]*$1 = )\"?[^\";]*\"?;/\1$2;/" "$PBXPROJ"
}

version=$(current_setting MARKETING_VERSION)
build=$(current_setting CURRENT_PROJECT_VERSION)

commit=false
args=()
for arg in "$@"; do
    case "$arg" in
        --commit) commit=true ;;
        -h|--help) sed -n '2,19p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
        *) args+=("$arg") ;;
    esac
done

if [[ ${#args[@]} -eq 0 ]]; then
    echo "$version ($build)"
    exit 0
fi

# Treat "1.0" as "1.0.0".
IFS=. read -r major minor patch <<<"$version"
major=${major:-0}; minor=${minor:-0}; patch=${patch:-0}

case "${args[0]}" in
    build) new_version=$version ;;
    patch) new_version="$major.$minor.$((patch + 1))" ;;
    minor) new_version="$major.$((minor + 1)).0" ;;
    major) new_version="$((major + 1)).0.0" ;;
    set)
        [[ ${#args[@]} -eq 2 ]] || die "usage: $0 set <major.minor.patch>"
        [[ ${args[1]} =~ ^[0-9]+\.[0-9]+(\.[0-9]+)?$ ]] || die "invalid version: ${args[1]}"
        new_version=${args[1]}
        ;;
    *) die "unknown command: ${args[0]} (try --help)" ;;
esac
new_build=$((build + 1))

if $commit && ! git diff --quiet -- "$PBXPROJ"; then
    die "$PBXPROJ has uncommitted changes; commit or stash them before using --commit"
fi

set_setting MARKETING_VERSION "$new_version"
set_setting CURRENT_PROJECT_VERSION "$new_build"
echo "$version ($build) -> $new_version ($new_build)"

if $commit; then
    tag="v$new_version-$new_build"
    git add "$PBXPROJ"
    git commit -m "Bump version to $new_version ($new_build)"
    git tag "$tag"
    echo "Committed and tagged $tag (push with: git push --follow-tags)"
fi

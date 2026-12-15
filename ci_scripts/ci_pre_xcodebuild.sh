#!/bin/sh

#  ci_pre_xcodebuild.sh
#  VerseByVerse
#
#  Runs in Xcode Cloud before each build. Sets the marketing version from
#  release-please's version.txt and the build number from Xcode Cloud's
#  monotonic counter ($CI_BUILD_NUMBER).
#
#  - release-please owns version.txt (e.g. "1.2.3" or "1.2.3-beta01").
#  - The "-beta*" suffix is a git-tag/channel concept only; App Store marketing
#    versions must be plain "1.2.3", so we strip everything after the first "-".
#  - The build number must strictly increase on every upload, so it comes from
#    $CI_BUILD_NUMBER, never from the version.
#
#  - Also stamps the git commit SHA (always) and tag (only when this build was
#    triggered by a tag push) into Info.plist, so a running build can be traced
#    back to the exact GitHub commit/release — see AppFunctions.gitCommit/gitTag.
#
#  - Tag-triggered builds (both vX.Y.Z-beta.N and vX.Y.Z) all archive with the
#    same Release scheme — Xcode Cloud's tag condition only supports "begins
#    with", so it can't route beta vs. stable tags to different workflows. This
#    script does that differentiation instead: a tag containing "-beta" is the
#    beta channel (vbv-api-beta), any other tag is production (vbv-api).
#      Stable tags use the host `vbv-api`, not a `-prod` subdomain.
#    Branch-triggered (non-tag) builds are untouched and keep whatever
#    Debug.xcconfig already set — see AppFunctions.channel.

set -e

# Xcode Cloud doesn't always set CI_PRIMARY_REPOSITORY_PATH (it was empty in the
# Test action's test phase), so fall back to the repo root next to ci_scripts/.
REPO_ROOT="${CI_PRIMARY_REPOSITORY_PATH:-$(cd "$(dirname "$0")/.." && pwd)}"

# A Test action's test phase restores only the built artifacts and part of the
# repository, so version.txt isn't there, and nothing needs stamping because the
# build already happened. An archive without version.txt is a real error.
if [ ! -f "$REPO_ROOT/version.txt" ]; then
    if [ "${CI_XCODEBUILD_ACTION:-}" = "archive" ]; then
        echo "ci_pre_xcodebuild: $REPO_ROOT/version.txt not found for an archive" >&2
        exit 1
    fi
    echo "ci_pre_xcodebuild: $REPO_ROOT/version.txt not found (test phase); nothing to stamp, skipping"
    exit 0
fi

RAW=$(tr -d '[:space:]' < "$REPO_ROOT/version.txt")
MARKETING=$(printf '%s' "$RAW" | sed 's/-.*//')
BUILD="${CI_BUILD_NUMBER:-1}"

echo "ci_pre_xcodebuild: version.txt='$RAW' -> MARKETING_VERSION='$MARKETING', CFBundleVersion='$BUILD'"

cd "$REPO_ROOT"

# Builds from Xcode Cloud always ship under the production app identity. The
# branch-triggered internal TestFlight lane archives the Debug configuration
# (dev API host, DEV badge), whose local identity is the separate ".dev" app, and
# App Store Connect rejects an upload whose bundle ID differs from the app
# record (error 90054). Debug.xcconfig includes this file when it exists.
cat > CIIdentity.xcconfig <<'XCCONFIG'
APP_BUNDLE_ID = com.jadenzaleski.VerseByVerse
APP_DISPLAY_NAME = Verse
ICLOUD_CONTAINER_ID = iCloud.com.jadenzaleski.VerseByVerse
APP_ICON_NAME = logo
XCCONFIG
# agvtool new-marketing-version doesn't touch MARKETING_VERSION in this project
# (generated Info.plist), so every build shipped as 0.0.0. Rewrite the build
# setting directly and fail loudly if nothing matched.
PBXPROJ="VerseByVerse.xcodeproj/project.pbxproj"
#
# Xcode Cloud runs this script before every xcodebuild invocation, and a Test
# action makes two (build-for-testing, then test-without-building). So it must
# be safe to run twice: the second run finds the version already stamped.
if grep -q "MARKETING_VERSION = 0.0.0;" "$PBXPROJ"; then
    sed -i '' "s/MARKETING_VERSION = 0\.0\.0;/MARKETING_VERSION = $MARKETING;/" "$PBXPROJ"
elif grep -q "MARKETING_VERSION = $MARKETING;" "$PBXPROJ"; then
    echo "ci_pre_xcodebuild: MARKETING_VERSION already stamped as $MARKETING"
else
    echo "ci_pre_xcodebuild: neither MARKETING_VERSION = 0.0.0 nor = $MARKETING found in $PBXPROJ" >&2
    exit 1
fi
agvtool new-version -all "$BUILD"

INFO_PLIST="VerseByVerse/Info.plist"
COMMIT="${CI_COMMIT:-unknown}"
TAG="${CI_TAG:-}"

echo "ci_pre_xcodebuild: GitCommit='$COMMIT', GitTag='$TAG'"

/usr/libexec/PlistBuddy -c "Delete :GitCommit" "$INFO_PLIST" 2>/dev/null || true
/usr/libexec/PlistBuddy -c "Add :GitCommit string $COMMIT" "$INFO_PLIST"
/usr/libexec/PlistBuddy -c "Delete :GitTag" "$INFO_PLIST" 2>/dev/null || true
/usr/libexec/PlistBuddy -c "Add :GitTag string $TAG" "$INFO_PLIST"

if [ -n "$TAG" ]; then
    case "$TAG" in
        *-beta*)
            CHANNEL="beta"
            API_URL="https://vbv-api-beta.jadenzaleski.com"
            LOG_LEVEL=2
            ;;
        *)
            CHANNEL="production"
            API_URL="https://vbv-api.jadenzaleski.com"
            LOG_LEVEL=2
            ;;
    esac

    echo "ci_pre_xcodebuild: tag-triggered -> BuildChannel='$CHANNEL', API_BASE_URL='$API_URL', DEFAULT_LOG_LEVEL='$LOG_LEVEL'"

    /usr/libexec/PlistBuddy -c "Delete :BuildChannel" "$INFO_PLIST" 2>/dev/null || true
    /usr/libexec/PlistBuddy -c "Add :BuildChannel string $CHANNEL" "$INFO_PLIST"
    /usr/libexec/PlistBuddy -c "Set :API_BASE_URL $API_URL" "$INFO_PLIST"
    /usr/libexec/PlistBuddy -c "Set :DEFAULT_LOG_LEVEL $LOG_LEVEL" "$INFO_PLIST"
fi

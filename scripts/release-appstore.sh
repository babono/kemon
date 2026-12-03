#!/bin/bash
#
# release-appstore.sh — archive the Mac App Store build of Melodash and export
# it for App Store Connect.
#
# This is the "Melodash App Store" target: sandboxed, no Sparkle, no Apple
# Music, no network lyrics, no bundled songs (see README → Distribution). The
# direct download from melodash.app is still built by release.sh.
#
# Usage:
#   scripts/release-appstore.sh           # archive + export a .pkg to build/appstore/export
#   scripts/release-appstore.sh --upload  # archive + upload straight to App Store Connect
#
# Uploading needs the Apple ID signed in under Xcode → Settings → Accounts.
# -allowProvisioningUpdates lets Xcode create what automatic signing needs
# for the store (an App Store provisioning profile and the Mac Installer
# Distribution certificate that signs the .pkg) the first time it runs.
# Without --upload, send the .pkg with the Transporter app instead.
#
# Bump MARKETING_VERSION / CURRENT_PROJECT_VERSION first: App Store Connect
# rejects a build number it has already seen.
#
set -euo pipefail

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$PROJECT_ROOT"

SCHEME="Melodash App Store"
APP_NAME="Melodash"

BUILD_DIR="$PROJECT_ROOT/build/appstore"
ARCHIVE="$BUILD_DIR/$APP_NAME.xcarchive"
EXPORT_DIR="$BUILD_DIR/export"
EXPORT_OPTIONS="$BUILD_DIR/ExportOptions.plist"

log() { printf '\n\033[1;34m==>\033[0m %s\n' "$1"; }
die() { printf '\n\033[1;31mError:\033[0m %s\n' "$1" >&2; exit 1; }

UPLOAD=0
case "${1:-}" in
  --upload) UPLOAD=1 ;;
  "") ;;
  *) die "Unknown argument: $1 (expected --upload or nothing)" ;;
esac

# --- archive -----------------------------------------------------------------

log "Cleaning $BUILD_DIR"
rm -rf "$BUILD_DIR"
mkdir -p "$BUILD_DIR"

log "Archiving $SCHEME for macOS"
xcodebuild archive \
  -project "$APP_NAME.xcodeproj" \
  -scheme "$SCHEME" \
  -configuration Release \
  -destination 'generic/platform=macOS' \
  -archivePath "$ARCHIVE" \
  -allowProvisioningUpdates \
  | grep -E 'error:|ARCHIVE (SUCCEEDED|FAILED)' || true

ARCHIVED_APP="$ARCHIVE/Products/Applications/$APP_NAME.app"
[ -d "$ARCHIVED_APP" ] || die "Archive not produced at $ARCHIVE"

# --- verify ------------------------------------------------------------------
#
# Each of these would get the build rejected, and each comes from the
# direct-download target leaking into this one. Check before Apple does.

log "Verifying the archive is store-safe"

[ ! -e "$ARCHIVED_APP/Contents/Frameworks/Sparkle.framework" ] \
  || die "Sparkle.framework is in the bundle. The store forbids self-updaters (guideline 2.4.5)."

/usr/libexec/PlistBuddy -c 'Print :SUFeedURL' "$ARCHIVED_APP/Contents/Info.plist" >/dev/null 2>&1 \
  && die "Info.plist still has SUFeedURL. This target must use AppStore/Info.plist."

ENTITLEMENTS="$(codesign -d --entitlements - "$ARCHIVED_APP" 2>/dev/null || true)"
grep -q 'com.apple.security.app-sandbox' <<<"$ENTITLEMENTS" \
  || die "App Sandbox entitlement missing. The Mac App Store requires it."

BINARY="$ARCHIVED_APP/Contents/MacOS/$APP_NAME"
STRINGS="$(strings "$BINARY")"
for host in lrclib.net hf.space; do
  if grep -q "$host" <<<"$STRINGS"; then
    die "Binary references $host. LyricsService must stay out of this target (guideline 5.2)."
  fi
done

# The only song allowed is the demo, which scripts/make-demo-song.swift renders
# from a public-domain tune.
UNLICENSED="$(ls "$ARCHIVED_APP/Contents/Resources/" | grep -E '\.(m4a|lrc)$' | grep -v '^WhenTheSaints\.' || true)"
if [ -n "$UNLICENSED" ]; then
  die "Unlicensed songs or lyrics are in the bundle: $UNLICENSED. Exclude them from the target."
fi
[ -f "$ARCHIVED_APP/Contents/Resources/WhenTheSaints.m4a" ] \
  || die "The demo song is missing. Without it the app opens empty and review can't play a battle."

echo "OK: sandboxed, no Sparkle, no lyric scraping, only the demo song."

# --- export ------------------------------------------------------------------

cp scripts/ExportOptions-AppStore.plist "$EXPORT_OPTIONS"
if [ "$UPLOAD" -eq 1 ]; then
  /usr/libexec/PlistBuddy -c 'Set :destination upload' "$EXPORT_OPTIONS"
  log "Exporting and uploading to App Store Connect"
else
  log "Exporting for App Store Connect"
fi

xcodebuild -exportArchive \
  -archivePath "$ARCHIVE" \
  -exportPath "$EXPORT_DIR" \
  -exportOptionsPlist "$EXPORT_OPTIONS" \
  -allowProvisioningUpdates \
  2>&1 | grep -E 'error:|EXPORT (SUCCEEDED|FAILED)|Upload (succeeded|failed)' || true

if [ "$UPLOAD" -eq 1 ]; then
  log "Uploaded. The build appears in App Store Connect → TestFlight once processing finishes."
else
  PKG="$(ls "$EXPORT_DIR"/*.pkg 2>/dev/null | head -1 || true)"
  [ -n "$PKG" ] || die "Export produced no .pkg in $EXPORT_DIR"
  log "Done: $PKG"
  echo "Upload it with the Transporter app, or re-run with --upload."
fi

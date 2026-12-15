#!/bin/bash
set -euo pipefail

usage() {
    cat <<'EOF'
Usage: scripts/build_apps.sh [--watch-bundle-id ID] [--mac-bundle-id ID] [--output DIR]

Builds unsigned HermesEnabler2.app (standalone watchOS) and HermesMac.app (macOS)
using Xcode on macOS. No signing certificate or provisioning profile is required.

Options:
  --watch-bundle-id ID  watchOS bundle ID (default: com.example.HermesEnabler.watch)
  --mac-bundle-id ID    macOS bundle ID (default: com.example.HermesEnabler.mac)
  --output DIR          Output directory (default: build/apps)
  -h, --help            Show this help
EOF
}

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
watch_bundle_id="com.example.HermesEnabler.watch"
mac_bundle_id="com.example.HermesEnabler.mac"
output_dir="$repo_root/build/apps"

while (($#)); do
    case "$1" in
        --watch-bundle-id)
            [[ $# -ge 2 ]] || { echo "Missing value for --watch-bundle-id" >&2; exit 2; }
            watch_bundle_id="$2"
            shift 2
            ;;
        --mac-bundle-id)
            [[ $# -ge 2 ]] || { echo "Missing value for --mac-bundle-id" >&2; exit 2; }
            mac_bundle_id="$2"
            shift 2
            ;;
        --output)
            [[ $# -ge 2 ]] || { echo "Missing value for --output" >&2; exit 2; }
            output_dir="$2"
            shift 2
            ;;
        -h|--help)
            usage
            exit 0
            ;;
        *)
            echo "Unknown option: $1" >&2
            usage >&2
            exit 2
            ;;
    esac
done

if [[ "$(uname -s)" != "Darwin" ]]; then
    echo "This script requires macOS and Xcode to compile watchOS and macOS apps." >&2
    exit 1
fi

if ! command -v xcodebuild >/dev/null 2>&1; then
    echo "xcodebuild was not found. Install Xcode and select it with xcode-select." >&2
    exit 1
fi

temp_dir="$(mktemp -d "${TMPDIR:-/tmp}/hermes-build.XXXXXX")"
trap 'rm -rf "$temp_dir"' EXIT
derived_data="$temp_dir/DerivedData"

echo "Building standalone watchOS app (HermesEnabler2)..."
xcodebuild \
    -project "$repo_root/HermesEnabler2.xcodeproj" \
    -scheme HermesEnabler2 \
    -configuration Release \
    -destination 'generic/platform=watchOS' \
    -derivedDataPath "$derived_data" \
    WATCH_BUNDLE_IDENTIFIER="$watch_bundle_id" \
    CODE_SIGNING_ALLOWED=NO \
    CODE_SIGNING_REQUIRED=NO \
    CODE_SIGN_IDENTITY='' \
    build

echo "Building macOS companion app (HermesMac)..."
xcodebuild \
    -project "$repo_root/HermesEnabler2.xcodeproj" \
    -scheme HermesMac \
    -configuration Release \
    -destination 'generic/platform=macOS' \
    -derivedDataPath "$derived_data" \
    MAC_BUNDLE_IDENTIFIER="$mac_bundle_id" \
    CODE_SIGNING_ALLOWED=NO \
    CODE_SIGNING_REQUIRED=NO \
    CODE_SIGN_IDENTITY='' \
    build

mkdir -p "$output_dir"
rm -rf "$output_dir/HermesEnabler2.app" "$output_dir/HermesMac.app"
ditto "$derived_data/Build/Products/Release-watchos/HermesEnabler2.app" "$output_dir/HermesEnabler2.app"
ditto "$derived_data/Build/Products/Release/HermesMac.app" "$output_dir/HermesMac.app"

echo "Built standalone watchOS app: $output_dir/HermesEnabler2.app"
echo "Built macOS companion app:    $output_dir/HermesMac.app"

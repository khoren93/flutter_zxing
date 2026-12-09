#!/usr/bin/env bash
# Builds the example for iOS (without signing) and macOS through CocoaPods, as
# an app that has turned Swift Package Manager off gets the plugin. The example
# itself is left as it is: a copy of it, outside the repository, turns Swift
# Package Manager off in its pubspec. The copy is kept between runs, so a
# second build is faster.
#
#   tool/pods_build.sh            iOS and macOS
#   tool/pods_build.sh ios        one of them
set -euo pipefail

package="$(cd "$(dirname "$0")/.." && pwd)"
work="${XDG_CACHE_HOME:-$HOME/.cache}/flutter_zxing/zx_camera-pods"
platforms=("$@")
[ ${#platforms[@]} -gt 0 ] || platforms=(ios macos)

if [ "$(uname)" != Darwin ]; then
  echo "CocoaPods builds for iOS and macOS need a Mac." >&2
  exit 1
fi
command -v pod >/dev/null || {
  echo "CocoaPods is not installed: https://guides.cocoapods.org/using/getting-started.html" >&2
  exit 1
}

# The example's build hook takes the headers of the core from ../src.
mkdir -p "$work"
ln -sfn "$package/src" "$work/src"
rsync -a --delete \
  --exclude build --exclude .dart_tool --exclude Pods --exclude Podfile.lock \
  "$package/example/" "$work/example/"

pubspec="$work/example/pubspec.yaml"
sed -i.bak "s|^    path: \.\./\$|    path: $package|" "$pubspec"
sed -i.bak 's|^flutter:$|flutter:\
  config:\
    enable-swift-package-manager: false|' "$pubspec"
rm -f "$pubspec.bak"
grep -q "path: $package\$" "$pubspec" || {
  echo "The example no longer takes zx_camera from ../: update $0." >&2
  exit 1
}
grep -q 'enable-swift-package-manager: false' "$pubspec"

cd "$work/example"
flutter pub get
for platform in "${platforms[@]}"; do
  case "$platform" in
    ios) flutter build ios --no-codesign ;;
    macos) flutter build macos ;;
    *) echo "Unknown platform: $platform (ios or macos)" >&2; exit 1 ;;
  esac
  grep -q '^  - zx_camera ' "$platform/Podfile.lock" || {
    echo "$platform: zx_camera did not come through CocoaPods." >&2
    exit 1
  }
  echo "$platform: built through CocoaPods."
done

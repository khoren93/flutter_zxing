#!/bin/sh
# Builds the Flatpak or the Snap of ZXScanner from a release bundle, on
# Linux: `tool/linux_packages.sh flatpak|snap`, through `make flatpak` and
# `make snap`. The files they are made of are in linux/packaging/.
set -eu

kind=${1:-}
case $kind in
  flatpak | snap) ;;
  *)
    echo "usage: $0 flatpak|snap" >&2
    exit 2
    ;;
esac

if [ "$(uname -s)" != Linux ]; then
  echo "make $kind builds on Linux only: Flutter builds the Linux app on Linux." >&2
  echo "Run it on a Linux machine or VM (Ubuntu 24.04 for the Snap)." >&2
  exit 1
fi

needs() {
  if ! command -v "$1" >/dev/null 2>&1; then
    echo "make $kind needs $1: $2" >&2
    exit 1
  fi
}

cd "$(dirname "$0")/.."
packaging=linux/packaging
id=com.markosyan.zxscanner

case "$(uname -m)" in
  aarch64 | arm64) arch=arm64 ;;
  *) arch=x64 ;;
esac

if [ "$kind" = flatpak ]; then
  needs flatpak-builder "sudo apt install flatpak-builder (or your distribution's package), then
  flatpak remote-add --user --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo"
else
  needs snapcraft "sudo snap install snapcraft --classic"
fi

flutter build linux --release
bundle=build/linux/$arch/release/bundle

if [ "$kind" = flatpak ]; then
  out=build/flatpak
  rm -rf "$out/stage"
  mkdir -p "$out/stage"
  cp -R "$bundle" "$out/stage/bundle"
  cp -R "$packaging/icons" "$out/stage/icons"
  cp "$packaging/$id.yml" "$packaging/$id.desktop" "$packaging/$id.metainfo.xml" "$out/stage/"
  # Flathub's modules for AppIndicator, fetched once.
  if [ ! -d "$out/shared-modules" ]; then
    git clone --depth 1 https://github.com/flathub/shared-modules.git "$out/shared-modules"
  fi
  ln -s ../shared-modules "$out/stage/shared-modules"
  flatpak-builder --user --install-deps-from=flathub --force-clean \
    --repo="$out/repo" "$out/app" "$out/stage/$id.yml"
  flatpak build-bundle "$out/repo" "$out/zxscanner.flatpak" "$id"
  echo "Built $out/zxscanner.flatpak. Install it with:"
  echo "  flatpak install --user $out/zxscanner.flatpak"
else
  out=build/snap
  rm -rf "$out"
  share=$out/packaging/usr/share
  mkdir -p "$out/snap" "$share/applications" "$share/metainfo" "$share/icons"
  cp "$packaging/snapcraft.yaml" "$out/snap/snapcraft.yaml"
  cp -R "$bundle" "$out/bundle"
  cp "$packaging/$id.desktop" "$share/applications/"
  cp "$packaging/$id.metainfo.xml" "$share/metainfo/"
  cp -R "$packaging/icons/hicolor" "$share/icons/"
  (cd "$out" && snapcraft pack)
  echo "Built $(ls "$out"/*.snap). Install it with:"
  echo "  sudo snap install --dangerous $(ls "$out"/*.snap)"
fi

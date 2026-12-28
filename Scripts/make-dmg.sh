#!/bin/sh
# Packs an app into a disk image with a shortcut to Applications.
# Usage: Scripts/make-dmg.sh "path/to/Pip's Pond.app" output.dmg
set -eu

if [ $# -ne 2 ] || [ ! -d "$1" ]; then
  echo "Usage: $0 path/to/App.app output.dmg" >&2
  exit 64
fi

codesign --verify --strict "$1"
stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT
chmod 755 "$stage"
ditto "$1" "$stage/$(basename "$1")"
ln -s /Applications "$stage/Applications"
hdiutil create -quiet -ov -format UDZO -volname "$(basename "$1" .app)" -srcfolder "$stage" "$2"
hdiutil verify -quiet "$2"
echo "Created $2"

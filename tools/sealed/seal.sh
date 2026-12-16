#!/bin/bash
# Makes the sealed copies of the catalog repository's files (D-287). It writes only to the output folder
# and publishes nothing. The same file lies in the app repository and in the catalog repository.
# Usage: tools/sealed/seal.sh <folder with the plain files> <output folder>
# The key comes from the app's SealedKey.swift, or from the file SEAL_KEY_FILE names (on GitHub, a secret).
# Exit 0 when every file was sealed and opened again, else 1. Tested by tools/sealed/test_seal.sh.
here="$(cd "$(dirname "$0")" && pwd)"; app="$here/../../GuidedListening/Support"
[ $# = 2 ] || { echo "usage: seal.sh <plain folder> <output folder>" >&2; exit 1; }
format="$here/SealedContent.swift"; [ -f "$format" ] || format="$app/SealedContent.swift"
key="${SEAL_KEY_FILE:-$app/SealedKey.swift}"
[ -s "$key" ] || { echo "no key: $key" >&2; exit 1; }
work=$(mktemp -d "${TMPDIR:-/tmp}/seal.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT
xcode=/Applications/Xcode.app/Contents/Developer
"$xcode/Toolchains/XcodeDefault.xctoolchain/usr/bin/swiftc" -sdk "$xcode/Platforms/MacOSX.platform/Developer/SDKs/MacOSX.sdk" \
  -module-cache-path "$work/modcache" "$format" "$key" "$here/main.swift" -o "$work/seal" || exit 1
"$work/seal" "$1" "$2"

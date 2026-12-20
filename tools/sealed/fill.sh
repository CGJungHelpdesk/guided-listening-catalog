#!/bin/bash
# Writes what one of the two public repositories should hold into a folder (D-288, D-289). Used by
# publish.sh on the Mac and by the catalog repository's workflow "Copy to the app" (D-291); the same file
# lies in both repositories. Usage: tools/sealed/fill.sh app-content|podcast-transcripts <plain folder> <folder>
here="$(cd "$(dirname "$0")" && pwd)"
[ $# = 3 ] && [ -d "$2" ] && [ -d "$3" ] || { echo "usage: fill.sh <repository> <plain folder> <folder>" >&2; exit 1; }
case $1 in
  app-content) bash "$here/seal.sh" "$2" "$3" ;;
  podcast-transcripts)
    ls "$2/transcripts-delivered/"*.vtt >/dev/null 2>&1 || { echo "no transcripts in $2" >&2; exit 1; }
    mkdir -p "$3/transcripts" && rsync -rc --delete "$2/transcripts-delivered/" "$3/transcripts/" ;;
  *) echo "unknown repository: $1" >&2; exit 1 ;;
esac

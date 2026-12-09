#!/usr/bin/env bash
# Fails when a committed file refers to the folder of local plans, which
# .gitignore keeps out of git: nobody else has it, so a path into it is a
# dead end in code, comments and docs.
#
# usage: tool/check_local_refs.sh   (make test runs it, so does
#                                    make zxscanner-check)
set -euo pipefail
cd "$(dirname "$0")/.."

local_dir=progress
# The ignore files name the folder on purpose, and this script names it.
if git grep --untracked -nIE "(^|[^[:alnum:]_.-])$local_dir/" -- . \
  ':!.gitignore' ':!.pubignore' ':!tool/check_local_refs.sh'; then
  echo "error: the lines above refer to $local_dir/, a local folder that is not in git." >&2
  exit 1
fi

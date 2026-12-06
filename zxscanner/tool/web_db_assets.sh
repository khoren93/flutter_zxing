#!/bin/sh
# Downloads the files the database needs on the web into web/:
#   sqlite3.wasm     SQLite for the browser, from the sqlite3 package's release
#   drift_worker.js  drift's worker, from the drift release
# Their versions come from pubspec.lock, so they always match the Dart code.
# The files are not kept in git (see .gitignore). Run after `flutter pub get`
# and whenever drift or sqlite3 change; it does nothing when they are there.
set -eu
cd "$(dirname "$0")/.."

locked() {
  awk -v pkg="  $1:" '$0 == pkg { found = 1 } found && /^    version:/ { gsub(/"/, "", $2); print $2; exit }' pubspec.lock
}

sqlite=$(locked sqlite3)
drift=$(locked drift)
[ -n "$sqlite" ] && [ -n "$drift" ] || { echo "drift or sqlite3 missing in pubspec.lock" >&2; exit 1; }

stamp="web/.db_assets"
want="sqlite3 $sqlite, drift $drift"
if [ -f web/sqlite3.wasm ] && [ -f web/drift_worker.js ] && [ "$(cat "$stamp" 2>/dev/null)" = "$want" ]; then
  echo "web database files are up to date ($want)"
  exit 0
fi

fetch() {
  curl --fail --location --silent --show-error --output "$2.part" "$1"
  mv "$2.part" "$2"
}
fetch "https://github.com/simolus3/sqlite3.dart/releases/download/sqlite3-$sqlite/sqlite3.wasm" web/sqlite3.wasm
fetch "https://github.com/simolus3/drift/releases/download/drift-$drift/drift_worker.js" web/drift_worker.js
echo "$want" > "$stamp"
echo "downloaded web database files ($want)"

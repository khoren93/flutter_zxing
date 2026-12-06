#!/bin/sh
# Checks the database in Chrome, Firefox and Safari: builds
# tool/web_db_check/main.dart for the web, serves it on localhost (with and
# without cross-origin isolation), opens it in each browser and prints the
# reports. Safari is driven by safaridriver when "Allow remote automation" is
# on in Safari's developer settings; otherwise the page opens in a Safari
# window (close it afterwards).
set -eu
cd "$(dirname "$0")/.."
tool/web_db_assets.sh
out=build/web_db_check
flutter build web --release -t tool/web_db_check/main.dart -o "$out" >/dev/null
cp web/sqlite3.wasm web/drift_worker.js "$out/"

tmp=$(mktemp -d)
reports="$tmp/reports.jsonl"
: > "$reports"
trap 'kill $(jobs -p) 2>/dev/null; wait 2>/dev/null; rm -rf "$tmp"' EXIT

wait_reports() { # count seconds
  i=0
  while [ "$(wc -l < "$reports")" -lt "$1" ] && [ $i -lt "$2" ]; do sleep 1; i=$((i + 1)); done
}

n=0
for mode in plain isolated; do
  port=$([ $mode = plain ] && echo 8731 || echo 8732)
  flag=$([ $mode = plain ] && echo "" || echo "--isolated")
  python3 tool/web_db_check/serve.py "$out" $port "$reports" $flag &
  sleep 1
  url="http://127.0.0.1:$port/?$mode"

  "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" --headless=new \
    --user-data-dir="$tmp/chrome-$mode" --no-first-run "$url" >/dev/null 2>&1 &
  chrome=$!
  n=$((n + 1)); wait_reports $n 60; kill $chrome 2>/dev/null || true

  /Applications/Firefox.app/Contents/MacOS/firefox --headless --no-remote \
    --profile "$(mkdir -p "$tmp/ff-$mode" && echo "$tmp/ff-$mode")" "$url" >/dev/null 2>&1 &
  firefox=$!
  n=$((n + 1)); wait_reports $n 90; kill $firefox 2>/dev/null || true
  wait $firefox 2>/dev/null || true

  safaridriver -p 4445 >/dev/null 2>&1 &
  driver=$!
  sleep 2
  session=$(curl -s -X POST -H 'Content-Type: application/json' \
    -d '{"capabilities":{"alwaysMatch":{"browserName":"safari"}}}' \
    http://127.0.0.1:4445/session | python3 -c 'import json,sys; print(json.load(sys.stdin).get("value",{}).get("sessionId",""))' || true)
  if [ -n "$session" ]; then
    curl -s -X POST -H 'Content-Type: application/json' -d "{\"url\":\"$url\"}" \
      "http://127.0.0.1:4445/session/$session/url" >/dev/null
    n=$((n + 1)); wait_reports $n 90
    curl -s -X DELETE "http://127.0.0.1:4445/session/$session" >/dev/null
  else
    # Without remote automation: open the page in a Safari window.
    open -g -a Safari "$url"
    n=$((n + 1)); wait_reports $n 90
  fi
  kill $driver 2>/dev/null || true
done

python3 - "$reports" <<'PY'
import json, re, sys
ok = True
for line in open(sys.argv[1]):
    r = json.loads(line)
    ua = r["browser"]
    name = ("Firefox" if "Firefox" in ua else "Chrome" if "Chrome" in ua else "Safari" if "Safari" in ua else ua)
    status = "PASS" if not r["failed"] else "FAIL"
    ok &= not r["failed"]
    print(f"{status} {name:8} {len(r['passed'])}/{len(r['passed']) + len(r['failed'])}  storage: {r['storage']}")
    for f in r["failed"]:
        print("     ", f)
sys.exit(0 if ok else 1)
PY

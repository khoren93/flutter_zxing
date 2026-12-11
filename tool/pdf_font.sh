#!/usr/bin/env bash
# The font ZXScanner downloads, when the user agrees, to write Cyrillic and
# Armenian in its PDFs (flutter_zxing's PdfFont): Noto Sans and Noto Sans
# Armenian from the Noto project, pinned by commit and checked by SHA-256,
# cut down with fonttools to Latin, Cyrillic, Armenian and punctuation and
# merged into one TrueType file. Next to it go a manifest (its name, size
# and SHA-256, which the app checks) and the licence, SIL OFL 1.1.
#
# The files are published at https://khoren.dev/flutter_zxing/fonts/ by
# .github/workflows/pages.yml; nothing of it is kept in git.
#
# usage: tool/pdf_font.sh [out-dir]       (default website/public/fonts)
#        PYTHON=path/to/python tool/pdf_font.sh
#
# Needs python3 with fonttools (pip install fonttools==4.69.1); `make
# site-fonts` makes a virtual environment with it under build/.
set -euo pipefail
cd "$(dirname "$0")/.."

out=${1:-website/public/fonts}
python=${PYTHON:-python3}

# Bump the version when the font changes: the app keeps the file it has
# until the manifest names another.
version=1
font_file="zxscanner-pdf-v$version.ttf"

# notofonts.github.io holds the released Noto fonts; these are the files of
# NotoSans-v2.015 and NotoSansArmenian-v2.008 (the same bytes as in their
# release archives).
noto=https://raw.githubusercontent.com/notofonts/notofonts.github.io/848a0ea51c22070ebab421c9a5d4a7cf17ecca36/fonts
latin_url=$noto/NotoSans/unhinted/ttf/NotoSans-Regular.ttf
latin_sha=f3961a9cde016d41a4879aecda1474d3a36d6bf54fa0e4643de029cc2248b0e8
armenian_url=$noto/NotoSansArmenian/unhinted/ttf/NotoSansArmenian-Regular.ttf
armenian_sha=73bde9f3c63aa5ed39236e8a2837224605210a98b54d65724676c0119fcaa24c
latin_ofl_url=https://raw.githubusercontent.com/notofonts/latin-greek-cyrillic/NotoSans-v2.015/OFL.txt
latin_ofl_sha=cee9892f9f0cc8fe882c9e9537ee6a89621d86ee7ceaf70b02e2b2b1c25c061a
armenian_ofl_url=https://raw.githubusercontent.com/notofonts/armenian/NotoSansArmenian-v2.008/OFL.txt
armenian_ofl_sha=0468358b316f69f405b55cadf8a8314e16e3610b8feaad96772bd5d968112d02

# Basic Latin, Latin-1, Latin Extended-A, Cyrillic and its supplement,
# Armenian and its ligatures, general punctuation, currency signs, №, ™,
# minus and the replacement character.
unicodes="U+0020-007E,U+00A0-00FF,U+0100-017F,U+0131,U+0152-0153,U+02C6,\
U+02C7,U+02D8-02DD,U+0400-052F,U+0530-058F,U+FB13-FB17,U+2010-2027,\
U+2030-203A,U+2044,U+20A0-20C0,U+2116,U+2122,U+2212,U+FFFD"

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

sha256() {
  "$python" -I -c 'import hashlib, sys; print(hashlib.sha256(open(sys.argv[1], "rb").read()).hexdigest())' "$1"
}

# Downloads $1 into $3 and fails unless its SHA-256 is $2.
fetch() {
  curl -fsSL --retry 3 -o "$3" "$1"
  local got
  got=$(sha256 "$3")
  if [ "$got" != "$2" ]; then
    echo "error: $1 has SHA-256 $got, expected $2" >&2
    exit 1
  fi
}

fetch "$latin_url" "$latin_sha" "$work/latin.ttf"
fetch "$armenian_url" "$armenian_sha" "$work/armenian.ttf"
fetch "$latin_ofl_url" "$latin_ofl_sha" "$work/latin-OFL.txt"
fetch "$armenian_ofl_url" "$armenian_ofl_sha" "$work/armenian-OFL.txt"

# The same file on every run: fonttools takes the time stamps from here.
export SOURCE_DATE_EPOCH=1733961600

# No hinting, no layout tables: the PDF draws the glyphs one after
# another. The names keep the copyright and the licence.
for f in latin armenian; do
  "$python" -I -m fontTools.subset "$work/$f.ttf" \
    --unicodes="$unicodes" \
    --no-hinting \
    --layout-features='' \
    --drop-tables+=GSUB,GPOS,GDEF \
    --name-IDs=0,1,2,3,4,5,6,13,14 \
    --output-file="$work/$f-subset.ttf"
done
"$python" -I -m fontTools.merge "$work/latin-subset.ttf" "$work/armenian-subset.ttf" \
  --output-file="$work/merged.ttf"

mkdir -p "$out"
rm -f "$out"/zxscanner-pdf-v*.ttf
cp "$work/merged.ttf" "$out/$font_file"

# One licence for both: their copyright lines, then the OFL itself (the
# two files differ in the first line only).
"$python" -I - "$work/latin-OFL.txt" "$work/armenian-OFL.txt" "$out/OFL.txt" <<'EOF'
import sys
latin = open(sys.argv[1], encoding="utf-8").read().splitlines(keepends=True)
armenian = open(sys.argv[2], encoding="utf-8").read().splitlines(keepends=True)
if latin[1:] != armenian[1:]:
    sys.exit("error: the two OFL files differ past their copyright line")
open(sys.argv[3], "w", encoding="utf-8").write("".join([latin[0], armenian[0]] + latin[1:]))
EOF

size=$(wc -c < "$out/$font_file" | tr -d ' ')
sha=$(sha256 "$out/$font_file")
"$python" -I - "$out/pdf-font.json" "$font_file" "$size" "$sha" "$latin_url" "$armenian_url" <<'EOF'
import json, sys
path, name, size, sha, latin, armenian = sys.argv[1:]
manifest = {
    "version": 1,
    "font": {"file": name, "size": int(size), "sha256": sha},
    "scripts": ["Latin", "Cyrillic", "Armenian"],
    "license": {"name": "SIL Open Font License 1.1", "file": "OFL.txt"},
    "sources": [latin, armenian],
}
with open(path, "w", encoding="utf-8") as f:
    json.dump(manifest, f, indent=2)
    f.write("\n")
EOF

echo "$out/$font_file: $size bytes, sha256 $sha"

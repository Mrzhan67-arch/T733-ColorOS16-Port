#!/usr/bin/env bash
set -euo pipefail

DIR="$(cd "$(dirname "$0")/.." && pwd)"
OUT="$DIR/T733_ColorOS16_P9T2_fix53_AP_super_sparse.tar.md5"
EXPECTED_HASH="86de254e125faaf27e318b6db4005d87e8677b71947f96c77718d8d97abb6745"
EXPECTED_SIZE=4649533520

PARTS=(
  "$DIR/T733_fix53_AP.tar.md5.partaa"
  "$DIR/T733_fix53_AP.tar.md5.partab"
  "$DIR/T733_fix53_AP.tar.md5.partac"
)

for f in "${PARTS[@]}"; do
  if [ ! -f "$f" ]; then
    echo "Missing part: $f" >&2
    exit 1
  fi
done

cat "${PARTS[@]}" > "$OUT"

SIZE=$(wc -c < "$OUT" | tr -d ' ')
if [ "$SIZE" != "$EXPECTED_SIZE" ]; then
  echo "Size mismatch: got=$SIZE expected=$EXPECTED_SIZE" >&2
  exit 1
fi

if command -v sha256sum >/dev/null 2>&1; then
  ACTUAL=$(sha256sum "$OUT" | awk '{print $1}')
else
  ACTUAL=$(shasum -a 256 "$OUT" | awk '{print $1}')
fi

if [ "$ACTUAL" != "$EXPECTED_HASH" ]; then
  echo "SHA-256 mismatch: got=$ACTUAL expected=$EXPECTED_HASH" >&2
  exit 1
fi

echo "OK: joined and verified"
echo "File: $OUT"
echo "Size: $SIZE"
echo "SHA-256: $ACTUAL"
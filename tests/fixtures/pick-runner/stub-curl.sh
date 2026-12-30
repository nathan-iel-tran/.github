#!/bin/bash
set -euo pipefail

cat > "$STUB_DIR/stdin.log"
printf '%s\n' "$@" >> "$STUB_DIR/args.log"
[ ! -e "$STUB_DIR/curl-fail" ] || exit 6

out=""
url=""
while [ $# -gt 0 ]; do
  case "$1" in
    -o) out="$2"; shift ;;
    http*) url="$1" ;;
  esac
  shift
done

echo "$url" >> "$STUB_DIR/urls.log"
case "$url" in
  *actions/runners*page=1) name=runners-1 ;;
  *actions/runners*page=*) name=runners-n ;;
  *billing/usage*) name=usage ;;
  *) echo "stub-curl: unexpected url $url" >&2; exit 9 ;;
esac

[ ! -e "$STUB_DIR/$name.json" ] || cat "$STUB_DIR/$name.json" > "$out"
if [ "$name" = runners-n ] && [ ! -e "$STUB_DIR/runners-n.json" ]; then
  cat "$STUB_DIR/runners-1.json" > "$out"
fi
if [ -e "$STUB_DIR/$name.code" ]; then
  printf '%s' "$(cat "$STUB_DIR/$name.code")"
else
  printf 200
fi

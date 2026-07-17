#!/bin/bash
# Design-token lint — enforces Section 3 of the product spec:
#   1. No raw colors in view code (hex, Color(red:...)) — use HPalette.
#   2. No raw spacing / corner radius numbers — use Spacing.* / Radius.*.
#   3. No Swift file longer than 400 lines.
#
# Views live in Horology/ and HorologyWidgets/. The DesignSystem token files
# are the one sanctioned home for raw values, so Core/Sources/DesignSystem
# is exempt from rules 1–2 but not from rule 3.
#
# Run from the repo root:  bash Tools/lint-tokens.sh

set -u
fail=0

echo "— Rule 1: raw colors in views —"
if grep -rnE 'Color\(red:|Color\(\.sRGB|#colorLiteral|Color\(hue:' \
    Horology HorologyWidgets --include='*.swift' 2>/dev/null; then
  echo "FAIL: use palette colors from DesignSystem instead."
  fail=1
else
  echo "OK"
fi

echo "— Rule 2: raw spacing / radius numbers —"
# `spacing: 0` / `padding(0)` mean "none" — that's semantic, so 0 is allowed.
if grep -rnE '\.padding\( *[1-9]|\.padding\(\.[a-zA-Z]+, *[1-9]|\.cornerRadius\( *[1-9]|spacing: *[1-9]' \
    Horology HorologyWidgets --include='*.swift' 2>/dev/null; then
  echo "FAIL: use Spacing.* / Radius.* tokens instead."
  fail=1
else
  echo "OK"
fi

echo "— Rule 3: files over 400 lines —"
long=0
while IFS= read -r f; do
  lines=$(wc -l < "$f")
  if [ "$lines" -gt 400 ]; then
    echo "FAIL: $f is $lines lines"
    long=1
  fi
done < <(find Horology HorologyWidgets Core/Sources -name '*.swift' 2>/dev/null)
if [ "$long" -eq 0 ]; then echo "OK"; else fail=1; fi

exit $fail

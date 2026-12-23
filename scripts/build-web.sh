#!/usr/bin/env bash
set -euo pipefail

fail() { printf '%s\n' "$*" >&2; exit 1; }

(( $# == 2 )) || fail 'Usage: bash scripts/build-web.sh INPUT_DIR OUTPUT_DIR'
input=$(cd -- "$1" && pwd -P)
shopt -s nullglob
components=("$input"/*.wasm)
(( ${#components[@]} > 0 )) || fail "No Wasm components in $input"

mkdir -p -- "$2"
output=$(cd -- "$2" && pwd -P)
[[ $input != "$output" ]] || fail 'The input and output directories must differ'

stage=$(mktemp -d "$output/.transpile.XXXXXX")
trap 'rm -rf -- "$stage"' EXIT

for component in "${components[@]}"; do
  name=${component##*/}
  name=${name%.wasm}
  jco transpile "$component" --out-dir "$stage/$name" --name component \
    --instantiation async --no-typescript --base64-cutoff 0 --quiet
done

cp -R -- "$stage/." "$output/"
printf 'Built Web assets for %s components in %s\n' "${#components[@]}" "$output"

#!/usr/bin/env bash
set -euo pipefail

stack_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
schema_dir="$stack_dir/../../../../backend/schema/dist"

if [[ ! -f "$schema_dir/index.mjs" ]]; then
  printf '%s\n' 'Execute bash backend/package.sh na raiz para compilar o schema.' >&2
  exit 1
fi

mkdir -p "$stack_dir/build"
python3 -m zipfile -c "$stack_dir/build/schema.zip" "$schema_dir/index.mjs"

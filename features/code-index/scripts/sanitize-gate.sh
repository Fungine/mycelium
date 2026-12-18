#!/usr/bin/env bash
# Fails (exit 1) if sanitize-audit returns any row on the writer. load.sh runs it after the concepts; nothing may be dumped otherwise.
set -euo pipefail
. "$(dirname "$0")/lib.sh"
out=$("$(dirname "$0")/query.sh" --target writer sanitize-audit)
[ "$(printf '%s\n' "$out" | sed '/^$/d' | wc -l)" -le 1 ] || { printf '%s\n' "$out" >&2; die "sanitize-audit failed: leftover values (rows above)"; }

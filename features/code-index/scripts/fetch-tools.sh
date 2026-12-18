#!/usr/bin/env bash
# Downloads the jQAssistant CLI (Neo4j v5 distribution) into tools/jqassistant. Idempotent.
set -euo pipefail
. "$(dirname "$0")/lib.sh"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
V="${JQA_VERSION:-2.9.1}"
DEST="$ROOT/tools/jqassistant"
[ -x "$DEST/bin/jqassistant.sh" ] && { log "jqassistant already present"; exit 0; }
URL="https://repo1.maven.org/maven2/com/buschmais/jqassistant/cli/jqassistant-commandline-neo4jv5/$V/jqassistant-commandline-neo4jv5-$V-distribution.zip"
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
curl -fsSL "$URL" -o "$tmp/jqa.zip" || die "download failed: $URL"
# pin: the .sha512 published next to the artifact on Maven Central (guards corruption/mirror tampering)
want=$(curl -fsSL "$URL.sha512" | awk '{print $1}') || die "checksum download failed"
[[ "$want" =~ ^[0-9a-f]{128}$ ]] || die "bad checksum file for $URL"
[ "$(sha512sum "$tmp/jqa.zip" | awk '{print $1}')" = "$want" ] || die "sha512 mismatch for jQAssistant zip"
unzip -q "$tmp/jqa.zip" -d "$tmp/x"
rm -rf "$DEST"; mkdir -p "$ROOT/tools"
mv "$tmp"/x/*/ "$DEST"
log "installed jqassistant $V in $DEST"

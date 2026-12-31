#!/usr/bin/env bash
# Runs all tests of this repository in a Linux container. Needs only Podman.
set -euo pipefail
cd "$(dirname "$0")/.."
podman run --rm --security-opt label=disable -v "$PWD:/repo:ro" -v mycelium-tests:/cache \
  docker.io/library/maven:3.9.16-eclipse-temurin-21-noble bash -euc '
    apt-get -qq update && apt-get -qq install -y git python3 >/dev/null
    git config --global --add safe.directory "*"
    export TMPDIR=/cache   # keeps the built samples and their downloads for the next run
    cd /repo && failed=""
    for tests in tests features/*/tests; do python3 -m unittest discover -s "$tests" || failed="$failed $tests"; done
    if [ -n "$failed" ]; then echo "LINUX: FAILED in$failed"; exit 1; fi
    echo "LINUX: ALL TESTS PASSED"'

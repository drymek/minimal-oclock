#!/usr/bin/env bash
set -euo pipefail

project_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
: "${CIQ_SDK:?Set CIQ_SDK to the Connect IQ SDK directory containing bin/}"
: "${CIQ_KEY:?Set CIQ_KEY to your private DER developer key}"

if [[ ! -x "$CIQ_SDK/bin/monkeyc" || ! -f "$CIQ_KEY" ]]; then
    printf '%s\n' 'Cannot find the SDK compiler or developer key. Check CIQ_SDK and CIQ_KEY.' >&2
    exit 1
fi

cd "$project_dir"
mkdir -p bin
"$CIQ_SDK/bin/monkeyc" \
    -f monkey.jungle \
    -d fenix7 \
    -y "$CIQ_KEY" \
    -o bin/MinimalOClock.prg \
    -l 3 \
    -w

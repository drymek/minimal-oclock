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

if [[ "${1:-}" == "--package" ]]; then
    # Connect IQ Store package for every product in manifest.xml.
    target=(-e -r -o bin/MinimalOClock.iq)
else
    # Sideloadable fēnix 7 build.
    target=(-d fenix7 -o bin/MinimalOClock.prg)
fi

"$CIQ_SDK/bin/monkeyc" \
    -f monkey.jungle \
    -y "$CIQ_KEY" \
    "${target[@]}" \
    -l 3 \
    -w

#!/bin/bash
# Recreate the public art at native resolution from the same source as AppIcon.icns.
set -euo pipefail
cd "$(dirname "$0")/.."
swift scripts/icon.swift docs/assets/icon.png 1024
swift scripts/icon.swift docs/assets/icon-small.png 128
swift scripts/icon.swift Web/brand.png 256
swift scripts/brand-art.swift

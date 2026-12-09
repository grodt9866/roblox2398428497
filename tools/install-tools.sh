#!/usr/bin/env bash
# Installs the Roblox toolchain from crates.io (GitHub release downloads are blocked in the cloud container).
# On Kai's machine prefer `rokit install`, which reads rokit.toml.
set -euo pipefail
need() { command -v "$1" >/dev/null 2>&1; }
need rojo   || cargo install --locked rojo --version '^7'
need lune   || cargo install --locked lune
need stylua || cargo install --locked stylua
need selene || cargo install --locked selene
rojo --version; lune --version; stylua --version; selene --version

#!/usr/bin/env bash
# WardenHost quick installer / launcher
set -euo pipefail

REPO="froggylive/wardenhostcode"
BRANCH="main"
BASE="https://raw.githubusercontent.com/${REPO}/refs/heads/${BRANCH}"

exec bash <(curl -fsSL "${BASE}/menu/UI.sh")

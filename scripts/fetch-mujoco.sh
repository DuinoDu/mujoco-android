#!/usr/bin/env bash
# Fetch the upstream MuJoCo source into third_party/mujoco at a pinned tag.
set -euo pipefail

MUJOCO_REPO="${MUJOCO_REPO:-https://github.com/google-deepmind/mujoco.git}"
MUJOCO_REF="${MUJOCO_REF:-3.9.0}"
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DST_DIR="$ROOT_DIR/third_party/mujoco"

if [[ -d "$DST_DIR/.git" ]]; then
  git -C "$DST_DIR" fetch --depth 1 origin "$MUJOCO_REF"
  git -C "$DST_DIR" checkout --detach FETCH_HEAD
else
  rm -rf "$DST_DIR"
  git clone --depth 1 --branch "$MUJOCO_REF" "$MUJOCO_REPO" "$DST_DIR"
fi
echo "[mujoco-android] fetched MuJoCo $MUJOCO_REF into $DST_DIR"

#!/usr/bin/env bash
# Cross-compile MuJoCo as a core engine .so for Android.
#
# MuJoCo bundles all of its dependencies (ccd, qhull, tinyxml2, tinyobjloader,
# lodepng, abseil, ...) through CMake FetchContent, so — unlike pinocchio — this
# wrapper needs no vcpkg/Boost/Eigen bootstrap. We only disable the desktop GUI
# (simulate, which needs GLFW/OpenGL), examples, and tests.
#
# Artifacts install under build/android/<abi>/install:
#   include/mujoco/*.h
#   lib/libmujoco.so   (+ CMake package config under lib/cmake/mujoco)
set -euo pipefail

ABI="${1:-arm64-v8a}"
API_LEVEL="${ANDROID_PLATFORM:-android-29}"
STRIP_INSTALL="${MUJOCO_ANDROID_STRIP:-ON}"
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SRC_DIR="$ROOT_DIR/third_party/mujoco"
NDK_ROOT="${ANDROID_NDK_ROOT:-${ANDROID_NDK_HOME:-${ANDROID_NDK:-}}}"

if [[ -z "$NDK_ROOT" && -n "${ANDROID_HOME:-}" ]]; then
  NDK_ROOT="$(find "$ANDROID_HOME/ndk" -mindepth 1 -maxdepth 1 -type d 2>/dev/null | sort -V | tail -n 1 || true)"
fi
if [[ -z "$NDK_ROOT" || ! -f "$NDK_ROOT/build/cmake/android.toolchain.cmake" ]]; then
  echo "Android NDK not found. Set ANDROID_NDK_ROOT / ANDROID_NDK_HOME / ANDROID_NDK." >&2
  exit 1
fi
if [[ ! -f "$SRC_DIR/CMakeLists.txt" ]]; then
  echo "MuJoCo source missing at $SRC_DIR. Run scripts/fetch-mujoco.sh first." >&2
  exit 1
fi

BUILD_DIR="$ROOT_DIR/build/android/$ABI"
INSTALL_DIR="$BUILD_DIR/install"

# Android/bionic does not advertise _POSIX_C_SOURCE the way MuJoCo's
# localtime_r feature check expects (src/engine/engine_util_errmem.c), even
# though bionic provides localtime_r. Define it so the POSIX branch is taken.
ANDROID_C_FLAGS="-D_POSIX_C_SOURCE=200809L"

cmake -S "$SRC_DIR" -B "$BUILD_DIR" -G Ninja \
  -DCMAKE_TOOLCHAIN_FILE="$NDK_ROOT/build/cmake/android.toolchain.cmake" \
  -DANDROID_ABI="$ABI" \
  -DANDROID_PLATFORM="$API_LEVEL" \
  -DANDROID_STL=c++_shared \
  -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_C_FLAGS="$ANDROID_C_FLAGS" \
  -DCMAKE_CXX_FLAGS="$ANDROID_C_FLAGS" \
  -DCMAKE_INSTALL_PREFIX="$INSTALL_DIR" \
  -DBUILD_SHARED_LIBS=ON \
  -DMUJOCO_BUILD_SIMULATE=OFF \
  -DMUJOCO_BUILD_EXAMPLES=OFF \
  -DMUJOCO_BUILD_TESTS=OFF \
  -DMUJOCO_TEST_PYTHON_UTIL=OFF \
  -DMUJOCO_BUILD_MACOS_FRAMEWORKS=OFF

cmake --build "$BUILD_DIR" --target mujoco --parallel "${MUJOCO_BUILD_JOBS:-4}"

if [[ "$STRIP_INSTALL" == "ON" || "$STRIP_INSTALL" == "1" || "$STRIP_INSTALL" == "true" ]]; then
  cmake --install "$BUILD_DIR" --strip || cmake --install "$BUILD_DIR"
else
  cmake --install "$BUILD_DIR"
fi

LIB="$INSTALL_DIR/lib/libmujoco.so"
if [[ ! -s "$LIB" ]]; then
  # Some MuJoCo versions install a versioned soname only; symlink a stable name.
  CAND="$(find "$INSTALL_DIR/lib" -maxdepth 1 -name 'libmujoco.so*' | sort | head -1 || true)"
  if [[ -n "$CAND" ]]; then ln -sf "$(basename "$CAND")" "$LIB"; fi
fi
test -s "$LIB" || { echo "[mujoco-android] build finished but $LIB missing" >&2; exit 1; }
echo "[mujoco-android] installed $INSTALL_DIR"
echo "[mujoco-android]   $(ls -1 "$INSTALL_DIR/lib"/libmujoco.so* 2>/dev/null | tr '\n' ' ')"

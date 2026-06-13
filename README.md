# mujoco-android

Android build wrapper for [google-deepmind/mujoco](https://github.com/google-deepmind/mujoco).

Builds MuJoCo as a **core engine** shared library for Android — the model/data
API, forward kinematics, Jacobians and integration that teleoperation
retargeting needs — without the desktop GUI (`simulate`/GLFW), examples or tests.

MuJoCo vendors all of its own dependencies (ccd, qhull, tinyxml2, tinyobjloader,
lodepng, abseil, …) through CMake `FetchContent`, so this wrapper needs **no
vcpkg/Boost/Eigen bootstrap** — unlike `pinocchio-android`.

## Requirements

- Android NDK r26+ (set `ANDROID_NDK_ROOT` / `ANDROID_NDK_HOME` / `ANDROID_NDK`)
- CMake 3.22+, Ninja, Git
- Network access (CMake fetches MuJoCo's bundled deps on first configure)

## Quick start

```bash
export ANDROID_NDK_ROOT=/path/to/android-ndk

./scripts/fetch-mujoco.sh                 # clones MuJoCo (default tag 3.9.0)
./scripts/build-android.sh arm64-v8a
```

Artifacts install under `build/android/arm64-v8a/install`:

```
include/mujoco/*.h
lib/libmujoco.so
lib/cmake/mujoco/mujocoConfig.cmake
```

The version is pinned by `MUJOCO_REF` (default `3.9.0`, matching the desktop
`mujoco` wheel used for numerical reference). Override:

```bash
MUJOCO_REF=3.2.7 ./scripts/fetch-mujoco.sh
```

## Use from an Android CMake project

```cmake
set(MUJOCO_ROOT /path/to/mujoco-android/build/android/arm64-v8a/install)
find_package(mujoco CONFIG PATHS "${MUJOCO_ROOT}")        # mujoco::mujoco
# or point at headers + lib directly:
#   ${MUJOCO_ROOT}/include  and  ${MUJOCO_ROOT}/lib/libmujoco.so
```

Use `c++_shared` consistently in the app and this project, and push
`libmujoco.so` + `libc++_shared.so` next to your binary on the device.

## Scope

Core engine only: model loading (`mj_loadXML`), `mj_kinematics`, `mj_jacBody`,
`mj_integratePos`, dynamics, etc. No on-device rendering (`mjr_*` symbols are
present via MuJoCo's runtime GL loader but are never required for kinematics).

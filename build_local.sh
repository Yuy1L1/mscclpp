#!/usr/bin/env bash

set -euo pipefail

SCRIPT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
SRC_DIR="${SCRIPT_DIR}"
INSTALL_DIR="${1:-${SCRIPT_DIR}/../../build_mscclpp}"
BUILD_DIR="${2:-${SCRIPT_DIR}/../../.build/mscclpp}"
CMAKE_BIN="${CMAKE:-}"
BUILD_TYPE="${BUILD_TYPE:-Release}"
GPU_ARCHS="${MSCCLPP_GPU_ARCHS:-}"
FORCE_DISABLE_NVLS="${MSCCLPP_FORCE_DISABLE_NVLS:-1}"
EXTRA_CUDA_FLAGS=()

if [[ -z "${CMAKE_BIN}" ]]; then
  if command -v cmake >/dev/null 2>&1; then
    CMAKE_BIN=$(command -v cmake)
  elif command -v cmake3 >/dev/null 2>&1; then
    CMAKE_BIN=$(command -v cmake3)
  else
    CMAKE_BIN=$(find "${HOME}/.cache/uv/archive-v0" -type f -path '*/cmake/data/bin/cmake' 2>/dev/null | tail -n 1 || true)
  fi
fi

if [[ -z "${CMAKE_BIN}" || ! -x "${CMAKE_BIN}" ]]; then
  echo "Unable to locate a usable cmake binary. Set CMAKE=/path/to/cmake." >&2
  exit 1
fi

mkdir -p "${INSTALL_DIR}" "${BUILD_DIR}"

cmake_args=(
  -S "${SRC_DIR}"
  -B "${BUILD_DIR}"
  -G Ninja
  -DCMAKE_BUILD_TYPE="${BUILD_TYPE}"
  -DCMAKE_INSTALL_PREFIX="${INSTALL_DIR}"
  -DMSCCLPP_BYPASS_GPU_CHECK=ON
  -DMSCCLPP_USE_CUDA=ON
  -DMSCCLPP_USE_IB=OFF
  -DMSCCLPP_BUILD_PYTHON_BINDINGS=OFF
  -DMSCCLPP_BUILD_TESTS=OFF
  -DMSCCLPP_BUILD_EXT_NCCL=OFF
  -DMSCCLPP_BUILD_EXT_COLLECTIVES=OFF
)

if [[ "${FORCE_DISABLE_NVLS}" == "1" ]]; then
  cmake_args+=(-DCMAKE_CXX_FLAGS=-DMSCCLPP_FORCE_DISABLE_NVLS=1)
  EXTRA_CUDA_FLAGS+=("-DMSCCLPP_FORCE_DISABLE_NVLS=1")
fi

if [[ -x /usr/bin/g++ ]]; then
  cmake_args+=(-DCMAKE_CUDA_HOST_COMPILER=/usr/bin/g++)
  EXTRA_CUDA_FLAGS+=("--compiler-options=-B/usr/bin")
fi

if [[ ${#EXTRA_CUDA_FLAGS[@]} -gt 0 ]]; then
  cmake_args+=(-DCMAKE_CUDA_FLAGS="${EXTRA_CUDA_FLAGS[*]}")
fi

if [[ -n "${GPU_ARCHS}" ]]; then
  cmake_args+=(-DMSCCLPP_GPU_ARCHS="${GPU_ARCHS}")
fi

"${CMAKE_BIN}" "${cmake_args[@]}"
"${CMAKE_BIN}" --build "${BUILD_DIR}" --parallel
"${CMAKE_BIN}" --install "${BUILD_DIR}"

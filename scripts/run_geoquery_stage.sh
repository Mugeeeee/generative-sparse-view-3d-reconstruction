#!/usr/bin/env bash
# Reconstructed from archived experiment commands; run on Linux/CUDA.
set -euo pipefail

if [ "$#" -lt 3 ]; then
    echo "Usage: $0 <base|control|round1|one_final|two_final> <scene_dir> <result_dir> [checkpoint]"
    exit 1
fi
STAGE="$1"
SCENE="$(realpath "$2")"
mkdir -p "$3"
OUTPUT="$(realpath "$3")"
START_CKPT="${4:-}"
PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
GQ_REPO="${GQ_REPO:-$PROJECT_ROOT/third_party/repos/GeoQuery}"
GQPY="${GQPY:-python}"
: "${GQCKPT:?Set GQCKPT to the local GeoQuery checkpoint}"
: "${DEPTH_ROOT:?Set DEPTH_ROOT to the prepared reference-depth root}"
: "${SD_TURBO_PATH:?Set SD_TURBO_PATH to the local SD-Turbo directory}"

case "$STAGE" in
    base)      MAX_STEPS=3000; FIX_STEP=999999 ;;
    control)   MAX_STEPS=7000; FIX_STEP=999999 ;;
    round1)    MAX_STEPS=6000; FIX_STEP=3000 ;;
    one_final) MAX_STEPS=7000; FIX_STEP=999999 ;;
    two_final) MAX_STEPS=7000; FIX_STEP=6000 ;;
    *) echo "Unknown stage: $STAGE"; exit 1 ;;
esac
CKPT_ARGS=()
if [ "$STAGE" != base ]; then
    [ -f "$START_CKPT" ] || { echo "Missing input checkpoint: $START_CKPT"; exit 1; }
    CKPT_ARGS=(--ckpt "$(realpath "$START_CKPT")")
fi
[ -f "$GQCKPT" ] || { echo "Missing GeoQuery checkpoint"; exit 1; }
[ -d "$SCENE/images" ] && [ -d "$SCENE/sparse/0" ] || {
    echo "Scene needs images/ and sparse/0/"; exit 1;
}
export CUDA_VISIBLE_DEVICES="${GPU:-0}"
export CUDA_HOME="${CUDA_HOME:-/usr/local/cuda-12.2}"
export PATH="$CUDA_HOME/bin:$PATH"
export TORCH_CUDA_ARCH_LIST="${TORCH_CUDA_ARCH_LIST:-8.6}"
export MAX_JOBS="${MAX_JOBS:-4}"
export HF_HUB_OFFLINE=1 TRANSFORMERS_OFFLINE=1 TOKENIZERS_PARALLELISM=false
export PYTORCH_CUDA_ALLOC_CONF="${PYTORCH_CUDA_ALLOC_CONF:-expandable_segments:True}"
cd "$GQ_REPO"
"$GQPY" examples_geoquery/gsplat/train_geoquery_gsplat.py default \
    --data-dir "$SCENE" --data-factor 4 --result-dir "$OUTPUT" \
    --test-every 8 --n-views 10 --dataset-type dl3dv \
    --no-normalize-world-space --low-res-only --window-size 3 \
    --geoquery-ckpt "$GQCKPT" --depth-dir "$DEPTH_ROOT" \
    "${CKPT_ARGS[@]}" --max-steps "$MAX_STEPS" \
    --eval-steps "$MAX_STEPS" --save-steps "$MAX_STEPS" \
    --fix-steps "$FIX_STEP"

#!/bin/bash
# E0-zeroshot: evaluate raw Qwen2-VL-2B (no training) as a retriever on the 10-dataset suite.
# Usage: bash experiments/visdoc_project/eval_E0_zeroshot.sh
set -e
set -o pipefail   # without this, `python ... | tee` hides eval.py failures (exit code comes from tee)
export HF_ENDPOINT=${HF_ENDPOINT:-https://hf-mirror.com}

EVAL_ROOT=${EVAL_ROOT:-/root/autodl-tmp/MMEB-V3}
OUT=${OUT:-$HOME/experiments/E0_zeroshot}
mkdir -p "$OUT"

CUDA_VISIBLE_DEVICES=0 python eval.py \
    --model_name Qwen/Qwen2-VL-2B-Instruct \
    --model_backbone qwen2_vl \
    --pooling eos \
    --normalize true \
    --per_device_eval_batch_size 8 \
    --dataset_config experiments/visdoc_project/eval_visdoc10.yaml \
    --encode_output_path "$OUT" \
    --data_basedir "$EVAL_ROOT" \
    2>&1 | tee -a "$OUT/eval.log"

echo "Scores written under $OUT/*_score.json"

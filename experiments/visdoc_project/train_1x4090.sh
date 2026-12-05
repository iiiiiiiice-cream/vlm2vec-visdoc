#!/bin/bash
# E1 (random in-batch negatives): LoRA fine-tune Qwen2-VL-2B on VisDoc mix, single 4090 24GB.
# Adapted from experiments/public/train/train_v2-qwen2vl-2B.sh (8xH100 -> 1x4090).
#
# Usage on the rented machine:
#   bash experiments/visdoc_project/train_1x4090.sh
# Smoke test (200 steps):  MAX_STEPS=200 bash experiments/visdoc_project/train_1x4090.sh
#
# Env overrides: OUTPUT_ROOT, VISDOC_DATA_DIR, MAX_STEPS, EXP_TAG

set -e

OUTPUT_ROOT=${OUTPUT_ROOT:-/root/autodl-fs/experiments}
VISDOC_DATA_DIR=${VISDOC_DATA_DIR:-/root/autodl-tmp}
MAX_STEPS=${MAX_STEPS:-5000}
EXP_TAG=${EXP_TAG:-E1_random}
# datasets arrow cache is ~1x the parquet size (44G): must live on the big file storage,
# not ~/.cache (system disk 30G) or the data disk (holds the raw parquet already).
export HF_DATASETS_CACHE=${HF_DATASETS_CACHE:-/root/autodl-fs/hf_cache/datasets}
export TMPDIR=${TMPDIR:-/root/autodl-fs/visdoc_tmp}
mkdir -p "$HF_DATASETS_CACHE" "$TMPDIR"

export HF_ENDPOINT=${HF_ENDPOINT:-https://hf-mirror.com}
export WANDB_DISABLED=${WANDB_DISABLED:-true}
export TOKENIZERS_PARALLELISM=false

EXP_NAME=Qwen2VL2B.visdoc.lora16.BS64.GCq4p4.T002.lr5e5.step${MAX_STEPS}.${EXP_TAG}
EXP_DIR=$OUTPUT_ROOT/$EXP_NAME
mkdir -p "$EXP_DIR"

echo "EXP_DIR=$EXP_DIR"
echo "VISDOC_DATA_DIR=$VISDOC_DATA_DIR"

# Single GPU: plain python, NOT torchrun. torchrun's distributed env vars trip an
# accelerate-1.6 state bug (AcceleratorState._reset_state AttributeError in Trainer init).
# CUDA_VISIBLE_DEVICES=0 torchrun --nproc_per_node=1 --master_port=2207 --max_restarts=0 train.py \
CUDA_VISIBLE_DEVICES=0 python train.py \
    --lora --lora_r 16 --lora_alpha 64 \
    --model_name Qwen/Qwen2-VL-2B-Instruct \
    --bf16 --pooling eos --normalize True --temperature 0.02 \
    --dataloader_num_workers 4 \
    --dataset_config experiments/visdoc_project/train_data.yaml \
    --run_name "$EXP_NAME" --output_dir "$EXP_DIR" \
    --grad_cache True \
    --per_device_train_batch_size 64 \
    --gc_q_chunk_size 4 --gc_p_chunk_size 4 \
    --homogeneous_batch_size_per_device 32 \
    --lr_scheduler_type linear --learning_rate 5e-5 \
    --max_steps "$MAX_STEPS" --warmup_steps 100 \
    --save_steps 100 --logging_steps 5 \
    --save_safetensors True --remove_unused_columns False \
    --resume_from auto \
    2>&1 | tee -a "$EXP_DIR/train.log"

# If OOM: drop per_device_train_batch_size to 32, gc chunks to 2, homogeneous to 16.
# Effective contrastive batch = per_device x nproc = 64 in-batch negatives.

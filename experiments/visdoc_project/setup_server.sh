#!/bin/bash
# One-shot server bootstrap for the VisDoc project (run INSIDE the cloned repo root).
# Downloads are server-side: zero cost on your local network quota.
#   - training data: colpali_train_set from ModelScope (domestic, fast)
#   - eval data:     visdoc archives from VLM2Vec/MMEB-V3 via hf-mirror
# Usage: bash experiments/visdoc_project/setup_server.sh
set -e

export HF_ENDPOINT=${HF_ENDPOINT:-https://hf-mirror.com}
DATA_ROOT=${DATA_ROOT:-/root/autodl-tmp}
EVAL_ROOT=${EVAL_ROOT:-$DATA_ROOT/MMEB-V3}  # eval archives are 35G+: must live on the data disk
export DATA_ROOT EVAL_ROOT
mkdir -p "$DATA_ROOT" "$EVAL_ROOT"

echo "==> Step 0: environment check"
nvidia-smi | head -12
python -V
pip list 2>/dev/null | grep -Ei "torch|transformers|peft|modelscope|huggingface" || true

echo "==> Step 1: python deps"
source /etc/network_turbo 2>/dev/null || true   # AutoDL academic acceleration for github/pip
pip install -q modelscope "huggingface_hub[cli]" -i https://pypi.tuna.tsinghua.edu.cn/simple || true

# flash-attn MUST come from a prebuilt wheel matching the image's torch/cuda/python.
# Plain `pip install flash-attn` grabs a wheel compiled against a DIFFERENT torch
# (e.g. torch2.4 wheel on a torch2.5 image -> undefined-symbol crash at import),
# so pin the exact local-version tag derived from the running torch.
echo "torch/cuda in image:"; python -c "import torch; print(torch.__version__, torch.version.cuda)"
FA_VER=2.8.3.post2
TORCH_MM=$(python -c "import torch; print('.'.join(torch.__version__.split('+')[0].split('.')[:2]))")
CU_MAJOR=$(python -c "import torch; print(torch.version.cuda.split('.')[0])")
ABI=$(python -c "import torch; print('TRUE' if torch.compiled_with_cxx11_abi() else 'FALSE')")
PYTAG=$(python -c "import sys; print(f'cp{sys.version_info.major}{sys.version_info.minor}')")
FA_WHL_URL="https://github.com/Dao-AILab/flash-attention/releases/download/v${FA_VER}/flash_attn-${FA_VER}+cu${CU_MAJOR}torch${TORCH_MM}cxx11abi${ABI}-${PYTAG}-${PYTAG}-linux_x86_64.whl"
if python -c "import flash_attn" 2>/dev/null; then
  echo "flash-attn already importable, skip install"
else
  echo "installing wheel: $FA_WHL_URL"
  # pip's find-links path rejects these wheels (filename local-version vs metadata
  # mismatch in the release), so fetch the file directly and install it.
  # NOTE: the saved filename must keep the full wheel name or pip refuses it.
  FA_WHL_FILE="/tmp/$(basename "$FA_WHL_URL")"
  wget -c -O "$FA_WHL_FILE" "$FA_WHL_URL" && \
    pip install "$FA_WHL_FILE" || \
    echo "!! flash-attn wheel install failed - STOP and paste this to Claude before continuing"
fi
python -c "import flash_attn; print('flash_attn OK', flash_attn.__version__)" || \
  echo "!! flash_attn import failed - STOP and paste this to Claude before continuing"
# decord (video-only dep) has no py3.12 wheel and is unused in this VisDoc project
sed '/^decord/d' requirements.txt > /tmp/req_nodecord.txt
pip install -q -r /tmp/req_nodecord.txt -i https://pypi.tuna.tsinghua.edu.cn/simple
# repo pins numpy==1.26.4 but the image's datasets 5.x needs pyarrow>=21, and pyarrow>=21
# requires numpy>=2 for interop (pyarrow 16 works with 1.26 but datasets 5 needs >=21).
# torch 2.5.1 / transformers 4.52.3 both support numpy 2 -> upgrade numpy after requirements.
pip install -q "numpy>=2" "pyarrow>=21" -i https://pypi.tuna.tsinghua.edu.cn/simple
# functional import check: fail fast instead of discovering breakage during eval
python - <<'PY' || exit 1
import numpy as np
import pyarrow as pa
import datasets
from datasets import Dataset

print("numpy:", np.__version__)
print("pyarrow:", pa.__version__)
print("datasets:", datasets.__version__)

print("JSON type:", pa.json_())
print("Dataset:", Dataset.from_dict({"x": [1, 2, 3]})[:])
print("NumPy conversion:", pa.array(np.array([1, 2, 3])).to_numpy())
print("Dependency check passed")
PY
python -m pip check || echo "pip check reported conflicts - review before training"

# requirements.txt is incomplete vs the import chain: eval.py pulls in all-modality
# dataset modules that import torchaudio/soundfile/decord/lightning at module level.
# Something in requirements.txt also upgrades torch (quiet mode hid it), which breaks
# the flash-attn wheel and torchaudio ABI -> pin the whole trio back to the image's
# original cu124 stack AFTER all other installs.
IDX=https://download.pytorch.org/whl/cu124
pip install -q torch==2.5.1 torchvision==0.20.1 torchaudio==2.5.1 --index-url $IDX || \
  echo "!! torch trio reinstall failed - STOP and paste this to Claude"
pip install -q soundfile lightning imageio -i https://pypi.tuna.tsinghua.edu.cn/simple
# decord has no cp312 wheel; --only-binary makes pip fail fast instead of a doomed source build.
# The import chain only needs the names to exist (visdoc never touches video at runtime).
if ! pip install -q decord --only-binary :all: -i https://pypi.tuna.tsinghua.edu.cn/simple; then
  SP=$(python -c 'import site; print(site.getsitepackages()[0])')
  cat > "$SP/decord.py" <<'EOF'
class VideoReader:
    pass

def cpu():
    return 0
EOF
  echo "decord not installable on py3.12 - wrote import stub at $SP/decord.py (visdoc-only)"
fi
python -c "import src.data; print('src.data import chain OK')" || \
  echo "!! data import chain broken - STOP and paste this to Claude"
unset http_proxy https_proxy 2>/dev/null || true   # back to direct for domestic mirrors

echo "==> Step 2: training data (colpali_train_set, ~47GB, ModelScope)"
if [ ! -f "$DATA_ROOT/colpali_train_set/data/train-00081-of-00082.parquet" ]; then
    ok=0; i=1
    while [ $ok -eq 0 ] && [ $i -le 8 ]; do
        modelscope download --dataset vidore/colpali_train_set --local_dir "$DATA_ROOT/colpali_train_set" && ok=1 || { echo "retry $i failed"; sleep 20; i=$((i+1)); }
    done
    [ $ok -eq 1 ] && echo "colpali OK" || echo "colpali FAILED - rerun this script later (resumable)"
else
    echo "colpali already present, skip"
fi

echo "==> Step 3: eval data (visdoc archives; official HF via academic acceleration)"
source /etc/network_turbo 2>/dev/null || true
export HF_ENDPOINT=https://huggingface.co HF_HUB_DISABLE_XET=1
mkdir -p "$EVAL_ROOT"
ok=0; i=1
while [ $ok -eq 0 ] && [ $i -le 6 ]; do
  hf download VLM2Vec/MMEB-V3 --repo-type dataset --local-dir "$EVAL_ROOT" --include "visdoc*" && ok=1 || { echo "--- eval download attempt $i failed, retry in 15s ---"; sleep 15; i=$((i+1)); }
done
[ $ok -eq 1 ] && echo "eval download OK" || echo "eval download FAILED after retries - rerun script later (resumable)"
unset http_proxy https_proxy 2>/dev/null || true

echo "==> Step 4: materialize visdoc eval layout only (other modalities not downloaded)"
python - <<'PY'
from pathlib import Path
import os, sys
sys.path.insert(0, "experiments/public/data")
from dataset_setup_v3 import prepare_visdoc_tasks
prepare_visdoc_tasks(Path(os.environ["EVAL_ROOT"]).resolve())
print("[done] visdoc-tasks materialized")
PY

echo "==> Step 5: sanity summary"
du -sh "$DATA_ROOT"/* 2>/dev/null
echo "DATA_ROOT=$DATA_ROOT"
echo "Bootstrap done. Next: bash experiments/visdoc_project/eval_E0_zeroshot.sh"

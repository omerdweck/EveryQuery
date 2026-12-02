#!/bin/bash
# Quick sanity check: torch sees the GPU, bf16 works, and the fixture end-to-end
# generate -> train -> predict chain passes.   sbatch slurm/gpu_check.sbatch
#SBATCH --job-name=eq_gpu_check
#SBATCH --partition=main
#SBATCH --time=0-01:00:00
#SBATCH --gpus=rtx_3090:1
#SBATCH --cpus-per-task=6
#SBATCH --mem=24G
#SBATCH --output=/home/omerdw/final_project/EveryQuery/slurm/logs/%x-%j.out

set -euo pipefail
cd /home/omerdw/final_project/EveryQuery
source env.sh

nvidia-smi --query-gpu=name,driver_version,memory.total --format=csv
python - <<'EOF'
import torch
print("torch", torch.__version__, "cuda", torch.version.cuda)
print("cuda available:", torch.cuda.is_available())
d = torch.cuda.get_device_name(0)
print("device:", d, "capability:", torch.cuda.get_device_capability(0), "bf16:", torch.cuda.is_bf16_supported())
x = torch.randn(1024, 1024, device="cuda", dtype=torch.bfloat16)
print("bf16 matmul ok:", (x @ x).float().abs().mean().item() > 0)
EOF

python -m pytest tests/multitask tests/test_conditional_multitask_cli.py -m "slow or not slow" -q -p no:cacheprovider

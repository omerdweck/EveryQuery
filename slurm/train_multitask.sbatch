#!/bin/bash
# Train the EQ-multitask model on the BGU SLURM cluster.
#   sbatch slurm/train_multitask.sbatch                       # defaults below
#   sbatch slurm/train_multitask.sbatch trainer.logger=false  # extra args go to EQ_train as Hydra overrides
#
# Notes for this cluster:
# - One GPU per job without IT approval; the config already uses trainer.devices=1.
# - The config trains in bf16-mixed, which needs an Ampere-or-newer card (rtx_3090, rtx_4090,
#   rtx_6000, rtx_pro_6000, l40s).  gtx_1080 / rtx_2080 have no bf16: avoid them, or pass
#   trainer.precision=16-mixed.
# - >60G RAM needs IT approval.  cpus-per-task covers datamodule.num_workers=8 plus the main process.

#SBATCH --job-name=eq_train
#SBATCH --partition=main
#SBATCH --time=3-00:00:00
#SBATCH --gpus=rtx_3090:1
#SBATCH --cpus-per-task=10
#SBATCH --mem=48G
#SBATCH --output=/home/omerdw/final_project/EveryQuery/slurm/logs/%x-%j.out

set -euo pipefail
cd /home/omerdw/final_project/EveryQuery
source env.sh

echo "host=$(hostname) job=$SLURM_JOB_ID"
nvidia-smi --query-gpu=name,driver_version,memory.total --format=csv
python -c 'import torch; print("torch", torch.__version__, "cuda", torch.version.cuda, "available", torch.cuda.is_available())'

LOGGER_ARGS=()
if [[ -z "${WANDB_ENTITY:-}" ]]; then
	# No W&B configured: log to CSV under <run>/loggers instead.
	LOGGER_ARGS=('~trainer.logger' '+trainer.logger={_target_: lightning.pytorch.loggers.CSVLogger, save_dir: ${trainer.default_root_dir}/loggers}')
fi

ONTOLOGY_ARGS=()
if [[ -d "$ONTOLOGY_DIR" ]]; then
	ONTOLOGY_ARGS=("lightning_module.model.ontology_dir=$ONTOLOGY_DIR")
fi

srun EQ_train --config-name=conditional_multitask_ar_config \
	output_dir="$TRAINING_OUTPUT_DIR" \
	datamodule.config.tensorized_cohort_dir="$TENSORIZED_COHORT_DIR" \
	datamodule.config.task_labels_dir="$MULTITASK_TASKS_DIR" \
	datamodule.num_workers=$((SLURM_CPUS_PER_TASK - 2)) \
	"${ONTOLOGY_ARGS[@]}" \
	"${LOGGER_ARGS[@]}" \
	"$@"

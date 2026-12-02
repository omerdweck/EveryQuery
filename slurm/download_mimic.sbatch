#!/bin/bash
# Download MIMIC-IV (hosp + icu) from PhysioNet onto the cluster.
# Needs PhysioNet credentials in ~/.netrc (chmod 600):
#     machine physionet.org login <USERNAME> password <PASSWORD>
#   sbatch slurm/download_mimic.sbatch            # default version 3.1
#   sbatch slurm/download_mimic.sbatch 2.2        # another version
# Safe to resubmit: wget -c -N resumes and skips files that are already complete.
#SBATCH --job-name=mimic_dl
#SBATCH --partition=cpu
#SBATCH --time=1-00:00:00
#SBATCH --cpus-per-task=2
#SBATCH --mem=4G
#SBATCH --output=/home/omerdw/final_project/EveryQuery/slurm/logs/%x-%j.out

set -euo pipefail
VERSION="${1:-3.1}"
DEST="/home/omerdw/final_project/data/raw/mimiciv"
mkdir -p "$DEST"
cd "$DEST"

if [[ ! -f "$HOME/.netrc" ]] || ! grep -q physionet.org "$HOME/.netrc"; then
	echo "Missing physionet.org entry in ~/.netrc" >&2
	exit 1
fi

wget -r -N -c -np -nH --cut-dirs=2 --no-verbose \
	--reject "index.html*" \
	"https://physionet.org/files/mimiciv/${VERSION}/"

echo "Verifying checksums..."
cd "$DEST/${VERSION}"
sha256sum -c SHA256SUMS.txt --quiet && echo "All checksums OK"
du -sh "$DEST/${VERSION}"

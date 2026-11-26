#!/bin/bash
#SBATCH --job-name=ahds-formative
#SBATCH --account=sscm040064
#SBATCH --partition=teach_cpu
#SBATCH --cpus-per-task=1
#SBATCH --mem=2G
#SBATCH --time=03:00:00
#SBATCH --output=logs/slurm-%j.out

# 从项目目录用 sbatch 提交，让相对路径指向这个项目的代码和数据。
cd "${SLURM_SUBMIT_DIR:?请从项目目录用 sbatch 提交此脚本}" || exit 1

# 让计算节点上的 Bash 能使用你安装在 $WORK 下的 Conda。
source "$WORK/miniforge3/etc/profile.d/conda.sh" || exit 1

# 让 Snakemake 和 R 使用 formative 项目自己的软件环境。
conda activate "$WORK/miniforge3/envs/ahds_formative" || exit 1

# 用一个核心执行流程，并重做 Snakemake 识别出的未完成步骤。
snakemake --cores 1 --rerun-incomplete

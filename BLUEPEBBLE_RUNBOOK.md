# AHDS formative 在 BluePebble 上的运行记录

这次练习把老师提供的身体测量、加速度计和人口学数据处理流程迁移到 BluePebble。`Snakefile` 根据文件依赖安排 Bash 和 R 脚本，Slurm 给整个流程分配计算节点。目标输出是 `data/derived/body_measurements.csv`，其中包括由 `make_sample` 生成的样本标记和人口学信息。

**本次进度（2026 年 11 月 26 日）**。预演通过，Snakemake 列出了六条处理规则和一条汇总规则。最近一次检查时，Slurm 作业 `20447758` 已运行约 2 小时，日志显示加速度计检查进入第三遍扫描，最终 CSV 尚未生成。保存于 GitHub 的提交脚本已通过 Bash 语法检查。这次运行由终端中的 `sbatch --wrap` 启动，保存版脚本的实际提交仍待验证。

## 从终端复现

1. **连接并取得代码。** 用 VS Code Remote SSH 连接 BluePebble。在远程终端执行 `git clone --branch week-7 <你的 fork 地址> "$WORK/ahds-formative"`，然后执行 `cd "$WORK/ahds-formative"`。`<你的 fork 地址>` 要替换成仓库的 HTTPS 或 SSH 克隆地址。`week-7` 保留了本次练习的起始代码和新增的提交脚本。
2. **准备软件。** 如果 Miniforge 已安装在 `$WORK/miniforge3`，运行 `source "$WORK/miniforge3/etc/profile.d/conda.sh"`，让 Bash 能调用 Conda。首次设置时，在项目目录执行 `conda env create --file ahds_formative_environment.yml --prefix "$WORK/miniforge3/envs/ahds_formative"`。用 `conda activate "$WORK/miniforge3/envs/ahds_formative"` 激活环境，再用 `snakemake --version` 检查能否启动。本次显示 `9.27.2`。
3. **准备输入和输出目录。** 在远程项目目录执行 `mkdir -p data/original data/derived/accel logs`。从课程资料取得 `BMX_D.csv` 和 `accel.zip`。在 Mac 本地终端用 `scp` 传文件，将 CSV 放到远程项目的 `data/original/`，将 ZIP 放到 `data/`。回到 BluePebble 执行 `unzip -qn data/accel.zip -d data/original/`。确认 `data/original/accel/` 里有 `accel-*.txt`。最后把 CDC 的人口学文件保存为 `data/original/DEMO_D.XPT`，文件扩展名使用大写。 [CDC 的 DEMO_D 数据页](https://wwwn.cdc.gov/Nchs/Data/Nhanes/Public/2005/DataFiles/DEMO_D.htm)

   在 Mac 终端里，`scp` 的写法是 `scp 本地文件 BluePebble:远程目录/`。用远程终端的 `pwd` 可以查出项目目录的绝对路径。

   在 BluePebble 项目根目录，可以直接下载第三份输入：

   ```bash
   # 保存为 Snakefile 指定的文件名，Linux 路径区分大小写。
   curl -fL -o data/original/DEMO_D.XPT https://wwwn.cdc.gov/Nchs/Data/Nhanes/Public/2005/DataFiles/DEMO_D.xpt
   ```

4. **预演。** 在 BluePebble 项目目录执行 `snakemake -n`。看到 `Job stats` 且没有 `MissingInputException`，就说明 Snakemake 能找到外部输入并排出任务。读 `Snakefile` 时可以从最终输出往回找。例如，`merge_data` 要读 `sample.csv`，所以 `make_sample` 必须先完成。
5. **提交到计算节点。** 在 [submit_analysis.sh](submit_analysis.sh) 中确认 `#SBATCH --account` 是自己的课程项目号。脚本使用 `teach_cpu` 队列，申请 1 核、2 GB 内存和最多 3 小时。确认 `logs/` 已建立后，从项目根目录运行 `sbatch submit_analysis.sh`。记下 `Submitted batch job` 后的编号。单核作业里，Snakemake 按依赖逐步执行。
6. **查状态和输出。** 执行 `sacct -j <作业编号> --format=JobID,State,Elapsed,ExitCode`，用数字替换占位符。主作业显示 `COMPLETED` 和 `0:0` 后，用 `ls -lh data/derived/body_measurements.csv` 检查最终文件。各步骤的日志在 `logs/`，Slurm 总日志按作业编号保存为 `logs/slurm-<作业编号>.out`。

## 这次遇到的问题与解决办法

| 现象 | 如何定位 | 如何处理 |
| --- | --- | --- |
| `conda: command not found` | Conda 已装在 `$WORK/miniforge3`，当前 Bash 找不到它 | 读取 `conda.sh`，让当前终端能调用 Conda |
| `EnvironmentFileNotFound` | 终端当时在个人主目录，YAML 在项目目录 | 用 `cd` 进入项目目录后重新创建环境 |
| `MissingInputException` | 预演先后指出缺少 `BMX_D.csv` 和 `DEMO_D.XPT` | 把输入放到报错指定的位置，再次预演 |
| `TIMEOUT` | 首次作业在 30 分钟上限处被停止，日志停在 `check_accel_data` 的第一次全量扫描 | 确认队列上限后，把重跑时间上限调到 3 小时 |
| `LockException` | 第二次作业启动后遇到项目锁，很可能是上次超时后遗留的 | 用 `squeue -u "$USER"` 检查活跃作业，确认也没有其他终端在运行同一目录后，执行 `snakemake --unlock`。重提时用 `--rerun-incomplete`，并在这次恢复中用 `--forcerun check_accel_data` 明确重做中断的规则 |

## 代码来源与操作记录

课程仓库提供 `Snakefile`、分析脚本和 Conda 清单。练习中由我在 BluePebble 终端执行克隆、传输数据、预演、提交和排查。AI 协助解释错误、组织运行步骤，并整理了 `submit_analysis.sh` 和本运行记录。GitHub fork 保存代码及文档版本，Slurm 和项目输出目录记录实际运行结果。

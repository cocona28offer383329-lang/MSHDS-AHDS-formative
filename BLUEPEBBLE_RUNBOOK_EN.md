# Running the AHDS formative workflow on BluePebble

[Chinese version](BLUEPEBBLE_RUNBOOK.md)

This practice project runs a course-provided workflow on BluePebble. The workflow checks body measurement and accelerometer files, creates a sample table, and merges it with demographic data. The main output is `data/derived/body_measurements.csv`.

[Snakefile](Snakefile) tells Snakemake which files each step reads and produces. [submit_analysis.sh](submit_analysis.sh) asks Slurm for computing resources, activates the Conda environment, and starts Snakemake on a compute node. For example, `merge_data` needs `sample.csv`, so Snakemake runs `make_sample` first.

## Terminal steps

1. **Connect and get the code.** Connect to BluePebble with VS Code Remote SSH. In the remote terminal, run `git clone --branch week-7 FORK_URL "$WORK/ahds-formative"`, replacing `FORK_URL` with the HTTPS or SSH clone URL for your fork. Then run `cd "$WORK/ahds-formative"`.
2. **Set up the software.** With Miniforge installed at `$WORK/miniforge3`, run `source "$WORK/miniforge3/etc/profile.d/conda.sh"` so Bash can use Conda. To create the project environment for the first time, run `conda env create --file ahds_formative_environment.yml --prefix "$WORK/miniforge3/envs/ahds_formative"`. Activate it with `conda activate "$WORK/miniforge3/envs/ahds_formative"`. Check that `snakemake --version` prints a version. This run used `9.27.2`.
3. **Prepare the data.** On BluePebble, run `mkdir -p data/original data/derived/accel logs`. Get `BMX_D.csv` and `accel.zip` from the course materials. In the Mac terminal, use `scp LOCAL_FILE BluePebble:REMOTE_DIRECTORY/`, replacing the placeholders with the actual paths. Put `BMX_D.csv` in `data/original/` and `accel.zip` in `data/`. On BluePebble, run `unzip -qn data/accel.zip -d data/original/` and check that `data/original/accel/` contains files named `accel-*.txt`. Download the CDC demographic data with the command below. The uppercase `.XPT` matches the filename in the Snakefile. [CDC data documentation](https://wwwn.cdc.gov/Nchs/Data/Nhanes/Public/2005/DataFiles/DEMO_D.htm)

   ```bash
   curl -fL -o data/original/DEMO_D.XPT https://wwwn.cdc.gov/Nchs/Data/Nhanes/Public/2005/DataFiles/DEMO_D.xpt
   ```

4. **Preview the workflow.** From the project directory on BluePebble, run `snakemake -n`. A dry run that ends with `Job stats` and no missing-input error shows that Snakemake can plan the workflow. It does not execute the analysis scripts.
5. **Submit one Slurm job.** Set the account in `submit_analysis.sh` to your course Slurm account. From the project directory, run `sbatch submit_analysis.sh` and record the job number. The script requests one CPU core, 2 GB of memory, and a time limit of three hours in `teach_cpu`. Keep the `logs/` directory in place so Slurm can write its output.
6. **Check the result.** Run `sacct -j JOB_ID --format=JobID,State,Elapsed,ExitCode`, replacing `JOB_ID` with the job number. Read the main job row. When it shows `COMPLETED` with exit code `0:0`, check that `ls -lh data/derived/body_measurements.csv` lists the final file. The main Slurm log is `logs/slurm-JOB_ID.out`. The files in `logs/` also record individual workflow steps.

## Problems and fixes during the practice

| Problem | What happened | How it was handled |
| --- | --- | --- |
| `conda: command not found` | Bash could not find the Miniforge installation in the current session | Loaded `$WORK/miniforge3/etc/profile.d/conda.sh` |
| `EnvironmentFileNotFound` | Conda looked for the YAML file in the home directory | Changed to the project directory before creating the environment |
| `MissingInputException` | The dry run first reported `BMX_D.csv` and then `DEMO_D.XPT` missing | Placed both files at the paths shown in the errors and ran the preview again |
| `TIMEOUT` | The first job reached its 30-minute time limit during the full accelerometer check | Checked the queue limit and increased the requested time to three hours |
| `LockException` | The next job failed to lock the project, probably because the first job ended before Snakemake removed its lock | Checked for active jobs and made sure no other run was using the project, then ran `snakemake --unlock`. The recovery job used `--rerun-incomplete` and `--forcerun check_accel_data` to repeat the interrupted check |

## Status and contributions

On 26 November 2026, the dry run planned six processing rules and the `all` target. The latest check found Slurm job `20447758` still running after about two hours. It had reached the third scan of the accelerometer files, and `body_measurements.csv` had not been generated. The saved submission script passed a Bash syntax check. The running job was launched with `sbatch --wrap`, so a full run using the saved script is pending.

The course repository supplied the Snakefile, analysis scripts, and Conda environment file. I ran the setup, data transfer, dry runs, submissions, and troubleshooting commands. AI helped explain errors, prepare the submission script, and write the Chinese and English runbooks.

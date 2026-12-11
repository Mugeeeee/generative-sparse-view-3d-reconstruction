# GeoQuery experiment protocol and reproduction

This document describes the archived experiments, including limitations found
by inspecting the actual server training code. It does not claim full training
state restoration or an unseen-target-camera evaluation protocol.

## Code and prerequisites

Use the GeoQuery revision in `third_party/revisions.tsv` and apply the two
existing patches in `patches/`. The audited server changes contain exactly
the same substantive additions and deletions as these two patches. Other
server file differences were line-ending changes.

Install the dependencies described in `environment/README.md`. The upstream
gsplat example requires rmbrualla/pycolmap's SceneManager, not just the modern
pycolmap reconstruction API. The tested source revision was
`cc7ea4b7301720ac29287dbe450952511b32125e` from
https://github.com/rmbrualla/pycolmap. Keep incompatible pycolmap installations
in separate environments.

Prepare `images/` and `sparse/0/` using Omega initialization. Reference depths
must use the same geometry scale and image preprocessing as the initialization.
The tested loader layout is:

```text
DEPTH_ROOT/dl3dv/<scene-directory-name>/10_views/depth/<image-stem>.npy
```

The `dl3dv` loader option was used for all three scenes, including Waymo and
Re10k; it identifies the loader convention, not the original dataset source.
Verify that all eight training reference depths load before a full run.

## Staged commands

`scripts/run_geoquery_stage.sh` reconstructs the archived launch parameters.
It has not been rerun on a GPU after packaging. Run from this project root
on Linux. Set absolute paths appropriate to your machine:

```bash
export GQPY=/path/to/geoquery/environment/bin/python
export GQ_REPO=/path/to/GeoQuery
export GQCKPT=/path/to/geoquery_window_size3_down1.pkl
export SD_TURBO_PATH=/path/to/sd-turbo
export DEPTH_ROOT=/path/to/depths
export GPU=0
SCENE=/path/to/data/405841_omega_sparse10
OUT=/path/to/new_experiment_outputs

bash scripts/run_geoquery_stage.sh base "$SCENE" "$OUT/base3k"
BASE="$OUT/base3k/ckpts/ckpt_2999_rank0.pt"
bash scripts/run_geoquery_stage.sh control "$SCENE" "$OUT/control7k" "$BASE"
bash scripts/run_geoquery_stage.sh round1 "$SCENE" "$OUT/round1base6k" "$BASE"
ROUND1="$OUT/round1base6k/ckpts/ckpt_5999_rank0.pt"
bash scripts/run_geoquery_stage.sh one_final "$SCENE" "$OUT/one7k" "$ROUND1"
bash scripts/run_geoquery_stage.sh two_final "$SCENE" "$OUT/two7k" "$ROUND1"
```

Repeat with the other two scene directories. Historically DL3DV/Re10k reused
their original control run's 3k checkpoint; generating a new base checkpoint
does not promise identical numerical results. Use fresh output directories.

## What is actually shared and restored

The control and first-refinement branch start from identical Gaussian
parameters at step 2999. The final one-round and two-round branches start from
identical Gaussian parameters at step 5999. The upstream code restores splats
and starts its loop at the saved step, rather than saved step plus one.
Thus these branches execute 4001, 3001, and 1001 loop iterations, respectively.

Optimizer moments, learning-rate scheduler state, densification strategy
state, random generator state, generated-view data loaders and trajectory
state are not restored. Schedulers are recreated using each process's
`max_steps`. The control and refined histories therefore also differ in
restart boundaries and schedules. This is a shared-Gaussian-checkpoint
comparison, not a fully matched causal isolation of generation.

On the final one-round branch, first-round pseudo-images are not reloaded;
their effects remain in the Gaussian parameters. On the final two-round
branch, a new set of pseudo-images is generated and used. The experiment
does not maintain a persistent cumulative pseudo-image dataset across restarts.

## Target cameras and supervision

Each archived invocation passes exactly one `fix_steps` value. In this case,
the upstream refinement routine uses validation camera poses directly for
pseudo-image generation. The restored images are added as optimization
targets at these camera positions. The nearest reference RGB and depth are
selected from the training set in the audited refinement routine.

Consequently, target camera poses are known during refinement. Do not describe
this as evaluation on unseen camera positions. The inspected routine does not
use validation ground-truth RGB as its restoration reference. This observation
alone does not establish a training-only geometry protocol: Omega initialization
was performed on the selected ten-image set before the eight/two split, so
held-out images participated in joint geometry inference. Distinguish withheld
3DGS photometric supervision from training-only pose/depth estimation.

## Results and interpretation

The nine reported rows are in
`results/metrics/geoquery_three_scene_shared_checkpoint_ablation.csv`, with
validation statistics in `results/metrics/geoquery_stats/`. Checkpoints are
not included. The two generated rounds are cumulative refinement history,
subject to the restart behavior above.

Waymo and Re10k improve, while DL3DV loses PSNR and shows a small LPIPS gain.
These results describe this implementation and target-camera setting; they
do not establish that generation always improves general novel-view synthesis.

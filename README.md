# Generative Sparse-View 3D Reconstruction

This project studies 3D scene reconstruction from sparse input images. We compare classical COLMAP, VGGT, and VGGT-Omega for camera and geometry initialization, followed by 3D Gaussian Splatting (3DGS). We also evaluate GeoQuery as a generative refinement method for improving sparse-view reconstruction.

## Pipeline

1. Select sparse or dense input views.
2. Estimate camera poses and initial geometry using:
   - COLMAP
   - VGGT
   - VGGT-Omega
3. Export the reconstruction in COLMAP format.
4. Optimize a 3D Gaussian Splatting scene.
5. Evaluate novel-view synthesis using PSNR, SSIM, and LPIPS.
6. Optionally apply GeoQuery refinement and continue optimization.

## Main Findings

- COLMAP provides the strongest dense-view result when image overlap is sufficient.
- COLMAP may fail or register very few cameras in extremely sparse settings.
- VGGT and VGGT-Omega consistently initialize all sparse input views.
- VGGT-Omega generally performs better than VGGT in our sparse-view experiments.
- In the shared-checkpoint ablation, GeoQuery improves rendering on Waymo-405841 and Re10k-1. On DL3DV-2, one round slightly improves LPIPS while PSNR decreases; its benefit is scene dependent.

## Selected Results

### Dense 100-view experiment on scene 405841

| Initialization | PSNR | SSIM | LPIPS |
|---|---:|---:|---:|
| COLMAP | 30.1713 | 0.9071 | 0.2356 |
| VGGT | 21.3782 | 0.7444 | 0.4071 |
| VGGT-Omega | 23.3418 | 0.7894 | 0.3578 |

### Sparse 10-view experiment on scene 405841

| Initialization | PSNR | SSIM | LPIPS |
|---|---:|---:|---:|
| VGGT | 13.1243 | 0.5038 | 0.5126 |
| VGGT-Omega | 13.9969 | 0.5564 | 0.4930 |

### Sparse 20-view experiment on scene 405841

| Initialization | PSNR | SSIM | LPIPS |
|---|---:|---:|---:|
| VGGT | 17.4039 | 0.6227 | 0.4452 |
| VGGT-Omega | 18.1735 | 0.6292 | 0.4304 |

### Final GeoQuery ablation: three scenes, shared checkpoints

All variants use 10 selected views (8 training and 2 held-out views) and finish at 7k steps. The control and first-round branches share a 3k checkpoint; the one-round and two-round branches share a 6k checkpoint. Refinement is scheduled at 3k and, for two rounds, 6k.

| Scene | GeoQuery | PSNR | SSIM | LPIPS |
|---|---|---:|---:|---:|
| 405841 | 0 rounds | 13.173 | 0.4490 | 0.556 |
| 405841 | 1 round | 13.843 | 0.5003 | 0.538 |
| 405841 | 2 rounds | 14.577 | 0.5472 | 0.505 |
| DL3DV-2 | 0 rounds | 11.421 | 0.4792 | 0.250 |
| DL3DV-2 | 1 round | 11.042 | 0.4792 | 0.242 |
| DL3DV-2 | 2 rounds | 11.002 | 0.4777 | 0.247 |
| Re10k-1 | 0 rounds | 12.666 | 0.5487 | 0.192 |
| Re10k-1 | 1 round | 12.963 | 0.5586 | 0.183 |
| Re10k-1 | 2 rounds | 13.102 | 0.5620 | 0.183 |

Source: [final ablation CSV](results/metrics/geoquery_three_scene_shared_checkpoint_ablation.csv). Original validation statistics are in `results/metrics/geoquery_stats/`.

Protocol caveat: these runs share Gaussian checkpoints, not full optimizer or training state. Generated-view loaders are not restored across restarts, and refinement uses known validation camera poses. Omega geometry initialization also used all ten selected images before the photometric split. See [the audited protocol and reproduction commands](docs/geoquery_protocol.md) for details; these results should not be described as strict training-only novel-view evaluation or fully isolated causal gains from generation.

The older single-scene control and clean-run statistics remain in this repository as preliminary experiments. They are separate runs and must not be combined with the final shared-checkpoint table above.

Higher PSNR and SSIM are better. Lower LPIPS is better.

### Recorded runtime on Waymo-405841

Times are seconds. Total is initialization plus 30k training, including the
run's scheduled evaluation/checkpoint overhead but excluding downloads,
data preparation and separate final rendering/metrics. Missing timings are
marked `--`; a resume segment is not a complete training measurement.

| Views | Initializer | Initialization | Training to 30k | Recorded total |
|---:|---|---:|---:|---:|
| 100 | COLMAP | 405.84 | 2060.44 | 2466.28 |
| 100 | VGGT | 85.59 | -- | -- |
| 100 | VGGT-Omega | -- | 1974.58 | -- |
| 20 | VGGT | 35.56 | 2698.34 | 2733.90 |
| 20 | VGGT-Omega | 33.03 | 2087.55 | 2120.58 |
| 10 | VGGT | -- | 2502.86 | -- |
| 10 | VGGT-Omega | -- | 1865.63 | -- |

These are single-run observations, not controlled throughput benchmarks.
See [verified runtime CSV](results/metrics/runtime_verified.csv) and
[supplement provenance](docs/final_supplement.md).

## Qualitative Results

### Matched full-versus-sparse views

![Matched 100-view and 10-view comparison](results/figures/405841_full_vs_sparse_matched.png)

![Matched 100-view, 20-view and 10-view comparison](results/figures/405841_views100_20_10_matched.png)

The panels use identical original photographs. GT pixel arrays match across
configurations, but camera geometry was estimated separately. Photos were
withheld from direct Gaussian RGB supervision, not joint geometry inference.

### Sparse-view initialization comparison

![Sparse-view comparison](results/figures/405841_sparse10_comparison.png)

### Final GeoQuery results

![Three-scene shared-checkpoint ablation](results/figures/geoquery_three_scene_shared_ablation.png)

![Waymo shared-checkpoint comparison](results/figures/405841_geoquery_shared_ablation_comparison.png)

![DL3DV shared-checkpoint comparison](results/figures/dl3dv2_geoquery_shared_ablation_comparison.png)

![Re10k shared-checkpoint comparison](results/figures/re10k1_geoquery_shared_ablation_comparison.png)

## Repository Structure

    .
    ├── src/
    │   ├── vggt/
    │   └── vggt_omega/
    ├── patches/
    ├── scripts/
    ├── environment/
    ├── datasets/
    ├── results/
    │   ├── figures/
    │   └── metrics/
    ├── third_party/
    └── docs/

## Third-Party Dependencies

The project uses separately cloned upstream repositories:

- VGGT
- VGGT-Omega
- 3D Gaussian Splatting
- LightGlue
- GeoQuery

Their exact revisions are recorded in `third_party/revisions.tsv`.

Clone all repositories at the recorded revisions with:

    bash scripts/clone_dependencies.sh

They will be placed under `third_party/repos/`, which is excluded from Git.

## Model Weights

Model weights are not included because of their size and license conditions. Download them from the official project pages:

- VGGT
- VGGT-Omega
- GeoQuery
- SD-Turbo

The reconstruction scripts accept local checkpoint paths through `--checkpoint`. GeoQuery can load SD-Turbo from a local directory through the `SD_TURBO_PATH` environment variable.

## Dataset Setup

Raw datasets are not included. See `datasets/README.md` for expected directory layouts and official dataset sources.

The experiments use scenes from:

- Waymo Open Dataset
- DL3DV
- RealEstate10K

Users are responsible for following the original dataset licenses and access requirements.

## Offline Exporters

VGGT example:

    export VGGT_REPO=/path/to/vggt
    python src/vggt/demo_colmap_offline.py \
      --scene_dir /path/to/scene \
      --checkpoint /path/to/vggt_checkpoint.pt

VGGT-Omega example:

    export VGGT_REPO=/path/to/vggt
    export VGGT_OMEGA_REPO=/path/to/vggt-omega
    python src/vggt_omega/demo_colmap_omega_offline.py \
      --scene_dir /path/to/scene \
      --checkpoint /path/to/vggt_omega_checkpoint.pt \
      --conf_percentile 50 \
      --max_points 100000

Both exporters produce a COLMAP-compatible sparse reconstruction for subsequent 3DGS training.

## GeoQuery Patches

The files under `patches/` provide:

1. Offline SD-Turbo loading through `SD_TURBO_PATH`.
2. PyTorch 2.3 AMP compatibility for SoftSplat.

Apply them from the root of the cloned GeoQuery repository:

    git apply /path/to/project/patches/geoquery_offline_model.patch
    git apply /path/to/project/patches/geoquery_torch23_compat.patch

## Evaluation

GeoQuery staged reproduction: [docs/geoquery_protocol.md](docs/geoquery_protocol.md).

Installation notes and tested versions are in [environment/README.md](environment/README.md). The supplied shell scripts target Linux with NVIDIA CUDA GPUs.

Detailed metrics are available under `results/metrics/`, including:

- PSNR, SSIM, and LPIPS results
- Per-view evaluation results
- Camera trajectory ATE results
- GeoQuery ablation statistics

## Limitations

- Sparse-view reconstructions still contain floaters, blur, holes, and incomplete geometry.
- Evaluation sets are small in some sparse experiments.
- Results depend strongly on view selection and camera overlap.
- Generative refinement improves perceptual completeness but may introduce hallucinated content.
- Full training environments and large checkpoints are not distributed in this repository.

## License and Attribution

This repository contains project-specific scripts, patches, metrics, and figures. Third-party source code, model weights, and datasets remain subject to their original licenses. See `third_party/README.md` for upstream repositories.

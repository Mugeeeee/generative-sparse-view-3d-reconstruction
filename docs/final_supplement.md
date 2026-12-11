# Matched-view panels and runtime evidence

## Matched original photos

The published PNG panels were typeset from existing 30k test renders, with
no new optimization or appearance edits. All source images are 1600 x 1066.
Within each original frame, the GT RGB pixel arrays are identical across
the collected configurations. The views share an original photograph,
not necessarily numerically identical camera transforms: each initializer
estimated its own geometry. Test RGB participated in joint geometry inference
but was excluded from direct Gaussian RGB training supervision.

| Original frame | 100-view render index | 20-view render index | 10-view render index |
|---|---|---|---|
| 000000.png | 00000.png | 00000.png | 00000.png |
| 000176.png | 00011.png | not in test set | 00001.png |

The 100/10-view panel uses both frames for VGGT and Omega. The 100/20/10-view
panel uses frame 000000 only. Exact source paths for all 24 collected GT and
prediction files, including dense COLMAP reference images, are recorded in
`results/metrics/runtime_evidence/image_manifest.csv`.

The source rendering path is
`outputs/<configuration>/test/ours_30000/{gt,renders}/<index>.png`.
Pair original image names before comparing indices; 00001.png does not mean
the same photo in every split. Each input view count has a different test set,
so the overall PSNR/SSIM/LPIPS averages are not paired fixed-camera results.

## Runtime evidence

`results/metrics/runtime_verified.csv` identifies the source logs and stage
durations. `results/metrics/runtime_evidence/runtime_summary.txt` preserves
the extracted commands, wall times and exit codes, including missing-timing
entries. Ten complete stage times were checked against original logs; the
three available full sums are:

- COLMAP, 100 views: 405.84 + 2060.44 = 2466.28 seconds.
- VGGT, 20 views: 35.56 + 2698.34 = 2733.90 seconds.
- Omega, 20 views: 33.03 + 2087.55 = 2120.58 seconds.

The VGGT 100-view initialization was 85.59 seconds. The 35.56-second timing
belongs to 20 views, not 100. Its 1294.40-second dense training resume starts
from a 15k checkpoint; it cannot be labeled the full 30k training duration.
The earlier interrupted run overlaps resumed iterations, so progress-bar
estimates must not be summed as though they were disjoint timed segments.
Omega dense initialization and learned sparse10 initialization timings were
not recovered. Their missing totals remain blank in the CSV.

Totals cover the recorded initialization and training stages only. Model
loading, export, and scheduled training evaluation/checkpoint operations are
inside the corresponding process measurement. Downloading, preparation,
separate rendering and final metric computation are outside these totals.
GPU choice, system load, image resolution and evaluation schedules were not
held fixed across every run. These are observations, not a speed benchmark.

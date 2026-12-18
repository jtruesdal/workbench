# Handoff: stormspeed-unify, 2026-12-18 (covers 2026-11-21 to 2026-12-18)

Previous: `handoffs/2026-11-20_stormspeed-unify.md`. Live detail: the work dashboard
(cards `stormspeed-unify`, `unify-bfb`, `unify-r6`, `unify-cl-merge`, `unify-cam-sima`,
`unify-gpu-temperature`; jobs, test ids and the work log).

## Trees on Derecho
- `$SIMA` = `collections/stormspeed_sima.111626`: branch `stormspeed_sima` + ~32 local commits
  (not pushed; the pushed WIP branch `stormspeed_sima_gpu_wip` is older): GPU device coupling,
  diagnostics E1/E1b/E1c, R6a, R6b, p0/const test modes, the BFB build option and tools.
  R6c is written but **not applied** (on hold).
- `$SIMAHOMME` (HOMME fork in `$SIMA`): `stormspeed_homme_02_wip` + local test commits
  (p0/const tests, `HOMMEXX_BFB_POW_SERIES`, parallel limiter in BFB mode, stage hashes).
- `$UNIFY` = `collections/stormspeed_unify.101626`: `stormspeed_unify` at `f086a77d`
  (HOMME `stormspeed_homme.02`).
- Patches and scripts: `~/inbox` on Derecho (names `*.vN.*`, md5s in the chat).

## Done since 2026-11-20
1. **GPU temperature difference explained:** CAM's Fortran HOMME uses CAM's constants
   (p0 = 101325 Pa, cp = 1004.64, ...), Hommexx hard-codes HOMME's (100000, 1005, ...).
   With all matched (test macro) the GPU remap = Fortran remap to 3e-13 K (`cst1`). Earth radius
   and Cpwater_vapor also differ. Fix belongs in E3SM (Hommexx should take host constants).
2. **R6a, R6b** (host-neutral utilities; `se_host_mod` with constituent defaults): BFB
   (`sima7`, `sima8`). R6c (gravity-wave flags, pbuf registration) written, on hold until
   the BFB path is settled.
3. **HOMME `stormspeed_homme.02`** = `.01` + nvfortran `sort_mod` fix (E3SM#9154 comment);
   Intel BFB, NVHPC builds (`srt2a/b`); `stormspeed_unify` and (stormspeed chat) ss.08 use it.
4. **BFB CPU-vs-GPU testing as a build option:** case variable `HOMME_BFB_TESTING`
   (HOMMEXX_BFB_TESTING, series `bfb_pow` on both sides and on CPU builds, no FMA, NVHPC CPU
   C++ by NVHPC's g++ via `cime_config/gxx_bfb_wrapper.sh`, vector size 1, subnormals kept on
   the CPU, Fortran theta-l support); `cime_config/bfb_cpu_gpu_compare.py` (COMPARE_cpu_gpu,
   history + per-step hashes); test category `aux_cam_e3sm_gpu_bfb` (20-min requests);
   exact per-step fingerprints `BFBHASH` (CAM side, run-time per-rank hashes and value dumps)
   and Hommexx stage hashes (`run/bfb_hxx.log`).
5. **BFB findings:** dynamics (ps, u, v, omega) bit-for-bit GPU vs CPU. With COMPOSE (SL)
   transport all tracers differ after one step: **COMPOSE** is the visible difference
   (`hvq2`); its CPU and GPU code paths differ (`COMPOSE_MIMIC_GPU` exists). With Eulerian
   transport (`eul1`) history files are IDENTICAL; only tracer "dust" (|q| < 1e-150) differs,
   first created by the **PPM vertical remap** (`hxx_q_remap`), not tracer HV, not the limiter.
6. **Guide** "Bit-for-bit CPU and GPU builds: what it takes" (`drop/cpu_gpu_bfb_requirements.md`),
   for the StormSPEED wiki (Inbox item for stormspeed) and the TAMU VISION group.
7. Handoff to stormspeed (2026-12-01): HOMME .02, condensate loading (#117 / E3SM#1), constants.
8. Workbench: dashboard test-id panel and job tracking (`wb_jobs` CASE lines), shared
   variables, `drop/` + `wb_drop`, `qbg` (background qcmd with logs), quick start.
9. **Claude Code on Derecho** runs the BFB experiments (handoff `2026-12-18_cc-bfb.md`, rules in
   `$WB/.claude/settings.local.json`, log `$WB/handoffs/cc-bfb-log.md`); this chat designs and
   patches; John applies and pushes.

## Open / next
1. Dust: PPM mirrored vs limited-extrapolation test (Claude Code, running); then a PPM dump hook
   or accept "BFB above a 1e-100 floor".
2. COMPOSE: `COMPOSE_MIMIC_GPU` experiment (needs Kokkos OpenMP on the CPU), then a note to
   Andrew Bradley and Mark with reproducers (also constants, dust).
3. R6c (apply, `sima9`), R6d; then CAM-SIMA A1.
4. Condensate-loading port to `stormspeed_unify` after #117 merges on stormspeed.
5. `tput1` throughput check (never run); sync `stormspeed_unify` with ss.08.
6. Design note to John Dennis (the xDSL fork's GitHub account `johnmauff` is his).
7. Housekeeping: retire WIP branches, push `$SIMA` work as a proper branch, scratch cleanup.

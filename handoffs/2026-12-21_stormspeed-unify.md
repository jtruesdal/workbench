# Handoff: stormspeed-unify, 2026-12-21 (covers 2026-12-18 to 2026-12-21)

Previous: `handoffs/2026-12-18_stormspeed-unify.md`. Run-by-run detail: `handoffs/cc-bfb-log.md`
on Derecho (the Claude Code session's log, steps 1-33). Dashboard cards `unify-bfb`, `stormspeed-unify`.

## Results
1. **GPU vs CPU, bit-for-bit** (theta-l_kokkos, NVHPC, ne30pg2 FKESSLER, 24 ranks): history files
   IDENTICAL and every per-step hash identical, for HOMME Eulerian transport (`eul1`), COMPOSE
   (`bfb6` gfrcheck_const) and the GPU-resident coupling (`bfb6` gfrres), on the default grid.
   Causes fixed: flush-to-zero was cleared on rank 0 only (now every rank, re-checked before each
   dycore call, reported over all ranks); COMPOSE's `std::atan` (cubed_sphere_map = 0) replaced by
   a port of fdlibm's atan under HOMMEXX_BFB_TESTING.
2. **Fortran theta-l vs C++ theta-l_kokkos, bit-for-bit in CAM** (CPU, `f90c` vs `hvq1`): history
   files IDENTICAL. Causes fixed: Hommexx's tracer forcing lacked the Fortran's CAM special case
   `adjust_ps` (real fix, changes theta-l_kokkos CAM answers slightly); the Fortran BFB member now
   uses Hommexx's initial Q = Qdp/dp3d before its first forcing; ccs_config `Depends.nvhpc`
   compiled five HOMME files with `-O3 -Mfprelaxed=div` (dropped in HOMMEXX_BFB_TESTING builds).
   Stage-only differences left, harmless: Hommexx's dynamics remap also remaps the unused tracer
   level; Fortran does not keep ps_v current.
3. Both still hold together after the flag change (`bfb6` rerun Dec 21, both pairs PASS).

## Where it lives (pushed Dec 21)
- `NCAR/StormSPEED` `stormspeed_sima_bfb_wip` (`34b9b4ac`): BFB build option, `bfb_hash_mod`,
  FTZ handling, stepon fingerprints, initial-Q switch, compare tool, diagnosis testmods.
- `jtruesdal/E3SM` `stormspeed_homme_bfb_wip` (`6050361d6b`, plus the opt-in patch below):
  bfb_atan, adjust_ps CAM case, BFB-mode limiter/bfb_pow, stage fingerprints and dumps,
  COMPOSE_MIMIC_GPU_SERIAL, constants test macros.
- `jtruesdal/ccs_config_cesm` `nvhpc_kokkos_gpu` (`fee13b8`). Existing cases keep their own copy
  of `Depends.nvhpc`: copy the patched file in before a clean rebuild.

## Tooling (BFB builds only)
- Always on: CAM-side `BFBHASH` lines; `bfb_cpu_gpu_compare.py --test-id <id>`.
- On request, via `run/bfb_hash_debug` (one keyword per line): `ranks`, `dump <label> <call>
  <field> <rank>` (CAM side); `stages` (bfb_stage.log, Fortran and C++), `stagedump <stage>
  <call> <rank> <ie>`, `hxxranks`, `hxxdump ...` (Hommexx). Opt-in since homme_bfb_diag_optin.v1.
- Helper `~/inbox/bfb_debug.v12.sh` (nl/nl2, setup, submit/submit2, hashdiff, hash2, hxxdiff,
  stage2, prof2, dumps); `rebuild_cases.v6.sh <id> <filter> [clean]`; `$WB/scripts/qbg`.
- Offline replay scripts (PPM remap, theta/dp update): in the chat sandbox; can be added to drop/.

## Open / next
1. Send the note to Mark (draft in the chat): atan, FTZ, adjust_ps, initial Q, remap oddity,
   constants; ask about adjust_ps, upstreaming, constants interface. ccs_config flags: Jian / CESM.
2. Apply homme_bfb_diag_optin.v1 on Derecho if not yet; GPU gfrres BFB test still ~4:51 vs ~2:50
   for the others (keeps a 30-min request); look at its timing files if it matters.
3. Separate fixes from diagnostics when merging; commit the ccs_config submodule pointer in $SIMA;
   regenerate theta-l_kokkos baselines when adjust_ps lands.
4. Guide (drop/cpu_gpu_bfb_requirements.md) refresh for the wiki (stormspeed Inbox).
5. R6c (sima9), R6d; condensate-loading port after #117; tput1; design note to John Dennis.

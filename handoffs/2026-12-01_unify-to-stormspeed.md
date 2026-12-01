# Handoff: stormspeed-unify -> stormspeed, 2026-12-01

Work for the `stormspeed` branch (NCAR/StormSPEED) that came up in the stormspeed-unify chat.
The unify chat keeps the `stormspeed_unify` / `stormspeed_sima` side; items marked **(unify)** are
for reference only.

## 0. Before starting

Re-read `WORKFLOW.md` sections 3 and 3b: since 2026-11-23 there is a live work dashboard
(https://claude.ai/artifact/DxGoMeayCYyjPbcsQCVh9D; keep the `stormspeed` card, its log, jobs and
test ids current), shared variables for tcsh and bash (`paths.list`: `$WB`, `$SCR`, `$SIMA`, ...;
commands must work in both shells), and a `drop/` folder for files (`scripts/wb_drop`). The
`stormspeed` card was seeded from STATUS.md on 2026-11-23 and is stale.

## 1. HOMME `stormspeed_homme.02`: the nvfortran sort_mod fix

- E3SM-Project/E3SM#9154 (our HOMME dangling-pointer / wrong-size / NAG fixes) was merged
  2026-11-30. ndkeen then reported that nvfortran rejects `sort_mod.F90`:
  `NVFORTRAN-S-1009 Interface mismatch between actual argument cmp_ints and dummy argument cmp`,
  because `cmp_ints` has `bind(c, name='')` while the `qsort` interface's dummy `cmp` is
  `bind(c)`. He will fix it upstream (suggested `bind(c)` or `bind(c, name='homme_cmp_ints')`).
- StormSPEED pins HOMME to the fork tag `stormspeed_homme.01` (`0aab3626`, jtruesdal/E3SM),
  which has the same line, so StormSPEED NVHPC builds of HOMME Fortran fail too.
- Done in the unify chat: `jtruesdal/E3SM` branch `stormspeed_homme_sortfix` = `.01` + one
  commit, `3d21502507` "HOMME sort_mod: give cmp_ints a named C binding label (nvfortran)"
  (`bind(c, name='homme_cmp_ints')`), **tag `stormspeed_homme.02`** (pushed).
  Tested on `stormspeed_unify`: Intel ERS theta-l bit-for-bit vs `cam6_4_219_ss.07_e3sm_intel`
  (test id `srt2a`: BASELINE and COMPARE_base_rest PASS); NVHPC SMS theta-l builds and runs
  (`srt2b`). NAG not run separately (the next StormSPEED NAG suite on Izumi covers it).
- **(unify)** `stormspeed_unify` points at `.02`: commit `f086a77d` (`.gitmodules` fxtag + submodule).
- **To do on `stormspeed`:** the same change. In a `stormspeed` checkout, the HOMME submodule is
  `src/dynamics/senh/dycore` (fork remote usually `newremote.00`, *not* `origin`, which is
  E3SM-Project):
  `git -C <checkout>/src/dynamics/senh/dycore fetch newremote.00 --tags`,
  `git -C <checkout>/src/dynamics/senh/dycore checkout stormspeed_homme.02`,
  edit `.gitmodules` `fxtag = stormspeed_homme.01` -> `.02` for `senh/dycore`, `git add` both,
  commit, test (Intel BFB vs ss.07, NVHPC build, NAG on Izumi), push.

## 2. Nick's condensate loading (CL)

Nick's email (2026-11-30): PRs to StormSPEED and to the HOMME fork add condensate loading,
adopting Mark's CL design for E3SM, coupled to his CAM changes; they match his earlier SourceMod
moist-bubble results; he attached a slide deck on the design and the mass/energy tests.

- **HOMME side:** `jtruesdal/E3SM` PR #1, commit `371f313e69` on `stormspeed_homme.01`
  ("HOMME theta-l: condensate loading option (cl_option)"). Applies cleanly on top of `.02`
  (checked). Touches `ElementOps.hpp`, `ForcingFunctor.hpp`, `GllFvRemapImpl.cpp` (the R* formula),
  `prim_driver_mod.F90` (theta-l_kokkos), physical-constants use, ... Nick notes the **Kokkos
  target was not compiled or tested**: build and run theta-l_kokkos (CPU, and the GPU path if
  possible) before tagging. Proposed tag after review: `stormspeed_homme.03` = `.02` + CL.
- **StormSPEED side:** NCAR/StormSPEED#117, 4 commits on `ss.07` (`407e0f79`), 13 files
  (senh `dp_coupling.F90`, `dyn_comp.F90`, `dycore_budget.F90`, physics `check_energy`,
  `physpkg`, `air_composition`, namelist defaults, `senh/dycore` pointer). **Not answer-neutral**:
  the energy-consistent physics forcing changes SE-NH answers even with CL off, so it needs new
  baselines (`ss.08`).
- **To do on `stormspeed`:** review HOMME #1 and StormSPEED #117 (mass/energy tests from the deck),
  tag `.03`, point #117 at it, merge #117 with the review-summary comment (John's rule for every
  StormSPEED merge), make `ss.08` baselines.
- **(unify)** After #117 is merged, the unify chat ports it to `stormspeed_unify` (files moved:
  `senh/*.F90` -> `se/cam_mods/*_impl.F90`, so a port, not a cherry-pick; the physics files are at
  the same paths), then to `stormspeed_sima`.

## 3. Constants mismatch in every theta-l_kokkos CAM run (finding, needs a decision)

- In a CAM build, HOMME's **Fortran** takes physical constants from CAM (`physical_constants.F90`:
  `p0 => pstd` = 101325 Pa, `Rgas => rair`, `kappa => cappa`, `Cp = shr_const_cpdair` = 1004.64,
  `Rwater_vapor => rh2o`). **Hommexx (C++)** hard-codes HOMME's (`PhysicalConstants.hpp`:
  p0 = 100000 Pa, Rgas = 287.04, cp = 1005.0, kappa = Rgas/cp, Rv = 461.5; also rearth0 = 6.376e6
  and Cpwater_vapor = 1870, which differ from CAM's too).
- So in theta-l_kokkos runs the C++ dycore and the Fortran side (initial conditions, the Fortran
  remap, CAM's diagnostics) use different constants. Measured by the unify chat's GPU shadow
  check: temperature differs by up to 1.6 K (0.53% = (101325/1e5)^(kappa/(1-kappa)) - 1 from p0;
  the rest from kappa); with all constants matched (test macro) the difference drops to 3e-13 K.
- Fix needs E3SM/Mark/Peter: Hommexx should take the host's constants (build- or init-time).
  Until then theta-l_kokkos and theta-l CAM results are not comparable at that level.

## 4. ccs_config

- `ccs_config_cesm1.0.93_nh.06`: `config_grids_nuopc.xml` line 2182 has a `model_grid` without
  its required `grid` child (xmllint with `--xinclude` against `config_grids_v2.2.xsd`). CIME only
  warns ("Schema validity test fails") on every create_test. Fix in the next tag (`nh.07`).
- `jtruesdal/ccs_config_cesm` branch `nvhpc_kokkos_gpu` (NVHPC + Kokkos GPU flags, from the unify
  chat) is also meant for `nh.07`. Note its A100 OpenACC flags lack `math_uniform` (newer CESM
  ccs_config has it); needed for CPU/GPU bit-for-bit physics.

## 5. Other notes

- Derecho: CIME rejected `create_test ... --queue main` ("No queues found") for ne3pg3 tests;
  leave queue selection to CIME, or set `JOB_QUEUE` after creation.
- One GPU node with 24 ranks (`NTASKS=24`, `OVERSUBSCRIBE_GPU=TRUE`, `NGPUS_PER_NODE=4`) runs ne30pg2
  FKESSLER on the develop queue in minutes; 16-node GPU requests wait hours.

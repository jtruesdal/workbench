# Bit-for-bit CPU and GPU builds: what it takes

*Lessons from making CAM with the E3SM theta-l_kokkos dycore (Hommexx) give identical
answers on NVIDIA A100 GPUs and on CPUs (NCAR StormSPEED, Derecho, Nov–Dec 2026), and
from the CAM-SIMA physics GPU port (John Dennis et al.). Written to be useful for any
Fortran/C++ model porting to GPUs.*

## What "bit-for-bit" means here

- The **same code**, built once for the CPU and once for the GPU, gives **identical
  values** in every output field at every step.
- **Same MPI decomposition** on both (same number of ranks, same element ownership).
  Decomposition invariance is a separate, harder property.
- `+0.0` and `-0.0` count as equal: they compare equal and are equal for `cprnc`, and CPU
  and GPU code can produce zeros of different sign.
- It is a **testing configuration**. Several of the requirements below cost performance
  or accuracy and are not meant for production runs.

## 1. Compilers

| | Requirement | Why |
|---|---|---|
| **Fortran** | The **same Fortran compiler** in both builds (here nvfortran; the GPU build adds `-acc`). | Two Fortran compilers never agree to the last bit. |
| **C++ for the GPU** | nvcc (or the vendor's equivalent) for device code. | Kokkos/CUDA. |
| **C++ on the CPU** | The **same compiler family as nvcc's host compiler** (here NVHPC's bundled g++ 12.4, in both builds). | Host-side C++ then matches. NVHPC's nvc++ could not compile HOMME's C++ at all. |
| **Not available everywhere** | GNU OpenACC needs a GCC built with **nvptx offloading**, which many sites (Derecho included) don't provide. | Without it, Fortran on the GPU means nvfortran. |

**A GNU alternative:** if *no Fortran runs on the GPU* (all GPU work in C++/Kokkos),
a **"GNU + CUDA"** build works: gfortran for all Fortran, nvcc + g++ for the GPU code
(E3SM's "gnugpu" setups). The CPU partner is then all-GNU. OpenACC Fortran physics on the
GPU effectively requires nvfortran.

## 2. Compiler flags and floating-point settings

| Setting | CPU build | GPU build |
|---|---|---|
| **No fused multiply-add** | Fortran `-Mnofma`; C++ `-ffp-contract=off` | OpenACC `-gpu=nofma`; nvcc `--fmad=false` (e.g. via `NVCC_APPEND_FLAGS`) |
| **IEEE arithmetic** | `-Kieee` | (default) |
| **Same math library results** | — | OpenACC `-gpu=math_uniform` (GPU `exp`, `log`, `pow`, ... match the CPU's) |
| **Subnormal numbers** | **Clear flush-to-zero and denormals-are-zero at startup** (MXCSR bits 15 and 6), since `-Mflushz` sets them | GPUs keep double-precision subnormals |
| **Explicitly typed literals** | `0.5_r8`, never `0.5` | same |

Notes:
- **`math_uniform` covers OpenACC Fortran only.** In CUDA/Kokkos C++, `pow`, `exp` and
  `log` still differ from the CPU's libm. Either avoid them where results must match, or
  use a portable implementation on both sides. HOMME's `HOMMEXX_BFB_TESTING` replaces
  `pow` with `bfb_pow`, a series approximation; **its Fortran side must use the same
  series** (`HOMMEXX_ENABLE_GPU_F90`), **and so must the CPU build's C++**.
- **Check the per-file flags, not just the global ones.** Machine configurations often give
  performance-critical files extra options (CESM's `Depends.nvhpc` compiles five HOMME files
  with `-O3 -Mfprelaxed=div`), appended after `-Kieee`, so they override it. Read the actual
  compile line of each file in the build log. We found one by replaying a time step: the
  compiled Fortran computed `a*(b + c)` where the source says `a*b + a*c`.
- **Untyped literals** (`0.5` instead of `0.5_r8`) are single precision, and compilers
  promote them differently (a CAM-SIMA TEMPO finding).
- **Subnormals matter, and the setting must reach every MPI rank.** Clear FTZ/DAZ on every
  rank (and re-check before each dycore call): our first version did it on the master rank
  only, and the other 23 ranks kept flushing. In the PPM vertical remap, products of tiny
  tracer differences (~1e-321) are subnormal; flushing them flipped a limiter branch on the
  CPU only. Log the state as a count over all ranks, so the log proves it.
- **Every non-correctly-rounded library function on the shared path needs a portable
  replacement**, not just `pow`. `sqrt`, `+ - * /` are correctly rounded on both CPU and GPU;
  `exp`, `log`, `sin`, `cos`, `atan`, ... are not, and glibc and CUDA can differ in the last
  bit. COMPOSE's `atan` (departure points to cube-face coordinates, `cubed_sphere_map = 0`)
  made every advected tracer differ after one step; fdlibm's `atan` (the algorithm Java's
  `StrictMath` reproduces: only IEEE arithmetic) fixed it. Search the whole code path for
  these calls.

## 3. Code requirements

1. **The same algorithm on both architectures.** Watch for code that picks a different
   implementation on the CPU (for cache efficiency) than on the GPU (for parallelism).
   Mathematically equivalent is not enough. Found so far:
   - Hommexx's tracer limiter: a **serial** version on the CPU, a **team-parallel** one on
     the GPU. Fixed for testing by using the parallel one on both.
   - COMPOSE (semi-Lagrangian tracer transport): separate CPU and GPU code paths. Its
     `COMPOSE_MIMIC_GPU` switch makes the CPU take the GPU paths (written for Kokkos
     OpenMP).
2. **Deterministic reductions in a fixed order.** No atomics for floating-point sums;
   team and vector reductions in the same order on both (HOMME's BFB mode does this for
   its own reductions).
3. **Same vectorization width** where it affects arithmetic order (Hommexx's pack size:
   `HOMMEXX_VECTOR_SIZE=1` on the CPU, as on the GPU).
4. **No race conditions.** A race on the GPU looks exactly like a BFB failure, and
   varies from run to run (a CAM-SIMA PUMAS finding).
5. **Consistent physical constants** between parts of the code. Not a CPU/GPU issue as
   such, but it creates large differences between implementations (CAM's Fortran HOMME
   uses CAM's `p0`, `R`, `c_p`, while Hommexx hard-codes HOMME's).
6. **The same initial state in every copy of it.** Two implementations can keep a quantity
   in two forms (tracer mass `Qdp` and mixing ratio `Q`); if one derives `Q` from `Qdp` at
   startup and the other keeps the value it was given, they differ in the last bit from the
   first step.
7. **Diagnose by elimination, then replay.** Exact per-stage fingerprints inside the
   dycore located each difference to one stage of one step; dumps of one column's inputs
   and outputs, replayed offline with exact IEEE arithmetic (and again with flush-to-zero),
   identified the exact cause in minutes.

## 4. How to test it

- **Build option, not ad-hoc flags:** one switch (here the CAM case variable
  `HOMME_BFB_TESTING`) turns on everything in sections 2 and 3, for both builds.
- **Test pairs:** the same test on one GPU node and on CPU nodes with the same number
  of ranks, compared automatically.
- **Compare more than end-of-run output.** History files compared with `cprnc` show
  *whether* runs differ; **exact per-step fingerprints** show *where they first part*:
  a 64-bit hash of each field's bit patterns (rotate-and-xor over the rank's values,
  combined across ranks with `MPI_BXOR`, `-0.0` normalized to `+0.0`), printed at every
  coupling step for the state, the tendencies, and intermediate results.
- **Isolate by elimination:** compare components against each other in the same run
  (our "shadow check" compares the C++ remap with the Fortran remap every step), and
  switch pieces off one at a time (tracer hyperviscosity off; Eulerian transport instead
  of semi-Lagrangian).

## 5. Where StormSPEED stands (Dec 21, 2026)

**CAM with the theta-l_kokkos dycore is bit-for-bit between one A100 GPU node and the CPU**
(24 ranks each, ne30pg2, FKESSLER), on the default grid: history files identical and exact
fingerprints identical at every coupling step and at every tracer stage inside the dycore,
for HOMME's Eulerian transport, for COMPOSE semi-Lagrangian transport, and for the
GPU-resident coupling. What it took, beyond section 2: flush-to-zero cleared on every rank
(the PPM remap's subnormals), and a portable `atan` in COMPOSE. Not needed: COMPOSE's
`COMPOSE_MIMIC_GPU` (its CPU and GPU code paths give identical arithmetic).

**The Fortran theta-l dycore and its C++ port (theta-l_kokkos) are also bit-for-bit in
CAM** (Dec 21, CPU, identical history files), a validation of the port. What it took: the
CAM special case of the tracer forcing's moisture adjustment (`adjust_ps`) added to the
C++, the same initial mixing ratio in both, and the per-file `-O3 -Mfprelaxed=div` removed
from the Fortran HOMME files in BFB builds.

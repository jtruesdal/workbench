#!/bin/bash
# e0_gpu_small.v1.sh : NCAR/StormSPEED#111 E0, does the GPU restart failure reproduce small?
# ERS_Ln9 ne3pg3 FHISTC_LTso theta-l_kokkos on ONE Derecho GPU node (4 ranks, 4 A100s), from the ss.08
# checkout.  CIME only allows the GPU queue 'main' for >= 64 tasks; that rule is copied into each case's
# env_batch.xml, so this case alone gets main's jobmin lowered to 1 (CIME and other cases untouched).
# Run inside qcmd (it builds); the run is submitted at premium priority.
set -u
C=/glade/campaign/cgd/amp/jet/collections/stormspeed_ss08
R=/glade/derecho/scratch/jet/tests/gpu111
T=ERS_Ln9.ne3pg3_ne3pg3_mt232.FHISTC_LTso.derecho_gnu.cam-outfrq9s_thetal_kokkos_gpu
ID=e0small
echo "== $(hostname) $(date); StormSPEED $(git -C $C log -1 --format='%h %s' | cut -c1-60)"
mkdir -p $R; cd $C/cime/scripts
CASE=$(ls -d $R/$T.*$ID 2>/dev/null | head -1)
if [ -z "$CASE" ]; then   # setup fails here on the queue rule; the case directory exists all the same
  ./create_test $T --test-root $R --output-root $R --test-id $ID --no-build > $R/create.$ID.log 2>&1
  CASE=$(ls -d $R/$T.*$ID 2>/dev/null | head -1)
fi
[ -n "$CASE" ] || { echo "ABORT: no case directory (see $R/create.$ID.log)"; exit 1; }
cd $CASE
python3 - <<'PY'
import re
p='env_batch.xml'; t=open(p).read()
n=0
def fix(m):
    global n; n+=1; return m.group(1)+'jobmin="1"'+m.group(2)
t2=re.sub(r'(<queue\b[^>]*?)jobmin="\d+"([^>]*>\s*main\s*</queue>)', fix, t)
open(p,'w').write(t2); print("env_batch.xml: main queue jobmin set to 1 in", n, "entry/entries")
PY
./xmlchange NTASKS=4,ROOTPE=0 > /dev/null
./xmlchange JOB_QUEUE=main --force > /dev/null
./xmlchange JOB_PRIORITY=premium > /dev/null
./case.setup --reset > setup.log 2>&1 || { echo "ABORT: case.setup failed, see $CASE/setup.log"; tail -3 setup.log; exit 1; }
echo "== case: NTASKS=$(./xmlquery --value NTASKS_ATM) queue=$(./xmlquery --value JOB_QUEUE --subgroup case.test) GPUs/node=$(./xmlquery --value NGPUS_PER_NODE) nodes=$(./xmlquery --value NUM_NODES --subgroup case.test 2>/dev/null)"
./case.build > e0_build.log 2>&1 || { echo "BUILD FAILED: $CASE/e0_build.log"; exit 1; }
./case.submit > e0_submit.log 2>&1
grep -o "Submitted job [^ ]* with id [^ ]*" e0_submit.log | tail -1
echo "== done $(date). Result: $R/cs.status.$ID (COMPARE_base_rest is the answer)"

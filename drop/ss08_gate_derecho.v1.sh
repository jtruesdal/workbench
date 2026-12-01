#!/bin/bash
# ss08_gate_derecho.v1.sh : StormSPEED ss.08 gate on Derecho (run inside qcmd, 5 h).
# Checkout $COLL/stormspeed_ss08 (branch homme_02 = ss.07 + HOMME stormspeed_homme.02).
#   aux_cam_e3sm, intel (35) and gnu (16): compare cam6_4_219_ss.07_e3sm_<comp> (expected BFB),
#     generate stormspeed_5c73d93b_e3sm_<comp> (renamed to cam6_4_219_ss.08_e3sm_<comp> at tagging);
#   aux_cam_e3sm_canary, nvhpc (1): build and run only (the point of HOMME .02).
# Cases are built here (--no-run), then each gets JOB_PRIORITY=premium and is submitted.
set -u
C=/glade/campaign/cgd/amp/jet/collections/stormspeed_ss08
R=/glade/derecho/scratch/jet/tests/ss08
BR=/glade/campaign/cesm/community/StormSPEED
H=$(git -C $C rev-parse --short=8 HEAD)
echo "== $(hostname) $(date); StormSPEED $H ($(git -C $C log -1 --format=%s | cut -c1-60))"
[ "$H" = 5c73d93b ] || echo "   WARNING: expected 5c73d93b"
mkdir -p $R; cd $C/cime/scripts
run() {  # id category compiler [create_test baseline options]
  local id=$1 cat=$2 comp=$3; shift 3
  ./create_test --xml-category $cat --xml-machine derecho --xml-compiler $comp "$@" \
      --test-root $R --output-root $R --test-id $id --no-run > $R/create.$id.log 2>&1
  local n=0 s=0
  for c in $(ls -d $R/*.$id 2>/dev/null); do
    n=$((n+1))
    (cd $c && ./xmlchange JOB_PRIORITY=premium > /dev/null && ./case.submit > submit.log 2>&1) && s=$((s+1))
  done
  echo "== $id ($cat $comp): $n cases, $s submitted at premium; builds failed: $(grep -l 'FAIL .* MODEL_BUILD' $R/*.$id/TestStatus 2>/dev/null | wc -l)"
}
run ss08i aux_cam_e3sm        intel --compare cam6_4_219_ss.07_e3sm_intel --generate stormspeed_5c73d93b_e3sm_intel --baseline-root $BR
run ss08g aux_cam_e3sm        gnu   --compare cam6_4_219_ss.07_e3sm_gnu   --generate stormspeed_5c73d93b_e3sm_gnu   --baseline-root $BR
run ss08n aux_cam_e3sm_canary nvhpc
echo "== done $(date). Status: $R/cs.status.ss08i, .ss08g, .ss08n"

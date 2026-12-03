#!/bin/bash
# ss09_test_izumi.v1.sh : #117 test A on Izumi (checkout $COLL/stormspeed_ss09A: condensate loading
# machinery, no forcing change), inside a one-node batch job (8 h).  aux_cam_e3sm for nag (first: strict
# runtime checks on Nick's new Fortran), gnu, intel; compared with cam6_4_219_ss.08_e3sm_<comp>, expect BFB.
# create_test builds each compiler's tests here and submits their runs to the queue.
set -u
C=${COLL:?COLL not set}/stormspeed_ss09A
R=/scratch/cluster/jet/ss09A
BR=/project/amp/jet/baselines_stormspeed
echo "== $(hostname) $(date); A: $(git -C $C log -1 --format='%h %s' | cut -c1-70); HOMME $(git -C $C/src/dynamics/senh/dycore rev-parse --short=10 HEAD)"
mkdir -p $R; cd $C/cime/scripts
for comp in nag gnu intel; do
  id=s9z${comp:0:1}
  ./create_test --xml-category aux_cam_e3sm --xml-machine izumi --xml-compiler $comp \
      --compare cam6_4_219_ss.08_e3sm_$comp --baseline-root $BR \
      --test-root $R --output-root $R --test-id $id > $R/create.$id.log 2>&1
  n=0; s=0
  for c in $R/*.$id; do [ -d "$c" ] || continue; n=$((n+1)); grep -q " SUBMIT" $c/TestStatus && s=$((s+1)); done
  echo "== $id ($comp) $(date +%H:%M): $n cases, $s submitted; builds failed: $(grep -l 'FAIL .* MODEL_BUILD' $R/*.$id/TestStatus 2>/dev/null | wc -l)"
done
echo "== done $(date). Status: $R/cs.status.s9zn, .s9zg, .s9zi"

#!/bin/bash
# ss09_test_derecho.v1.sh A|B : #117 (condensate loading) tests on Derecho, inside qcmd (5 h).
#   A ($COLL/stormspeed_ss09A, no forcing change):
#     s9ai/s9ag  aux_cam_e3sm intel/gnu vs cam6_4_219_ss.08_e3sm_<comp>   (expect all BFB: CL machinery off)
#     s9ak       SMS ne30pg2 thetal_kokkos_gpu, derecho_gnu (16 GPU nodes): Nick's C++ under nvcc, build+run
#   B ($COLL/stormspeed_ss09B, full PR):
#     s9bi/s9bg  aux_cam_e3sm intel/gnu vs cam6_4_219_ss.08_e3sm_<comp>   (expect DIFF in SE-NH: intended)
#                generating stormspeed_cl117_e3sm_<comp> (renamed cam6_4_219_ss.09_e3sm_* at tagging)
#     s9bc       aux_cam intel vs CAM cam6_4_219_intel                    (other dycores; TT_* budget fields may differ)
# Built here with --no-run, then every case gets JOB_PRIORITY=premium and is submitted.
set -u
V=${1:?usage: ss09_test_derecho.v1.sh A|B}
C=/glade/campaign/cgd/amp/jet/collections/stormspeed_ss09$V
R=/glade/derecho/scratch/jet/tests/ss09$V
BR=/glade/campaign/cesm/community/StormSPEED
CB=/glade/campaign/cesm/amwg/soft_eng/cam_baselines
echo "== $(hostname) $(date); $V: $(git -C $C log -1 --format='%h %s' | cut -c1-70); HOMME $(git -C $C/src/dynamics/senh/dycore rev-parse --short=10 HEAD)"
mkdir -p $R; cd $C/cime/scripts
run() {  # id  [create_test test selection and baseline options]
  local id=$1; shift
  ./create_test "$@" --test-root $R --output-root $R --test-id $id --no-run > $R/create.$id.log 2>&1
  local n=0 s=0 c
  for c in $R/*.$id; do
    [ -d "$c" ] || continue; n=$((n+1))
    (cd $c && ./xmlchange JOB_PRIORITY=premium > /dev/null && ./case.submit > submit.log 2>&1) && s=$((s+1))
  done
  echo "== $id: $n cases, $s submitted at premium; builds failed: $(grep -l 'FAIL .* MODEL_BUILD' $R/*.$id/TestStatus 2>/dev/null | wc -l)"
}
if [ $V = A ]; then
  run s9ai --xml-category aux_cam_e3sm --xml-machine derecho --xml-compiler intel --compare cam6_4_219_ss.08_e3sm_intel --baseline-root $BR
  run s9ag --xml-category aux_cam_e3sm --xml-machine derecho --xml-compiler gnu   --compare cam6_4_219_ss.08_e3sm_gnu   --baseline-root $BR
  run s9ak SMS_Ln9.ne30pg2_ne30pg2_mt232.FHISTC_LTso.derecho_gnu.cam-outfrq9s_thetal_kokkos_gpu
else
  run s9bi --xml-category aux_cam_e3sm --xml-machine derecho --xml-compiler intel --compare cam6_4_219_ss.08_e3sm_intel --generate stormspeed_cl117_e3sm_intel --baseline-root $BR
  run s9bg --xml-category aux_cam_e3sm --xml-machine derecho --xml-compiler gnu   --compare cam6_4_219_ss.08_e3sm_gnu   --generate stormspeed_cl117_e3sm_gnu   --baseline-root $BR
  run s9bc --xml-category aux_cam      --xml-machine derecho --xml-compiler intel --compare cam6_4_219_intel --baseline-root $CB
fi
echo "== done $(date). Status: $R/cs.status.<id>"

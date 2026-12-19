#!/bin/bash
# ss09_sweep_derecho.v2.sh checkout|gate|auxcam : final ss.09 regression round on Derecho, from a fresh clone of
# NCAR/StormSPEED ss09_condensate_loading (the head of #119; its short hash names the candidate baselines).
#   checkout : (login node, git only) clone into $COLL/stormspeed_ss09final, git-fleximod, verify the HOMME pin.
#   gate     : (qcmd, 5 h) aux_cam_e3sm intel (s9fi) and gnu (s9fg) vs cam6_4_219_ss.08_e3sm_<comp>, generating
#              stormspeed_<head>_e3sm_<comp>; NVHPC canary (s9fn); GPU SMS ne30pg2 theta-l_kokkos (s9fk).
#   auxcam   : (qcmd, 5 h, separate session) CAM aux_cam intel (s9fc) vs cam6_4_219_intel (no generation).
# Cases are built with --no-run, then each gets JOB_PRIORITY=premium and is submitted.
set -u
M=${1:?usage: ss09_sweep_derecho.v2.sh checkout|gate|auxcam}
C=/glade/campaign/cgd/amp/jet/collections/stormspeed_ss09final
R=/glade/derecho/scratch/jet/tests/ss09final2
BR=/glade/campaign/cesm/community/StormSPEED
CB=/glade/campaign/cesm/amwg/soft_eng/cam_baselines
D=$C/src/dynamics/senh/dycore
if [ $M = checkout ]; then
  set -e
  if [ -d $C ]; then
    git -C $C fetch -q origin ss09_condensate_loading
    git -C $C merge -q --ff-only FETCH_HEAD || { echo "ABORT: $C cannot fast-forward to origin/ss09_condensate_loading"; exit 1; }
  else
    git clone -q --branch ss09_condensate_loading https://github.com/NCAR/StormSPEED.git $C
  fi
  cd $C && ./bin/git-fleximod update > fleximod.log 2>&1 || { echo "git-fleximod FAILED: $C/fleximod.log"; exit 1; }
  echo "StormSPEED: $(git -C $C log -1 --format='%h %s' | cut -c1-70)"
  echo "HOMME: $(git -C $D log -1 --format='%h %an  %s' | cut -c1-80)  (expect 1797a6339b)"
  echo "fxtag: $(grep -A4 'path = src/dynamics/senh/dycore' $C/.gitmodules | grep fxtag | tr -d ' \t')"
  exit 0
fi
H=$(git -C $C rev-parse --short=8 HEAD)
G=$(git ls-remote https://github.com/NCAR/StormSPEED.git refs/heads/ss09_condensate_loading | cut -c1-8)
[ "$H" = "$G" ] || { echo "ABORT: $C is at $H, but ss09_condensate_loading on GitHub is at $G"; exit 1; }
[ "$(git -C $D rev-parse --short=10 HEAD)" = 1797a6339b ] || { echo "ABORT: HOMME is not at 1797a6339b"; exit 1; }
echo "== $(hostname) $(date); StormSPEED $H; HOMME 1797a6339b"
mkdir -p $R; cd $C/cime/scripts
run() {  # id  [create_test selection and baseline options]
  local id=$1; shift
  ./create_test "$@" --test-root $R --output-root $R --test-id $id --no-run > $R/create.$id.log 2>&1
  local n=0 s=0 c
  for c in $R/*.$id; do
    [ -d "$c" ] || continue; n=$((n+1))
    (cd $c && ./xmlchange JOB_PRIORITY=premium > /dev/null && ./case.submit > submit.log 2>&1) && s=$((s+1))
  done
  echo "== $id $(date +%H:%M): $n cases, $s submitted at premium; builds failed: $(grep -l 'FAIL .* MODEL_BUILD' $R/*.$id/TestStatus 2>/dev/null | wc -l)"
}
case $M in
  gate)
    run s9fi --xml-category aux_cam_e3sm --xml-machine derecho --xml-compiler intel --compare cam6_4_219_ss.08_e3sm_intel --generate stormspeed_${H}_e3sm_intel --baseline-root $BR
    run s9fg --xml-category aux_cam_e3sm --xml-machine derecho --xml-compiler gnu   --compare cam6_4_219_ss.08_e3sm_gnu   --generate stormspeed_${H}_e3sm_gnu   --baseline-root $BR
    run s9fn --xml-category aux_cam_e3sm_canary --xml-machine derecho --xml-compiler nvhpc
    run s9fk SMS_Ln9.ne30pg2_ne30pg2_mt232.FHISTC_LTso.derecho_gnu.cam-outfrq9s_thetal_kokkos_gpu ;;
  auxcam)
    run s9fc --xml-category aux_cam --xml-machine derecho --xml-compiler intel --compare cam6_4_219_intel --baseline-root $CB ;;
  *) echo "mode must be checkout, gate or auxcam"; exit 1 ;;
esac
echo "== done $(date). Status: $R/cs.status.<id>"

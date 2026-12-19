#!/bin/bash
# ss09_sweep_izumi.v2.sh checkout|gate : final ss.09 round on Izumi, from a fresh clone of ss09_condensate_loading (the head of #119; its short hash names the candidate baselines).
#   checkout : (login node, scamppe, git only) clone into /project/amp/jet/collections/stormspeed_ss09final, git-fleximod.
#   gate     : (one-node batch job, 8 h) aux_cam_e3sm nag (first, alone), gnu, intel vs cam6_4_219_ss.08_e3sm_<comp>,
#              generating stormspeed_<head>_e3sm_<comp>; runs go to the queue.  TMPDIR is created first (NAG needs it).
set -u
M=${1:?usage: ss09_sweep_izumi.v2.sh checkout|gate}
C=/project/amp/jet/collections/stormspeed_ss09final
R=/scratch/cluster/jet/ss09final2
BR=/project/amp/jet/baselines_stormspeed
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
  exit 0
fi
[ $M = gate ] || { echo "mode must be checkout or gate"; exit 1; }
H=$(git -C $C rev-parse --short=8 HEAD)
G=$(git ls-remote https://github.com/NCAR/StormSPEED.git refs/heads/ss09_condensate_loading | cut -c1-8)
[ "$H" = "$G" ] || { echo "ABORT: $C is at $H, but ss09_condensate_loading on GitHub is at $G"; exit 1; }
mkdir -p ${TMPDIR:-/scratch/cluster/jet/tmp} /scratch/cluster/jet/tmp
echo "== $(hostname) $(date); StormSPEED $H; HOMME $(git -C $D rev-parse --short=10 HEAD); TMPDIR=${TMPDIR:-unset}"
mkdir -p $R; cd $C/cime/scripts
for comp in nag gnu intel; do
  id=s9fz${comp:0:1}
  ./create_test --xml-category aux_cam_e3sm --xml-machine izumi --xml-compiler $comp \
      --compare cam6_4_219_ss.08_e3sm_$comp --generate stormspeed_${H}_e3sm_$comp --baseline-root $BR \
      --test-root $R --output-root $R --test-id $id > $R/create.$id.log 2>&1
  n=0; s=0
  for c in $R/*.$id; do [ -d "$c" ] || continue; n=$((n+1)); grep -q " SUBMIT" $c/TestStatus && s=$((s+1)); done
  echo "== $id ($comp) $(date +%H:%M): $n cases, $s submitted; builds failed: $(grep -l 'FAIL .* MODEL_BUILD' $R/*.$id/TestStatus 2>/dev/null | wc -l)"
done
echo "== done $(date). Status: $R/cs.status.s9fzn, .s9fzg, .s9fzi"

#!/bin/bash
# ss08_izumi.v1.sh checkout|gate : StormSPEED ss.08 on Izumi (branch homme_02 = ss.07 + HOMME stormspeed_homme.02).
#   checkout : (login node, git only) clone stormspeed into /project/amp/jet/collections/stormspeed_ss08,
#              branch homme_02, git am $WB/drop/ss08_homme02.v1.patch, git-fleximod update.
#   gate     : (inside a one-node batch job) aux_cam_e3sm for gnu (8), intel (1), nag (1, built alone),
#              compare stormspeed_3cb84acb_e3sm_<comp> (Izumi ss.07 gate, expect BFB),
#              generate stormspeed_5c73d93b_e3sm_<comp>.  Runs go to the queue (CIME submits them).
set -u
M=${1:?usage: ss08_izumi.v1.sh checkout|gate}
C=/project/amp/jet/collections/stormspeed_ss08
R=/scratch/cluster/jet/ss08
BR=/project/amp/jet/baselines_stormspeed
P=${WB:-$HOME/workbench}/drop/ss08_homme02.v1.patch
if [ $M = checkout ]; then
  set -e
  [ -d $C ] || git clone -q --branch stormspeed https://github.com/NCAR/StormSPEED.git $C
  git -C $C rev-parse -q --verify homme_02 > /dev/null || { git -C $C switch -q -c homme_02; git -C $C am -q $P; }
  cd $C && ./bin/git-fleximod update > fleximod.log 2>&1
  git --no-pager -C $C log --oneline -2
  git --no-pager -C $C/src/dynamics/senh/dycore log -1 --oneline
  exit 0
fi
[ $M = gate ] || { echo "mode must be checkout or gate"; exit 1; }
H=$(git -C $C rev-parse --short=8 HEAD)
echo "== $(hostname) $(date); StormSPEED $H"; [ "$H" = 5c73d93b ] || echo "   WARNING: expected 5c73d93b"
mkdir -p $R; cd $C/cime/scripts
for comp in gnu intel nag; do
  id=ss08z${comp:0:1}
  ./create_test --xml-category aux_cam_e3sm --xml-machine izumi --xml-compiler $comp \
      --compare stormspeed_3cb84acb_e3sm_$comp --generate stormspeed_5c73d93b_e3sm_$comp --baseline-root $BR \
      --test-root $R --output-root $R --test-id $id > $R/create.$id.log 2>&1
  echo "== $id ($comp): $(ls -d $R/*.$id 2>/dev/null | wc -l) cases; builds failed: $(grep -l 'FAIL .* MODEL_BUILD' $R/*.$id/TestStatus 2>/dev/null | wc -l)"
done
echo "== done $(date). Status: $R/cs.status.ss08zg, .ss08zi, .ss08zn"

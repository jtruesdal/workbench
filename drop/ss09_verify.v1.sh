#!/bin/bash
# ss09_verify.v1.sh : check the #119 review fixes before the final sweep (run through qbg; builds 6 cases, submits them).
#   v9d  SMS_D theta-l, default 'Q'                 -> compare with B's s9bi run (expect identical)
#   v9l  PET, ERS, SMS_D theta-l, loading on        -> threading, restart, debug with the new read_inidat/dme code
#   v9p  SMS_D FKESSLER preqx, new code, 'Q'        -> compare with v9o (expect identical: preqx scaling is 1)
#   v9o  same preqx test from the ss.08 checkout, water_species_in_air='Q'
set -u
N=/glade/campaign/cgd/amp/jet/collections/stormspeed_ss09final
O=/glade/campaign/cgd/amp/jet/collections/stormspeed_ss08
R=/glade/derecho/scratch/jet/tests/v9
QL="water_species_in_air = 'Q','CLDLIQ','CLDICE','RAINQM','SNOWQM','GRAUQM'"
T=ne3pg3_ne3pg3_mt232.FHISTC_LTso.derecho_intel.cam-outfrq9s_thetal
P=SMS_D_Ln9.ne16_g17.FKESSLER.derecho_intel.cam-outfrq9s_preqx
echo "== $(hostname) $(date); new: $(git -C $N log -1 --format='%h %s' | cut -c1-60); ss.08: $(git -C $O log -1 --format='%h' 2>/dev/null)"
mkdir -p $R
one() {  # srcroot test id [user_nl line]
  local src=$1 t=$2 id=$3 nl=${4:-} c
  cd $src/cime/scripts
  c=$(ls -d $R/$t.$id 2>/dev/null | head -1)
  [ -n "$c" ] || { ./create_test $t --test-root $R --output-root $R --test-id $id --no-build > $R/create.$id.$(echo $t | cut -d. -f1).log 2>&1; c=$(ls -d $R/$t.$id 2>/dev/null | head -1); }
  [ -n "$c" ] || { echo "   $t.$id: create_test FAILED"; return; }
  cd $c
  if [ -n "$nl" ]; then grep -q "^ *water_species_in_air" user_nl_cam || echo "$nl" >> user_nl_cam; fi
  ./preview_namelists > /dev/null 2>&1
  ./xmlchange JOB_PRIORITY=premium > /dev/null
  if ./case.build > v9_build.log 2>&1; then
    ./case.submit > v9_submit.log 2>&1
    echo "   $t.$id [$(grep -h water_species_in_air CaseDocs/atm_in | tr -s ' ' | cut -c1-60)]: built; $(grep -o 'with id [^ ]*' v9_submit.log | tail -1)"
  else
    echo "   $t.$id: BUILD FAILED: $c/v9_build.log"
  fi
}
one $N SMS_D_Ln9.$T v9d
for t in PET_Ln9.$T ERS_Ln9.$T SMS_D_Ln9.$T; do one $N $t v9l "$QL"; done
one $N $P v9p
if [ -d $O ]; then one $O $P v9o "water_species_in_air = 'Q'"; else echo "   ss.08 checkout $O not found: v9o skipped"; fi
echo "== done $(date). Status: $R/cs.status.v9d, .v9l, .v9p, .v9o ; then bash ss09_verify_compare.v1.sh"

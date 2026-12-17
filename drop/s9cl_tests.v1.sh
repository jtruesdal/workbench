#!/bin/bash
# s9cl_tests.v1.sh : #117 (checkout B, with the OpenMP fix) with condensate loading ON, as the TAMU runs use it:
# water_species_in_air = 'Q','CLDLIQ','CLDICE','RAINQM','SNOWQM','GRAUQM'; node-shared memory active (default).
#   PET_Ln9   threaded vs single-thread   (threading of the loading code paths)
#   ERS_Ln9   restart                     (loading state across a restart)
#   SMS_D_Ln9 debug build                 (runtime checks on the new code)
# ne3pg3 FHISTC_LTso theta-l, Intel, one node each; no baseline comparison (new configuration).
# Run inside qcmd (it builds); runs at premium priority.
set -u
C=/glade/campaign/cgd/amp/jet/collections/stormspeed_ss09B
R=/glade/derecho/scratch/jet/tests/s9cl
ID=s9cl
TESTS="PET_Ln9.ne3pg3_ne3pg3_mt232.FHISTC_LTso.derecho_intel.cam-outfrq9s_thetal
ERS_Ln9.ne3pg3_ne3pg3_mt232.FHISTC_LTso.derecho_intel.cam-outfrq9s_thetal
SMS_D_Ln9.ne3pg3_ne3pg3_mt232.FHISTC_LTso.derecho_intel.cam-outfrq9s_thetal"
echo "== $(hostname) $(date); B: $(git -C $C log -1 --format='%h %s' | cut -c1-60); HOMME $(git -C $C/src/dynamics/senh/dycore rev-parse --short=10 HEAD)"
mkdir -p $R
for t in $TESTS; do
  cd $C/cime/scripts
  CASE=$(ls -d $R/$t.$ID 2>/dev/null | head -1)
  [ -n "$CASE" ] || { ./create_test $t --test-root $R --output-root $R --test-id $ID --no-build > $R/create.$(echo $t | cut -d. -f1).log 2>&1; CASE=$(ls -d $R/$t.$ID 2>/dev/null | head -1); }
  [ -n "$CASE" ] || { echo "   $t: create_test FAILED"; continue; }
  cd $CASE
  grep -q "^ *water_species_in_air" user_nl_cam || echo "water_species_in_air = 'Q','CLDLIQ','CLDICE','RAINQM','SNOWQM','GRAUQM'" >> user_nl_cam
  ./preview_namelists > /dev/null 2>&1
  echo "   $t: atm_in has $(grep -h water_species_in_air CaseDocs/atm_in | tr -s ' ')"
  ./xmlchange JOB_PRIORITY=premium > /dev/null
  if ./case.build > s9cl_build.log 2>&1; then
    ./case.submit > s9cl_submit.log 2>&1
    echo "   built; $(grep -o 'Submitted job [^ ]* with id [^ ]*' s9cl_submit.log | tail -1)"
  else
    echo "   BUILD FAILED: $CASE/s9cl_build.log"
  fi
done
echo "== done $(date). Status: $R/cs.status.$ID ; loading on: grep -i 'water_loading' <case>/run/atm.log.*"

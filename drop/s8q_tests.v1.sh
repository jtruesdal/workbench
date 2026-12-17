#!/bin/bash
# s8q_tests.v1.sh : ss.08 code with water_species_in_air = 'Q' (test id s8q), for comparison with #117 test A
# (whose default is 'Q').  Same physics settings, different code: SMS_D theta-l and theta-l_kokkos should be
# bit-for-bit with A; the PET test's own threaded/single-thread comparison shows whether the threading
# difference seen in A comes with 'Q' in ss.08 code too.  Run inside qcmd (it builds); runs at premium.
set -u
C=/glade/campaign/cgd/amp/jet/collections/stormspeed_ss08
R=/glade/derecho/scratch/jet/tests/s8q
ID=s8q
TESTS="SMS_D_Ln9.ne3pg3_ne3pg3_mt232.FHISTC_LTso.derecho_intel.cam-outfrq9s_thetal
SMS_D_Ln9.ne3pg3_ne3pg3_mt232.FHISTC_LTso.derecho_intel.cam-outfrq9s_thetal_kokkos
PET_Ln9.ne3pg3_ne3pg3_mt232.FHISTC_LTso.derecho_intel.cam-outfrq9s_thetal"
echo "== $(hostname) $(date); ss.08 code: $(git -C $C log -1 --format='%h %s' | cut -c1-60); HOMME $(git -C $C/src/dynamics/senh/dycore rev-parse --short=10 HEAD)"
mkdir -p $R
for t in $TESTS; do
  cd $C/cime/scripts
  CASE=$(ls -d $R/$t.$ID 2>/dev/null | head -1)
  [ -n "$CASE" ] || { ./create_test $t --test-root $R --output-root $R --test-id $ID --no-build > $R/create.$(echo $t | cut -d. -f1).log 2>&1; CASE=$(ls -d $R/$t.$ID 2>/dev/null | head -1); }
  [ -n "$CASE" ] || { echo "   $t: create_test FAILED"; continue; }
  cd $CASE
  grep -q "^ *water_species_in_air" user_nl_cam || echo "water_species_in_air = 'Q'" >> user_nl_cam
  ./preview_namelists > /dev/null 2>&1
  echo "   $t: atm_in has $(grep -h water_species_in_air CaseDocs/atm_in | tr -s ' ')"
  ./xmlchange JOB_PRIORITY=premium > /dev/null
  if ./case.build > s8q_build.log 2>&1; then
    ./case.submit > s8q_submit.log 2>&1
    echo "   built; $(grep -o 'Submitted job [^ ]* with id [^ ]*' s8q_submit.log | tail -1)"
  else
    echo "   BUILD FAILED: $CASE/s8q_build.log"
  fi
done
echo "== done $(date). Status: $R/cs.status.$ID"

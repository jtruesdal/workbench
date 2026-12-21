#!/bin/bash
# ss09_budget_verify.v1.sh : build and run SE-NH with the thermodynamic budgets on, after the dycore_budget cleanup.
#   SMS_D_Ln9 ne3pg3 FHISTC_LTso theta-l, intel and gnu, user_nl_cam thermo_budget_history = .true. (test id v9b).
#   Run through qbg (it builds).  Afterwards: grep the atm.log for the printed budgets (command printed at the end).
set -u
C=/glade/campaign/cgd/amp/jet/collections/stormspeed_ss09final
R=/glade/derecho/scratch/jet/tests/v9b
echo "== $(hostname) $(date); $(git -C $C log -1 --format='%h %s' | cut -c1-70)"
mkdir -p $R
for comp in intel gnu; do
  t=SMS_D_Ln9.ne3pg3_ne3pg3_mt232.FHISTC_LTso.derecho_$comp.cam-outfrq9s_thetal
  cd $C/cime/scripts
  c=$(ls -d $R/$t.v9b 2>/dev/null | head -1)
  [ -n "$c" ] || { ./create_test $t --test-root $R --output-root $R --test-id v9b --no-build > $R/create.$comp.log 2>&1; c=$(ls -d $R/$t.v9b 2>/dev/null | head -1); }
  [ -n "$c" ] || { echo "   $comp: create_test FAILED ($R/create.$comp.log)"; continue; }
  cd $c
  grep -q "^ *thermo_budget_history" user_nl_cam || echo "thermo_budget_history = .true." >> user_nl_cam
  ./xmlchange JOB_PRIORITY=premium > /dev/null
  if ./case.build > v9b_build.log 2>&1; then
    ./case.submit > v9b_submit.log 2>&1
    echo "   $comp: built; $(grep -o 'with id [^ ]*' v9b_submit.log | tail -1)"
  else
    echo "   $comp: BUILD FAILED: $c/v9b_build.log"
  fi
done
echo "== done $(date). After the runs: $R/cs.status.v9b"
echo "   budgets printed: zgrep -h -a -E 'energy fixer|all parameterizations|dry mass adjustment|Not conserved|FAIL' $R/*.v9b/run/atm.log.*"

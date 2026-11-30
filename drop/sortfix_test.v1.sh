#!/bin/bash
# stormspeed_homme sort_mod fix, Derecho part: stormspeed_unify with HOMME on
# stormspeed_homme_sortfix.  Intel ERS theta-l bit-for-bit against ss.07, and an
# NVHPC theta-l SMS (the build nvfortran rejected before the fix).
# Usage: qcmd -l job_priority=premium -l walltime=03:00:00 -- bash ~/inbox/sortfix_test.v1.sh <id>
ID=${1:?test id, e.g. srt1}
UNIFY=/glade/campaign/cgd/amp/jet/collections/stormspeed_unify.101626
grep -q "homme_cmp_ints" $UNIFY/src/dynamics/se/homme/components/homme/src/share/sort_mod.F90 \
  || { echo "sort_mod fix not in the unify checkout's HOMME"; exit 1; }
cd $UNIFY/cime/scripts || exit 1
./create_test ERS_Ln9.ne3pg3_ne3pg3_mt232.FHISTC_LTso.derecho_intel.cam-outfrq9s_thetal \
  --baseline-root /glade/campaign/cesm/community/StormSPEED \
  --compare cam6_4_219_ss.07_e3sm_intel --test-id ${ID}a --queue main
./create_test SMS_Ln9.ne3pg3_ne3pg3_mt232.FHISTC_LTso.derecho_nvhpc.cam-outfrq9s_thetal \
  --test-id ${ID}b --queue main

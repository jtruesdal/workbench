#!/bin/bash
# s8q_compare.v2.sh : compare the cam.h0 history files of the s8q runs (ss.08 + 'Q') with #117 test A's runs
# of the same tests (tests/ss09A, test id s9ai), with CIME's cprnc.  Read-only.
set -u
A=/glade/derecho/scratch/jet/tests/ss09A
Q=/glade/derecho/scratch/jet/tests/s8q
CPRNC=$($Q/$(ls $Q | grep -m1 '^SMS_D')/xmlquery --caseroot $Q/$(ls $Q | grep -m1 '^SMS_D') --value CCSM_CPRNC 2>/dev/null)
[ -x "$CPRNC" ] || CPRNC=/glade/campaign/cesm/cesmdata/tools/cprnc/cprnc
echo "cprnc: $CPRNC"
for t in SMS_D_Ln9.ne3pg3_ne3pg3_mt232.FHISTC_LTso.derecho_intel.cam-outfrq9s_thetal SMS_D_Ln9.ne3pg3_ne3pg3_mt232.FHISTC_LTso.derecho_intel.cam-outfrq9s_thetal_kokkos PET_Ln9.ne3pg3_ne3pg3_mt232.FHISTC_LTso.derecho_intel.cam-outfrq9s_thetal; do
  for k in h0a h0i; do
    fa=$(ls -t $A/$t.C.s9ai/run/*.cam.$k.*.nc 2>/dev/null | grep -v -E "\.(base|single_thread|rest)$" | head -1)
    fq=$(ls -t $Q/$t.s8q/run/*.cam.$k.*.nc 2>/dev/null | grep -v -E "\.(base|single_thread|rest)$" | head -1)
    if [ -z "$fa" ] || [ -z "$fq" ]; then echo "== $t $k: missing history file (A: ${fa:-none}; s8q: ${fq:-none})"; continue; fi
    out=$($CPRNC -m $fa $fq 2>&1)
    if echo "$out" | grep -q "the two files seem to be IDENTICAL"; then r="IDENTICAL"; else r="DIFFERENT: $(echo "$out" | grep -c ' RMS ') fields differ"; fi
    echo "== $t $k: $r   ($(basename $fa) vs $(basename $fq))"
    echo "$out" | grep " RMS " | sort -k4 -g -r | head -5 | sed 's/^/      /'
  done
done
echo "== s8q PET threaded vs single thread: $(grep -h 'COMPARE_base_single_thread' $Q/PET_Ln9*.s8q/TestStatus 2>/dev/null | awk '{print $1}')"

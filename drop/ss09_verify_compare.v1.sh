#!/bin/bash
# ss09_verify_compare.v1.sh : read-only; cprnc of v9d vs B's s9bi run, and v9p vs v9o (cam.h0a, cam.h0i, cam.i).
R=/glade/derecho/scratch/jet/tests/v9
B=/glade/derecho/scratch/jet/tests/ss09B
T=ne3pg3_ne3pg3_mt232.FHISTC_LTso.derecho_intel.cam-outfrq9s_thetal
P=SMS_D_Ln9.ne16_g17.FKESSLER.derecho_intel.cam-outfrq9s_preqx
CPRNC=/glade/campaign/cesm/cesmdata/cprnc/cprnc
cmp() {  # label dirA dirB
  local k fa fb out
  for k in cam.h0a cam.h0i cam.i; do
    fa=$(ls -t $2/run/*.$k.*.nc 2>/dev/null | grep -v -E '\.(base|rest)$' | head -1)
    fb=$(ls -t $3/run/*.$k.*.nc 2>/dev/null | grep -v -E '\.(base|rest)$' | head -1)
    [ -n "$fa" ] && [ -n "$fb" ] || { echo "== $1 $k: missing file (${fa:-none} | ${fb:-none})"; continue; }
    out=$($CPRNC -m $fa $fb 2>&1)
    if echo "$out" | grep -q "the two files seem to be IDENTICAL"; then echo "== $1 $k: IDENTICAL"
    else echo "== $1 $k: DIFFERENT, $(echo "$out" | grep -c ' RMS ') fields"; echo "$out" | grep ' RMS ' | sort -k4 -g -r | head -4 | sed 's/^/     /'; fi
  done
}
cmp "default theta-l (v9d vs B)" $(ls -d $R/SMS_D_Ln9.$T.v9d | head -1) $(ls -d $B/SMS_D_Ln9.$T.*s9bi | head -1)
cmp "preqx (v9p new vs v9o ss.08)" $(ls -d $R/$P.v9p | head -1) $(ls -d $R/$P.v9o | head -1)
for id in v9l v9d v9p v9o; do [ -x $R/cs.status.$id ] && $R/cs.status.$id -s; done

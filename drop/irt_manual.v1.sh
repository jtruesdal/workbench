#!/bin/bash
# irt_manual.v1.sh setup|run2|check : manual initial-file round-trip test for ss.10 (condensate loading on).
#   run 1 (SMS_Ln9) writes an initial file (inithist='ENDOFRUN'); run 2 (SMS_Ln3) starts from it.
#   HOMME prints each tracer's global mass (qv(q)= min max mass) at initialization and, with
#   se_statefreq=1, after every step.  check: run 2's initialization masses must match one of run 1's
#   printouts to rounding.  Pair "n" uses ss.10's writer; pair "o" uses ss.09's stepon.F90 (old writer)
#   via SourceMods and must FAIL the check.
#   setup (qbg, builds 4 cases, submits the run 1s) -> run2 (login node, after the run 1s finish) -> check
set -u
M=${1:?usage: irt_manual.v1.sh setup|run2|check}
C=/glade/campaign/cgd/amp/jet/collections/stormspeed_ss09final
R=/glade/derecho/scratch/jet/tests/irt10
T1=SMS_Ln9.ne3pg3_ne3pg3_mt232.FHISTC_LTso.derecho_intel.cam-outfrq9s_thetal_cl
T2=SMS_Ln3.ne3pg3_ne3pg3_mt232.FHISTC_LTso.derecho_intel.cam-outfrq9s_thetal_cl
case_of() { ls -d $R/$1.$2 2>/dev/null | head -1; }
if [ $M = setup ]; then
  grep -q "wq(1:nw),tl_qdp" $C/src/dynamics/senh/stepon.F90 || { echo "ABORT: $C does not have the ss.10 writer"; exit 1; }
  mkdir -p $R; git -C $C show cam6_4_219_ss.09:src/dynamics/senh/stepon.F90 > $R/stepon_ss09.F90 || exit 1
  echo "== $(hostname) $(date); $(git -C $C log -1 --format='%h %s' | cut -c1-60)"
  cd $C/cime/scripts
  for p in n o; do for r in 1 2; do
    t=$T1; [ $r = 2 ] && t=$T2
    id=irt$p$r
    c=$(case_of $t $id)
    [ -n "$c" ] || { ./create_test $t --test-root $R --output-root $R --test-id $id --no-build > $R/create.$id.log 2>&1; c=$(case_of $t $id); }
    [ -n "$c" ] || { echo "   $id: create_test FAILED"; continue; }
    ( cd $c
      grep -q "^ *se_statefreq" user_nl_cam || echo "se_statefreq = 1" >> user_nl_cam
      [ $r = 2 ] && { grep -q "^ *scale_dry_air_mass" user_nl_cam || echo "scale_dry_air_mass = 0.0" >> user_nl_cam; }
      [ $p = o ] && cp $R/stepon_ss09.F90 SourceMods/src.cam/stepon.F90
      ./xmlchange JOB_PRIORITY=premium > /dev/null
      if ./case.build > irt_build.log 2>&1; then
        if [ $r = 1 ]; then ./case.submit > irt_submit.log 2>&1; echo "   $id: built; $(grep -o 'with id [^ ]*' irt_submit.log | tail -1)"; else echo "   $id: built (submit with: run2)"; fi
      else echo "   $id: BUILD FAILED: $c/irt_build.log"; fi )
  done; done
  echo "== setup done $(date)"
elif [ $M = run2 ]; then
  for p in n o; do
    c1=$(case_of $T1 irt${p}1); c2=$(case_of $T2 irt${p}2)
    ic=$(ls -t $c1/run/*.cam.i.*.nc 2>/dev/null | grep -v -E '\.(base|rest)$' | head -1)
    [ -n "$ic" ] || { echo "   irt${p}1: no initial file yet (run 1 finished?)"; continue; }
    ( cd $c2
      sed -i '/^ *ncdata *=/d' user_nl_cam; echo "ncdata = '$ic'" >> user_nl_cam
      ./case.submit > irt_submit.log 2>&1
      echo "   irt${p}2 from $(basename $ic): $(grep -o 'with id [^ ]*' irt_submit.log | tail -1)" )
  done
elif [ $M = check ]; then
  for p in n o; do
    c1=$(case_of $T1 irt${p}1); c2=$(case_of $T2 irt${p}2)
    python3 - "$p" $c1/run $c2/run <<'PY'
import sys,glob,gzip,re
def log(d):
    f=sorted(glob.glob(d+'/atm.log.*'))[-1]
    return (gzip.open(f,'rt') if f.endswith('.gz') else open(f)).read()
def blocks(txt):
    out=[];cur={}
    for l in txt.split('\n'):
        m=re.match(r'\s*qv\(\s*(\d+)\)=\s*(\S+)\s+(\S+)\s+(\S+)',l)
        if m: cur[int(m.group(1))]=float(m.group(4)); continue
        if cur and not m and l.strip().startswith(('TBOT','ps=')): out.append(cur); cur={}
    if cur: out.append(cur)
    return out
p,d1,d2=sys.argv[1:]
b1=blocks(log(d1)); b2=blocks(log(d2))
if not b1 or not b2: print(f"pair {p}: missing tracer printouts (run1 {len(b1)}, run2 {len(b2)})"); sys.exit()
r2=b2[0]; best=None
for i,b in enumerate(b1):
    rel={q:abs(r2[q]-b[q])/max(abs(b[q]),1e-300) for q in r2 if q in b and b[q]!=0}
    worst=max(rel.items(),key=lambda x:x[1])
    if best is None or worst[1]<best[1][1]: best=(i,worst,rel)
i,(qw,rw),rel=best
bad=sorted(((q,r) for q,r in rel.items() if r>1e-10),key=lambda x:-x[1])
verdict="PASS" if rw<=1e-10 else "FAIL"
print(f"pair {p} ({'ss.10 writer' if p=='n' else 'ss.09 writer'}): {verdict}  best match: run-1 printout {i+1} of {len(b1)};"
      f" worst tracer q={qw} rel.diff {rw:.2e}; tracers above 1e-10: {len(bad)} of {len(rel)}")
for q,r in bad[:6]: print(f"    q={q:3d}  rel.diff {r:.2e}")
PY
  done
else echo "mode: setup, run2 or check"; fi

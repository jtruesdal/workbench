#!/bin/bash
# scam-prs: what we are waiting on (updated at each checkpoint). Read-only.
. "$(dirname "$0")/lib.sh.inc"
S=/glade/derecho/scratch/jet
case "$1" in
derecho)
  jobs_here
  cs $S/cs.status.prbrev2 "9 PASS except old TOGA2 (IOP retest)"
  cs $S/cs.status.prbrev4 "TOGA2 PASS"
  cs $S/cs.status.prbrev5 "FCSCAM PASS (single column, ARM97)"
  ;;
izumi)
  echo "nothing pending on izumi"
  ;;
esac

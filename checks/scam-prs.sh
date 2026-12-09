#!/bin/bash
# scam-prs: what we are waiting on (updated at each checkpoint). Read-only.
. "$(dirname "$0")/lib.sh.inc"
S=/glade/derecho/scratch/jet
case "$1" in
derecho)
  jobs_here
  cs $S/cs.status.prbscam "13 PASS (test_scam on PR A v8 + PR B v1)"
  cs $S/cs.status.pra8ne30 "2 PASS (ne30 SCT on PR A v8)"
  ;;
izumi)
  for s in aux_cam_gnu_20261207154726 aux_cam_nag_20261207154729; do
    cs /scratch/cluster/jet/$s/cs.status.$s "all PASS except SCT field list (PR A v3)"
  done
  ;;
esac

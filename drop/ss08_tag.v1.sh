#!/bin/bash
# ss08_tag.v1.sh : after PR #118 is merged, check stormspeed's new head and tag it cam6_4_219_ss.08.
# DRY=1 checks only.  Uses the Derecho checkout /glade/campaign/cgd/amp/jet/collections/stormspeed_ss08.
set -e
C=/glade/campaign/cgd/amp/jet/collections/stormspeed_ss08
TAG=cam6_4_219_ss.08
MSG="cam6_4_219_ss.08: HOMME via jtruesdal/E3SM stormspeed_homme.02 (nvfortran sort_mod fix); see doc/ChangeLog_stormspeed"
cd $C
git fetch -q origin stormspeed --no-tags
M=$(git rev-parse FETCH_HEAD)
echo "stormspeed head: $(git log -1 --format='%h %s' $M)"
P1=$(git rev-parse --short=8 $M^1 2>/dev/null || true); P2=$(git rev-parse --short=8 $M^2 2>/dev/null || true)
echo "parents: $P1 $P2"
[ "$P1" = 407e0f79 ] || { echo "ABORT: first parent is not ss.07 (407e0f79): is #118 merged with a merge commit?"; exit 1; }
[ "$P2" = 1daaf5d2 ] || { echo "ABORT: second parent is not #118's head (1daaf5d2)"; exit 1; }
git diff --quiet 1daaf5d2 $M || { echo "ABORT: merge result differs from #118's head"; exit 1; }
echo "content: identical to #118's head (HOMME .02 + ChangeLog)"
echo "submodule: $(git ls-tree $M src/dynamics/senh/dycore | awk '{print substr($3,1,10)}') (expect 3d21502507)"
echo "ChangeLog: $(git show $M:doc/ChangeLog_stormspeed | grep -m1 '^Tag name:')"
git ls-remote --tags origin "refs/tags/$TAG" | grep -q . && { echo "ABORT: $TAG already exists on GitHub"; exit 1; }
if [ "${DRY:-0}" = 1 ]; then echo "DRY RUN: would run: git tag -a $TAG $(git rev-parse --short=8 $M) -m '$MSG' (and push it)"; exit 0; fi
git tag -a $TAG $M -m "$MSG"
git push origin $TAG
echo "tagged: $(git rev-parse --short=8 $TAG^{commit})  $(git tag -l --format='%(contents:subject)' $TAG)"

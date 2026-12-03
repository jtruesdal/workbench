#!/bin/bash
# ss09_checkout.v1.sh A|B : checkouts for testing #117 (condensate loading) on top of cam6_4_219_ss.08.
#   B = ss.08 + all four rebased commits (full PR);  A = ss.08 + the first two only (no forcing change).
# Order: clone ss.08, git-fleximod (HOMME at .02, a tag that exists), git am the series, then switch the
# HOMME submodule by hand to the .03 candidate 1797a6339b (fork branch stormspeed_homme_cl; the
# stormspeed_homme.03 tag is created only after the tests).  Git only; works on Derecho and Izumi.
set -e
V=${1:?usage: ss09_checkout.v1.sh A|B}
[ "$V" = A ] || [ "$V" = B ] || { echo "variant must be A or B"; exit 1; }
C=${COLL:?COLL not set}/stormspeed_ss09$V
M=${WB:?WB not set}/drop/ss09_cl117.v1.mbox
H03=1797a6339b476bf67dae9e9f25859aa870e75d72
D=$C/src/dynamics/senh/dycore
[ -d $C ] && { echo "$C exists; remove it first"; exit 1; }
git clone -q --branch cam6_4_219_ss.08 https://github.com/NCAR/StormSPEED.git $C 2> /dev/null
cd $C && git switch -q -c ss09_cl$V
./bin/git-fleximod update > fleximod.log 2>&1 || { echo "git-fleximod FAILED: $C/fleximod.log"; exit 1; }
git am -q $M 2> /dev/null
[ $V = A ] && git reset -q --hard HEAD~2
git -C $D -c submodule.recurse=false fetch -q https://github.com/jtruesdal/E3SM.git stormspeed_homme_cl
git -C $D -c submodule.recurse=false checkout -q $H03
echo "== $C ($V):"
git --no-pager log --format="   %h %an  %s" -5 | cut -c1-100
echo "   HOMME: $(git -C $D log -1 --format='%h %an  %s' | cut -c1-80)"
echo "   pointer in index: $(git ls-tree HEAD src/dynamics/senh/dycore | awk '{print substr($3,1,10)}'); status: $(git status --short --ignore-submodules=none | grep -c .) changes"

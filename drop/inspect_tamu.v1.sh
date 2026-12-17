#!/bin/bash
# inspect_tamu.v1.sh [srcroot] : read-only survey of a StormSPEED source tree, to see which tested fixes it has.
S=${1:-/glade/work/xueliu/StormSPEED_tags/stormspeed_dev}
D=$S/src/dynamics/senh/dycore
g() { git --no-pager -C "$1" "${@:2}" 2>/dev/null; }
[ -r $S/.gitmodules ] || { echo "cannot read $S (permissions?)"; ls -ld $S; exit 1; }
echo "== tree: $S (owner $(stat -c %U $S), last change $(stat -c %y $S | cut -c1-16))"
echo "   HEAD: $(g $S log -1 --format='%h %ad %s' --date=short | cut -c1-90)"
echo "   branch: $(g $S rev-parse --abbrev-ref HEAD); tags at/contained: $(g $S describe --tags --always)"
echo "   on NCAR/StormSPEED tags: $(for t in cam6_4_219_ss.07 cam6_4_219_ss.08; do g $S merge-base --is-ancestor $t HEAD && printf '%s ' "$t(yes)" || printf '%s ' "$t(no)"; done)"
echo "   local changes (tracked): $(g $S status --short --untracked-files=no --ignore-submodules=all | wc -l) files"
g $S status --short --untracked-files=no --ignore-submodules=all | head -8 | sed 's/^/      /'
echo "== HOMME submodule: $(g $D log -1 --format='%h %s' | cut -c1-80)"
echo "   .gitmodules fxtag: $(grep -A4 'path = src/dynamics/senh/dycore' $S/.gitmodules | grep fxtag | tr -d ' \t')"
echo "   sort_mod nvfortran fix (.02): $(grep -q "name='homme_cmp_ints'" $D/components/homme/src/share/sort_mod.F90 2>/dev/null && echo yes || echo no)"
echo "   condensate loading in HOMME: $(grep -q -i 'water_loading' $D/components/homme/src/share/control_mod.F90 2>/dev/null && echo yes || echo no)"
echo "== CAM side:"
echo "   Jian's shared memory (cam_shmem_mod.F90): $(ls $S/src/utils/cam_shmem_mod.F90 > /dev/null 2>&1 && echo present || echo absent)"
F=$S/src/dynamics/senh/dp_coupling.F90
echo "   condensate loading in dp_coupling (factor_array): $(grep -q factor_array $F && echo yes || echo no)"
echo "   OpenMP fix (factor_array private in derived_phys): $(grep -i '!\$omp parallel do private' $F | grep -q factor_array && echo yes || echo NO)"
echo "   water_species_in_air in senh defaults: $(grep -h -i water_species_in_air $S/bld/namelist_files/namelist_defaults_senh.xml 2>/dev/null | sed 's/<[^>]*>//g' | tr -s ' ' | head -2 | tr '\n' ';')"
echo "   energy-consistent forcing (cp_or_cv_dycore in senh dp_coupling): $(grep -q -i cp_or_cv_dycore $F && echo yes || echo no)"

#!/bin/bash
# Verifica meccanica della serie driver-v3 (gc5035/gc8034), commit per commit.
# Uso: ... [TOP]   (default: driver-v3-msg)
# Gira sul TABLET (Debian trixie), non nel container del server.
# Non usa set -e: deve arrivare in fondo e riportare tutto.
export LC_ALL=C
V=$HOME/verifica-v3
W=$V/media-next
O=$V/build
O32=$V/build-i386
L=$V/log
SPARSE=$V/opt/bin/sparse
SMATCH="$V/smatch/smatch -p=kernel"
cd $W || exit 1
TOP=$(git rev-parse "${1:-driver-v3-msg}") || exit 1
PRIMA=$(git rev-parse HEAD)
BASE=$(git merge-base "$TOP" next) || { echo "merge-base fallito"; exit 1; }
echo "BASE=$(git log -1 --format=%h $BASE) TOP=$(git log -1 --format=%h $TOP) commit=$(git rev-list --count $BASE..$TOP)"
# Stampa la configurazione dei due driver in $1/.config; ATTENZIONE se non sono =m.
cfg() {
    for k in CONFIG_VIDEO_GC5035 CONFIG_VIDEO_GC8034; do
        v=$(grep -E "^$k=" $1/.config)
        echo "   $v"
        [ "$v" = "$k=m" ] || echo "   ATTENZIONE: $k non e' =m"
    done
}
if [ ! -f $O/.config ]; then
    mkdir -p $O
    make -s O=$O allmodconfig || exit 1
fi
mkdir -p $L
grep -E "^CONFIG_(VIDEO_V4L2_SUBDEV_API|VIDEO_GC5035|VIDEO_GC8034)=" $O/.config
nice make -j4 O=$O W=1 prepare modules_prepare > $L/prepare.log 2>&1 || { echo prepare fallito; tail $L/prepare.log; exit 1; }
OBJ="drivers/media/i2c/gc5035.o drivers/media/i2c/gc8034.o"
for c in $(git rev-list --reverse $BASE..$TOP); do
    git checkout -q --detach $c
    s=$(git log -1 --format=%h $c)
    make -s O=$O olddefconfig
    $W/scripts/config --file $O/.config -m VIDEO_GC5035 -m VIDEO_GC8034
    make -s O=$O olddefconfig
    echo "$s $(git log -1 --format=%s $c)"
    cfg $O
    objs=""; for o in $OBJ; do [ -f ${o%.o}.c ] && objs="$objs $o"; done
    attesi=$(echo $objs | wc -w)
    for o in $objs; do touch ${o%.o}.c; done
    make -j4 O=$O W=1 C=1 CHECK=$SPARSE $objs > $L/$s-sparse.log 2>&1; r1=$?
    for o in $objs; do touch ${o%.o}.c; done
    make -j4 O=$O W=1 C=1 CHECK="$SMATCH" $objs > $L/$s-smatch.log 2>&1; r2=$?
    cc=$(grep -c "CC \[M\]" $L/$s-sparse.log); ck=$(grep -c "CHECK " $L/$s-sparse.log)
    echo "   oggetti:$objs  (CC [M]: $cc, CHECK: $ck)"
    { [ $cc -ne $attesi ] || [ $ck -ne $attesi ]; } && echo "   ATTENZIONE: attesi $attesi oggetti, CC [M]=$cc CHECK=$ck"
    echo "   W=1+sparse exit=$r1 warning=$(grep -c "warning:" $L/$s-sparse.log) error=$(grep -c "error:" $L/$s-sparse.log)"
    sk=$(grep -c "CHECK " $L/$s-smatch.log)
    echo "   smatch     exit=$r2 warn=$(grep -cE "warn:|error:" $L/$s-smatch.log) CHECK: $sk"
    [ $sk -ne $attesi ] && echo "   *** SMATCH NON ESEGUITO *** (CHECK=$sk, attesi $attesi: checker scartato in silenzio?)"
done
git checkout -q --detach $TOP
echo "== i386 (solo $(git log -1 --format=%h $TOP))"
if [ ! -f $O32/.config ]; then
    mkdir -p $O32
    make -s ARCH=i386 O=$O32 allmodconfig || echo "allmodconfig i386 fallito"
fi
$W/scripts/config --file $O32/.config -m VIDEO_GC5035 -m VIDEO_GC8034
make -s ARCH=i386 O=$O32 olddefconfig
cfg $O32
nice make -j4 ARCH=i386 O=$O32 W=1 prepare modules_prepare > $L/prepare-i386.log 2>&1 || { echo "prepare i386 fallito"; tail $L/prepare-i386.log; }
objs=""; for o in $OBJ; do [ -f ${o%.o}.c ] && objs="$objs $o"; done
attesi=$(echo $objs | wc -w)
for o in $objs; do touch ${o%.o}.c; done
make -j4 ARCH=i386 O=$O32 W=1 $objs > $L/$(git log -1 --format=%h $TOP)-i386.log 2>&1; r3=$?
echo "   oggetti:$objs"
cc=$(grep -c "CC \[M\]" $L/$(git log -1 --format=%h $TOP)-i386.log)
echo "   i386 W=1   exit=$r3 CC [M]: $cc warning=$(grep -c "warning:" $L/$(git log -1 --format=%h $TOP)-i386.log) error=$(grep -c "error:" $L/$(git log -1 --format=%h $TOP)-i386.log)"
[ $cc -ne $attesi ] && echo "   ATTENZIONE: attesi $attesi oggetti, CC [M]=$cc"
rm -rf $O/out && git format-patch -q -o $O/out $BASE..$TOP
echo "== get_maintainer"
./scripts/get_maintainer.pl --no-rolestats $O/out/*.patch
echo "== checkpatch"
for p in $O/out/*.patch; do
    echo "$(basename $p): $(./scripts/checkpatch.pl --strict --codespell --max-line-length=80 -q $p | grep -E "^(ERROR|WARNING|CHECK)" | sort | uniq -c | tr "\n" " ")"
done
echo "== coccinelle"
printf "#include <linux/slab.h>\nvoid f(int *p){ if (p) kfree(p); }\n" > $L/t.c
spatch -D report --very-quiet --no-show-diff --sp-file scripts/coccinelle/free/ifnullfree.cocci $L/t.c 2>&1 | grep -q "NULL check" && echo "controprova: ok" || echo "controprova: FALLITA"
n=0; e=0
for c in $(find scripts/coccinelle -name "*.cocci"); do
    n=$((n+1))
    for f in drivers/media/i2c/gc5035.c drivers/media/i2c/gc8034.c; do
        out=$(spatch -D report --very-quiet --no-show-diff -I include -I arch/x86/include -I include/uapi --sp-file $c $f 2>&1) || { e=$((e+1)); echo "non applicabile: $(basename $c) $f: $(echo "$out" | tail -1)"; continue; }
        [ -n "$out" ] && echo "$(basename $c) $f: $out"
    done
done
echo "script=$n errori=$e"
git checkout -q --detach $PRIMA
echo FINE

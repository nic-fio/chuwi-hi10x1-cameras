#!/bin/bash
# build-prova-sosp.sh — sul server, il kernel di prova per la sospensione S3
# dei driver gc5035/gc8034 (dicembre 2026).
#
#   ramo prova-sosp = media next + driver-v3 (5 patch, con DEFINE_RUNTIME_DEV_PM_OPS)
#                     + Android 0010 (ipu6_resume) + Android 0009 (PM QoS 100 us)
#   config          = quella del kernel del tablet (7.3.0-binder) + dw9714, gc5035, gc8034
#
# Prodotti in $OUT: bzImage, modules.tar.zst, config, versione, e i due moduli
# SENZA correzione (gc5035-senza.ko, gc8034-senza.ko), per la prova "prima".
# Uso, sul server:  ./build-prova-sosp.sh > build.log 2>&1

set -eu

TOP=/media/INTEL-CAMERA
SRC=$TOP/media-next
OUT=$TOP/out/prova-sosp
CONFIG=$TOP/patch/config-7.3.0-binder

cd "$SRC"
[ "$(git rev-parse --abbrev-ref HEAD)" = prova-sosp ] || { echo "non sono su prova-sosp"; exit 1; }
[ -z "$(git status --porcelain --untracked-files=no)" ] || { echo "worktree sporco"; exit 1; }

echo "== $(date +%T) config"
cp "$CONFIG" .config
scripts/config --set-str LOCALVERSION "-intelcam-debug-sosp" --disable LOCALVERSION_AUTO \
    -m VIDEO_DW9714 -m VIDEO_GC5035 -m VIDEO_GC8034
make -s olddefconfig
for o in VIDEO_DW9714 VIDEO_GC5035 VIDEO_GC8034 VIDEO_INTEL_IPU6 IPU_BRIDGE INTEL_SKL_INT3472; do
    grep -q "^CONFIG_$o=[ym]" .config || { echo "manca CONFIG_$o"; exit 1; }
done

echo "== $(date +%T) compilazione"
nice -n 10 make -s -j"$(nproc)" bzImage modules
REL=$(make -s kernelrelease)

echo "== $(date +%T) raccolta ($REL)"
rm -rf "$OUT" && mkdir -p "$OUT/mod"
cp arch/x86/boot/bzImage "$OUT/bzImage"
cp .config "$OUT/config"
make -s INSTALL_MOD_PATH="$OUT/mod" INSTALL_MOD_STRIP=1 modules_install
tar -C "$OUT/mod" -I zstd -cf "$OUT/modules.tar.zst" lib
rm -rf "$OUT/mod"
{ echo "$REL"; git log --oneline -1; } > "$OUT/versione"

echo "== $(date +%T) moduli senza correzione"
for s in gc5035 gc8034; do
    perl -0pi -e "s/static DEFINE_RUNTIME_DEV_PM_OPS\(${s}_pm_ops, ${s}_power_off,\n\t\t\t\t ${s}_power_on, NULL\);/static const struct dev_pm_ops ${s}_pm_ops = {\n\tRUNTIME_PM_OPS(${s}_power_off, ${s}_power_on, NULL)\n};/" \
        drivers/media/i2c/$s.c
done
[ "$(git diff --stat | tail -1 | grep -o '[0-9]* files changed')" = "2 files changed" ] ||
    { git checkout drivers/media/i2c/gc5035.c drivers/media/i2c/gc8034.c; echo "sostituzione non riuscita"; exit 1; }
make -s -j"$(nproc)" drivers/media/i2c/gc5035.ko drivers/media/i2c/gc8034.ko
for s in gc5035 gc8034; do
    strip --strip-debug -o "$OUT/$s-senza.ko" drivers/media/i2c/$s.ko
done
git checkout drivers/media/i2c/gc5035.c drivers/media/i2c/gc8034.c
make -s -j"$(nproc)" drivers/media/i2c/gc5035.ko drivers/media/i2c/gc8034.ko

(cd "$OUT" && sha256sum bzImage modules.tar.zst gc5035-senza.ko gc8034-senza.ko > SHA256SUMS)
ls -l "$OUT"
echo "== $(date +%T) FATTO $REL"

#!/bin/bash
# scambia-modulo.sh — carica un altro gc5035.ko/gc8034.ko a stream fermo.
#
#   sudo scripts/v2/scambia-modulo.sh SENSORE FILE.ko
#
# Installa FILE.ko in /lib/modules/$(uname -r)/updates, stacca il sensore
# dal driver (unbind), scarica il modulo e lo ricarica. Non serve riavviare:
# il sensore torna nel grafo media al bind, gli stream vanno riconfigurati.
#
# Con FILE.ko = "-" non installa nulla: ricarica soltanto il modulo che
# modprobe trova adesso (utile dopo aver tolto un .ko da updates/).
set -eu
S=$1 KO=$2
if [ "$KO" != "-" ]; then
    install -D -m 644 "$KO" /lib/modules/$(uname -r)/updates/$S.ko
    depmod
fi
dev=$(basename "$(ls -d /sys/bus/i2c/drivers/$S/i2c-GCTI* 2>/dev/null | head -1)")
[ -n "$dev" ] && echo "$dev" > /sys/bus/i2c/drivers/$S/unbind
rmmod $S
modprobe $S
for i in $(seq 20); do
    media-ctl -p 2>/dev/null | grep -q "entity.*: $S " && break
    sleep 0.5
done
media-ctl -p | grep -q "entity.*: $S " || { echo "$S non torna nel grafo"; exit 1; }
# Il device link di ipu-bridge (VCM -> sensore) stacca il VCM all'unbind del
# sensore e nessuno lo ricollega: lo ricolleghiamo noi.
vcm=/sys/bus/i2c/devices/$dev-VCM
if [ -n "$dev" ] && [ -e "$vcm" ] && [ ! -e "$vcm/driver" ]; then
    echo "$dev-VCM" > "/sys/bus/i2c/drivers/$(cat "$vcm/name")/bind"
fi
if [ "$KO" = "-" ]; then
    echo "$S: modulo del kernel ricaricato"
else
    echo "$S: $(strings "$KO" | grep -E '^lab=' || echo v2) caricato"
fi

#!/bin/bash
# prova-sospensione.sh — prova la sospensione S3 con il VCM (dw9714) aperto.
#
# Progetto INTEL-CAMERA. Difetto: se un programma tiene aperto il subdev del
# dw9714 durante la sospensione, il GC8034 resta runtime-active (device link
# VCM->sensore); senza correzione, al risveglio ogni scrittura I2C del gc8034
# fallisce con -121 ("Error writing reg"). Con la correzione deve funzionare.
#
#   sudo scripts/prova-sospensione.sh {con|senza} [CARTELLA_KO]
#
# senza: installa CARTELLA_KO/gc5035-senza.ko e gc8034-senza.ko
#        (default ~utente/kernel-prova/prova-sosp)
# con:   toglie i .ko da updates/ e ricarica i moduli del kernel
#
# Casi: A) nulla aperto; B) subdev dw9714 tenuto aperto; C) dopo B, a VCM chiuso.
# Risultati in data/sospensione-<variante>-<data>/ ; atteso: "senza" -> B gc8034
# KO con -121, "con" -> tutto OK.
set -u
PATH="/usr/local/sbin:/usr/sbin:/sbin:$PATH"

AQUI="$(cd "$(dirname "$0")" && pwd)"
PROGETTO="$(dirname "$AQUI")"
SCAMBIA="$AQUI/v2/scambia-modulo.sh"
CATTURA="$AQUI/cattura.sh"

VARIANTE="${1:-}"
case "$VARIANTE" in
    con|senza) ;;
    *) echo "uso: sudo $0 {con|senza} [CARTELLA_KO]"; exit 1 ;;
esac

[ "$(id -u)" -eq 0 ] || { echo "serve root: sudo $0 $*"; exit 1; }
UTENTE="${SUDO_USER:-root}"
CASA="$(getent passwd "$UTENTE" | cut -d: -f6)"
CARTELLA_KO="${2:-$CASA/kernel-prova/prova-sosp}"

# --- controlli preliminari -------------------------------------------------
case "$(uname -r)" in
    *intelcam-debug-sosp*) ;;
    *) echo "kernel $(uname -r): serve uno 'intelcam-debug-sosp'"; exit 1 ;;
esac
for c in media-ctl v4l2-ctl fuser timeout; do
    command -v "$c" >/dev/null || { echo "manca $c"; exit 1; }
done
[ -e /sys/class/rtc/rtc0/wakealarm ] || { echo "manca /sys/class/rtc/rtc0/wakealarm"; exit 1; }
[ -r /sys/power/suspend_stats/success ] || { echo "manca /sys/power/suspend_stats/success"; exit 1; }
grep -q '\[deep\]' /sys/power/mem_sleep || { echo "mem_sleep non e' [deep]: $(cat /sys/power/mem_sleep)"; exit 1; }
APERTI=$(compgen -G '/dev/video*'; compgen -G '/dev/v4l-subdev*'; compgen -G '/dev/media*')
if [ -n "$APERTI" ] && fuser $APERTI >/dev/null 2>&1; then
    echo "qualcuno tiene aperto un nodo video/media: fermalo e riprova"
    fuser -v $APERTI 2>&1
    exit 1
fi

DATA="$PROGETTO/data"
if [ ! -d "$DATA" ]; then mkdir -p "$DATA"; chown "$UTENTE:" "$DATA"; fi
OUT="$DATA/sospensione-$VARIANTE-$(date +%Y%m%d-%H%M%S)"
mkdir -p "$OUT"
RIEP="$OUT/riepilogo.txt"

log() { echo "[$(date +%H:%M:%S)] $*" | tee -a "$OUT/prova.log"; }
chiudi() { chown -R "$UTENTE:" "$OUT"; }
muori() { log "ERRORE: $*"; chiudi; exit 1; }

set -o pipefail

trova_subdev() {   # stampa /dev/v4l-subdevN del dw9714, se c'e'
    local d
    for d in /sys/class/video4linux/v4l-subdev*; do
        grep -q dw9714 "$d/name" 2>/dev/null && { echo "/dev/$(basename "$d")"; return 0; }
    done
    return 1
}

# --- variante dei moduli ---------------------------------------------------
if [ "$VARIANTE" = senza ]; then
    for s in gc5035 gc8034; do
        [ -f "$CARTELLA_KO/$s-senza.ko" ] || { echo "manca $CARTELLA_KO/$s-senza.ko"; chiudi; exit 1; }
    done
    for s in gc8034 gc5035; do
        log "installo $s-senza.ko"
        "$SCAMBIA" $s "$CARTELLA_KO/$s-senza.ko" 2>&1 | tee -a "$OUT/prova.log" \
            || muori "scambio di $s fallito"
    done
else
    removed=0
    for s in gc5035 gc8034; do
        f=/lib/modules/$(uname -r)/updates/$s.ko
        [ -e "$f" ] && { log "tolgo $f"; rm -f "$f"; removed=1; }
    done
    [ "$removed" -eq 1 ] && depmod
    for s in gc8034 gc5035; do
        log "ricarico $s del kernel"
        "$SCAMBIA" $s - 2>&1 | tee -a "$OUT/prova.log" \
            || muori "ricarica di $s fallita"
    done
fi

# GNU build-id (esadecimale) di un file .ko, anche compresso (.xz, .zst).
buildid_file() {
    local f="$1" tmp id
    case "$f" in
        *.xz|*.zst)
            tmp=$(mktemp)
            case "$f" in
                *.xz) xz -dc "$f" > "$tmp" ;;
                *)    zstd -dc "$f" > "$tmp" ;;
            esac
            id=$(LC_ALL=C readelf -n "$tmp" | sed -n 's/.*Build ID: *//p' | head -1)
            rm -f "$tmp" ;;
        *) id=$(LC_ALL=C readelf -n "$f" | sed -n 's/.*Build ID: *//p' | head -1) ;;
    esac
    printf '%s' "$id"
}

# GNU build-id del modulo caricato (ultimi 40 caratteri esadecimali della nota).
buildid_caricato() {
    od -An -tx1 "/sys/module/$1/notes/.note.gnu.build-id" 2>/dev/null | tr -d ' \n' | tail -c 40
}

# La variante caricata deve essere quella attesa.
for s in gc8034 gc5035; do
    if [ "$VARIANTE" = senza ]; then
        FILE_ATTESO="$CARTELLA_KO/$s-senza.ko"
    else
        FILE_ATTESO=$(find "/lib/modules/$(uname -r)/kernel" -name "$s.ko*" | head -1)
        [ -n "$FILE_ATTESO" ] || muori "non trovo $s.ko del kernel in /lib/modules"
    fi
    ATTESO=$(buildid_file "$FILE_ATTESO")
    CARICATO=$(buildid_caricato "$s")
    log "$s caricato: build-id $CARICATO (atteso $ATTESO da $FILE_ATTESO)"
    [ -n "$CARICATO" ] && [ "$CARICATO" = "$ATTESO" ] || muori "$s: la variante caricata non e' quella attesa"
done

# Il subdev del VCM deve essere tornato nel grafo.
SUBDEV=""
for i in $(seq 20); do
    SUBDEV=$(trova_subdev) && break
    sleep 0.5
done
[ -n "$SUBDEV" ] || muori "subdev dw9714 assente dopo lo scambio dei moduli"
log "subdev dw9714: $SUBDEV"

# --- nomi dei device I2C ---------------------------------------------------
I2C=/sys/bus/i2c/devices
D8034=i2c-GCTI8034:00
D5035=i2c-GCTI5035:00
DVCM=$D8034-VCM
if [ ! -e "$I2C/$DVCM" ]; then
    DVCM=$(ls "$I2C" | grep -i 'VCM' | head -1)
    log "nome VCM diverso dal previsto: '${DVCM:-nessuno}'"
fi

# --- funzioni --------------------------------------------------------------
stato() {   # stato ETICHETTA: salva runtime_status dei tre device
    local f="$OUT/stato-$1.txt" d
    : > "$f"
    for d in $D8034 $DVCM $D5035; do
        echo "$d: $(cat "$I2C/$d/power/runtime_status" 2>/dev/null || echo n/d)" >> "$f"
    done
    log "stato $1: $(tr '\n' ' ' < "$f")"
}

declare -A MARC
CASO_VALIDO=1

segna() {   # segna CASO: segnaposto unico in /dev/kmsg
    MARC[$1]="PROVA-SOSP $VARIANTE $$ $(date +%s) caso $1"
    echo "${MARC[$1]}" > /dev/kmsg
}

salva_dmesg() {   # salva_dmesg CASO: dmesg dall'ULTIMA occorrenza del segnaposto
    dmesg | tac | sed "/${MARC[$1]}/q" | tac > "$OUT/dmesg-$1.txt"
}

sospendi() {   # sospendi CASO: S3 con risveglio dopo 20 s; verifica che sia avvenuta
    local caso="$1" prima dopo rc
    segna "$caso"
    prima=$(cat /sys/power/suspend_stats/success)
    log "sospendo ($caso)"
    echo 0 > /sys/class/rtc/rtc0/wakealarm
    echo +20 > /sys/class/rtc/rtc0/wakealarm
    echo mem > /sys/power/state
    rc=$?
    echo 0 > /sys/class/rtc/rtc0/wakealarm
    dopo=$(cat /sys/power/suspend_stats/success)
    log "risveglio ($caso): exit $rc, suspend_stats/success $prima -> $dopo"
    sleep 2
    if [ "$rc" -ne 0 ] || [ "$dopo" -le "$prima" ]; then
        CASO_VALIDO=0
        log "caso $caso NON VALIDO: la sospensione non e' avvenuta"
        RIGHE+=("caso $caso: NON VALIDO (sospensione non avvenuta)")
    else
        CASO_VALIDO=1
    fi
}

cattura() {   # cattura SENSORE ETICHETTA: 5 fotogrammi, esito in $ESITO
    local s="$1" et="$2" f="$OUT/$2-$1.raw" w h atteso
    case "$s" in
        gc5035) w=2592; h=1944 ;;
        gc8034) w=3264; h=2448 ;;
    esac
    atteso=$((5 * w * h * 2))
    log "cattura $s ($et)"
    timeout -k 5 20 "$CATTURA" "$s" 5 "$f" > "$OUT/cattura-$et-$s.txt" 2>&1 3<&-
    local rc=$?
    local dim; dim=$(stat -c%s "$f" 2>/dev/null || echo 0)
    if [ "$rc" -eq 0 ] && [ "$dim" -eq "$atteso" ]; then ESITO=OK; else ESITO=KO; fi
    [ "$CASO_VALIDO" -eq 1 ] || ESITO="NON VALIDO (grezzo $ESITO)"
    log "  $s ($et): $ESITO (exit $rc, $dim byte su $atteso)"
    RIGHE+=("$et $s: $ESITO (exit $rc, $dim/$atteso byte)")
    rm -f "$f"   # i raw pesano decine di MB, conta l'esito
}

consumo() {   # consumo: media di 10 letture a 1 s, scrive il risultato su stdout
    local b="" p i somma=0 n=0 v
    for p in /sys/class/power_supply/*; do
        [ "$(cat "$p/type" 2>/dev/null)" = Battery ] && { b="$p"; break; }
    done
    [ -n "$b" ] || { echo "non misurabile"; return; }
    for i in $(seq 10); do
        if [ -r "$b/power_now" ]; then
            v=$(cat "$b/power_now")                       # uW
        elif [ -r "$b/current_now" ] && [ -r "$b/voltage_now" ]; then
            v=$(( $(cat "$b/current_now") * $(cat "$b/voltage_now") / 1000000 ))   # uA*uV/1e6 = uW
        else
            echo "non misurabile"; return
        fi
        somma=$((somma + v)); n=$((n + 1))
        sleep 1
    done
    echo "$((somma / n / 1000)) mW"
}

RIGHE=()
CONS_APERTO="non misurato"
CONS_CHIUSO="non misurato"

# --- caso A: nulla aperto --------------------------------------------------
log "=== caso A: nulla aperto ==="
stato A-prima
sospendi A
stato A-dopo
cattura gc8034 A
cattura gc5035 A
salva_dmesg A

# --- caso B: subdev dw9714 aperto ------------------------------------------
log "=== caso B: subdev dw9714 aperto ($SUBDEV) ==="
stato B-prima
exec 3<"$SUBDEV"
sleep 1
stato B-aperto
if [ "$(cat "$I2C/$D8034/power/runtime_status" 2>/dev/null)" != active ]; then
    log "ANOMALO: GC8034 non e' runtime active con il subdev aperto"
    RIGHE+=("B: ANOMALIA, GC8034 non active a subdev aperto")
fi
CONS_APERTO=$(consumo)
log "consumo a subdev aperto: $CONS_APERTO"
sospendi B
stato B-dopo
cattura gc8034 B
cattura gc5035 B
exec 3<&-
salva_dmesg B
log "subdev chiuso, attendo 5 s per l'autosuspend"
sleep 5
stato B-chiuso
CONS_CHIUSO=$(consumo)
log "consumo a subdev chiuso: $CONS_CHIUSO"

# --- caso C: dopo B, VCM chiuso --------------------------------------------
log "=== caso C: gc8034 a VCM chiuso, dopo B ==="
stato C-prima
segna C
cattura gc8034 C
stato C-dopo
salva_dmesg C

# --- riepilogo -------------------------------------------------------------
{
    echo "Prova sospensione, variante: $VARIANTE ($(date '+%F %T'))"
    echo "kernel: $(uname -r)"
    for s in gc8034 gc5035; do echo "$s build-id: $(buildid_caricato $s)"; done
    echo
    printf '%s\n' "${RIGHE[@]}"
    echo
    for f in "$OUT"/dmesg-*.txt; do
        [ -e "$f" ] || continue
        echo "$(basename "$f"): 'Error writing reg' = $(grep -c 'Error writing reg' "$f"), '-121' = $(grep -c -e '-121' "$f")"
    done
    echo
    echo "consumo con VCM aperto: $CONS_APERTO"
    echo "consumo con VCM chiuso: $CONS_CHIUSO"
    echo
    echo "atteso: senza -> B gc8034 KO con -121; con -> tutto OK"
} | tee "$RIEP"

chiudi
log "risultati in $OUT"

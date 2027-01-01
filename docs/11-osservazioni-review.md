# 11 — Registro delle osservazioni dopo l'invio

Qui si annota **tutto quello che torna indietro** dalle mailing list sui nostri
invii: risposte dei manutentori, commenti di altri sviluppatori, rilievi dei
bot di review, esiti della CI. Una riga per osservazione, con la verifica fatta
sul sorgente e la decisione presa.

## Perche' un registro invece di correggere subito

Le osservazioni arrivano alla spicciolata nell'arco di giorni o settimane; una
v2 si manda **una volta sola**. Rispondere a ogni singolo rilievo con un nuovo
invio ha tre effetti, tutti cattivi: consuma l'attenzione dei revisori, riazzera
la coda di review a ogni giro, e fa sembrare la serie instabile. La forma
attesa e' l'opposto: si raccoglie, si risponde nel thread quando serve, e si
manda una v2 che chiude **tutti** i punti insieme, con sotto il changelog di
cosa e' cambiato dalla v1.

Quindi: qui si accumula, non si patcha. Le patch si scrivono quando scatta una
delle condizioni in fondo.

## Stato degli invii

| # | Cosa | Quando | Stato |
|---|---|---|---|
| 1 | `invio-1-difetti-mainline/` — 3 patch + cover | inviato 2026-08-12 12:53 | **in attesa**: nessuna risposta umana, 1 review automatica. Si applica ancora a `v7.3-rc1`; **non** al ramo `ipu6`, vedi O10 |
| 2 | `mc-pipeline-fix/` | non inviato | trattenuto in attesa della prima review vera |
| 3 | `ipu6-lock-fix/` — **2 patch dal 2026-08-22** | non inviato | trattenuto — **O7 fatto**, la modifica che mancava c'e' |
| 4 | `serie/` — i due driver, 5 patch | non inviato | trattenuto |
| 5 | `int3472-leak-fix/` + `int3472/` | non inviato | trattenuto |
| 6 | `upstream/driver-v2-invio7/` — driver v2, 7 patch + cover | inviato 2026-10-12 16:34 | **2 patch su 7 accettate il 2026-11-12** (3/7 e 6/7, `ipu-bridge`); le altre 5 vedi in fondo |

L'invio 1 e' su lore:
<https://lore.kernel.org/linux-media/20260812105305.32447-1-nicfio@gmail.com/T/#u>

Le tre patch sono in patchwork di linux-media, tutte in stato **New** (raccolte,
nessuno le ha ancora prese in carico):

| Patch | Patchwork |
|---|---|
| 1/3 ipu6 remote pad | `patch/20260812105305.32447-2-nicfio@gmail.com/` |
| 2/3 v4l2-subdev open | `patch/20260812105305.32447-3-nicfio@gmail.com/` |
| 3/3 ipu6 unbind | `patch/20260812105305.32447-4-nicfio@gmail.com/` |

su `https://patchwork.linuxtv.org/project/linux-media/`.

## Come si controlla se c'e' qualcosa di nuovo

Tre posti, in quest'ordine:

1. **Il thread su lore** (link qui sopra) — le risposte umane compaiono li'
2. **Patchwork**, la riga "Checks" della singola patch — ci finiscono gli esiti
   della CI, con il link al messaggio esteso
3. **La ricerca globale** <https://lore.kernel.org/all/?q=nicfio> — prende anche
   le risposte finite su altre liste

**Serve il browser.** `curl` e `WebFetch` prendono la pagina di Anubis
("Controllo se sei un robot") sia su lore che su patchwork: la richiesta non
arriva mai al contenuto. Con Chrome la sfida si risolve da sola in qualche
secondo.

## Il registro

Legenda della colonna **Chi**: `bot` = review automatica, `umano` = persona,
`noi` = trovato da noi rileggendo dopo l'invio. La colonna **Nostro** dice se
il difetto e' in codice che abbiamo scritto noi: e' la distinzione che decide
se dobbiamo rispondere o no.

| ID | Data | Chi | Patch | Gravita' | Nostro | Cosa | Stato |
|---|---|---|---|---|---|---|---|
| O1 | 2026-08-12 | noi | cover | — | si' | nome di funzione sbagliato nella cover | da correggere in v2 |
| O2 | 2026-08-12 | bot | 3/3 | High | **si'** | manca il lock della coda in `isys_notifier_unbind()` | **verificato, da correggere in v2** |
| O3 | 2026-08-12 | bot | 2/3 | Critical | no, ma sulla riga che tocchiamo | `mdev->dev->driver` dereferenziato senza controllo | da decidere |
| O4 | 2026-08-12 | bot | 1/3 | High | no | `r_pad` NULL in `ipu6_isys_video_set_streaming()` | **verificato** — candidato a patch nuova |
| O5 | 2026-08-12 | bot | 1/3 | High | no | traversata dei link senza `graph_mutex`, TOCTOU e UAF | da valutare |
| O6 | 2026-08-12 | bot | 1/3 | Medium | no | `nlanes = 0` in disable: PHY DWC secondaria non spenta | **non riproducibile qui** |
| O7 | 2026-08-12 | bot | 1/3 | High | no | ritorni di `v4l2_subdev_state_get_*()` non controllati | **tocca l'invio 3**, vedi sotto |
| O8 | 2026-08-12 | bot | 3/3 | Critical | no | `video_device_release_empty` + devres: UAF alla chiusura | solo annotato |
| O9 | 2026-08-12 | bot | 3/3 | High | no | doppio ciclo sbagliato nel percorso d'errore di `isys_register_video_devices()` | **verificato** — candidato a patch nuova |
| O10 | 2026-09-03 | noi | 1/3 | — | no | la serie IPU7 in coda nel ramo `ipu6` riscrive le due funzioni che la patch 1 corregge | **verificato, patch rifatta** |

Da O2 a O9 sono tutte dello stesso messaggio: **Sashiko**, un bot di review AI
agganciato alla CI di `linux-media` (`sashiko-bot@kernel.org`), passato il
2026-08-12 alle 11:05 e alle 11:47. I suoi rilievi sono **osservazioni, non
richieste di modifica**: non sono un manutentore, e sono scritti quasi tutti
come domande. Vanno pesati come qualunque commento di uno sconosciuto, cioe'
verificandoli. Le verifiche fatte sono annotate voce per voce qui sotto.

Messaggi originali, per rileggerli interi:

| Patch | Messaggio |
|---|---|
| 1/3 | `.../media-ci@linuxtv.org/message/EGH4EN5QTUMMOP6XMUCVFELZJTMSSPUJ/` |
| 2/3 | `.../media-ci@linuxtv.org/message/BXHOUJNC5D4GDCHSVVYNQ7Y7L2Y3T36P/` |
| 3/3 | `.../media-ci@linuxtv.org/message/U7ZYOVWMTJCKLHZYQLYCZX6KFMA7SICC/` |

su `https://linuxtv.org/mailman3/hyperkitty/list/`.

---

### O1 — La cover letter dice un nome di funzione che non esiste

Nella copia pubblica della cover, il paragrafo su patch 1 dice che il NULL
dereference e' in `ipu6_isys_csi2_get_remote_desc()`. Quella funzione non
esiste: i punti sono `ipu6_isys_csi2_enable_streams()` e
`ipu6_isys_csi2_disable_streams()`. Corretto in locale con `54d6054`, **dopo**
l'invio, quindi l'archivio conserva la versione sbagliata.

Non merita un invio da solo — e' la cover, non il codice, e le patch dicono la
cosa giusta. Sparisce da se' con la v2.

### O2 — Il rilievo che riguarda codice nostro

**E' l'unico degli otto che il bot marca come "New issue"**, cioe' introdotto
dalla nostra patch, ed e' fondato.

La nostra `isys_notifier_unbind()` cicla sulle code del ricevitore CSI-2 e fa:

```c
if (!vb2_is_streaming(q))
        continue;
vb2_queue_error(q);
```

senza prendere il lock della coda. Un `STREAMOFF` concorrente che si infili fra
il controllo e la chiamata lascia una coda ferma marcata con errore, e quel
flag lo pulisce solo `__vb2_queue_cancel()`: la coda resta avvelenata fino allo
`STREAMOFF` successivo. Il caso simmetrico e' uno `STREAMON` che parta subito
dopo il controllo, e riporta l'appeso che la patch doveva togliere.

**Verificato sul sorgente**, non dedotto:

- il lock di quelle code e' `av->mutex` —
  `ipu6-isys-queue.c:841`, `aq->vbq.lock = &av->mutex`
- prenderlo dentro la `.unbind()` **non** rischia di incastrarsi contro il
  `DQBUF` che stiamo cercando di svegliare: `__vb2_wait_for_done_vb()` fa
  `mutex_unlock(q->lock)` prima di addormentarsi e lo riprende al risveglio
  (`videobuf2-core.c`, commento «Driver's lock is released to allow streamoff
  or qbuf to be called while waiting»)

Quindi la correzione e' fattibile ed e' di poche righe: prendere `q->lock`
attorno al controllo e alla marcatura, per ogni coda.

**Resta da verificare prima di scriverla**: che nessun percorso prenda il lock
del notificatore v4l2-async tenendo gia' `av->mutex`, altrimenti si crea un
ordine inverso.

**Con lockdep non si verifichera'** — decisione di Nic del 2026-08-22, dopo che
l'avvio del kernel di debug ha lasciato la macchina senza schermo esterno, dock
ne' touchscreen (`docs/10-kernel-di-debug.md`, sezione "ANDATA MALE"). Quel
kernel non e' utilizzabile su questo tablet e non si ricompila.

## VERIFICA DI O2 FATTA SUL SORGENTE — 2026-08-22

Letta a mano sull'albero del server (`b3366efad`, `v7.2-rc7`). Due risposte, e
la seconda non era la domanda che ci si faceva.

### 1. L'ordine inverso NON c'e'

La correzione stabilirebbe l'ordine **`list_lock` -> `av->mutex`**:
`v4l2_async_unregister_subdev()` prende `list_lock` (`v4l2-async.c:893`) e lo
tiene per tutta la `.unbind()`, che verrebbe chiamata dentro
`v4l2_async_unbind_subdev_one()` (`v4l2-async.c:477`).

Perche' ci sia un'inversione servirebbe un percorso che prende `av->mutex`
**e poi** `list_lock`. Non esiste, e la ragione e' che il perimetro e' chiuso:

- `list_lock` e' una `static DEFINE_MUTEX` privata di `v4l2-async.c`
  (riga 176), presa da **sette** funzioni sole: `__v4l2_async_nf_register`,
  `v4l2_async_nf_unregister`, `v4l2_async_nf_cleanup`,
  `__v4l2_async_nf_add_connection`, `__v4l2_async_register_subdev`,
  `v4l2_async_unregister_subdev`, `pending_subdevs_show` (debugfs)
- in tutto `ipu6` le uniche chiamate a quelle funzioni stanno in
  `isys_notifier_init()` (probe, via `isys_register_devices()`) e
  `isys_notifier_cleanup()` (rimozione dell'auxdev). Nessuna delle due gira
  sotto un lock del nodo video
- `av->mutex` **non viene mai preso esplicitamente dal codice ipu6**: e'
  installato come `aq->vbq.lock` (`ipu6-isys-queue.c:841`) e come
  `av->vdev.lock` (`ipu6-isys-video.c:1306`), quindi lo tiene solo il core
  V4L2/vb2 attorno a ioctl, `mmap`, `poll` e `release` di quel nodo
- la superficie delle ioctl di quel nodo e' `ipu6_v4l2_ioctl_ops`: querycap,
  enum/g/s/try_fmt, reqbufs, create_bufs e le vb2 (qbuf, dqbuf, streamon,
  streamoff, expbuf). Nessuna arriva a `v4l2-async`

**Conclusione: la correzione non introduce nessuna inversione.**

### 2. Ma c'e' un altro problema, e questo e' vero

Nel percorso di rimozione del driver l'ordine e' questo:

```
ipu6_isys_remove()
  isys_unregister_devices()   -> isys_unregister_video_devices()
                              -> ipu6_isys_video_cleanup()
                              -> mutex_destroy(&av->mutex)      <-- DISTRUTTO
  isys_notifier_cleanup()     -> v4l2_async_nf_unregister()
                              -> ... -> isys_notifier_unbind()  <-- la nostra
```

La nostra `.unbind()` gira **dopo** che `av->mutex` e' stato distrutto.
`mutex_destroy()` mette `lock->magic = NULL` e il commento della funzione dice
testualmente che ogni uso successivo e' proibito; `MUTEX_WARN_ON(lock->magic
!= lock)` scatta sia in presa che in rilascio con `CONFIG_DEBUG_MUTEXES`.

Quindi **O2 nella forma descritta — prendere `q->lock` attorno al controllo e
alla marcatura — introdurrebbe l'uso di un mutex distrutto a ogni rimozione
del driver con un sensore agganciato.** Non e' un'inversione, e' peggio: e' un
oggetto morto.

**La patch 3/3 gia' inviata non e' toccata da questo**, verificato: legge solo
`vb2_is_streaming(q)`, e `vb2_video_unregister_device()` ha gia' rilasciato la
coda tenendo il lock, quindi il flag e' 0 e il ciclo non fa niente. E' salva,
ma lo e' **per l'ordine dello smontaggio**, non per costruzione: vale la pena
saperlo.

### Cosa vuol dire per O2

La forma della correzione va cambiata. Due strade, in ordine di preferenza:

1. **Rimettere in ordine lo smontaggio**: chiamare `isys_notifier_cleanup()`
   **prima** di `isys_unregister_devices()`. E' probabilmente giusto di per se'
   — il notificatore andrebbe smontato mentre i nodi video esistono ancora — ma
   e' un cambiamento al percorso di rimozione e vuole una sua giustificazione e
   una sua prova. **Da valutare, non ancora fatto.**
2. **Saltare le code il cui nodo video e' gia' sparito**, con un
   `video_is_registered(&av->vdev)` prima di prendere il lock. Locale e a
   basso rischio, ma e' un cerotto.

Non si va oltre finche' non si sceglie: **O2 non si scrive nella forma
originale.**

### O3 — `driver` puo' essere NULL, e la riga e' nostra

La patch 2/3 riscrive il blocco che prende il modulo proprietario:

```c
if (mdev->dev) {
        struct module *owner = mdev->dev->driver->owner;
```

Il bot osserva che `__device_release_driver()` azzera `dev->driver` durante
l'unbind, e che noi non lo controlliamo — piu' un secondo caso, `mdev` liberato
via devres nella stessa finestra, che e' un use-after-free e non si chiude con
un controllo di NULL.

Il difetto e' **pre-esistente** — mainline dereferenzia la stessa catena senza
controlli — ma la riga la stiamo riscrivendo noi, e questo cambia le cose: e'
il posto dove un revisore chiede «gia' che ci sei». Il controllo su `driver` e'
una riga; il use-after-free su `mdev` e' un problema di ciclo di vita che non
va risolto di straforo dentro una patch che parla d'altro.

**Decisione rimandata** a quando risponde un umano: se nessuno lo solleva,
allargare la patch rischia di trasformare una correzione mirata in una
riscrittura, che e' il modo classico per farla respingere.

### O4 — Lo stesso oops, un piano piu' in su

`ipu6_isys_video_set_streaming()` fa, a `ipu6-isys-video.c:1022`:

```c
r_pad = media_pad_remote_pad_first(&av->pad);
r_stream = ipu6_isys_get_src_stream_by_src_pad(sd, r_pad->index);
```

**Verificato: e' vero, e non c'e' nessun controllo.** E' lo stesso difetto che
correggiamo nella patch 1/3, sullo stesso scenario — link rimossi mentre lo
streaming e' acceso — ma su un'altra funzione, che il bot raggiunge per una via
diversa: `unbind` di `intel_ipu6_isys` stesso invece che del sensore.

E' il candidato piu' promettente a **una patch nuova**, perche' e' della stessa
famiglia di quelle gia' inviate, e' piccolo, e sappiamo gia' riprodurre lo
scenario. Prima pero' va provocato davvero: questo progetto non manda patch per
difetti letti e mai visti.

### O5 — TOCTOU sulla traversata dei link

`media_pad_remote_pad_first()` scorre la lista dei link senza `graph_mutex`,
mentre `media_entity_remove_links()` la modifica tenendolo. Il bot ne deduce
possibile corruzione di lista, e comunque un use-after-free su `remote_sd` fra
il momento in cui lo si trova e quello in cui lo si usa.

Se ha ragione, il controllo di NULL che aggiungiamo nella patch 1/3 **riduce**
la finestra ma non la chiude. Nota importante: **non la peggiora**, quindi non
e' un motivo per rivedere quella patch.

Si sovrappone in parte a `mc-pipeline-fix/`, l'invio 2 non ancora partito, che
attacca lo stesso ciclo di vita da un altro lato (i pad che la pipeline tiene
per puntatore dopo che l'entity e' sparita). Da rileggere insieme quando si
prepara quell'invio.

### O6 — Non riproducibile su questa macchina

Il rilievo dice che sul percorso di disable si passa `nlanes = 0`, e che
`ipu6_isys_dwc_phy_set_power()` spegne entrambe le PHY solo dentro un
`if (nlanes == 4)`: in configurazione a 4 lane la secondaria resterebbe accesa.

**La PHY DWC su questa macchina non viene mai usata.** In `ipu6-isys.c:1146-1151`
la scelta e': `jsl` per IPU6SE, **`dwc` solo per `is_ipu6ep_mtl()`** — Meteor
Lake — e `mcd` per tutto il resto, che e' il nostro caso, Alder Lake-N. Il
GC8034 e' effettivamente a 4 lane (`GC8034_DATA_LANES 4`), quindi la
configurazione ci sarebbe, ma passa da un'altra PHY.

Conclusione: plausibile ma **non verificabile qui**, e questo progetto non manda
patch non provate. Annotato e chiuso.

### O7 — Tocca una patch che non abbiamo ancora inviato

Il bot segnala che `v4l2_subdev_state_get_format()` e
`v4l2_subdev_state_get_crop()` possono tornare NULL e che il ritorno viene
dereferenziato subito, in **due** funzioni: `ipu6_isys_fw_pin_cfg()` e
`ipu6_isys_configure_stream_watermark()`.

E' il rilievo piu' utile degli otto, perche' cade proprio su `ipu6-lock-fix/`,
l'invio 3 gia' scritto e non ancora partito. Verificato caso per caso:

| Funzione | Lock | Controllo NULL | Nostra patch |
|---|---|---|---|
| `ipu6_isys_fw_pin_cfg()` | mancava | mancava | **li aggiunge entrambi** |
| `ipu6_isys_configure_stream_watermark()` | **c'e' gia'** (`v4l2_subdev_lock_and_get_active_state`) | **manca** | **non la tocca** |

Quindi il bot ha ragione a meta' sulla seconda funzione — il lock c'e', il
controllo no — e quella meta' e' un buco vero della nostra patch: copre una
delle due funzioni con lo stesso difetto nello stesso file.

**FATTO — 2026-08-22.** `ipu6-lock-fix/` e' ora di due patch: la 0002 aggiunge
i controlli di NULL in `configure_stream_watermark()`. E' una patch separata e
non un'aggiunta alla 0001 perche' sono due difetti diversi — li' un lock
mancante, qui solo i controlli — ma portano lo stesso `Fixes:`.

Il tag e' **verificato sul diff vero**, scaricato da git.kernel.org, non
dedotto: prima di `58410f62e25d` la funzione chiamava
`ipu6_isys_get_stream_pad_fmt()`, che tornava `-EINVAL` quando l'accessore dava
NULL, e il calcolo del pixel rate stava sotto `if (!ret)`. Quel commit ha tolto
l'aiutante e con lui il controllo.

La correzione non inventa un comportamento nuovo: in caso di errore lascia
`pixel_rate` a zero, che e' esattamente cio' che succedeva prima, e il
controllo gia' presente poco sotto disabilita iwake e lo segnala. La funzione
torna `void` e il chiamante non ha percorso d'errore, quindi non c'e' altro da
fare.

Verifiche fatte: `checkpatch --strict` **0 errori 0 check**; compila pulita con
`W=1`. **Non provata a runtime** — richiederebbe il kernel di debug, che e'
stato abbandonato (`docs/10-kernel-di-debug.md`); il difetto e' comunque un
controllo di NULL mancante su un percorso che in condizioni normali non scatta.

**Resta da fare quando l'invio 3 parte**: assemblare le due patch come serie
`[PATCH 1/2]` e `[PATCH 2/2]`.

### O8 — Grosso, strutturale, non nostro

`av->vdev.release = video_device_release_empty` piu' allocazione devres: alla
rimozione del dispositivo la memoria di `isys` e delle code sparisce, ma un
descrittore ancora aperto in userspace fara' `v4l2_release()` su strutture gia'
liberate.

Se e' vero e' grave, ed e' anche il genere di cosa che non si corregge con una
patch di poche righe: vuol dire dare al `video_device` una distruzione a
riferimenti veri. Fuori portata per adesso, e comunque scorrelato dai nostri
invii. **Solo annotato**, per non perderlo.

### O9 — Un difetto piccolo e verificabile a occhio

Il percorso d'errore di `isys_register_video_devices()`:

```c
fail:
        while (i--) {
                while (j--)
                        ipu6_isys_video_cleanup(&isys->csi2[i].av[j]);
                j = NR_OF_CSI2_SRC_PADS;
        }
```

**Verificato leggendo il sorgente: il ciclo e' sbagliato.** Se
`ipu6_isys_video_init()` fallisce con `i == 0`, `while (i--)` e' subito falso e
non ripulisce **niente**, nemmeno gli `av` della porta 0 gia' inizializzati. Se
fallisce con `i == 1`, decrementa `i` a 0 prima del ciclo interno e ripulisce la
porta 0 invece della porta 1.

E' autocontenuto, si spiega in cinque righe di commit message, e non richiede
hardware particolare per essere argomentato — ma richiede di essere **provato**,
e provocare un fallimento di `ipu6_isys_video_init()` non e' immediato. Secondo
candidato a patch nuova, dopo O4.

### O10 — La patch 1 non si applica piu' al ramo `ipu6` del media tree

Trovato al settimo controllo, il 2026-09-03, guardando cosa si e' mosso sulla
lista mentre noi aspettavamo.

Antti Laakso (Intel) ha mandato **"media: ipu6: Add support for ipu7
hardware"**, 44 patch: v1 e v2 il 21/08, v3 il 27/08. La sua **28/44, "media:
ipu6: Split ipu6 csi2 stream enable/disable"**, riscrive
`ipu6_isys_csi2_enable_streams()` e `ipu6_isys_csi2_disable_streams()` — le
due funzioni, e solo quelle, che corregge la nostra patch 1/3 — e sposta
proprio la chiamata che noi riordiniamo.

Non e' una proposta qualsiasi: **la serie e' gia' applicata** sul ramo `ipu6`
di `git.linuxtv.org/sailus/media_tree.git`, che al 2026-09-03 punta a
`6f6d9729301f` ("media: ipu6: Enable support for IPU 7 and IPU 7.5").

**Verificato scaricando i file di quel ramo, non dedotto:**

| | Esito |
|---|---|
| la patch 1/3 v1 sul ramo `ipu6` | **non applica** — `git apply --check` fallisce a `ipu6-isys-csi2.c:392` |
| il difetto nel codice nuovo | **c'e' ancora**: `remote_pad` dereferenziato senza controllo in tutt'e due le funzioni |
| la patch 2/3 | **regge**: `subdev_open()` in `v4l2-subdev.c` e' identico su `master` |
| la patch 3/3 | **regge**: `isys_async_ops` ha ancora solo `.bound` e `.complete`; `isys_notifier_bound()`, `struct sensor_async_sd`, `av[NR_OF_CSI2_SRC_PADS]` e `ipu6_isys_queue.vbq` sono tutti al loro posto |
| le tre patch su mainline | **applicano pulite** su `v7.3-rc1`: nessuno dei tre file e' cambiato in mainline dall'invio |

Quindi il conflitto non e' con mainline, e' con il ramo di lavoro del
manutentore — cioe' arrivera' in mainline con la 7.4, non prima.

**Cosa si e' fatto, il 2026-09-03:**

- `patches/wip/ipu6-fix-su-ramo-ipu7/0001-*.patch` — la patch 1 riscritta sul
  codice nuovo. Stessa correzione, forma diversa: nel `disable` il ricevitore
  si ferma prima (ora con le due varianti `IS_IPU7(isp)`), poi si cerca il pad
  e si esce se non c'e'. Stesso `Fixes:`, che resta giusto perche' il refactor
  non ha introdotto il difetto, lo ha solo spostato. `checkpatch --strict`:
  **0 errori, 0 check** (l'unico warning e' `Unknown commit id`, il falso
  positivo noto). **Non compilata**: non c'e' piu' un albero del kernel ne' sul
  tablet ne' sul server, ed e' dichiarato dentro la patch stessa, sotto il
  `---`
- `patches/wip/risposta-conflitto-ipu7.txt` — il messaggio per il thread, con
  la patch dentro dopo la riga di forbici. Provato con `git am --scissors` su
  un albero di prova: si applica e produce il commit giusto, con Nic come
  autore. **SPEDITO da Nic il 2026-09-03 alle 22:28:10 CEST** (20:28:20 UTC),
  `Message-ID: <20260903202820.8401-1-nicfio@gmail.com>`, `Result: 250`, un
  messaggio solo. **Recapito verificato alle 22:45**: il thread e' passato da 5 a
  **6 messaggi**, il sesto e' il nostro (`2026-09-03 20:28 UTC`), agganciato
  sotto la cover, con la patch leggibile dopo le forbici

**Perche' un messaggio nel thread e non una v2.** Le tre patch inviate si
applicano ancora a mainline: una v2 che non cambia il codice non e' una v2,
e' un secondo ping travestito, e riazzera la coda di review. Il messaggio
invece porta un fatto nuovo e utile a chi tocca quelle righe adesso — la
serie IPU7 si porta dietro il difetto — e mette il manutentore davanti a una
scelta (quale albero preferisce), che e' il modo educato di farsi rispondere.
Antti Laakso e' in copia perche' il rilievo riguarda la sua serie.

---

## Quando si manda la v2

Non a numero di osservazioni, ma quando succede una di queste:

1. **Un manutentore risponde chiedendo modifiche.** E' il caso normale: si
   risponde nel thread punto per punto, e la v2 porta le sue richieste **piu'**
   tutto quello che nel frattempo e' maturato qui dentro (oggi: O1 e O2).
2. **Un manutentore dice "applicata".** Allora la v2 non esiste per quella
   patch, e cio' che resta aperto — O2 in testa — diventa una patch a se',
   sopra il codice appena entrato.
3. **Passano 10-14 giorni senza nessuna risposta.** Si manda un ping educato
   sul thread, non una v2. Se anche il ping non muove niente, si rimanda la
   serie con `RESEND` e le correzioni raccolte qui.

Quello che **non** fa scattare una v2 e' un rilievo di un bot, per quanto
corretto. O2 e' reale e va corretto, ma da solo non giustifica di rimandare
tutto: si porta con la prima v2 che parte per un motivo vero.

### Deciso il 2026-08-15

Si aspetta ancora, **non meno di una settimana**: prossimo controllo dal
**22 agosto** in poi. Se a quel punto nessun umano si e' fatto vivo, si smette
di aspettare e si lavora sui rilievi di Sashiko.

Cosa vuol dire in concreto, perche' non sono otto lavori ma due:

| | Cosa si fa | Dove va a finire |
|---|---|---|
| **O2** | prendere `q->lock` attorno al controllo e alla marcatura in `isys_notifier_unbind()` | v2 dell'invio 1, insieme a **O1** (il nome di funzione nella cover) |
| **O7** | aggiungere il controllo di NULL in `ipu6_isys_configure_stream_watermark()` | dentro `ipu6-lock-fix/`, prima che l'invio 3 parta |

Gli altri restano dove sono: **O3** in attesa di un umano, **O4** e **O9**
candidati a patch nuove ma solo dopo averli provocati davvero, **O5**, **O6**
e **O8** annotati e chiusi.

**Prerequisito di O2 — CHIUSO COME LIMITE NOTO, 2026-08-22.** Serviva
verificare con `PROVE_LOCKING` che nessun percorso prenda il lock del
notificatore v4l2-async tenendo gia' `av->mutex`. **Non si fara' con lockdep:**
il kernel di debug e' inservibile su questo tablet (config generata con
`localmodconfig`, mancano 108 dei 210 moduli in uso, touchscreen e USB-C
compresi) e si e' deciso di non ricompilarlo. La verifica, se si fa, si fa
leggendo i sorgenti, e va dichiarata per quello che e'.

## Storico dei controlli

| Data | Cosa e' emerso |
|---|---|
| 2026-08-13 | Primo controllo dopo l'invio. Nessuna risposta umana. Thread integro su lore, 3 patch in patchwork stato *New*. Trovata la review Sashiko del 12/08 — da li' O2..O9. La lista e' attiva (Ailus, Verkuil, Pinchart hanno scritto il 10 e l'11), quindi il silenzio non e' un problema di recapito |
| 2026-08-15 | Secondo controllo. **Niente di nuovo.** Thread lore fermo a 4 messaggi (`newest: 2026-08-12`), ricerca globale `?q=nicfio` 4 risultati su 4 tutti nostri. Le tre patch restano *New*, senza delegato; unica voce in Checks sempre `external-ci/sashiko` → `warning`, nessun check aggiunto. Lista molto attiva il 13 e il 14 (Ruoyu Wang, Pengpeng Hou, Brian Daniels, Thierry Reding, Ribalda), quindi e' coda di review, non lista ferma. Nessuna azione: 3 giorni dall'invio, la finestra del ping e' il 22-26 agosto |
| 2026-08-21 | Terzo controllo, un giorno prima della data fissata. **Nessuna risposta umana, di nuovo.** Thread lore fermo a 4 messaggi (`newest: 2026-08-12`); ricerca globale `?q=nicfio` 4 su 4 tutti nostri; le tre patch sempre *New*, senza delegato, unica voce in Checks `external-ci/sashiko` → `warning`. Lista attivissima (ultimo messaggio il 21 alle 06:40 UTC), quindi resta coda di review. Due cose viste di passaggio, nessuna delle due e' una risposta a noi: (a) `[syzbot] KASAN: slab-use-after-free Read in __vb2_queue_cancel (2)` del 20/08 — **non ci riguarda**, e' il percorso d'errore di `em28xx_v4l2_init()` su USB, non l'unbind di un sensore; (b) `[PATCH 0/2] Fix static analyser and compiler warnings in int3472` di **Sakari Ailus** del 20/08 — tocca `tps68470.c` e `discrete.c`, la nostra C3 tocca `clk_and_regulator.c`: **nessuna sovrapposizione di file, nessun conflitto**. Vale la pena saperlo lo stesso: Ailus e' fra i CC dell'invio 1 e in questi giorni sta lavorando su int3472 |
| 2026-08-22 | **Quarto controllo**, primo giorno della finestra del ping. **Ancora nessuna risposta umana.** Thread lore fermo a 4 messaggi (`newest: 2026-08-12`); ricerca globale `?q=nicfio` 4 su 4 tutti nostri; patch ancora *New*, senza delegato, unica voce in Checks `external-ci/sashiko` &rarr; `warning`. Novita' di contesto, non di merito: **la 7.2 e' uscita e la finestra di merge della 7.3 e' aperta** — periodo in cui i manutentori sono al massimo del carico. Verificato che la serie regge lo stesso: nessuno dei tre file toccati e' cambiato fra `v7.2-rc7` e `v7.2`, quindi si applica identica. Preparato il testo del ping in `patches/wip/ping-invio-1.txt` e **INVIATO da Nic alle 13:22:54 CEST** (11:22:58 UTC), `Message-ID: <20260822112258.7727-1-nicfio@gmail.com>`, `Result: 250`. Il primo tentativo era fallito sull'autenticazione (Gmail vuole una password per le app, non quella dell'account): nessun messaggio era uscito, quindi **non ci sono doppioni**. **Verificato su lore**: il thread e' passato da 4 a 5 messaggi e il ping compare come quarta risposta alla cover (`2026-08-22 11:22`), quindi e' agganciato al thread e non ha aperto un discorso separato |
| 2026-08-23 | **Quinto controllo**, il giorno dopo il ping. Nessuna novita': thread sempre a **5 messaggi** (l'ultimo e' il nostro ping), `?q=nicfio` 5 su 5 nostri, le tre patch ancora *New* senza delegato. Nota di metodo: l'API di patchwork (`patchwork.linuxtv.org/api/1.2/patches/?submitter=...`) risponde a `curl` senza Anubis, quindi lo stato delle patch si controlla senza browser; per il thread su lore il browser serve ancora |
| 2026-08-24 | **Sesto controllo.** Tutto invariato: thread a 5 messaggi, `?q=nicfio` 5 su 5 nostri, patch *New* senza delegato. Finestra di merge della 7.3 ancora aperta |
| 2026-09-03 | **Settimo controllo**, dodici giorni dopo il ping. **Ancora nessuna risposta umana**: thread a 5 messaggi, `?q=nicfio` 5 su 5 nostri, le tre patch *New* senza delegato, e in Gmail non c'e' piu' nulla della lista (la copia di ritorno del ping non e' nemmeno in Cestino). La novita' non e' nel thread ma **intorno**: (a) la pull request `[GIT PULL for v7.3] media updates` e' partita il 19/08 e la nostra serie non c'era; (b) **la serie IPU7 di Antti Laakso e' entrata nel ramo `ipu6` di Sakari e riscrive le funzioni della patch 1** — e' O10, con tutte le verifiche; (c) **Sakari e' attivissimo**: risponde in poche ore ad altre segnalazioni IPU6 (il filo di D. Manresa su `ipu-bridge` che non si rilega dopo l'unbind, 27-31/08, e' arrivato a una serie applicata in pochi giorni), quindi il silenzio sulla nostra serie non e' assenza dalla lista. Preparati la patch rifatta e il messaggio per il thread, e **il messaggio e' partito la sera stessa alle 22:28:10 CEST** (`Result: 250`) |
| 2026-09-05 | **Ottavo controllo**, due giorni dopo il messaggio sulla riscrittura IPU7. **Ancora nessuna risposta umana.** Thread lore a **6 messaggi** — il nostro del 03/09 alle 20:28 UTC c'e' e compare come `Re:` alla cover, quindi e' agganciato al thread; ricerca globale `?q=nicfio` **6 su 6 tutti nostri**. Le tre patch in patchwork sempre **New**, senza delegato, e via API nessun *check* e nessun *comment* registrato. In Gmail niente dalla lista (unica posta recente, del 03/09, e' personale e scorrelata). Intorno, nulla che ci tocchi: il ramo `ipu6` di Sakari e' **fermo** alla stessa punta di due giorni fa (`media: ipu6: Enable support for IPU 7 and IPU 7.5`), quindi la patch 1 rifatta si applica ancora; **nessuna v4 della serie IPU7**; Sakari lavora sul contorno di IPU7 (`[PATCH v2 1/1] media: ipu6: Add a Kconfig option for IPU 7, 7.5 support` del 03/09, *Under Review*, e `staging: media: ipu7: Update TODO file`), non sulla nostra serie. Nessuna azione: si e' scritto due giorni fa, tocca aspettare |
| 2026-09-07 | **Nono controllo**, quattro giorni dopo il messaggio sulla riscrittura IPU7. **Ancora nessuna risposta umana**: thread lore fermo a **6 messaggi** (l'ultimo resta il nostro del 03/09 alle 20:28 UTC), ricerca globale `?q=nicfio` **6 su 6 tutti nostri**, le tre patch in patchwork sempre **New**, senza delegato, e via API **zero commenti** e un solo *check* ciascuna, il `sashiko` → `warning` del 12/08. La lista e' viva: l'ultimo messaggio su linux-media e' di oggi alle 06:28 UTC. Intorno, due cose. (a) **Nessuna v4 della serie IPU7** (ferma alla v3 del 27/08) e il ramo `ipu6` di Sakari e' **sempre alla stessa punta** (`media: ipu6: Enable support for IPU 7 and IPU 7.5`), quindi la patch 1 rifatta continua ad applicarsi. (b) **Una seconda serie tocca il nostro file**: `[PATCH v3 00/29] Rework frame descriptors` di Sakari, ancora in discussione il 04/09 con Linus Walleij, contiene `[25/29] media: ipu6: Use v4l2_subdev_get_frame_desc()`, che modifica `ipu6-isys-csi2.c`. **Non ci confligge**: lavora dentro `ipu6_isys_csi2_get_remote_desc()` (righe ~600), mentre la nostra patch 1 sta in `ipu6_isys_csi2_enable_streams()` e `..._disable_streams()` (righe ~356 e ~392), e parte dallo stesso indice mainline `7e539a0c6c92`. Curiosita' senza conseguenze: la funzione che Sakari riscrive e' esattamente quella nominata per sbaglio nella nostra cover letter (**O1**) |
| | **O11 — due indirizzi in CC non esistono piu'.** Il reperto vero di questo controllo non e' sulla lista ma in posta. Il messaggio del 03/09 ha prodotto **due rimbalzi 25 secondi dopo la partenza**, entrambi `550 #5.1.0 Address rejected`: **`bingbu.cao@intel.com`** e **`tian.shu.qiu@intel.com`**. La serie non ne ha sofferto — il messaggio e' arrivato lo stesso a `linux-media@vger.kernel.org` e si legge su lore — ma i due CC personali sono morti. Letto il MAINTAINERS di mainline: la voce `INTEL IPU6 INPUT SYSTEM DRIVER` oggi ha **solo** Sakari Ailus e la lista; Bingbu Cao e' passato ad AMD (`bingbu.cao@amd.com`) e resta solo su qualche driver di sensori, Tianshu Qiu e' **sparito del tutto** dal file. La lista di CC che usiamo dal 12/08 era quindi gia' vecchia al primo invio. Non si puo' dire se anche i due invii precedenti avessero rimbalzato: la posta di quei giorni non c'e' piu'. Corretto `patches/wip/destinatari.txt`; dal prossimo messaggio i CC sono Sakari, Mauro, `linux-kernel`, piu' Antti Laakso per la patch 1. Bingbu Cao al nuovo indirizzo **non** si aggiunge: non e' piu' manutentore di questo codice. **Nessuna azione ora**: si e' scritto quattro giorni fa, e un rimbalzo non e' un motivo per riscrivere |
| 2026-09-11 | **Decimo controllo**, otto giorni dopo il messaggio sulla riscrittura IPU7 e trenta dal primo invio. **Ancora nessuna risposta umana.** Thread lore fermo a **6 messaggi** (l'ultimo resta il nostro del 03/09 alle 20:28 UTC); ricerca su `linux-media` `?q=nicfio` **6 su 6 nostri**, e la stessa ricerca su **tutta lore** (`/all/?q=nicfio`) da' anch'essa **6 risultati, tutti nostri** — quindi non c'e' una risposta finita su un'altra lista. Patchwork: le tre patch sempre **New**, senza delegato, **zero commenti** via API e un solo *check* ciascuna, il `sashiko` &rarr; `warning` del 12/08. In posta niente dalla lista: l'unica traccia resta il thread del 03/09 con i due rimbalzi gia' noti (O11). **Il ramo `ipu6` si e' mosso**, ma per un solo commit: la punta e' passata da `6f6d9729301f` a **`83345575c7f9`** (`staging: media: ipu7: Update TODO file`, Sakari, 03/09 22:56), che tocca **solo** `drivers/staging/media/ipu7/TODO`. L'ultimo commit che tocca `ipu6-isys-csi2.c` e' sempre `media: ipu6: Add support for ipu7 csi2 receiver`. **Riverificato scaricando il file dal ramo: la patch 1 rifatta applica ancora pulita**, e le **tre patch dell'invio 1 applicano ancora pulite sul mainline di oggi** (nessuno dei tre file e' cambiato). Contesto: **7.3-rc2 e' uscita il 06/09**, quindi siamo nella finestra delle correzioni per la 7.3 |
| | **O12 — la serie IPU7 e' arrivata alla v4, e la porta avanti Sakari in persona.** Il 2026-09-07 alle 11:29 UTC e' stata mandata **`[PATCH v4 00/45] media: ipu6: Add support for ipu7 hardware`**, e a mandarla non e' piu' Antti Laakso ma **Sakari Ailus** (44 patch di Antti piu' la sua sul TODO). Cambiamenti dichiarati rispetto alla v3: rinomina dei simboli globali in comune col driver `ipu7`, scelta del driver a runtime via parametri di modulo, aggiornamento del TODO. **Su `ipu6-isys-csi2.c` non cambia niente**: il diffstat e' identico alla v3 (`207 ++-`), la patch `Split ipu6 csi2 stream enable/disable` e' la stessa, e **il difetto e' ancora li'** — lo conferma il fatto che la nostra patch rifatta applica pulita, cioe' le righe di contesto col `remote_pad` dereferenziato senza controllo ci sono ancora tutte. Il punto e' la cronologia: il nostro messaggio del **03/09** diceva a chiare lettere che il refactor si porta dietro l'oops, e **quattro giorni dopo la serie e' stata rimandata senza la correzione e senza una riga di risposta**. **Non e' un silenzio di lista**: nello stesso periodo Sakari ha mandato `[PATCH v2 0/3] Rework IPU6 PCI table` (09/09) e ha risposto **in circa quattordici ore** a una segnalazione IPU6/IVSC nuova di Ricardo Rebou&ccedil;as su Dell XPS 9320 (arrivata il 10/09, risposta l'11/09 alle 07:43 UTC). Come gia' visto col filo di D. Manresa, le segnalazioni di regressione le prende al volo; questa serie no. **Nessuna azione oggi**: si e' scritto otto giorni fa. Ma il piano di questo documento — punto 3, "se anche il ping non muove niente, si rimanda la serie" — e' ormai maturo, e la forma giusta non e' piu' un `RESEND` ma una **v2 con dentro O1 e O2**, visto che la 7.3 e' in `-rc` e la finestra delle correzioni e' aperta |

---

## La v2 dell'invio 1 — preparata il 2026-09-11

In `patches/wip/invio-1-v2/`: cover letter piu' le tre patch, prefisso
`[PATCH v2 n/3]`, thread nuovo con link alla v1 nella cover (non `In-Reply-To`
della v1: e' la forma che i manutentori preferiscono per una versione nuova).

**Il codice non cambia di una riga.** Le tre patch spedite sono esattamente
quelle provate sul silicio ad agosto, e la scelta e' deliberata: non c'e' piu'
un albero del kernel ne' sul tablet ne' sul server, quindi qualunque riga nuova
partirebbe non compilata e non provata. La cover lo dichiara.

### Cosa cambia davvero

| | |
|---|---|
| **O1 — chiuso** | la cover diceva `ipu6_isys_csi2_get_remote_desc()`, funzione che non esiste. La v2 nomina `ipu6_isys_csi2_enable_streams()` e `..._disable_streams()`, come hanno sempre fatto le patch |
| **base** | ribasata e riverificata su `v7.3-rc2` (`df2908090cda`): `git apply --check` pulito per tutt'e tre, e `git am` dell'intera serie su un albero di prova produce i tre commit giusti con Nic come autore |
| **destinatari** | rifatti sul `MAINTAINERS` di `v7.3-rc2` — vedi `patches/wip/destinatari.txt` |
| **`checkpatch --strict`** | **0 errori, 0 warning, 0 check** sulla cover; sulle tre patch 0 errori e 0 check, solo i noti falsi positivi `Unknown commit id` (non c'e' un albero in cui risolvere gli hash) |

### O2 — NON e' entrata come codice, ed e' la decisione piu' importante

Nel resoconto del decimo controllo avevo scritto che la v2 avrebbe portato
"O1 e O2". **Era sbagliato**, e la risposta stava gia' in questo documento:
la verifica sul sorgente del 2026-08-22 conclude testualmente che *«O2 non si
scrive nella forma originale»*. Prendere `q->lock` attorno al controllo e alla
marcatura userebbe un mutex gia' distrutto: `isys_remove()` chiama
`isys_unregister_devices()` **prima** di `isys_notifier_cleanup()`, e la prima
finisce in `ipu6_isys_video_cleanup()` -> `mutex_destroy(&av->mutex)`.
Riletto sul sorgente di `v7.3-rc2` l'11/09: l'ordine e' ancora quello.

Quindi la v2 non prende il lock. Porta invece, sotto il `---` della patch 3
(quindi fuori dal messaggio di commit), una nota che dice tre cose:

1. che il controllo e la marcatura **non** sono sotto lock, e che e' voluto;
2. **perche'** non si puo': il mutex a quel punto e' distrutto, e prenderlo
   sarebbe un oops con `CONFIG_DEBUG_MUTEXES`;
3. che la correzione giusta e' probabilmente **smontare il notificatore prima
   dei nodi video** — che renderebbe lo smontaggio lo specchio del montaggio,
   visto che `isys_register_devices()` registra i video per primi e inizializza
   il notificatore per ultimo, e il suo stesso percorso d'errore srotola in
   quell'ordine — e che la si scrive volentieri come seguito, se il
   manutentore e' d'accordo.

**Perche' cosi' e non con la patch dentro.** La patch dello smontaggio e' una
riga sola e l'argomento e' solido, ma tocca il percorso di rimozione del driver
e non la si puo' provare. La forza di questa serie e' che ogni riga e' stata
provata sull'hardware: mettere dentro una riga non provata la indebolisce.
E quella scelta non era mia da fare in silenzio — il documento la teneva
aperta apposta (*«non si va oltre finche' non si sceglie»*).

C'e' anche un guadagno secondario: la nota e la domanda sull'albero mettono il
manutentore davanti a **due domande concrete a cui e' piu' facile rispondere
che tacere**. Dopo trenta giorni di silenzio, e' l'unica leva che resta.

### La domanda sull'albero, in fondo alla cover

Detto che la patch 1 non si applica al ramo `ipu6` per via del refactor IPU7,
che il difetto li' c'e' ancora, e che la versione ribasata sta nel thread della
v1; e chiesto quale base preferisce, offrendo di rimandare su quella. Le patch
2 e 3 si applicano a tutt'e due gli alberi.

### SPEDITA il 2026-09-11 alle 21:48 CEST

`git send-email` da `patches/wip/invio-1-v2/`, quattro messaggi, tutti
`Result: 250`. Orari e `Message-ID`:

| | Ora (CEST) | Message-ID |
|---|---|---|
| cover `[PATCH v2 0/3]` | 21:48:51 | `<20260911194854.78894-1-nicfio@gmail.com>` |
| `[PATCH v2 1/3]` | 21:48:52 | `<20260911194854.78894-2-nicfio@gmail.com>` |
| `[PATCH v2 2/3]` | 21:48:53 | `<20260911194854.78894-3-nicfio@gmail.com>` |
| `[PATCH v2 3/3]` | 21:48:54 | `<20260911194854.78894-4-nicfio@gmail.com>` |

**Nessun rimbalzo**, ed era il punto: i due indirizzi Intel morti non ci sono
piu' (O11). L'ultima volta i `550 #5.1.0` erano arrivati 25 secondi dopo la
partenza.

**Il primo tentativo era fallito, e non per colpa del comando.** Incollando
nel terminale il comando scritto su piu' righe, i backslash di continuazione
sono arrivati con degli spazi dopo: bash non ha continuato la riga, `git
send-email` e' partito senza argomenti (`fatal: argomento ' ' ambiguo`) e le
righe successive sono finite alla shell come comandi a se' (`--to=...:
comando non trovato`). Nessun messaggio e' uscito in quel tentativo, quindi
**non ci sono doppioni**. Rimediato mettendo il comando su una riga sola
dentro uno script. **Da ricordare per il prossimo invio: comando su una riga
sola, o in uno script — mai incollato a mano su piu' righe.**

**Recapito verificato su lore alle 22:0x.** Il thread nuovo e' completo e ben
formato: la cover e, agganciate sotto di lei, tutt'e tre le patch
(`In-Reply-To` e `References` puntano alla cover, quindi e' un thread solo e
non quattro discorsi separati). Nota di metodo: al primo controllo, un paio di
minuti dopo l'invio, lore mostrava **tre** messaggi su quattro — mancava la
3/3, che pure Gmail dava partita con `Result: 250`. Era solo ritardo di
indicizzazione: al controllo successivo c'erano tutte e quattro. **Non
allarmarsi e non rimandare niente se manca un messaggio subito dopo l'invio.**

Il thread della v1 resta fermo a 6 messaggi e non e' stato toccato: la v2 e'
un thread nuovo, con il link alla v1 dentro la cover, che e' la forma voluta.

## LA PRIMA RISPOSTA UMANA IN UN MESE — 2026-09-12

**Sakari Ailus ha risposto alla cover della v2 il 2026-09-12 alle 12:23 CEST**
(13:23 EEST da parte sua), circa **quattordici ore e mezza** dopo l'invio, in
copia a tutta la lista. Message-ID
`<aqUoLr0JFGEBiJIf@kekkonen.localdomain>`. Dopo trentun giorni di silenzio
sulla v1, due solleciti ignorati e una serie IPU7 ripubblicata da lui senza
raccogliere il difetto segnalato: **la v2 come thread nuovo ha funzionato.**
Non e' una prova, ma e' l'unica variabile che avevamo cambiato.

Il testo, per intero:

> Thanks for the patchset. These are known issues and unfortunately unbinding
> drivers while streaming isn't supported on MC-enabled drivers currently.
> This is a MC/V4L2 framework limitation and cannot be meaningfully worked
> around in drivers.

**E' un no in blocco alla serie**, non una richiesta di modifiche: nessun
commento riga per riga, nessun `Reviewed-by`, nessun `Nacked-by` formale, e
**nessuna risposta alle due domande aperte** (quale albero per la patch 1,
l'ordine dello smontaggio della nota sotto il `---` della patch 3).

Va riconosciuto il lato buono: **«known issues» conferma che i difetti sono
reali e gia' noti.** Non contesta l'analisi, contesta che valga la pena
correggerli li'.

### Perche' la risposta non copre tutta la serie

Copre la patch 1 e la patch 3: sono davvero modifiche al driver IPU6 per lo
scenario che lui dichiara non supportato. **Non copre la patch 2**, e il
motivo e' verificabile, non opinabile. La patch 2 modifica
`drivers/media/v4l2-core/v4l2-subdev.c`, cioe' **il framework stesso** — esattamente
il posto che Sakari indica come quello giusto quando dice che nei driver non
si puo' fare.

**Catena verificata il 2026-09-12 sul sorgente di mainline attuale**, scaricando
i file da git.kernel.org (niente Anubis, basta `curl`). Dentro
`v4l2_device_unregister_subdev()` (`v4l2-device.c`) l'ordine e':

1. `sd->v4l2_dev = NULL;`
2. `media_device_unregister_entity()` → `__media_device_unregister_entity()`
   → `media_gobj_destroy()`, che esegue `gobj->mdev = NULL` e quindi azzera
   `sd->entity.graph_obj.mdev`
3. `video_unregister_device(sd->devnode)` — **il nodo in `/dev` sparisce per
   ultimo**

Fra il passo 1 e il passo 3 `/dev/v4l-subdevN` e' ancora apribile mentre i due
puntatori sono gia' a zero, e `subdev_open()` in mainline **oggi** esegue
`if (sd->v4l2_dev->mdev && sd->entity.graph_obj.mdev->dev)` senza controllarli.
Confermato anche che `media_gobj_destroy()` azzera davvero il puntatore, che
era l'anello su cui l'argomento poteva cadere.

**Il punto forte: non serve nessuna ripresa in corso, e non c'entra l'IPU6.**
Vale per qualunque sotto-dispositivo con un nodo in `/dev` e per qualunque via
di rimozione — unbind, scaricamento del modulo, PCI/USB staccata a caldo.

**E questo era gia' scritto nella patch 2 spedita**: il messaggio dice che
l'oops non e' stato provocato, ci e' inciampato `v4l_id` di udev da solo, e che
la finestra e' aperta dal 2011. **Il difetto non era nascosto, era mal
inquadrato**: sepolto sotto un titolo di serie che parlava di scollegamento
durante la ripresa. Chi ha trecento messaggi da smaltire legge il titolo e la
cover. **Lezione per i prossimi invii: il titolo della serie decide come viene
letta ogni patch dentro di essa. Non mettere sotto un cappello ristretto una
patch che ha portata piu' ampia — va spedita per conto suo.**

**Contro-argomento onesto, da non dimenticare**: l'`unbind` richiede i permessi
di root, quindi non e' un buco di sicurezza sfruttabile da un utente qualsiasi,
e un manutentore ha il diritto di metterlo in fondo alla coda.

### La replica — SPEDITA il 2026-09-12 alle 13:20 CEST

Message-ID `<178921105204.97510.7044638844562147207@gmail.com>`.
**Recapito verificato su lore**: indicizzata e agganciata sotto il messaggio di
Sakari, thread a 6 messaggi. Corpo in
`patches/wip/risposta-a-sakari-v2.txt`.

**La strategia, da riusare**: *concedere il grosso per salvare il pezzo che
regge*.

- **Patch 1 e 3 ritirate esplicitamente.** Su quelle ha ragione. Difenderle
  avrebbe fatto ripetere la stessa risposta valida per tutte e tre.
- **Colpa dell'inquadramento presa su di se'** («that is my fault»), cosi' la
  replica non e' «ti sei sbagliato» ma «mi sono spiegato male».
- **Le due domande aperte tolte**: chiedere su quale albero ribasare presuppone
  un'accettazione che non c'e'. Una richiesta sola.
- **Una via d'uscita facile in fondo**: «se preferisci te la rimando da sola,
  con una cover che non nomina lo scollegamento». Qualunque risposta dia,
  resta una strada avanti; e un «si'» esplicito vale piu' di una patch
  rispedita a freddo.

### Lo script d'invio

`patches/wip/invia-risposta-a-sakari.sh`, **riutilizzabile per le prossime
risposte**. Risolve le tre trappole note: comando mai su piu' righe incollate a
mano; `In-Reply-To` e `References` messi a mano cosi' la risposta non apre un
thread nuovo; password per le app di Google chiesta a ogni invio, mai salvata e
mai passata dalla riga di comando (sarebbe visibile con `ps`). Legge le
impostazioni SMTP da `git config`, mostra il messaggio completo, chiede `SI`
per confermare. Con `--prova` costruisce e mostra tutto senza spedire.

### Prossimo passo

Si aspetta. Se entro sette-dieci giorni non arriva niente, **rispedire la patch
2 da sola**, con una cover che non nomini mai lo scollegamento durante la
ripresa: e' la strada con la probabilita' piu' alta, e il silenzio di Sakari
non la ostacola. Le altre della coda (`int3472-leak-fix` in particolare) non
sono toccate da questa obiezione.

## PRIME PATCH ACCETTATE — 2026-11-12

Notifica di Patchwork (patchwork.linuxtv.org, 14:32): due patch della serie
driver v2 (invio 6 della tabella, cartella `upstream/driver-v2-invio7/`,
spedita il 2026-10-12) passano da **Under Review** ad
**Accepted**:

| Patch | Patchwork |
|---|---|
| v2 3/7 media: ipu-bridge: Add GalaxyCore GC5035 and GC8034 | `patch/20261012143443.34897-4-nicfio@gmail.com/` |
| v2 6/7 media: ipu-bridge: Add the GC5035 binning link frequency | `patch/20261012143443.34897-7-nicfio@gmail.com/` |

Sono le due voci di `ipu-bridge` (semaforo 4 del README): il kernel imparera'
a riconoscere i due sensori `GCTI*`. I due driver veri e propri (1/7, 2/7) e le
patch di crop e binning (4/7, 5/7, 7/7) **non** sono nella notifica: il loro
stato va controllato su Patchwork.

### Quando arrivano in mainline

Quel giorno mainline era a `v7.4-rc2`: la merge window della 7.4 e' chiusa.
Accettate cosi' presto nel ciclo, entrano con ogni probabilita' nella pull
request dei media per la **7.5** — merge window a gennaio 2027, `v7.5-rc1`
subito dopo, release attorno a marzo 2027. La 7.6 solo in caso di intoppi.

Verifica (Fase 6 della `ROADMAP.md`), da fare a gennaio 2027:

```bash
git log --oneline --author=Fiorillo -- drivers/media/pci/intel/ipu-bridge.c
git describe --contains <sha>     # versione in cui sono entrate
```


## COMMIT IN media.git/next — 2026-11-14

Due mail di `media-ci@linuxtv.org` (lista `linuxtv-commits`), sabato
14/11 alle 23:05 e 23:06: Sakari Ailus ha messo le due patch nel ramo
`next` di media.git («Patch committed. Thanks, Sakari Ailus»). Nessuna
richiesta, niente a cui rispondere.

| Patch | Ora | Tag nel commit | Blob `ipu-bridge.c` |
|---|---|---|---|
| v2 3/7 media: ipu-bridge: Add GalaxyCore GC5035 and GC8034 | 23:05 | Reviewed-by Daniel Scally, SoB Nicola, SoB Sakari | `c2ed7ea70dc2..7ccbbf88e524` |
| v2 6/7 media: ipu-bridge: Add the GC5035 binning link frequency | 23:06 | SoB Nicola, SoB Sakari | `7ccbbf88e524..5e419c7b9287` |

Il contenuto è identico a quello inviato: `GCTI5035` con 175200000 e
422400000, `GCTI8034` con 268800000. Le mail non riportano gli SHA dei
commit: si ricavano a gennaio con i comandi qui sopra. Le altre cinque
patch della serie (1/7, 2/7, 4/7, 5/7, 7/7) restano aperte.


## NEL TREE DI LINUS — 2026-12-22

Le due patch sono entrate con il merge `media/v7.5-1` (`36a892d0dc`) e
usciranno con la 7.5:

- `082ad1bdb4f3` — v2 3/7 media: ipu-bridge: Add GalaxyCore GC5035 and GC8034
- `55271157078b` — v2 6/7 media: ipu-bridge: Add the GC5035 binning link frequency

Le altre cinque patch erano state ritirate il 2026-10-13 (quindi non sono
aperte, come scritto sopra) e cercano un responsabile: vedi `README.md`.

# iOS Update Monitor for macOS

App SwiftUI per seguire le release Apple, cercare firmware IPSW/OTA, scaricarli dai CDN Apple e consultare alcune diagnostiche USB dell'iPhone.

## Funzioni

- Dashboard e ricerca di release Apple, con cache locale resistente a feed vuoti o temporaneamente non disponibili.
- Catalogo IPSW completo da IPSW.me API v4 e controllo disponibilità Apple GDMF. Il catalogo è ordinato per data/versione; la firma è un dato osservato dal provider terzo, non un'attestazione Apple. OTA resta su IPSW.info perché IPSW.me v4 non li espone.
- Cache condizionale del catalogo Apple GDMF tramite ETag/Last-Modified quando forniti; se la rete fallisce, i dati salvati sono marcati come potenzialmente obsoleti.
- Ricerca dei modelli per nome o identificatore, download sequenziali con coda persistente, pausa/ripresa tramite resume data URLSession quando disponibile, avanzamento limitato a quattro aggiornamenti UI al secondo e controlli di dimensione/SHA-256 quando i metadati li forniscono.
- Refresh automatico ogni ora mentre la sezione Firmware è aperta.
- Diagnostica USB tramite libimobiledevice: modello, versione iOS, build, carica, cicli, salute stimata e spazio usato/libero quando iOS espone quei dati.
- One-click Device Audit in sola lettura con report JSON; UDID oscurato per impostazione predefinita. Il firmware analyzer mostra un indice euristico con verifiche superate, fallite e sconosciute.
- Installazione via Apple Configurator `cfgutil` di IPSW riportati come firmati: scegli il dispositivo compatibile e avvia Update o Restore con doppia conferma.
- Interfaccia rinnovata con tema Sistema/Chiaro/Scuro, superfici Liquid Glass attivabili su macOS 26 o successivo, materiali nativi di fallback, animazioni che rispettano Riduci movimento e icona inclusa nel bundle.

## Requisiti

- macOS 14 o successivo.
- Xcode 16 o successivo per compilare.
- La diagnostica USB richiede libimobiledevice e l'autorizzazione del Mac sul dispositivo. Installa il tool con `brew install libimobiledevice`.
- Il flash richiede Apple Configurator e i relativi Automation Tools (`Configurator > Install Automation Tools`).

## Creare il bundle .app

Compila prima lo scheme `iOSUpdateMonitor` in Xcode. Poi esegui dalla cartella del progetto:

```bash
./Tools/build-app.sh
```

Lo script prende l’eseguibile Debug compilato da Xcode e lo mette in un bundle macOS standard in `dist/iOSUpdateMonitor.app`; non usa il binario SwiftPM, che in questo ambiente termina all’avvio. Il bundle è firmato ad hoc per uso locale e non è firmato Developer ID né notarizzato per la distribuzione. Per una distribuzione esterna servono firma Developer ID e notarizzazione.

Per avviare e verificare il prodotto direttamente da Xcode, apri `Package.swift` e premi Run.

## Firmware e ripristino

IPSW.me API v4 fornisce i record IPSW, con URL diretti ai CDN Apple. IPSW.info API v1 è mantenuta solo per i pacchetti OTA, non presenti nella risposta v4 verificata. I payload vengono scaricati soltanto quando richiesti e i file restano locali. Il refresh periodico aggiorna i risultati mentre Firmware Center è aperto.

Lo stato di firma proviene da un servizio terzo e può essere in ritardo rispetto ad Apple. Controlla la firma prima di un ripristino. La vista Apple GDMF mostra l'ultima versione iOS pubblicata nel catalogo ufficiale; GDMF non fornisce da solo tutti gli URL IPSW.

La coda download viene salvata in Application Support. Un download attivo trovato al successivo avvio viene rimesso in coda dall'inizio; i dati resume forniti da URLSession sono conservati per i download messi in pausa esplicitamente. La ripresa dipende dal supporto del server e da URLSession: se i dati non sono disponibili o non sono più validi, l'app segnala il riavvio dall'inizio. Questa build non supporta download paralleli, segmentazione HTTP Range, priorità, pianificazione, retry configurabili o limite di banda.

Il flash viene eseguito da Apple Configurator tramite `cfgutil`, non da un protocollo proprietario dell'app. L'app limita il comando al dispositivo collegato compatibile selezionato e a un IPSW scaricato, con firma riportata attiva. Apple Configurator verifica nuovamente file e firma durante l'operazione. Restore cancella i dati; Update tenta di conservarli, ma recovery o alcuni pacchetti possono comunque cancellarli. Fai un backup e non scollegare il telefono durante l'installazione. La disponibilità di salute batteria e spazio dipende dalle informazioni che iOS espone via USB.

## Dimensioni

L'app resta piccola. I firmware possono occupare molti gigabyte e vengono scaricati su richiesta nella cartella scelta; aggiungere dati vuoti per raggiungere 200 MB renderebbe il bundle più grande senza migliorare le funzioni.

## Sorgenti

- [Apple Developer Releases RSS](https://developer.apple.com/news/releases/rss/)
- [Apple GDMF](https://gdmf.apple.com/v2/pmv)
- [API IPSW.me v4 dispositivi](https://api.ipsw.me/v4/devices)
- [API IPSW.me v4 firmware per dispositivo](https://api.ipsw.me/v4/device/iPhone17,2?type=ipsw)
- [Documentazione API OTA IPSW.info](https://ipsw.info/api/docs)
- [Guida Apple Configurator: aggiornare o ripristinare dispositivi](https://support.apple.com/guide/apple-configurator-mac/cad789a3f0bd/mac)
- [libimobiledevice](https://libimobiledevice.org/)

# MeteoAM Widget per macOS

Widget nativo macOS (Swift + SwiftUI + AppKit) che mostra le previsioni meteorologiche utilizzando l'API **MeteoAM** del **Servizio Meteorologico dell'Aeronautica Militare** (`api.meteoam.it`).

## Funzionalità principali

- **Widget sulla Scrivania** in stile vetro traslucido con sfondi dinamici in base alle condizioni cielo (giorno/notte, sereno, velato, nuvoloso, pioggia, temporale, neve, nebbia).
- **3 dimensioni**:
  - **Piccolo**: località, temperatura attuale, icona e condizione, min/max e probabilità di pioggia.
  - **Medio**: riepilogo attuale, prossime 6 ore, vento, umidità e pressione.
  - **Grande**: riepilogo completo, 4 indicatori meteo (vento, umidità, pressione, prob. pioggia), fascia oraria 7 ore, previsioni giornaliere 5 giorni con barre termiche min/max e modelli (`ICON-IT` / `ECMWF`).
- **Menu nella barra dei menu** con icona e temperatura in tempo reale.
- **Ricerca località**: 12 città italiane principali preimpostate, ricerca libera di qualsiasi comune/città e supporto alla posizione attuale (CoreLocation).
- **Personalizzazione**:
  - Livello finestra: *Sulla Scrivania*, *Sempre in primo piano* o *Finestra normale*.
  - Blocco posizione e memoria automatica della posizione/dimensione.
  - Unità vento: **km/h** o **nodi (kt)**.
  - Aggiornamento automatico ogni **15**, **30** o **60 minuti** (con cache locale offline).
  - Opzione **Avvia al login**.

## Avvio rapido

L'applicazione compilata e firmata ad-hoc si trova in:

```bash
open build/MeteoAMWidget.app
```

Per tenerla comodamente nella cartella Applicazioni e abilitare l'avvio automatico al login:

```bash
cp -r build/MeteoAMWidget.app /Applications/
open /Applications/MeteoAMWidget.app
```

> **Controlli rapidi**: passa il mouse sopra il widget per mostrare la barra rapida (cerca città, aggiorna, cambia dimensione, blocca/sblocca posizione) oppure fai **clic destro** sul widget o usa l'icona nella **barra dei menu**.

## Compilazione e test

Non richiede Xcode completo: compila direttamente con **Swift Command Line Tools** (macOS 14+).

```bash
# Compila e rigenera build/MeteoAMWidget.app
./build.sh

# Esegui i test unitari sul parser MeteoAM
swift test
```

## Origine dati

- **Previsioni meteo**: `https://api.meteoam.it/deda-meteograms/api/GetMeteogram/preset1/{lat},{lon}` (Servizio Meteorologico dell'Aeronautica Militare — modelli `ICON-IT` ed `ECMWF`).
- **Geocoding per la ricerca per nome**: Open-Meteo Geocoding API (solo per convertire il nome della città in coordinate lat/lon).

> Nota: l'endpoint `api.meteoam.it` non è un'API pubblica ufficialmente documentata con SLA; potrebbe variare in futuro.

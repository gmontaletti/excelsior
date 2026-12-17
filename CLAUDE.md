# Progetto: serie storiche Excelsior (Unioncamere), bollettini mensili Lombardia

## Obiettivo
Scaricare i bollettini mensili Excelsior e costruire serie storiche per la Lombardia e le sue province.

## Fonti
- Indice dei bollettini: https://excelsior.unioncamere.net/excelsior-bts/geo/chooser/bollettini/month
- File Lombardia: https://excelsior.unioncamere.net/sites/default/files/BOLLETINI-XLS/AAAA/MM/LOM.xlsx
- Disponibili da aprile 2025 a ottobre 2026 (19 file). Ottobre 2024 - marzo 2025 restituiscono 404 con questo schema di percorso, da verificare con altri percorsi.

## Stato (17 dicembre 2026)
- Analisi completata, vedi `report_serie_storiche_excelsior_LOM.md`.
- `ricostruzione_serie_excelsior.R` scarica i file mancanti in `EXCELSIOR_RAW_DIR` (default `data_raw/`; 19 file, aprile 2025 - ottobre 2026), ricostruisce la Tavola 13 e la scrive nella tabella PostgreSQL `public.excelsior_tav13` (7.209 righe, 13 territori, agosto 2024 - ottobre 2026). Non scrive più CSV.
- La Tav1 dei bollettini con layout precedente è calcolata solo per il confronto stampato nel log (sezione C) e non viene salvata.
- `serie_tav13_lombardia_province.csv` e `serie_bollettini_mensili_old_tav1.csv` sono gli output dell'esecuzione del 27 ottobre 2026, conservati come riferimento.
- Nessuna differenza tra le versioni di agosto, settembre e ottobre 2026 della Tavola 13 sui mesi sovrapposti.
- Versionamento con git dal 17 dicembre 2026. Esclusi da git: `data_raw/` (bollettini scaricabili), `output/` (rigenerabile dagli script), `excelsior.env`, `excelsior_deploy.zip`.

## Variabili chiave e analisi di ridondanza (17 dicembre 2026)
- `analisi_ridondanza_variabili.R` misura variabilità (scomposizione territorio/mese/residuo, CV tra province) e correlazione (trasversale sulle medie delle 12 province; temporale entro provincia, grezza e destagionalizzata) delle variabili della Tavola 13. Gruppi professionali e settori in quote su Entrate, Entrate in log, Lombardia esclusa dai calcoli. Risultati in `report_ridondanza_variabili.md`, grafici e RDS in `output/ridondanza/`.
- `Dirigenti` esclusa dall'analisi: 278 celle mancanti su 351.
- Sottoinsieme adottato (5 variabili): Entrate, % imprese assumenti, Entrate di difficile reperimento, Laureati+ITS, quota Turismo su Entrate. Spiega in media il 61% della varianza tra province delle variabili escluse (31% senza Turismo); restano poco coperte Commercio e Professioni non qualificate.
- Le correlazioni tra province sono fragili (n = 12, sensibili a Milano e Sondrio). Nel tempo la correlazione Entrate - % imprese assumenti (0,92) è quasi solo stagionalità comune (0,25 destagionalizzata).
- `grafici_variabili_chiave.R` produce in `output/grafici/` un PNG per variabile (serie mensile, un pannello per provincia, Lombardia come riferimento tratteggiato per le quote) e il riepilogo `05_riepilogo_ultimi_12_mesi.png` (media degli ultimi 12 mesi; Lombardia esclusa dal pannello Entrate). La quota turismo è calcolata nello script, non è salvata nel database.
- Entrambi gli script leggono `serie_tav13_lombardia_province.csv` (tengono la versione più recente per cella), non la tabella PostgreSQL.

## Esecuzione con Docker
- File: `Dockerfile`, `.dockerignore`, `excelsior.env.example` (modello delle variabili; copia locale `excelsior.env`, esclusa dall'immagine).
- Build: `docker build -t excelsior:dev .`
- Esecuzione: `docker run --rm --env-file excelsior.env -v "$PWD/data_raw:/data/raw" excelsior:dev`. Il volume evita di riscaricare i bollettini già presenti.
- Credenziali: `PG_HOST`, `PG_PORT` (default 5432), `PG_DBNAME`, `PG_USER`, `PG_PASSWORD`, `PGSSLMODE` opzionale; accettati gli alias `POSTGRES_HOST`, `POSTGRES_PORT`, `POSTGRES_DB`, `POSTGRES_USER`, `POSTGRES_PASSWORD`. Le virgolette esterne ai valori vengono rimosse. La password non compare nei messaggi.
- Tabella di destinazione: `public.excelsior_tav13 (territorio, sezione, variabile, periodo date, valore double precision, versione)`, chiave primaria `(territorio, sezione, variabile, periodo)`. Creata solo se assente, mai eliminata: a ogni esecuzione `TRUNCATE` e `INSERT` nella stessa transazione, con verifica del conteggio prima del `COMMIT`. Un errore lascia i dati dell'esecuzione precedente.
- Connessione con RPostgres, scelta esplicita di questo progetto in deroga alla regola DuckDB del CLAUDE.md radice.
- Esecuzione senza Docker: `Rscript ricostruzione_serie_excelsior.R` con le stesse variabili d'ambiente.

## Struttura dei file
- Fino a luglio 2026: 9 tavole, solo Lombardia, nessuna serie storica.
- Da agosto 2026: 13 tavole, Lombardia e 12 province.
- Il foglio `Tav10` dei file da agosto 2026 contiene la Tavola 13: serie mensile a finestra mobile di 25 mesi, 13 territori, 21 variabili. L'unione delle versioni di agosto, settembre e ottobre 2026 copre agosto 2024 - ottobre 2026.
- I nomi dei fogli non coincidono con la numerazione delle tavole. Identificare le tavole dal titolo in cella B2.
- Tavola 13: valori da 100.000 in su arrotondati alle migliaia. Bollettini mensili: arrotondamento alle decine.
- Aprile-giugno 2025 rivisti al rialzo (+2,7%, +2,4%, +1,7%) rispetto alla prima pubblicazione.

## Prossimi passi
1. Eseguire il container sul server PostgreSQL di destinazione e verificare la tabella `public.excelsior_tav13`.
2. Impilare le tavole trasversali (età, istruzione, difficoltà di reperimento, contratti, settore) da aprile 2025 e verificare la comparabilità tra i due layout.
3. Verificare i mesi ottobre 2024 - marzo 2025 con percorsi alternativi: serve solo per le tavole trasversali, la Tavola 13 copre già da agosto 2024.
4. Salvare le serie in formato lungo; valutare la pubblicazione nel data lake (`dlake::lake_publish()`) secondo la regola del CLAUDE.md radice.
5. Decidere se calcolare la quota turismo nella pipeline o in una vista del database, e se far leggere agli script di analisi la tabella PostgreSQL invece del CSV di riferimento.
6. Report unico (Quarto) con grafici e risultati dell'analisi di ridondanza.

## Convenzioni
- Linguaggio R con data.table, DuckDB, ggplot2, Quarto. Pacchetti gestiti con renv, test con testthat.
- Testi in italiano, tono tecnico e formale, stile accademico, markdown.

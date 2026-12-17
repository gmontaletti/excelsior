# Bollettini mensili Excelsior, Lombardia: serie storiche ricostruibili

Data della verifica: 27 ottobre 2026. Fonte: file `LOM.xlsx` pubblicati su excelsior.unioncamere.net, cartella `BOLLETINI-XLS/<anno>/<mese>/`.

## 1. Disponibilità dei file

| Periodo | Esito |
|---|---|
| Ottobre 2024 - marzo 2025 (6 mesi) | HTTP 404 con lo schema di percorso corrente |
| Aprile 2025 - luglio 2026 (16 mesi) | Disponibili, circa 0,7 MB ciascuno |
| Agosto 2026 - ottobre 2026 (3 mesi) | Disponibili (1,1 MB, 1,1 MB, 5,3 MB) |

I file effettivamente scaricabili sono 19, non 24. I sei mesi mancanti non pregiudicano le serie principali, perché la Tavola 13 dei bollettini recenti li copre (sezione 3).

## 2. Due strutture del file

| | Fino a luglio 2026 | Da agosto 2026 |
|---|---|---|
| Tavole | 9 (Tav1-Tav8, Tav10 del foglio) | 13 |
| Dettaglio territoriale | Solo Lombardia | Lombardia e 12 province |
| Competenze richieste | Presente (Tavola 5) | Assente |
| Serie storica | Assente | Tavola 13 (foglio `Tav10`) |

I nomi dei fogli non coincidono con la numerazione delle tavole. Nel layout recente il foglio `Tav3` contiene la Tavola 6, il foglio `Tav10` la Tavola 13. L'identificazione va fatta sul titolo in cella A2, non sul nome del foglio.

## 3. Serie ricostruibili

### 3.1 Tavola 13: serie mensile per territorio

Il bollettino di ottobre 2026 riporta 25 mesi (ottobre 2024 - ottobre 2026). Quello di agosto 2026 parte da agosto 2024. L'unione delle tre versioni copre quindi agosto 2024 - ottobre 2026, cioè 27 mesi.

Territori: Lombardia, Varese, Como, Sondrio, Milano, Bergamo, Brescia, Pavia, Cremona, Mantova, Lecco, Lodi, Monza e Brianza (13 unità, 21 variabili ciascuna).

Variabili:

- Entrate previste (valori assoluti) e quota di imprese assumenti (%).
- Entrate per grande gruppo professionale (8 voci, valori assoluti).
- Entrate per settore: primario, industria, costruzioni, commercio, turismo, altri servizi (valori assoluti).
- Caratteristiche in percentuale: difficile reperimento, under 30, femminili, stranieri, laureati e ITS.

Controllo di coerenza: le versioni di agosto, settembre e ottobre 2026 coincidono in tutte le 13.164 celle numeriche confrontabili. Non risultano revisioni tra le tre versioni.

### 3.2 Totale e grandi gruppi dai bollettini mensili precedenti

Per aprile 2025 - luglio 2026 la Tavola 1 fornisce, per la sola Lombardia, il totale delle entrate e la distribuzione per grande gruppo professionale. Le serie ricostruite da questi file si sovrappongono alla Tavola 13 per 16 mesi.

Confronto tra prima pubblicazione e valore riportato in Tavola 13 (totale Lombardia):

| Mese | Prima pubblicazione | Tavola 13 | Differenza |
|---|---|---|---|
| Aprile 2025 | 84.780 | 87.030 | +2,7% |
| Maggio 2025 | 89.870 | 92.050 | +2,4% |
| Giugno 2025 | 93.620 | 95.180 | +1,7% |
| Luglio 2025 - luglio 2026 | | | Nessuna, salvo l'arrotondamento |

Correzione del 17 dicembre 2026: la differenza di aprile-giugno 2025 non è una revisione. I bollettini di quei tre mesi escludono il settore primario dal totale, che comprende solo industria e servizi. Le differenze (2.250, 2.180, 1.560) coincidono, a meno dell'arrotondamento, con le entrate del settore primario riportate in Tavola 13 (2.240, 2.190, 1.560). Il settore primario compare nei bollettini da luglio 2025; da quel mese i valori coincidono con la Tavola 13. Vedi `report_tavole_trasversali.md`.

### 3.3 Variabili disponibili solo come sezione trasversale mensile

Queste informazioni compaiono in ogni bollettino riferite al solo mese corrente, per cui la serie si costruisce impilando i file. La profondità dipende dal layout.

| Variabile | Tavola | Profondità lombarda | Dettaglio |
|---|---|---|---|
| Classe di età (fino a 29 anni, non rilevante) e quota in sostituzione | Tav2, Tav3 | Aprile 2025 - ottobre 2026 | Settore, professione Istat a 3 cifre |
| Difficoltà di reperimento ed esperienza richiesta | Tav4 | Aprile 2025 - ottobre 2026 | Professione, 3 cifre |
| Livello di istruzione | Tav6 (vecchio), Tavola 8 (nuovo) | Aprile 2025 - ottobre 2026 | Professione, 3 cifre |
| Titoli di studio richiesti | Tav7 | Aprile 2025 - ottobre 2026 | Indirizzo di studio |
| Tipologie contrattuali | Tav10 (vecchio), Tavola 12 (nuovo) | Aprile 2025 - ottobre 2026 | Settore |
| Entrate del trimestre in corso e distribuzione settoriale | Tav8 (vecchio), Tavola 11 (nuovo) | Aprile 2025 - ottobre 2026 | Settore |
| Competenze richieste | Tav5 (vecchio) | Aprile 2025 - luglio 2026 | Interrotta da agosto 2026 |

Per le province la serie ottenibile da queste tavole parte da agosto 2026 (tre osservazioni). Per un orizzonte più lungo, a livello provinciale, resta la sola Tavola 13.

## 4. Limiti

- Arrotondamento: in Tavola 13 i valori pari o superiori a 100.000 sono arrotondati alle migliaia (ad esempio 114.000 contro 114.480 della Tavola 1 di settembre 2026). Le serie dei bollettini mensili hanno precisione alle decine.
- Le celle senza entrate sono indicate con "-" o "--". Nelle serie provinciali la voce Dirigenti è spesso soppressa.
- Fino a luglio 2026 i dati provinciali non sono presenti nel file regionale. Servirebbero i file provinciali o regionali dello stesso sito, non verificati.
- La verifica di coerenza storica è stata eseguita sul totale e sui grandi gruppi. Per età, istruzione, difficoltà di reperimento e contratti non è stata confrontata la comparabilità delle definizioni tra i due layout.
- I mesi da ottobre 2024 a marzo 2025 non sono scaricabili con lo schema di percorso utilizzato. Non è stato verificato se esistano con un altro percorso o sul sito in formato diverso.

## 5. File prodotti

- `ricostruzione_serie_excelsior.R`: scarica i file, legge la Tavola 13 delle tre versioni recenti e la Tavola 1 del layout precedente, confronta le versioni ed esporta due file CSV. Non è stato eseguito: la rete della sandbox bloccava il sito, e i dati sono stati letti tramite il browser integrato.

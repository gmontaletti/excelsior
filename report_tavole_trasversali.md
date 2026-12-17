# Bollettini mensili Excelsior, Lombardia: tavole trasversali impilate

Data dell'elaborazione: 17 dicembre 2026. Fonte: 19 file `data_raw/LOM_AAAA_MM.xlsx`, aprile 2025 - ottobre 2026. Script: `impila_tavole_trasversali.R`. Output: `output/trasversali/serie_trasversali_LOM.parquet`.

## 1. Mappa delle tavole per layout

Le tavole sono identificate dal titolo ("Tavola N - ..."), che nei file si trova nella cella A2 e non in B2. Il nome del foglio non coincide con il numero della tavola. Tutti i 19 file contengono esattamente le tavole attese per il proprio layout: 9 nel vecchio (16 file, aprile 2025 - luglio 2026), 13 nel nuovo (3 file, agosto - ottobre 2026).

| Tema | Layout vecchio (foglio) | Layout nuovo (foglio) | Trattamento |
|---|---|---|---|
| Grandi gruppi professionali | T1 (`Tav1`): totale, industria, industria in senso stretto, servizi | T1 (`Tav1`): Lombardia e 12 province in colonna | Blocco del totale e T1 nuova esclusi perché ridondanti con la Tavola 13; blocchi Industria e Servizi del vecchio inclusi (tema `grandi_gruppi_macrosettore`); blocco "Industria in senso stretto" scartato perché sempre "--" |
| Area aziendale per gruppo | T2 (`Tav2`) | assente | Inclusa (`area_aziendale`) |
| Età per professione | T3 (`Tav3`): fino a 29 anni, età non rilevante | T6 (`Tav3`): più in sostituzione e nuove figure | Incluse (`eta`, dimensione `professione`) |
| Età per settore | assente | T2 (`Tav2`) | Inclusa (`eta`, dimensioni `settore`, `classe_dimensionale`) |
| Età per professione a 2 cifre, province | assente | T7 (`Tav3_prov`) | Inclusa (`eta`, `professione_istat2`) |
| Difficoltà di reperimento ed esperienza | T4 (`Tav4`) | T4 (`Tav4`) | Incluse (`difficolta`) |
| Difficoltà, province a 2 cifre | assente | T5 (`Tav4_prov`) | Inclusa (`difficolta`, `professione_istat2`) |
| Competenze | T5 (`Tav5`) | assente | Inclusa (`competenze`) |
| Livello di istruzione per professione | T6 (`Tav6`) | T8 (`Tav6`) | Incluse (`istruzione`) |
| Istruzione, province a 2 cifre | assente | T9 (`Tav6_prov`) | Inclusa (`istruzione`, `professione_istat2`) |
| Titoli e indirizzi di studio | T7 (`Tav7`) | T10 (`Tav7`) | Incluse (`titoli_studio`), solo Lombardia in entrambi |
| Entrate del mese e del trimestre per settore | T8 (`Tav8`) | T11 (`Tav8`): Lombardia e province in blocchi di righe | Incluse (`entrate_settore`) |
| Tipologie contrattuali per settore | T9 (`Tav10`) e dati del grafico (righe 130-138) | T12 (`Tav9`): Lombardia e province in blocchi di righe | Incluse (`contratti`) |
| Entrate per professione a 3 cifre e provincia | assente | T3 (`Tav3_prov_1`) | Inclusa (`entrate_professione`) |
| Serie storica | assente | T13 (`Tav10`) | Esclusa (trattata da `ricostruzione_serie_excelsior.R`); usata solo per il controllo della sezione 4.4 |

Disposizione dei territori nel layout nuovo: in T1 e T3 le province sono colonne (sigle VA ... MB); in T5, T7 e T9 sono blocchi di righe successivi, uno per provincia, ciascuno con il proprio titolo; in T11 e T12 sono blocchi di righe con il territorio nella prima colonna della riga TOTALE. T4, T6, T8 e T10 riguardano la sola Lombardia; le tavole provinciali per professione usano la classificazione Istat a 2 cifre, quelle lombarde a 3 cifre.

Motivazione delle inclusioni. Le tavole presenti in un solo layout sono incluse perché forniscono una serie continua entro il proprio layout (16 mesi nel vecchio, 3 nel nuovo) e la loro struttura è stabile; la classificazione di comparabilità (sezione 5) ne segnala il limite. T1 del layout nuovo è esclusa perché le stesse voci (totale e 8 grandi gruppi per territorio) sono nella Tavola 13. I blocchi Industria e Servizi della T1 vecchia sono inclusi perché l'incrocio grande gruppo per macrosettore non esiste altrove.

Struttura delle righe osservata. Nessun file riporta codici professione Istat: le professioni sono indicate solo con la denominazione, per cui `codice` è valorizzato solo per i grandi gruppi 1-7 della T1. Le tavole per professione e per titolo riportano, per ciascun aggregato, solo le prime 10-13 voci del mese più un residuo ("Altre professioni", "Altri indirizzi") il cui contenuto cambia ogni mese. Le intestazioni di colonna occupano due righe con parole sillabate ("univer-sitario"). Sotto la tavola compaiono note, la fonte e, in alcuni fogli, blocchi di dati per i grafici con valori non arrotondati (T2 e T9 vecchie, T3 nuova): sono esclusi, salvo il blocco della T9 vecchia, usato come raccordo per i contratti (sezione 5).

## 2. Struttura della tabella

54.602 righe, 15 colonne, una riga per cella:

| Colonna | Contenuto |
|---|---|
| `periodo` | Date, primo del mese del bollettino (verificato sul mese riportato nell'intestazione di ogni foglio) |
| `layout` | "vecchio", "nuovo" |
| `territorio` | Lombardia o provincia ("Monza e della Brianza" uniformato) |
| `tema` | `eta`, `difficolta`, `istruzione`, `titoli_studio`, `entrate_settore`, `contratti`, `competenze`, `area_aziendale`, `grandi_gruppi_macrosettore`, `entrate_professione` |
| `tavola_origine` | "Tavola N - titolo abbreviato" |
| `foglio` | nome del foglio Excel |
| `dimensione` | `professione` (3 cifre), `professione_istat2`, `settore`, `classe_dimensionale`, `titolo_di_studio`, `area_aziendale`, `grande_gruppo_industria`, `grande_gruppo_servizi` |
| `livello` | `totale`, `aggregato` (4 gruppi professionali, macrosettori, livelli di istruzione, aree, classi dimensionali), `dettaglio`, `residuo` |
| `gruppo` | aggregato di appartenenza delle voci di dettaglio |
| `codice` | grande gruppo 1-7 nella T1 vecchia, altrimenti NA |
| `categoria` | voce della riga; il residuo è qualificato con l'aggregato, ad esempio "Altre professioni (Professioni non qualificate)" |
| `variabile` | nome uniforme della colonna |
| `unita` | "numero" o "percentuale" |
| `valore` | numerico; "-" e "--" diventano NA |
| `nota_valore` | "assente" per "-", "non significativo" per "--", altrimenti NA |

Nelle tavole del trimestre la distribuzione settoriale del layout vecchio, espressa per mille ("distr. X 1000"), è convertita in percentuale dividendo per 10.

Righe per tema e periodo:

| Tema | Apr-giu 2025 (ciascuno) | Lug 2025 - lug 2026 (ciascuno) | Ago 2026 | Set 2026 | Ott 2026 | Totale |
|---|---|---|---|---|---|---|
| area_aziendale | 170 | 170 | - | - | - | 2.720 |
| competenze | 138 | 138 | - | - | - | 2.208 |
| contratti | 88 | 97 | 1.521 | 1.521 | 1.521 | 6.088 |
| difficolta | 276 | 276 | 2.406 | 2.676 | 2.616 | 12.114 |
| entrate_professione | - | - | 598 | 598 | 598 | 1.794 |
| entrate_settore | 48 | 52 | 676 | 676 | 676 | 2.848 |
| eta | 138 | 138 | 2.070 | 2.295 | 2.245 | 8.818 |
| grandi_gruppi_macrosettore | 48 | 48 | - | - | - | 768 |
| istruzione | 276 | 276 | 2.406 | 2.676 | 2.616 | 12.114 |
| titoli_studio | 270 | 270 | 270 | 270 | 270 | 5.130 |

Il numero di righe provinciali cambia tra agosto, settembre e ottobre 2026 perché le tavole a 2 cifre elencano solo le professioni con entrate nella provincia. Le righe in più da luglio 2025 in `contratti` ed `entrate_settore` corrispondono al settore primario (sezione 4.4).

## 3. Uniformazione delle diciture

Sono state registrate 37 sostituzioni (stampate nel log). Le principali:

- Variabili: intestazioni ricondotte a nomi uniformi con il tema come prefisso ("Totale" → "Difficile reperimento: totale"); "per preparazione inadeguata" delle tavole provinciali → "... dei candidati"; quote dei contratti del layout nuovo rinominate "Dipendenti a tempo indeterminato" e simili, perché riferite al totale delle entrate e non ai dipendenti.
- Settori: "TOTALE", "INDUSTRIA", "SERVIZI", "SETTORE PRIMARIO" in minuscolo; "Ind.manifatturiera e Public Utilities" e "Ind.manifat- turiera e PU" → "Industria manifatturiera e Public utilities"; "Turismo" → "Servizi di alloggio e ristorazione; servizi turistici" (stessi valori nella T8 e nella T9 vecchie); "Totale settori" → "Totale".
- Grandi gruppi nei blocchi settoriali della T1 vecchia: le tre sostituzioni già applicate da `leggi_old_tav1()` ("impiegati con elevata" → "professioni con elevata", "di elevata" → "con elevata", "addetti a macchinari" → "operai di macchinari").
- Territori: "Monza e Brianza" (agosto e settembre 2026) → "Monza e della Brianza".

Il controllo automatico delle categorie che differiscono tra file solo per maiuscole, spazi o punteggiatura non ha trovato casi.

## 4. Controlli

### 4.1 Tavole attese e intestazioni

Ogni file contiene le tavole attese per il proprio layout, senza tavole sconosciute o ripetute. Ogni intestazione di colonna è riconosciuta da una tabella di corrispondenza: una dicitura nuova arresta lo script. Il mese riportato in ogni foglio coincide con il mese del nome del file.

### 4.2 Chiavi

Nessuna chiave duplicata su (periodo, territorio, tema, dimensione, categoria, variabile) nelle 54.602 righe.

### 4.3 Somme

Tolleranza per i valori assoluti: 5 × (numero di addendi + 1), perché ogni valore è arrotondato alle decine. "-" vale zero; se un addendo è "--" la somma può solo essere inferiore al riferimento (i totali comprendono i dati non esposti). Per le quote la tolleranza è 0,1 punti e il controllo riguarda solo le righe con entrate positive.

| Controllo | Coerenti | Coerenti con celle "--" | Incoerenti |
|---|---|---|---|
| Aggregati = totale (gruppi, macrosettori, livelli, aree, classi dimensionali) | 831 | 12 | 0 |
| Dettaglio = aggregato (professioni, sottosettori, indirizzi, sotto-aree) | 1.403 | 250 | 0 |
| Quote di istruzione = 100 | 1.966 | 0 | 0 |
| Contratti: dipendenti + somministrati + collaboratori + altri = 100 | 708 | 0 | 0 |
| Contratti dipendenti (layout nuovo) = quota del personale dipendente | 503 | 0 | 0 |
| Contratti sui dipendenti (dati del grafico, vecchio) = 100 | 125 | 0 | 0 |
| Area aziendale: quote per grande gruppo = 100 | 288 | 0 | 0 |
| Difficoltà: mancanza + preparazione ≤ totale | 2.723 | - | 0 |

### 4.4 Totali rispetto alla Tavola 1 e alla Tavola 13

Il totale delle entrate di ogni tavola coincide con il totale del mese della Tavola 1 in tutti i 368 confronti (21 tavole; Lombardia e, nel layout nuovo, ciascuna provincia). Nella T1 vecchia la somma dei blocchi Industria e Servizi differisce dal totale al massimo di 10 (arrotondamento).

Confronto con la Tavola 13 di ottobre 2026 (Lombardia, 187 confronti: entrate, sei settori, difficile reperimento, under 30, laureati e ITS): 170 coincidono entro l'arrotondamento in entrambi i layout. Le 17 differenze si spiegano tutte:

- 11 riguardano aprile-giugno 2025. I bollettini di quei mesi non comprendono il settore primario: la tavola per settore non ha la riga e il totale è pari a industria più servizi. La differenza sul totale (2.250, 2.180, 1.560) coincide, a meno dell'arrotondamento, con le entrate del primario riportate dalla Tavola 13 (2.240, 2.190, 1.560). La "revisione al rialzo" di aprile-giugno 2025 indicata nel report precedente è quindi l'inclusione del primario, non una revisione delle stime.
- 6 riguardano settembre 2025 e settembre 2026, mesi con totale superiore a 100.000, arrotondato alle migliaia nella Tavola 13 (scarti sulle quote fino a 0,19 punti).

Ne segue un'interruzione interna al layout vecchio: da aprile a giugno 2025 tutte le tavole escludono il primario (1,7-2,6% delle entrate). Nella T1 vecchia, inoltre, da luglio 2025 il blocco "Industria" comprende il primario (ad esempio luglio 2026: 26.670 = 25.160 industria + 1.510 primario), mentre nella tavola per settore il primario è una voce separata.

## 5. Comparabilità tra layout

Metodo. (a) Definizioni di variabili, categorie e unità a luglio 2026 (vecchio) e agosto 2026 (nuovo), Lombardia. (b) Stabilità delle categorie tra mesi consecutivi (indice di Jaccard). (c) Salti di livello: per ogni serie lombarda si confronta la variazione luglio-agosto 2026 con quella luglio-agosto 2025 (punti per le quote; variazione logaritmica ×100 della quota sul totale della tavola per i valori assoluti, così che la diversa caduta del totale in agosto, -57,3 nel 2025 e -48,6 nel 2026, non sia letta come salto). La soglia è il 95° percentile della stessa differenza nei passaggi aprile-maggio e maggio-giugno, interni al layout vecchio; giugno-luglio è escluso dal riferimento per l'ingresso del primario nel luglio 2025. (d) Differenza media 2026-2025 delle quote del totale in aprile-luglio (vecchio contro vecchio) e in agosto-ottobre (nuovo contro vecchio). (e) Coincidenza dei totali con la Tavola 13 (sezione 4.4), che ha definizioni omogenee.

Risultati del test dei salti (luglio-agosto, quota di serie oltre la soglia; atteso circa 5% in assenza di rotture):

| Tema | Quote | Valori assoluti |
|---|---|---|
| eta | 11,4% (8 su 70) | 17,6% (6 su 34) |
| difficolta | 6,9% (12 su 175) | 17,6% (6 su 34) |
| istruzione | 5,4% (6 su 112) | 17,6% (6 su 34) |
| titoli_studio | 5,7% (11 su 193) | 13,2% (5 su 38) |
| entrate_settore | 26,9% (7 su 26) | 37,5% (9 su 24) |
| contratti | 34,6% (18 su 52) | 41,7% (5 su 12) |
| contratti, quote sui dipendenti (raccordo) | 34,4% (11 su 32) | - |

I valori assoluti delle professioni sono i medesimi nei tre temi per professione (età, difficoltà, istruzione): i 6 casi oltre soglia sono voci di dettaglio con quote sul totale tra 0,5% e 5% (ad esempio conduttori di veicoli: 4,9% → 3,2% nel 2025, 4,4% → 5,0% nel 2026), soggette alla variabilità del mese. Per settori e contratti le soglie sono strette (0,96-1,42 punti) perché le quote settoriali variano poco tra aprile e giugno; i settori, inoltre, coincidono con la Tavola 13 anche in luglio e agosto 2026, per cui i salti osservati in `entrate_settore` corrispondono a una diversa composizione settoriale dell'agosto 2026 rispetto all'agosto 2025 (servizi alle imprese più alti), non a un cambio di definizione. Le differenze 2026-2025 delle quote del totale si spostano tra i due periodi di non più di 1,3 punti (personale dipendente +1,31; per età, difficoltà e istruzione entro ±1,1).

Classificazione per tema:

| Tema | Esito | Raccordo o motivazione |
|---|---|---|
| eta (professione, Lombardia) | Comparabile per "Fino a 29 anni" ed "Età non rilevante" | Stesse variabili e aggregati; quota under 30 coincidente con la Tavola 13 in entrambi i layout. "In sostituzione" e "Nuove figure professionali" esistono solo da agosto 2026 |
| eta (settore, classe dimensionale; province a 2 cifre) | Non comparabile | Solo layout nuovo, nessun predecessore |
| difficolta (Lombardia) | Comparabile | Variabili e aggregati identici; quota di difficile reperimento coincidente con la Tavola 13; 6,9% di salti, in linea con l'atteso |
| difficolta (province a 2 cifre) | Non comparabile | Solo layout nuovo |
| istruzione (Lombardia) | Comparabile | Cinque livelli identici; laureati+ITS coincidente con la Tavola 13; 5,4% di salti |
| istruzione (province a 2 cifre) | Non comparabile | Solo layout nuovo |
| titoli_studio | Comparabile | Livelli e variabili identici; 5,7% di salti; il dettaglio degli indirizzi ruota come entro il layout (Jaccard 0,895 contro media 0,916 e minimo 0,846) |
| entrate_settore (Lombardia) | Comparabile con raccordo | Distribuzione per mille del vecchio divisa per 10 (applicato nello script); "Turismo" e "Ind.manifatturiera..." ricondotti alle diciture estese; aprile-giugno 2025 senza primario (serie omogenea da luglio 2025, oppure integrazione del primario dalla Tavola 13). I valori coincidono con la Tavola 13 in tutti i mesi da luglio 2025 |
| entrate_settore (province) | Non comparabile | Solo layout nuovo |
| contratti, quattro tipologie (Lombardia) | Comparabile, con cautela | Stesse quattro voci e stessi settori dopo l'uniformazione; stessa base (totale entrate). Salti oltre soglia per dipendenti e somministrati (agosto 2026: dipendenti 82,1% contro 79,1% dell'agosto 2025); con tre mesi del nuovo layout non si distingue una dinamica reale da un effetto di rilevazione |
| contratti, dettaglio dei dipendenti | Comparabile con raccordo | Nel nuovo le quote di indeterminato, apprendistato, determinato e altri contratti sono sul totale delle entrate; nel vecchio esistono solo nei dati del grafico come quote sul personale dipendente, per settore (senza macrosettori e classi dimensionali). Raccordo: quota sul totale / quota del personale dipendente × 100. Sul totale lombardo il salto luglio-agosto è entro soglia per tutte e quattro le voci |
| contratti (classi dimensionali, province) | Comparabile per le quattro tipologie in Lombardia; province non comparabili | Classi dimensionali presenti in entrambi i layout |
| competenze | Non comparabile | Solo layout vecchio, interrotta ad agosto 2026 |
| area_aziendale | Non comparabile | Solo layout vecchio |
| grandi_gruppi_macrosettore | Non comparabile | Solo layout vecchio; "Industria" comprende il primario da luglio 2025 |
| entrate_professione | Comparabile con raccordo, solo Lombardia | La colonna Lombardia coincide con "Entrate previste" delle tavole per professione (età, difficoltà, istruzione), presenti in entrambi i layout; per le province non esiste un predecessore |

Categorie di dettaglio. Per professioni (3 cifre) e indirizzi di studio le tavole elencano le voci principali del mese: tra mesi consecutivi del layout vecchio l'indice di Jaccard delle voci di professione è in media 0,826 (minimo 0,721); tra luglio e agosto 2026 è 0,762, dentro l'intervallo osservato. Le serie delle singole professioni sono quindi incomplete in entrambi i layout, indipendentemente dal cambio; il residuo "Altre professioni" ha contenuto variabile e non va letto come serie. Ad agosto 2026 entrano, rispetto a luglio, cinque voci (ad esempio "Medici", "Docenti di scuola primaria, pre-primaria", "Addetti alla gestione economica, contabile e finanziaria") ed escono cinque voci (ad esempio "Specialisti di reti e di database"), un ricambio dello stesso ordine di quello tra mesi del layout vecchio.

## 6. Limiti

- Profondità: per la Lombardia 19 mesi, con aprile-giugno 2025 privi del settore primario; per le province 3 mesi (agosto-ottobre 2026).
- Professioni e indirizzi: solo le voci principali di ciascun mese, senza codice Istat; le serie per singola professione hanno buchi.
- Celle "--" (non significative) e "-" (nessuna entrata) sono NA in `valore`; la distinzione è in `nota_valore`. Le celle "--" sono frequenti nelle tavole provinciali (318 su 1.794 righe di `entrate_professione`).
- Arrotondamento alle decine dei valori assoluti; le quote sono riportate con precisione piena e calcolate su dati non arrotondati.
- I dati del grafico della T9 vecchia sono valori non arrotondati di un blocco nascosto del foglio, non di una tavola pubblicata; sono usati solo per il raccordo del dettaglio dei contratti.
- Il test dei salti dispone di due soli passaggi di riferimento e di un solo passaggio tra layout: è descrittivo. La coincidenza con la Tavola 13 è la verifica più solida, ma copre solo i totali lombardi e i sei settori.
- Il blocco "Industria in senso stretto" della T1 vecchia è sempre "--" ed è stato scartato.

## 7. File prodotti

- `impila_tavole_trasversali.R`: lettura per tema, controlli, comparabilità, scrittura.
- `output/trasversali/serie_trasversali_LOM.parquet`: tabella impilata (54.602 righe).
- `output/trasversali/controlli_somme.parquet`: esito di ogni controllo di somma.
- `output/trasversali/comparabilita_definizioni.parquet`: variabili per tema e layout, luglio-agosto 2026.
- `output/trasversali/comparabilita_salti.parquet`: variazioni per serie e passaggio, soglie ed esito.
- `output/trasversali/confronto_tavola13.parquet`: confronto dei totali con la Tavola 13.

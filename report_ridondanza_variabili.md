# Variabilità e ridondanza delle variabili della Tavola 13 Excelsior

Lombardia e 12 province, agosto 2024 - ottobre 2026 (27 mesi). Script: `analisi_ridondanza_variabili.R`; grafici e oggetti R in `output/ridondanza/`.

## 1. Dati e controlli

- Fonte: `serie_tav13_lombardia_province.csv`, versione più recente di ogni cella (territorio, sezione, variabile, periodo): 7.209 righe, 13 territori x 27 mesi x 21 variabili, salvo le mancanti sotto.
- Celle mancanti: Dirigenti 278 su 351 (assente in 6 province, quasi sempre NA nelle altre); Settore primario 23 (Lecco 9, Monza e della Brianza 10, Varese 4); Professioni intellettuali 3 (una provincia). Dirigenti è esclusa dall'analisi, che riguarda quindi 20 variabili; per le altre due si usano le osservazioni disponibili (correlazioni a coppie complete).
- La somma degli 8 grandi gruppi e dei 6 settori coincide con Entrate entro l'1% nel 97% e nel 99% delle celle (rapporto minimo 0,98, massimo 1,02): lo scarto è dovuto all'arrotondamento alle decine e ai valori mancanti.
- La somma delle 12 province coincide con la Lombardia (rapporto tra 0,998 e 1,004 per Entrate).
- Caratteristiche e % imprese assumenti sono quote in scala 0-100 (intervallo osservato 2,6 - 58,5).

## 2. Metodo

**Trasformazioni.** Entrate in logaritmo; grandi gruppi e settori in quota % su Entrate; caratteristiche e % imprese assumenti invariate. Senza conversione in quote tutte le grandezze assolute correlano con la dimensione del territorio. Le quote di gruppi (7 incluse) e di settori (6) sono composizionali: sommano a 100 entro la sezione, quindi le loro correlazioni sono vincolate verso valori negativi (es. Industria e Turismo). Le caratteristiche non sono composizionali tra loro (una stessa entrata può essere femminile, straniera e under 30).

**Variabilità.** Per ogni variabile, sulle 12 province (la Lombardia è l'aggregato delle province ed è riportata solo come confronto), scomposizione della devianza con il modello `x ~ territorio + periodo`: componente tra territori, componente di periodo comune (divisa in mese di calendario e resto, cioè andamento e variazioni non stagionali comuni) e residuo (andamento specifico della provincia). Coefficiente di variazione tra le medie di periodo delle province (per Entrate sui livelli).

**Correlazione.** Due dimensioni distinte:
- trasversale: correlazione tra le medie di periodo delle 12 province (Pearson e Spearman); stabilità valutata ricalcolando le correlazioni escludendo una provincia alla volta;
- temporale entro provincia: correlazione combinata (pooled, 324 osservazioni) degli scarti dalla media della provincia; versione destagionalizzata con gli scarti dalla media provincia x mese di calendario.

**Ridondanza.** Clustering gerarchico (legame medio) sulla distanza 1 - |r|, taglio a 0,5 (|r| medio ≥ 0,5); PCA sulle variabili standardizzate. Per i sottoinsiemi candidati: |r| massimo di ogni variabile esclusa con le variabili incluse ("scoperta" se < 0,5) e R² della regressione sulle variabili incluse (R² corretto nella dimensione trasversale).

## 3. Variabilità

Quote della devianza totale (12 province x 27 mesi); CV tra le medie provinciali.

| Variabile | Territorio | Mese cal. | Altro periodo | Residua | Media prov. | CV tra prov. | Lombardia |
|---|---:|---:|---:|---:|---:|---:|---:|
| Entrate (log) | 0,93 | 0,05 | 0,00 | 0,02 | 7.410 | 1,44 | 88.908 |
| T. Imprese assumenti | 0,19 | 0,49 | 0,02 | 0,30 | 16,3 | 0,08 | 16,9 |
| C. Difficile reperimento | 0,40 | 0,06 | 0,21 | 0,33 | 49,5 | 0,05 | 46,7 |
| C. Under 30 | 0,17 | 0,28 | 0,06 | 0,49 | 31,5 | 0,04 | 31,5 |
| C. Femminili | 0,30 | 0,08 | 0,12 | 0,50 | 17,6 | 0,09 | 16,3 |
| C. Laureati+ITS | 0,64 | 0,28 | 0,01 | 0,07 | 15,4 | 0,29 | 19,7 |
| C. Stranieri | 0,25 | 0,13 | 0,39 | 0,23 | 25,2 | 0,11 | 25,8 |
| G. Conduttori impianti | 0,77 | 0,06 | 0,03 | 0,15 | 13,8 | 0,26 | 10,8 |
| G. Impiegati | 0,65 | 0,07 | 0,03 | 0,25 | 7,8 | 0,19 | 8,9 |
| G. Operai specializzati | 0,51 | 0,16 | 0,02 | 0,31 | 17,1 | 0,16 | 15,5 |
| G. Prof. intellettuali | 0,49 | 0,39 | 0,02 | 0,10 | 5,5 | 0,40 | 7,8 |
| G. Prof. non qualificate | 0,22 | 0,16 | 0,04 | 0,58 | 17,1 | 0,07 | 17,2 |
| G. Prof. commercio servizi | 0,58 | 0,22 | 0,01 | 0,19 | 25,9 | 0,22 | 24,4 |
| G. Prof. tecniche | 0,67 | 0,19 | 0,02 | 0,12 | 12,8 | 0,23 | 15,2 |
| S. Altri servizi | 0,85 | 0,07 | 0,00 | 0,08 | 34,7 | 0,24 | 41,4 |
| S. Commercio | 0,37 | 0,36 | 0,07 | 0,20 | 13,4 | 0,10 | 13,6 |
| S. Costruzioni | 0,51 | 0,09 | 0,03 | 0,37 | 9,3 | 0,21 | 10,6 |
| S. Industria | 0,83 | 0,07 | 0,01 | 0,09 | 23,5 | 0,31 | 18,1 |
| S. Primario | 0,70 | 0,10 | 0,00 | 0,20 | 3,3 | 0,84 | 1,9 |
| S. Turismo | 0,62 | 0,06 | 0,01 | 0,31 | 15,8 | 0,45 | 14,5 |

Valori in quota % tranne Entrate (numero medio mensile). Principali evidenze:
- Entrate è quasi interamente variabilità tra territori (93%): misura la dimensione della provincia.
- % imprese assumenti è la variabile più stagionale (49% della devianza dovuta al mese di calendario) e differenzia poco le province (CV 0,08).
- Difficile reperimento e Stranieri sono le uniche con una componente non stagionale comune rilevante (21% e 39%): contengono un andamento di periodo, non una stagionalità.
- Under 30, Femminili e Professioni non qualificate hanno metà o più della devianza nel residuo e un CV tra province inferiore a 0,10: la loro variabilità è in gran parte rumore o andamento specifico, con scarso potere di distinguere le province.

## 4. Correlazione trasversale (medie delle 12 province)

Coppie con |r| più alto (Pearson; tra parentesi Spearman):

| Coppia | r |
|---|---:|
| Laureati+ITS - Prof. intellettuali | 0,97 (0,98) |
| Prof. commercio servizi - Turismo | 0,95 (0,79) |
| Laureati+ITS - Impiegati | 0,95 (0,96) |
| Laureati+ITS - Prof. tecniche | 0,93 (0,89) |
| Laureati+ITS - Altri servizi | 0,93 (0,84) |
| Industria - Conduttori impianti | 0,87 |
| Turismo - Stranieri | -0,75 (-0,78) |
| Imprese assumenti - Difficile reperimento | -0,74 (-0,51) |
| Entrate (log) - Laureati+ITS | 0,69 (0,47) |
| Industria - Difficile reperimento | 0,70 (0,62) |

Cluster al taglio 1 - |r| = 0,5 (dendrogramma `dendrogramma_trasversale_pearson.png`):
1. terziario qualificato contro industria: Laureati+ITS, Prof. intellettuali, Impiegati, Prof. tecniche, Altri servizi, Entrate (log), con segno opposto Industria, Conduttori impianti, Operai specializzati;
2. Imprese assumenti, Difficile reperimento (correlazione negativa);
3. Turismo, Prof. commercio servizi, Stranieri (negativa), Femminili;
4. Prof. non qualificate, Settore primario;
5-7. Under 30, Commercio, Costruzioni, ciascuna isolata.

La PCA trasversale ha 3 componenti con il 41%, 22% e 16% della varianza (79% in tutto): la prima è l'asse terziario qualificato/industria, la seconda l'asse turismo-commercio/stranieri, la terza oppone % imprese assumenti a Under 30, Difficile reperimento e Femminili.

**Stabilità.** Con n = 12 le correlazioni trasversali sono fragili: escludendo una provincia alla volta, 59 coppie su 190 hanno un'escursione superiore a 0,5 e 12 cambiano segno (da < -0,3 a > 0,3). L'instabilità dipende quasi sempre da Sondrio (42 casi) o da Milano (39). Esempi: Laureati+ITS - Imprese assumenti va da -0,82 (senza Milano) a 0,42 (senza Sondrio); Entrate - Difficile reperimento da -0,69 a 0,42. Restano stabili Laureati+ITS - Prof. intellettuali, Turismo - Prof. commercio servizi e Imprese assumenti - Difficile reperimento (tra -0,83 e -0,73).

## 5. Correlazione temporale entro provincia

Scarti dalla media della provincia (324 osservazioni):

| Coppia | r | r destagionalizzato |
|---|---:|---:|
| Entrate (log) - Imprese assumenti | 0,92 | 0,25 |
| Laureati+ITS - Prof. intellettuali | 0,90 | 0,59 |
| Prof. commercio servizi - Turismo | 0,82 | 0,58 |
| Prof. commercio servizi - Industria | -0,78 | -0,50 |
| Operai specializzati - Costruzioni | 0,76 | 0,45 |
| Laureati+ITS - Prof. tecniche | 0,75 | 0,50 |
| Industria - Turismo | -0,72 | -0,44 |
| Difficile reperimento - Stranieri | -0,31 | -0,46 |

- Prima della destagionalizzazione i cluster sono: Entrate e Imprese assumenti; Laureati+ITS, Prof. intellettuali, Prof. tecniche, Altri servizi; Industria, Turismo, Prof. commercio servizi, Conduttori impianti; Operai specializzati e Costruzioni. Le altre 8 variabili sono isolate. La correlazione 0,92 tra Entrate e Imprese assumenti è quasi tutta stagionale.
- Dopo la destagionalizzazione solo due coppie restano sopra |r| = 0,5 (Laureati+ITS - Prof. intellettuali, Turismo - Prof. commercio servizi); al taglio 0,5 si hanno 18 cluster su 20 variabili. La PCA destagionalizzata è piatta (prima componente 16%, prime tre 39%): le fluttuazioni non stagionali delle variabili sono in gran parte indipendenti, e in buona parte rumore campionario.
- Limite: con 27 mesi ogni mese di calendario è osservato 2 volte (3 per agosto, settembre, ottobre). Togliere la media provincia x mese lascia 15 gradi di libertà per provincia; la versione destagionalizzata misura di fatto le differenze tra lo stesso mese di anni diversi. Le osservazioni pooled non sono indipendenti (autocorrelazione), quindi la loro numerosità sovrastima la precisione.

## 6. Scelta a priori e proposta

**Scelta a priori** (Entrate, % imprese assumenti, Difficile reperimento, Laureati+ITS):
- non è ridondante nella dimensione trasversale, salvo Imprese assumenti - Difficile reperimento (r = -0,74, stabile): le due variabili ordinano le province in modo simile, ma nel tempo sono indipendenti (-0,14; -0,12 destagionalizzato);
- Entrate e Imprese assumenti sono ridondanti nel tempo solo per la stagionalità comune (0,92, che scende a 0,25 destagionalizzata); tra province sono indipendenti (0,25; Spearman -0,03), perché Entrate misura la dimensione e Imprese assumenti l'intensità;
- Laureati+ITS rappresenta bene il cluster del terziario qualificato (|r| ≥ 0,93 con Prof. intellettuali, Impiegati, Prof. tecniche, Altri servizi tra province; 0,90 con Prof. intellettuali nel tempo);
- lascia scoperta la dimensione turismo-commercio/stranieri, seconda componente trasversale e prima componente destagionalizzata. Turismo ha |r| massimo con la scelta a priori pari a 0,45 tra province e 0,46 nel tempo; Prof. commercio servizi 0,38 e 0,57.

**Proposta.** Aggiungere S. Turismo (quota del settore turistico sulle entrate) alla scelta a priori, per un sottoinsieme di 5 variabili:

| Variabile | Dimensione rappresentata |
|---|---|
| Entrate (log) | dimensione della domanda di lavoro; ciclo stagionale |
| T. % imprese assumenti | intensità della domanda; stagionalità |
| C. Difficile reperimento | tensione del mercato; andamento di periodo |
| C. Laureati+ITS | terziario qualificato contro industria |
| S. Turismo | turismo e servizi commerciali alla persona, con segno opposto stranieri e industria |

Turismo è preferita a Prof. commercio servizi (correlate 0,95 tra province, 0,82 nel tempo) perché ha CV tra province doppio (0,45 contro 0,22) ed è di lettura immediata.

Copertura delle variabili escluse (media su ciascuna dimensione):

| Sottoinsieme | R² corr. trasversale | Scoperte trasv. | R² temporale | Scoperte temp. | R² destag. | Scoperte destag. |
|---|---:|---:|---:|---:|---:|---:|
| A priori (4) | 0,31 | 5 su 16 | 0,28 | 12 su 16 | 0,14 | 15 su 16 |
| A priori + Turismo (5) | 0,61 | 2 su 15 | 0,40 | 8 su 15 | 0,19 | 13 su 15 |
| Turismo al posto di Imprese assumenti (4) | 0,59 | 3 su 16 | 0,41 | 8 su 16 | 0,18 | 14 su 16 |
| A priori + Turismo + Stranieri (6) | 0,55 | 1 su 14 | 0,42 | 7 su 14 | 0,22 | 12 su 14 |

L'aggiunta di Turismo raddoppia l'R² trasversale medio delle variabili escluse (da 0,31 a 0,61) e riduce le variabili scoperte tra province da 5 a 2 (Commercio e Prof. non qualificate). Se si vogliono 4 variabili, Turismo può sostituire % imprese assumenti con perdita minima (R² 0,59 e 0,41), perché la sua informazione trasversale è in parte coperta da Difficile reperimento e quella temporale da Entrate; si perde però l'indicatore di diffusione della domanda tra le imprese, l'unico espresso sulle imprese e non sulle entrate. Una sesta variabile (Stranieri) aggiunge poco: la dimensione è già coperta da Turismo tra province (r = -0,75) e nel tempo resta debolmente correlata con tutte.

Restano non rappresentate Under 30, Femminili, Prof. non qualificate e Commercio: hanno bassa variabilità tra province (CV ≤ 0,10) e variabilità temporale in gran parte residua, quindi l'informazione persa è limitata.

## 7. Limiti

- Dimensione trasversale con n = 12: correlazioni sensibili a Milano e Sondrio, che differiscono molto dalle altre province; Pearson e Spearman divergono in diversi casi (es. Entrate - Laureati+ITS 0,69 contro 0,47). I cluster trasversali vanno letti come indicativi, salvo le coppie stabili indicate.
- Serie brevi (27 mesi): stagionalità stimata su 2-3 osservazioni per mese; nessuna possibilità di separare trend e ciclo.
- Le quote composizionali sono vincolate: parte delle correlazioni negative tra settori o tra gruppi è meccanica.
- I dati sono previsioni di entrata dichiarate dalle imprese, su base campionaria: per le province piccole e le quote minori (Settore primario, Dirigenti, Prof. intellettuali) la componente residua include errore campionario e arrotondamento alle decine.
- Dirigenti è esclusa per i valori mancanti.

## 8. File prodotti

- `analisi_ridondanza_variabili.R`
- `output/ridondanza/heatmap_trasversale_pearson.png`, `heatmap_trasversale_spearman.png`, `heatmap_temporale.png`, `heatmap_temporale_destagionalizzata.png`
- `output/ridondanza/dendrogramma_trasversale_pearson.png`, `dendrogramma_temporale.png`, `dendrogramma_temporale_destagionalizzata.png`
- `output/ridondanza/scomposizione_varianza.png`
- `output/ridondanza/risultati_ridondanza.rds`: dati trasformati, controlli, tabella di variabilità, matrici di correlazione, coppie, cluster, PCA, copertura dei sottoinsiemi, stabilità trasversale.

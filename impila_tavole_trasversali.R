# Excelsior - Bollettini mensili Lombardia (LOM.xlsx)
# Impilamento delle tavole trasversali dei bollettini mensili (aprile 2025 -
# ottobre 2026) in un'unica tabella lunga, con controlli di coerenza e
# valutazione della comparabilità tra il layout vecchio (fino a luglio 2026,
# 9 tavole, solo Lombardia) e quello nuovo (da agosto 2026, 13 tavole,
# Lombardia e 12 province).
#
# Input: data_raw/LOM_AAAA_MM.xlsx (EXCELSIOR_RAW_DIR, default data_raw).
# Output: output/trasversali/serie_trasversali_LOM.parquet e tre tabelle
# diagnostiche nella stessa cartella. Il report è report_tavole_trasversali.md.
#
# Le tavole si identificano dal titolo ("Tavola N - ..."), mai dal nome del
# foglio. La Tavola 13 (serie storica) è trattata da
# ricostruzione_serie_excelsior.R ed è esclusa.

library(data.table)
library(readxl)
options(width = 200, datatable.print.nrows = 200, datatable.print.class = FALSE)

# 1. Configurazione -----

dir_raw <- Sys.getenv("EXCELSIOR_RAW_DIR", "data_raw")
dir_out <- file.path("output", "trasversali")
dir.create(dir_out, recursive = TRUE, showWarnings = FALSE)

inizio_nuovo <- as.Date("2026-08-01")

mesi_it <- c(
  "gennaio",
  "febbraio",
  "marzo",
  "aprile",
  "maggio",
  "giugno",
  "luglio",
  "agosto",
  "settembre",
  "ottobre",
  "novembre",
  "dicembre"
)

sigle_province <- c(
  VA = "Varese",
  CO = "Como",
  SO = "Sondrio",
  MI = "Milano",
  BG = "Bergamo",
  BS = "Brescia",
  PV = "Pavia",
  CR = "Cremona",
  MN = "Mantova",
  LC = "Lecco",
  LO = "Lodi",
  MB = "Monza e della Brianza"
)

aggregati_professioni <- c(
  "Dirigenti, professioni con elevata specializzazione e tecnici",
  "Impiegati, professioni commerciali e nei servizi",
  "Operai specializzati e conduttori di impianti e macchine",
  "Professioni non qualificate"
)

livelli_titolo <- c(
  "Livello universitario",
  "Istruzione tecnologica superiore (ITS Academy)",
  "Livello secondario",
  "Qualifica di formazione o diploma professionale",
  "Scuola dell'obbligo"
)

# Catalogo delle tavole: espressione sul titolo (senza "Tavola N - "),
# tema, dimensione principale e layout in cui la tavola è attesa.
catalogo <- data.table(
  id = c(
    "grandi_gruppi",
    "area_aziendale",
    "eta_professione",
    "eta_settore",
    "eta_provincia",
    "difficolta_professione",
    "difficolta_provincia",
    "competenze",
    "istruzione_professione",
    "istruzione_provincia",
    "titoli_studio",
    "entrate_trimestre",
    "contratti",
    "professioni_provincia",
    "serie_storica"
  ),
  modello = c(
    "^Lavoratori previsti in entrata per grande gruppo professionale",
    "per area aziendale di inserimento",
    "per gruppo professionale (e per Istat 3 digit )?secondo la classe di età",
    "per settore di attività secondo la classe di età",
    "Istat 2 digit secondo la classe di età per provincia",
    "per gruppo professionale (e per Istat 3 digit )?secondo la difficoltà di reperimento",
    "Istat 2 digit secondo la difficoltà di reperimento .*per provincia",
    "^Competenze richieste",
    "per gruppo professionale (e per Istat 3 digit )?secondo il livello di istruzione$",
    "Istat 2 digit secondo il livello di istruzione per provincia",
    "^I titoli di studio richiesti",
    "nel mese di .* e nel periodo",
    "tipologi[ae] contrattual",
    "per Istat 3 digit per provincia$",
    "in serie storica"
  ),
  tema = c(
    "grandi_gruppi",
    "area_aziendale",
    "eta",
    "eta",
    "eta",
    "difficolta",
    "difficolta",
    "competenze",
    "istruzione",
    "istruzione",
    "titoli_studio",
    "entrate_settore",
    "contratti",
    "entrate_professione",
    NA
  ),
  vecchio = c(
    TRUE,
    TRUE,
    TRUE,
    FALSE,
    FALSE,
    TRUE,
    FALSE,
    TRUE,
    TRUE,
    FALSE,
    TRUE,
    TRUE,
    TRUE,
    FALSE,
    FALSE
  ),
  nuovo = c(
    TRUE,
    FALSE,
    TRUE,
    TRUE,
    TRUE,
    TRUE,
    TRUE,
    FALSE,
    TRUE,
    TRUE,
    TRUE,
    TRUE,
    TRUE,
    TRUE,
    TRUE
  )
)

# Voci di colonna: espressione sulla dicitura pulita e nome uniforme.
voci_colonna <- data.table(
  modello = c(
    "^fino a 29 anni$",
    "^età non rilevante$",
    "^in sostituzione di personale in uscita$",
    "^nuove figure professionali$",
    "^Totale$",
    "^per mancanza di candidati$",
    "^per preparazione inadeguata( dei candidati)?$",
    "^nella professione$",
    "^nel settore$",
    "^applicherà soluzioni creative e innovative$",
    "^coordinerà altre persone$",
    "^universitario$",
    "^istruzione tecnologica superiore \\(ITS Academy\\)$",
    "^secondario$",
    "^qualifica o diploma professionale$",
    "^scuola dell'obbligo$",
    "^personale dipendente$",
    "^lavoratori somministrati$",
    "^collaboratori$",
    "^altri lavoratori non alle dipendenze$",
    "^A tempo indeterminato$",
    "^Apprendistato$",
    "^A tempo determinato$",
    "^Altri contratti dipendenti$"
  ),
  variabile = c(
    "Fino a 29 anni",
    "Età non rilevante",
    "In sostituzione di personale in uscita",
    "Nuove figure professionali",
    "Difficile reperimento: totale",
    "Difficile reperimento: per mancanza di candidati",
    "Difficile reperimento: per preparazione inadeguata dei candidati",
    "Esperienza richiesta: nella professione",
    "Esperienza richiesta: nel settore",
    "Competenze: applicherà soluzioni creative e innovative",
    "Competenze: coordinerà altre persone",
    "Istruzione: universitario",
    "Istruzione: ITS Academy",
    "Istruzione: secondario",
    "Istruzione: qualifica o diploma professionale",
    "Istruzione: scuola dell'obbligo",
    "Personale dipendente",
    "Lavoratori somministrati",
    "Collaboratori",
    "Altri lavoratori non alle dipendenze",
    "Dipendenti a tempo indeterminato",
    "Dipendenti in apprendistato",
    "Dipendenti a tempo determinato",
    "Altri contratti dipendenti"
  )
)

# Diciture di settore: forme dei due layout e dei dati dei grafici.
voci_settore <- c(
  "TOTALE" = "Totale",
  "Totale settori" = "Totale",
  "SETTORE PRIMARIO" = "Settore primario",
  "Settore primario" = "Settore primario",
  "INDUSTRIA" = "Industria",
  "Industria manifatturiera e Public utilities" = "Industria manifatturiera e Public utilities",
  "Ind.manifatturiera e Public Utilities" = "Industria manifatturiera e Public utilities",
  "Ind.manifat- turiera e PU" = "Industria manifatturiera e Public utilities",
  "Costruzioni" = "Costruzioni",
  "SERVIZI" = "Servizi",
  "Commercio" = "Commercio",
  "Servizi di alloggio e ristorazione; servizi turistici" = "Servizi di alloggio e ristorazione; servizi turistici",
  "Turismo" = "Servizi di alloggio e ristorazione; servizi turistici",
  "Servizi alle imprese" = "Servizi alle imprese",
  "Servizi alle persone" = "Servizi alle persone",
  "1-49 dipendenti" = "1-49 dipendenti",
  "50-249 dipendenti" = "50-249 dipendenti",
  "250 dipendenti e oltre" = "250 dipendenti e oltre"
)
macrosettori <- c("Settore primario", "Industria", "Servizi")
sottosettori <- list(
  Industria = c("Industria manifatturiera e Public utilities", "Costruzioni"),
  Servizi = c(
    "Commercio",
    "Servizi di alloggio e ristorazione; servizi turistici",
    "Servizi alle imprese",
    "Servizi alle persone"
  )
)

# 2. Funzioni di utilità -----

# Registro delle sostituzioni di dicitura (forma originale -> uniforme).
registro <- new.env()
registro$voci <- list()

.registra <- function(campo, originale, uniforme, origine) {
  cambia <- !is.na(originale) & originale != uniforme
  if (any(cambia)) {
    registro$voci[[length(registro$voci) + 1L]] <- data.table(
      campo = campo,
      originale = originale[cambia],
      uniforme = uniforme[cambia],
      origine = origine
    )
  }
  invisible(NULL)
}

.pulisci <- function(x) {
  x <- gsub("[[:space:]]+", " ", trimws(x))
  x[x == ""] <- NA_character_
  x
}

# Toglie asterischi di nota e trattini di sillabazione delle intestazioni
# ("univer-sitario", "profes-sione"); usata solo sulle intestazioni di
# colonna, dove i trattini non hanno valore semantico.
.pulisci_intestazione <- function(x) {
  x <- .pulisci(x)
  x <- gsub("\\*+", "", x)
  x <- gsub("([[:lower:]])- ?([[:lower:]])", "\\1\\2", x, perl = TRUE)
  x <- sub(":$", "", trimws(x))
  x
}

.togli_note <- function(x) trimws(gsub("\\*+$", "", x))

.valore <- function(x) {
  x <- trimws(x)
  v <- suppressWarnings(as.numeric(x))
  ignoti <- !is.na(x) & is.na(v) & !x %in% c("-", "--")
  if (any(ignoti)) {
    stop(
      "Celle non numeriche inattese: ",
      paste(unique(x[ignoti]), collapse = ", "),
      call. = FALSE
    )
  }
  v
}

.nota_valore <- function(x) {
  x <- trimws(x)
  fcase(
    x == "-"  , "assente"           ,
    x == "--" , "non significativo" ,
    default = NA_character_
  )
}

.leggi_foglio <- function(f, foglio) {
  x <- suppressMessages(as.data.table(read_excel(
    f,
    sheet = foglio,
    col_names = FALSE,
    col_types = "text",
    .name_repair = "minimal"
  )))
  if (ncol(x) == 0L) {
    return(x)
  }
  setnames(x, paste0("c", seq_len(ncol(x))))
  x[, (names(x)) := lapply(.SD, .pulisci)]
  x[, riga := .I]
  x
}

# Elenco delle tavole di un file: foglio, numero e titolo (prima cella che
# inizia con "Tavola N - ", cella A2 nei file esaminati).
catalogo_file <- function(f) {
  fogli <- excel_sheets(f)
  out <- lapply(fogli, function(s) {
    x <- .leggi_foglio(f, s)
    if (ncol(x) == 0L) {
      return(NULL)
    }
    cel <- x$c1[seq_len(min(5L, nrow(x)))]
    t <- cel[!is.na(cel) & grepl("^Tavola [0-9]+ - ", cel)][1]
    if (is.na(t)) {
      return(NULL)
    }
    data.table(
      foglio = s,
      numero = as.integer(sub("^Tavola ([0-9]+) - .*$", "\\1", t)),
      titolo = trimws(sub("^Tavola [0-9]+ - ", "", t))
    )
  })
  cat_f <- rbindlist(out)
  cat_f[,
    id := vapply(
      titolo,
      function(t) {
        k <- which(vapply(catalogo$modello, grepl, logical(1), x = t))
        if (length(k) != 1L) NA_character_ else catalogo$id[k]
      },
      character(1)
    )
  ]
  cat_f
}

# Il mese del bollettino deve comparire nell'intestazione del foglio.
.verifica_mese <- function(x, periodo, contesto) {
  atteso <- paste(
    mesi_it[as.integer(format(periodo, "%m"))],
    format(periodo, "%Y")
  )
  testa <- unlist(x[seq_len(min(10L, nrow(x))), !"riga"], use.names = FALSE)
  testa <- tolower(testa[!is.na(testa)])
  if (!any(testa == atteso)) {
    stop(
      sprintf("%s: mese '%s' non trovato nell'intestazione.", contesto, atteso),
      call. = FALSE
    )
  }
  invisible(TRUE)
}

.prima_nota <- function(x, da) {
  k <- x[riga > da & grepl("^(\\*|Il segno|Fonte)", c1), min(riga)]
  if (!is.finite(k)) {
    stop("Fine tavola (nota a piè di pagina) non trovata.", call. = FALSE)
  }
  k
}

# Nome della variabile di ciascuna colonna: riga inferiore dell'intestazione
# se compilata, altrimenti riga superiore; poi uniformata con voci_colonna.
.nomi_colonne <- function(x, r_h, colonne, origine) {
  alto <- .pulisci_intestazione(unlist(x[riga == r_h, colonne, with = FALSE]))
  basso <- .pulisci_intestazione(unlist(
    x[riga == r_h + 1L, colonne, with = FALSE]
  ))
  grezzo <- fifelse(is.na(basso), alto, basso)
  uniforme <- vapply(
    grezzo,
    function(g) {
      k <- which(vapply(voci_colonna$modello, grepl, logical(1), x = g))
      if (length(k) != 1L) NA_character_ else voci_colonna$variabile[k]
    },
    character(1)
  )
  if (anyNA(uniforme)) {
    stop(
      origine,
      ": intestazioni non riconosciute: ",
      paste(grezzo[is.na(uniforme)], collapse = " | "),
      call. = FALSE
    )
  }
  .registra("variabile", grezzo, uniforme, origine)
  unname(uniforme)
}

# Trasforma le righe di dati in formato lungo: una riga per cella.
.in_lungo <- function(d, col_lab, col_val, variabili, unita) {
  stopifnot(
    length(col_val) == length(variabili),
    length(unita) == length(variabili)
  )
  rbindlist(lapply(seq_along(col_val), function(j) {
    testo <- d[[col_val[j]]]
    data.table(
      riga = d$riga,
      etichetta = d[[col_lab]],
      territorio = d$territorio,
      variabile = variabili[j],
      unita = unita[j],
      valore = .valore(testo),
      nota_valore = .nota_valore(testo)
    )
  }))
}

# Classificazione delle righe di una tavola per professione o per titolo:
# riga di totale, aggregati di primo livello, voci di dettaglio e residuo
# ("Altre professioni", "Altri indirizzi") qualificato con l'aggregato.
.classifica_gerarchia <- function(etichetta, aggregati, residuo) {
  gruppo <- rep(NA_character_, length(etichetta))
  corrente <- NA_character_
  livello <- character(length(etichetta))
  for (i in seq_along(etichetta)) {
    e <- etichetta[i]
    if (e == "TOTALE") {
      livello[i] <- "totale"
      corrente <- NA_character_
    } else if (e %in% aggregati) {
      livello[i] <- "aggregato"
      corrente <- e
    } else {
      livello[i] <- if (e == residuo) "residuo" else "dettaglio"
      gruppo[i] <- corrente
    }
  }
  if (any(livello %in% c("dettaglio", "residuo") & is.na(gruppo))) {
    stop("Voci di dettaglio prima del primo aggregato.", call. = FALSE)
  }
  categoria <- fcase(
    livello == "totale"  , "Totale"                             ,
    livello == "residuo" , paste0(etichetta, " (", gruppo, ")") ,
    default = etichetta
  )
  list(livello = livello, gruppo = gruppo, categoria = categoria)
}

.classifica_settori <- function(etichetta, origine) {
  uniforme <- unname(voci_settore[etichetta])
  if (anyNA(uniforme)) {
    stop(
      origine,
      ": settori non riconosciuti: ",
      paste(etichetta[is.na(uniforme)], collapse = " | "),
      call. = FALSE
    )
  }
  .registra("categoria", etichetta, uniforme, origine)
  classe <- grepl("dipendenti", uniforme)
  sotto <- stack(sottosettori)
  list(
    categoria = uniforme,
    dimensione = fifelse(classe, "classe_dimensionale", "settore"),
    livello = fcase(
      uniforme == "Totale"                , "totale"    ,
      uniforme %in% macrosettori | classe , "aggregato" ,
      default = "dettaglio"
    ),
    gruppo = as.character(sotto$ind[match(uniforme, sotto$values)])
  )
}

# Blocchi di una tavola: righe d'intestazione con "Entrate previste" e
# territorio (prima cella dell'intestazione, oppure Lombardia).
.blocchi <- function(x, col_intest = NULL) {
  m <- as.matrix(x[, !"riga"])
  hit <- which(
    matrix(grepl("^Entrate previste", m), nrow(m)),
    arr.ind = TRUE
  )
  if (!is.null(col_intest)) {
    hit <- hit[hit[, 2] %in% col_intest, , drop = FALSE]
  }
  r <- sort(unique(x$riga[hit[, 1]]))
  terr <- x[match(r, riga), c1]
  terr[is.na(terr) | grepl("^Entrate previste", terr)] <- "Lombardia"
  data.table(r_h = r, territorio = terr)
}

.periodo_layout <- function(periodo) {
  if (periodo >= inizio_nuovo) "nuovo" else "vecchio"
}

# 3. Lettori per tema -----

# 3.1 Tavole per professione (età, difficoltà, competenze, istruzione) e
# per titolo di studio. Colonna 1: etichetta; colonna 2: entrate (v.a.);
# colonne successive: quote percentuali. Nelle tavole provinciali i blocchi
# si ripetono per territorio, una provincia per blocco di righe.
leggi_tavola_professioni <- function(
  f,
  foglio,
  periodo,
  tema,
  tavola_origine,
  dimensione,
  aggregati,
  residuo
) {
  x <- .leggi_foglio(f, foglio)
  origine <- paste(basename(f), foglio)
  .verifica_mese(x, periodo, origine)
  bl <- .blocchi(x)
  if (nrow(bl) == 0L) {
    stop(origine, ": intestazione non trovata.", call. = FALSE)
  }
  out <- lapply(seq_len(nrow(bl)), function(b) {
    r_h <- bl$r_h[b]
    fine <- .prima_nota(x, r_h)
    colonne <- names(x)[vapply(
      names(x),
      function(cc) {
        cc != "riga" && !is.na(x[riga == r_h + 1L, get(cc)])
      },
      logical(1)
    )]
    colonne <- setdiff(colonne, c("c1", "c2"))
    variabili <- .nomi_colonne(x, r_h, colonne, origine)
    d <- x[riga > r_h + 1L & riga < fine & !is.na(c1)]
    d[, c1 := .togli_note(c1)]
    d[, territorio := bl$territorio[b]]
    if (d$c1[1] != "TOTALE") {
      stop(origine, ": la prima riga di dati non è TOTALE.", call. = FALSE)
    }
    lg <- .in_lungo(
      d,
      "c1",
      c("c2", colonne),
      c("Entrate previste", variabili),
      c("numero", rep("percentuale", length(variabili)))
    )
    cl <- .classifica_gerarchia(d$c1, aggregati, residuo)
    cl_dt <- data.table(
      riga = d$riga,
      livello = cl$livello,
      gruppo = cl$gruppo,
      categoria = cl$categoria
    )
    lg <- cl_dt[lg, on = "riga"]
    lg
  })
  out <- rbindlist(out)
  out[, `:=`(
    tema = tema,
    tavola_origine = tavola_origine,
    foglio = foglio,
    dimensione = dimensione,
    codice = NA_character_
  )]
  out[]
}

# 3.2 Tavole per settore (età per settore, entrate del trimestre,
# contratti). Nel layout nuovo la colonna 1 riporta il territorio (solo
# sulla riga TOTALE) e la colonna 2 l'etichetta.
leggi_tavola_settori <- function(
  f,
  foglio,
  periodo,
  tema,
  tavola_origine,
  tipo = c("quote", "trimestre")
) {
  tipo <- match.arg(tipo)
  x <- .leggi_foglio(f, foglio)
  origine <- paste(basename(f), foglio)
  .verifica_mese(x, periodo, origine)
  r_tot <- x[c1 == "TOTALE" | c2 == "TOTALE", min(riga)]
  col_lab <- if (identical(x[riga == r_tot, c1], "TOTALE")) "c1" else "c2"
  col_ent <- paste0("c", as.integer(sub("c", "", col_lab)) + 1L)
  # Intestazione: riga con "Entrate previste" nella colonna delle entrate;
  # nella tavola del trimestre la riga successiva riporta mese e trimestre.
  r_h <- x[riga < r_tot & grepl("^Entrate previste", get(col_ent)), riga]
  if (length(r_h) != 1L) {
    stop(origine, ": intestazione non trovata.", call. = FALSE)
  }
  if (tipo == "trimestre") {
    r_h <- r_h + 1L
  }
  fine <- .prima_nota(x, r_tot - 1L)
  d <- x[riga >= r_tot & riga < fine & !is.na(get(col_lab))]
  if (col_lab == "c2") {
    d[, territorio := c1]
    d[, territorio := territorio[1L], by = cumsum(!is.na(territorio))]
    d[territorio == "Monza e Brianza", territorio := "Monza e della Brianza"]
  } else {
    d[, territorio := "Lombardia"]
  }
  d <- d[!is.na(get(col_ent))]
  etichetta <- .togli_note(d[[col_lab]])
  d[, etichetta_pulita := etichetta]
  n_lab <- as.integer(sub("c", "", col_lab))
  if (tipo == "trimestre") {
    # Gruppi di colonne: mese (v.a., distribuzione) e trimestre (v.a.,
    # distribuzione). La distribuzione del layout vecchio è per mille.
    col_val <- paste0("c", n_lab + 1:4)
    mese <- tolower(x[riga == r_h, get(col_val[1])])
    trim <- x[riga == r_h, get(col_val[3])]
    unita_distr <- .pulisci_intestazione(x[riga == r_h + 1L, get(col_val[2])])
    atteso <- paste(
      mesi_it[as.integer(format(periodo, "%m"))],
      format(periodo, "%Y")
    )
    if (!identical(mese, atteso) || !grepl("^Totale", trim)) {
      stop(origine, ": intestazione mese/trimestre inattesa.", call. = FALSE)
    }
    if (!unita_distr %in% c("distr. X 1000", "(%)")) {
      stop(
        origine,
        ": unità della distribuzione inattesa: ",
        unita_distr,
        call. = FALSE
      )
    }
    variabili <- c(
      "Entrate previste",
      "Distribuzione settoriale",
      "Entrate previste nel trimestre",
      "Distribuzione settoriale nel trimestre"
    )
    lg <- .in_lungo(
      d,
      "etichetta_pulita",
      col_val,
      variabili,
      c("numero", "percentuale", "numero", "percentuale")
    )
    if (unita_distr == "distr. X 1000") {
      lg[unita == "percentuale", valore := valore / 10]
      .registra("unita", "distr. X 1000", "percentuale (valore / 10)", origine)
    }
  } else {
    col_q <- names(x)[vapply(
      names(x),
      function(cc) {
        cc != "riga" &&
          as.integer(sub("c", "", cc)) > n_lab + 1L &&
          any(!is.na(x[riga %in% c(r_h, r_h + 1L), get(cc)]))
      },
      logical(1)
    )]
    variabili <- .nomi_colonne(x, r_h, col_q, origine)
    lg <- .in_lungo(
      d,
      "etichetta_pulita",
      c(col_ent, col_q),
      c("Entrate previste", variabili),
      c("numero", rep("percentuale", length(variabili)))
    )
  }
  cl <- .classifica_settori(d$etichetta_pulita, origine)
  cl_dt <- data.table(
    riga = d$riga,
    categoria = cl$categoria,
    dimensione = cl$dimensione,
    livello = cl$livello,
    gruppo = cl$gruppo
  )
  lg <- cl_dt[lg, on = "riga"]
  lg[categoria == "Totale", dimensione := "settore"]
  lg[, `:=`(
    tema = tema,
    tavola_origine = tavola_origine,
    foglio = foglio,
    codice = NA_character_
  )]
  lg[]
}

# 3.3 Dati del grafico della tavola dei contratti (layout vecchio): righe
# 130-138 del foglio, quote dei contratti sul personale dipendente per
# settore, valori non arrotondati. Unica fonte del dettaglio dei contratti
# dipendenti prima di agosto 2026.
leggi_contratti_grafico <- function(f, foglio, periodo, tavola_origine) {
  x <- .leggi_foglio(f, foglio)
  origine <- paste(basename(f), foglio, "(grafico)")
  r_h <- x[c3 == "Indeterminato", riga]
  if (length(r_h) != 1L) {
    stop(origine, ": blocco dati del grafico non trovato.", call. = FALSE)
  }
  intest <- unlist(x[riga == r_h, paste0("c", 2:10), with = FALSE])
  atteso <- c(
    "entrate",
    "Indeterminato",
    "determinato",
    "apprendistato",
    "altri contratti",
    "Indeterminato",
    "determinato",
    "apprendistato",
    "altri contratti"
  )
  if (!identical(unname(intest), atteso)) {
    stop(origine, ": intestazione del grafico inattesa.", call. = FALSE)
  }
  d <- x[riga > r_h & !is.na(c1) & !is.na(c2)]
  d[, etichetta_pulita := .togli_note(c1)]
  d[, territorio := "Lombardia"]
  variabili <- paste0(
    "Quota sui dipendenti: ",
    c(
      "a tempo indeterminato",
      "a tempo determinato",
      "apprendistato",
      "altri contratti"
    )
  )
  lg <- .in_lungo(
    d,
    "etichetta_pulita",
    paste0("c", 7:10),
    variabili,
    rep("percentuale", 4)
  )
  cl <- .classifica_settori(d$etichetta_pulita, origine)
  cl_dt <- data.table(
    riga = d$riga,
    categoria = cl$categoria,
    dimensione = cl$dimensione,
    livello = cl$livello,
    gruppo = cl$gruppo
  )
  lg <- cl_dt[lg, on = "riga"]
  lg[, `:=`(
    tema = "contratti",
    tavola_origine = tavola_origine,
    foglio = foglio,
    codice = NA_character_
  )]
  lg[]
}

# 3.4 Area aziendale per grande gruppo (solo layout vecchio). La riga
# TOTALE ha i valori assoluti per gruppo e, nella riga successiva senza
# etichetta, le quote; le altre righe hanno solo le quote.
leggi_area_aziendale <- function(f, foglio, periodo, tavola_origine) {
  x <- .leggi_foglio(f, foglio)
  origine <- paste(basename(f), foglio)
  .verifica_mese(x, periodo, origine)
  r_h <- x[grepl("^Entrate previste \\(v", c1), riga]
  colonne <- paste0("c", 3:10)
  gruppi <- .pulisci_intestazione(unlist(x[
    riga == r_h + 1L,
    colonne,
    with = FALSE
  ]))
  attesi <- c(
    "Dirigenti",
    "Professioni intellettuali e scientifiche",
    "Professioni tecniche",
    "Impiegati",
    "Professioni commerciali e servizi",
    "Operai specializzati",
    "Conduttori impianti e macchine",
    "Professioni non qualificate"
  )
  if (!identical(unname(gruppi), attesi)) {
    stop(
      origine,
      ": gruppi professionali in colonna inattesi: ",
      paste(gruppi, collapse = " | "),
      call. = FALSE
    )
  }
  fine <- .prima_nota(x, r_h)
  r_tot <- x[c1 == "TOTALE", riga]
  # Riga delle quote del totale: priva di etichetta, subito dopo TOTALE
  x[riga == r_tot + 1L & is.na(c1), c1 := "TOTALE_QUOTE"]
  d <- x[riga > r_h + 1L & riga < fine & !is.na(c1)]
  d[, territorio := "Lombardia"]
  tot_va <- .in_lungo(
    d[c1 == "TOTALE"],
    "c1",
    colonne,
    paste0("Entrate previste: ", gruppi),
    rep("numero", 8)
  )
  tot_q <- .in_lungo(
    d[c1 == "TOTALE_QUOTE"],
    "c1",
    colonne,
    paste0("Quota per grande gruppo: ", gruppi),
    rep("percentuale", 8)
  )
  tot_q[, etichetta := "TOTALE"]
  altre <- d[!c1 %in% c("TOTALE", "TOTALE_QUOTE")]
  lg <- rbind(
    .in_lungo(
      d[c1 != "TOTALE_QUOTE"],
      "c1",
      "c2",
      "Entrate previste",
      "numero"
    ),
    tot_va,
    tot_q,
    .in_lungo(
      altre,
      "c1",
      colonne,
      paste0("Quota per grande gruppo: ", gruppi),
      rep("percentuale", 8)
    )
  )
  # Aree (prima voce "Area ..." o "Aree ...") e sotto-aree
  et <- d[c1 != "TOTALE_QUOTE", list(riga, etichetta = c1)]
  et[,
    livello := fcase(
      etichetta == "TOTALE"       , "totale"    ,
      grepl("^Are[ae] ", etichetta) , "aggregato" ,
      default = "dettaglio"
    )
  ]
  et[, area := fifelse(livello == "aggregato", etichetta, NA_character_)]
  et[, area := area[1L], by = cumsum(!is.na(area))]
  et[, gruppo := fifelse(livello == "dettaglio", area, NA_character_)]
  lg[etichetta == "TOTALE", riga := r_tot]
  lg <- et[, list(
    riga,
    livello,
    gruppo,
    categoria = fifelse(etichetta == "TOTALE", "Totale", etichetta)
  )][
    lg,
    on = "riga"
  ]
  lg[, `:=`(
    tema = "area_aziendale",
    tavola_origine = tavola_origine,
    foglio = foglio,
    dimensione = "area_aziendale",
    codice = NA_character_
  )]
  lg[]
}

# 3.5 Grandi gruppi per macrosettore (solo layout vecchio, Tavola 1). Il
# blocco del totale è ridondante con la Tavola 13 e serve solo da totale di
# riferimento; si conservano i blocchi Industria e Servizi, assenti sia
# dalla Tavola 13 sia dal layout nuovo. Il blocco "Industria in senso
# stretto" è scartato se privo di valori.
leggi_grandi_gruppi_settore <- function(f, foglio, periodo, tavola_origine) {
  x <- .leggi_foglio(f, foglio)
  origine <- paste(basename(f), foglio)
  .verifica_mese(x, periodo, origine)
  intest <- fcase(
    x$c1 == "TOTALE"        , "Totale"                  ,
    grepl("^di cui ", x$c1) , sub("^di cui ", "", x$c1) ,
    default = NA_character_
  )
  x[, blocco := intest]
  x[, blocco := blocco[1L], by = cumsum(!is.na(blocco))]
  fine <- .prima_nota(x, x[c1 == "TOTALE", riga])
  d <- x[!is.na(blocco) & riga < fine & !is.na(c1) & !is.na(c3)]
  d[,
    blocco := fcase(
      blocco == "Totale"                              , "Totale"                     ,
      tolower(blocco) == "industria"                  , "Industria"                  ,
      tolower(blocco) == "industria in senso stretto" , "Industria in senso stretto" ,
      tolower(blocco) == "servizi"                    , "Servizi"                    ,
      default = NA_character_
    )
  ]
  if (anyNA(d$blocco)) {
    stop(origine, ": blocchi inattesi.", call. = FALSE)
  }
  d[, territorio := "Lombardia"]
  d[, gruppo_num := fifelse(grepl("^[1-7]$", c1), c1, NA_character_)]
  d[, etichetta := fifelse(is.na(gruppo_num), c1, c2)]
  d[grepl("^(TOTALE|di cui )", c1), etichetta := "TOTALE"]
  # Diciture dei blocchi settoriali allineate a quelle del blocco Totale
  # (stesse sostituzioni di leggi_old_tav1 in ricostruzione_serie_excelsior.R)
  orig <- d$etichetta
  d[,
    etichetta := sub(
      "scientifiche e di elevata",
      "scientifiche e con elevata",
      etichetta
    )
  ]
  d[,
    etichetta := sub("addetti a macchinari", "operai di macchinari", etichetta)
  ]
  d[,
    etichetta := sub(
      "^Dirigenti, impiegati con elevata",
      "Dirigenti, professioni con elevata",
      etichetta
    )
  ]
  .registra("categoria", orig, d$etichetta, origine)
  lg <- .in_lungo(
    d,
    "etichetta",
    c("c3", "c4"),
    c("Entrate previste", "Quota sul totale del blocco"),
    c("numero", "percentuale")
  )
  lg <- d[, list(riga, blocco, codice = gruppo_num)][lg, on = "riga"]
  lg[,
    livello := fcase(
      etichetta == "TOTALE"                , "totale"    ,
      etichetta %in% aggregati_professioni , "aggregato" ,
      default = "dettaglio"
    )
  ]
  # Le professioni non qualificate sono insieme aggregato e grande gruppo
  agg <- unique(lg[livello == "aggregato", list(riga, ag = etichetta)])
  lg <- agg[lg, on = "riga", roll = TRUE]
  lg[, gruppo := fifelse(livello == "dettaglio", ag, NA_character_)]
  lg[, ag := NULL]
  lg[, categoria := fifelse(etichetta == "TOTALE", "Totale", etichetta)]
  # Totale di riferimento del mese (blocco Totale)
  rif <- lg[
    blocco == "Totale" & livello == "totale" & variabile == "Entrate previste",
    valore
  ]
  vuoti <- lg[, list(vuoto = all(is.na(valore))), by = blocco][
    vuoto == TRUE,
    blocco
  ]
  if (length(vuoti)) {
    message(sprintf(
      "%s: blocchi senza valori scartati: %s",
      origine,
      paste(vuoti, collapse = ", ")
    ))
  }
  lg <- lg[!blocco %in% c("Totale", vuoti)]
  lg[, `:=`(
    tema = "grandi_gruppi_macrosettore",
    tavola_origine = tavola_origine,
    foglio = foglio,
    dimensione = paste0("grande_gruppo_", tolower(gsub(" ", "_", blocco)))
  )]
  lg[, blocco := NULL]
  list(dati = lg[], totale = rif)
}

# 3.6 Totali di riferimento del layout nuovo (Tavola 1): Lombardia e
# province. La tavola è ridondante con la Tavola 13 e non viene impilata.
leggi_totali_tav1_nuovo <- function(f, foglio, periodo) {
  x <- .leggi_foglio(f, foglio)
  origine <- paste(basename(f), foglio)
  .verifica_mese(x, periodo, origine)
  r_h <- x[c2 == "Lombardia", riga]
  terr <- unlist(x[riga == r_h, !c("riga", "c1")])
  val <- unlist(x[c1 == "TOTALE", !c("riga", "c1")])
  sel <- !is.na(terr)
  terr <- terr[sel]
  terr[terr %in% names(sigle_province)] <- sigle_province[terr[
    terr %in% names(sigle_province)
  ]]
  data.table(territorio = unname(terr), totale = .valore(val[sel]))
}

# 3.7 Entrate per professione (3 cifre) e provincia (solo layout nuovo).
leggi_professioni_provincia <- function(f, foglio, periodo, tavola_origine) {
  x <- .leggi_foglio(f, foglio)
  origine <- paste(basename(f), foglio)
  .verifica_mese(x, periodo, origine)
  r_h <- x[grepl("^Entrate previste", c3), riga]
  sigle <- unlist(x[riga == r_h + 1L, paste0("c", 3:14), with = FALSE])
  if (!identical(unname(sigle), names(sigle_province))) {
    stop(origine, ": sigle provinciali inattese.", call. = FALSE)
  }
  fine <- .prima_nota(x, r_h)
  d <- x[riga > r_h + 1L & riga < fine & !is.na(c1)]
  d[, c1 := .togli_note(c1)]
  colonne <- paste0("c", 2:14)
  terr <- c("Lombardia", unname(sigle_province))
  lg <- rbindlist(lapply(seq_along(colonne), function(j) {
    dd <- copy(d)[, territorio := terr[j]]
    .in_lungo(dd, "c1", colonne[j], "Entrate previste", "numero")
  }))
  cl <- .classifica_gerarchia(d$c1, aggregati_professioni, "Altre professioni")
  cl_dt <- data.table(
    riga = d$riga,
    livello = cl$livello,
    gruppo = cl$gruppo,
    categoria = cl$categoria
  )
  lg <- cl_dt[lg, on = "riga"]
  lg[, `:=`(
    tema = "entrate_professione",
    tavola_origine = tavola_origine,
    foglio = foglio,
    dimensione = "professione",
    codice = NA_character_
  )]
  lg[]
}

# 4. Lettura di tutti i bollettini -----

file_raw <- sort(list.files(
  dir_raw,
  pattern = "^LOM_\\d{4}_\\d{2}\\.xlsx$",
  full.names = TRUE
))
if (length(file_raw) == 0L) {
  stop("Nessun bollettino in ", dir_raw, call. = FALSE)
}

periodo_file <- function(f) {
  as.Date(sub("^LOM_(\\d{4})_(\\d{2})\\.xlsx$", "\\1-\\2-01", basename(f)))
}

# Nome breve della tavola d'origine
.origine <- function(numero, id) {
  breve <- c(
    grandi_gruppi = "grandi gruppi",
    area_aziendale = "area aziendale",
    eta_professione = "età per professione",
    eta_settore = "età per settore",
    eta_provincia = "età per professione (2 cifre), province",
    difficolta_professione = "difficoltà per professione",
    difficolta_provincia = "difficoltà per professione (2 cifre), province",
    competenze = "competenze per professione",
    istruzione_professione = "istruzione per professione",
    istruzione_provincia = "istruzione per professione (2 cifre), province",
    titoli_studio = "titoli di studio",
    entrate_trimestre = "entrate del mese e del trimestre per settore",
    contratti = "tipologie contrattuali per settore",
    professioni_provincia = "entrate per professione e provincia"
  )
  sprintf("Tavola %d - %s", numero, breve[id])
}

mappa_tavole <- list()
dati <- list()
totali_rif <- list()

for (f in file_raw) {
  periodo <- periodo_file(f)
  layout <- .periodo_layout(periodo)
  cf <- catalogo_file(f)
  cf[, `:=`(periodo = periodo, layout = layout, file = basename(f))]
  mappa_tavole[[basename(f)]] <- cf

  # 4.1 Controllo: tavole attese per layout, nessuna sconosciuta o doppia
  attese <- catalogo[get(layout) == TRUE, id]
  if (anyNA(cf$id)) {
    stop(
      basename(f),
      ": tavole non riconosciute: ",
      paste(cf[is.na(id), titolo], collapse = " | "),
      call. = FALSE
    )
  }
  mancanti <- setdiff(attese, cf$id)
  inattese <- setdiff(cf$id, attese)
  doppie <- cf[, .N, by = id][N > 1L, id]
  if (length(mancanti) || length(inattese) || length(doppie)) {
    stop(
      sprintf(
        "%s: tavole mancanti [%s], inattese [%s], ripetute [%s].",
        basename(f),
        paste(mancanti, collapse = ", "),
        paste(inattese, collapse = ", "),
        paste(doppie, collapse = ", ")
      ),
      call. = FALSE
    )
  }
  tav <- function(i) cf[id == i]

  out <- list()
  prof <- function(i, tema, dimensione) {
    t <- tav(i)
    leggi_tavola_professioni(
      f,
      t$foglio,
      periodo,
      tema,
      .origine(t$numero, i),
      dimensione,
      aggregati_professioni,
      "Altre professioni"
    )
  }
  sett <- function(i, tema, tipo = "quote") {
    t <- tav(i)
    leggi_tavola_settori(
      f,
      t$foglio,
      periodo,
      tema,
      .origine(t$numero, i),
      tipo
    )
  }

  out$eta <- prof("eta_professione", "eta", "professione")
  out$difficolta <- prof("difficolta_professione", "difficolta", "professione")
  out$istruzione <- prof("istruzione_professione", "istruzione", "professione")
  t <- tav("titoli_studio")
  out$titoli <- leggi_tavola_professioni(
    f,
    t$foglio,
    periodo,
    "titoli_studio",
    .origine(t$numero, "titoli_studio"),
    "titolo_di_studio",
    livelli_titolo,
    "Altri indirizzi"
  )
  out$trimestre <- sett("entrate_trimestre", "entrate_settore", "trimestre")
  out$contratti <- sett("contratti", "contratti")

  if (layout == "vecchio") {
    out$competenze <- prof("competenze", "competenze", "professione")
    t <- tav("area_aziendale")
    out$area <- leggi_area_aziendale(
      f,
      t$foglio,
      periodo,
      .origine(t$numero, "area_aziendale")
    )
    t <- tav("contratti")
    out$contratti_grafico <- leggi_contratti_grafico(
      f,
      t$foglio,
      periodo,
      paste0(.origine(t$numero, "contratti"), " (dati del grafico)")
    )
    t <- tav("grandi_gruppi")
    gg <- leggi_grandi_gruppi_settore(
      f,
      t$foglio,
      periodo,
      .origine(t$numero, "grandi_gruppi")
    )
    out$grandi_gruppi <- gg$dati
    totali_rif[[basename(f)]] <- data.table(
      periodo = periodo,
      territorio = "Lombardia",
      totale = gg$totale
    )
  } else {
    out$eta_settore <- sett("eta_settore", "eta")
    out$eta_prov <- prof("eta_provincia", "eta", "professione_istat2")
    out$difficolta_prov <- prof(
      "difficolta_provincia",
      "difficolta",
      "professione_istat2"
    )
    out$istruzione_prov <- prof(
      "istruzione_provincia",
      "istruzione",
      "professione_istat2"
    )
    t <- tav("professioni_provincia")
    out$prof_prov <- leggi_professioni_provincia(
      f,
      t$foglio,
      periodo,
      .origine(t$numero, "professioni_provincia")
    )
    t <- tav("grandi_gruppi")
    totali_rif[[basename(f)]] <- leggi_totali_tav1_nuovo(f, t$foglio, periodo)[,
      periodo := periodo
    ]
  }
  d <- rbindlist(out, use.names = TRUE, fill = TRUE)
  d[, `:=`(periodo = periodo, layout = layout)]
  dati[[basename(f)]] <- d
  message(sprintf(
    "%s: %d tavole, %d valori letti.",
    basename(f),
    nrow(cf),
    nrow(d)
  ))
}

mappa_tavole <- rbindlist(mappa_tavole)
totali_rif <- rbindlist(totali_rif, use.names = TRUE)
serie <- rbindlist(dati, use.names = TRUE, fill = TRUE)
serie[territorio == "Monza e Brianza", territorio := "Monza e della Brianza"]
.registra(
  "territorio",
  "Monza e Brianza",
  "Monza e della Brianza",
  "fogli provinciali"
)

# 5. Uniformazione delle diciture -----

# Categorie che differiscono tra file solo per maiuscole, spazi o
# punteggiatura: si adotta la forma più frequente e si registra la
# sostituzione.
chiave_forma <- function(x) gsub("[^[:alnum:]]", "", tolower(x))
forme <- serie[, list(n = .N), by = list(tema, categoria)]
forme[, chiave := chiave_forma(categoria)]
forme[, forma := categoria[which.max(n)], by = list(tema, chiave)]
diverse <- forme[categoria != forma]
if (nrow(diverse)) {
  serie[diverse, on = list(tema, categoria), categoria := i.forma]
  serie[diverse, on = list(tema, gruppo = categoria), gruppo := i.forma]
  .registra(
    "categoria",
    diverse$categoria,
    diverse$forma,
    "uniformazione tra file"
  )
}

sostituzioni <- unique(rbindlist(registro$voci))
sostituzioni <- sostituzioni[,
  list(
    n_tavole = .N,
    origini = paste(head(unique(origine), 3), collapse = "; ")
  ),
  by = list(campo, originale, uniforme)
]
cat("\n== Sostituzioni di dicitura registrate ==\n")
print(sostituzioni[, list(campo, originale, uniforme, n_tavole)], nrows = 200)

colonne_out <- c(
  "periodo",
  "layout",
  "territorio",
  "tema",
  "tavola_origine",
  "foglio",
  "dimensione",
  "livello",
  "gruppo",
  "codice",
  "categoria",
  "variabile",
  "unita",
  "valore",
  "nota_valore"
)
setcolorder(serie, colonne_out)
serie <- serie[, colonne_out, with = FALSE]
setorder(
  serie,
  tema,
  territorio,
  periodo,
  tavola_origine,
  dimensione,
  categoria,
  variabile
)

# 6. Controlli -----

cat("\n== Mappa delle tavole per layout ==\n")
mappa_layout <- mappa_tavole[,
  list(
    numeri = paste(sort(unique(numero)), collapse = ","),
    fogli = paste(sort(unique(foglio)), collapse = ","),
    n_file = uniqueN(file)
  ),
  by = list(layout, id)
]
print(mappa_layout)

# 6.1 Chiavi duplicate
chiave <- c(
  "periodo",
  "territorio",
  "tema",
  "dimensione",
  "categoria",
  "variabile"
)
dup <- serie[, .N, by = chiave][N > 1L]
if (nrow(dup)) {
  print(dup)
  stop(
    sprintf("%d chiavi duplicate nella tabella impilata.", nrow(dup)),
    call. = FALSE
  )
}
cat(sprintf("\nChiavi duplicate: nessuna su %d righe.\n", nrow(serie)))

# 6.2 Somme delle categorie. Valori assoluti: ogni valore è arrotondato
# alle decine (errore massimo 5), quindi la tolleranza è 5 * (addendi + 1).
# Il segno "-" vale zero; con celle "--" la somma può solo essere inferiore
# al totale (controllo unilaterale). Quote: tolleranza 0,1 punti.
.confronta <- function(addendi, riferimento, by) {
  s <- addendi[,
    list(
      somma = sum(valore, na.rm = TRUE),
      n = .N,
      n_ns = sum(nota_valore == "non significativo", na.rm = TRUE)
    ),
    by = by
  ]
  s <- riferimento[s, on = intersect(by, names(riferimento))]
  s[, toll := fifelse(unita == "numero", 5 * (n + 1), 0.1)]
  s[, scarto := somma - rif]
  s[,
    esito := fcase(
      is.na(rif)                       , "riferimento assente"                    ,
      n_ns == 0L & abs(scarto) <= toll , "coerente"                               ,
      n_ns > 0L & scarto <= toll       , "coerente (con celle non significative)" ,
      default = "incoerente"
    )
  ]
  s[]
}

base <- copy(serie)
base[nota_valore == "assente", valore := 0]
# Variabili additive: valori assoluti e distribuzioni settoriali
additive <- base[unita == "numero" | variabile %like% "^Distribuzione"]
# Dimensione di riferimento del totale: le classi dimensionali si
# confrontano con il totale della tavola per settore; i blocchi della
# Tavola 1 (Industria, Servizi) hanno ciascuno il proprio totale.
additive[, dim_rif := fifelse(
  dimensione == "classe_dimensionale",
  "settore",
  dimensione
)]

by_tav <- c(
  "periodo",
  "territorio",
  "tema",
  "tavola_origine",
  "variabile",
  "unita"
)
tot <- additive[
  livello == "totale",
  list(rif = valore),
  by = c(by_tav, "dim_rif")
]
# (a) aggregati di primo livello rispetto al totale, per dimensione
c_agg <- .confronta(
  additive[livello == "aggregato"],
  tot,
  c(by_tav, "dim_rif", "dimensione")
)
c_agg[, controllo := "aggregati = totale"]
# (b) voci di dettaglio rispetto all'aggregato di appartenenza
agg <- additive[
  livello == "aggregato",
  list(rif = valore),
  by = c(by_tav, "dimensione", gruppo = "categoria")
]
c_det <- .confronta(
  additive[livello %in% c("dettaglio", "residuo")],
  agg,
  c(by_tav, "dimensione", "gruppo")
)
c_det[, controllo := "dettaglio = aggregato"]

# (c) quote che formano una partizione (somma 100 o pari a un'altra quota)
partizioni <- list(
  istruzione = list(
    vars = grep("^Istruzione: ", unique(serie$variabile), value = TRUE),
    rif = 100
  ),
  contratti = list(
    vars = c(
      "Personale dipendente",
      "Lavoratori somministrati",
      "Collaboratori",
      "Altri lavoratori non alle dipendenze"
    ),
    rif = 100
  ),
  contratti_dip = list(
    vars = c(
      "Dipendenti a tempo indeterminato",
      "Dipendenti in apprendistato",
      "Dipendenti a tempo determinato",
      "Altri contratti dipendenti"
    ),
    rif = "Personale dipendente"
  ),
  contratti_grafico = list(
    vars = grep(
      "^Quota sui dipendenti: ",
      unique(serie$variabile),
      value = TRUE
    ),
    rif = 100
  ),
  area_aziendale = list(
    vars = grep(
      "^Quota per grande gruppo: ",
      unique(serie$variabile),
      value = TRUE
    ),
    rif = 100
  )
)
by_cella <- c(
  "periodo",
  "territorio",
  "tema",
  "tavola_origine",
  "dimensione",
  "categoria"
)
c_part <- rbindlist(
  lapply(names(partizioni), function(p) {
    pp <- partizioni[[p]]
    a <- base[variabile %in% pp$vars]
    if (nrow(a) == 0L) {
      return(NULL)
    }
    # Solo celle con entrate positive: le righe senza entrate ("-") o con
    # entrate non significative ("--") non hanno una distribuzione.
    if (p != "contratti_grafico") {
      ent <- unique(base[
        variabile == "Entrate previste" & !is.na(valore) & valore > 0,
        by_cella,
        with = FALSE
      ])
      a <- a[ent, on = by_cella, nomatch = NULL]
    }
    r <- if (is.numeric(pp$rif)) {
      unique(a[, by_cella, with = FALSE])[, rif := pp$rif]
    } else {
      base[variabile == pp$rif, c(by_cella, "valore"), with = FALSE][,
        list(rif = valore),
        by = by_cella
      ]
    }
    r[, unita := "percentuale"]
    r[, variabile := p]
    a <- copy(a)[, variabile := p]
    .confronta(a, r, c(by_cella, "variabile", "unita"))[,
      controllo := paste("partizione", p)
    ]
  }),
  fill = TRUE
)

# (d) difficoltà: mancanza di candidati + preparazione inadeguata <= totale
dd <- dcast(
  serie[
    tema %in%
      c("difficolta", "titoli_studio") &
      variabile %like% "^Difficile reperimento"
  ],
  periodo +
    territorio +
    tema +
    tavola_origine +
    dimensione +
    categoria ~ variabile,
  value.var = "valore"
)
setnames(
  dd,
  c(
    "Difficile reperimento: totale",
    "Difficile reperimento: per mancanza di candidati",
    "Difficile reperimento: per preparazione inadeguata dei candidati"
  ),
  c("tot", "manc", "prep")
)
dd <- dd[!is.na(tot) & !is.na(manc) & !is.na(prep)]
dd[, esito := fifelse(manc + prep <= tot + 0.1, "coerente", "incoerente")]

controlli_somme <- rbind(c_agg, c_det, c_part, fill = TRUE)
cat("\n== Controllo delle somme (esiti per controllo e tema) ==\n")
print(dcast(
  controlli_somme[, .N, by = list(controllo, tema, esito)],
  controllo + tema ~ esito,
  value.var = "N",
  fill = 0L
))
cat(sprintf(
  "Difficoltà: mancanza + preparazione <= totale in %d casi su %d.\n",
  dd[esito == "coerente", .N],
  nrow(dd)
))
inc <- controlli_somme[esito == "incoerente"]
if (nrow(inc)) {
  cat("\nCasi incoerenti (primi 40):\n")
  print(head(
    inc[
      order(-abs(scarto)),
      list(
        periodo,
        territorio,
        tema,
        tavola_origine,
        dimensione,
        gruppo,
        categoria,
        variabile,
        rif,
        somma,
        scarto,
        toll
      )
    ],
    40
  ))
}

# 6.3 Totale entrate di ogni tavola rispetto al totale del mese (Tavola 1)
tot_tav <- serie[
  livello == "totale" &
    variabile == "Entrate previste" &
    tema != "grandi_gruppi_macrosettore",
  list(
    periodo,
    territorio,
    tema,
    tavola_origine,
    dimensione,
    totale_tavola = valore
  )
]
tot_tav <- totali_rif[tot_tav, on = list(periodo, territorio)]
tot_tav[, scarto := totale_tavola - totale]
cat("\n== Totale entrate delle tavole rispetto alla Tavola 1 ==\n")
print(tot_tav[,
  list(
    n = .N,
    coincidenti = sum(scarto == 0, na.rm = TRUE),
    diversi = sum(scarto != 0, na.rm = TRUE),
    senza_riferimento = sum(is.na(scarto))
  ),
  by = list(
    tavola_origine,
    territorio = fifelse(territorio == "Lombardia", "Lombardia", "province")
  )
])
if (tot_tav[scarto != 0, .N]) {
  print(tot_tav[scarto != 0])
}
# Tavola 1 (vecchio): Industria + Servizi rispetto al totale del mese
gg_tot <- serie[
  tema == "grandi_gruppi_macrosettore" &
    livello == "totale" &
    variabile == "Entrate previste",
  list(somma_blocchi = sum(valore)),
  by = periodo
]
gg_tot <- totali_rif[territorio == "Lombardia"][gg_tot, on = "periodo"]
gg_tot[, scarto := somma_blocchi - totale]
cat("\nTavola 1 (vecchio), Industria + Servizi - totale del mese:\n")
print(gg_tot[, list(periodo, totale, somma_blocchi, scarto)])
# Confronto della definizione di Industria tra Tavola 1 e tavola del trimestre
ind <- merge(
  serie[
    tema == "grandi_gruppi_macrosettore" &
      livello == "totale" &
      dimensione == "grande_gruppo_industria" &
      variabile == "Entrate previste",
    list(periodo, industria_tav1 = valore)
  ],
  dcast(
    serie[
      tema == "entrate_settore" &
        territorio == "Lombardia" &
        variabile == "Entrate previste" &
        categoria %in% c("Industria", "Settore primario")
    ],
    periodo ~ categoria,
    value.var = "valore"
  ),
  by = "periodo"
)
cat(
  "\nIndustria nella Tavola 1 e nella tavola per settore (con e senza primario):\n"
)
print(ind)

# 6.4 Confronto con la Tavola 13 (Lombardia). La Tavola 13 dell'ultimo
# bollettino riporta 25 mesi con definizioni omogenee: se i totali delle
# tavole trasversali coincidono con essa sia nel layout vecchio sia nel
# nuovo, le definizioni dei totali non cambiano tra i due layout. Lettura
# del blocco Lombardia ripresa da leggi_tav13() in
# ricostruzione_serie_excelsior.R (stesso progetto).
leggi_tav13_lombardia <- function(f, foglio) {
  x <- .leggi_foglio(f, foglio)
  num <- suppressWarnings(as.numeric(x$c2))
  r_h <- x[c1 == "Lombardia" & !is.na(num) & num > 45000 & num < 47000, riga]
  if (length(r_h) != 1L) {
    stop(basename(f), ": blocco Lombardia della Tavola 13 non trovato.",
         call. = FALSE)
  }
  fine <- .prima_nota(x, r_h)
  col_val <- setdiff(names(x)[!is.na(unlist(x[riga == r_h]))], c("c1", "riga"))
  # L'ultima intestazione può essere testo ("ott-26"): i periodi si
  # ricostruiscono dal primo mese, come in leggi_tav13().
  d0 <- as.Date(as.numeric(x[riga == r_h, get(col_val[1])]), origin = "1899-12-30")
  per <- seq(d0, by = "month", length.out = length(col_val))
  ult <- tolower(x[riga == r_h, get(tail(col_val, 1L))])
  atteso_ult <- tolower(paste0(
    substr(mesi_it[as.integer(format(tail(per, 1L), "%m"))], 1, 3), "-",
    format(tail(per, 1L), "%y")
  ))
  ult_num <- suppressWarnings(as.numeric(ult))
  if (is.na(ult_num) && ult != atteso_ult) {
    stop(basename(f), ": ultimo mese della Tavola 13 inatteso: ", ult, call. = FALSE)
  }
  d <- x[riga > r_h & riga < fine & !is.na(c1)]
  rbindlist(lapply(seq_along(col_val), function(j) {
    data.table(voce = d$c1, periodo = per[j], valore_tav13 = .valore(d[[col_val[j]]]))
  }))[!is.na(valore_tav13)]
}
f_ult <- tail(file_raw, 1L)
t13 <- mappa_tavole[file == basename(f_ult) & id == "serie_storica"]
tav13 <- leggi_tav13_lombardia(f_ult, t13$foglio)
tav13[, voce := trimws(voce)]
sett_lomb <- serie[
  territorio == "Lombardia" & tema == "entrate_settore" &
    variabile == "Entrate previste",
  list(periodo, categoria, valore)
]
sett_lomb <- dcast(sett_lomb, periodo ~ categoria, value.var = "valore")
tot_q <- function(tm, v) {
  serie[territorio == "Lombardia" & tema == tm & livello == "totale" &
          variabile == v & dimensione == "professione",
        list(periodo, valore)]
}
istr <- serie[territorio == "Lombardia" & tema == "istruzione" &
                livello == "totale" & dimensione == "professione" &
                variabile %in% c("Istruzione: universitario", "Istruzione: ITS Academy"),
              list(valore = sum(valore)), by = periodo]
trasv <- rbind(
  totali_rif[territorio == "Lombardia", list(periodo, voce = "Entrate", valore = totale)],
  sett_lomb[, list(periodo, voce = "Settore primario", valore = `Settore primario`)],
  sett_lomb[, list(periodo, voce = "Industria",
                   valore = `Industria manifatturiera e Public utilities`)],
  sett_lomb[, list(periodo, voce = "Costruzioni", valore = Costruzioni)],
  sett_lomb[, list(periodo, voce = "Commercio", valore = Commercio)],
  sett_lomb[, list(periodo, voce = "Turismo",
                   valore = `Servizi di alloggio e ristorazione; servizi turistici`)],
  sett_lomb[, list(periodo, voce = "Altri servizi",
                   valore = `Servizi alle imprese` + `Servizi alle persone`)],
  tot_q("difficolta", "Difficile reperimento: totale")[
    , voce := "Entrate di difficile reperimento"],
  tot_q("eta", "Fino a 29 anni")[, voce := "Entrate under 30"],
  istr[, voce := "Laureati+ITS"]
)
conf13 <- tav13[trasv, on = list(voce, periodo), nomatch = NULL]
conf13 <- conf13[!is.na(valore)]
conf13[, layout := vapply(periodo, .periodo_layout, character(1))]
# Tolleranza: decine per i valori assoluti (migliaia sopra 100.000 nella
# Tavola 13), 0,05 punti per le quote.
conf13[, quota := voce %in% c("Entrate di difficile reperimento",
                              "Entrate under 30", "Laureati+ITS")]
conf13[, toll := fcase(quota, 0.05, valore >= 1e5, 500, default = 10)]
conf13[, scarto := valore - valore_tav13]
grandi <- tav13[voce == "Entrate" & valore_tav13 >= 1e5, periodo]
conf13[, esito := fcase(
  abs(scarto) <= toll, "coincide",
  periodo %between% as.Date(c("2025-04-01", "2025-06-01")),
  "diverso: bollettino senza settore primario (apr-giu 2025)",
  periodo %in% grandi, "diverso: totale >= 100.000 arrotondato alle migliaia",
  default = "diverso"
)]
cat("\n== Confronto dei totali delle tavole trasversali con la Tavola 13 (Lombardia) ==\n")
print(dcast(conf13[, .N, by = list(voce, layout, esito)],
            voce + layout ~ esito, value.var = "N", fill = 0L))
if (conf13[esito != "coincide", .N]) {
  print(conf13[esito != "coincide", list(voce, periodo, valore, valore_tav13, scarto)])
}

# 7. Comparabilità tra layout -----

lug <- as.Date("2026-07-01")
ago <- as.Date("2026-08-01")
lomb <- serie[territorio == "Lombardia"]

# 7.1 Definizioni: dimensioni, variabili e categorie stabili in luglio e
# agosto 2026
def <- lomb[
  periodo %in% c(lug, ago),
  list(presente = TRUE),
  by = list(tema, layout, dimensione, variabile, unita)
]
def_var <- dcast(
  def,
  tema + dimensione + variabile + unita ~ layout,
  value.var = "presente",
  fill = FALSE
)
def_var[,
  esito := fcase(
    vecchio & nuovo , "in entrambi"  ,
    vecchio         , "solo vecchio" ,
    default = "solo nuovo"
  )
]
cat("\n== Variabili per tema e layout (luglio vs agosto 2026, Lombardia) ==\n")
setorder(def_var, tema, dimensione, esito, variabile)
for (k in seq_len(nrow(def_var))) {
  cat(sprintf(
    "  %-28s %-20s %-13s %-12s %s\n",
    def_var$tema[k], def_var$dimensione[k], def_var$esito[k],
    def_var$unita[k], def_var$variabile[k]
  ))
}

# Categorie: per le classificazioni chiuse (totale, aggregati, settori,
# livelli) si confrontano gli insiemi; per le voci di dettaglio delle
# professioni e dei titoli (prime 10-13 voci di ciascun gruppo, variabili
# ogni mese) si misura la quota di voci comuni tra due mesi consecutivi.
cat_mese <- unique(lomb[, list(tema, dimensione, livello, categoria, periodo)])
mesi_tutti <- sort(unique(lomb$periodo))
rotazione <- rbindlist(lapply(seq_along(mesi_tutti)[-1], function(i) {
  a <- cat_mese[periodo == mesi_tutti[i - 1L]]
  b <- cat_mese[periodo == mesi_tutti[i]]
  m <- merge(
    a[, list(cat_a = list(categoria)), by = list(tema, dimensione, livello)],
    b[, list(cat_b = list(categoria)), by = list(tema, dimensione, livello)],
    by = c("tema", "dimensione", "livello")
  )
  m[, `:=`(
    da = mesi_tutti[i - 1L],
    a = mesi_tutti[i],
    comuni = mapply(function(x, y) length(intersect(x, y)), cat_a, cat_b),
    solo_prima = mapply(function(x, y) length(setdiff(x, y)), cat_a, cat_b),
    solo_dopo = mapply(function(x, y) length(setdiff(y, x)), cat_a, cat_b)
  )]
  m[, jaccard := comuni / (comuni + solo_prima + solo_dopo)]
  m[, `:=`(cat_a = NULL, cat_b = NULL)]
}))
rotazione[,
  passaggio := fifelse(
    da == lug & a == ago,
    "luglio-agosto 2026",
    "entro il layout"
  )
]
rot_sint <- rotazione[,
  list(
    jaccard_medio = round(mean(jaccard), 3),
    jaccard_min = round(min(jaccard), 3)
  ),
  by = list(tema, dimensione, livello, passaggio)
]
cat(
  "\n== Stabilità delle categorie tra mesi consecutivi (indice di Jaccard) ==\n"
)
print(
  dcast(
    rot_sint[livello %in% c("dettaglio", "aggregato")],
    tema + dimensione + livello ~ passaggio,
    value.var = c("jaccard_medio", "jaccard_min")
  ),
  nrows = 100
)
diff_cat <- rotazione[
  passaggio == "luglio-agosto 2026" &
    livello != "dettaglio" &
    livello != "residuo" &
    (solo_prima > 0 | solo_dopo > 0)
]
if (nrow(diff_cat)) {
  cat(
    "\nClassificazioni chiuse con categorie diverse tra luglio e agosto 2026:\n"
  )
  for (k in seq_len(nrow(diff_cat))) {
    r <- diff_cat[k]
    a <- cat_mese[
      periodo == lug &
        tema == r$tema &
        dimensione == r$dimensione &
        livello == r$livello,
      categoria
    ]
    b <- cat_mese[
      periodo == ago &
        tema == r$tema &
        dimensione == r$dimensione &
        livello == r$livello,
      categoria
    ]
    cat(sprintf(
      "  %s / %s / %s: solo luglio [%s]; solo agosto [%s]\n",
      r$tema,
      r$dimensione,
      r$livello,
      paste(setdiff(a, b), collapse = "; "),
      paste(setdiff(b, a), collapse = "; ")
    ))
  }
}

# 7.2 Salti di livello. Per ogni serie lombarda presente nei mesi
# considerati si calcola la variazione tra due mesi consecutivi (punti
# percentuali per le quote, variazione logaritmica x100 per i valori
# assoluti) e la differenza tra la variazione del 2026 e quella dello
# stesso passaggio del 2025. La soglia di anomalia è il 95° percentile di
# questa differenza nei passaggi aprile-maggio e maggio-giugno, interni
# al layout vecchio; il passaggio luglio-agosto,
# che attraversa il cambio di layout, è confrontato con questa soglia.
# I valori assoluti sono rapportati al totale della tavola prima del
# confronto (variazione logaritmica della quota). Per i contratti si
# aggiunge il raccordo: quote dei contratti dipendenti
# sul personale dipendente calcolate dal layout nuovo, confrontabili con i
# dati del grafico del layout vecchio.
raccordo_contr <- dcast(
  lomb[
    tema == "contratti" &
      variabile %in%
        c(
          "Personale dipendente",
          "Dipendenti a tempo indeterminato",
          "Dipendenti in apprendistato",
          "Dipendenti a tempo determinato",
          "Altri contratti dipendenti"
        )
  ],
  periodo + tema + dimensione + livello + categoria ~ variabile,
  value.var = "valore"
)
raccordo_contr <- melt(
  raccordo_contr,
  id.vars = c(
    "periodo",
    "tema",
    "dimensione",
    "livello",
    "categoria",
    "Personale dipendente"
  ),
  variable.name = "variabile",
  value.name = "valore",
  variable.factor = FALSE
)
raccordo_contr[, valore := 100 * valore / `Personale dipendente`]
raccordo_contr[,
  variabile := c(
    "Dipendenti a tempo indeterminato" = "Quota sui dipendenti: a tempo indeterminato",
    "Dipendenti a tempo determinato" = "Quota sui dipendenti: a tempo determinato",
    "Dipendenti in apprendistato" = "Quota sui dipendenti: apprendistato",
    "Altri contratti dipendenti" = "Quota sui dipendenti: altri contratti"
  )[variabile]
]
raccordo_contr[, `:=`(unita = "percentuale", `Personale dipendente` = NULL)]

base_salti <- rbind(
  lomb[
    livello != "residuo" & !is.na(valore),
    list(
      periodo,
      tema,
      dimensione,
      livello,
      categoria,
      variabile,
      unita,
      valore
    )
  ],
  raccordo_contr[!is.na(valore)]
)
# Le serie del raccordo dei contratti (dati del grafico nel vecchio,
# quote derivate nel nuovo) hanno una soglia propria.
base_salti[
  variabile %like% "^Quota sui dipendenti: ",
  tema := "contratti_raccordo_dipendenti"
]
# Valori assoluti espressi come quota del totale della stessa tavola e
# variabile: la variazione del totale tra luglio e agosto (differenza
# reale tra 2025 e 2026, già nota dalla Tavola 13) non deve essere letta
# come salto di definizione. La riga di totale si esclude dall'analisi.
tot_salti <- base_salti[
  livello == "totale" & unita == "numero",
  list(totale = valore[1L]),
  by = list(periodo, tema, variabile)
]
base_salti <- tot_salti[base_salti, on = list(periodo, tema, variabile)]
base_salti <- base_salti[!(unita == "numero" & livello == "totale")]
base_salti[unita == "numero", valore := valore / totale]
base_salti[, totale := NULL]
base_salti[, mese := as.integer(format(periodo, "%m"))]
base_salti[, anno := as.integer(format(periodo, "%Y"))]
passaggi <- data.table(
  m0 = c(4L, 5L, 6L, 7L),
  m1 = c(5L, 6L, 7L, 8L),
  passaggio = c("apr-mag", "mag-giu", "giu-lug", "lug-ago")
)
serie_id <- c("tema", "dimensione", "categoria", "variabile", "unita")
salti <- rbindlist(
  lapply(seq_len(nrow(passaggi)), function(i) {
    p <- passaggi[i]
    w <- base_salti[mese %in% c(p$m0, p$m1) & anno %in% c(2025L, 2026L)]
    w[, chiave_m := paste0(fifelse(mese == p$m0, "x0_", "x1_"), anno)]
    w <- dcast(
      w,
      as.formula(paste(paste(serie_id, collapse = "+"), "~ chiave_m")),
      value.var = "valore",
      fun.aggregate = function(v) v[1]
    )
    need <- c("x0_2025", "x1_2025", "x0_2026", "x1_2026")
    if (!all(need %in% names(w))) {
      return(NULL)
    }
    w <- w[complete.cases(w[, need, with = FALSE])]
    w[,
      var_2025 := fifelse(
        unita == "numero",
        100 * log(x1_2025 / x0_2025),
        x1_2025 - x0_2025
      )
    ]
    w[,
      var_2026 := fifelse(
        unita == "numero",
        100 * log(x1_2026 / x0_2026),
        x1_2026 - x0_2026
      )
    ]
    w[, passaggio := p$passaggio]
    w[is.finite(var_2025) & is.finite(var_2026)]
  }),
  fill = TRUE
)
salti[, dd := var_2026 - var_2025]
# Il passaggio giugno-luglio 2025 coincide con l'inclusione del settore
# primario nei bollettini (assente fino a giugno 2025): è escluso dal
# riferimento e riportato a parte.
soglie <- salti[
  passaggio %in% c("apr-mag", "mag-giu"),
  list(soglia = quantile(abs(dd), 0.95), n_rif = .N),
  by = list(tema, unita)
]
salti <- soglie[salti, on = list(tema, unita)]
salti[, anomalo := abs(dd) > soglia]
salti[,
  gruppo_passaggio := fcase(
    passaggio == "lug-ago", "luglio-agosto (cambio di layout)",
    passaggio == "giu-lug", "giugno-luglio (primario dal 2025-07)",
    default = "riferimento (apr-mag, mag-giu)"
  )
]
sint_salti <- salti[,
  list(
    serie = .N,
    anomale = sum(anomalo),
    quota_anomale = round(100 * mean(anomalo), 1),
    mediana_abs_dd = round(median(abs(dd)), 2)
  ),
  by = list(tema, unita, gruppo_passaggio)
]
sint_salti <- soglie[sint_salti, on = list(tema, unita)]
sint_salti[, soglia := round(soglia, 2)]
cat("\n== Salti di livello: luglio-agosto 2026 contro luglio-agosto 2025 ==\n")
print(sint_salti[order(tema, unita, gruppo_passaggio)], nrows = 100)
tr <- totali_rif[territorio == "Lombardia"]
v_tot <- function(a0, a1) {
  100 * log(tr[periodo == as.Date(a1), totale] / tr[periodo == as.Date(a0), totale])
}
cat(sprintf(
  paste0(
    "\nTotale entrate Lombardia (Tavola 1), variazione logaritmica x100 ",
    "luglio-agosto: 2025 %.1f, 2026 %.1f, differenza %.1f.\n"
  ),
  v_tot("2025-07-01", "2025-08-01"),
  v_tot("2026-07-01", "2026-08-01"),
  v_tot("2026-07-01", "2026-08-01") - v_tot("2025-07-01", "2025-08-01")
))
cat("\nSerie anomale nel passaggio luglio-agosto (ordinate per scarto):\n")
print(
  salti[passaggio == "lug-ago" & anomalo == TRUE][
    order(tema, -abs(dd)),
    list(
      tema,
      dimensione,
      categoria,
      variabile,
      unita,
      lug25 = round(x0_2025, 1),
      ago25 = round(x1_2025, 1),
      lug26 = round(x0_2026, 1),
      ago26 = round(x1_2026, 1),
      dd = round(dd, 1),
      soglia = round(soglia, 1)
    )
  ],
  nrows = 200
)

# 7.3 Differenze sull'anno precedente delle quote del totale lombardo.
# Per le righe di totale (e per i macrosettori) si calcola, mese per mese,
# la differenza in punti tra 2026 e 2025: aprile-luglio confrontano due
# bollettini del layout vecchio, agosto-ottobre un bollettino nuovo con uno
# vecchio. Un cambio di definizione produrrebbe uno spostamento persistente
# delle differenze da agosto in poi; il confronto è descrittivo.
yoy_base <- base_salti[
  unita == "percentuale" &
    (livello == "totale" | categoria == "Totale") &
    anno %in% c(2025L, 2026L) & mese %in% 4:10,
  list(valore = valore[1L]),
  by = list(tema, variabile, anno, mese)
]
yoy <- dcast(yoy_base, tema + variabile + mese ~ anno, value.var = "valore")
setnames(yoy, c("2025", "2026"), c("v2025", "v2026"))
yoy <- yoy[!is.na(v2025) & !is.na(v2026)]
yoy[, diff := v2026 - v2025]
yoy[, gruppo := fifelse(mese >= 8L, "ago-ott (nuovo vs vecchio)",
                        "apr-lug (vecchio vs vecchio)")]
yoy_sint <- dcast(
  yoy[, list(media = round(mean(diff), 2)), by = list(tema, variabile, gruppo)],
  tema + variabile ~ gruppo, value.var = "media"
)
yoy_sint[, spostamento := round(
  `ago-ott (nuovo vs vecchio)` - `apr-lug (vecchio vs vecchio)`, 2
)]
cat("\n== Differenze 2026-2025 (punti) delle quote del totale Lombardia ==\n")
print(yoy_sint[order(tema, variabile)], nrows = 100)

# 8. Scrittura -----

file_parquet <- file.path(dir_out, "serie_trasversali_LOM.parquet")
scrivi_parquet <- function(dt, percorso) {
  if (requireNamespace("arrow", quietly = TRUE)) {
    arrow::write_parquet(dt, percorso)
  } else if (requireNamespace("duckdb", quietly = TRUE)) {
    con <- DBI::dbConnect(duckdb::duckdb())
    on.exit(DBI::dbDisconnect(con, shutdown = TRUE), add = TRUE)
    duckdb::duckdb_register(con, "tmp_out", dt)
    DBI::dbExecute(
      con,
      sprintf("COPY tmp_out TO '%s' (FORMAT parquet)", percorso)
    )
  } else {
    stop(
      "Né arrow né duckdb sono installati: impossibile scrivere Parquet.",
      call. = FALSE
    )
  }
  invisible(percorso)
}
# Gli indici secondari di data.table non vanno serializzati
for (dt_out in list(serie, controlli_somme, def_var, salti, conf13)) {
  setindex(dt_out, NULL)
}
scrivi_parquet(serie, file_parquet)
scrivi_parquet(controlli_somme, file.path(dir_out, "controlli_somme.parquet"))
scrivi_parquet(def_var, file.path(dir_out, "comparabilita_definizioni.parquet"))
scrivi_parquet(salti, file.path(dir_out, "comparabilita_salti.parquet"))
scrivi_parquet(conf13, file.path(dir_out, "confronto_tavola13.parquet"))

# Verifica di rilettura
if (requireNamespace("arrow", quietly = TRUE)) {
  rilettura <- arrow::read_parquet(file_parquet)
  stopifnot(nrow(rilettura) == nrow(serie))
}

cat("\n== Righe per tema e periodo ==\n")
print(dcast(
  serie[, .N, by = list(tema, periodo = format(periodo, "%Y-%m"))],
  tema ~ periodo,
  value.var = "N",
  fill = 0L
))
cat("\n== Righe per tema, layout e territorio ==\n")
print(serie[,
  list(
    righe = .N,
    valori_na = sum(is.na(valore)),
    periodi = uniqueN(periodo),
    territori = uniqueN(territorio)
  ),
  by = list(tema, layout)
][order(tema, layout)])
cat(sprintf(
  "\nScritte %d righe in %s (%s - %s).\n",
  nrow(serie),
  file_parquet,
  format(min(serie$periodo)),
  format(max(serie$periodo))
))

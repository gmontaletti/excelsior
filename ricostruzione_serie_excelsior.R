# Excelsior - Bollettini mensili Lombardia (LOM.xlsx)
# Download dei file disponibili, ricostruzione delle serie storiche e
# scrittura della Tavola 13 nella tabella PostgreSQL public.excelsior_tav13.
# Richiede accesso a excelsior.unioncamere.net e le credenziali PostgreSQL
# nelle variabili d'ambiente PG_* (o negli alias POSTGRES_*).
# EXCELSIOR_RAW_DIR indica la directory dei file scaricati (default data_raw).

library(data.table)
library(readxl)
library(DBI)
library(RPostgres)

base_url <- "https://excelsior.unioncamere.net/sites/default/files/BOLLETINI-XLS/%d/%02d/LOM.xlsx"
dir_raw <- Sys.getenv("EXCELSIOR_RAW_DIR", "data_raw")
dir.create(dir_raw, showWarnings = FALSE)

# Fino al mese corrente: i mesi non ancora pubblicati restituiscono 404
mesi <- seq(
  as.Date("2024-10-01"),
  as.Date(format(Sys.Date(), "%Y-%m-01")),
  by = "month"
)

scarica <- function(d) {
  y <- as.integer(format(d, "%Y"))
  m <- as.integer(format(d, "%m"))
  f <- file.path(dir_raw, sprintf("LOM_%d_%02d.xlsx", y, m))
  if (!file.exists(f)) {
    ok <- tryCatch(
      suppressWarnings(download.file(
        sprintf(base_url, y, m),
        f,
        mode = "wb",
        quiet = TRUE
      )) ==
        0,
      error = function(e) FALSE
    )
    if (!ok && file.exists(f)) file.remove(f)
  }
  file.exists(f)
}
disponibili <- data.table(
  mese = mesi,
  presente = vapply(mesi, scarica, logical(1))
)
print(disponibili)

# ---- A. Tavola 13 (foglio "Tav10"), solo versioni da agosto 2026 ----------
leggi_tav13 <- function(f) {
  x <- as.data.table(read_excel(
    f,
    sheet = "Tav10",
    col_names = FALSE,
    col_types = "text"
  ))
  setnames(x, c("var", paste0("v", seq_len(ncol(x) - 1))))
  num <- suppressWarnings(as.numeric(x$v1))
  hdr <- which(
    !is.na(num) &
      num > 45000 &
      num < 47000 &
      ((suppressWarnings(as.numeric(x$v2)) - num) %in% 28:31)
  )
  n_per <- 25
  out <- list()
  terr <- NA_character_
  sez <- "Totale"
  for (i in seq_len(nrow(x))) {
    v <- x$var[i]
    if (i %in% hdr) {
      terr <- gsub("\\s+", " ", trimws(v))
      sez <- "Totale"
      d0 <- as.Date(as.numeric(x$v1[i]), origin = "1899-12-30")
      per <- seq(d0, by = "month", length.out = n_per)
      next
    }
    if (is.na(terr) || is.na(v)) {
      next
    }
    v <- gsub("\\s+", " ", trimws(v))
    if (grepl("^Grandi gruppi", v)) {
      sez <- "Grandi gruppi professionali"
      next
    }
    if (v == "Settore") {
      sez <- "Settore"
      next
    }
    if (grepl("^Alcune caratteristiche", v)) {
      sez <- "Caratteristiche (%)"
      next
    }
    if (grepl("^(\\*|Il segno|Fonte|Lavoro in regione|Tavola)", v)) {
      next
    }
    val <- suppressWarnings(as.numeric(unlist(x[
      i,
      paste0("v", 1:n_per),
      with = FALSE
    ])))
    if (all(is.na(val))) {
      next
    }
    out[[length(out) + 1]] <- data.table(
      territorio = terr,
      sezione = sez,
      variabile = v,
      periodo = per,
      valore = val
    )
  }
  rbindlist(out)
}

# Versioni con Tavola 13: tutti i file scaricati da agosto 2026 in poi
vers <- sub(
  "^LOM_(\\d{4})_(\\d{2})\\.xlsx$",
  "\\1-\\2",
  list.files(dir_raw, pattern = "^LOM_\\d{4}_\\d{2}\\.xlsx$")
)
vers <- sort(vers[vers >= "2026-08"])
tav13 <- rbindlist(lapply(vers, function(v) {
  f <- file.path(dir_raw, sprintf("LOM_%s.xlsx", sub("-", "_", v)))
  leggi_tav13(f)[, versione := v]
}))
# La dicitura della provincia di Monza cambia tra le versioni
tav13[territorio == "Monza e Brianza", territorio := "Monza e della Brianza"]
cella <- c("territorio", "sezione", "variabile", "periodo")
# Controllo revisioni: ogni versione rispetto alla precedente che riporta la stessa cella
setorder(tav13, territorio, sezione, variabile, periodo, versione)
rev <- tav13[,
  list(
    versione,
    valore,
    versione_prec = shift(versione),
    valore_prec = shift(valore)
  ),
  by = cella
][!is.na(valore_prec) & !is.na(valore) & valore != valore_prec]
print(rev)
# Una riga per cella: si usa la versione piu' recente.
setorder(tav13, territorio, sezione, variabile, periodo, -versione)
serie13 <- unique(tav13, by = cella)

# ---- B. Bollettini mensili con layout precedente (aprile 2025 - luglio 2026) ----
# Tav1 contiene quattro blocchi (Totale, Industria, Industria in senso stretto,
# Servizi); ogni blocco ha il totale, tre aggregati, i gruppi 1-7 numerati e
# le professioni non qualificate (riga senza codice).
leggi_old_tav1 <- function(f) {
  x <- as.data.table(read_excel(
    f,
    sheet = "Tav1",
    col_names = FALSE,
    col_types = "text",
    .name_repair = "minimal"
  ))
  setnames(x, paste0("c", seq_len(ncol(x))))
  x[, c1 := gsub("\\s+", " ", trimws(c1))]
  x[, c2 := gsub("\\s+", " ", trimws(c2))]
  # Intestazione di blocco propagata alle righe successive
  c1 <- x$c1
  hdr <- rep(NA_character_, length(c1))
  hdr[which(c1 == "TOTALE")] <- "Totale"
  dc <- grepl("^di cui", c1)
  hdr[dc] <- tolower(sub("^di cui ", "", c1[dc]))
  hdr[dc] <- paste0(toupper(substr(hdr[dc], 1, 1)), substring(hdr[dc], 2))
  blocco <- cumsum(!is.na(hdr))
  x[, sezione := c(NA_character_, hdr[!is.na(hdr)])[blocco + 1L]]
  x[, val := suppressWarnings(as.numeric(c3))]
  x <- x[!is.na(sezione) & !is.na(val)]
  x[, `:=`(
    livello = fifelse(
      grepl("^[1-7]$", c1),
      "gruppo",
      fifelse(
        c1 == "Professioni non qualificate",
        "gruppo",
        fifelse(c1 == "TOTALE" | grepl("^di cui", c1), "totale", "aggregato")
      )
    ),
    variabile = fifelse(
      grepl("^[1-7]$", c1),
      c2,
      fifelse(c1 == "TOTALE" | grepl("^di cui", c1), "Entrate", c1)
    )
  )]
  # Allinea le diciture dei blocchi settoriali a quelle del blocco Totale
  x[,
    variabile := sub(
      "scientifiche e di elevata",
      "scientifiche e con elevata",
      variabile
    )
  ]
  x[,
    variabile := sub("addetti a macchinari", "operai di macchinari", variabile)
  ]
  x[,
    variabile := sub(
      "^Dirigenti, impiegati con elevata",
      "Dirigenti, professioni con elevata",
      variabile
    )
  ]
  x[, .(sezione, livello, variabile, valore = val)]
}
old_mesi <- mesi[mesi >= as.Date("2025-04-01") & mesi <= as.Date("2026-07-01")]
old <- rbindlist(lapply(old_mesi, function(d) {
  f <- file.path(dir_raw, sprintf("LOM_%s.xlsx", format(d, "%Y_%m")))
  if (file.exists(f)) leggi_old_tav1(f)[, periodo := d]
}))

# ---- C. Confronto prima pubblicazione vs Tavola 13 (Lombardia, entrate) ----
conf <- merge(
  old[
    sezione == "Totale" & variabile == "Entrate",
    .(periodo, prima_pub = valore)
  ],
  serie13[
    territorio == "Lombardia" & variabile == "Entrate",
    .(periodo, tav13 = valore)
  ],
  by = "periodo"
)
conf[, diff_pct := round(100 * (tav13 / prima_pub - 1), 2)]
print(conf)

# 1. Scrittura in PostgreSQL -----
# Solo la Tavola 13 viene salvata. La tabella si crea se assente e non viene
# mai eliminata: a ogni esecuzione si svuota con TRUNCATE e si ricarica nella
# stessa transazione, così permessi, indici e viste dipendenti restano
# invariati. Un errore annulla la transazione e lascia i dati precedenti.

# Valore di una variabile d'ambiente, con alias in ordine di priorità.
# Le virgolette esterne vengono rimosse: `docker --env-file` le passa
# letteralmente, mentre nei file .Renviron sono ammesse.
pg_env <- function(nomi, default = "") {
  for (n in nomi) {
    v <- trimws(Sys.getenv(n, ""))
    v <- sub("^([\"'])(.*)\\1$", "\\2", v)
    if (nzchar(v)) {
      return(v)
    }
  }
  default
}

# Connessione a PostgreSQL da PG_* con fallback sugli alias POSTGRES_*.
# I messaggi di errore riportano solo i nomi delle variabili mancanti, mai
# i valori, e in particolare mai la password.
pg_connetti <- function() {
  par <- list(
    host = pg_env(c("PG_HOST", "POSTGRES_HOST")),
    port = pg_env(c("PG_PORT", "POSTGRES_PORT"), "5432"),
    dbname = pg_env(c("PG_DBNAME", "POSTGRES_DB")),
    user = pg_env(c("PG_USER", "POSTGRES_USER"))
  )
  obbligatori <- list(
    host = "PG_HOST (o POSTGRES_HOST)",
    dbname = "PG_DBNAME (o POSTGRES_DB)",
    user = "PG_USER (o POSTGRES_USER)"
  )
  mancanti <- unlist(obbligatori[!nzchar(unlist(par[names(obbligatori)]))])
  if (length(mancanti) > 0L) {
    stop(
      "Connessione PostgreSQL non configurata. Variabili mancanti: ",
      paste(mancanti, collapse = ", "),
      ".",
      call. = FALSE
    )
  }
  porta <- suppressWarnings(as.integer(par$port))
  if (is.na(porta)) {
    stop("PG_PORT (o POSTGRES_PORT) non è un numero intero.", call. = FALSE)
  }
  par$port <- porta
  par$password <- pg_env(c("PG_PASSWORD", "POSTGRES_PASSWORD"))
  sslmode <- pg_env("PGSSLMODE")
  if (nzchar(sslmode)) {
    par$sslmode <- sslmode
  }
  con <- tryCatch(
    do.call(dbConnect, c(list(RPostgres::Postgres()), par)),
    error = function(e) {
      # Il messaggio di libpq non contiene la password; si riportano solo
      # host, porta e database per la diagnosi.
      stop(
        sprintf(
          "Connessione a PostgreSQL non riuscita (host %s, porta %d, database %s): %s",
          par$host,
          par$port,
          par$dbname,
          conditionMessage(e)
        ),
        call. = FALSE
      )
    }
  )
  con
}

# Sostituzione del contenuto di public.<tabella> in un'unica transazione.
# Il conteggio finale è verificato prima del COMMIT: se differisce dal
# numero di righe attese l'errore provoca il ROLLBACK.
pg_scrivi <- function(con, tabella, ddl, dati) {
  stopifnot(
    is.character(tabella),
    length(tabella) == 1L,
    grepl("^[a-z_][a-z0-9_]*$", tabella),
    is.data.frame(dati)
  )
  id <- Id(schema = "public", table = tabella)
  nome <- dbQuoteIdentifier(con, id)
  dbWithTransaction(con, {
    dbExecute(con, ddl)
    dbExecute(con, paste("TRUNCATE TABLE", nome))
    dbAppendTable(con, id, dati)
    n <- dbGetQuery(con, paste("SELECT count(*) AS n FROM", nome))$n
    if (as.numeric(n) != nrow(dati)) {
      stop(
        sprintf(
          "Conteggio di %s pari a %s, attese %d righe: transazione annullata.",
          tabella,
          format(n),
          nrow(dati)
        ),
        call. = FALSE
      )
    }
  })
  invisible(nrow(dati))
}

ddl_tav13 <- "
CREATE TABLE IF NOT EXISTS public.excelsior_tav13 (
  territorio text NOT NULL,
  sezione    text NOT NULL,
  variabile  text NOT NULL,
  periodo    date NOT NULL,
  valore     double precision,
  versione   text,
  PRIMARY KEY (territorio, sezione, variabile, periodo)
)"

colonne_tav13 <- c(
  "territorio",
  "sezione",
  "variabile",
  "periodo",
  "valore",
  "versione"
)
setcolorder(serie13, colonne_tav13)

# La connessione è chiusa anche in caso di errore (on.exit nella funzione
# anonima: a livello globale di Rscript on.exit non ha effetto).
n_scritte <- (function() {
  con <- pg_connetti()
  on.exit(dbDisconnect(con), add = TRUE)
  pg_scrivi(
    con,
    "excelsior_tav13",
    ddl_tav13,
    serie13[, colonne_tav13, with = FALSE]
  )
})()
message(sprintf(
  "Scritte %d righe in public.excelsior_tav13 (%s - %s).",
  n_scritte,
  format(min(serie13$periodo)),
  format(max(serie13$periodo))
))

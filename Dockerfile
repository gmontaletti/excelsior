# syntax=docker/dockerfile:1.7
#
# excelsior: job batch one-shot per i bollettini mensili Excelsior
# (Unioncamere) della Lombardia.
#
# Esegue ricostruzione_serie_excelsior.R: scarica i file LOM.xlsx mancanti,
# ricostruisce la serie della Tavola 13 e la scrive nella tabella PostgreSQL
# public.excelsior_tav13 (TRUNCATE + INSERT in transazione, nessun DROP).
# Le credenziali PostgreSQL arrivano a runtime da variabili d'ambiente
# (PG_* o POSTGRES_*), per esempio con --env-file.
#
#   docker build -t excelsior:dev .
#   docker run --rm --env-file excelsior.env \
#     -v "$PWD/data_raw:/data/raw" excelsior:dev

FROM rocker/r-ver:4.5.2

ENV DEBIAN_FRONTEND=noninteractive \
    LANG=C.UTF-8 \
    LC_ALL=C.UTF-8 \
    TZ=Europe/Rome

# Snapshot CRAN fissato: le versioni dei pacchetti non cambiano fra due build.
ENV RENV_CONFIG_REPOS_OVERRIDE=https://packagemanager.posit.co/cran/__linux__/noble/2026-01-15

# 1. Dipendenze di sistema -----
# libpq5 è la libreria client di PostgreSQL richiesta da RPostgres.
RUN apt-get update \
 && apt-get install -y --no-install-recommends \
      ca-certificates curl \
      libpq5 \
      locales tzdata \
 && rm -rf /var/lib/apt/lists/*

# 2. Pacchetti R -----
# Installati e caricati nello stesso layer: un pacchetto che si installa ma
# non si carica interrompe la build invece dell'esecuzione.
RUN Rscript -e 'pkgs <- c("data.table","readxl","DBI","RPostgres"); \
                options(repos = c(CRAN = Sys.getenv("RENV_CONFIG_REPOS_OVERRIDE")), \
                        Ncpus = parallel::detectCores()); \
                install.packages(pkgs); \
                invisible(lapply(pkgs, function(p) library(p, character.only = TRUE)))' \
 && rm -rf /tmp/Rtmp* /tmp/downloaded_packages /root/.cache

# 3. Utente non privilegiato -----
# uid/gid 1000, così la directory bind-montata resta scrivibile. /app è
# aperta in lettura a tutti gli uid perché contiene solo codice.
RUN groupadd --system --gid 1000 app \
 && useradd  --system --uid 1000 --gid app --home /app --create-home app \
 && chmod 0755 /app

# 4. Layout di runtime -----
# I file scaricati stanno in /data/raw, da montare come volume: i bollettini
# già presenti non vengono riscaricati.
ENV EXCELSIOR_RAW_DIR=/data/raw

RUN mkdir -p /data/raw \
 && chown -R app:app /data

# 5. Codice -----
WORKDIR /app
COPY --chown=app:app ricostruzione_serie_excelsior.R /app/ricostruzione_serie_excelsior.R

# 6. Metadati OCI -----
LABEL org.opencontainers.image.title="excelsior" \
      org.opencontainers.image.description="Bollettini mensili Excelsior Lombardia: download, ricostruzione della Tavola 13 e scrittura in PostgreSQL." \
      org.opencontainers.image.authors="Giampaolo Montaletti <giampaolo.montaletti@gmail.com>"

USER app

# ENTRYPOINT e CMD separati: `docker run IMMAGINE -e '<espressione>'` resta
# utilizzabile per la diagnostica senza sovrascrivere l'entrypoint.
ENTRYPOINT ["Rscript", "--no-save", "--no-restore"]
CMD ["/app/ricostruzione_serie_excelsior.R"]

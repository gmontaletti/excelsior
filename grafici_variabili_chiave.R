# grafici_variabili_chiave.R
# Grafici delle 5 variabili chiave della Tavola 13 Excelsior, per provincia.
# La quinta (quota turismo) deriva dall'analisi di ridondanza, vedi report_ridondanza_variabili.md.
# Palette Okabe-Ito (sicura per daltonismo); Lombardia = riferimento grigio tratteggiato.

# 1. pacchetti e parametri -----
library(data.table)
library(ggplot2)

dir_out <- "output/grafici"
dir.create(dir_out, recursive = TRUE, showWarnings = FALSE)

col_prov <- "#0072B2"   # blu Okabe-Ito
col_lomb <- "#D55E00"   # vermiglio Okabe-Ito (evidenziazione Lombardia nel riepilogo)
col_rif  <- "grey35"
fonte    <- "Fonte: Unioncamere-ANPAL, Sistema Informativo Excelsior, Tavola 13"
mesi_it  <- c("gen", "feb", "mar", "apr", "mag", "giu",
              "lug", "ago", "set", "ott", "nov", "dic")

# 2. dati -----
d <- fread("serie_tav13_lombardia_province.csv")
setDT(d)
d[, periodo := as.Date(periodo)]
# versione più recente per ogni cella
setorder(d, territorio, sezione, variabile, periodo, versione)
d <- d[, .SD[.N], by = .(territorio, sezione, variabile, periodo)]
# quota del turismo sulle entrate: Settore/Turismo diviso Entrate (Totale)
tur <- merge(
  d[sezione == "Settore" & variabile == "Turismo", list(territorio, periodo, tur = valore)],
  d[sezione == "Totale" & variabile == "Entrate", list(territorio, periodo, ent = valore)],
  by = c("territorio", "periodo")
)
stopifnot(nrow(tur) > 0, !anyNA(tur$tur))
d <- rbind(d, tur[, list(territorio, sezione = "Derivate", variabile = "Quota turismo",
                         periodo, valore = 100 * tur / ent, versione = NA_character_)],
           use.names = TRUE, fill = TRUE)

vars <- data.table(
  sezione   = c("Totale", "Totale", "Caratteristiche (%)", "Caratteristiche (%)", "Derivate"),
  variabile = c("Entrate", "% imprese assumenti",
                "Entrate di difficile reperimento", "Laureati+ITS", "Quota turismo"),
  titolo    = c("Assunzioni previste (entrate)",
                "Quota di imprese assumenti",
                "Entrate di difficile reperimento",
                "Entrate di laureati e diplomati ITS",
                "Entrate nel settore turismo"),
  unita     = c("numero di entrate previste", "% di imprese", "% sul totale delle entrate",
                "% sul totale delle entrate", "% sul totale delle entrate"),
  pct       = c(FALSE, TRUE, TRUE, TRUE, TRUE)
)
dd <- merge(d, vars, by = c("sezione", "variabile"))
dd[, titolo := factor(titolo, levels = vars$titolo)]
stopifnot(uniqueN(dd$variabile) == 5)

province <- sort(setdiff(unique(dd$territorio), "Lombardia"))

# 3. utilità -----
etichetta_mese <- function(x) paste(mesi_it[as.integer(format(x, "%m"))], format(x, "%y"))
mig <- function(x) format(x, big.mark = ".", decimal.mark = ",", scientific = FALSE, trim = TRUE)
perc <- function(x) paste0(format(x, decimal.mark = ",", trim = TRUE), "%")
periodi <- sort(unique(dd$periodo))
brk <- periodi[seq(1, length(periodi), by = 6)]
tema <- theme_minimal(base_size = 11) +
  theme(plot.title = element_text(face = "bold"),
        strip.text = element_text(face = "bold"),
        panel.grid.minor = element_blank(),
        axis.text.x = element_text(size = 8),
        legend.position = "bottom")

# 4. serie per provincia -----
grafico_serie <- function(i) {
  v <- vars[i]
  x <- dd[variabile == v$variabile & sezione == v$sezione]
  xp <- x[territorio != "Lombardia"]
  xp[, territorio := factor(territorio, levels = province)]
  p <- ggplot()
  if (v$pct) {
    # Lombardia replicata in ogni pannello come riferimento
    rif <- rbindlist(lapply(province, function(pr)
      x[territorio == "Lombardia"][, territorio := factor(pr, levels = province)]))
    rif[, serie := "Lombardia (riferimento)"]
    xp[, serie := "Provincia"]
    p <- p + geom_line(data = rif, aes(periodo, valore, colour = serie, linetype = serie),
                       linewidth = 0.7)
  } else xp[, serie := "Provincia"]
  p <- p +
    geom_line(data = xp, aes(periodo, valore, colour = serie, linetype = serie), linewidth = 0.9) +
    scale_colour_manual(NULL, values = c("Provincia" = col_prov, "Lombardia (riferimento)" = col_rif),
                        breaks = if (v$pct) c("Provincia", "Lombardia (riferimento)") else "Provincia") +
    scale_linetype_manual(NULL, values = c("Provincia" = "solid", "Lombardia (riferimento)" = "dashed"),
                          breaks = if (v$pct) c("Provincia", "Lombardia (riferimento)") else "Provincia") +
    scale_x_date(breaks = brk, labels = etichetta_mese, expand = expansion(mult = 0.03)) +
    facet_wrap(~territorio, ncol = 4, scales = if (v$pct) "fixed" else "free_y") +
    labs(title = paste0(v$titolo, ": andamento mensile per provincia"),
         subtitle = paste0("Lombardia, ", v$unita, ", agosto 2024 - ottobre 2026",
                           if (!v$pct) "; scala verticale libera in ogni pannello" else
                             "; linea grigia tratteggiata = totale Lombardia"),
         x = NULL, y = v$unita,
         caption = paste0(fonte, if (!v$pct) ".\nNota: valori da 100.000 in su arrotondati alle migliaia." else "")) +
    tema
  p <- p + if (v$pct) scale_y_continuous(labels = perc) else
    scale_y_continuous(labels = mig, limits = c(0, NA))
  p
}
nomi <- c("01_entrate", "02_imprese_assumenti", "03_difficile_reperimento", "04_laureati_its",
          "06_turismo")
for (i in seq_len(nrow(vars))) {
  ggsave(file.path(dir_out, paste0(nomi[i], "_per_provincia.png")), grafico_serie(i),
         width = 12, height = 8, dpi = 150, bg = "white")
}

# 5. riepilogo ultimi 12 mesi -----
ult <- tail(periodi, 12)
r <- dd[periodo %in% ult, .(media = mean(valore), n = .N), by = .(territorio, titolo, pct)]
r[, lomb := territorio == "Lombardia"]
r[, chiave := factor(paste(titolo, territorio, sep = "___"))]
r[, chiave := reorder(chiave, media)]
# ordine per pannello: riordino dei livelli in base al valore
setorder(r, titolo, media)
r[, chiave := factor(paste(titolo, territorio, sep = "___"), levels = paste(titolo, territorio, sep = "___"))]
r[, lab := fifelse(pct, perc(round(media, 1)), mig(round(media)))]
# Entrate: la Lombardia è la somma delle province e comprime la scala; esclusa dal pannello
r <- r[!(lomb & !pct)]
p5 <- ggplot(r, aes(media, chiave, colour = lomb, shape = lomb)) +
  geom_segment(aes(x = 0, xend = media, yend = chiave), linewidth = 0.4, colour = "grey70") +
  geom_point(size = 3) +
  geom_text(aes(label = lab), hjust = -0.3, size = 3, show.legend = FALSE, colour = "grey20") +
  scale_colour_manual(NULL, values = c("FALSE" = col_prov, "TRUE" = col_lomb),
                      labels = c("Provincia", "Lombardia")) +
  scale_shape_manual(NULL, values = c("FALSE" = 16, "TRUE" = 17),
                     labels = c("Provincia", "Lombardia")) +
  scale_y_discrete(labels = function(x) sub(".*___", "", x)) +
  scale_x_continuous(labels = function(x) format(x, big.mark = ".", decimal.mark = ",", trim = TRUE),
                     expand = expansion(mult = c(0, 0.18))) +
  facet_wrap(~titolo, scales = "free", ncol = 3) +
  labs(title = "Confronto tra province: media degli ultimi 12 mesi",
       subtitle = paste0("Media mensile da ", etichetta_mese(min(ult)), " a ", etichetta_mese(max(ult)),
                         "; Entrate in numero (media mensile, Lombardia esclusa), le altre variabili in %"),
       x = NULL, y = NULL,
       caption = fonte) +
  tema + theme(axis.text.x = element_text(size = 8))
ggsave(file.path(dir_out, "05_riepilogo_ultimi_12_mesi.png"), p5,
       width = 16, height = 9, dpi = 150, bg = "white")

# 6. controlli e sintesi -----
cat("\nCopertura per territorio (celle per variabile):\n")
print(dd[, .N, by = .(territorio, variabile)][, dcast(.SD, territorio ~ variabile, value.var = "N")])
cat("\nNA:", sum(is.na(dd$valore)), "\n")
cat("\nMedie ultimi 12 mesi:\n")
print(dcast(r[, .(territorio, titolo, media = round(media, 1))], territorio ~ titolo, value.var = "media"))
cat("\nEntrate: media primi 12 vs ultimi 12 mesi (somma province)\n")
e <- dd[variabile == "Entrate" & territorio != "Lombardia", .(tot = sum(valore)), by = periodo][order(periodo)]
print(e)

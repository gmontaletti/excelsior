# analisi_ridondanza_variabili.R
# Variabilità e correlazione tra le variabili della Tavola 13 Excelsior
# (Lombardia e 12 province, agosto 2024 - ottobre 2026), per individuare
# un sottoinsieme di variabili poco ridondanti.
# Output: output/ridondanza/ (PNG, RDS). Report: report_ridondanza_variabili.md

# 1. pacchetti e parametri -----
library(data.table)
library(ggplot2)
library(colorspace)
options(width = 200, datatable.print.nrows = 200)

dir_out <- "output/ridondanza"
dir.create(dir_out, recursive = TRUE, showWarnings = FALSE)
fonte <- "Fonte: Unioncamere-ANPAL, Sistema Informativo Excelsior, Tavola 13; elaborazione"
soglia_taglio <- 0.5 # altezza di taglio del dendrogramma (1 - |r|), cioè |r| medio >= 0,5
scelta_a_priori <- c(
  "Entrate (log)",
  "T. Imprese assumenti",
  "C. Difficile reperimento",
  "C. Laureati+ITS"
)

# etichette brevi: prefisso T = totale, C = caratteristiche, G = grandi gruppi, S = settore
etichette <- data.table(
  sezione = c(
    "Totale",
    "Totale",
    rep("Caratteristiche (%)", 5),
    rep("Grandi gruppi professionali", 8),
    rep("Settore", 6)
  ),
  variabile = c(
    "Entrate",
    "% imprese assumenti",
    "Entrate di difficile reperimento",
    "Entrate under 30",
    "Femminili",
    "Laureati+ITS",
    "Stranieri",
    "Conduttori di impianti e operai di macchinari fissi e mobili",
    "Dirigenti",
    "Impiegati",
    "Operai specializzati",
    "Professioni intellettuali, scientifiche e con elevata specializzazione",
    "Professioni non qualificate",
    "Professioni qualificate nelle attività commerciali e nei servizi",
    "Professioni tecniche",
    "Altri servizi",
    "Commercio",
    "Costruzioni",
    "Industria",
    "Settore primario",
    "Turismo"
  ),
  var = c(
    "Entrate (log)",
    "T. Imprese assumenti",
    "C. Difficile reperimento",
    "C. Under 30",
    "C. Femminili",
    "C. Laureati+ITS",
    "C. Stranieri",
    "G. Conduttori impianti",
    "G. Dirigenti",
    "G. Impiegati",
    "G. Operai specializzati",
    "G. Prof. intellettuali",
    "G. Prof. non qualificate",
    "G. Prof. commercio servizi",
    "G. Prof. tecniche",
    "S. Altri servizi",
    "S. Commercio",
    "S. Costruzioni",
    "S. Industria",
    "S. Primario",
    "S. Turismo"
  )
)

# 2. dati e controlli -----
d <- fread("serie_tav13_lombardia_province.csv")
setDT(d)
d[, periodo := as.Date(periodo)]
setorder(d, territorio, sezione, variabile, periodo, versione)
d <- d[, .SD[.N], by = .(territorio, sezione, variabile, periodo)] # versione più recente
stopifnot(nrow(etichette[!d, on = .(sezione, variabile)]) == 0)
d <- merge(d, etichette, by = c("sezione", "variabile"))

cat("Righe dopo deduplicazione:", nrow(d), "\n")
cat("Territori:", uniqueN(d$territorio), " mesi:", uniqueN(d$periodo), "\n")

# celle attese 13 x 27 per variabile: conteggio presenti e mancanti
griglia <- CJ(
  territorio = unique(d$territorio),
  periodo = unique(d$periodo),
  var = etichette$var
)
griglia <- d[griglia, on = .(territorio, periodo, var)]
mancanti <- griglia[,
  list(
    presenti = sum(!is.na(valore)),
    mancanti = sum(is.na(valore)),
    territori_con_mancanti = uniqueN(territorio[is.na(valore)])
  ),
  by = var
][mancanti > 0]
cat("\nCelle mancanti (righe assenti o NA):\n")
print(mancanti)

# controllo somme: gruppi e settori rispetto a Entrate
tot <- d[var == "Entrate (log)", list(territorio, periodo, entrate = valore)]
somme <- d[
  sezione %in% c("Grandi gruppi professionali", "Settore"),
  list(somma = sum(valore, na.rm = TRUE)),
  by = .(territorio, periodo, sezione)
]
somme <- tot[somme, on = .(territorio, periodo)]
somme[, rapporto := somma / entrate]
controllo_somme <- somme[,
  list(
    min = min(rapporto),
    mediana = median(rapporto),
    max = max(rapporto),
    quota_entro_1pc = mean(abs(rapporto - 1) <= 0.01)
  ),
  by = sezione
]
cat("\nRapporto somma componenti / Entrate:\n")
print(controllo_somme)

# controllo Lombardia = somma delle province (Entrate)
lomb <- tot[,
  list(
    lombardia = entrate[territorio == "Lombardia"],
    somma_prov = sum(entrate[territorio != "Lombardia"])
  ),
  by = periodo
]
lomb[, rapporto := somma_prov / lombardia]
cat(
  "\nSomma province / Lombardia (Entrate): min",
  round(min(lomb$rapporto), 4),
  "max",
  round(max(lomb$rapporto), 4),
  "\n"
)

# controllo scala delle caratteristiche (0-100)
cat("\nIntervallo delle caratteristiche (%):\n")
print(d[
  sezione %in% c("Caratteristiche (%)", "Totale") & var != "Entrate (log)",
  list(min = min(valore, na.rm = TRUE), max = max(valore, na.rm = TRUE)),
  by = var
])

# 3. trasformazioni -----
# Entrate in log; gruppi e settori in quota % su Entrate; caratteristiche e
# imprese assumenti già in %. Dirigenti esclusa (mancante in 6 province su 12
# e per lo più NA nelle altre).
d <- tot[d, on = .(territorio, periodo)]
d[,
  x := fcase(
    var == "Entrate (log)"                                   , log(valore)            ,
    sezione %in% c("Grandi gruppi professionali", "Settore") , 100 * valore / entrate ,
    default = valore
  )
]
d <- d[var != "G. Dirigenti" & !is.na(x)]
d[, mese := factor(month(periodo))]
ordine_var <- setdiff(etichette$var, "G. Dirigenti")
d[, var := factor(var, levels = ordine_var)]

prov <- d[territorio != "Lombardia"]

# 4. variabilità -----
# Scomposizione della varianza per variabile, sulle 12 province:
# x = territorio + periodo + residuo (interazione territorio x periodo).
# La componente periodo è poi divisa in mese di calendario (stagionale) e resto
# (andamento e variazioni non stagionali comuni a tutte le province).
scomponi <- function(dt) {
  sst <- sum((dt$x - mean(dt$x))^2)
  a <- anova(lm(x ~ factor(territorio) + factor(periodo), data = dt))
  ss_terr <- a["factor(territorio)", "Sum Sq"]
  ss_per <- a["factor(periodo)", "Sum Sq"]
  ss_res <- a["Residuals", "Sum Sq"]
  b <- anova(lm(x ~ factor(territorio) + mese + factor(periodo), data = dt))
  ss_mese <- b["mese", "Sum Sq"]
  list(
    n = nrow(dt),
    quota_territorio = ss_terr / sst,
    quota_periodo = ss_per / sst,
    di_cui_mese = ss_mese / sst,
    di_cui_altro_periodo = (ss_per - ss_mese) / sst,
    quota_residua = ss_res / sst
  )
}
variabilita <- prov[, scomponi(.SD), by = var]

# CV tra province delle medie di periodo (Entrate sui livelli, non sul log)
medie_prov <- prov[,
  list(media = mean(x), media_livello = mean(valore)),
  by = .(var, territorio)
]
cv <- medie_prov[,
  list(
    media_province = if (var[1] == "Entrate (log)") {
      mean(media_livello)
    } else {
      mean(media)
    },
    sd_province = if (var[1] == "Entrate (log)") {
      sd(media_livello)
    } else {
      sd(media)
    },
    min_province = if (var[1] == "Entrate (log)") {
      min(media_livello)
    } else {
      min(media)
    },
    max_province = if (var[1] == "Entrate (log)") {
      max(media_livello)
    } else {
      max(media)
    }
  ),
  by = var
]
cv[, cv_tra_province := sd_province / media_province]
# variabilità temporale entro territorio: sd media dei residui dalla media del territorio
sd_entro <- prov[, list(sd_entro = sd(x - mean(x))), by = .(var, territorio)][,
  list(sd_entro_media = mean(sd_entro)),
  by = var
]
lomb_media <- d[
  territorio == "Lombardia",
  list(lombardia = if (var[1] == "Entrate (log)") mean(valore) else mean(x)),
  by = var
]
variabilita <- Reduce(
  function(a, b) merge(a, b, by = "var"),
  list(variabilita, cv, sd_entro, lomb_media)
)
setorder(variabilita, var)
cat("\nVariabilità:\n")
print(variabilita, digits = 3)

# 5. correlazioni -----
# 5a. trasversale: medie di periodo delle 12 province
w_tr <- dcast(medie_prov, territorio ~ var, value.var = "media")
m_tr <- as.matrix(w_tr[, -1])
r_tr_p <- cor(m_tr, use = "pairwise.complete.obs", method = "pearson")
r_tr_s <- cor(m_tr, use = "pairwise.complete.obs", method = "spearman")

# 5b. temporale entro territorio: residui dalla media del territorio (pooled)
prov[, res := x - mean(x), by = .(var, territorio)]
# destagionalizzata: residui dalla media territorio x mese di calendario
# (equivale a togliere media del territorio ed effetto mese specifico del territorio)
prov[, res_dest := x - mean(x), by = .(var, territorio, mese)]
w_tm <- dcast(prov, territorio + periodo ~ var, value.var = "res")
w_td <- dcast(prov, territorio + periodo ~ var, value.var = "res_dest")
r_tm <- cor(as.matrix(w_tm[, -(1:2)]), use = "pairwise.complete.obs")
r_td <- cor(as.matrix(w_td[, -(1:2)]), use = "pairwise.complete.obs")

matrici <- list(
  trasversale_pearson = r_tr_p,
  trasversale_spearman = r_tr_s,
  temporale = r_tm,
  temporale_destagionalizzata = r_td
)

coppie <- function(r, nome) {
  idx <- which(upper.tri(r), arr.ind = TRUE)
  data.table(
    dimensione = nome,
    var1 = rownames(r)[idx[, 1]],
    var2 = colnames(r)[idx[, 2]],
    r = r[idx]
  )
}
tutte_coppie <- rbindlist(Map(coppie, matrici, names(matrici)))
# le coppie nella stessa sezione composizionale sono vincolate (somma 100)
tutte_coppie[,
  stessa_sezione := substr(var1, 1, 2) == substr(var2, 1, 2) &
    substr(var1, 1, 2) %in% c("G.", "S.")
]
setorder(tutte_coppie, dimensione, -r)
cat("\nCoppie con |r| più alto per dimensione:\n")
print(tutte_coppie[order(-abs(r)), head(.SD, 10), by = dimensione], digits = 2)

# 6. clustering e PCA -----
cluster_var <- function(r) {
  dd <- as.dist(1 - abs(r))
  h <- hclust(dd, method = "average")
  list(hclust = h, gruppi = cutree(h, h = soglia_taglio))
}
cl <- lapply(
  matrici[c("trasversale_pearson", "temporale", "temporale_destagionalizzata")],
  cluster_var
)
tab_cluster <- rbindlist(lapply(names(cl), function(n) {
  data.table(
    dimensione = n,
    var = names(cl[[n]]$gruppi),
    cluster = cl[[n]]$gruppi
  )
}))
# variabile rappresentativa candidata: massimo |r| medio con gli altri membri del cluster
tab_cluster[,
  r_medio_cluster := {
    r <- matrici[[dimensione[1]]]
    vapply(
      seq_len(.N),
      function(i) {
        altri <- setdiff(var[cluster == cluster[i]], var[i])
        if (length(altri) == 0) NA_real_ else mean(abs(r[var[i], altri]))
      },
      numeric(1)
    )
  },
  by = dimensione
]
setorder(tab_cluster, dimensione, cluster, -r_medio_cluster)
cat("\nCluster (taglio 1 - |r| =", soglia_taglio, "):\n")
print(tab_cluster, digits = 2)

pca_var <- function(m) {
  m <- m[, colSums(is.na(m)) == 0, drop = FALSE]
  p <- prcomp(m, center = TRUE, scale. = TRUE)
  list(pca = p, quota = p$sdev^2 / sum(p$sdev^2))
}
# PCA trasversale: Settore primario ha NA in alcune province ed è esclusa se incompleta
pca_tr <- pca_var(m_tr)
pca_td <- pca_var(as.matrix(na.omit(w_td[, -(1:2)])))
pca_tm <- pca_var(as.matrix(na.omit(w_tm[, -(1:2)])))
quote_pca <- data.table(
  componente = 1:6,
  trasversale = pca_tr$quota[1:6],
  temporale = pca_tm$quota[1:6],
  temporale_destag = pca_td$quota[1:6]
)
cat("\nQuota di varianza spiegata (PCA):\n")
print(quote_pca, digits = 3)
carichi <- function(p, k = 3) {
  l <- p$pca$rotation[, 1:k]
  rbindlist(lapply(1:k, function(j) {
    o <- order(-abs(l[, j]))[1:5]
    data.table(componente = j, var = rownames(l)[o], carico = l[o, j])
  }))
}
cat("\nCarichi principali, trasversale:\n")
print(carichi(pca_tr), digits = 2)
cat("\nCarichi principali, temporale destagionalizzata:\n")
print(carichi(pca_td), digits = 2)

# 7. copertura dei sottoinsiemi -----
# per ogni variabile: |r| massimo con le variabili del sottoinsieme e R2 della
# regressione sulle variabili del sottoinsieme (temporale, pooled) / R2 corretto
# (trasversale, n = 12)
copertura <- function(sel, nome_sel) {
  rbindlist(lapply(names(matrici)[c(1, 3, 4)], function(dim) {
    r <- matrici[[dim]]
    dati <- switch(
      dim,
      trasversale_pearson = as.data.table(m_tr),
      temporale = w_tm[, -(1:2)],
      temporale_destagionalizzata = w_td[, -(1:2)]
    )
    rbindlist(lapply(setdiff(colnames(r), sel), function(v) {
      f <- as.formula(paste0(
        "`",
        v,
        "` ~ ",
        paste0("`", sel, "`", collapse = " + ")
      ))
      s <- summary(lm(f, data = dati))
      data.table(
        sottoinsieme = nome_sel,
        dimensione = dim,
        var = v,
        max_abs_r = max(abs(r[v, sel])),
        r2 = if (dim == "trasversale_pearson") s$adj.r.squared else s$r.squared
      )
    }))
  }))
}

sottoinsiemi <- list(
  a_priori = scelta_a_priori,
  a_priori_piu_turismo = c(scelta_a_priori, "S. Turismo"),
  turismo_al_posto_imprese = c(
    setdiff(scelta_a_priori, "T. Imprese assumenti"),
    "S. Turismo"
  ),
  proposta_6 = c(scelta_a_priori, "S. Turismo", "C. Stranieri")
)
cop <- rbindlist(Map(copertura, sottoinsiemi, names(sottoinsiemi)))
sintesi_copertura <- cop[,
  list(
    r2_medio = mean(r2),
    max_abs_r_medio = mean(max_abs_r),
    n_scoperte = sum(max_abs_r < 0.5)
  ),
  by = .(sottoinsieme, dimensione)
]
cat(
  "\nCopertura dei sottoinsiemi (variabili non incluse; scoperta = max |r| < 0,5):\n"
)
print(
  dcast(
    sintesi_copertura,
    sottoinsieme ~ dimensione,
    value.var = c("r2_medio", "n_scoperte")
  ),
  digits = 2
)
cat("\nVariabili scoperte dalla scelta a priori (max |r| < 0,5):\n")
print(
  dcast(
    cop[sottoinsieme == "a_priori"],
    var ~ dimensione,
    value.var = "max_abs_r"
  ),
  digits = 2
)

# stabilità trasversale: correlazioni ricalcolate escludendo una provincia alla volta
loo <- rbindlist(lapply(w_tr$territorio, function(t) {
  r <- cor(as.matrix(w_tr[territorio != t, -1]), use = "pairwise.complete.obs")
  coppie(r, t)
}))
setnames(loo, "dimensione", "esclusa")
stabilita <- loo[,
  list(
    r_min = min(r),
    r_max = max(r),
    esclusa_r_min = esclusa[which.min(r)],
    esclusa_r_max = esclusa[which.max(r)]
  ),
  by = .(var1, var2)
]
stabilita <- tutte_coppie[
  dimensione == "trasversale_pearson",
  list(var1, var2, r)
][stabilita, on = .(var1, var2)]
stabilita[, cambio_segno := r_min < -0.3 & r_max > 0.3]
cat(
  "\nCoppie trasversali con r che passa da < -0,3 a > 0,3 escludendo una provincia:",
  sum(stabilita$cambio_segno),
  "su",
  nrow(stabilita),
  "\n"
)
cat(
  "Coppie con escursione (r_max - r_min) > 0,5:",
  stabilita[r_max - r_min > 0.5, .N],
  "; provincia più spesso responsabile:\n"
)
print(stabilita[r_max - r_min > 0.5, table(c(esclusa_r_min, esclusa_r_max))])
cat("\nStabilità delle coppie della scelta a priori e di Turismo:\n")
print(
  stabilita[
    var1 %in%
      sottoinsiemi$a_priori_piu_turismo &
      var2 %in% sottoinsiemi$a_priori_piu_turismo
  ],
  digits = 2
)

# 8. grafici -----
heatmap_cor <- function(r, ordine, titolo, sottotitolo, file) {
  dt <- as.data.table(as.table(r[ordine, ordine]))
  setnames(dt, c("v1", "v2", "r"))
  dt[, v1 := factor(v1, levels = ordine)]
  dt[, v2 := factor(v2, levels = rev(ordine))]
  dt[,
    testo := fifelse(v1 == v2, "", sub("^(-?)0\\.", "\\1.", sprintf("%.2f", r)))
  ]
  g <- ggplot(dt, aes(v1, v2, fill = r)) +
    geom_tile(colour = "white", linewidth = 0.3) +
    geom_text(
      aes(label = testo, colour = abs(r) > 0.6),
      size = 2.4,
      show.legend = FALSE
    ) +
    scale_colour_manual(values = c(`FALSE` = "grey15", `TRUE` = "white")) +
    scale_fill_continuous_diverging(
      "Blue-Red 3",
      limits = c(-1, 1),
      rev = TRUE,
      name = "r"
    ) +
    scale_x_discrete(position = "top") +
    labs(
      title = titolo,
      subtitle = sottotitolo,
      x = NULL,
      y = NULL,
      caption = fonte
    ) +
    theme_minimal(base_size = 10) +
    theme(
      axis.text.x = element_text(angle = 50, hjust = 0, vjust = 0),
      panel.grid = element_blank(),
      plot.title.position = "plot",
      plot.caption = element_text(colour = "grey40", size = 7)
    )
  ggsave(file, g, width = 10.5, height = 9.5, dpi = 150, bg = "white")
}

# margini più ampi per le etichette: dendrogramma orizzontale
dendro <- function(h, titolo, file) {
  png(file, width = 1400, height = 1000, res = 150)
  par(mar = c(4, 1, 3, 13), cex = 0.8)
  plot(
    as.dendrogram(h),
    horiz = TRUE,
    xlab = "1 - |r| (legame medio)",
    main = titolo,
    xlim = c(1, 0)
  )
  abline(v = soglia_taglio, lty = 2, col = "grey40")
  dev.off()
}

titoli <- list(
  trasversale_pearson = c(
    "Correlazione trasversale tra province (Pearson)",
    "Medie ago 2024 - ott 2026 delle 12 province (n = 12)"
  ),
  trasversale_spearman = c(
    "Correlazione trasversale tra province (Spearman)",
    "Medie ago 2024 - ott 2026 delle 12 province (n = 12)"
  ),
  temporale = c(
    "Correlazione temporale entro provincia",
    "Scarti dalla media della provincia, 12 province x 27 mesi (pooled)"
  ),
  temporale_destagionalizzata = c(
    "Correlazione temporale entro provincia, destagionalizzata",
    "Scarti dalla media provincia x mese di calendario, 12 province x 27 mesi (pooled)"
  )
)
ordini <- list(
  trasversale_pearson = cl$trasversale_pearson$hclust,
  trasversale_spearman = cl$trasversale_pearson$hclust,
  temporale = cl$temporale$hclust,
  temporale_destagionalizzata = cl$temporale_destagionalizzata$hclust
)
for (n in names(matrici)) {
  h <- ordini[[n]]
  heatmap_cor(
    matrici[[n]],
    h$labels[h$order],
    titoli[[n]][1],
    paste0(
      titoli[[n]][2],
      ".\nEntrate in log; gruppi e settori in quota % su Entrate.",
      " Ordine: clustering gerarchico su 1 - |r|"
    ),
    file.path(dir_out, paste0("heatmap_", n, ".png"))
  )
}
for (n in names(cl)) {
  dendro(
    cl[[n]]$hclust,
    paste("Dendrogramma delle variabili:", titoli[[n]][1]),
    file.path(dir_out, paste0("dendrogramma_", n, ".png"))
  )
}

# grafico della scomposizione della varianza
sc <- melt(
  variabilita[, list(
    var,
    territorio = quota_territorio,
    `mese di calendario` = di_cui_mese,
    `altro periodo comune` = di_cui_altro_periodo,
    residua = quota_residua
  )],
  id.vars = "var",
  variable.name = "componente",
  value.name = "quota"
)
sc[,
  var := factor(var, levels = rev(variabilita[order(quota_territorio), var]))
]
g <- ggplot(sc, aes(quota, var, fill = componente)) +
  geom_col(width = 0.75, position = position_stack(reverse = TRUE)) +
  scale_fill_manual(
    values = c("#0072B2", "#E69F00", "#F0E442", "grey70"),
    name = NULL
  ) +
  scale_x_continuous(
    labels = function(z) paste0(round(100 * z), "%"),
    expand = expansion(mult = c(0, 0.02))
  ) +
  labs(
    title = "Scomposizione della varianza per variabile, 12 province",
    subtitle = "Modello: territorio + periodo; periodo diviso in mese di calendario e resto. Residuo = interazione",
    x = "Quota della devianza totale",
    y = NULL,
    caption = fonte
  ) +
  theme_minimal(base_size = 10) +
  theme(
    legend.position = "top",
    plot.title.position = "plot",
    plot.caption = element_text(colour = "grey40", size = 7)
  )
ggsave(
  file.path(dir_out, "scomposizione_varianza.png"),
  g,
  width = 9,
  height = 6.5,
  dpi = 150,
  bg = "white"
)

# 9. salvataggio -----
risultati <- list(
  dati_trasformati = d,
  controllo_somme = controllo_somme,
  controllo_lombardia = lomb,
  mancanti = mancanti,
  variabilita = variabilita,
  matrici = matrici,
  coppie = tutte_coppie,
  cluster = cl,
  tab_cluster = tab_cluster,
  pca = list(
    trasversale = pca_tr,
    temporale = pca_tm,
    temporale_destag = pca_td
  ),
  quote_pca = quote_pca,
  copertura = cop,
  sintesi_copertura = sintesi_copertura,
  stabilita_trasversale = stabilita
)
saveRDS(risultati, file.path(dir_out, "risultati_ridondanza.rds"))

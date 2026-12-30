# 06_validation.R — data validation report: revision/DATA_VALIDATION.md

suppressPackageStartupMessages(library(data.table))
source("code/R/lib_clerk.R")
p  <- fread("data/clean/panel_state.csv")
hd <- fread("data/clean/house_district.csv")
v22 <- fread("data/clean/validation_clerk2022_vs_medsl.csv")
out <- c("# Validación de datos", "",
         sprintf("Generado por `code/R/06_validation.R` el %s.", format(Sys.Date(), "%d/%m/%Y")), "")

# 1. Districts per year
nd <- hd[, .N, by = year]
out <- c(out, "## 1. Distritos por año", "",
         sprintf("Todos los años de 1976 a 2024 tienen %s distritos: %s.",
                 paste(unique(nd$N), collapse = "/"), if (all(nd$N == 435)) "correcto" else "REVISAR"), "")

# 2. National totals against the Clerk
nat <- hd[, .(D = sum(D), R = sum(R)), by = year][order(year)]
out <- c(out, "## 2. Totales nacionales frente al Clerk", "",
         "| Año | Fuente del panel | R panel | D panel | R Clerk | D Clerk | Resultado |", "|---|---|---|---|---|---|---|",
         sprintf("| 2024 | Clerk 2024 | %s | %s | 74,390,864 | 70,571,330 | %s |",
                 format(nat[year == 2024, R], big.mark = ","), format(nat[year == 2024, D], big.mark = ","),
                 if (nat[year == 2024, R] == 74390864 && nat[year == 2024, D] == 70571330) "idénticos" else "DIFERENTES"),
         "", sprintf("Clerk 2022 frente a MEDSL 2022, distrito a distrito: %d distritos, %d con una diferencia en el reparto D/R mayor de 0,01 pp (Maine CD-2, error de MEDSL corregido en el panel).",
                     nrow(v22), sum(v22$gap > 1e-4)), "",
         "Para 1976–2020 no hay una segunda fuente descargable en este entorno (Dataverse devuelve 429). Voto nacional de los dos partidos según MEDSL:", "",
         "| Año | Votos D | Votos R | Cuota D |", "|---|---|---|---|",
         nat[, sprintf("| %d | %s | %s | %.3f |", year, format(D, big.mark = ","), format(R, big.mark = ","), D / (D + R))], "")

# 3. Coverage of every panel variable
cov <- p[, lapply(.SD, function(x) sum(!is.na(x))), .SDcols = setdiff(names(p), c("state_po", "year", "sample"))]
cov <- melt(cov, measure.vars = names(cov), variable.name = "var", value.name = "n")
cov[, `:=`(min_year = sapply(var, function(v) min(p$year[!is.na(p[[v]])])),
           max_year = sapply(var, function(v) max(p$year[!is.na(p[[v]])])))]
out <- c(out, "## 3. Cobertura del panel estatal", "",
         sprintf("panel_state.csv: %d filas (%d midterms, %d presidenciales).", nrow(p), p[sample == "midterm", .N], p[sample == "presidential", .N]), "",
         "| Variable | Obs. no vacías | Primer año | Último año |", "|---|---|---|---|",
         cov[, sprintf("| %s | %d | %d | %d |", var, n, min_year, max_year)], "")

# 4. Ten random state-years recomputed from the raw MEDSL file by a separate path
set.seed(20261230)
s <- p[year <= 2022][sample(.N, 10), .(state_po, year, dem_share_all)]
raw <- fread("data/raw/medsl_house_tidytuesday/house.csv")
chk <- s[, {
  r <- raw[state_po == .BY$state_po & year == .BY$year & stage == "GEN" & writein == FALSE]
  r <- r[special == FALSE | !any(special == FALSE & (is.na(runoff) | !runoff)), ]
  r <- r[is.na(runoff) | !runoff]
  d <- sum(r[grepl("^DEMOCRA", party) & !grepl("^DEMOCRACY", party), candidatevotes]); rr <- sum(r[party == "REPUBLICAN", candidatevotes])
  .(dem_share_raw = d / (d + rr), dem_share_panel = dem_share_all)
}, by = .(state_po, year)]
chk[, ok := abs(dem_share_raw - dem_share_panel) < 1e-9]
out <- c(out, "## 4. Diez estado-años recalculados desde el archivo crudo", "",
         "Cuota demócrata recalculada directamente sobre `data/raw/medsl_house_tidytuesday/house.csv`, sin pasar por `01_house.R`.", "",
         "| Estado | Año | Crudo | Panel | Coincide |", "|---|---|---|---|---|",
         chk[, sprintf("| %s | %d | %.4f | %.4f | %s |", state_po, year, dem_share_raw, dem_share_panel, fifelse(ok, "sí", "NO"))], "")

writeLines(out, "revision/DATA_VALIDATION.md")
message("validation: ", sum(chk$ok), "/10 state-years match")

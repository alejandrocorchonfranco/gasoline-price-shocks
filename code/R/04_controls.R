# 04_controls.R — time-varying state economic controls.
# Inputs : data/raw/fred_laus/<ST>UR.csv   BLS LAUS unemployment rate, SA, monthly (via FRED)
#          data/raw/bea/SAINC.zip          BEA SAINC1 per capita personal income, annual
#          data/raw/fred/CPIAUCSL.csv      CPI-U for deflating income
#          data/raw/fred/CUUR0x00SA0.csv   regional CPI-U (Census regions), NSA
#          data/clean/state_exposure.csv   Census region of each state
# Output : data/clean/state_controls.csv  (state × election year)

suppressPackageStartupMessages(library(data.table))
source("code/R/lib_clerk.R")   # STATE_NAMES
YEARS <- seq(1976, 2026, 2)

# ── Unemployment: October of the election year (survey week before the vote) ─
un <- rbindlist(lapply(STATE_NAMES, function(s) {
  x <- fread(sprintf("data/raw/fred_laus/%sUR.csv", s)); setnames(x, c("date", "ur"))
  x[, `:=`(state_po = s, year = year(date), month = month(date))]
}))
un <- un[month == 10, .(state_po, year, unemp_oct = ur)]
setorder(un, state_po, year)
un[, `:=`(d_unemp_12m = unemp_oct - shift(unemp_oct, 1), d_unemp_48m = unemp_oct - shift(unemp_oct, 4)), by = state_po]

# ── Real per capita personal income growth ───────────────────────────────────
tmp <- tempfile(); dir.create(tmp)
unzip("data/raw/bea/SAINC.zip", files = "SAINC1__ALL_AREAS_1929_2025.csv", exdir = tmp)
inc <- suppressWarnings(fread(file.path(tmp, "SAINC1__ALL_AREAS_1929_2025.csv"), colClasses = "character"))
inc[, state_po := STATE_NAMES[toupper(trimws(gsub("\\*", "", GeoName)))]]
inc <- inc[!is.na(state_po) & LineCode == "3"]
inc <- melt(inc, id.vars = "state_po", measure.vars = patterns("^\\d{4}$"), variable.name = "year", value.name = "income_pc")
inc[, `:=`(year = as.integer(as.character(year)), income_pc = suppressWarnings(as.numeric(income_pc)))]
cpi <- fread("data/raw/fred/CPIAUCSL.csv"); setnames(cpi, c("date", "v"))
cpi <- cpi[, .(cpi = mean(v)), by = .(year = year(date))]
inc <- merge(inc, cpi, by = "year")
inc[, income_pc_real := income_pc / cpi]
setorder(inc, state_po, year)
inc[, `:=`(inc_growth = 100 * (income_pc_real / shift(income_pc_real) - 1),
           inc_growth_lag = 100 * (shift(income_pc_real) / shift(income_pc_real, 2) - 1)), by = state_po]

# ── Regional CPI inflation, all items (to separate gasoline from inflation) ───
reg <- rbindlist(lapply(c(Northeast = "CUUR0100SA0", Midwest = "CUUR0200SA0", South = "CUUR0300SA0", West = "CUUR0400SA0"),
                        function(id) { x <- fread(sprintf("data/raw/fred/%s.csv", id)); setnames(x, c("date", "v")); x }),
                 idcol = "census_region")
# Before 1987 the regional indexes are published every 2 or 3 months; September
# (1976–77) or October (1978–86) is always available, both from 1987.
reg <- reg[month(date) %in% c(9, 10) & !is.na(v)]
reg <- reg[, .(cpi_reg = mean(v)), by = .(census_region, year = year(date))]
setorder(reg, census_region, year)
reg[, infl_reg_12m := 100 * (cpi_reg / shift(cpi_reg) - 1), by = census_region]
ex <- fread("data/clean/state_exposure.csv", select = c("state_po", "census_region"))
reg <- merge(ex, reg, by = "census_region", allow.cartesian = TRUE)

ctrl <- Reduce(function(a, b) merge(a, b, by = c("state_po", "year"), all.x = TRUE), list(
  CJ(state_po = unname(STATE_NAMES), year = YEARS),
  un, inc[, .(state_po, year, income_pc_real, inc_growth, inc_growth_lag)],
  reg[, .(state_po, year, infl_reg_12m)]))
fwrite(ctrl, "data/clean/state_controls.csv")
message(sprintf("state_controls: %d rows; missing unemp %d, missing income growth %d (years %s)",
                nrow(ctrl), sum(is.na(ctrl$unemp_oct)), sum(is.na(ctrl$inc_growth)),
                paste(unique(ctrl[is.na(inc_growth), year]), collapse = ",")))

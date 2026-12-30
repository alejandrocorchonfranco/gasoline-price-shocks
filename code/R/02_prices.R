# 02_prices.R — gasoline prices, CPI and SPR.
# Inputs : data/raw/eia_weekly_gas/*.xls   EIA weekly retail regular gasoline, U.S. and PADD 1–5
#          data/raw/eia_spr/*.xls          EIA weekly SPR crude stocks (WCSSTUS1)
#          data/raw/fred/*.csv             BLS series via FRED: APU000074714, CPIAUCSL, CUUR0x00SA0
#          data/raw/eia_seds/Complete_SEDS.csv  EIA State Energy Data System
#          data/raw/fhwa/mf205_*.xlsx      FHWA state gasoline tax rates
# Outputs: data/clean/weekly_energy.csv, data/clean/gas_election.csv,
#          data/clean/gas_state_year.csv, data/clean/state_gas_tax.csv

suppressPackageStartupMessages({ library(data.table); library(readxl) })
source("code/R/lib_clerk.R")   # STATE_NAMES
dir.create("data/clean", showWarnings = FALSE)

ELECTION_DAY <- as.IDate(c(
  "1976-11-02", "1978-11-07", "1980-11-04", "1982-11-02", "1984-11-06", "1986-11-04",
  "1988-11-08", "1990-11-06", "1992-11-03", "1994-11-08", "1996-11-05", "1998-11-03",
  "2000-11-07", "2002-11-05", "2004-11-02", "2006-11-07", "2008-11-04", "2010-11-02",
  "2012-11-06", "2014-11-04", "2016-11-08", "2018-11-06", "2020-11-03", "2022-11-08",
  "2024-11-05", "2026-11-03"))
names(ELECTION_DAY) <- year(ELECTION_DAY)
BASE_YEAR <- 2024   # real prices in 2024 dollars (annual-average CPI-U)

# ── Weekly EIA series ────────────────────────────────────────────────────────
read_eia <- function(file, key) {
  # Row 2 holds the series keys, row 3 the descriptions, data start in row 4.
  x <- as.data.table(read_excel(file, sheet = "Data 1", skip = 1, col_types = "text"))
  stopifnot(key %in% names(x))
  x <- x[-1]
  out <- data.table(date = as.IDate(as.Date(as.numeric(x[[1]]), origin = "1899-12-30")),
                    value = as.numeric(x[[key]]))
  out[!is.na(value)]
}
nat <- read_eia("data/raw/eia_weekly_gas/PET_PRI_GND_DCUS_NUS_W.xls", "EMM_EPMR_PTE_NUS_DPG")
setnames(nat, "value", "gas_nat")
padd <- rbindlist(lapply(1:5, function(p) {
  d <- read_eia(sprintf("data/raw/eia_weekly_gas/PET_PRI_GND_DCUS_R%d0_W.xls", p),
                sprintf("EMM_EPMR_PTE_R%d0_DPG", p))
  d[, padd := p]
}))
spr <- read_eia("data/raw/eia_spr/PET_STOC_WSTK_DCU_NUS_W.xls", "WCSSTUS1")
setnames(spr, "value", "spr_kb")

# ── Monthly BLS series (via FRED) ────────────────────────────────────────────
read_fred <- function(id) {
  x <- fread(sprintf("data/raw/fred/%s.csv", id))
  setnames(x, c("date", "value"))
  x[, `:=`(date = as.IDate(date), value = suppressWarnings(as.numeric(value)))][!is.na(value)]
}
bls_gas <- read_fred("APU000074714")      # U.S. city average, unleaded regular, $/gal, monthly from 1976
cpi     <- read_fred("CPIAUCSL")          # CPI-U, seasonally adjusted, monthly
cpi_ann <- cpi[, .(cpi = mean(value)), by = .(year = year(date))]
defl    <- cpi_ann[year == BASE_YEAR, cpi] / cpi_ann[, setNames(cpi, year)]
cpi_reg <- rbindlist(lapply(c(Northeast = "CUUR0100SA0", Midwest = "CUUR0200SA0",
                              South = "CUUR0300SA0", West = "CUUR0400SA0"),
                            read_fred), idcol = "census_region")

# Overlap check between the EIA weekly and the BLS monthly price.
chk <- merge(nat[, .(gas_nat = mean(gas_nat)), by = .(y = year(date), m = month(date))],
             bls_gas[, .(y = year(date), m = month(date), bls = value)], by = c("y", "m"))
message(sprintf("EIA weekly vs BLS monthly, %d overlapping months: correlation %.4f, mean gap $%.3f",
                nrow(chk), cor(chk$gas_nat, chk$bls), mean(chk$gas_nat - chk$bls)))

# ── Pre-election windows ─────────────────────────────────────────────────────
# Decay weights: k = 1 is the most recent week; w_k ∝ exp(-1.5 (k-1)/(K-1)),
# so the most recent week weighs e^1.5 ≈ 4.5 times the oldest one.
decay_w <- function(K) { w <- exp(-1.5 * (seq_len(K) - 1) / (K - 1)); w / sum(w) }

weekly_windows <- function(dt, col, eday, min_weeks = 20) {
  w <- dt[date < eday][order(-date)]            # most recent first
  if (nrow(w) < min_weeks) return(NULL)
  p <- w[[col]]
  K <- min(26L, length(p))
  prior <- dt[date < eday - 365 & date >= eday - 365 - 28][[col]]
  list(g4 = mean(p[1:4]), g13 = mean(p[1:13]), g26 = mean(p[1:K]),
       gW = sum(p[1:K] * decay_w(K)), n_weeks = K,
       dyoy = if (length(prior)) mean(p[1:4]) - mean(prior) else NA_real_)
}
monthly_windows <- function(dt, eday) {
  ey <- year(eday)
  m <- dt[year(date) == ey & month(date) %in% 5:10]
  m1 <- dt[year(date) == ey - 1 & month(date) == 10]
  if (nrow(m) < 6) return(NULL)
  list(bls_6m = mean(m$value), bls_3m = mean(m[month(date) %in% 8:10]$value),
       bls_oct = m[month(date) == 10]$value,
       bls_dyoy = if (nrow(m1)) m[month(date) == 10]$value - m1$value else NA_real_)
}

rows <- list()
for (yr in names(ELECTION_DAY)) {
  ed <- ELECTION_DAY[[yr]]
  r <- list(year = as.integer(yr), election_day = ed)
  wn <- weekly_windows(nat, "gas_nat", ed)
  if (!is.null(wn)) r <- c(r, setNames(wn, paste0(names(wn), "_nat")))
  mb <- monthly_windows(bls_gas, ed)
  if (!is.null(mb)) r <- c(r, mb)
  for (p in 1:5) {
    wp <- weekly_windows(padd[padd == p], "value", ed)
    if (!is.null(wp)) r <- c(r, setNames(wp[c("g13", "g26", "gW", "n_weeks")], paste0(c("g13", "g26", "gW", "n_weeks"), "_padd", p)))
  }
  sw <- spr[date < ed][order(-date)]
  if (nrow(sw) > 13) r$spr_draw_13w_mb <- (sw$spr_kb[14] - sw$spr_kb[1]) / 1000
  rows[[yr]] <- r
}
gas <- rbindlist(rows, fill = TRUE)
gas <- gas[year <= year(Sys.Date())]
gas[, deflator := defl[as.character(year)]]
# Harmonised price used across the whole 1976–2024 period: BLS monthly May–Oct
# mean. The EIA weekly measures exist from 1990 (national) and 1992 (PADD).
real_cols <- grep("^(g4|g13|g26|gW|bls_6m|bls_3m|bls_oct)", names(gas), value = TRUE)
for (cc in real_cols) gas[, paste0(cc, "_real") := get(cc) * deflator]
fwrite(gas, "data/clean/gas_election.csv")

# ── Weekly file for the SPR analysis and Figure 1 ────────────────────────────
wk <- merge(nat, dcast(padd, date ~ paste0("gas_padd", padd), value.var = "value"), by = "date", all = TRUE)
wk <- merge(wk, spr, by = "date", all = TRUE)
fwrite(wk, "data/clean/weekly_energy.csv")

# ── SEDS: state-year price, consumption and expenditure ──────────────────────
seds <- fread("data/raw/eia_seds/Complete_SEDS.csv",
              select = c("MSN", "StateCode", "Year", "Data"))[MSN %in% c("MGTCB", "MGTCP", "MGTCD", "MGTCV", "MGACD", "TPOPP") & StateCode %in% STATE_NAMES]
seds <- dcast(seds, StateCode + Year ~ MSN, value.var = "Data")
setnames(seds, c("StateCode", "Year"), c("state_po", "year"))
seds[, mmbtu_per_gal := (MGTCB / MGTCP) / 42]               # billion Btu / thousand bbl = MMBtu/bbl
seds[, `:=`(gas_price_state = MGTCD * mmbtu_per_gal,          # $/gal, all sectors, incl. state taxes
            gal_pc = MGTCP * 42 / TPOPP,                       # thousand bbl*42 / thousand persons = gal per person
            gas_exp_pc = MGTCV * 1e6 / (TPOPP * 1e3))]          # $ per person
seds[, gas_price_state_real := gas_price_state * defl[as.character(year)]]
fwrite(seds[, .(state_po, year, gas_price_state, gas_price_state_real, gal_pc, gas_exp_pc,
                pop_thousands = TPOPP, MGTCP, MGTCV, MGTCD)], "data/clean/gas_state_year.csv")

# ── FHWA state gasoline tax rates (cents/gal) ────────────────────────────────
read_mf205 <- function(f) {
  x <- as.data.frame(suppressMessages(read_excel(f, col_names = FALSE)))
  hdr <- which(trimws(x[[1]]) == "STATE")[1]
  yrs <- suppressWarnings(as.integer(unlist(x[hdr, -1])))
  body <- x[(hdr + 1):nrow(x), ]
  body[[1]] <- toupper(trimws(gsub("\\(.*\\)", "", body[[1]])))
  body <- body[body[[1]] %in% names(STATE_NAMES), ]
  d <- rbindlist(lapply(seq_along(yrs), function(j) if (!is.na(yrs[j]))
    data.table(state_po = unname(STATE_NAMES[body[[1]]]), year = yrs[j],
               tax_cpg = suppressWarnings(as.numeric(body[[j + 1]])))))
  d[!is.na(tax_cpg)]
}
tax <- rbindlist(lapply(sort(Sys.glob("data/raw/fhwa/mf205_*.xlsx"), decreasing = TRUE), read_mf205))
tax <- unique(tax, by = c("state_po", "year"))        # newest edition first wins
fwrite(tax[order(state_po, year)], "data/clean/state_gas_tax.csv")

message(sprintf("gas_election: %d election years; SEDS: %d state-years (%d–%d); tax: %d state-years, years %s",
                nrow(gas), nrow(seds), min(seds$year), max(seds$year), nrow(tax),
                paste(range(tax$year), collapse = "–")))

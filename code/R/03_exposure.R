# 03_exposure.R — state exposure to gasoline prices (E1–E4) and fixed state covariates.
# Inputs : data/raw/census_acs/acsdt5y2021-*.dat  ACS 2017–2021 5-year, table-based summary file
#          data/raw/census_urbanrural/PctUrbanRural_State.xls  2010 Census urban/rural
#          data/raw/eia_seds/Complete_SEDS.csv     EIA SEDS
#          data/raw/bea/SAINC.zip                  BEA state personal income (SAINC1, SAINC5S)
#          data/clean/house_state.csv              1976 House vote (base-year partisanship)
# Output : data/clean/state_exposure.csv
#
# Base year 1976: the first election in the data, before every swing in the
# estimation samples (1980 onward). The ACS and 2010 Census measures are only
# available after the sample starts; E1 is therefore not predetermined, and
# E2/E3 (SEDS 1976) are the predetermined alternatives.

suppressPackageStartupMessages({ library(data.table); library(readxl) })
source("code/R/lib_clerk.R")   # STATE_NAMES
BASE <- 1976
fips <- unique(fread("data/raw/medsl_house_tidytuesday/house.csv",
                     select = c("state_po", "state_fips")))[state_po %in% STATE_NAMES]

# ── ACS 2017–2021 ────────────────────────────────────────────────────────────
acs <- function(tab) {
  x <- fread(sprintf("data/raw/census_acs/acsdt5y2021-%s.dat", tab), sep = "|")
  x <- x[grepl("^0400000US", GEO_ID)]
  x[, state_fips := as.integer(sub("0400000US", "", GEO_ID))]
  merge(fips, x, by = "state_fips")
}
b08301 <- acs("b08301"); b08013 <- acs("b08013"); b08201 <- acs("b08201")
b15003 <- acs("b15003"); b03002 <- acs("b03002")
commuters <- b08301[, .(state_po, commuters = B08301_E001 - B08301_E021,
                        car_alone = B08301_E003 / (B08301_E001 - B08301_E021))]
acsv <- Reduce(function(a, b) merge(a, b, by = "state_po"), list(
  commuters,
  b08013[, .(state_po, agg_minutes = B08013_E001)],
  # Vehicles per household; the top category "4 or more" is counted as 4.
  b08201[, .(state_po, vehicles_hh = (B08201_E003 + 2 * B08201_E004 + 3 * B08201_E005 + 4 * B08201_E006) / B08201_E001,
             no_vehicle = B08201_E002 / B08201_E001)],
  b15003[, .(state_po, college = (B15003_E022 + B15003_E023 + B15003_E024 + B15003_E025) / B15003_E001)],
  b03002[, .(state_po, nh_white = B03002_E003 / B03002_E001)]))
acsv[, commute_min := agg_minutes / commuters]

# ── 2010 Census rural share ──────────────────────────────────────────────────
ur <- as.data.table(read_excel("data/raw/census_urbanrural/PctUrbanRural_State.xls"))
ur <- ur[, .(state_fips = as.integer(STATE), rural = as.numeric(POPPCT_RURAL) / 100)]
ur <- merge(fips, ur, by = "state_fips")[, .(state_po, rural)]

# ── SEDS 1976: gasoline use, spending and crude production ───────────────────
seds <- fread("data/raw/eia_seds/Complete_SEDS.csv", select = c("MSN", "StateCode", "Year", "Data"))[
  Year == BASE & MSN %in% c("MGTCP", "MGTCV", "PAPRB", "TPOPP") & StateCode %in% STATE_NAMES]
seds <- dcast(seds, StateCode ~ MSN, value.var = "Data")
setnames(seds, "StateCode", "state_po")

# ── BEA 1976: personal income and oil and gas extraction earnings ────────────
tmp <- tempfile(); dir.create(tmp)
unzip("data/raw/bea/SAINC.zip", files = c("SAINC1__ALL_AREAS_1929_2025.csv", "SAINC5S__ALL_AREAS_1958_2001.csv"), exdir = tmp)
rd <- function(f) {
  x <- suppressWarnings(fread(file.path(tmp, f), colClasses = "character"))
  x[, state_po := STATE_NAMES[toupper(trimws(gsub("\\*", "", GeoName)))]][!is.na(state_po)]
}
inc <- rd("SAINC1__ALL_AREAS_1929_2025.csv")[LineCode %in% c("1", "3"), .(state_po, LineCode, v = as.numeric(get(as.character(BASE))))]
inc <- dcast(inc, state_po ~ LineCode, value.var = "v")
setnames(inc, c("1", "3"), c("pers_income_musd", "income_pc"))
ind <- rd("SAINC5S__ALL_AREAS_1958_2001.csv")[LineCode %in% c("10", "230"),
        .(state_po, LineCode, v = suppressWarnings(as.numeric(get(as.character(BASE)))))]
ind <- dcast(ind, state_po ~ LineCode, value.var = "v")
setnames(ind, c("10", "230"), c("pi_thousands", "oilgas_earn_thousands"))
# BEA suppresses small cells, (D). Suppressed oil and gas earnings are set to 0
# and flagged; they belong to states with negligible extraction.
ind[, oilgas_suppressed := as.integer(is.na(oilgas_earn_thousands))]
ind[is.na(oilgas_earn_thousands), oilgas_earn_thousands := 0]
ind[, oilgas_share := pmax(oilgas_earn_thousands, 0) / pi_thousands]

# ── Base-year partisanship: 1976 House Republican two-party share ────────────
part <- fread("data/clean/house_state.csv")[year == BASE, .(state_po, rep_share_1976 = 1 - dem_share_all)]

# ── Assemble ─────────────────────────────────────────────────────────────────
ex <- Reduce(function(a, b) merge(a, b, by = "state_po", all = TRUE),
             list(acsv[, .(state_po, car_alone, commute_min, vehicles_hh, no_vehicle, college, nh_white)],
                  ur, seds, inc, ind[, .(state_po, oilgas_share, oilgas_suppressed)], part))
stopifnot(nrow(ex) == 50, !anyNA(ex[, .(car_alone, commute_min, vehicles_hh, rural, MGTCP, MGTCV, pers_income_musd)]))
ex[, `:=`(gal_pc_1976 = MGTCP * 42 / TPOPP,                       # gallons per person
          gas_exp_share_1976 = MGTCV / pers_income_musd,           # gasoline spending / personal income
          crude_bbl_pc_1976 = (PAPRB / 5.8) / TPOPP)]              # PAPRB billion Btu; 5.8 MMBtu per barrel

z <- function(v) (v - mean(v)) / sd(v)
ex[, E1 := z(0.5 * z(car_alone) + 0.2 * z(commute_min) + 0.2 * z(rural) + 0.1 * z(vehicles_hh))]
ex[, E2 := z(gal_pc_1976)]
ex[, E3 := z(gas_exp_share_1976)]
pc <- prcomp(ex[, .(car_alone, commute_min, rural, vehicles_hh)], scale. = TRUE)
pc1 <- pc$x[, 1]; if (cor(pc1, ex$car_alone) < 0) pc1 <- -pc1
ex[, E4 := z(pc1)]

regions <- list(Northeast = c("CT", "ME", "MA", "NH", "RI", "VT", "NJ", "NY", "PA"),
                Midwest = c("IL", "IN", "MI", "OH", "WI", "IA", "KS", "MN", "MO", "NE", "ND", "SD"),
                South = c("DE", "FL", "GA", "MD", "NC", "SC", "VA", "WV", "AL", "KY", "MS", "TN", "AR", "LA", "OK", "TX"),
                West = c("AZ", "CO", "ID", "MT", "NV", "NM", "UT", "WY", "AK", "CA", "HI", "OR", "WA"))
ex[, census_region := names(regions)[sapply(state_po, function(s) which(sapply(regions, function(r) s %in% r)))]]
ex[, south := as.integer(census_region == "South")]
ex[, padd := c(CT=1,DE=1,FL=1,GA=1,MA=1,MD=1,ME=1,NC=1,NH=1,NJ=1,NY=1,PA=1,RI=1,SC=1,VA=1,VT=1,WV=1,
               IA=2,IL=2,IN=2,KS=2,KY=2,MI=2,MN=2,MO=2,ND=2,NE=2,OH=2,OK=2,SD=2,TN=2,WI=2,
               AL=3,AR=3,LA=3,MS=3,NM=3,TX=3, CO=4,ID=4,MT=4,UT=4,WY=4,
               AK=5,AZ=5,CA=5,HI=5,NV=5,OR=5,WA=5)[state_po]]

fwrite(ex[order(state_po)], "data/clean/state_exposure.csv")
message("PC1 loadings: ", paste(sprintf("%s=%.2f", rownames(pc$rotation), pc$rotation[, 1] * sign(cor(pc$x[, 1], ex$car_alone))), collapse = ", "),
        sprintf("; PC1 explains %.0f%% of variance", 100 * summary(pc)$importance[2, 1]))
print(round(cor(ex[, .(E1, E2, E3, E4, income_pc, rural, college, nh_white, oilgas_share, rep_share_1976)]), 2))

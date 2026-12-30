# 05_panel.R — estimation panels.
# Inputs : data/clean/{house_state,house_district,gas_election,gas_state_year,
#          state_gas_tax,state_exposure,state_controls}.csv
# Outputs: data/clean/panel_state.csv     state × election year (1980–2024)
#          data/clean/panel_district.csv  district × election year, within redistricting plan
#          output/corchon_gasoline_elections_data.xlsx

suppressPackageStartupMessages({ library(data.table); library(writexl) })

hs  <- fread("data/clean/house_state.csv")
gas <- fread("data/clean/gas_election.csv")
sy  <- fread("data/clean/gas_state_year.csv")
tax <- fread("data/clean/state_gas_tax.csv")
ex  <- fread("data/clean/state_exposure.csv")
ct  <- fread("data/clean/state_controls.csv")

# ── State panel ──────────────────────────────────────────────────────────────
p <- hs[, .(year, state_po, is_midterm, pres_is_dem, pres_switch, n_dist, n_cont,
            D_all, R_all, dem_share_all, dem_share_all_lag, swing_a,
            D_cont, R_cont, dem_share_cont, dem_share_cont_lag, swing_b)]
p <- p[!is.na(swing_a)]                                   # needs the t-4 election of the same type
p <- merge(p, ex, by = "state_po")
# National price measures (same for every state in a year).
natcols <- c("year", grep("_nat(_real)?$|^bls_|^spr_|^deflator$", names(gas), value = TRUE))
p <- merge(p, gas[, ..natcols], by = "year")
# PADD price of each state's region.
pl <- melt(gas[, c("year", grep("^g(13|26|W)_padd\\d(_real)?$", names(gas), value = TRUE)), with = FALSE], id.vars = "year")
pl[, `:=`(padd = as.integer(sub(".*_padd(\\d).*", "\\1", variable)),
          measure = paste0(sub("_padd\\d", "", variable), "_padd"))]
pl <- dcast(pl, year + padd ~ measure, value.var = "value")
p <- merge(p, pl, by = c("year", "padd"), all.x = TRUE)
# State annual price (SEDS, includes state taxes) in the election year and 4 years earlier.
sy4 <- copy(sy)[, year := year + 4L]
p <- merge(p, sy[, .(state_po, year, gas_state = gas_price_state, gas_state_real = gas_price_state_real, gal_pc)],
           by = c("state_po", "year"), all.x = TRUE)
p <- merge(p, sy4[, .(state_po, year, gas_state_real_lag4 = gas_price_state_real)], by = c("state_po", "year"), all.x = TRUE)
p <- merge(p, tax[, .(state_po, year, tax_cpg)], by = c("state_po", "year"), all.x = TRUE)
p <- merge(p, ct, by = c("state_po", "year"), all.x = TRUE)
p[, sample := fifelse(is_midterm == 1, "midterm", "presidential")]
setorder(p, sample, state_po, year)
fwrite(p, "data/clean/panel_state.csv")

# ── District panel (version c) ───────────────────────────────────────────────
# Districts are comparable by number only within a redistricting plan, so a
# district swing is formed only when t and t-4 belong to the same plan and the
# race is contested by both parties in both years. Mid-decade redistricting
# (e.g. TX 2004, GA 2006, PA 2018, NC 2016–2020) is not tracked by `plan`; the
# district panel is a robustness check, not the main specification.
d <- fread("data/clean/house_district.csv")
setorder(d, state_po, district, is_midterm, year)
d[, `:=`(dem_share_lag = shift(dem_share), contested_lag = shift(contested), plan_lag = shift(plan), year_lag = shift(year)),
  by = .(state_po, district, is_midterm)]
d <- d[year - year_lag == 4 & plan == plan_lag & contested == 1 & contested_lag == 1]
d[, swing_c := fifelse(pres_is_dem == 1, 1, -1) * (dem_share - dem_share_lag)]
d <- merge(d, p[, .(state_po, year, E1, E2, E3, E4, padd, census_region, gW_nat, bls_6m_real, gW_padd,
                    unemp_oct, inc_growth)], by = c("state_po", "year"))
fwrite(d, "data/clean/panel_district.csv")

# ── Excel bundle ─────────────────────────────────────────────────────────────
dir.create("output", showWarnings = FALSE)
write_xlsx(list(panel_state = p, panel_district = d, exposure = ex,
                gas_election = gas, house_state = hs), "output/corchon_gasoline_elections_data.xlsx")
message(sprintf("panel_state: %d rows (%d midterm, %d presidential), years %s; panel_district: %d rows",
                nrow(p), p[sample == "midterm", .N], p[sample == "presidential", .N],
                paste(range(p$year), collapse = "–"), nrow(d)))

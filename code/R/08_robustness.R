# 08_robustness.R — pre-registered robustness (ANALYSIS_PLAN.md §4) for M1 and M3.
# Output: output/estimates/robustness.csv  (one row per sample × model × check: key coefficient)

suppressPackageStartupMessages({ library(data.table); library(fixest) })
P <- fread("data/clean/panel_state.csv")
gasyr <- unique(P[, .(year, bls_6m_real)]); gasyr4 <- copy(gasyr)[, year := year + 4L]
P <- merge(P, gasyr4[, .(year, bls_6m_real_lag4 = bls_6m_real)], by = "year", all.x = TRUE)
P[, `:=`(dlnP = log(gas_state_real) - log(gas_state_real_lag4), s_t = fifelse(pres_is_dem == 1, 1, -1),
         votes = D_all + R_all, dgas_nat = bls_6m_real - bls_6m_real_lag4)]
P[, dlnP_up := pmax(dlnP, 0)][, dlnP_dn := pmin(dlnP, 0)]
P[, `:=`(dgas_up = pmax(dgas_nat, 0), dgas_dn = pmin(dgas_nat, 0))]
P[, producer := as.integer(crude_bbl_pc_1976 > 5 | oilgas_share > quantile(oilgas_share, 0.9)), by = sample]
center <- function(x) x - mean(x, na.rm = TRUE)
for (v in c("bls_6m_real", "bls_3m_real", "bls_oct_real", "bls_dyoy", "g4_nat_real", "g13_nat_real", "g26_nat_real", "gW_nat_real"))
  P[, paste0("c_", v) := center(get(v)), by = sample]
X  <- "d_unemp_12m + inc_growth + infl_reg_12m"
cov <- c("car_alone", "rural", "college", "nh_white", "income_pc", "oilgas_share", "rep_share_1976", "south")

rows <- list()
run <- function(s, model, check, fml, data, key, ...) {
  fit <- tryCatch(feols(as.formula(fml), data, cluster = ~state_po, ...), error = function(e) NULL)
  if (is.null(fit)) return(invisible())
  ct <- coeftable(fit)
  for (k in intersect(key, rownames(ct)))
    rows[[length(rows) + 1]] <<- data.table(sample = s, model = model, check = check, term = k,
      est = ct[k, 1], se = ct[k, 2], p = ct[k, 4], n = nobs(fit), n_years = uniqueN(data$year[obs(fit)]))
}
for (s in c("midterm", "presidential")) {
  d <- P[sample == s & year <= 2024]
  spec <- list(M1 = list(rhs = "c_bls_6m_real:E3", key = "c_bls_6m_real:E3"),
               M3 = list(rhs = "dlnP", key = "dlnP"))
  for (m in names(spec)) {
    r <- spec[[m]]$rhs; k <- spec[[m]]$key
    f <- function(rhs = r, x = X, fe = "state_po + year", dv = "swing_a") sprintf("%s ~ %s + %s | %s", dv, rhs, x, fe)
    run(s, m, "baseline", f(), d, k)
    for (cv in cov) run(s, m, paste0("year x ", cv), f(fe = sprintf("state_po + year[%s] + year", cv)), d, k)
    run(s, m, "year x all covariates", f(fe = paste0("state_po + year + ", paste0("year[", cov, "]", collapse = " + "))), d, k)
    run(s, m, "region x year FE", f(fe = "state_po + census_region^year"), d, k)
    run(s, m, "state linear trends", f(fe = "state_po[year] + state_po + year"), d, k)
    run(s, m, "DV (b) contested", f(dv = "swing_b"), d, k)
    run(s, m, "exclude producers", f(), d[producer == 0], k)
    run(s, m, "E3 x president party", f(rhs = paste(r, "+ E3:s_t")), d, k)
    run(s, m, "weighted by votes", f(), d, k, weights = ~votes)
    run(s, m, "no controls", sprintf("swing_a ~ %s | state_po + year", r), d, k)
    for (y in sort(unique(d$year))) run(s, m, paste("drop", y), f(), d[year != y], k)
    if (m == "M1") {
      for (e in c("E1", "E2", "E4")) run(s, m, paste("exposure", e), f(rhs = paste0("c_bls_6m_real:", e)), d, paste0("c_bls_6m_real:", e))
      for (w in c("bls_3m_real", "bls_oct_real", "bls_dyoy", "g4_nat_real", "g13_nat_real", "g26_nat_real", "gW_nat_real"))
        run(s, m, paste("window", w), f(rhs = paste0("c_", w, ":E3")), d, paste0("c_", w, ":E3"))
      run(s, m, "asymmetry", f(rhs = "dgas_up:E3 + dgas_dn:E3"), d, c("dgas_up:E3", "E3:dgas_dn", "dgas_dn:E3"))
      if (s == "midterm")
        run(s, m, "include 2026 (no inc_growth)", f(x = "d_unemp_12m + infl_reg_12m"), P[sample == s], k)
    } else {
      run(s, m, "asymmetry", f(rhs = "dlnP_up + dlnP_dn"), d, c("dlnP_up", "dlnP_dn"))
      run(s, m, "M3 with state tax control", f(rhs = "dlnP + tax_cpg"), d, k)
    }
  }
  # Version (c): district panel, M3 only (state price change merged in).
  dd <- fread("data/clean/panel_district.csv")[year <= 2024]
  dd <- merge(dd[, !c("E1","E2","E3","E4","padd","census_region","gW_nat","bls_6m_real","gW_padd","unemp_oct","inc_growth")],
              d[, .(state_po, year, dlnP, E3, c_bls_6m_real, d_unemp_12m, inc_growth, infl_reg_12m)], by = c("state_po", "year"))
  run(s, "M1", "DV (c) district", sprintf("swing_c ~ c_bls_6m_real:E3 + %s | state_po + year", X), dd, "c_bls_6m_real:E3")
  run(s, "M3", "DV (c) district", sprintf("swing_c ~ dlnP + %s | state_po + year", X), dd, "dlnP")
}
R <- rbindlist(rows); fwrite(R, "output/estimates/robustness.csv")
print(R[!grepl("^drop", check), .(sample, model, check, term, est = signif(est, 3), se = signif(se, 3), p = round(p, 3), n)], nrows = 200)
print(R[grepl("^drop", check), .(min = min(est), max = max(est), max_p = max(p), min_p = min(p)), by = .(sample, model)])

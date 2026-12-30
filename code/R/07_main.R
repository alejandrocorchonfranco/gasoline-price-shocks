# 07_main.R — main specifications M1, M2, M3, M3b (ANALYSIS_PLAN.md §3).
# Output: output/estimates/main.rds (list of fixest models), output/estimates/main.csv

suppressPackageStartupMessages({ library(data.table); library(fixest) })
p <- fread("data/clean/panel_state.csv")
p <- p[year <= 2024]                                       # 2026 only as robustness
p[, gas := bls_6m_real - mean(bls_6m_real), by = sample]   # centred at sample mean, $/gal (2024 $)
p[, gas_padd := gW_real_padd - mean(gW_real_padd, na.rm = TRUE), by = sample]
p[, dlnP := log(gas_state_real) - log(gas_state_real_lag4)]
X <- "d_unemp_12m + inc_growth + infl_reg_12m"
f <- list(
  M1  = sprintf("swing_a ~ gas:E3 + %s | state_po + year", X),
  M2  = sprintf("swing_a ~ gas_padd:E3 + gas_padd + %s | state_po + year", X),
  M3  = sprintf("swing_a ~ dlnP + %s | state_po + year", X),
  M3b = sprintf("swing_a ~ dlnP + dlnP:E3 + %s | state_po + year", X))
res <- list(); tab <- list()
for (s in c("midterm", "presidential")) for (m in names(f)) {
  d <- p[sample == s]
  fit <- feols(as.formula(f[[m]]), d, cluster = ~state_po)
  res[[paste(s, m)]] <- fit
  ct <- as.data.table(coeftable(fit), keep.rownames = "term")
  ct[, `:=`(sample = s, model = m, n = nobs(fit), n_years = uniqueN(d[obs(fit), year]))]
  tab[[length(tab) + 1]] <- ct
}
tab <- rbindlist(tab); setnames(tab, c("term", "est", "se", "t", "p", "sample", "model", "n", "n_years"))
saveRDS(res, "output/estimates/main.rds"); fwrite(tab, "output/estimates/main.csv")
print(tab[!grepl("unemp|inc_|infl", term)], digits = 3)

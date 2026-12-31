# 09_inference.R — alternative inference, equality test and power (ANALYSIS_PLAN.md §6–8).
# Output: output/estimates/inference.csv, output/estimates/equality.csv

suppressPackageStartupMessages({ library(data.table); library(fixest); library(fwildclusterboot) })
setDTthreads(1); setFixest_nthreads(1); setFixest_notes(FALSE)   # one core per cell; cells run in parallel
P <- fread("data/clean/panel_state.csv")[year <= 2024]
P[, gas := bls_6m_real - mean(bls_6m_real), by = sample]
P[, `:=`(dlnP = log(gas_state_real) - log(gas_state_real_lag4), gasE3 = gas * E3)]
X <- "d_unemp_12m + inc_growth + infl_reg_12m"
B <- 9999
key <- c(M1 = "gasE3", M3 = "dlnP")
cells <- CJ(s = c("midterm", "presidential"), m = names(key), sorted = FALSE)
out <- parallel::mclapply(seq_len(nrow(cells)), mc.cores = min(4, parallel::detectCores()), mc.set.seed = FALSE, FUN = function(ci) {
  s <- cells$s[ci]; m <- cells$m[ci]
  set.seed(20261230 + ci); dqrng::dqset.seed(20261230 + ci)      # reproducible whatever the core count
  d <- P[sample == s]; k <- key[[m]]
  fml <- as.formula(sprintf("swing_a ~ %s + %s | state_po + year", k, X))
  fit <- feols(fml, d, cluster = ~state_po)
  b <- coef(fit)[[k]]; se_c <- se(fit)[[k]]; t0 <- tstat(fit)[[k]]
  se_2w <- se(summary(fit, cluster = ~state_po + year))[[k]]
  # boottest re-evaluates the call; fit the same model with dummy fixed effects for it.
  d[, `:=`(fs = factor(state_po), fy = factor(year))]
  fit_d <- lm(as.formula(sprintf("swing_a ~ %s + %s + fs + fy", k, X)), d)
  bt <- boottest(fit_d, param = k, clustid = "state_po", B = B, type = "webb")
  # Randomization inference.
  tperm <- numeric(B)
  for (i in seq_len(B)) {
    dp <- copy(d)
    if (m == "M1") {                         # permute the national price series across years
      yrs <- unique(dp[, .(year, gas)]); yrs[, gas_p := sample(gas)]
      dp <- merge(dp, yrs[, .(year, gas_p)], by = "year"); dp[, gasE3 := gas_p * E3]
    } else {                                 # permute state price changes across states within year
      dp[, dlnP := sample(dlnP), by = year]
    }
    tperm[i] <- tstat(feols(fml, dp, cluster = ~state_po, notes = FALSE))[[k]]
  }
  data.table(sample = s, model = m, term = k, est = b,
    se_state = se_c, p_state = pvalue(fit)[[k]],
    se_twoway = se_2w, p_twoway = 2 * pt(-abs(b / se_2w), df = uniqueN(d$year) - 1),
    p_wcb = bt$p_val, ci_wcb_lo = bt$conf_int[1], ci_wcb_hi = bt$conf_int[2],
    p_ri = mean(abs(tperm) >= abs(t0)), n = nobs(fit), n_years = uniqueN(d$year),
    mde_state = 2.80 * se_c, mde_wcb = 2.80 * (bt$conf_int[2] - bt$conf_int[1]) / (2 * 1.96),
    sd_within_year = d[, sd(get(k) - ave(get(k), year))])
})
stopifnot(all(vapply(out, is.data.table, TRUE)))
I <- rbindlist(out); fwrite(I, "output/estimates/inference.csv")

# Equality test: stacked model, everything interacted with election type.
P[, mid := as.integer(sample == "midterm")]
eq <- list()
for (m in names(key)) {
  k <- key[[m]]
  rhs <- paste(sprintf("i(mid, %s)", c(k, strsplit(X, " \\+ ")[[1]])), collapse = " + ")
  fit <- feols(as.formula(sprintf("swing_a ~ %s | state_po^mid + year", rhs)), P, cluster = ~state_po)
  nm <- names(coef(fit)); b1 <- grep(sprintf("mid::1:%s$", k), nm, value = TRUE); b0 <- grep(sprintf("mid::0:%s$", k), nm, value = TRUE)
  V <- vcov(fit); dlt <- coef(fit)[b1] - coef(fit)[b0]; vd <- V[b1, b1] + V[b0, b0] - 2 * V[b1, b0]
  Fst <- as.numeric(dlt^2 / vd)
  eq[[m]] <- data.table(model = m, beta_mid = coef(fit)[[b1]], beta_pres = coef(fit)[[b0]], diff = as.numeric(dlt),
                        se_diff = sqrt(as.numeric(vd)), F = Fst,
                        p = 2 * pt(-sqrt(Fst), df = 49))
}
E <- rbindlist(eq); fwrite(E, "output/estimates/equality.csv")
print(I, digits = 3); print(E, digits = 3)

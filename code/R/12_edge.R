# 12_edge.R — the test of the pocketbook account reported in the paper's main text.
# National association, exposure gradient, commuting time, state prices, and the
# gradient implied by the national association. The national, commuting-time, implied-gradient
# and swing-coding checks were added AFTER the analysis plan (ANALYSIS_PLAN.md §10).
# Outputs: output/estimates/edge.csv, output/tables/table2_tests.tex, output/macros_edge.tex,
#          Figures/Figure1.{pdf,png}, Figures/Figure2.{pdf,png}
suppressPackageStartupMessages({ library(data.table); library(fixest); library(fwildclusterboot); library(ggplot2) })
setFixest_notes(FALSE); set.seed(20261231); dqrng::dqset.seed(20261231)
P <- fread("data/clean/panel_state.csv")[year <= 2024]
P <- merge(P, fread("data/clean/house_state.csv")[, .(state_po, year, swing_old)], by = c("state_po", "year"))
z <- function(x) (x - mean(x)) / sd(x)
P[, `:=`(gas = bls_6m_real, dlnP = log(gas_state_real / gas_state_real_lag4), Cz = z(commute_min), y = 100 * swing_a)]
P[, `:=`(gE = gas * E3, gC = gas * Cz, rE = gW_real_padd * E3, r = gW_real_padd, dl10 = 10 * dlnP)]  # dl10: per 10 log points
P[, `:=`(st = paste(state_po, sample), mid = as.integer(sample == "midterm"))]
for (x in c("d_unemp_12m", "inc_growth", "infl_reg_12m")) { P[, paste0(x, "_m") := get(x) * mid]; P[, paste0(x, "_p") := get(x) * (1 - mid)] }
X <- "d_unemp_12m + inc_growth + infl_reg_12m"
Xp <- paste(paste0(rep(c("d_unemp_12m", "inc_growth", "infl_reg_12m"), 2), rep(c("_m", "_p"), each = 3)), collapse = " + ")

# 1. National association: swing in the president's party's national two-party House vote on the price.
h <- fread("data/clean/house_district.csv")[, .(v = sum(D) / sum(D + R)), by = year]
h[, l := v[match(year - 4, year)]]
N <- merge(unique(P[, .(sample, year, pres_is_dem, gas)]), h, by = "year")
N[, sw := 100 * (2 * pres_is_dem - 1) * (v - l)]
S <- c("midterm", "presidential", "pooled"); out <- list()
for (s in S) {
  d <- if (s == "pooled") N else N[sample == s]; m <- summary(lm(sw ~ gas, d))$coef
  b <- m[2, 1]; r <- replicate(9999, { g <- sample(d$gas); cov(g, d$sw) / var(g) })
  out[[length(out) + 1]] <- data.table(test = "national", sample = s, est = b, se = m[2, 2], p = m[2, 4],
    p_alt = mean(abs(r) >= abs(b)), lo = b - qt(.975, nrow(d) - 2) * m[2, 2], hi = b + qt(.975, nrow(d) - 2) * m[2, 2], n = nrow(d))
}
# 2. Cross-state tests (points of vote share; state clusters; wild cluster bootstrap p and CI).
tests <- list(exposure = c("gE", ""), commute = c("gC", ""), regional = c("rE", " + r"), state_price = c("dl10", ""))
for (t in names(tests)) for (s in S) {
  k <- tests[[t]][1]; d <- if (s == "pooled") copy(P) else P[sample == s]
  d <- d[!is.na(get(k))]; d[, `:=`(fs = factor(st), fy = factor(year))]
  rhs <- paste0(k, tests[[t]][2], " + ", if (s == "pooled") Xp else X)
  m <- feols(as.formula(sprintf("y ~ %s | fs + fy", rhs)), d, cluster = ~state_po)
  bt <- boottest(lm(as.formula(sprintf("y ~ %s + fs + fy", rhs)), d), param = k, clustid = "state_po", B = 9999, type = "webb")
  out[[length(out) + 1]] <- data.table(test = t, sample = s, est = coef(m)[[k]], se = se(m)[[k]], p = pvalue(m)[[k]],
    p_alt = bt$p_val, lo = bt$conf_int[1], hi = bt$conf_int[2], n = nobs(m))
}
O <- rbindlist(out)
# 3. Implied gradient: if each dollar moves votes in proportion to fuel's share of income, the slope per
#    s.d. of exposure equals the national slope times the coefficient of variation of that share.
ex <- unique(P[, .(state_po, gas_exp_share_1976)])$gas_exp_share_1976; cv <- sd(ex) / mean(ex)
imp <- O[test == "national", .(sample, implied = est * cv, se_implied = se * cv)]
O <- merge(O, imp, by = "sample"); O[test != "exposure", c("implied", "se_implied") := NA]
O[, p_implied := 2 * pt(-abs((est - implied) / se), 49)]                                     # national slope taken as known
O[, p_implied_unc := 2 * pt(-abs((est - implied) / sqrt(se^2 + se_implied^2)), n_nat - 2), env = list(n_nat = quote(c(midterm = 11, presidential = 12, pooled = 23)[sample]))]  # adds its sampling error
# 4. The coding of the swing: share of whichever party held the White House at each date.
for (s in S[1:2]) { m <- feols(as.formula(paste("100*swing_old ~ gE +", X, "| state_po + year")), P[sample == s], cluster = ~state_po)
  O <- rbind(O, data.table(sample = s, test = "old_coding", est = coef(m)[["gE"]], se = se(m)[["gE"]], p = pvalue(m)[["gE"]], n = nobs(m)), fill = TRUE) }
fwrite(O, "output/estimates/edge.csv"); print(O, digits = 3)

# Table
f <- function(x, k = 2) sub("^-", "$-$", formatC(x, format = "f", digits = k))
fp <- function(p) ifelse(p < .001, "$<$0.001", formatC(p, format = "f", digits = 3))
g <- function(t, s, v) O[test == t & sample == s][[v]]
lab <- c(national = "National price (descriptive)", exposure = "National price $\\times$ fuel spending share",
         commute = "National price $\\times$ commuting time", regional = "Regional price $\\times$ fuel spending share",
         state_price = "Relative rise in the state price (10\\%)")
rows <- unlist(lapply(names(lab), function(t) c(
  paste0(lab[[t]], " & ", paste(sapply(S, \(s) f(g(t, s, "est"))), collapse = " & "), " \\\\"),
  paste0(" & ", paste(sapply(S, \(s) sprintf("(%s)", f(g(t, s, "se")))), collapse = " & "), " \\\\"),
  paste0(" & ", paste(sapply(S, \(s) sprintf("[$p=%s$]", gsub("\\$", "", fp(g(t, s, "p_alt"))))), collapse = " & "), " \\\\"),
  paste0("\\quad $N$ & ", paste(sapply(S, \(s) g(t, s, "n")), collapse = " & "), if (t == "state_price") " \\\\" else " \\\\[4pt]"))))
writeLines(c("\\begin{tabular}{lccc}", "\\toprule", " & Midterm & Presidential & Pooled \\\\", "\\midrule", rows, "\\bottomrule", "\\end{tabular}"),
           "output/tables/table2_tests.tex")

# Macros
M <- list(); nm <- c(national = "Nat", exposure = "Exp", commute = "Com", regional = "Reg", state_price = "Sta", old_coding = "Old")
sn <- c(midterm = "Mid", presidential = "Pres", pooled = "All")
for (i in seq_len(nrow(O))) { o <- O[i]; a <- paste0(nm[[o$test]], sn[[o$sample]])
  M[[paste0("e", a)]] <- f(o$est); M[[paste0("s", a)]] <- f(o$se); M[[paste0("p", a)]] <- fp(o$p)
  if (!is.na(o$p_alt)) { M[[paste0("q", a)]] <- fp(o$p_alt); M[[paste0("l", a)]] <- f(o$lo); M[[paste0("h", a)]] <- f(o$hi) }
  if (!is.na(o$implied)) { M[[paste0("i", a)]] <- f(o$implied); M[[paste0("pi", a)]] <- fp(o$p_implied); M[[paste0("pu", a)]] <- fp(o$p_implied_unc) } }
M$cvShare <- f(cv); M$meanShare <- f(100 * mean(ex), 1); M$sdShare <- f(100 * sd(ex), 1)
M$corrShareIncome <- f(P[!duplicated(state_po), cor(E3, income_pc)]); M$corrShareCommute <- f(P[!duplicated(state_po), cor(E3, commute_min)])
M$rNatPres <- f(N[sample == "presidential", cor(sw, gas)]); M$rNatMid <- f(N[sample == "midterm", cor(sw, gas)])
d <- P[sample == "midterm"]; m <- feols(as.formula(paste("swing_a ~ dlnP +", X, "| state_po + year")), d[state_po != "HI"], cluster = ~state_po)
M$noHawaii <- f(10 * coef(m)[["dlnP"]]); M$pnoHawaii <- fp(pvalue(m)[["dlnP"]])
R <- fread("output/estimates/robustness.csv")[sample == "midterm" & model == "M3" & check == "region x year FE"]
M$regionSta <- f(10 * R$est); M$pregionSta <- fp(R$p)
stopifnot(!any(grepl("[0-9]", names(M))))
writeLines(c("% Generated by code/R/12_edge.R. Do not edit by hand.", sprintf("\\newcommand{\\%s}{%s}", names(M), unlist(M))), "output/macros_edge.tex")

# Figures
th <- theme_minimal(base_size = 10) + theme(panel.grid.minor = element_blank())
nice <- function(x) factor(x, c("midterm", "presidential"), c("Midterm elections", "Presidential elections"))
lb <- if (requireNamespace("ggrepel", quietly = TRUE)) ggrepel::geom_text_repel(aes(label = year), size = 2.7, colour = "grey25", seed = 1) else
  geom_text(aes(label = year), size = 2.7, vjust = -0.9, colour = "grey25")
xs <- scale_x_continuous(expand = expansion(mult = 0.08))
a <- ggplot(N[, s2 := nice(sample)], aes(gas, sw)) + geom_hline(yintercept = 0, linewidth = .3) +
  geom_smooth(method = "lm", formula = y ~ x, colour = "#2a6fb0", fill = "#2a6fb0", alpha = .15, linewidth = .5) +
  geom_point(colour = "#2a6fb0", size = 1.6) + lb + facet_wrap(~s2) + xs + th +
  labs(x = "Gasoline price, May to October (2024 dollars per gallon)", y = "Swing in the president's party's\nnational House vote (points)")
ys <- P[, { m <- lm(y ~ E3); .(slope = coef(m)[[2]], se = sqrt(vcov(m)[2, 2]), gas = gas[1]) }, by = .(sample, year)][, s2 := nice(sample)]
b <- ggplot(ys, aes(gas, slope)) + geom_hline(yintercept = 0, linewidth = .3) +
  geom_smooth(method = "lm", formula = y ~ x, se = FALSE, colour = "grey50", linewidth = .5, linetype = "dashed") +
  geom_linerange(aes(ymin = slope - 1.96 * se, ymax = slope + 1.96 * se), colour = "#2a6fb0", linewidth = .4, alpha = .6) +
  geom_point(colour = "#2a6fb0", size = 1.6) + lb + facet_wrap(~s2) + xs + th +
  labs(x = "Gasoline price, May to October (2024 dollars per gallon)", y = "Swing gradient in fuel spending\n(points per s.d.)")
for (i in 1:2) for (e in c("pdf", "png")) ggsave(sprintf("Figures/Figure%d.%s", i, e), list(a, b)[[i]], width = 7.5, height = 3.7, dpi = 300, device = if (e == "pdf") cairo_pdf else "png")

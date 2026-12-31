# 11_outputs.R — tables, macros and figures for the paper (LOOP_PROMPT §5 C3).
# Inputs : data/clean/*, output/estimates/{inference,equality,robustness,spec_curve}.csv
# Outputs: output/tables/*.tex, output/macros.tex, output/estimates/spr.csv,
#          Figures/Figure{1,2,3}.{pdf,png}

suppressPackageStartupMessages({
  library(data.table); library(fixest); library(modelsummary); options(modelsummary_factory_default = "dataframe"); library(ggplot2); library(patchwork)
  library(marginaleffects); library(sandwich); library(lmtest)
})
dir.create("output/tables", showWarnings = FALSE, recursive = TRUE)
P <- fread("data/clean/panel_state.csv")[year <= 2024]
P[, gas := bls_6m_real - mean(bls_6m_real), by = sample]
P[, gas_padd := gW_real_padd - mean(gW_real_padd, na.rm = TRUE), by = sample]
P[, dlnP := log(gas_state_real) - log(gas_state_real_lag4)]
X <- "d_unemp_12m + inc_growth + infl_reg_12m"
I  <- fread("output/estimates/inference.csv")
EQ <- fread("output/estimates/equality.csv")
R  <- fread("output/estimates/robustness.csv")
SC <- fread("output/estimates/spec_curve.csv")
f3 <- function(x) formatC(x, format = "f", digits = 3)
f2 <- function(x) formatC(x, format = "f", digits = 2)
f1 <- function(x) formatC(x, format = "f", digits = 1)
f4 <- function(x) formatC(x, format = "f", digits = 4)
fp <- function(p) ifelse(p < 0.001, "<0.001", f3(p))
neg <- function(s) gsub("^-", "$-$", s)
# Booktabs writer (tinytable 0.20 does not load under modelsummary 2.6 here).
write_booktabs <- function(df, file, align = NULL, header = NULL) {
  df <- as.data.frame(df, check.names = FALSE); nc <- ncol(df)
  if (is.null(align)) align <- paste0("l", strrep("c", nc - 1))
  esc <- function(x) gsub("–", "--", gsub("×", "$\\\\times$", gsub("(?<!\\\\)%", "\\\\%", x, perl = TRUE)))
  body <- apply(df, 1, function(r) paste0(paste(esc(r), collapse = " & "), " \\\\"))
  writeLines(c(sprintf("\\begin{tabular}{%s}", align), "\\toprule", header,
               paste0(paste(names(df), collapse = " & "), " \\\\"), "\\midrule", body, "\\bottomrule", "\\end{tabular}"), file)
}
M <- list()                                   # macros: name -> value (string)

# ── Main models ──────────────────────────────────────────────────────────────
fit <- function(fml, d) feols(as.formula(fml), d, cluster = ~state_po)
mods <- list()
for (s in c("midterm", "presidential")) {
  d <- P[sample == s]
  mods[[paste(s, "M1")]]  <- fit(sprintf("swing_a ~ gas:E3 + %s | state_po + year", X), d)
  mods[[paste(s, "M2")]]  <- fit(sprintf("swing_a ~ gas_padd + gas_padd:E3 + %s | state_po + year", X), d)
  mods[[paste(s, "M3")]]  <- fit(sprintf("swing_a ~ dlnP + %s | state_po + year", X), d)
  mods[[paste(s, "M3b")]] <- fit(sprintf("swing_a ~ dlnP + dlnP:E3 + %s | state_po + year", X), d)
}
names(mods) <- c("(1)", "(2)", "(3)", "(4)", "(5)", "(6)", "(7)", "(8)")
cm <- c("gas:E3" = "Gas$_t \\times E_s$", "gas_padd" = "Gas$_{r,t}$ (PADD)", "gas_padd:E3" = "Gas$_{r,t} \\times E_s$",
        "dlnP" = "$\\Delta \\ln P_{s,t}$ (state price)", "dlnP:E3" = "$\\Delta \\ln P_{s,t} \\times E_s$",
        "d_unemp_12m" = "$\\Delta$ unemployment (12 months)", "inc_growth" = "Real income growth",
        "infl_reg_12m" = "Regional inflation")
gi <- data.frame(raw = c("nobs", "r2.within"), clean = c("Observations", "$R^2$ (within)"), fmt = c(0, 3))
ri <- function(m) { x <- I[model == m]; x }
add <- data.frame(
  term = c("Wild bootstrap $p$", "Randomization $p$", "Election cycles", "State and year FE"),
  `(1)` = c(fp(I[sample == "midterm" & model == "M1", p_wcb]), fp(I[sample == "midterm" & model == "M1", p_ri]), "11", "Yes"),
  `(2)` = c("", "", "8", "Yes"),
  `(3)` = c(fp(I[sample == "midterm" & model == "M3", p_wcb]), fp(I[sample == "midterm" & model == "M3", p_ri]), "11", "Yes"),
  `(4)` = c("", "", "11", "Yes"),
  `(5)` = c(fp(I[sample == "presidential" & model == "M1", p_wcb]), fp(I[sample == "presidential" & model == "M1", p_ri]), "12", "Yes"),
  `(6)` = c("", "", "9", "Yes"),
  `(7)` = c(fp(I[sample == "presidential" & model == "M3", p_wcb]), fp(I[sample == "presidential" & model == "M3", p_ri]), "12", "Yes"),
  `(8)` = c("", "", "12", "Yes"), check.names = FALSE)
tab2 <- modelsummary(mods, coef_map = cm, gof_map = gi, add_rows = add, stars = c("*" = .1, "**" = .05, "***" = .01),
                     fmt = 4, escape = FALSE, output = "dataframe")
tab2 <- as.data.table(tab2)[, !c("part", "statistic")]; setnames(tab2, "term", " ")
tab2[duplicated(` `), ` ` := ""]
for (j in names(tab2)[-1]) set(tab2, j = j, value = neg(tab2[[j]]))
write_booktabs(tab2, "output/tables/table2_main.tex",
  header = c(" & \\multicolumn{4}{c}{Midterm elections, 1982--2022} & \\multicolumn{4}{c}{Presidential elections, 1980--2024} \\\\",
             "\\cmidrule(lr){2-5}\\cmidrule(lr){6-9}",
             " & M1 & M2 & M3 & M3b & M1 & M2 & M3 & M3b \\\\"))

# ── Table 1: descriptives ────────────────────────────────────────────────────
ds <- function(x, lab, n = NULL) {
  x <- x[!is.na(x)]
  data.table(Variable = lab, N = length(x), Mean = f3(mean(x)), SD = f3(sd(x)), Min = f3(min(x)), Median = f3(median(x)), Max = f3(max(x)))
}
ex <- unique(P[, .(state_po, E1, E2, E3, car_alone, gas_exp_share_1976, gal_pc_1976)])
pm <- P[sample == "midterm"]; pp <- P[sample == "presidential"]
T1 <- rbind(
  ds(pm$swing_a, "Swing $\\Delta V_{s,t}$, midterms"), ds(pp$swing_a, "Swing $\\Delta V_{s,t}$, presidential"),
  ds(unique(pm[, .(year, bls_6m_real)])$bls_6m_real, "Gasoline price, May–Oct, midterm years (2024 \\$/gal)"),
  ds(unique(pp[, .(year, bls_6m_real)])$bls_6m_real, "Gasoline price, May–Oct, presidential years (2024 \\$/gal)"),
  ds(pm$dlnP, "$\\Delta \\ln P_{s,t}$, state price, midterms"),
  ds(pm$dlnP - ave(pm$dlnP, pm$year), "$\\Delta \\ln P_{s,t}$ net of year mean, midterms"),
  ds(ex$gas_exp_share_1976, "Gasoline spending / personal income, 1976"),
  ds(ex$gal_pc_1976, "Gasoline gallons per person, 1976"),
  ds(ex$car_alone, "Share commuting alone by car, 2017–21"),
  ds(pm$unemp_oct, "State unemployment, October (\\%), midterms"),
  ds(pm$inc_growth, "Real per capita income growth (\\%), midterms"),
  ds(pm$infl_reg_12m, "Regional inflation (\\%), midterms"))
for (j in c("Mean", "Min", "Median", "Max")) T1[[j]] <- neg(T1[[j]])
write_booktabs(T1, "output/tables/table1_descriptives.tex", align = "lrrrrrr")

# ── Table 3: confounders (from robustness.csv) ───────────────────────────────
conf <- c("baseline", "year x car_alone", "year x rural", "year x college", "year x nh_white", "year x income_pc",
          "year x oilgas_share", "year x rep_share_1976", "year x south", "year x all covariates", "region x year FE")
lab3 <- c("Baseline", "Car commuting × year FE", "Rural share × year FE", "College share × year FE",
          "Non-Hispanic white share × year FE", "Income per capita 1976 × year FE", "Oil and gas earnings 1976 × year FE",
          "Republican vote 1976 × year FE", "South × year FE", "All of the above", "Census region × year FE")
cell <- function(s, m, ck) { x <- R[sample == s & model == m & check == ck][1]
  stars <- if (x$p < .01) "***" else if (x$p < .05) "**" else if (x$p < .1) "*" else ""
  sprintf("%s%s (%s)", neg(f4(x$est)), stars, f4(x$se)) }
T3 <- data.table(Specification = lab3,
  `M1 midterm` = sapply(conf, \(c) cell("midterm", "M1", c)), `M3 midterm` = sapply(conf, \(c) cell("midterm", "M3", c)),
  `M1 presidential` = sapply(conf, \(c) cell("presidential", "M1", c)), `M3 presidential` = sapply(conf, \(c) cell("presidential", "M3", c)))
write_booktabs(T3, "output/tables/table3_confounders.tex")

# ── Appendix A1: other robustness ────────────────────────────────────────────
oth <- c("state linear trends", "DV (b) contested", "DV (c) district", "exclude producers", "E3 x president party",
         "weighted by votes", "no controls")
labA <- c("State linear trends", "Contested districts only, version (b)", "District level, version (c)",
          "Excluding oil-producing states", "$E_s \\times$ president's party", "Weighted by votes cast", "No controls")
TA1 <- data.table(Specification = labA,
  `M1 midterm` = sapply(oth, \(c) cell("midterm", "M1", c)), `M3 midterm` = sapply(oth, \(c) cell("midterm", "M3", c)),
  `M1 presidential` = sapply(oth, \(c) cell("presidential", "M1", c)), `M3 presidential` = sapply(oth, \(c) cell("presidential", "M3", c)))
loo <- R[grepl("^drop", check), .(r = sprintf("[%s, %s]", neg(f4(min(est))), neg(f4(max(est))))), by = .(sample, model)]
TA1 <- rbind(TA1, data.table(Specification = "Leave one election out: range",
  `M1 midterm` = loo[sample == "midterm" & model == "M1", r], `M3 midterm` = loo[sample == "midterm" & model == "M3", r],
  `M1 presidential` = loo[sample == "presidential" & model == "M1", r], `M3 presidential` = loo[sample == "presidential" & model == "M3", r]))
write_booktabs(TA1, "output/tables/tableA1_robustness.tex")

# Exposure measures and windows (M1 only).
ew <- R[model == "M1" & (grepl("^exposure|^window|asymmetry|2026", check) | check == "baseline")]
ew[, lab := fcase(check == "baseline", "Baseline: $E_3$, May–Oct BLS price",
                  check == "exposure E1", "$E_1$: composite automobile-dependence index",
                  check == "exposure E2", "$E_2$: gallons per person, 1976",
                  check == "exposure E4", "$E_4$: first principal component",
                  check == "window bls_3m_real", "Aug–Oct BLS price", check == "window bls_oct_real", "October BLS price",
                  check == "window bls_dyoy", "Year-on-year change, October", check == "window g4_nat_real", "4-week EIA price (from 1994)",
                  check == "window g13_nat_real", "13-week EIA price (from 1994)", check == "window g26_nat_real", "26-week EIA price (from 1994)",
                  check == "window gW_nat_real", "Decay-weighted 26-week EIA price (from 1994)",
                  check == "asymmetry" & grepl("up", term), "Price rise since $t-4$ × $E_s$",
                  check == "asymmetry", "Price fall since $t-4$ × $E_s$",
                  check == "include 2026 (no inc_growth)", "Including 2026 (no income control)")]
ew[, c := sprintf("%s%s (%s)", neg(f4(est)), fifelse(p < .01, "***", fifelse(p < .05, "**", fifelse(p < .1, "*", ""))), f4(se))]
TA2 <- dcast(ew, lab ~ sample, value.var = "c", fill = "")
TA2 <- TA2[match(unique(ew[sample == "midterm", lab]), lab)]; setnames(TA2, c("Specification", "Midterm", "Presidential"))
write_booktabs(TA2, "output/tables/tableA2_exposure_windows.tex")

# Appendix A3: inference.
TA3 <- I[, .(Sample = fifelse(sample == "midterm", "Midterm", "Presidential"), Model = model, Estimate = neg(f4(est)),
             `$p$ state cluster` = fp(p_state), `$p$ two-way` = sapply(p_twoway, fp), `$p$ wild bootstrap` = sapply(p_wcb, fp),
             `Bootstrap 95\\% CI` = sprintf("[%s, %s]", neg(f4(ci_wcb_lo)), neg(f4(ci_wcb_hi))), `$p$ randomization` = sapply(p_ri, fp),
             MDE = f4(mde_state))]
TA3[, `$p$ state cluster` := sapply(I$p_state, fp)]
write_booktabs(TA3, "output/tables/tableA3_inference.tex")

# ── Appendix A4: SPR and the electoral calendar ──────────────────────────────
wall <- fread("data/clean/weekly_energy.csv")[order(date)]
# SPR stocks (Fridays) and retail prices (Mondays) fall on different dates: build the
# weekly SPR series on its own and attach the most recent retail price.
w <- wall[!is.na(spr_kb), .(date, spr_kb)]
w[, `:=`(draw_mb = -(spr_kb - shift(spr_kb)) / 1000, yr = year(date))]
gp <- wall[!is.na(gas_nat), .(date, gas_nat)]
w <- gp[w, on = "date", roll = TRUE]
eday <- function(y) { d <- as.IDate(sprintf("%d-11-02", y)); d + (2 - wday(d) + 7) %% 7 + 1 }  # first Tue after first Mon
ed <- data.table(yr = seq(1982, 2026, 2)); ed[, eday := as.IDate(sapply(yr, \(y) { d <- as.IDate(sprintf("%d-11-01", y))
  while (wday(d) != 2) d <- d + 1; d + 1 }))]
ed[, mid := as.integer(yr %% 4 == 2)]
win <- function(shift_w = 0) {
  z <- rep(0L, nrow(w)); zm <- z
  for (i in seq_len(nrow(ed))) { e <- ed$eday[i] + 7L * shift_w
    k <- w$date > e - 7L * 13L & w$date <= e
    if (ed$mid[i] == 1) zm[k] <- 1L else z[k] <- 1L }
  list(mid = zm, pres = z) }
a <- win(0); b <- win(26)
w[, `:=`(pre_mid = a$mid, pre_pres = a$pres, plc_mid = b$mid, plc_pres = b$pres)]
ws <- w[!is.na(draw_mb) & yr <= 2024]
nw <- function(m) coeftest(m, vcov = NeweyWest(m, lag = 13, prewhite = FALSE))
s1 <- lm(draw_mb ~ pre_mid + pre_pres, ws)
s2 <- lm(draw_mb ~ pre_mid + pre_pres + factor(yr), ws)
s3 <- lm(draw_mb ~ pre_mid + pre_pres + gas_nat + factor(yr), ws)
s4 <- lm(draw_mb ~ plc_mid + plc_pres + factor(yr), ws)
spr <- rbindlist(lapply(list(raw = s1, yearFE = s2, yearFE_price = s3, placebo26 = s4), function(m) {
  ct <- nw(m); k <- grep("^(pre|plc)_", rownames(ct), value = TRUE)
  data.table(term = k, est = ct[k, 1], se = ct[k, 2], p = ct[k, 4], n = nobs(m)) }), idcol = "spec")
fwrite(spr, "output/estimates/spr.csv")
sc <- function(sp, tm) { x <- spr[spec == sp & term == tm]; if (!nrow(x)) return("")
  sprintf("%s%s (%s)", neg(f3(x$est)), fifelse(x$p < .01, "***", fifelse(x$p < .05, "**", fifelse(x$p < .1, "*", ""))), f3(x$se)) }
TA4 <- data.table(` ` = c("13 weeks before a midterm", "13 weeks before a presidential election", "Year fixed effects",
                          "National gasoline price", "Weeks"),
  `(1)` = c(sc("raw", "pre_mid"), sc("raw", "pre_pres"), "No", "No", nobs(s1)),
  `(2)` = c(sc("yearFE", "pre_mid"), sc("yearFE", "pre_pres"), "Yes", "No", nobs(s2)),
  `(3)` = c(sc("yearFE_price", "pre_mid"), sc("yearFE_price", "pre_pres"), "Yes", "Yes", nobs(s3)),
  `(4) Placebo, +26 weeks` = c(sc("placebo26", "plc_mid"), sc("placebo26", "plc_pres"), "Yes", "No", nobs(s4)), check.names = FALSE)
write_booktabs(TA4, "output/tables/tableA4_spr.tex")

# ── Figure 1: prices, SPR, PADD spread ───────────────────────────────────────
wg <- wall[!is.na(gas_nat)]; wg[, gas_ma := frollmean(gas_nat, 8)]; wg[, spread := gas_padd5 - gas_padd3]
eds <- ed[yr <= 2026]
th <- theme_minimal(base_size = 9) + theme(panel.grid.minor = element_blank())
vl <- function() list(geom_vline(data = eds[mid == 1], aes(xintercept = as.Date(eday)), linetype = "dashed", linewidth = 0.25, colour = "grey40"),
                      geom_vline(data = eds[mid == 0], aes(xintercept = as.Date(eday)), linetype = "dotted", linewidth = 0.25, colour = "grey40"))
xl <- scale_x_date(limits = as.Date(c("1990-08-01", "2026-12-31")), date_breaks = "4 years", date_labels = "%Y")
p1a <- ggplot(wg[!is.na(gas_ma)], aes(as.Date(date), gas_ma)) + vl() + geom_line(linewidth = 0.4, colour = "#2a6fb0") + xl +
  labs(x = NULL, y = "Retail gasoline\n($/gal, nominal)") + th
p1b <- ggplot(w[!is.na(spr_kb)], aes(as.Date(date), spr_kb / 1000)) + vl() + geom_line(linewidth = 0.4, colour = "#7a5195") + xl +
  labs(x = NULL, y = "SPR stocks\n(million barrels)") + th
p1c <- ggplot(wg[!is.na(spread)], aes(as.Date(date), spread)) + vl() + geom_hline(yintercept = 0, linewidth = 0.25) +
  geom_line(linewidth = 0.3, colour = "#c0504d") + xl + labs(x = NULL, y = "PADD 5 minus\nPADD 3 ($/gal)") + th
fig1 <- p1a / p1b / p1c
ggsave("Figures/FigureA3_context.pdf", fig1, width = 7, height = 6.5, device = cairo_pdf); ggsave("Figures/FigureA3_context.png", fig1, width = 7, height = 6.5, dpi = 300)

# ── Figure 2: marginal effects over E_s ──────────────────────────────────────
eg <- seq(min(ex$E3), max(ex$E3), length.out = 60)
me <- rbindlist(lapply(c("midterm", "presidential"), function(s) {
  m1 <- mods[[if (s == "midterm") "(1)" else "(5)"]]; m3 <- mods[[if (s == "midterm") "(4)" else "(8)"]]
  b <- coef(m1)[["gas:E3"]]; v <- vcov(m1)["gas:E3", "gas:E3"]
  a <- data.table(sample = s, panel = "M1: national price, effect of $1 relative to the average state", E = eg,
                  est = b * eg, lo = b * eg - 1.96 * sqrt(v) * abs(eg), hi = b * eg + 1.96 * sqrt(v) * abs(eg))
  sl <- slopes(m3, variables = "dlnP", newdata = datagrid(model = m3, E3 = eg))
  sdw <- P[sample == s, sd(dlnP - ave(dlnP, year))]
  c3 <- data.table(sample = s, panel = "M3b: state price, effect of a 1 s.d. relative rise", E = sl$E3,
                   est = sl$estimate * sdw, lo = sl$conf.low * sdw, hi = sl$conf.high * sdw)
  rbind(a, c3) }))
me[, sample := factor(sample, c("midterm", "presidential"), c("Midterm elections", "Presidential elections"))]
fig2 <- ggplot(me, aes(E, 100 * est)) + geom_hline(yintercept = 0, linewidth = 0.3) +
  geom_ribbon(aes(ymin = 100 * lo, ymax = 100 * hi), fill = "#2a6fb0", alpha = 0.18) + geom_line(colour = "#2a6fb0", linewidth = 0.6) +
  geom_rug(data = ex, aes(x = E3), inherit.aes = FALSE, linewidth = 0.2, colour = "grey50") +
  facet_grid(sample ~ panel) + labs(x = "Exposure $E_s$: gasoline spending share of income, 1976 (standardized)" |> gsub(pattern = "\\$E_s\\$", replacement = "E"),
                                     y = "Effect on incumbent-party swing (points)") + th
ggsave("Figures/FigureA2_marginal.pdf", fig2, width = 7.5, height = 5.2, device = cairo_pdf); ggsave("Figures/FigureA2_marginal.png", fig2, width = 7.5, height = 5.2, dpi = 300)

# ── Figure 3: year-by-year slopes of the swing on exposure against the price ─
ys <- P[, { m <- lm(swing_a ~ E3, .SD); .(slope = coef(m)[2], se = sqrt(vcov(m)[2, 2]), gas = bls_6m_real[1]) }, by = .(sample, year)]
ys[, sample := factor(sample, c("midterm", "presidential"), c("Midterm elections", "Presidential elections"))]
f3p <- ggplot(ys, aes(gas, 100 * slope)) + geom_hline(yintercept = 0, linewidth = 0.3) +
  geom_smooth(method = "lm", formula = y ~ x, se = FALSE, colour = "grey50", linewidth = 0.4, linetype = "dashed") +
  geom_pointrange(aes(ymin = 100 * (slope - 1.96 * se), ymax = 100 * (slope + 1.96 * se)), colour = "#2a6fb0", size = 0.25) +
  geom_text(aes(label = year), size = 2.4, nudge_x = 0.09, hjust = 0, colour = "grey25") + facet_wrap(~sample) + scale_x_continuous(expand = expansion(mult = c(0.04, 0.12))) +
  labs(x = "Gasoline price, May to October (2024 $/gal)", y = "Slope of swing on exposure E\n(points per s.d.)") + th
ggsave("Figures/FigureA4_slopes.pdf", f3p, width = 7.5, height = 3.6, device = cairo_pdf); ggsave("Figures/FigureA4_slopes.png", f3p, width = 7.5, height = 3.6, dpi = 300)

# ── Macros ───────────────────────────────────────────────────────────────────
g <- function(s, m, v) I[sample == s & model == m][[v]]
for (s in c("midterm", "presidential")) {
  S <- if (s == "midterm") "Mid" else "Pres"
  sdw <- g(s, "M3", "sd_within_year")
  M[[paste0("bOne", S)]] <- f4(g(s, "M1", "est")); M[[paste0("seOne", S)]] <- f4(g(s, "M1", "se_state"))
  M[[paste0("pOne", S)]] <- fp(g(s, "M1", "p_state")); M[[paste0("pwcbOne", S)]] <- fp(g(s, "M1", "p_wcb"))
  M[[paste0("priOne", S)]] <- fp(g(s, "M1", "p_ri")); M[[paste0("mdeOne", S)]] <- f4(g(s, "M1", "mde_state"))
  M[[paste0("ciloOne", S)]] <- f4(g(s, "M1", "ci_wcb_lo")); M[[paste0("cihiOne", S)]] <- f4(g(s, "M1", "ci_wcb_hi"))
  M[[paste0("bOnePP", S)]] <- f2(100 * g(s, "M1", "est")); M[[paste0("mdeOnePP", S)]] <- f1(100 * g(s, "M1", "mde_state"))
  M[[paste0("bThree", S)]] <- f3(g(s, "M3", "est")); M[[paste0("seThree", S)]] <- f3(g(s, "M3", "se_state"))
  M[[paste0("pThree", S)]] <- fp(g(s, "M3", "p_state")); M[[paste0("pwcbThree", S)]] <- fp(g(s, "M3", "p_wcb"))
  M[[paste0("priThree", S)]] <- fp(g(s, "M3", "p_ri")); M[[paste0("ptwThree", S)]] <- fp(g(s, "M3", "p_twoway"))
  M[[paste0("ciloThree", S)]] <- f3(g(s, "M3", "ci_wcb_lo")); M[[paste0("cihiThree", S)]] <- f3(g(s, "M3", "ci_wcb_hi"))
  M[[paste0("sdwThree", S)]] <- f3(sdw); M[[paste0("bThreeSD", S)]] <- f1(100 * g(s, "M3", "est") * sdw)
  M[[paste0("mdeThreeSD", S)]] <- f1(100 * g(s, "M3", "mde_state") * sdw)
  M[[paste0("bThreeTen", S)]] <- f1(100 * g(s, "M3", "est") * 0.1)
  m2 <- mods[[if (s == "midterm") "(2)" else "(6)"]]
  M[[paste0("bTwo", S)]] <- f4(coef(m2)[["gas_padd:E3"]]); M[[paste0("pTwo", S)]] <- fp(pvalue(m2)[["gas_padd:E3"]])
  M[[paste0("dTwo", S)]] <- f4(coef(m2)[["gas_padd"]]); M[[paste0("pdTwo", S)]] <- fp(pvalue(m2)[["gas_padd"]])
  m4 <- mods[[if (s == "midterm") "(4)" else "(8)"]]
  M[[paste0("bThreeE", S)]] <- f4(coef(m4)[["dlnP:E3"]]); M[[paste0("pThreeE", S)]] <- fp(pvalue(m4)[["dlnP:E3"]])
  M[[paste0("nObs", S)]] <- as.character(nobs(mods[[if (s == "midterm") "(1)" else "(5)"]]))
  sc <- SC[sample == s]
  M[[paste0("specNegSig", S)]] <- as.character(sc[est < 0 & p < .05, .N]); M[[paste0("specN", S)]] <- as.character(nrow(sc))
  M[[paste0("specMedOne", S)]] <- f2(sc[model == "M1", median(est_pp)]); M[[paste0("specMedThree", S)]] <- f2(sc[model == "M3", median(est_pp)])
  M[[paste0("specPosSigShare", S)]] <- f1(100 * sc[, mean(est > 0 & p < .05)])
}
M$eqFOne <- f2(EQ[model == "M1", F]); M$eqPOne <- fp(EQ[model == "M1", p])
M$eqFThree <- f2(EQ[model == "M3", F]); M$eqPThree <- fp(EQ[model == "M3", p])
M$nCyclesMid <- "11"; M$nCyclesPres <- "12"; M$nStates <- "50"
M$nSpecTotal <- as.character(nrow(SC)); M$nSpecNegSig <- as.character(SC[est < 0 & p < .05, .N])
rr <- R[!grepl("^drop", check)]; M$nRobust <- as.character(nrow(rr)); M$nRobustNegSig <- as.character(rr[est < 0 & p < .05, .N])
lo3 <- R[sample == "midterm" & model == "M3" & !grepl("^drop", check)]
M$robThreeMin <- f3(min(lo3$est)); M$robThreeMax <- f3(max(lo3$est))
M$robThreeRegion <- f3(lo3[check == "region x year FE", est]); M$robThreePRegion <- fp(lo3[check == "region x year FE", p])
M$robThreeSouth <- f3(lo3[check == "year x south", est]); M$robThreePSouth <- fp(lo3[check == "year x south", p])
M$robThreeAll <- f3(lo3[check == "year x all covariates", est]); M$robThreePAll <- fp(lo3[check == "year x all covariates", p])
M$robOneCar <- f4(R[sample == "midterm" & model == "M1" & check == "year x car_alone", est])
M$robOnePCar <- fp(R[sample == "midterm" & model == "M1" & check == "year x car_alone", p])
M$robOneTwentySix <- f4(R[sample == "midterm" & model == "M1" & check == "include 2026 (no inc_growth)", est])
M$robOnePTwentySix <- fp(R[sample == "midterm" & model == "M1" & check == "include 2026 (no inc_growth)", p])
M$sprMid <- f3(spr[spec == "yearFE" & term == "pre_mid", est]); M$sprPMid <- fp(spr[spec == "yearFE" & term == "pre_mid", p])
M$sprPlcMid <- f3(spr[spec == "placebo26" & term == "plc_mid", est]); M$sprPPlcMid <- fp(spr[spec == "placebo26" & term == "plc_mid", p])
M$sprRawMid <- f3(spr[spec == "raw" & term == "pre_mid", est]); M$sprPRawMid <- fp(spr[spec == "raw" & term == "pre_mid", p])
M$sprWeeks <- as.character(nobs(s2))
M$corrEonetwo <- f2(cor(ex$E1, ex$E3)); M$corrEtwothree <- f2(cor(ex$E2, ex$E3))
h <- fread("data/clean/house_district.csv")
M$natDemShareTwentySix <- f1(100 * h[year == 2026, sum(D) / (sum(D) + sum(R))])
stopifnot(!any(grepl("[0-9]", names(M))))
writeLines(c("% Generated by code/R/11_outputs.R. Do not edit by hand.",
             sprintf("\\newcommand{\\%s}{%s}", names(M), sapply(M, \(v) gsub("^-", "$-$", gsub("<", "$<$", v))))),
           "output/macros.tex")
message("outputs: ", length(list.files("output/tables")), " tables, ", length(M), " macros")

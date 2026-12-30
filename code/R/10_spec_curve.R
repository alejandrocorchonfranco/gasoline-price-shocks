# 10_spec_curve.R — specification curve (ANALYSIS_PLAN.md §9).
# Output: output/estimates/spec_curve.csv, Figures/FigureA1_spec_curve.{pdf,png}

suppressPackageStartupMessages({ library(data.table); library(fixest); library(ggplot2); library(patchwork) })
P <- fread("data/clean/panel_state.csv")[year <= 2024]
P[, dlnP := log(gas_state_real) - log(gas_state_real_lag4)]
win <- c("bls_6m_real", "bls_3m_real", "bls_oct_real", "gW_nat_real")
for (w in win) P[, paste0("c_", w) := get(w) - mean(get(w), na.rm = TRUE), by = sample]
X <- "d_unemp_12m + inc_growth + infl_reg_12m"
g <- rbind(CJ(model = "M1", E = c("E1", "E2", "E3", "E4"), window = win, dv = c("swing_a", "swing_b"),
              controls = c(TRUE, FALSE), fe = c("year", "region x year"), trends = c(FALSE, TRUE)),
           CJ(model = "M3", E = "-", window = "state SEDS", dv = c("swing_a", "swing_b"),
              controls = c(TRUE, FALSE), fe = c("year", "region x year"), trends = c(FALSE, TRUE)))
res <- list()
for (s in c("midterm", "presidential")) {
  d <- P[sample == s]
  for (i in seq_len(nrow(g))) {
    r <- g[i]
    rhs <- if (r$model == "M1") sprintf("c_%s:%s", r$window, r$E) else "dlnP"
    fe <- paste(c("state_po", if (r$fe == "year") "year" else "census_region^year", if (r$trends) "state_po[year]"), collapse = " + ")
    fml <- sprintf("%s ~ %s%s | %s", r$dv, rhs, if (r$controls) paste(" +", X) else "", fe)
    fit <- feols(as.formula(fml), d, cluster = ~state_po, notes = FALSE)
    k <- if (r$model == "M1") grep(":", names(coef(fit)), value = TRUE) else "dlnP"
    res[[length(res) + 1]] <- cbind(r, sample = s, est = coef(fit)[[k]], se = se(fit)[[k]], p = pvalue(fit)[[k]], n = nobs(fit))
  }
}
S <- rbindlist(res)
# Express both models per one within-year standard deviation of the regressor, in vote points,
# so they share a scale: M1 per $1 × 1 sd of E (E is standardised), M3 per within-year sd of dlnP.
sdw <- P[, .(sd = sd(dlnP - ave(dlnP, year))), by = sample]
S <- merge(S, sdw, by = "sample")
S[, `:=`(scale = fifelse(model == "M3", sd, 1))][, `:=`(est_pp = 100 * est * scale, lo = 100 * (est - 1.96 * se) * scale,
                                                         hi = 100 * (est + 1.96 * se) * scale)]
fwrite(S[, !"sd"], "output/estimates/spec_curve.csv")

S[, sig := factor(fifelse(p < 0.05, "p < 0.05", "p > 0.05"), levels = c("p < 0.05", "p > 0.05"))]
S[, sample := factor(sample, c("midterm", "presidential"), c("Midterm elections", "Presidential elections"))]
setorder(S, sample, est_pp); S[, rank := seq_len(.N), by = sample]
top <- ggplot(S, aes(rank, est_pp, colour = sig)) +
  geom_hline(yintercept = 0, linewidth = 0.3) +
  geom_linerange(aes(ymin = lo, ymax = hi), alpha = 0.35, linewidth = 0.3) + geom_point(size = 0.7) +
  facet_grid(~sample, scales = "free_x") + scale_colour_manual(values = c("#2a6fb0", "grey60"), name = NULL) +
  labs(x = NULL, y = "Effect on incumbent-party\nswing (points)") + theme_minimal(base_size = 9) +
  theme(legend.position = "top", axis.text.x = element_blank(), panel.grid.minor = element_blank())
L <- melt(S[, .(sample, rank, model, E, window, dv, controls = fifelse(controls, "with controls", "no controls"),
                fe, trends = fifelse(trends, "state trends", "no trends"))],
          id.vars = c("sample", "rank"), variable.name = "dim", value.name = "choice")
bot <- ggplot(L, aes(rank, choice)) + geom_point(shape = "|", size = 1.6, colour = "grey30") +
  facet_grid(dim ~ sample, scales = "free", space = "free_y") + labs(x = "Specifications, ranked by estimate", y = NULL) +
  theme_minimal(base_size = 7) + theme(axis.text.x = element_blank(), strip.text.y = element_text(angle = 0),
                                       panel.grid = element_blank(), strip.text.x = element_blank())
fig <- top / bot + plot_layout(heights = c(1, 2.2))
ggsave("Figures/FigureA1_spec_curve.pdf", fig, width = 7.5, height = 7.5, device = cairo_pdf)
ggsave("Figures/FigureA1_spec_curve.png", fig, width = 7.5, height = 7.5, dpi = 300)
print(S[, .(n_specs = .N, share_neg = mean(est < 0), share_neg_sig = mean(est < 0 & p < 0.05),
            share_pos_sig = mean(est > 0 & p < 0.05), median_pp = median(est_pp)), by = .(sample, model)])

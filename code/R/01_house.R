# 01_house.R — U.S. House general-election returns, 1976–2024.
# Inputs : data/raw/medsl_house_tidytuesday/house.csv   (MEDSL 1976–2022)
#          data/raw/clerk_statistics/statistics{2022,2024}.pdf (Clerk of the House)
# Outputs: data/clean/house_district.csv, data/clean/house_state.csv
#
# Vote measure: votes cast on the Democratic and Republican ballot lines
# (fusion lines such as Conservative or Working Families are excluded, as are
# write-ins), so the measure is identical across the two sources.

suppressPackageStartupMessages(library(data.table))
source("code/R/lib_clerk.R")
dir.create("data/clean", showWarnings = FALSE)

# Party of the sitting president on election day.
PRES_IS_DEM <- c(`1976`=0, `1978`=1, `1980`=1, `1982`=0, `1984`=0, `1986`=0, `1988`=0,
                 `1990`=0, `1992`=0, `1994`=1, `1996`=1, `1998`=1, `2000`=1, `2002`=0,
                 `2004`=0, `2006`=0, `2008`=0, `2010`=1, `2012`=1, `2014`=1, `2016`=1,
                 `2018`=0, `2020`=0, `2022`=1, `2024`=1, `2026`=0)

# ── MEDSL 1976–2022 ───────────────────────────────────────────────────────────
h0 <- fread("data/raw/medsl_house_tidytuesday/house.csv")[state_po %in% STATE_NAMES]
h0[, regular := stage == "GEN" & special == FALSE & (is.na(runoff) | runoff == FALSE)]
# Court-ordered November all-party elections (TX 1996, 13 districts; TX 2006,
# 4 districts) are coded by MEDSL as special elections. Where a district has no
# regular general-election row, use its November special rows (not the December
# runoff), the same treatment as Louisiana's November open elections.
h0[, has_regular := any(regular), by = .(year, state_po, district)]
h <- h0[regular | (!has_regular & special == TRUE & (is.na(runoff) | runoff == FALSE))]
h[, party2 := fifelse(writein == FALSE & grepl("^DEMOCRA", party) & !grepl("^DEMOCRACY", party), "D",
               fifelse(writein == FALSE & party == "REPUBLICAN", "R", "O"))]
medsl <- h[, .(D = sum(candidatevotes[party2 == "D"]), R = sum(candidatevotes[party2 == "R"]),
               nD = sum(party2 == "D"), nR = sum(party2 == "R"),
               total = max(totalvotes)), by = .(year, state_po, district)]
medsl[, source := "MEDSL"]

# Known MEDSL error: Maine CD-2 2022 carries the Clerk footnote marker "1"
# glued to the vote counts (1,146,142 and 1,165,136). Correct values from the
# Clerk 2022 recapitulation table: R 146,142; D 165,136.
medsl[year == 2022 & state_po == "ME" & district == 2, `:=`(R = 146142, D = 165136)]

# ── Clerk 2024 ───────────────────────────────────────────────────────────────
clerk_major <- function(pdf, yr) {
  txt <- tempfile(fileext = ".txt")
  system2("pdftotext", c("-layout", shQuote(pdf), shQuote(txt)))
  d <- parse_clerk(txt)
  d[line_type == "cand", p := party_class(label)]
  d[, .(D = sum(votes[line_type == "cand" & p == "D"], na.rm = TRUE),
        R = sum(votes[line_type == "cand" & p == "R"], na.rm = TRUE),
        nD = sum(line_type == "cand" & p == "D", na.rm = TRUE),
        nR = sum(line_type == "cand" & p == "R", na.rm = TRUE),
        total = sum(votes, na.rm = TRUE), unopp_flag = any(unopposed),
        min_major = suppressWarnings(min(votes[line_type == "cand" & p %in% c("D", "R")], na.rm = TRUE))),
    by = .(state_po, district)][, year := yr][]
}
c24 <- clerk_major("data/raw/clerk_statistics/statistics2024.pdf", 2024L)
c22 <- clerk_major("data/raw/clerk_statistics/statistics2022.pdf", 2022L)

# Footnote markers in the Clerk PDFs can split a vote count; flag tiny counts.
susp <- c24[is.finite(min_major) & min_major < 10]
if (nrow(susp)) { message("Clerk 2024 lines with < 10 major-party votes (check by hand):"); print(susp) }

# Validation of the Clerk parser against MEDSL for 2022 (same election).
v <- merge(c22[, .(state_po, district, Dc = D, Rc = R)],
           medsl[year == 2022, .(state_po, district, Dm = D, Rm = R)], by = c("state_po", "district"))
v[, gap := abs(Dc / (Dc + Rc) - Dm / (Dm + Rm))]
fwrite(v, "data/clean/validation_clerk2022_vs_medsl.csv")
message(sprintf("Clerk vs MEDSL 2022: %d districts, %d with share gap > 0.1 pp, max gap %.4f",
                nrow(v), sum(v$gap > 0.001, na.rm = TRUE), max(v$gap, na.rm = TRUE)))

c24[, source := "Clerk"]
# 2026: third-party compilation of state results (see 01b_house2026.R).
h26 <- fread("data/clean/house_district_2026.csv")
dist <- rbind(medsl[, .(year, state_po, district, D, R, nD, nR, source)],
              c24[, .(year, state_po, district, D, R, nD, nR, source)],
              h26[, .(year, state_po, district, D, R, nD, nR, source)])
dist[, is_midterm := as.integer(year %% 4 == 2)]
dist[, pres_is_dem := PRES_IS_DEM[as.character(year)]]
# Contested: both major parties on the ballot with real vote counts
# (MEDSL codes some unopposed races as 1 vote).
dist[, contested := as.integer(D > 10 & R > 10)]
dist[, dem_share := fifelse(D + R > 0, D / (D + R), NA_real_)]
# Redistricting plan: decade, so that district numbers are comparable within plan.
dist[, plan := fifelse(year <= 1980, "1972", fifelse(year <= 1990, "1982", fifelse(year <= 2000, "1992",
              fifelse(year <= 2010, "2002", fifelse(year <= 2020, "2012", fifelse(year <= 2024, "2022", "2026"))))))]
# 2026 gets its own plan: several states redrew districts in 2025–26, so 2026
# district numbers are not matched to 2022.
setorder(dist, state_po, district, year)
fwrite(dist, "data/clean/house_district.csv")

# ── State aggregates ─────────────────────────────────────────────────────────
st <- dist[, .(D_all = sum(D), R_all = sum(R),
               D_cont = sum(D[contested == 1]), R_cont = sum(R[contested == 1]),
               n_dist = .N, n_cont = sum(contested)), by = .(year, state_po, is_midterm, pres_is_dem)]
st[, `:=`(dem_share_all = D_all / (D_all + R_all),
          dem_share_cont = fifelse(D_cont + R_cont > 0, D_cont / (D_cont + R_cont), NA_real_))]
setorder(st, state_po, is_midterm, year)
st[, `:=`(dem_share_all_lag = shift(dem_share_all), dem_share_cont_lag = shift(dem_share_cont),
          year_lag = shift(year)), by = .(state_po, is_midterm)]
st[year - year_lag != 4, c("dem_share_all_lag", "dem_share_cont_lag") := NA_real_]
st[, s := fifelse(pres_is_dem == 1, 1, -1)]
# Swing of the party holding the White House at t, same party at t and t-4.
st[, `:=`(swing_a = s * (dem_share_all - dem_share_all_lag),
          swing_b = s * (dem_share_cont - dem_share_cont_lag))]
# The definition used in the rejected manuscript (kept only for the test file).
st[, pres_share_all := fifelse(pres_is_dem == 1, dem_share_all, 1 - dem_share_all)]
st[, swing_old := pres_share_all - shift(pres_share_all), by = .(state_po, is_midterm)]
st[, pres_switch := as.integer(pres_is_dem != shift(pres_is_dem)), by = .(state_po, is_midterm)]
fwrite(st, "data/clean/house_state.csv")
message(sprintf("house_district: %d rows (%d–%d); house_state: %d rows",
                nrow(dist), min(dist$year), max(dist$year), nrow(st)))

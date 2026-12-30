# 01b_house2026.R — U.S. House 2026 general election, district totals.
# Input : data/raw/house2026_uselections/national.json
#         Snapshot of the /api/national endpoint of the "US Election Results Pipeline"
#         (github.com/Naman4561/us-election-results-pipeline), which compiles results
#         from state and county election offices. Chosen by the author on 2026-12-30
#         because neither MEDSL nor the Clerk of the House has published 2026 yet.
#         Third-party compilation: not an official source. Status per state is kept.
# Output: data/clean/house_district_2026.csv

suppressPackageStartupMessages({ library(data.table); library(jsonlite) })
j <- fromJSON("data/raw/house2026_uselections/national.json", simplifyVector = FALSE)

rows <- list()
for (st in names(j$states)) {
  s <- j$states[[st]]
  for (rid in names(s$races)) {
    if (!grepl("^[A-Z]{2}-US-HOU-\\d{2}$", rid)) next      # skips LA December runoffs (-R)
    cands <- s$races[[rid]]$stats$total_votes$candidates
    g <- vapply(cands, function(c) if (is.null(c$group)) "OTHER" else c$group, "")
    v <- vapply(cands, function(c) as.numeric(c$votes), 0)
    rows[[length(rows) + 1]] <- data.table(
      year = 2026L, state_po = st, district = as.integer(sub(".*-HOU-", "", rid)),
      D = sum(v[g == "DEM"]), R = sum(v[g == "REP"]), nD = sum(g == "DEM"), nR = sum(g == "REP"),
      status_2026 = s$publication$status, vote_basis = s$vote_basis,
      source_url = s$publication$source_url, raw_sha256 = s$publication$raw_sha256)
  }
}
d <- rbindlist(rows)
# Florida CD-10 was uncontested and is not on the ballot (no vote counts).
if (!nrow(d[state_po == "FL" & district == 10]))
  d <- rbind(d, data.table(year = 2026L, state_po = "FL", district = 10L, D = 0, R = 0, nD = 0L, nR = 0L,
                           status_2026 = "official", vote_basis = "uncontested", source_url = NA_character_,
                           raw_sha256 = NA_character_))
d[, source := "us-elections pipeline (Naman4561)"]
stopifnot(nrow(d) == 435)
fwrite(d[order(state_po, district)], "data/clean/house_district_2026.csv")
message(sprintf("house 2026: %d districts; states unofficial: %s; national D %s, R %s",
                nrow(d), paste(unique(d[status_2026 != "official", state_po]), collapse = ","),
                format(sum(d$D), big.mark = ","), format(sum(d$R), big.mark = ",")))

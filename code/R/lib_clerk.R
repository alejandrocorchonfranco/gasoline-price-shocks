# Parser for the Clerk of the House "Statistics of the Presidential and
# Congressional Election" PDFs (text extracted with `pdftotext -layout`).
# Returns one row per candidate line in the U.S. Representative sections:
# state, district, candidate, label, votes, line_type.
#   line_type = "cand"   : "N. Name, Party ..... votes"  (or continuation "Name, Party")
#               "fusion" : indented party-only line, belongs to previous candidate
#               "other"  : Blank, Void, Scattering, Write-in, RCV ballots, etc.

library(data.table)

STATE_NAMES <- c(
  ALABAMA="AL", ALASKA="AK", ARIZONA="AZ", ARKANSAS="AR", CALIFORNIA="CA", COLORADO="CO",
  CONNECTICUT="CT", DELAWARE="DE", FLORIDA="FL", GEORGIA="GA", HAWAII="HI", IDAHO="ID",
  ILLINOIS="IL", INDIANA="IN", IOWA="IA", KANSAS="KS", KENTUCKY="KY", LOUISIANA="LA",
  MAINE="ME", MARYLAND="MD", MASSACHUSETTS="MA", MICHIGAN="MI", MINNESOTA="MN",
  MISSISSIPPI="MS", MISSOURI="MO", MONTANA="MT", NEBRASKA="NE", NEVADA="NV",
  `NEW HAMPSHIRE`="NH", `NEW JERSEY`="NJ", `NEW MEXICO`="NM", `NEW YORK`="NY",
  `NORTH CAROLINA`="NC", `NORTH DAKOTA`="ND", OHIO="OH", OKLAHOMA="OK", OREGON="OR",
  PENNSYLVANIA="PA", `RHODE ISLAND`="RI", `SOUTH CAROLINA`="SC", `SOUTH DAKOTA`="SD",
  TENNESSEE="TN", TEXAS="TX", UTAH="UT", VERMONT="VT", VIRGINIA="VA", WASHINGTON="WA",
  `WEST VIRGINIA`="WV", WISCONSIN="WI", WYOMING="WY")

OTHER_LABELS <- c("blank", "void", "scattering", "write-in", "write-ins", "continuing ballots",
                  "exhausted ballots", "over votes", "under votes", "overvotes", "undervotes",
                  "none of these candidates", "all others", "others", "total")

parse_clerk <- function(txt_file) {
  x <- readLines(txt_file, warn = FALSE, encoding = "UTF-8")
  x <- gsub("\u2014", "-", x)          # em dash in "—Continued"
  out <- list(); st <- NA_character_; in_rep <- FALSE; dist <- NA_integer_
  last_cand <- NA_integer_
  for (i in seq_along(x)) {
    l <- x[i]; tl <- trimws(l)
    if (tl == "") next
    hdr <- sub("-CONTINUED$", "", toupper(tl))
    if (hdr %in% names(STATE_NAMES)) {
      new_st <- STATE_NAMES[[hdr]]
      if (!identical(new_st, st)) { st <- new_st; in_rep <- FALSE; dist <- NA_integer_ }
      next
    }
    if (grepl("^FOR UNITED STATES REPRESENTATIVE", tl)) { in_rep <- TRUE; next }
    if (grepl("^FOR (UNITED STATES SENATOR|PRESIDENTIAL ELECTORS|RESIDENT COMMISSIONER|DELEGATE)", tl) ||
        grepl("^Recapitulation of Votes Cast", tl)) { in_rep <- FALSE; next }
    if (!in_rep || is.na(st)) next
    m <- regmatches(tl, regexec("^(?:(\\d+)\\.|At Large\\.?|At-Large\\.?)?\\s*(.+?)\\s*\\.{3,}\\s*([0-9][0-9,]*|Unopposed|unopposed|\\(\\d+\\))\\s*(?:\\(\\d+\\))?$", tl, perl = TRUE))[[1]]
    if (length(m) == 0) next
    if (m[2] != "") dist <- as.integer(m[2]) else if (grepl("^At[ -]Large", tl)) dist <- 0L
    body <- trimws(m[3]); v <- m[4]
    votes <- if (grepl("nopposed|^\\(", v)) NA_real_ else as.numeric(gsub(",", "", v))
    unopp <- grepl("nopposed|^\\(", v)
    if (grepl(",", body)) {
      cand <- trimws(sub(",[^,]*$", "", body)); lab <- trimws(sub("^.*,", "", body))
      type <- if (tolower(cand) %in% OTHER_LABELS) "other" else "cand"
    } else {
      cand <- NA_character_; lab <- body
      type <- if (tolower(body) %in% OTHER_LABELS || grepl("^(write|blank|void|scatter|continu|exhaust|over|under)", tolower(body))) "other" else "fusion"
    }
    if (type == "cand") last_cand <- length(out) + 1L
    if (type == "fusion") cand <- if (is.na(last_cand)) NA_character_ else out[[last_cand]]$candidate
    out[[length(out) + 1L]] <- list(state_po = st, district = dist, candidate = cand, label = lab,
                                    votes = votes, unopposed = unopp, line_type = type, line = i)
  }
  d <- rbindlist(out)
  d[is.na(district), district := 0L]
  d
}

party_class <- function(label) {
  u <- toupper(label)
  fifelse(grepl("^DEMOCRAT|^DEMOCRATIC", u), "D",
          fifelse(grepl("^REPUBLICAN", u), "R", "O"))
}

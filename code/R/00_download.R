# 00_download.R — fetch every raw file that is not committed to git, and check
# every raw file against the SHA-256 recorded in its folder's SOURCE.txt.
# Run from the repository root: Rscript code/R/00_download.R

suppressPackageStartupMessages(library(data.table))

sources <- Sys.glob("data/raw/*/SOURCE.txt")
recs <- rbindlist(lapply(sources, function(f) {
  x <- readLines(f)
  url <- sub("^URL: ", "", grep("^URL: ", x, value = TRUE))
  sha <- sub("^SHA256: ", "", grep("^SHA256: ", x, value = TRUE))
  n <- min(length(url), length(sha))
  data.table(dir = dirname(f), url = url[seq_len(n)], sha = sha[seq_len(n)])
}))
# File name on disk: the basename of the URL, except FRED (id=...) and FHWA (year in path).
recs[, file := basename(sub("\\?.*$", "", url))]
recs[grepl("fredgraph", url), file := paste0(sub(".*id=", "", url), ".csv")]
recs[grepl("fhwa.dot.gov", url), file := sub("^(.*)\\.xlsx$", "\\1", file)]
recs[grepl("fhwa.dot.gov", url), file := paste0(file, "_", sub(".*/statistics/(\\d{4})/.*", "\\1", url), ".xlsx")]
# The 2026 House snapshot is a frozen copy of a live endpoint, committed to git.
recs[grepl("amazonlightsail", url), file := "national.json"]
recs[, path := file.path(dir, file)]

sha256 <- function(p) sub(" .*", "", system2("sha256sum", shQuote(p), stdout = TRUE))
for (i in seq_len(nrow(recs))) {
  p <- recs$path[i]
  if (!file.exists(p)) {
    message("downloading ", recs$url[i])
    download.file(recs$url[i], p, mode = "wb", quiet = TRUE)
  }
  ok <- identical(sha256(p), recs$sha[i])
  message(sprintf("%-60s %s", p, if (ok) "OK" else "HASH MISMATCH (source revised?)"))
}

# Run from the repository root: Rscript -e 'testthat::test_dir("tests/testthat")'
library(data.table)
root <- normalizePath(file.path(testthat::test_path(), "..", ".."))
dist <- fread(file.path(root, "data/clean/house_district.csv"))
st   <- fread(file.path(root, "data/clean/house_state.csv"))

test_that("every election year has 435 districts", {
  expect_true(all(dist[, .N, by = year]$N == 435))
})

test_that("corrected swing equals the old definition when the presidency did not switch", {
  x <- st[pres_switch == 0 & !is.na(swing_a) & !is.na(swing_old)]
  expect_gt(nrow(x), 100)
  expect_lt(max(abs(x$swing_a - x$swing_old)), 1e-12)
})

test_that("the old definition differs in switch years, the corrected one does not inflate", {
  x <- st[pres_switch == 1 & !is.na(swing_a) & !is.na(swing_old)]
  expect_gt(mean(abs(x$swing_a - x$swing_old)), 0.1)
  sd_sw <- st[pres_switch == 1, sd(swing_a, na.rm = TRUE)]
  sd_ns <- st[pres_switch == 0, sd(swing_a, na.rm = TRUE)]
  # The bug's signature was roughly a threefold sd in switch years.
  expect_lt(sd_sw / sd_ns, 1.5)
})

test_that("Minnesota DFL and North Dakota NPL count as Democratic", {
  expect_true(all(dist[state_po %in% c("MN", "ND") & year >= 1976, sum(D), by = year]$V1 > 0))
})

test_that("Clerk 2024 national totals match the Clerk recapitulation", {
  x <- dist[year == 2024]
  expect_equal(sum(x$R), 74390864)
  expect_equal(sum(x$D), 70571330)
})

test_that("Clerk parser reproduces MEDSL 2022 except the documented Maine CD-2 case", {
  v <- fread(file.path(root, "data/clean/validation_clerk2022_vs_medsl.csv"))
  expect_equal(nrow(v), 435)
  bad <- v[gap > 1e-4]
  expect_true(all(bad$state_po == "ME" & bad$district == 2))
})

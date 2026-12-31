# 00_run_all.R — full pipeline. Run from the repository root:
#   Rscript code/R/00_run_all.R
steps <- c("00_download.R", "01b_house2026.R", "01_house.R", "02_prices.R", "03_exposure.R", "04_controls.R",
           "05_panel.R", "06_validation.R", "07_main.R", "08_robustness.R", "09_inference.R", "10_spec_curve.R", "11_outputs.R", "12_edge.R", "13_symmetry.R")
for (s in steps) {
  message("\n=== ", s, " ===")
  status <- system2("Rscript", file.path("code/R", s))
  if (status != 0) stop(s, " failed")
}
message("\n=== tests ===")
testthat::test_dir("tests/testthat", stop_on_failure = TRUE)

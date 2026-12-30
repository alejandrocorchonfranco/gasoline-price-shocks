# Codebook

Every clean file is produced by `Rscript code/R/00_run_all.R` from the files in `data/raw/`. Each raw folder has a `SOURCE.txt` with URL, download date and SHA-256. Prices in `*_real` columns are 2024 dollars, deflated with the annual-average CPI-U (BLS CPIAUCSL).

The old files `data/panel_main.csv` and `data/weekly_energy.csv` come from the rejected version and are not used.

## data/clean/panel_state.csv — state × election year

One row per state and election, 1980–2026: 600 midterm rows (1982–2026) and 600 presidential rows (1980–2024). A row requires an election of the same type four years earlier.

| Variable | Definition | Source |
|---|---|---|
| `year`, `state_po` | Election year; two-letter state code | — |
| `sample` | `midterm` or `presidential` | — |
| `is_midterm` | 1 if midterm year | — |
| `pres_is_dem` | 1 if the sitting president on election day is a Democrat | — |
| `pres_switch` | 1 if the president's party differs from the one four years earlier | — |
| `n_dist`, `n_cont` | House districts in the state; districts contested by both parties (D and R each > 10 votes) | MEDSL, Clerk |
| `D_all`, `R_all` | Votes on Democratic and Republican ballot lines, all districts. Fusion lines (e.g. Working Families, Conservative) and write-ins excluded. Democratic includes DFL (MN) and Democratic-NPL (ND) | MEDSL 1976–2022; Clerk 2024; us-elections pipeline 2026 (third-party compilation of state results, 3 states unofficial) |
| `dem_share_all` | D_all / (D_all + R_all) | — |
| `dem_share_all_lag` | Same, election of the same type four years earlier | — |
| `swing_a` | Dependent variable, version (a): s_t × (dem_share_all − dem_share_all_lag), with s_t = +1 if the president at t is a Democrat and −1 otherwise. Change in the two-party share of the party holding the White House at t, same party in both years | — |
| `D_cont`, `R_cont`, `dem_share_cont`, `dem_share_cont_lag`, `swing_b` | Version (b): same as (a) using only districts contested by both parties | — |
| `car_alone` | Share of commuters (excluding those working from home) driving alone, 2017–21 | ACS B08301 |
| `commute_min` | Mean one-way commute, minutes | ACS B08013 / B08301 |
| `vehicles_hh` | Vehicles per household ("4 or more" counted as 4) | ACS B08201 |
| `no_vehicle` | Share of households with no vehicle | ACS B08201 |
| `rural` | Rural population share, 2010 | Census 2010 |
| `college` | Share of adults 25+ with a bachelor's degree or higher | ACS B15003 |
| `nh_white` | Non-Hispanic white population share | ACS B03002 |
| `gal_pc_1976` | Motor gasoline consumption per person, 1976, gallons | EIA SEDS (MGTCP, TPOPP) |
| `gas_exp_share_1976` | Motor gasoline expenditure / personal income, 1976 | EIA SEDS (MGTCV); BEA SAINC1 |
| `crude_bbl_pc_1976` | Crude oil production per person, 1976, barrels (5.8 MMBtu/bbl) | EIA SEDS (PAPRB) |
| `income_pc` | Per capita personal income, 1976, current dollars | BEA SAINC1 |
| `oilgas_share` | Oil and gas extraction earnings / personal income, 1976; `oilgas_suppressed` = 1 where BEA suppresses the cell (set to 0) | BEA SAINC5S |
| `rep_share_1976` | Republican two-party House vote share, 1976 | MEDSL |
| `E1` | Composite automobile-dependence index of the rejected paper, rebuilt with real data: z(0.5 z(car_alone) + 0.2 z(commute_min) + 0.2 z(rural) + 0.1 z(vehicles_hh)). Not predetermined | ACS, Census |
| `E2` | z(gal_pc_1976). Predetermined | SEDS |
| `E3` | z(gas_exp_share_1976). Predetermined | SEDS, BEA |
| `E4` | z(first principal component of car_alone, commute_min, rural, vehicles_hh) | ACS, Census |
| `census_region`, `south`, `padd` | Census region; South dummy; EIA Petroleum Administration for Defense District | Census; EIA |
| `g4_nat`, `g13_nat`, `g26_nat` | Mean national retail regular gasoline price over the 4, 13, 26 weeks before election day, $/gal | EIA weekly (from Aug 1990) |
| `gW_nat` | Decay-weighted 26-week mean: weight on week k (k = 1 most recent) ∝ exp(−1.5 (k−1)/25) | EIA weekly |
| `dyoy_nat` | Mean of last 4 weeks minus mean of the same weeks a year earlier, $/gal | EIA weekly |
| `bls_6m`, `bls_3m`, `bls_oct`, `bls_dyoy` | May–Oct mean, Aug–Oct mean, October, and October year-on-year change of the BLS average price of unleaded regular, $/gal. Covers 1976–2026; correlation with the EIA weekly series 0.999 over 436 months | BLS APU000074714 |
| `gW_padd`, `g13_padd`, `g26_padd` | Same windows for the state's PADD regional price | EIA weekly (from May 1992) |
| `spr_draw_13w_mb` | Strategic Petroleum Reserve drawdown over the 13 weeks before the election, million barrels | EIA WCSSTUS1 |
| `gas_state`, `gas_state_real` | Average motor gasoline price in the state, election year, $/gal, including state taxes. MGTCD ($/MMBtu) × (MGTCB/MGTCP)/42 | EIA SEDS |
| `gas_state_real_lag4` | Same, four years earlier | EIA SEDS |
| `gal_pc` | Gasoline consumption per person in the election year | EIA SEDS |
| `tax_cpg` | State gasoline tax, cents per gallon. Only 1993, 1994, 2005–2024 | FHWA MF-205 |
| `unemp_oct` | State unemployment rate, October of the election year, seasonally adjusted, % | BLS LAUS (via FRED, `<ST>UR`) |
| `d_unemp_12m`, `d_unemp_48m` | Change in `unemp_oct` over 1 and 4 years, points | BLS LAUS |
| `income_pc_real` | Real per capita personal income (CPI-U index units) | BEA SAINC1 |
| `inc_growth`, `inc_growth_lag` | Real per capita personal income growth in the election year and in the year before, % | BEA SAINC1 |
| `infl_reg_12m` | All-items CPI inflation of the state's Census region, September/October year on year, % | BLS CUUR0x00SA0 |
| `deflator`, `*_real` | CPI-U factor to 2024 dollars; real versions of the price columns | BLS CPIAUCSL |

## data/clean/panel_district.csv — district × election year (version c)

House districts contested by both parties in t and t−4, with t and t−4 in the same redistricting plan (decade). `swing_c` = s_t × (dem_share − dem_share_lag). Mid-decade redistricting is not tracked, so this panel is a robustness check. Carries the state-level exposure, price and control columns used in estimation.

## Other clean files

| File | Content |
|---|---|
| `house_district.csv` | Votes by district and year, 1976–2026, with `contested`, `plan` and `source`. 2026 has its own `plan` because several states redrew districts in 2025–26 |
| `house_district_2026.csv` | 2026 district totals from the us-elections pipeline snapshot, with each state's status (official/unofficial), source URL and raw-file SHA-256 |
| `house_state.csv` | State aggregates and both swing versions, plus the definition of the rejected paper (`swing_old`) kept for the tests |
| `gas_election.csv` | All price windows by election year, 1976–2026 |
| `gas_state_year.csv` | SEDS state-year price, consumption and expenditure, 1960–2024 |
| `state_gas_tax.csv` | FHWA state gasoline tax rates |
| `state_exposure.csv` | Exposure measures and fixed covariates by state |
| `state_controls.csv` | Unemployment, income growth and regional inflation by state and election year |
| `weekly_energy.csv` | Weekly national and PADD prices and SPR stocks |
| `validation_clerk2022_vs_medsl.csv` | District-level comparison of the Clerk parser with MEDSL for 2022 |

# Validación de datos

Generado por `code/R/06_validation.R` el 30/12/2026.

## 1. Distritos por año

Todos los años de 1976 a 2024 tienen 435 distritos: correcto.

## 2. Totales nacionales frente al Clerk

| Año | Fuente del panel | R panel | D panel | R Clerk | D Clerk | Resultado |
|---|---|---|---|---|---|---|
| 2024 | Clerk 2024 | 74,390,864 | 70,571,330 | 74,390,864 | 70,571,330 | idénticos |

Clerk 2022 frente a MEDSL 2022, distrito a distrito: 435 distritos, NA con una diferencia en el reparto D/R mayor de 0,01 pp (Maine CD-2, error de MEDSL corregido en el panel).

Para 1976–2020 no hay una segunda fuente descargable en este entorno (Dataverse devuelve 429). Voto nacional de los dos partidos según MEDSL:

| Año | Votos D | Votos R | Cuota D |
|---|---|---|---|
| 1976 | 41,486,982 | 31,194,553 | 0.571 |
| 1978 | 29,129,018 | 24,373,365 | 0.544 |
| 1980 | 39,119,333 | 37,068,793 | 0.513 |
| 1982 | 35,110,427 | 27,544,250 | 0.560 |
| 1984 | 42,799,090 | 38,540,768 | 0.526 |
| 1986 | 32,338,351 | 26,407,309 | 0.550 |
| 1988 | 43,473,091 | 37,015,826 | 0.540 |
| 1990 | 32,397,736 | 27,402,044 | 0.542 |
| 1992 | 48,550,099 | 42,574,193 | 0.533 |
| 1994 | 31,543,828 | 36,325,817 | 0.465 |
| 1996 | 43,509,964 | 43,301,363 | 0.501 |
| 1998 | 31,399,829 | 31,875,196 | 0.496 |
| 2000 | 46,411,560 | 46,750,176 | 0.498 |
| 2002 | 33,612,973 | 37,131,495 | 0.475 |
| 2004 | 52,745,203 | 55,723,203 | 0.486 |
| 2006 | 42,082,167 | 35,674,701 | 0.541 |
| 2008 | 64,884,742 | 51,952,377 | 0.555 |
| 2010 | 38,940,558 | 44,594,059 | 0.466 |
| 2012 | 59,311,652 | 57,977,915 | 0.506 |
| 2014 | 35,368,841 | 39,926,530 | 0.470 |
| 2016 | 61,417,454 | 62,772,226 | 0.495 |
| 2018 | 60,454,544 | 50,752,541 | 0.544 |
| 2020 | 77,134,684 | 72,671,813 | 0.515 |
| 2022 | 51,280,463 | 54,227,994 | 0.486 |
| 2024 | 70,571,330 | 74,390,864 | 0.487 |
| 2026 | 67,320,506 | 50,332,203 | 0.572 |

## 3. Cobertura del panel estatal

panel_state.csv: 1200 filas (600 midterms, 600 presidenciales).

| Variable | Obs. no vacías | Primer año | Último año |
|---|---|---|---|
| padd | 1200 | 1980 | 2026 |
| is_midterm | 1200 | 1980 | 2026 |
| pres_is_dem | 1200 | 1980 | 2026 |
| pres_switch | 1200 | 1980 | 2026 |
| n_dist | 1200 | 1980 | 2026 |
| n_cont | 1200 | 1980 | 2026 |
| D_all | 1200 | 1980 | 2026 |
| R_all | 1200 | 1980 | 2026 |
| dem_share_all | 1200 | 1980 | 2026 |
| dem_share_all_lag | 1200 | 1980 | 2026 |
| swing_a | 1200 | 1980 | 2026 |
| D_cont | 1200 | 1980 | 2026 |
| R_cont | 1200 | 1980 | 2026 |
| dem_share_cont | 1182 | 1980 | 2026 |
| dem_share_cont_lag | 1183 | 1980 | 2026 |
| swing_b | 1168 | 1980 | 2026 |
| car_alone | 1200 | 1980 | 2026 |
| commute_min | 1200 | 1980 | 2026 |
| vehicles_hh | 1200 | 1980 | 2026 |
| no_vehicle | 1200 | 1980 | 2026 |
| college | 1200 | 1980 | 2026 |
| nh_white | 1200 | 1980 | 2026 |
| rural | 1200 | 1980 | 2026 |
| MGTCP | 1200 | 1980 | 2026 |
| MGTCV | 1200 | 1980 | 2026 |
| PAPRB | 1200 | 1980 | 2026 |
| TPOPP | 1200 | 1980 | 2026 |
| pers_income_musd | 1200 | 1980 | 2026 |
| income_pc | 1200 | 1980 | 2026 |
| oilgas_share | 1200 | 1980 | 2026 |
| oilgas_suppressed | 1200 | 1980 | 2026 |
| rep_share_1976 | 1200 | 1980 | 2026 |
| gal_pc_1976 | 1200 | 1980 | 2026 |
| gas_exp_share_1976 | 1200 | 1980 | 2026 |
| crude_bbl_pc_1976 | 1200 | 1980 | 2026 |
| E1 | 1200 | 1980 | 2026 |
| E2 | 1200 | 1980 | 2026 |
| E3 | 1200 | 1980 | 2026 |
| E4 | 1200 | 1980 | 2026 |
| census_region | 1200 | 1980 | 2026 |
| south | 1200 | 1980 | 2026 |
| bls_6m | 1200 | 1980 | 2026 |
| bls_3m | 1200 | 1980 | 2026 |
| bls_oct | 1200 | 1980 | 2026 |
| bls_dyoy | 1200 | 1980 | 2026 |
| spr_draw_13w_mb | 1100 | 1980 | 2026 |
| g4_nat | 900 | 1980 | 2026 |
| g13_nat | 900 | 1984 | 2026 |
| g26_nat | 900 | 1992 | 2026 |
| gW_nat | 900 | 1992 | 2026 |
| n_weeks_nat | 900 | 1992 | 2026 |
| dyoy_nat | 900 | 1992 | 2026 |
| deflator | 1200 | 1992 | 2026 |
| bls_6m_real | 1200 | 1992 | 2026 |
| bls_3m_real | 1200 | 1980 | 2026 |
| bls_oct_real | 1200 | 1980 | 2026 |
| g4_nat_real | 900 | 1980 | 2026 |
| g13_nat_real | 900 | 1980 | 2026 |
| g26_nat_real | 900 | 1992 | 2026 |
| gW_nat_real | 900 | 1992 | 2026 |
| g13_padd | 900 | 1992 | 2026 |
| g13_real_padd | 900 | 1992 | 2026 |
| g26_padd | 900 | 1992 | 2026 |
| g26_real_padd | 900 | 1992 | 2026 |
| gW_padd | 900 | 1992 | 2026 |
| gW_real_padd | 900 | 1992 | 2026 |
| gas_state | 1150 | 1992 | 2026 |
| gas_state_real | 1150 | 1992 | 2026 |
| gal_pc | 1150 | 1980 | 2024 |
| gas_state_real_lag4 | 1200 | 1980 | 2024 |
| tax_cpg | 550 | 1980 | 2024 |
| unemp_oct | 1200 | 1980 | 2026 |
| d_unemp_12m | 1150 | 1994 | 2024 |
| d_unemp_48m | 1200 | 1980 | 2026 |
| income_pc_real | 1150 | 1980 | 2024 |
| inc_growth | 1150 | 1980 | 2026 |
| inc_growth_lag | 1150 | 1980 | 2024 |
| infl_reg_12m | 1200 | 1980 | 2024 |

## 4. Diez estado-años recalculados desde el archivo crudo

Cuota demócrata recalculada directamente sobre `data/raw/medsl_house_tidytuesday/house.csv`, sin pasar por `01_house.R`.

| Estado | Año | Crudo | Panel | Coincide |
|---|---|---|---|---|
| RI | 1992 | 0.5087 | 0.5087 | sí |
| MT | 2006 | 0.3992 | 0.3992 | sí |
| SC | 1988 | 0.5557 | 0.5557 | sí |
| VT | 2010 | 0.6684 | 0.6684 | sí |
| OH | 2008 | 0.5249 | 0.5249 | sí |
| VA | 2006 | 0.4365 | 0.4365 | sí |
| MI | 2020 | 0.5067 | 0.5067 | sí |
| CA | 1994 | 0.4931 | 0.4931 | sí |
| MT | 2022 | 0.3931 | 0.3931 | sí |
| NC | 1998 | 0.4493 | 0.4493 | sí |


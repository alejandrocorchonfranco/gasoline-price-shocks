# Estado de la revisión

Leyenda: [ ] pendiente · [~] en curso · [x] hecha · [!] bloqueada

## Fase A: entorno
[x] A1 Red, claves, R, paquetes, LaTeX y setup script (§3)
[x] A2 revision/REVIEWS.md con la carta y los comentarios (§9)

## Fase B: datos
[x] B1 House 1976–2026: descarga, limpieza y versiones (a), (b) y (c) del ΔV, con tests
[x] B2 Precios de gasolina: EIA semanal, PADD, BLS anterior a 1990, SEDS estatal, impuestos FHWA y CPI
[x] B3 Exposición E1–E4 y covariables de confusión
[x] B4 Controles BLS LAUS y BEA reales
[x] B5 SPR real
[x] B6 Panel, codebook, xlsx e informe de validación

## Fase C: econometría
[x] C1 ANALYSIS_PLAN.md (commit antes de estimar)
[x] C2a Modelo de referencia, PADD con efecto principal y variación estatal
[x] C2b Robustez: confusores, E2–E4, versiones del ΔV y leave-one-election-out
[x] C2c Inferencia: wild bootstrap, aleatorización, test de igualdad y MDE
[x] C2d Curva de especificación
[x] C3 Tablas, macros.tex, figuras y RESULTS_MEMO.md → PUNTO DE CONTROL CON EL USUARIO
[ ] C4 Código antiguo a code/legacy y README

## Fase D: paper
[ ] D1 Plan de cambios mínimos, sección por sección (revision/EDIT_PLAN.md)
[ ] D2.1 Teoría y comentario 1
[ ] D2.2 Multinivel y comentario 2
[ ] D2.3 Lenguaje causal e identificación, comentario 3
[ ] D2.4 Notación, acrónimos y edición, comentario 4
[ ] D2.5 Confusores, comentario 5
[ ] D2.6 Efectos principales y marginales, comentario 6
[ ] D2.7 Abstract, introducción y discusión alineados con los resultados nuevos
[ ] D2.8 Bibliografía verificada en Crossref
[ ] D3 Skill wording y control de estilo automático
[ ] D4 Compilar, latexdiff, reproducibilidad, RESPONSE_TO_REVIEWERS.md y entrega

## Registro
- 2026-12-26 A2: creado revision/REVIEWS.md a partir de §9 de LOOP_PROMPT.md.
- 2026-12-26 A1 (parcial): entorno 'gasoline-price-shocks' creado con los 15 hosts; esta sesión ya lo usa. R 4.3.3, texlive, latexmk y latexdiff instalados por apt. Paquetes R: apt para data.table, readxl, httr2, jsonlite, marginaleffects, ggplot2, patchwork, sandwich, lmtest, renv, testthat y writexl; CRAN para fixest, modelsummary y fwildclusterboot.
- Claves: el usuario no tiene cuentas y no se crean en su nombre. BEA se descarga por bulk (apps.bea.gov/regional/zip/SAINC.zip, sin clave). La API de Census exige clave, así que el ACS se descarga del summary file masivo de www2.census.gov (sin clave). EIA (XLS), FRED (CSV) y BLS (API v1, o download.bls.gov) no necesitan clave.
- 2026-12-30 A1 terminada. Setup script guardado en el entorno 'gasoline-price-shocks' (aprobado por el usuario). Queda sin probar hasta que arranque una sesión nueva en ese entorno. fwildclusterboot 0.14.3 y summclust se instalan desde GitHub (s3alfisc) porque ya no están en CRAN. Versiones en code/R/PACKAGE_VERSIONS.txt. El renv.lock se generará en C4, cuando exista el código R (renv::snapshot detecta los paquetes usados).
- 2026-12-30 B1 BLOQUEADA. dataverse.harvard.edu devuelve 429 a todas las peticiones (6 intentos en unos 21 minutos). El clasificador de permisos rechazó descargar la réplica de MEDSL de TidyTuesday (1976–2022) y las estadísticas del Clerk (2024, 2022). Necesita autorización del usuario. 2026 no está publicado ni en MEDSL (llega a 2024) ni en el Clerk (solo statistics2024.pdf).
- 2026-12-30 B2 (parcial): descargados los XLS semanales de EIA (nacional y PADD R10–R50), el SPR de EIA y, de FRED, APU000074714, CPIAUCSL, el CPI regional (CUUR0100–0400SA0) y GASREGW. Cada carpeta tiene su SOURCE.txt. Pendientes: SEDS estatal, FHWA MF-121T y la limpieza en R.
- 2026-12-30 B1 hecha para 1976–2024. El usuario autorizó descargar la réplica de MEDSL de TidyTuesday (1976–2022, versión 20230706) y las estadísticas del Clerk (2022 y 2024).
  - code/R/lib_clerk.R: parser de los PDF del Clerk. code/R/01_house.R: limpieza. Salidas: data/clean/house_district.csv (10.875 filas, 435 distritos cada año), house_state.csv y validation_clerk2022_vs_medsl.csv.
  - Medida de voto: votos de las líneas D y R, sin fusiones ni write-ins. El DFL de Minnesota y el NPL de Dakota del Norte cuentan como D; el código original los excluía (otro error de la versión rechazada).
  - Validación: el Clerk 2022 coincide con MEDSL 2022 en 434 de 435 distritos (gap < 0,01 pp). El restante es ME-2, donde MEDSL pega la nota al pie a los votos; corregido con la tabla de recapitulación del Clerk. Los totales nacionales del Clerk 2024 coinciden exactamente (R 74.390.864; D 70.571.330).
  - TX 1996 (13 distritos) y TX 2006 (4): elecciones de noviembre ordenadas por tribunales, que MEDSL codifica como especiales. Se usa la vuelta de noviembre.
  - Versiones del ΔV: (a) todos los distritos; (b) distritos disputados en t, comparados con los disputados en t−4; (c) panel de distritos con `plan` (década de redistritación), que se construirá en B6.
  - Desviación del plan: el test |ΔV_b| ≤ 0,5 no se cumple por causas reales. Son cambios de composición, como AR 1980, donde solo 1 de 4 distritos está disputado. Lo sustituye un test de la firma del error: el sd del swing en años con cambio de presidencia es menor que 1,5 veces el de los demás años. tests/testthat/test_house.R: 10/10 tests pasan.
  - 2026: no está publicado por MEDSL ni por el Clerk. Se ha preguntado al usuario.
- 2026-12-30 B2 hecha. code/R/02_prices.R genera:
  - data/clean/gas_election.csv: ventanas de 4, 13 y 26 semanas, ponderada y variación interanual, para el precio nacional EIA (desde 1990) y los cinco PADD (desde 1992); media BLS mayo–octubre de 1976 a 2026; drenaje del SPR en 13 semanas; versiones reales en dólares de 2024 (CPI-U).
  - data/clean/weekly_energy.csv, gas_state_year.csv (SEDS 1960–2024: precio estatal en $/gal con impuestos, galones y gasto per cápita) y state_gas_tax.csv (FHWA MF-205: solo 1993, 1994 y 2005–2024).
  - Validación: EIA semanal frente a BLS mensual en 436 meses solapados, correlación 0,9989 y diferencia media −0,039 $. Justifica usar BLS como serie homogénea para 1976–2024.
  - Pesos de la media ponderada: k = 1 es la semana más reciente. La ecuación (2) del paper rechazado tenía los pesos al revés respecto al código. Hay que corregirla en D2.4.
  - Desviación del plan: FHWA no tiene la serie de impuestos de 1976–1992 ni de 1995–2004 en formato legible. La especificación de variación estatal usará el precio de SEDS (que incluye impuestos); los impuestos quedan como robustez para 2005–2024.
  - code/R/00_download.R descarga lo que no está en git (Complete_SEDS.csv, 86 MB, en .gitignore) y verifica los SHA-256: todo OK.
- 2026-12-30 B3 hecha. code/R/03_exposure.R genera data/clean/state_exposure.csv (50 estados).
  - E1: el índice compuesto del paper con datos reales. Componentes: car alone (ACS 2017–21, B08301, sin teletrabajadores), minutos de desplazamiento (B08013/B08301), rural (Census 2010) y vehículos por hogar (B08201, "4 o más" contado como 4). No es predeterminado.
  - E2: galones per cápita en 1976 (SEDS). E3: gasto en gasolina sobre renta personal en 1976 (SEDS/BEA). Ambos son predeterminados.
  - E4: primer componente principal de los cuatro componentes de E1.
  - Covariables: renta per cápita en 1976 (BEA SAINC1), rural, % universitarios y % blancos no hispanos (ACS), peso de la extracción de petróleo y gas en la renta en 1976 (BEA SAINC5S; 3 estados con dato suprimido se ponen a 0 con flag), crudo per cápita en 1976 (SEDS PAPRB), región Census y Sur, y PADD.
  - Correlaciones: E1–E3 0,66, E2–E3 0,82, E3–renta −0,68 y E1–rural 0,60. Confirma lo que dice el revisor en el comentario 5: la exposición está muy correlacionada con renta y ruralidad.
  - El car alone real de NY es 0,568, frente al 0,657 escrito a mano en el código antiguo.
  - Desviación del plan: las estadísticas del Clerk de 1976 son un PDF escaneado sin texto. Para el partidismo base se usa el voto republicano a la Cámara en 1976 (rep_share_1976) en lugar del voto presidencial.
  - El SAEMP25 del BEA no está en descarga masiva; en su lugar se usan las ganancias del sector petróleo y gas de SAINC5S.
- 2026-12-30 B4 hecha. code/R/04_controls.R genera data/clean/state_controls.csv (estado × año electoral, 1976–2026).
  - Desempleo: BLS LAUS desestacionalizado, octubre del año electoral (la semana de la encuesta es anterior a la votación), con variación a 12 y 48 meses. Se descarga desde FRED (series <ST>UR) porque download.bls.gov exige un User-Agent con email y no se ha usado el del usuario.
  - Renta: crecimiento real de la renta personal per cápita del BEA SAINC1, deflactada con el CPI-U, en el año electoral y en el anterior. 2026 aún no está publicado.
  - Inflación regional: CPI-U de la región Census, variación interanual de septiembre u octubre. Antes de 1987 la serie es bimestral o trimestral, pero uno de esos dos meses siempre está.
  - Sustituye los controles simulados (media nacional más ruido) del código rechazado.
- 2026-12-30 B5 hecha. El SPR real de la EIA (WCSSTUS1) está en data/clean/weekly_energy.csv: 2.308 semanas, del 20-08-1982 al 18-12-2026, con 4 huecos de 2 a 4 semanas. El drenaje de las 13 semanas previas a cada elección está en gas_election.csv. Se ha eliminado la serie calibrada anterior a 1982. Las regresiones del SPR se rehacen en C2 y se decide entonces si pasan a un apéndice.
- 2026-12-30 B6 hecha. Fase B de datos cerrada.
  - code/R/05_panel.R genera data/clean/panel_state.csv: 1.150 filas, 550 de midterms (11 ciclos, 1982–2022) y 600 de presidenciales (12 ciclos, 1980–2024). También panel_district.csv (versión c, 4.418 distrito-años) y output/corchon_gasoline_elections_data.xlsx.
  - data/CODEBOOK.md describe todas las variables.
  - revision/DATA_VALIDATION.md (code/R/06_validation.R):
    - 435 distritos cada año;
    - Clerk 2024 idéntico al recuento nacional;
    - Clerk 2022 frente a MEDSL coincide salvo ME-2;
    - 10 de 10 estado-años recalculados desde el archivo crudo coinciden;
    - la cuota D nacional por año es coherente (0,465 en 1994, 0,541 en 2006, 0,544 en 2018).
  - code/R/00_run_all.R ejecuta todo el pipeline y los tests (10/10). Una segunda ejecución deja data/clean byte a byte igual.
  - Los precios PADD y semanales EIA solo existen desde 1992 y 1990. Antes de 1992 se usa bls_6m.
- 2026-12-30 B1, ampliación a 2026. El usuario pidió una fuente distinta del Clerk y eligió un repositorio de GitHub (opción desaconsejada frente a Wikipedia o los Secretarios de Estado).
  - El repositorio Naman4561/us-election-results-pipeline solo trae código. Los resultados se leen de su API pública (us-elections.amazonlightsail.com/api/national), host que el usuario aprobó añadir al entorno. Su código no se ha ejecutado.
  - Snapshot congelado en data/raw/house2026_uselections/national.json. A la fecha de descarga hay 47 estados oficiales y 3 provisionales (IN, MT, NH). Cada estado lleva la URL de su fuente oficial y el hash del archivo original.
  - code/R/01b_house2026.R genera house_district_2026.csv: 435 distritos. FL-10 no estaba en la papeleta; se descartan las segundas vueltas de LA-5 y LA-6 de diciembre. Se usa la clasificación DEM/REP del propio repositorio, que en CT suma las líneas de fusión de cada candidato (pequeña diferencia de definición con años anteriores).
  - Voto nacional 2026: D 67.320.506, R 50.332.203 (cuota D 0,572). Swing mediano del partido de la oposición +8,3 pp. Alaska queda en 0,14 D por un independiente con 119.899 votos.
  - En 01_house.R, 2026 tiene `plan` propio por los redistritajes de 2025–26, así que no entra en el panel de distritos (c).
  - Panel estatal: 1.200 filas (600 de midterms, 12 ciclos de 1982 a 2026). 2026 no tiene inc_growth (el BEA aún no lo ha publicado); se tratará en C1.
  - Se propone que la muestra principal llegue a 2024 y que 2026 entre como robustez marcada como no oficial. Decisión en C1.
- 2026-12-30 C1 hecha: revision/ANALYSIS_PLAN.md subido antes de estimar.
  - Modelo preferido según los criterios: M3, el cambio del precio estatal SEDS con efectos fijos de estado y año. M1, el nacional × exposición, queda como referencia.
  - Exposición preferida: E3, el gasto en gasolina sobre la renta en 1976. Variable dependiente preferida: swing_a. Muestra principal: midterms 1982–2022; 2026 como robustez.
  - El plan deja constancia de los resultados que ya se vieron en el diagnóstico.
- 2026-12-30 C2a hecha con code/R/07_main.R; resultados en output/estimates/main.{rds,csv}. Errores agrupados por estado; muestras hasta 2024.
  - Midterms, 1982–2022:
    - M1, nacional × E3: β = +0,0058 (EE 0,0047; p = 0,22). Coincide con el diagnóstico.
    - M2, PADD (1994–2022): interacción +0,0072 (p = 0,15); efecto principal +0,015 (p = 0,52).
    - M3, Δln del precio estatal: θ = +0,278 (EE 0,104; p = 0,010). El signo es POSITIVO: si el precio del estado sube un 10 % más que en el resto, el partido del presidente gana 2,8 pp. Dentro de un año, la desviación típica de ΔlnP es solo 0,038, así que una desviación típica equivale a ≈ +1,0 pp.
    - M3b: interacción con E3 −0,0006 (p = 0,97).
  - Presidenciales: todo es nulo. M1 +0,0003 (p = 0,95); M3 −0,048 (p = 0,63); M3b, interacción +0,022 (p = 0,10).
  - Ningún resultado es compatible con un castigo al presidente por la gasolina. El θ positivo de M3 en midterms no se ajusta a la teoría. Puede deberse a que el precio relativo del estado sube con los impuestos estatales o con los shocks de los estados productores. La robustez de C2b (excluir productores, región × año, tendencias) y la aleatorización de C2c dirán si aguanta. El preferido no cambia: los criterios son previos.
  - Desviación de nombres: estimación principal en 07_main.R. La curva de especificación irá en 10_spec_curve.R, no en 07.
- 2026-12-30 C2b hecha con code/R/08_robustness.R; resultados en output/estimates/robustness.csv (103 filas más leave-one-out).
  - **M3 en midterms:** el signo es positivo en las 21 variantes (0,08 a 0,38).
    - Es significativo al 5 % en la mayoría: año × cada covariable salvo south, tendencias, sin productores, E3 × partido, ponderado, sin controles, subidas en la asimetría.
    - Pierde significación con year × south (0,18; p = 0,13), con todas las covariables (0,18; p = 0,14), con región × año (0,22; p = 0,13) y con el control de impuestos (0,20; p = 0,17; solo 6 ciclos con datos FHWA). En la versión (b) queda en 0,15 (p = 0,06) y en la (c), por distrito, en 0,08 (p = 0,25).
    - Leave-one-out: entre 0,22 y 0,35; p máximo 0,06.
    - Conclusión: el efecto positivo es estable en el signo, pero frágil cuando se compara solo dentro de cada región: los efectos fijos de región o Sur × año lo reducen a ≈ 0,2.
  - **M1 en midterms:** β es positivo en todas las variantes (0,002 a 0,020).
    - Casi siempre es no significativo.
    - Sale significativo al excluir productores (0,012; p = 0,005), ponderado por votos (0,012; p = 0,004) y con la versión (c) por distrito (0,013; p < 0,001).
    - Asimetría: subidas +0,013 (p = 0,11), bajadas −0,014 (p = 0,26).
    - Con 2026: 0,0057 (p = 0,24).
  - **Presidenciales:** todo nulo y en torno a cero, salvo E2 (0,006; p = 0,049), las subidas en M1 (0,008; p = 0,04) y la versión (c) en M1. Ninguno es negativo y significativo.
  - **Para el memo:** ninguna de las 103 estimaciones apoya el castigo, que exige un signo negativo. Donde hay señal, el signo es el contrario: con la gasolina cara, el partido del presidente obtiene un resultado algo mejor en los estados más expuestos o donde el precio sube más. La inferencia de C2c decidirá si esto sobrevive con pocos ciclos.
- 2026-12-30 C2c hecha con code/R/09_inference.R (unos 10 minutos); resultados en output/estimates/inference.csv y equality.csv.
  - **M1 en midterms:** β = 0,0058.
    - Valores p: 0,22 agrupado por estado, 0,24 en dos dimensiones, 0,24 con el wild bootstrap Webb y 0,24 en la aleatorización del precio entre años.
    - IC del bootstrap: [−0,004; 0,016].
    - MDE: 0,013 (por dólar y por desviación típica de E3). El estudio podría detectar un efecto de 1,3 pp por dólar en un estado una desviación típica más expuesto, y lo descarta en la dirección del castigo: el IC de castigo empieza en −0,004.
  - **M3 en midterms:** θ = 0,278.
    - Valores p: 0,010 por estado, 0,043 en dos dimensiones, 0,015 con el bootstrap y 0,009 en la aleatorización dentro de cada año.
    - IC del bootstrap: [0,05; 0,50].
    - MDE: 0,29, que con una desviación típica dentro del año de 0,038 equivale a ≈ 1,1 pp.
  - **Presidenciales:** M1 p ≈ 0,95 con todos los métodos; M3 p ≈ 0,60–0,64.
  - **Test de igualdad** (modelo apilado, errores por estado):
    - M1: diferencia 0,0055 (F = 0,60; p = 0,44).
    - M3: diferencia 0,325 (F = 3,81; p = 0,057).
    - Este F lo calcula el código. Sustituye al F = 0,12 de la versión rechazada, que no lo calculaba.
- 2026-12-30 C2d hecha con code/R/10_spec_curve.R. Resultados en output/estimates/spec_curve.csv; figura en Figures/FigureA1_spec_curve.{pdf,png}.
  - 272 especificaciones por muestra: 256 de M1 (exposición × ventana × variable dependiente × controles × efectos fijos × tendencias) y 16 de M3.
  - Los efectos se expresan en puntos de voto. En M1, por dólar y por desviación típica de E. En M3, por desviación típica dentro del año de ΔlnP.
  - Midterms:
    - M1: mediana +0,33 pp (p10 −0,23; p90 +0,78). El 18 % de los coeficientes son negativos, ninguno significativo; el 4 % son positivos y significativos.
    - M3: mediana +0,79 pp. Todos positivos; el 31 % son significativos.
  - Presidenciales:
    - M1: mediana +0,36 pp. El 38 % son negativos, ninguno significativo; el 12 % son positivos y significativos.
    - M3: mediana −0,10 pp. Ninguno es significativo.
  - Ninguna de las 544 especificaciones es negativa y significativa.
  - Corregido un error en la primera versión del script: tomaba como coeficiente el primero de la tabla, que con controles era d_unemp_12m.
- 2026-12-30 C3 hecha con code/R/11_outputs.R.
  - Tablas en output/tables/: 1 descriptivos, 2 principal, 3 confusores, y en el apéndice A1 robustez, A2 exposición y ventanas, A3 inferencia, A4 SPR.
  - output/macros.tex con 101 macros. Figures/Figure1–3 y FigureA1, en PDF y PNG.
  - revision/RESULTS_MEMO.md con la elección del modelo y la recomendación del enfoque A (resultado nulo).
  - Desviaciones:
    - las tablas se escriben con un writer booktabs propio, porque tinytable 0.20 no carga con modelsummary 2.6 en este entorno (modelsummary se usa con salida dataframe);
    - SPR con errores Newey-West (13 rezagos);
    - las tablas compilan con pdflatex.
  - 00_run_all.R incluye ya los pasos 07 a 11.
  - **PUNTO DE CONTROL:** loop parado a la espera de que el usuario valide el modelo y el enfoque y diga la revista.

## 31/12/2026: fase D

- Paper reescrito con la tesis invertida: la asociación nacional existe, falta el gradiente por exposición.
- `12_edge.R` añadido. Pipeline completo ejecutado y 10 tests en verde.
- C4 hecho (`code/legacy/`). Hechos también la respuesta al revisor, la comprobación de referencias, el diff y el PDF.
- Pendiente del usuario: elegir revista, leer entero Kim y Yang (2022) y comprobar Harbridge et al. (2016).
- A petición del usuario, `output/.tex` vuelve a su pregunta: castigo a la gasolina cara y accountability en midterms. La versión anterior queda en `output/version_pocketbook/`.

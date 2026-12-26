# Prompt del loop: revisión completa del paper (post-reject APR-26-094)

Cómo lanzarlo, desde una sesión con este repositorio:

```
/loop Sigue las instrucciones de revision/LOOP_PROMPT.md. Lee revision/STATUS.md, haz la siguiente tarea pendiente y actualiza el estado.
```

Sin intervalo: el loop marca su propio ritmo. Cada iteración hace una tarea, la registra y programa la siguiente.

---

## 0. Objetivo

Rehacer el paper "Do Voters Punish Gasoline Price Shocks? Evidence from U.S. House Elections" desde cero en la parte empírica y con los mínimos cambios de texto posibles:

1. Reconstruir toda la base de datos con fuentes oficiales y reales, ampliada a las últimas elecciones (presidenciales de 2024 y midterms de 2026).
2. Rehacer el modelo econométrico en R y elegir el mejor modelo con criterios fijados antes de ver resultados.
3. Reescribir `output/.tex` con los cambios mínimos necesarios. Cada comentario del revisor debe quedar resuelto y el texto debe cumplir las reglas de la skill `wording`.

Idioma: el paper va en inglés. Este archivo, `STATUS.md` y los mensajes al usuario van en español.

## 1. Reglas que no se rompen

- **Cero datos inventados.** No se permiten series "calibradas", ruido aleatorio ni imputaciones sin documentar. Si una serie no se puede descargar de su fuente oficial, la iteración se detiene, se anota el bloqueo en `STATUS.md` y se avisa al usuario. Prohibido sustituirla por una aproximación.
- **Ninguna cifra escrita a mano en el `.tex`.** Todos los números del texto salen de `output/macros.tex`, generado por R (`\newcommand{\bMid}{-0.005}` y similares), y las tablas se incluyen con `\input{}` desde `output/tables/`.
- **Resultado honesto.** Si el efecto es nulo, el paper pasa a ser un resultado nulo bien identificado. No se buscan especificaciones hasta "encontrar" significatividad (ver §5.3).
- **Verificación antes de citar.** Cada referencia nueva o existente se verifica (DOI, revista, año y páginas) contra Crossref. Una referencia que no se puede verificar no entra.
- **Git.** Se trabaja en la rama `claude/quirky-newton-hlals3`. Hay un commit por tarea terminada, con push al final de cada iteración. Nada de PR salvo que el usuario la pida.
- **Datos crudos inmutables.** Lo descargado va a `data/raw/<fuente>/` junto con un `SOURCE.txt` que recoge la URL, la fecha de descarga y el hash SHA-256. El código nunca edita `data/raw`.

## 2. Contexto ya diagnosticado (sesión padre, verificado)

1. **Error en la variable dependiente** (`code/corchon_gasoline_elections_CODE.py:395-397`). El retardo `pres_share_lag4` mide el voto del partido que gobernaba en t−4, no el del partido que gobierna en t. En los 10 de 16 ciclos con cambio de partido en la Casa Blanca, el swing resulta ser ≈ 1 − D_t − D_{t−4}, que es un nivel partidista. Con el swing bien calculado, s_t·(D_t − D_{t−4}) con s_t = +1 si el presidente en t es demócrata y −1 si es republicano, se obtiene β ≈ +0,005 (p = 0,21) en midterms y +0,001 (p = 0,82) en presidenciales. El resultado publicado era un artefacto.
2. **Controles simulados** (líneas 494-495). El desempleo y la renta estatales son la media nacional más ruido, aunque el paper dice "calibrated to BLS LAUS/BEA".
3. **Elecciones de 1974–1990 sintéticas** (línea 422), igual que el precio de la gasolina anterior a 1990.
4. **El F = 0,12 (p = 0,73) no lo calcula el código.** La Tabla 2 no coincide con `output/key_numbers.txt`.
5. **Índice de exposición** con pesos arbitrarios (0,5/0,2/0,2/0,1) y valores escritos a mano sin fuente verificable.
6. **Especificación PADD sin el efecto principal del precio regional** (líneas 579 y 592). Ese precio varía dentro de cada año y los efectos fijos de año no lo absorben. En esa especificación, el comentario 6 del revisor tiene razón.
7. Con el swing original, añadir car share × año hace caer β a −0,010 (p = 0,62). El comentario 5 del revisor también tiene razón.

Los comentarios completos del revisor y del editor están en `revision/REVIEWS.md`. Si ese archivo no existe, se crea en la tarea A2 a partir de §9.

## 3. Entorno (tarea A1)

**Red.** Hacen falta estos hosts, que hoy están bloqueados. Al empezar, llama a `get_environment` y, si faltan, propón con `update_environment` añadir exactamente estos:

`www.eia.gov`, `api.eia.gov`, `fred.stlouisfed.org`, `api.stlouisfed.org`, `api.bls.gov`, `download.bls.gov`, `apps.bea.gov`, `api.census.gov`, `www2.census.gov`, `dataverse.harvard.edu`, `www.fhwa.dot.gov`, `clerk.house.gov`, `api.crossref.org`, `cloud.r-project.org`, `electionlab.mit.edu`.

Para las claves de API (EIA, BEA, Census y FRED, todas gratuitas) usa `request_credential` con el host correspondiente. Las claves nunca se pegan en el chat ni en el código.

Si el usuario rechaza algún host, anota qué queda bloqueado y para el loop.

**R.** Instala R con `apt-get install -y r-base r-base-dev` (los mirrors de Ubuntu están permitidos) y los paquetes desde CRAN o, si CRAN falla, con `r-cran-*` por apt o con conda-forge.

Paquetes: `fixest`, `data.table`, `readxl`, `httr2`, `jsonlite`, `modelsummary`, `marginaleffects`, `fwildclusterboot`, `ggplot2`, `patchwork`, `sandwich`, `lmtest`, `tidycensus`, `blsAPI` (o llamadas directas a la API de BLS) y `renv`. Congela las versiones con `renv::snapshot()` en `renv.lock`.

**LaTeX.** Instala `texlive-latex-extra`, `texlive-fonts-recommended` y `latexmk` por apt. El paper tiene que compilar sin errores ni referencias indefinidas.

Cuando esta tarea funcione, guarda los pasos de instalación como setup script del entorno, siguiendo las instrucciones de `update_environment`.

## 4. Fase B: base de datos (R, `code/R/01_*.R` a `code/R/04_*.R`)

Pipeline reproducible con `Rscript code/R/00_run_all.R`. Cada script lee de `data/raw` y escribe en `data/clean`.

### B1. Elecciones a la Cámara

- **Fuente principal:** MIT Election Data and Science Lab, *U.S. House 1976–2024*, Harvard Dataverse, doi:10.7910/DVN/IG0UN2 (descarga la versión más reciente y anota cuál es).
- **2026:** comprueba si MEDSL ya publicó 2026. Si no, la alternativa aceptable son los resultados oficiales certificados de cada estado (Secretary of State o State Board of Elections), con la URL de cada estado registrada en `data/raw/house2026/SOURCES.csv`, o las *Statistics of the Congressional Election* del Clerk of the House si ya están publicadas.
  - Nada de recuentos de medios (AP, NYT) ni de Wikipedia sin autorización del usuario.
  - Si a 2026 le faltan estados, para y pregunta al usuario: puede subir un CSV a `data/raw/house2026/` o aceptar que el paper llegue a 2022 con 2026 en un apéndice.
- **Filtros:** elección general, sin especiales ni segundas vueltas. Hay que resolver las particularidades de cada estado: fusión de partidos en NY y CT (sumar las líneas del mismo candidato), sistema top-two en CA y WA (dos candidatos del mismo partido), segunda vuelta de LA (sistema de *jungle primary* antes de 2008 y desde 2026) y votación preferente de ME y AK.
- **Distritos sin oposición.** Este es el origen de los swings extremos. Construye tres versiones de la variable dependiente:
  - (a) agregado estatal de todos los distritos;
  - (b) agregado estatal solo con distritos disputados por los dos partidos en t y en t−4;
  - (c) un panel a nivel de distrito con distritos disputados, agrupando por plan de distritación, porque el redistricting de 1992, 2002, 2012 y 2022 rompe la continuidad.
  - Ninguna versión debe recortar observaciones por el valor de la variable dependiente: se elimina el filtro |ΔV| > 0,80.
- **Variable dependiente correcta:** ΔV_{s,t} = s_t·(D_{s,t} − D_{s,t−4}), comparando con la elección anterior del mismo tipo. Añade un test unitario (`tests/testthat`) que compruebe que, en años sin cambio de partido en la presidencia, coincide con la definición original, y que en años con cambio no hay swings con |ΔV| > 0,5 en la versión (b).
- **Muestra:** midterms de 1978 a 2026 (el swing de 1978 necesita 1974, y MEDSL empieza en 1976, así que la muestra real de midterms va de 1982 a 2026) y presidenciales de 1980 a 2024 (el swing de 1980 necesita 1976). Las cifras de cobertura de cada serie se documentan en el codebook.

### B2. Precios de la gasolina

- **Semanal nacional y por PADD:** EIA, *Weekly Retail Gasoline and Diesel Prices*, regular de todas las formulaciones (EMM_EPMR_PTE_NUS_DPG y R10 a R50). La serie semanal nacional empieza en agosto de 1990 y la de PADD en mayo de 1992.
- **Antes de 1990:** BLS, precio medio de la gasolina normal sin plomo, APU000074714, mensual desde 1976. Hay que documentar el empalme. La versión anterior usaba una serie inventada para esos años, que se elimina.
- **Estatal:** EIA SEDS, precios y gasto en gasolina por estado (anual). Junto con los impuestos estatales sobre combustible (FHWA *Highway Statistics*, tabla MF-121T o MF-205), da variación dentro de cada ciclo entre estados. Es la respuesta de fondo al problema de tener solo 8 shocks.
- **Deflactor:** CPI-U (BLS, CUUR0000SA0). Todo precio se expresa en dólares reales de un año base que se declara.
- **Ventanas previas a la elección:** 4, 13 y 26 semanas, y la media ponderada con decaimiento. La fórmula del `.tex` debe coincidir con la del código: comprueba la ecuación (2), que no coincide con el `np.linspace` del código.

### B3. Exposición al precio (respuesta al comentario 5)

Medidas predeterminadas, observadas antes de la muestra o mantenidas fijas:

- **E1:** el índice compuesto actual, reconstruido con datos reales. ACS B08301 (car, truck or van, drove alone), B08303 o B08136 (tiempo de desplazamiento), Census urban/rural (decenal) y ACS B08201 o B25044 (vehículos por hogar). Año base declarado y fuente por componente.
- **E2:** consumo de gasolina per cápita (EIA SEDS o FHWA MF-21), medido en un año previo a la muestra.
- **E3:** gasto en gasolina como porcentaje de la renta personal (SEDS / BEA SAINC1). Es la medida más cercana al mecanismo teórico.
- **E4:** el primer componente principal de los cuatro componentes de E1, en lugar de los pesos arbitrarios.
- **Covariables de confusión** a nivel estatal, fijadas en el año base: renta per cápita, % rural, % con título universitario, % población blanca, % de empleo en minería y extracción de petróleo y gas (BEA SAEMP25), producción de crudo per cápita (EIA), dummy de región Sur (Census) y voto presidencial del partido republicano en la elección base.

### B4. Controles económicos reales

- Desempleo estatal: BLS LAUS (`LASST{fips}0000000000003`), medido en septiembre u octubre del año electoral.
- Renta personal real per cápita: BEA SAINC1 o SARPI. Su crecimiento se mide en el año previo a la elección.
- Inflación general (CPI) nacional, absorbida por los efectos fijos de año. Si se puede, añade el CPI regional (BLS CUUR0100SA0 a CUUR0400SA0) para separar la gasolina de la inflación general. Esto responde al comentario 1.

### B5. SPR

EIA WCSSTUS1 (semanal desde 1982), con datos reales únicamente. Si se mantiene la sección del SPR, se rehace en R. Si no aporta, pasa a un apéndice; decide con el criterio de "mínimos cambios" y anótalo.

### B6. Salidas de la fase B

- `data/clean/panel_state.csv` y `data/clean/panel_district.csv`.
- `data/clean/weekly_energy.csv`.
- `data/CODEBOOK.md`: cada variable con su definición, unidades, fuente, serie, cobertura y transformación.
- `output/corchon_gasoline_elections_data.xlsx`, regenerado.
- Un informe de validación (`revision/DATA_VALIDATION.md`) que compruebe:
  - el voto nacional a la Cámara por año frente a las cifras del Clerk;
  - el número de distritos por año (435);
  - la cobertura de cada serie;
  - un muestreo de 10 estado-años revisados a mano frente a la fuente.

## 5. Fase C: econometría en R (`code/R/05_*.R` en adelante)

### C1. Plan de análisis fijado antes de mirar resultados

Antes de estimar nada con los datos nuevos, escribe `revision/ANALYSIS_PLAN.md` y haz commit. Debe recoger:

- **Modelo de referencia:**

  ΔV_{s,t} = α_s + λ_t + β·(Gas_t × E_s) + X_{s,t}'γ + ε_{s,t}

  Hay que explicar por qué Gas_t y E_s no aparecen como términos separados: los absorben λ_t y α_s, respectivamente. Esto responde al comentario 6.
- **Especificación PADD:**

  ΔV_{s,t} = α_s + λ_t + β·(Gas_{r(s),t} × E_s) + δ·Gas_{r(s),t} + X'γ + ε

  Aquí el efecto principal del precio regional sí se incluye, porque varía dentro del año.
- **Especificación con variación estatal:** el precio o el impuesto estatal Gas_{s,t}, solo o interactuado con E_s, con efectos fijos de estado y de año. Es la mejor identificada.
- **Criterios para elegir el modelo preferido**, en este orden:
  1. variable dependiente bien definida;
  2. identificación más creíble, con más variación independiente en el precio;
  3. controles con datos reales;
  4. inferencia válida con pocos clusters;
  5. parsimonia.

  Prohibido usar el valor p o el signo de β como criterio.
- **Robustez prerregistrada:**
  - covariables de B3 × efectos fijos de año (cada una por separado y todas juntas);
  - efectos fijos de región Census × año;
  - tendencias lineales por estado;
  - E1 a E4;
  - ventanas de 4, 13 y 26 semanas y ponderada;
  - versiones (a), (b) y (c) de la variable dependiente;
  - asimetría al alza y a la baja;
  - excluir estados productores de petróleo;
  - leave-one-election-out;
  - E_s × partido del presidente, para controlar el realineamiento rural.
- **Inferencia:**
  - errores agrupados por estado;
  - wild cluster bootstrap (Webb, con `fwildclusterboot`);
  - errores de Conley o agrupados por estado y año;
  - inferencia por aleatorización permutando los precios entre años (exacta si es posible), que es la respuesta al problema de tener T pequeño.
- **Test de igualdad entre midterms y presidenciales:** modelo apilado con interacciones completas y errores agrupados por estado. Lo calcula el código y se exporta.
- **Potencia:** el efecto mínimo detectable (MDE) con el T efectivo. Imprescindible si el resultado es nulo.

### C2. Estimación

`fixest::feols` para todas las especificaciones. `marginaleffects` para los efectos marginales de β sobre todo el rango de E_s, que responde al comentario 6.

Curva de especificación (`code/R/07_spec_curve.R`) con todas las combinaciones del plan, presentada como figura del apéndice.

### C3. Salidas de la fase C

- `output/tables/*.tex`, generadas con `modelsummary` y en formato booktabs:
  - Tabla 1: descriptivos.
  - Tabla 2: resultados principales.
  - Tabla 3: confusores.
  - Tablas de apéndice: robustez, inferencia alternativa y SPR.
- `output/macros.tex`, con todas las cifras citadas en el texto.
- `Figures/Figure1` a `FigureN`, en PDF y PNG, generadas con `ggplot2`:
  - Figura 1: precio de la gasolina, SPR y spread entre PADD;
  - Figura 2: efectos marginales por tipo de elección;
  - Figura 3: pendientes año a año de ΔV sobre E_s frente a Gas_t, que es la evidencia más transparente;
  - Figura de apéndice: la curva de especificación.
- `revision/RESULTS_MEMO.md`, en español, con:
  - qué modelo se ha elegido y por qué;
  - qué dicen los datos;
  - qué ha cambiado respecto a la versión rechazada;
  - si la tesis del paper se mantiene, se matiza o se invierte.

**Punto de control obligatorio.** Cuando el memo esté escrito, para el loop y pide al usuario que valide el modelo y el nuevo enfoque antes de reescribir el paper. Es una decisión suya: si el resultado es nulo, el paper cambia de argumento.

### C4. Código antiguo

Mueve `code/corchon_gasoline_elections_CODE.py` a `code/legacy/` con un README de una línea que diga que contiene el error del swing y no se usa. Actualiza el `README.md` del repositorio con el nuevo pipeline, las fuentes y las instrucciones de replicación.

## 6. Fase D: reescritura del paper (`output/.tex`)

### D1. Principio de cambios mínimos

- Se conserva la estructura: Introduction, Data, Results, Discussion, tablas y figuras al final.
- Se conservan las frases que siguen siendo verdad con los datos nuevos. Solo se reescribe lo que es falso, lo que pide el revisor o lo que incumple `wording`.
- Se añaden, como mucho:
  - una subsección teórica breve, "Why gasoline prices, and who is held responsible", dentro de la introducción o como sección 2;
  - una subsección de identificación, "Identification and threats", dentro de Data;
  - un apéndice en línea, con robustez, la curva de especificación y la construcción de los datos.
- Respeta el límite de extensión de una research note: comprueba el límite de la revista de destino y anótalo en `STATUS.md`. Si el usuario no ha dicho revista, pregúntalo en el punto de control de C3 y, mientras tanto, apunta a unas 4.000 palabras más el apéndice.
- Entrega `revision/paper_diff.pdf`, generado con `latexdiff` entre la versión rechazada (commit `93d29d6`) y la nueva, para que el usuario vea cada cambio.

### D2. Respuesta a cada comentario del revisor

Cada comentario se cierra con un cambio concreto en el texto y una entrada en `revision/RESPONSE_TO_REVIEWERS.md` (comentario → qué se ha hecho → dónde, con sección y página). Ese documento sirve como carta para la próxima revista.

1. **Contribución teórica.** Hay que explicar por qué la gasolina es distinta de la inflación general: se compra con mucha frecuencia, el precio se ve en carteles en la calle, la demanda es inelástica a corto plazo y la cobertura mediática es alta. También hay que contar por qué los votantes la atribuyen al gobierno nacional aunque dependa del mercado mundial del petróleo: la responsabilidad pasa por la reputación del partido, ya que los presidentes reivindican la política energética, el SPR y los impuestos federales. Hay que citar la literatura sobre atribución de shocks exógenos (Healy y Malhotra 2010; Achen y Bartels; Wolfers; Leigh), siempre verificada.
   - Separa empíricamente la gasolina de la inflación con el CPI regional, como control o en una especificación comparativa.
   - Si el resultado es nulo, este comentario se convierte en el argumento central: los votantes no castigan a los candidatos a la Cámara por un precio que no controla el gobierno.
2. **Atribución multinivel.** Hay que conectar con la literatura de voto económico multinivel: Anderson (2006); Rodden y Wibbels (2011); Ebeid y Rodden (2006); Arceneaux (2006); Stein (1990); Atkeson y Partin (1995). Antes de citarlos, verifica autores, títulos, revistas y años.
   - Aclara que la hipótesis es la atribución al partido del presidente, y que el voto a la Cámara se usa como medida de ese castigo.
   - Añade, si hay datos, una prueba: los impuestos estatales sobre la gasolina y el partido del gobernador permiten contrastar si el castigo recae en el nivel estatal.
3. **Lenguaje causal.** Revisa todo el texto: "effect", "identify", "drives", "causal" y "accountability effect" pasan a "association" o "differential swing" salvo donde el diseño lo justifique. La sección de identificación nombra las amenazas (variables omitidas correlacionadas con E_s × tiempo, realineamiento rural, causalidad inversa) y explica cómo se tratan o por qué persisten.
4. **Notación y edición.**
   - Hay que definir en su primer uso cada acrónimo: EIA, PADD, FRED, MEDSL, ACS, NHTS, BLS, LAUS, BEA, SPR, FE y los demás.
   - Cada símbolo de cada ecuación se define antes de interpretarla.
   - El filtro |ΔV_{s,t}| > 0,80 desaparece porque ya no se recorta por la variable dependiente. Si queda algún umbral, se escribe en palabras.
   - El uso de "I" y "we" se unifica; el autor es único, así que se usa "I".
   - La ortografía es americana en todo el texto ("standardized").
5. **Confusores de E_s.** Se resuelve con la Tabla 3 (covariables × efectos fijos de año), E2 a E4, la variable dependiente a nivel de distrito y la especificación con variación estatal. En el texto se dice qué se puede descartar y qué no.
6. **Efectos principales.** Se añade una nota a pie en la ecuación principal explicando por qué Gas_t y E_s no aparecen: son colineales con los efectos fijos. En la especificación PADD se incluye el efecto principal del precio regional. Los efectos marginales se presentan en la Figura 2.

Responde también a lo que el editor señala sobre exposición y análisis: revisión editorial completa, abstract coherente con los resultados nuevos y un test de igualdad que el código ya calcula.

### D3. Reglas de redacción (skill `wording`)

Carga la skill `wording` con la herramienta Skill antes de escribir. Aplica sus prohibiciones al inglés académico:

- nada de "not X, but Y", "A, not B" ni "rather than"/"instead of" usados como contraste retórico;
- nada de rayas largas (em-dash) ni de construcciones con participio colgado;
- nada de tripletes retóricos;
- nada de metáforas crípticas, adjetivos de relleno ni muletillas típicas de IA ("crucially", "notably", "it is worth noting", "delve", "landscape", "robust" como muletilla);
- frases de 25 palabras como máximo, con la conclusión primero y el soporte después.

Excepciones que manda la revista y que prevalecen sobre la skill: formato de números americano (punto decimal), Title Case en el título y "standard errors" con su nombre técnico. Los términos técnicos econométricos se mantienen.

Tras reescribir, pasa un control automático (`code/R/99_style_check.R` o un script de grep): cuenta em-dashes, frases de más de 25 palabras, "not .* but", tripletes del tipo "X, Y, and Z" en frases retóricas, acrónimos sin definir y cifras escritas a mano. Anota el resultado en `STATUS.md`.

### D4. Control de calidad final

- `latexmk -pdf` compila sin errores ni warnings de referencias.
- Cada cifra del texto procede de `macros.tex`: busca en el `.tex` números de más de dos dígitos fuera de las tablas y las macros.
- `Rscript code/R/00_run_all.R` ejecutado desde cero reproduce todas las tablas y figuras. Verifica con hashes que el resultado es idéntico entre dos ejecuciones.
- El abstract, la introducción y la discusión dicen lo mismo que las tablas.
- Haz una lectura completa como revisor: repasa los seis comentarios y marca en `RESPONSE_TO_REVIEWERS.md` dónde queda resuelto cada uno.
- Entrega al usuario `output/paper.pdf`, `revision/paper_diff.pdf`, `revision/RESPONSE_TO_REVIEWERS.md` y `revision/RESULTS_MEMO.md`.

## 7. Mecánica del loop

**Al empezar cada iteración:**

1. `git fetch` y `git status`, para trabajar sobre la última versión de la rama.
2. Lee `revision/STATUS.md`. Si no existe, créalo con la lista de tareas de §8, todas como `[ ]`.
3. Coge la primera tarea `[ ]` y, si es grande, una sola subtarea. Márcala `[~]` con la fecha.
4. Ejecútala. Los scripts de R deben correr sin errores.
5. Márcala `[x]` y anota en dos líneas qué se ha hecho, qué archivos han cambiado y cualquier decisión tomada.
6. Haz commit (`git commit -m "<fase>: <tarea>"`) y `git push -u origin claude/quirky-newton-hlals3`. Si falla por red, reintenta hasta 4 veces con espera creciente.
7. Programa la siguiente iteración con ScheduleWakeup. Si esta iteración terminó una tarea y no hay nada externo que esperar, usa 60 segundos. Si quedan descargas en curso, ajusta el retraso al tiempo de descarga.

**El loop se detiene** (ScheduleWakeup con `stop: true`, avisando al usuario con un mensaje claro) cuando:

- falta un host, una clave o un dato oficial (B1 para 2026, por ejemplo);
- se llega al punto de control de C3;
- el usuario debe elegir algo que no está en este archivo (revista de destino, cambiar el título);
- todas las tareas están `[x]`. En ese caso se hace un resumen final con enlaces a los entregables.

En cada parada, el mensaje al usuario explica qué se ha hecho, qué falta y la pregunta concreta que tiene que contestar.

**Bloqueos.** Una tarea bloqueada se marca `[!]` con el motivo. Si hay tareas independientes del bloqueo (por ejemplo, el paso D3 de redacción sobre el texto teórico), se puede seguir con ellas antes de parar.

**Nunca:** inventar datos, cambiar este archivo sin que lo pida el usuario, forzar un push, crear una PR, borrar `data/raw` ni tocar la rama por defecto.

## 8. Lista de tareas (copiar a `STATUS.md`)

```
## Fase A: entorno
[ ] A1 Red, claves, R, paquetes, LaTeX y setup script (§3)
[ ] A2 revision/REVIEWS.md con la carta y los comentarios (§9)

## Fase B: datos
[ ] B1 House 1976–2026: descarga, limpieza y versiones (a), (b) y (c) del ΔV, con tests
[ ] B2 Precios de gasolina: EIA semanal, PADD, BLS anterior a 1990, SEDS estatal, impuestos FHWA y CPI
[ ] B3 Exposición E1–E4 y covariables de confusión
[ ] B4 Controles BLS LAUS y BEA reales
[ ] B5 SPR real
[ ] B6 Panel, codebook, xlsx e informe de validación

## Fase C: econometría
[ ] C1 ANALYSIS_PLAN.md (commit antes de estimar)
[ ] C2a Modelo de referencia, PADD con efecto principal y variación estatal
[ ] C2b Robustez: confusores, E2–E4, versiones del ΔV y leave-one-election-out
[ ] C2c Inferencia: wild bootstrap, aleatorización, test de igualdad y MDE
[ ] C2d Curva de especificación
[ ] C3 Tablas, macros.tex, figuras y RESULTS_MEMO.md → PUNTO DE CONTROL CON EL USUARIO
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
```

## 9. Decisión del editor y comentarios del revisor (texto literal)

**Editor (Costas Panagopoulos, American Politics Research, 10-Dec-2026), manuscrito APR-26-094.** Rechazo basado en un informe y en su propia lectura: "the reviewer's assessments are mixed. They acknowledge strengths in the manuscript, but they also express serious reservations about the exposition and analyses […] there are simply too many reservations and insufficient support to proceed."

**Reviewer 1.** This is an interesting research note examining whether and how gasoline prices affect voting in legislative elections in the United States. The topic is relevant, and the paper has the potential to make a useful contribution. However, in its current form, I have several concerns about the theoretical argument, empirical identification, and presentation of the results.

1. The theoretical contribution is not sufficiently developed. At present, it is unclear what the paper adds to the broader literature on economic voting. In particular, the authors need to explain why gasoline prices should have effects on electoral behavior that differ from those of inflation or the prices of other goods. This distinction is important for establishing the theoretical relevance of focusing specifically on gasoline prices. Moreover, gasoline prices are strongly influenced by international oil markets and other factors that are largely outside the control of national incumbents. The paper therefore needs a much more careful discussion of the mechanisms through which voters could reasonably attribute changes in gasoline prices to the national government. Without such an argument, it is difficult to interpret the relationship between gasoline prices and electoral outcomes as evidence of retrospective economic voting.
2. The focus on legislative elections also raises an important attribution problem that the paper does not adequately address. The United States is a highly decentralized political system in which policy responsibilities are divided across federal, state, and local governments. This is particularly relevant for an analysis of voting in legislative elections, because the level of government responsible for a given election may not coincide with the level of government that voters associate with gasoline prices. The paper should engage much more directly with the literature on multilevel economic voting and clarify which government voters are expected to hold responsible. This is not merely a contextual issue; it potentially affects the interpretation of the central empirical relationship.
3. The empirical analysis does not support the causal language used in several parts of the paper. The analysis relies on observational data and, as presented, establishes correlations between gasoline prices and electoral outcomes. There is no experimental or clearly identified quasi-experimental design that would allow the authors to interpret the estimates as causal effects. The paper should therefore substantially revise its language throughout and distinguish between descriptive associations and causal claims. More importantly, the authors should discuss the main sources of endogeneity and explain why the observed relationship should not be interpreted as reflecting omitted variables or reverse causality.
4. The empirical strategy and presentation require substantial clarification. The paper contains a large number of acronyms, some of which are introduced without being clearly defined (e.g., EIA on page 2). More importantly, several equations are difficult to interpret because the components and notation are not adequately explained. The equation (|∆V_(s t) |>0.80) on page 3 is one example. Each variable, parameter, and component of the empirical specification should be clearly defined before the equation is interpreted. At present, the presentation makes it unnecessarily difficult to understand precisely what is being estimated and how the estimates should be interpreted. The paper would also benefit from a careful editorial revision throughout.
5. The main explanatory variable appears to capture considerably more than exposure to gasoline prices. For example, states with greater gasoline consumption may systematically differ in their rural composition, transportation infrastructure, income, commuting patterns, and other socioeconomic characteristics. Many of these factors are also likely to be related to voting behavior. Consequently, the estimated relationship may reflect systematic differences between states rather than a response to gasoline prices per se. The authors should provide a much more convincing strategy for addressing these potential confounders. At a minimum, the analysis should control for plausible state-level characteristics that are correlated with both gasoline exposure and electoral outcomes, and the authors should assess the robustness of the results to alternative specifications.
6. The specification involving the interaction between the two key independent variables is problematic as currently presented. The regressions include the interaction term but do not appear to include the corresponding main effects. This makes the interpretation of the interaction difficult and, depending on the underlying specification, may lead to a misspecified model. The authors should provide a clear justification for excluding the constituent main effects. Unless there is a strong theoretical or econometric reason for doing so, the regressions should include both main effects together with their interaction, and the marginal effects should then be presented and interpreted accordingly.

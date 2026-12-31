# Plan de análisis (fijado antes de estimar)

Fecha: 30/12/2026. Este archivo se sube a git antes de ejecutar ninguna regresión sobre `data/clean/panel_state.csv`. Cualquier cambio posterior irá en la sección 10, con fecha y motivo.

**Lo que ya se sabe.** En el diagnóstico inicial se estimó el modelo antiguo con el swing corregido sobre los datos de la versión rechazada (controles simulados). Salió β ≈ +0,005 (p = 0,21) en midterms y +0,001 (p = 0,82) en presidenciales. Además, añadir la cuota de coche × efectos fijos de año llevaba β a −0,010 (p = 0,62). Con los datos nuevos no se ha estimado nada. El plan lo tiene en cuenta: el modelo preferido se elige solo por los criterios de la sección 5, nunca por el resultado.

## 1. Muestra

- **Muestra principal:** midterms de 1982 a 2022 (11 ciclos, 550 estado-años).
- **Muestra paralela:** presidenciales de 1980 a 2024 (12 ciclos, 600 estado-años). Mismo modelo, estimado por separado.
- **2026:** prueba de robustez, marcada como no oficial. Los datos vienen de una recopilación de terceros, con 3 estados provisionales. Además, el BEA aún no ha publicado `inc_growth` y SEDS no tiene el precio estatal. Esa prueba se estima sin `inc_growth`.
- Unidad: estado × elección. Panel de distritos (versión c) solo como robustez.

## 2. Variables

**Variable dependiente.** ΔV_{s,t} = s_t·(D_{s,t} − D_{s,t−4}). D es la cuota demócrata del voto a dos partidos a la Cámara y s_t = +1 si el presidente en t es demócrata y −1 si no lo es. Es el cambio en el voto del partido del presidente en t, con el mismo partido en ambos años. Versiones:

- (a) `swing_a`, todos los distritos. Es la **preferida**: siempre está definida y usa todo el voto.
- (b) `swing_b`, solo los distritos disputados por los dos partidos.
- (c) `swing_c`, a nivel de distrito, dentro del mismo mapa electoral.

**Precio nacional, Gas_t.** `bls_6m_real`: la media de mayo a octubre del precio BLS de la gasolina normal, en dólares de 2024 por galón. Es la única serie que cubre todos los años desde 1976. Se centra en la media de la muestra, así que β es el efecto de 1 dólar por encima del precio medio.

**Exposición, E_s.** Medida **preferida**: E3, el gasto en gasolina sobre la renta personal en 1976, tipificado. Razones:

- es anterior a todas las elecciones de la muestra;
- es la medida directa de la carga sobre el bolsillo que plantea la teoría.

E1 (el índice de la versión rechazada, con datos ACS de 2017–21, posteriores al tratamiento), E2 (galones per cápita en 1976) y E4 (primera componente principal) son robustez.

**Controles, X_{s,t}.**

- `d_unemp_12m`, el cambio en el paro estatal de octubre en 12 meses;
- `inc_growth`, el crecimiento de la renta real per cápita del año electoral;
- `infl_reg_12m`, la inflación general de la región Census.

Todos son datos oficiales reales.

## 3. Especificaciones

**M1. Referencia (nacional × exposición):**

ΔV_{s,t} = α_s + λ_t + β·(Gas_t × E_s) + X_{s,t}'γ + ε_{s,t}

Gas_t es igual para todos los estados en un año, así que λ_t lo absorbe. E_s no cambia en el tiempo, así que α_s lo absorbe. Por eso no aparecen como términos separados. Esto responde al comentario 6: sus efectos principales están en el modelo, dentro de los efectos fijos. El efecto marginal del precio, ∂ΔV/∂Gas = β·E_s + (la parte común absorbida por λ_t), solo está identificado en términos relativos entre estados. Se presentará así, con `marginaleffects`, sobre todo el rango de E_s.

**M2. PADD (precio regional):**

ΔV_{s,t} = α_s + λ_t + β·(Gas_{r(s),t} × E_s) + δ·Gas_{r(s),t} + X'γ + ε

Gas_{r,t} es el precio de la región PADD, que varía dentro del año. Aquí se incluye el efecto principal δ, que faltaba en la versión rechazada. Serie EIA semanal, disponible desde 1992: midterms de 1994 a 2022 (8 ciclos).

**M3. Variación estatal:**

ΔV_{s,t} = α_s + λ_t + θ·Δ ln P_{s,t} + X'γ + ε

M3b añade θ_E·(Δ ln P_{s,t} × E_s).

P_{s,t} es el precio medio estatal SEDS en términos reales, impuestos estatales incluidos. Δ es el cambio entre t−4 y t, igual que la variable dependiente. Cubre 1982–2022 (SEDS llega a 2024).

**Elección del modelo preferido.** Con los criterios de la sección 5, el preferido es **M3**, porque es el que tiene más variación independiente en el precio:

- 50 estados por ciclo frente a un solo valor nacional por ciclo;
- los efectos fijos de año absorben todo lo común a la nación: la economía, el ciclo político, la impopularidad del presidente.

M1 se mantiene como la pregunta de la versión anterior y para comparar con ella. M2 queda como intermedia. El abstract informará de M3 y M1.

## 4. Robustez prerregistrada

Se aplica a M1 y M3 en las dos muestras:

1. Cada covariable de B3 × efectos fijos de año, por separado y todas juntas: `car_alone`, `rural`, `college`, `nh_white`, `income_pc` (1976), `oilgas_share` (1976), `rep_share_1976`, `south`.
2. Efectos fijos de región Census × año.
3. Tendencias lineales por estado.
4. Exposición E1, E2, E3 y E4.
5. Ventanas de precio:
   - `bls_3m`, `bls_oct` y `bls_dyoy`, para todos los años;
   - `g4_nat`, `g13_nat`, `g26_nat` y `gW_nat` de EIA, desde 1992.
6. Variable dependiente (a), (b) y (c).
7. Asimetría: el término de precio separado según la subida desde t−4 sea positiva o negativa. Para M1, con Δ`bls_6m_real`; para M3, con el Δ ln P estatal.
8. Excluir los estados productores (más de 5 barriles per cápita en 1976 o `oilgas_share` por encima del percentil 90): AK, LA, NM, ND, OK, TX, WY y los que marque la regla.
9. Excluir una elección cada vez (leave-one-election-out).
10. E_s × partido del presidente (s_t), para controlar el realineamiento rural.
11. Ponderar por el voto total del estado.
12. Sin controles X.
13. Incluir 2026, sin `inc_growth` (solo M1; SEDS aún no tiene 2026).

## 5. Criterios para elegir el modelo, en este orden

1. Variable dependiente bien definida.
2. Identificación más creíble, con más variación independiente en el precio.
3. Controles con datos reales.
4. Inferencia válida con pocos clusters o pocos periodos.
5. Parsimonia.

El valor p y el signo de β no son criterios.

## 6. Inferencia

- Errores agrupados por estado (50 clusters): son los errores por defecto.
- Wild cluster bootstrap por estado, pesos de Webb, 9.999 réplicas (`fwildclusterboot::boottest`).
- Errores agrupados en dos dimensiones, estado y año. Conley no se usa porque no hay coordenadas en el panel y la agrupación por año recoge el shock común.
- Inferencia por aleatorización:
  - M1: se permuta la serie Gas_t entre años (9.999 permutaciones Monte Carlo, porque 11! son demasiadas para una enumeración exacta). Responde a que en M1 solo hay T = 11 valores distintos del precio.
  - M3: se permuta Δ ln P_{s,t} entre estados dentro de cada año.
  - El valor p es la fracción de |t*| ≥ |t|.

## 7. Test de igualdad entre midterms y presidenciales

Modelo apilado con las dos muestras. Todos los coeficientes, controles y efectos fijos de estado van interactuados con el tipo de elección; los efectos fijos de año ya separan las muestras. Errores agrupados por estado. Test de Wald de β_mid = β_pres. El código lo calcula y lo exporta a `output/macros.tex`. La versión rechazada citaba un F = 0,12 que el código nunca calculaba.

## 8. Potencia

Efecto mínimo detectable con 80 % de potencia y α = 0,05 a dos colas: MDE = 2,80 × EE(β), con el EE agrupado por estado y también con el del bootstrap. Se expresa en puntos de voto por dólar y por desviación típica de E. Se compara con un efecto de referencia:

- el tamaño implícito en la versión rechazada;
- y la literatura sobre el voto económico: un punto de paro ≈ 0,5–1 punto de voto, convertido a dólares de gasolina por su peso en el gasto.

Es obligatorio si el resultado es nulo.

## 9. Salidas

Las fija LOOP_PROMPT §5 C3. La curva de especificación cruza:

- {M1, M3};
- {E1–E4} (solo en M1);
- las ventanas;
- {(a), (b)};
- {con o sin controles};
- {efectos fijos de año, o región × año};
- {con o sin tendencias};

para cada muestra.

## 10. Desviaciones

**31/12/2026, después de ver los resultados de C2–C3** (code/R/12_edge.R). El usuario pidió reorientar el paper hacia el cuestionamiento de la literatura. Se añaden cuatro análisis que no estaban en el plan, y el paper lo dice:

1. Asociación nacional entre el precio y el swing del partido del presidente (T = 11 y 12). Los efectos fijos de año la absorben en M1 y M3, así que esos modelos no permiten decir que no haya castigo nacional.
2. Interacción del precio nacional con el tiempo de trayecto al trabajo, para comparar con Kim y Yang (2022).
3. Gradiente esperado si la asociación nacional se debiera solo al coste: pendiente nacional × coeficiente de variación de E. Toma la pendiente nacional como conocida.
4. Muestra conjunta de midterms y presidenciales, y re-estimación de M1 con la codificación antigua del swing.

El modelo principal del texto pasa a ser M1 (gradiente por exposición), porque contrasta directamente la teoría del bolsillo. M3 sigue en el texto principal.


**31/12/2026, después de ver resultados** (code/R/13_symmetry.R). Regresiones nacionales por tipo de elección con controles, contraste de igualdad y pruebas de sensibilidad. Son la evidencia principal de `output/.tex`, que recupera la pregunta original. La versión crítica con la teoría del bolsillo está en `output/version_pocketbook/`.

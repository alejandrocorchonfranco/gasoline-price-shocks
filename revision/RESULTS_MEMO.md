# Memo de resultados (fase C)

> **Corrección del 31/12/2026. Prevalece sobre lo que sigue.**
> - La sección 1 decía de más. Los modelos llevan efectos fijos de año, que absorben cualquier castigo común a todo el país. Solo muestran que el castigo no es mayor donde la gasolina pesa más.
> - A nivel nacional sí hay asociación negativa: −1,89 puntos por dólar en presidenciales (p de permutación = 0,003), −1,94 en midterms (p = 0,17) y −1,91 en conjunto (p = 0,008).
> - Un MDE de 1,3 puntos no basta para descartar un gradiente pequeño. Si el castigo fuera proporcional al gasto, el gradiente esperado sería de −0,42. La muestra conjunta lo descarta (β = +0,27; p = 0,016), las midterms solas también (p = 0,035) y las presidenciales solas no (p = 0,31).
> - Con tiempo de trayecto, el signo es negativo y no significativo (−0,38; p = 0,16). No refuta a Kim y Yang (2022).
> - Confirmado con los datos nuevos: la codificación antigua del swing produce por sí sola −2,37 y −2,89 puntos, muy significativos.
> - Las cifras vigentes están en `output/estimates/edge.csv`.

30/12/2026. Todas las cifras salen de `output/estimates/*.csv` y `output/macros.tex`. Para reproducirlas: `Rscript code/R/00_run_all.R`.

## 1. Conclusión

Los datos no muestran que los votantes castiguen al partido del presidente en la Cámara cuando sube la gasolina. No lo muestran en las midterms ni en las presidenciales, con ninguna de las 544 especificaciones de la curva ni de las 103 de robustez: ninguna da un coeficiente negativo y significativo.

El estudio tiene potencia para detectar efectos de algo más de 1 punto. Por tanto, el nulo es informativo: descarta un castigo de tamaño electoralmente relevante.

La tesis de la versión rechazada se invierte. Su β = −0,030*** era un artefacto de la definición del swing.

## 2. Modelo elegido y por qué

El plan (`ANALYSIS_PLAN.md`) se subió a git antes de estimar. Fijaba el modelo preferido por criterios de diseño, sin mirar el resultado.

- **M3, el preferido.** El swing del partido del presidente sobre el cambio del precio estatal real entre t−4 y t (SEDS, impuestos incluidos), con efectos fijos de estado y de año y controles reales (paro, renta, inflación regional). Tiene 50 valores del precio por ciclo, y los efectos fijos de año absorben todo lo nacional: el ciclo político, la economía y la popularidad del presidente.
- **M1, la referencia.** El modelo de la versión rechazada (precio nacional × exposición), corregido. La exposición es E3, el gasto en gasolina sobre la renta en 1976, anterior a la muestra. Solo tiene 11 valores distintos del precio en midterms.
- **M2.** Precio PADD × exposición, ahora con el efecto principal del precio regional. Solo desde 1994.

## 3. Qué dicen los datos

| | Midterms, 1982–2022 | Presidenciales, 1980–2024 |
|---|---|---|
| M1, β (precio nacional × E3) | +0,0058 (EE 0,0047); p = 0,22; bootstrap 0,24; aleatorización 0,24 | +0,0003; p = 0,95 |
| M1 en puntos | +0,58 pp por dólar en un estado 1 desviación típica más expuesto. IC del bootstrap: [−0,44; +1,58] pp. MDE: 1,3 pp | +0,03 pp. MDE: 1,2 pp |
| M2, interacción PADD | +0,0072; p = 0,15 (efecto principal +0,015; p = 0,52) | −0,0009; p = 0,81 |
| M3, θ (ΔlnP estatal) | **+0,278 (EE 0,104)**; p = 0,010; dos dimensiones 0,043; bootstrap 0,015; aleatorización 0,009 | −0,048; p = 0,63 |
| M3 en puntos | Una subida relativa de 1 desviación típica (3,8 %) supone **+1,1 pp** para el partido del presidente. MDE: 1,1 pp | −0,2 pp |

**Igualdad entre midterms y presidenciales** (modelo apilado, calculado por el código):

- M1: F = 0,60 (p = 0,44).
- M3: F = 3,81 (p = 0,057).

**M3 en midterms.** El signo es positivo en las 21 variantes de robustez (de 0,08 a 0,38) y en las 16 de la curva.

- Es significativo en la mayoría: con cada covariable × año salvo Sur, con tendencias, sin estados productores, con ponderación y sin controles.
- Deja de serlo cuando la comparación se limita a estados de la misma región: Sur × año da 0,18 (p = 0,13), región × año 0,22 (p = 0,13) y todas las covariables 0,18 (p = 0,14).
- Con el impuesto estatal como control queda en 0,20 (p = 0,17), con solo 6 ciclos de datos FHWA.
- Por distrito, versión (c), baja a 0,08 (p = 0,25).

Mi lectura: el signo positivo es estable, pero buena parte procede de diferencias entre regiones. No es un efecto que se pueda defender como causal. El signo es el contrario al de la teoría del castigo. Mecanismos posibles, que no se pueden comprobar con estos datos: los estados con impuestos crecientes, el peso de la economía del petróleo (aunque excluir productores no lo elimina) o el error de medida del precio anual SEDS frente al precio previo a la elección.

**M1.** Es positivo en casi todas las variantes y no significativo. Las excepciones positivas y significativas son tres:

- excluir productores (0,012; p = 0,005);
- ponderar por votos (0,012; p = 0,004);
- el panel por distrito (0,013; p < 0,001).

Con la cuota de coche × año (comentario 5) baja a 0,0025 (p = 0,71). Con 2026 incluido da 0,0057 (p = 0,24).

**Figura 3.** Pendientes año a año del swing sobre la exposición frente al precio. En midterms, la pendiente es negativa casi todos los años: los estados más expuestos castigan más al partido del presidente en cualquier caso. Sin embargo, la pendiente es menos negativa en los años de gasolina cara. No hay relación en presidenciales.

**SPR.** No hay patrón electoral.

- Midterms: con efectos fijos de año, las 13 semanas previas a la elección dan +0,13 millones de barriles por semana (p = 0,27). Un placebo desplazado 26 semanas da +0,18 (p = 0,15).
- Presidenciales: la ventana real da +0,29 (p = 0,03), pero el placebo da −0,28 (p = 0,009). Es estacionalidad, no calendario electoral.

## 4. Qué ha cambiado respecto a la versión rechazada

1. **Variable dependiente.** La versión rechazada medía el swing del partido que tenía la presidencia en t−4. Cuando la presidencia cambiaba de partido (1980, 1992, 2000, 2008, 2016, 2020, 2024 y las midterms siguientes), el swing se convertía en un nivel partidista. Con la definición correcta, β pasa de −0,030*** a +0,006 (p = 0,22).
2. **Datos.**
   - Los controles simulados se sustituyen por BLS LAUS, BEA y CPI regional.
   - Se eliminan las elecciones sintéticas de 1974–1990 y los precios inventados.
   - MEDSL se completa con la fuente original y con el Clerk para 2024.
   - Se corrigen MN DFL, ND NPL, ME-2 2022 y los distritos especiales de TX.
   - La muestra pasa a 11 + 12 ciclos.
3. **Exposición.** El índice con pesos arbitrarios (E1) se sustituye por una medida de 1976, anterior a la muestra (E3).
4. **Identificación.** Se añade M3 con variación estatal y M2 incluye ya el efecto principal del precio regional (comentario 6).
5. **Inferencia.** Bootstrap, aleatorización, test de igualdad calculado (el F = 0,12 no existía en el código) y MDE.

## 5. ¿La tesis se mantiene, se matiza o se invierte?

**Se invierte.** El paper ya no puede decir que los votantes castigan la gasolina por igual en los dos tipos de elección. Dos enfoques posibles:

- **A (recomendado). Un paper de resultado nulo, bien argumentado.** Los votantes no castigan al partido del presidente en la Cámara por la gasolina, ni en general ni en los estados más expuestos. El MDE permite descartar efectos mayores de ≈ 1 punto. Las razones del nulo están en la teoría: la atribución multinivel (comentario 2) y la gasolina como un componente más de la inflación (comentario 1). El M3 positivo se presentaría como un hallazgo secundario, sensible a la comparación dentro de cada región y sin interpretación causal. El título actual, en forma de pregunta, sirve.
- **B. Reorientar el paper hacia el M3 positivo.** Lo desaconsejo: no sobrevive a los efectos fijos de región × año y no tiene un mecanismo claro.

La reescritura con cambios mínimos (fase D) es viable con el enfoque A. Introducción, métodos y discusión cambian poco. Los resultados, el abstract y la conclusión se reescriben. Cada comentario del revisor tiene respuesta directa.

## 6. Lo que necesito que decidas

1. ¿Validas M3 como modelo preferido, con M1 como referencia?
2. ¿Enfoque A (resultado nulo) o B?
3. ¿A qué revista se envía? American Politics Research ya lo rechazó.
4. 2026: ¿queda como robustez (como ahora) o pasa a la muestra principal cuando MEDSL o el Clerk lo publiquen?

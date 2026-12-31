# Registro de apoyo de inteligencia artificial

## Preparación inicial · 26 de diciembre de 2026

- Herramienta utilizada — ChatGPT.
- Finalidad — Apoyo en la distribución de tareas, la reorganización del calendario, la preparación de documentación y la configuración inicial de R.
- Partes afectadas — Plan de trabajo, textos iniciales del repositorio, borradores de incidencias, 00_setup.R y run_all.R.
- Comprobación independiente del equipo — Pendiente. Comparar con la pauta, comprobar los enlaces y rutas del TP01 y ejecutar la configuración en una sesión limpia. Reemplazar esta indicación con la verificación y las correcciones efectivamente realizadas.

## Aportes posteriores

| Fecha | Autor | Herramienta | Finalidad | Archivo o sección | Verificación independiente y correcciones |
|---|---|---|---|---|---|
| 2026-12-26 | Fernanda | Claude (Anthropic) | Redacción de scripts base para precipitación y máximos; revisión de las mayores crecidas de 2026; texto de las fuentes en data_sources.csv | 04_scripts/02_precipitacion.R, 04_scripts/04_maximos_p.R, 03_metadatos/data_sources.csv (filas de precipitación) | Descarga de fuentes de lluvia horaria (SNIA, Meteochile, VISMET, Agromet); Leer y adaptar lineas de codigo de 04_scripts/02_precipitacion.R y 04_scripts/04_maximos_p.R para adaptar a config_tp02; Ejecutar run_all.R en sesión limpia y se generaron p_diaria.csv, p_sub.csv y max_p.csv sin errores; Sumar precipitacion de Desagüe Rupanco del 6 al 11 de julio en el CSV de Agromet para compararlo con VISMET|
| 2026-12-29 | Alexis | Claude (Anthropic) | Redacción y simplificación de scripts de caudal; apoyo para interpretar resultados y registrar la fuente DGA | 04_scripts/03, 05, 06, 09, 10 y 11; 03_metadatos/data_sources.csv (fila de caudal diario) | Ejecutar los seis scripts en Positron sin errores; comparar los máximos de 1995, 2006 y 2023 en max_q.csv con el archivo original de la DGA |
| 2026-12-31 | Fernanda | Claude (Anthropic) | Redacción de scripts para funciones de ajuste Gumbel y GEV por MLE y del ajuste de los máximos de P | 04_scripts/07_ajustes_mle.R, 04_scripts/08_ajuste_p.R y líneas de 07 y 08 en run_all.R | Ejecución de los scripts y revisión de los gráficos, KS, AD y AIC. Calculo de T=100 con Gumbel (resultó 92.18251 mm, vs 92.2 mm con Gumbel y 101.9 mm con GEV, ambos valores con dato de 1977, y 89.3mm con Gumbel y 92.2mm con GEV sin considerar el dato de 1977) con esto se confirma veracidad del script, se concluye que Gumbel ajusta mejor (1977 no se descarta)|


Trasladar al dossier la declaración exigida por la pauta. Cada autor responde por sus datos, código, figuras y referencias.
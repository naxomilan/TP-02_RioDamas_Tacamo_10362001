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
| 2026-12-28 al 2026-12-31 | Vicente Rapimán | ChatGPT | Apoyo en morfometría y sincronización de lluvia y caudal, simplificación de los scripts y corrección del mapa para mostrar el relieve y la red de drenaje. Se reemplazó Thiessen por la media aritmética de las tres estaciones de Agromet para usar el mismo criterio que Fernanda. | V-01 y V-02, scripts 01 y 12, data_sources.csv, mapas y gráficos del evento. | Alexis comprobó el huso horario de la DGA (UTC−4 en mayo). Una prueba en R agrupó las 576 lecturas de caudal por día y comparó los promedios con la serie diaria de la DGA. |
| 2026-12-29 al 2026-12-31 | Vicente Rapimán | ChatGPT | Apoyo en la descarga de las lluvias de abril, el cálculo del número de curva (CN), las pérdidas y los tiempos de la cuenca. Se adoptó CN I según la clase 23a, se actualizaron los seis escenarios de HEC-HMS y se simplificaron el script y las figuras. | V-03, script 13, run_all.R, parametros_hms.csv, escenarios.csv, gráficos de tiempos y suelos y notas metodológicas. | Se comparó la capa regional de HYSOGs con la mundial. En R se verificaron las 120 horas previas por estación y se recalcularon la lluvia antecedente, el CN, las pérdidas y los tiempos. |


Trasladar al dossier la declaración exigida por la pauta. Cada autor responde por sus datos, código, figuras y referencias.

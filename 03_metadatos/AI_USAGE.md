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

Trasladar al dossier la declaración exigida por la pauta. Cada autor responde por sus datos, código, figuras y referencias.

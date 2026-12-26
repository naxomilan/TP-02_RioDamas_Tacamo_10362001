# Decisiones técnicas · Propuesta para el 26 de diciembre de 2026

El equipo debe confirmar o corregir las propuestas. Al aprobar una decisión, agregar fecha, motivo, participante y enlace en la última tabla.

## Información del TP01 para revisar

Se consultó el [repositorio del TP01](https://github.com/naxomilan/TP-01_RioDamas_Tacamo_10362001). La referencia de main disponible en la copia local fue [d332314](https://github.com/naxomilan/TP-01_RioDamas_Tacamo_10362001/tree/d33231426910b0ac16dbb51e73e6944074e4db30). Los archivos que siguen son antecedentes del TP01. Cuando se incorporen al TP02, registrar versión, fuente, licencia y transformaciones. Evitar cualquier dependencia de una ruta local del TP01.

| Responsable | Archivo relativo dentro del TP01 | Comprobación |
|---|---|---|
| Vicente | 01_data/processed/cuenca_rio_damas.gpkg | Verificar estación de salida, polígono, proyección y área. |
| Fernanda | 01_data/processed/clima_CR2METv25_10362001_daily_1960-2021.csv | Revisar fecha y P_mm y comprobar la ponderación areal con 02_Rscripts/04_preparacion_clima.R. |
| Alexis | 01_data/raw/caudal_diario_historico_dga_los_lagos.zip | Revisar los registros DGA de la estación y las marcas de datos faltantes. |
| Alexis | 01_data/processed/caudal_diario_dga_10362001.csv | Revisar FECHA y Caudal_diario contra el original y 02_Rscripts/08_control_calidad_Q.R. |

## Decisiones por tomar

| Tema | Propuesta inicial | Quién verifica y cuándo |
|---|---|---|
| Área | Usar 468,73 km² si se confirma la delimitación del TP01. Conservar 466,7784 km² como referencia CAMELS-CL y documentar cualquier cambio. | Vicente e Ignacio, 27 dic. |
| Años | Empezar con año calendario como en TP01. Examinar 1987-2019 y ampliar si es justificable. Buscar al menos 30 años completos, idealmente comunes. | Fernanda y Alexis, 27 dic. |
| Calidad | Antes del ajuste, acordar cobertura anual mínima y tratamiento de vacíos en crecidas. Marcar lagunas, duplicados, negativos, fechas y extremos sospechosos. No descartar extremos solo por su magnitud ni rellenar máximos faltantes. | Ignacio, Fernanda y Alexis, 27 dic. |
| Series | P areal diaria en mm y Q medio diario en m³/s. Separar máximos diarios de máximos móviles de 24 h y de puntas instantáneas. | Fernanda y Alexis, 28 dic. |
| Evento | Buscar P y Q observados coincidentes de 1 o 3 h, preferentemente de 2020 a 2026. Verificar reloj y zona horaria, ascenso identificable y cobertura antes y después del pico. | Fernanda busca P y Alexis busca Q desde el 26. Vicente cruza las fechas e Ignacio coordina la decisión el 27. |

En la copia local de Q diario del TP01, el tramo 1987-2019 tiene 347 faltantes en 11 años de los 33. La selección definitiva depende del control de calidad. No usar el archivo rellenado para airGR como fuente de máximos observados. Si faltan años, informar el tamaño muestral y discutir T = 50 y 100 años.

Si no se consigue una pareja subdiaria, documentar las fuentes consultadas y proponer una alternativa técnicamente defendible. No presentar datos diarios repartidos en horas como mediciones ni una corrida sin contraste como validada. Cambiar la salida de la cuenca solo si la limitación de registros está documentada.

## Acuerdos confirmados

| Fecha | Tema | Acuerdo y justificación | Participantes | Evidencia |
|---|---|---|---|---|

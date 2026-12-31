# Datos originales

Conservar los archivos sin alterar. Verificar su licencia antes de publicarlos. Si su redistribución está restringida, documentar la justificación y los pasos para obtenerlos en 03_metadatos/.

## Preparación local del avance de Vicente

Para ejecutar el flujo integrado de V-01 a V-03 se usan los 22 archivos del [catálogo de fuentes](../03_metadatos/data_sources.csv). Esta propuesta deja 12 originales fuera de Git mientras se comprueban las condiciones de redistribución de esas copias. Las tablas y figuras ya calculadas se pueden consultar sin descargar los insumos.

Si ya tienes la carpeta completa de trabajo, conserva los originales. En una copia nueva, crea las subcarpetas que falten y sigue estos pasos desde la raíz del proyecto antes de ejecutar R.

1. **Ocho archivos del TP01.** En la [versión del equipo 6808b4a](https://github.com/naxomilan/TP-01_RioDamas_Tacamo_10362001/tree/6808b4ad5ea77d2ee58300a7694ce15939d77d4b/01_data/processed), descarga los archivos de las ocho filas que comienzan con `TP01_`. El campo `enlace_copia` del catálogo contiene la dirección directa de cada archivo. Guárdalos sin cambios en `01_datos_originales/tp01/`. Sus contenidos se compararon con esa versión.
2. **CAMELS-CL.** En el [Explorador de cuencas](https://www.cr2.cl/explorador-de-cuencas/), busca Río Damas en Tacamó, código 10362001, y descarga el ZIP de la cuenca. Conserva el archivo sin extraer en `01_datos_originales/camels/camels_cl_10362001.zip`. La versión de referencia es [Álvarez-Garretón et al. (2018)](https://doi.org/10.1594/PANGAEA.894885). La huella MD5 de la copia de trabajo del equipo es `89936da1518632558ae5d619b2ab4f45`. El archivo de la plataforma puede cambiar con el tiempo.
3. **Tres estaciones de abril.** En [Agromet](https://agromet.cl/datos-historicos), descarga los datos horarios completos del 27 al 30 de abril de 2026, ambos inclusive, para Osorno (137), Desagüe Rupanco (271) y Rucatayo (376). Guarda los tres CSV sin editar en `01_datos_originales/precipitacion/agromet/`. Usa los nombres de la columna `archivo_relativo` de las tres filas terminadas en `_abril`. Cada archivo contiene 96 horas de datos.
4. **Comprobación.** El script integrado `run_all.R` de V-03 comprueba las rutas y las huellas del catálogo antes de calcular. Si alguna copia difiere, contrasta su versión con la del equipo antes de continuar. No edites el catálogo solo para que pase la prueba.

El GeoTIFF regional de suelos se incluye con V-03. Su fuente es [Ross et al. (2018)](https://doi.org/10.3334/ORNLDAAC/1566), en la [reclasificación de Natural Capital Alliance](https://data.naturalcapitalalliance.stanford.edu/dataset/sts-c248985b3821c0f91f458b3188b4ab1b92b3e95679ec6bd99565bab55fd8616e) bajo [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). El equipo conservó el recorte descargado sin editar.

# Datos originales

El avance de V-01 a V-03 incluye los 22 archivos del [catálogo de fuentes](../03_metadatos/data_sources.csv). Las rutas se expresan desde la raíz del proyecto. Al ejecutar `run_all.R`, R comprueba la presencia de cada archivo y su huella MD5 antes de generar los resultados. No se requiere descargar datos adicionales ni editar rutas.

Conservar los archivos sin alterar, incluidos ambos ZIP. El script 01 extrae la ficha y el polígono de CAMELS-CL en una carpeta temporal. El script 03 lee el caudal diario desde el ZIP de la DGA. Si se produce un error de integridad, revisar la versión del archivo y los saltos de línea antes de volver a ejecutar. El catálogo guarda las huellas de las copias de trabajo y, cuando procede, las variantes de texto con finales de línea de Windows.

## Procedencia y contenido

| Archivos | Cantidad | Uso |
|---|---:|---|
| Productos del TP01 | 8 | Límite, cauce, drenaje, dos modelos de elevación, acumulación de flujo, cobertura de CONAF y caudal diario. |
| CAMELS-CL | 1 | Ficha y polígono de referencia de la cuenca 10362001. |
| INIA Agromet | 9 | Lluvia horaria de Osorno, Desagüe Rupanco y Rucatayo. Los tres CSV del 27 al 30 de abril de 2026 permiten completar los cinco días previos al evento con el 1 de mayo. |
| CR2MET | 1 | Precipitación diaria areal del TP01. |
| DGA | 2 | Serie diaria histórica y caudal instantáneo de mayo de 2026. |
| HYSOGs250m | 1 | Capa regional de grupos hidrológicos de suelo. |

## Referencias para comprobar las versiones

- **TP01.** Los ocho productos de `tp01/` corresponden a la [versión 6808b4a del proyecto del equipo](https://github.com/naxomilan/TP-01_RioDamas_Tacamo_10362001/tree/6808b4ad5ea77d2ee58300a7694ce15939d77d4b/01_data/processed). Las filas `TP01_` del catálogo contienen los enlaces individuales.
- **CAMELS-CL.** [Álvarez-Garretón et al. (2018)](https://doi.org/10.1594/PANGAEA.894885) y [Explorador de cuencas](https://www.cr2.cl/explorador-de-cuencas/). La copia de trabajo `camels/camels_cl_10362001.zip` se identifica por la huella MD5 `89936da1518632558ae5d619b2ab4f45`. La fecha de descarga y la URL directa de esa copia no están confirmadas.
- **Agromet.** Las series de abril proceden de [datos históricos](https://agromet.cl/datos-historicos). La consulta horaria para las estaciones 137, 271 y 376 abarca del 27 de abril a las 00:00 al 30 de abril a las 23:59 de 2026, hora local. Hay 96 registros por estación. Solo se cambió el nombre de los CSV para distinguir las descargas.

El GeoTIFF regional de suelos se incluye con V-03. Su fuente es [Ross et al. (2018)](https://doi.org/10.3334/ORNLDAAC/1566), en la [reclasificación de Natural Capital Alliance](https://data.naturalcapitalalliance.stanford.edu/dataset/sts-c248985b3821c0f91f458b3188b4ab1b92b3e95679ec6bd99565bab55fd8616e) bajo [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). El equipo conservó el recorte descargado sin editar.

El campo `licencia` del catálogo indica el estado de la verificación por fuente. Las condiciones de redistribución de los productos reutilizados del TP01, de la copia local de CAMELS-CL y de las series de abril de Agromet aún no se han confirmado para estos archivos.

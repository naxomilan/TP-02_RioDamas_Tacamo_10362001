# TP02 · Río Damas en Tacamó

IIO422 · Hidrología · Universidad de La Frontera · 2026-S2 · Equipo 02
Estación DGA y código CAMELS-CL 10362001 · Región de Los Lagos, Chile

Líder del Equipo 02 — Javier Ignacio Millán Arce ([@naxomilan](https://github.com/naxomilan)). Coordina las tareas y decisiones técnicas, revisa e integra los cambios, configura HEC-HMS y reúne los productos de entrega.

[Trabajo anterior · TP01](https://github.com/naxomilan/TP-01_RioDamas_Tacamo_10362001) · [Integrantes y contribuciones](CONTRIBUTORS.md) · [Tareas y plazos](TAREAS.md) · [Acuerdos técnicos](03_metadatos/ACUERDOS.md)
## Objetivo y estado

Estudiar los máximos anuales de precipitación y caudal, cuantificar la incertidumbre de los valores de diseño y evaluar un evento de crecida mediante SCS-CN y el hidrograma unitario sintético del SCS en HEC-HMS.

La preparación del evento de mayo (V-01 a V-03) usa la media aritmética horaria de Fernanda y los caudales preparados por Alexis. Para la crecida se conserva la hora local de ambas series (UTC−4 en mayo). El área de 468,73 km² del TP01 es provisional. Antes de calibrar, confirmar la sección de aforo respecto de la confluencia y acordar el tratamiento del flujo base. La entrega está prevista para el 5 de enero de 2027 a las 20:00 h por Campus Virtual, sujeta al cierre de la plataforma.

## Cómo partir

1. Consultar [TAREAS.md](TAREAS.md) y revisar las [incidencias abiertas](https://github.com/naxomilan/TP-02_RioDamas_Tacamo_10362001/issues) para evitar duplicados.
2. Clonar el repositorio o descargar y descomprimir el ZIP. Para V-01 a V-03 se incluyen los [22 archivos originales](01_datos_originales/README.md). Conservar las subcarpetas y los nombres de archivo.
3. Abrir el archivo `.Rproj` de la raíz en RStudio, cerrar los CSV abiertos en Excel y reiniciar la sesión de R. Ejecutar esta instrucción en la consola.

~~~r
source("run_all.R", encoding = "UTF-8")
~~~

El script principal comprueba los archivos de entrada y los paquetes `terra`, `fitdistrplus` y `extRemes`. Si alguno no se puede cargar, intenta instalarlo desde CRAN y vuelve a comprobarlo. La instalación requiere conexión a internet y permisos de escritura en la biblioteca de R. Para trabajar sin conexión, preparar los tres paquetes previamente en la misma versión y biblioteca de R.

Si queda un paquete pendiente, la ejecución se detiene antes de iniciar los cálculos. Revisar el mensaje, corregir la instalación y reiniciar R. Las tablas de una ejecución anterior pueden seguir en disco.

El orden actual es **00 a 06 y 09 a 13**. Los módulos 09 a 11 son obligatorios. Leen los máximos de 04 y 05 para el análisis de frecuencia. El evento observado y los parámetros de HEC-HMS se preparan en 12 y 13. Los módulos 07 y 08 de precipitación se incorporarán al integrar el [PR #13](https://github.com/naxomilan/TP-02_RioDamas_Tacamo_10362001/pull/13).

Para comprobar el resultado, verificar que la consola enumere los 12 módulos al final y que se hayan regenerado `07_tablas/diagnostico_q.csv`, `07_tablas/sensibilidad_pq.csv`, `07_tablas/cuantiles_pq.csv` y `07_tablas/parametros_hms.csv` en la copia de prueba.

La lluvia incremental de 1 h queda en `05_hec_hms/entradas/v02/lluvia_media_aritmetica_1h.csv`. El caudal observado de 30 min se consulta en `02_datos_procesados/q_sub.csv`. Los cinco días previos suman 31,22 mm. Para el evento se adopta **CN I = 63,82**. La fila `base` y las cinco variaciones de `05_hec_hms/entradas/v03/escenarios.csv` parten de este valor. En `07_tablas/parametros_hms.csv`, el campo `CN_II_referencia` conserva el CN II ponderado (80,77). El modelo de HEC-HMS se ejecuta por separado. La sesión de R se registra en `03_metadatos/R_sessionInfo.txt`.

[Fuentes, supuestos y controles de V-01 a V-03](03_metadatos/V01_V02_V03.md)

## Organización

| Ruta | Contenido |
|---|---|
| 01_datos_originales/ | Fuentes sin modificar cuya licencia permita redistribuirlas. |
| 02_datos_procesados/ | Series generadas con fecha, valor, unidad, marca de calidad y fuente. |
| 03_metadatos/ | Configuración, fuentes, acuerdos, uso de IA, decisiones y versiones. |
| 04_scripts/ | [Orden y autor de los scripts](04_scripts/README.md). |
| 05_hec_hms/ | Proyecto de evento, parámetros y exportaciones identificadas por escenario. |
| 06_figuras/ | Gráficos y mapas con unidades, período, fuente y referencia a la evidencia. |
| 07_tablas/ | Resultados verificables por script y evidencia. |

## Trabajo en equipo

Crear una rama por tarea desde main actualizada. Usar nombres como fernanda/04-maximos-p. En cada pull request identificar el código de la tarea, enlazar la incidencia, explicar el cambio y adjuntar la prueba realizada. El revisor reproduce el resultado, el autor corrige y el líder coordina la integración. Vicente revisa los cambios de Ignacio.

El equipo propone utilizar únicamente los paquetes trabajados en clases. Registrar versiones y fijar set.seed() antes de todo procedimiento aleatorio. Cada integrante debe saber explicar las decisiones, interpretar las figuras y repetir los controles. La IA está prohibida en las evaluaciones individuales supervisadas.

No publicar contraseñas, datos personales ajenos al proyecto, archivos con restricciones ni credenciales de Campus Virtual. Registrar las fuentes en [data_sources.csv](03_metadatos/data_sources.csv) y el apoyo de IA con su verificación en [AI_USAGE.md](03_metadatos/AI_USAGE.md).

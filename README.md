# TP02 · Río Damas en Tacamó

IIO422 · Hidrología · Universidad de La Frontera · 2026-S2 · Equipo 02
Estación DGA y código CAMELS-CL 10362001 · Región de Los Lagos, Chile

Líder del Equipo 02 — Javier Ignacio Millán Arce ([@naxomilan](https://github.com/naxomilan)). Coordina las tareas y decisiones técnicas, revisa e integra los cambios, configura HEC-HMS y reúne los productos de entrega.

[Trabajo anterior · TP01](https://github.com/naxomilan/TP-01_RioDamas_Tacamo_10362001) · [Integrantes y contribuciones](CONTRIBUTORS.md) · [Tareas y plazos](TAREAS.md) · [Acuerdos técnicos](03_metadatos/ACUERDOS.md) · [Registro de liderazgo](03_metadatos/LIDERAZGO.md)

## Objetivo y estado

Estudiar los máximos anuales de precipitación y caudal, cuantificar la incertidumbre de los valores de diseño y evaluar un evento de crecida mediante SCS-CN y el hidrograma unitario sintético del SCS en HEC-HMS.

Este repositorio comienza con la estructura del proyecto y una prueba de configuración en R. Las series, los análisis y las simulaciones se incorporarán después de su revisión. La entrega está prevista para el 5 de enero de 2027 a las 20:00 h por Campus Virtual, sujeta al cierre de la plataforma.

## Cómo partir

1. Consultar [TAREAS.md](TAREAS.md) y revisar las [incidencias abiertas](https://github.com/naxomilan/TP-02_RioDamas_Tacamo_10362001/issues) para evitar duplicados.
2. Clonar el repositorio. Abrir el proyecto de RStudio de la raíz y ejecutar en la consola de R la línea siguiente.

~~~r
source("run_all.R", encoding = "UTF-8")
~~~

La prueba inicial usa solo R base. Comprueba las carpetas, la estación y la configuración. Genera 03_metadatos/R_sessionInfo.txt. Todavía no ejecuta los análisis 01-17 ni corre HEC-HMS. El líder integrará los módulos revisados en el orden explícito de run_all.R. Las instrucciones de simulación se incorporarán con la primera corrida reproducible.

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

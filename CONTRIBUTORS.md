# Integrantes y contribuciones · Equipo 02

Líder del equipo — Javier Ignacio Millán Arce (@naxomilan).

El líder organiza el trabajo, coordina acuerdos, revisa los pull requests y verifica la versión entregada. Las actividades de coordinación, liderazgo y desarrollo técnico se registran en la sección de aportes realizados, junto con sus respectivas evidencias.

## Responsabilidades previstas

| Integrante | Tareas | Responsable de | Revisa el trabajo de |
|---|---|---|---|
| Javier Ignacio Millán Arce | I-01 a I-05 | Liderazgo, GitHub, integración en R, HEC-HMS, síntesis y entrega. | Vicente |
| Fernanda Martina Ravanal Medina | F-01 a F-05 | Precipitación, funciones de ajuste, frecuencia de P y tormenta de diseño. | Alexis |
| Alexis Maximiliano Llanquinao Sandoval | A-01 a A-05 | Caudales, régimen, frecuencia de Q, sensibilidad estadística y prueba limpia. | Fernanda |
| Vicente Antonio Rapimán Montes | V-01 a V-05 | Cuenca, evento, parámetros, evaluación de crecidas y presentación. | Ignacio |

## Registro de aportes realizados

Agregar una fila al completar cada aporte. Usar enlaces a la incidencia, commit, revisión o pull request que permitan comprobarlo. Distinguir la preparación de un resultado de su revisión.

| Fecha | Integrante | Tarea | Acción y resultado comprobado | Evidencia |
|---|---|---|---|---|
| 26/12/2026 | Ignacio Millán | I-01 | Creación y estructuración del repositorio, configuración inicial, envío de invitaciones y comprobación de run_all.R. | [Commit](https://github.com/naxomilan/TP-02_RioDamas_Tacamo_10362001/commit/ec63c1586aa05640ad8ecec4526a7749daf6328a) |
| 26/12/2026 | Ignacio Millán | I-01 | Coordinación de la selección del evento de crecida de mayo de 2026 y documentación de los criterios técnicos de selección. | [Commit](https://github.com/naxomilan/TP-02_RioDamas_Tacamo_10362001/commit/de13e908fcd1c03ff362d42ba4f674c39c40ffb5) |
| 26/12/2026 | Ignacio Millán | Apoyo A-01 | Búsqueda, descarga y revisión preliminar de caudales instantáneos de la DGA para el evento seleccionado. Incorporación de los datos originales y sus metadatos. | [Commit](https://github.com/naxomilan/TP-02_RioDamas_Tacamo_10362001/commit/855e565186d5253b1f65b05a81208905977c6fad) |
| 29/12/2026 | Alexis Llanquinao | A-01 | Incorporación de los caudales diarios originales de la DGA, revisión de la serie 1986-2026 y obtención de los máximos anuales (32 años válidos de 40). Máximos de 1995, 2006 y 2023 comparados con el archivo de la DGA. | [Datos](https://github.com/naxomilan/TP-02_RioDamas_Tacamo_10362001/commit/da490473a86306bc743b71e4fda80be8d5578e91), [03](https://github.com/naxomilan/TP-02_RioDamas_Tacamo_10362001/commit/98d00218487e1eafd78ee4aae14e11506ffbe318), [05](https://github.com/naxomilan/TP-02_RioDamas_Tacamo_10362001/commit/01fcee4bef16de019a90c9b14dfdb833957f8ac0) |
| 29/12/2026 | Alexis Llanquinao | A-02 | Estadísticos descriptivos de P y Q, ciclo mensual y curva de duración de caudales. | [Commit](https://github.com/naxomilan/TP-02_RioDamas_Tacamo_10362001/commit/1c0f1d1968ea7948bc11536a5809badc8dffcbb3) |
| 29/12/2026 | Alexis Llanquinao | A-03 | Ajuste de Gumbel y GEV por máxima verosimilitud a los máximos anuales de Q, con pruebas de bondad de ajuste. | [Commit](https://github.com/naxomilan/TP-02_RioDamas_Tacamo_10362001/commit/bfe982aee9847d139fe3814f1524aae58b542237) |
| 29/12/2026 | Alexis Llanquinao | A-04 | Sensibilidad de los ajustes con 100, 67 y 50 % del registro y cuantiles de P y Q para T de 2 a 100 años, con IC del 95 %. | [10](https://github.com/naxomilan/TP-02_RioDamas_Tacamo_10362001/commit/856a68603cca3175ce334acd763c8d2ee6e71c89), [11](https://github.com/naxomilan/TP-02_RioDamas_Tacamo_10362001/commit/6ae751b342758dad0ddc504e86381d093c3fa679) |
| 31/12/2026 | Vicente Rapimán | V-01 | Revisión del límite, el relieve y la red del TP01. Área de 468,73 km² y ruta hidráulica de 55,00 km. Se documentó el desplazamiento de la salida para contrastarlo con la estación. | [Cálculo](https://github.com/naxomilan/TP-02_RioDamas_Tacamo_10362001/commit/7a1c3519db866f1a3c6ee9301d5b935d4f284cec) y [mapa](06_figuras/e1_01_mapa_relieve_drenaje_estaciones.png) |
| 31/12/2026 | Vicente Rapimán | V-02 | Sincronización de 288 horas de lluvia y 576 lecturas de caudal en mayo de 2026. La lluvia media acumulada fue de 111,85 mm y el caudal máximo instantáneo de 90,278 m³/s. | [Evento](https://github.com/naxomilan/TP-02_RioDamas_Tacamo_10362001/commit/0f5d4166a16157955593111d5bb56cc821cc8c75) y [resumen](07_tablas/v02_resumen.csv) |
| 31/12/2026 | Vicente Rapimán | V-03 | Cruce de coberturas y grupos de suelo, cálculo del CN I de 63,82 y comparación de tres métodos para el tiempo de concentración. Se prepararon seis escenarios para HEC-HMS. | [Parámetros](https://github.com/naxomilan/TP-02_RioDamas_Tacamo_10362001/commit/0ab3422fb28df265d2cb16fb605aff4f32aa55b8), [insumos](https://github.com/naxomilan/TP-02_RioDamas_Tacamo_10362001/commit/0da55393371ad3ad9b88c93cd7f629c084072b17) y [escenarios](05_hec_hms/entradas/v03/escenarios.csv) |
| 02/01/2027 | Javier Ignacio Millán Arce (@naxomilan) | Liderazgo · revisión de V-01 a V-03 | Coordinó la revisión del evento de mayo, consultó a Vicente sobre la sección de aforo y decidió integrar los insumos para la primera simulación manteniendo el área del TP01 como hipótesis provisional. | [PR #12](https://github.com/naxomilan/TP-02_RioDamas_Tacamo_10362001/pull/12) y [decisión sobre el área](03_metadatos/ACUERDOS.md#acuerdos-confirmados) |
| 02/01/2027 | Javier Ignacio Millán Arce (@naxomilan) | I-02 · integración en R | Coordinó la corrección de `run_all.R` para comprobar las dependencias y ejecutar los 12 módulos disponibles sin omitir 09 a 11. Queda pendiente la prueba completa en una sesión limpia. | [Cambio de ejecución](https://github.com/naxomilan/TP-02_RioDamas_Tacamo_10362001/commit/17b7ccd83af0098b94a3bc0d0270e9a164c32111) y [registro del apoyo de IA](03_metadatos/AI_USAGE.md) |

## Anexo del dossier

Completar al cierre con los aportes efectivos y una descripción por persona. Cada columna técnica debe sumar 100 % entre integrantes activos. Los guiones indican cifras por determinar.

| Integrante | Datos | Frecuencia | HEC-HMS | Dossier | Reproducibilidad |
|---|---|---|---|---|---|
| Ignacio | — | — | — | — | — |
| Fernanda | — | — | — | — | — |
| Alexis | — | — | — | — | — |
| Vicente | — | — | — | — | — |


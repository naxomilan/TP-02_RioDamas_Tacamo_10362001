# Orden de scripts

Ejecutar `run_all.R` desde la raíz. En esta versión se ejecutan 00 a 06 y 09 a 13. Los módulos 07 y 08 quedan para el PR #13 y los nombres 14 a 17 se reservan para las siguientes etapas.

| Archivo | Autor | Necesita | Salida prevista |
|---|---|---|---|
| 00_setup.R | Ignacio | Configuración | Rutas y configuración |
| 01_cuenca_morfometria.R | Vicente | 00 y cartografía | morfometria.csv y mapa |
| 02_precipitacion.R | Fernanda | 00 y P | p_diaria.csv y p_sub.csv |
| 03_caudales.R | Alexis | 00 y Q | q_diario.csv y q_sub.csv |
| 04_maximos_p.R | Fernanda | 02 | max_p.csv y cobertura_p.csv |
| 05_maximos_q.R | Alexis | 03 | max_q.csv y cobertura_q.csv |
| 06_regimen_descriptivos.R | Alexis | 02 a 05 | descriptivos.csv, ciclo y FDC |
| 07_ajustes_mle.R | Fernanda | 00 | Funciones de ajuste |
| 08_ajuste_p.R | Fernanda | 04 y 07 | ajuste_p.rds y diagnostico_p.csv |
| 09_ajuste_q.R | Alexis | 05 | ajuste_q.rds y diagnostico_q.csv |
| 10_sensibilidad_registro.R | Alexis | 04 y 05 | submuestras_pq.csv |
| 11_cuantiles_ic.R | Alexis | 04 y 05 | cuantiles_pq.csv |
| 12_evento_observado.R | Vicente | 02 y 03 | evento_pq.csv y figuras |
| 13_cn_tiempos.R | Vicente | 01, 02, 03 y 12 | parametros_hms.csv |
| 14_lluvia_diseno.R | Fernanda | 11 e IDF | lluvia_t20.csv |
| 15_evaluacion_hms.R | Vicente | 12 y exportaciones HEC-HMS | metricas_hms.csv |
| 16_contraste_diseno.R | Ignacio | 11, 14 y 15 | contraste_q.csv |
| 17_auditoria_final.R | Ignacio | 00 a 16 | auditoria.txt y R_sessionInfo.txt |

Las ampliaciones de 11_cuantiles_ic.R se llaman 11b_revision_ic.R, 11c_grafico_ic.R y así sucesivamente. Reservar la letra en la incidencia y registrar su lugar en run_all.R. No renumerar los módulos de otras personas.

Usar solo paquetes vistos en clases. Fijar set.seed() en cada cálculo aleatorio y documentar el valor. En el flujo final, generar las entradas en R, repetir las corridas en HEC-HMS según el instructivo y usar las exportaciones incluidas para regenerar las figuras y tablas con run_all.R.

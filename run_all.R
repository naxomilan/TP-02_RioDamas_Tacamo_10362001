# Ejecutar desde la raiz del TP02. Por ahora se prueba solo la configuracion.
# Incorporar los modulos revisados en orden de dependencia. Consultar 04_scripts/README.md.
scripts_tp02 <- c(
  "00_setup.R",
  # Precipitacion (Fernanda, F-01 y F-02)
  "02_precipitacion.R",
  "04_maximos_p.R",
  # Ajustes Gumbel y GEV por MLE (Fernanda, F-03 y F-04)
  "07_ajustes_mle.R",
  "08_ajuste_p.R"
)
rutas_tp02 <- file.path("04_scripts", scripts_tp02)
faltantes_tp02 <- rutas_tp02[!file.exists(rutas_tp02)]
if (length(faltantes_tp02) > 0) {
  stop("Abrir el proyecto desde la raiz. No se encontro: ",
       paste(faltantes_tp02, collapse = ", "), call. = FALSE)
}
for (ruta_tp02 in rutas_tp02) {
  message("Ejecutando ", ruta_tp02)
  source(ruta_tp02, encoding = "UTF-8")
}
stopifnot(exists("config_tp02"), identical(config_tp02$codigo_dga, "10362001"))
capture.output(utils::sessionInfo(), file = file.path("03_metadatos", "R_sessionInfo.txt"))
if (length(scripts_tp02) == 1L) {
  message("Prueba inicial completada. Los analisis del TP02 siguen pendientes.")
} else {
  message("Fin de la lista de scripts registrados. Revisar las salidas y su cobertura.")
}

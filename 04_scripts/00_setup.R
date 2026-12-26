# Configuracion inicial del TP02. Ejecutar desde la raiz del proyecto.
carpetas_tp02 <- c(
  "01_datos_originales", "02_datos_procesados", "03_metadatos",
  "04_scripts", "05_hec_hms", "06_figuras", "07_tablas"
)
faltan <- carpetas_tp02[!dir.exists(carpetas_tp02)]
if (length(faltan) > 0) {
  stop("Faltan carpetas del proyecto: ", paste(faltan, collapse = ", "), call. = FALSE)
}

ruta_config <- file.path("03_metadatos", "parametros.csv")
if (!file.exists(ruta_config)) stop("Falta 03_metadatos/parametros.csv", call. = FALSE)
config_tp02 <- read.csv(ruta_config, colClasses = "character", stringsAsFactors = FALSE)
stopifnot(nrow(config_tp02) == 1L,
          identical(config_tp02$codigo_dga, "10362001"),
          identical(config_tp02$equipo, "02"))
semilla_tp02 <- as.integer(config_tp02$semilla)
stopifnot(length(semilla_tp02) == 1L, !is.na(semilla_tp02))
set.seed(semilla_tp02)
message("Configuracion correcta. Equipo 02 - DGA ", config_tp02$codigo_dga)

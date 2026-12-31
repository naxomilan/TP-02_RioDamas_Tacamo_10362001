# TP02 · Río Damas en Tacamó. Ejecutar desde la raíz del proyecto.
if (!requireNamespace("terra", quietly = TRUE)) stop("Instalar terra antes de comenzar.")
Sys.setenv(PROJ_NETWORK = "OFF", GDAL_PAM_ENABLED = "NO")

# 1. Comprobar los originales. Algunos archivos de texto tienen saltos de línea de Windows.
fuentes <- read.csv("03_metadatos/data_sources.csv", encoding = "UTF-8", colClasses = "character")
originales <- fuentes[startsWith(fuentes$archivo_relativo, "01_datos_originales/"), ]
archivos <- originales$archivo_relativo
stopifnot(!anyDuplicated(fuentes$id_fuente), !anyDuplicated(archivos),
          length(archivos) > 0, all(nzchar(originales$md5)))
faltan <- archivos[!file.exists(archivos)]
if (length(faltan)) stop("Faltan archivos originales\n", paste(faltan, collapse = "\n"))
huella <- tools::md5sum(archivos)
valida <- huella == originales$md5 | huella == originales$md5_crlf
if (any(!valida | is.na(valida))) {
  stop("Revisar los originales modificados\n", paste(archivos[!valida | is.na(valida)], collapse = "\n"))
}

# 2. Ejecutar los módulos disponibles en el orden del equipo.
for (carpeta in c("02_datos_procesados", "05_hec_hms", "06_figuras", "07_tablas")) {
  dir.create(carpeta, showWarnings = FALSE)
}
scripts_tp02 <- c("00_setup.R", "01_cuenca_morfometria.R", "02_precipitacion.R",
                  "03_caudales.R", "04_maximos_p.R", "05_maximos_q.R", "06_regimen_descriptivos.R")

# Los ajustes estadísticos son independientes del evento observado.
if (requireNamespace("fitdistrplus", quietly = TRUE) && requireNamespace("extRemes", quietly = TRUE)) {
  scripts_tp02 <- c(scripts_tp02, "09_ajuste_q.R", "10_sensibilidad_registro.R", "11_cuantiles_ic.R")
} else {
  warning("No se recalcularán 09 a 11. Se necesitan fitdistrplus y extRemes.", immediate. = TRUE)
}
scripts_tp02 <- c(scripts_tp02, "12_evento_observado.R", "13_cn_tiempos.R")
for (archivo_tp02 in scripts_tp02) {
  message("Ejecutando ", archivo_tp02)
  source(file.path("04_scripts", archivo_tp02), encoding = "UTF-8")
}
stopifnot(identical(config_tp02$codigo_dga, "10362001"))
capture.output(sessionInfo(), file = "03_metadatos/R_sessionInfo.txt")
message("Módulos ejecutados en esta sesión: ", paste(substr(scripts_tp02, 1, 2), collapse = ", "))

# TP02 · Río Damas en Tacamó · Equipo 02
# Abrir el proyecto de RStudio desde la raíz. Ejecutar en una sesión limpia.
# source("run_all.R", encoding = "UTF-8")
# Se instalarán desde CRAN los paquetes que R no pueda cargar.

Sys.setenv(PROJ_NETWORK = "OFF", GDAL_PAM_ENABLED = "NO")

# 1. Comprobar los scripts y las entradas antes de instalar paquetes.
scripts_tp02 <- c(
  "00_setup.R",
  "01_cuenca_morfometria.R",
  "02_precipitacion.R",
  "03_caudales.R",
  "04_maximos_p.R",
  "05_maximos_q.R",
  "06_regimen_descriptivos.R",
  # Al integrar el PR #13, insertar aquí los módulos 07 y 08 de precipitación.
  "09_ajuste_q.R",
  "10_sensibilidad_registro.R",
  "11_cuantiles_ic.R",
  "12_evento_observado.R",
  "13_cn_tiempos.R"
)
rutas_tp02 <- c("03_metadatos/data_sources.csv", "03_metadatos/parametros.csv",
                file.path("04_scripts", scripts_tp02))
faltan_tp02 <- rutas_tp02[!file.exists(rutas_tp02)]
if (length(faltan_tp02) > 0) {
  stop("Abrir la raíz del TP02 y revisar la copia del proyecto.\n",
       "Faltan archivos:\n", paste(faltan_tp02, collapse = "\n"), call. = FALSE)
}

# Comprobar los originales. Algunos archivos de texto tienen saltos de línea de Windows.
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

# 2. Preparar los paquetes antes de iniciar los cálculos.
# Con los tres disponibles en la biblioteca de R no se consulta CRAN.
preparar_paquetes_tp02 <- function() {
  paquetes <- c("terra", "fitdistrplus", "extRemes")
  disponibles <- vapply(paquetes, requireNamespace, logical(1), quietly = TRUE)
  faltan <- paquetes[!disponibles]

  if (length(faltan) > 0) {
    message("Se intentará instalar desde CRAN: ", paste(faltan, collapse = ", "))
    tryCatch(
      install.packages(faltan, repos = "https://cloud.r-project.org"),
      error = function(e) message("Error de instalación: ", conditionMessage(e))
    )
    # Una descarga fallida puede producir solo una advertencia. Volver a comprobar.
    disponibles <- vapply(paquetes, requireNamespace, logical(1), quietly = TRUE)
    if (!all(disponibles)) {
      stop("No se pudieron cargar: ", paste(paquetes[!disponibles], collapse = ", "),
           ". Revisar conexión, permisos y versión de R. Preparar los paquetes ",
           "en una sesión con internet y volver a ejecutar run_all.R. ",
           "No se inició ningún cálculo.", call. = FALSE)
    }
  }
  for (p in paquetes) message("Paquete disponible: ", p, " ", as.character(utils::packageVersion(p)))
}
preparar_paquetes_tp02()

# 3. Cada módulo es obligatorio. Un error de R detiene la ejecución.
for (carpeta in c("02_datos_procesados", "05_hec_hms", "06_figuras", "07_tablas")) {
  dir.create(carpeta, showWarnings = FALSE)
}
for (archivo_tp02 in scripts_tp02) {
  message("Ejecutando ", archivo_tp02)
  source(file.path("04_scripts", archivo_tp02), encoding = "UTF-8")
}
stopifnot(identical(config_tp02$codigo_dga, "10362001"))

# 4. Registrar la sesión al terminar el recorrido de los módulos.
capture.output(sessionInfo(), file = "03_metadatos/R_sessionInfo.txt")
message("TP02 | Módulos ejecutados: ", paste(substr(scripts_tp02, 1, 2), collapse = ", "))

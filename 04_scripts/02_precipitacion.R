# 02_precipitacion.R - TP-02 Rio Damas en Tacamo (DGA 10362001)
# Autora: Fernanda Ravanal. Tarea F-01 del plan de trabajo.
#
# Que hace:
#   1. Precipitacion DIARIA AREAL: toma la serie CR2MET v2.5 del TP-01 (media
#      ponderada sobre la cuenca) y deja p_diaria.csv para 04_maximos_p.R.
#   2. Precipitacion HORARIA del evento: lee las descargas originales de INIA
#      Agromet, revisa su calidad y deja p_sub.csv (una columna por estacion y
#      la media de las disponibles) para 12_evento_observado.R.
#
# Entradas (sin modificar):
#   01_datos_originales/precipitacion/cr2met/clima_CR2METv25_10362001_daily_1960-2021.csv
#   01_datos_originales/precipitacion/agromet/Agromet_<codigo>_<nombre>_<inicio>_<fin>.csv
#
# Salidas:
#   02_datos_procesados/p_diaria.csv     fecha, P_mm
#   02_datos_procesados/p_sub.csv        fecha_hora_inicio, fecha_hora_fin, P de cada estacion (mm/h), P_media_mm, n_estaciones
#   07_tablas/control_p_sub.csv          control de calidad de cada estacion horaria
#
# Nota:
# Horas con T = 0 y HR = 0 a la vez: la estacion no midio (Agromet rellena con ceros)
#
# Solo usa R base. Ejecutar desde la carpeta principal del repositorio.

if (!file.exists("README.md") || !dir.exists("04_scripts")) {
  stop("Ejecuta el script desde la carpeta principal del repositorio.", call. = FALSE)
}
if (!exists("config_tp02")) source(file.path("04_scripts", "00_setup.R"), encoding = "UTF-8")

dir_orig  <- "01_datos_originales/precipitacion"
dir_proc  <- "02_datos_procesados"
dir_tabla <- "07_tablas"
dir.create(dir_proc, showWarnings = FALSE, recursive = TRUE)
dir.create(dir_tabla, showWarnings = FALSE, recursive = TRUE)

# ---------------------------------------------------------------------------
# 1. Precipitacion diaria areal (CR2MET v2.5)
# ---------------------------------------------------------------------------

f_cr2 <- file.path(dir_orig, "cr2met", "clima_CR2METv25_10362001_daily_1960-2021.csv")
if (!file.exists(f_cr2)) stop("No existe ", f_cr2, call. = FALSE)

cr2 <- read.csv(f_cr2, stringsAsFactors = FALSE)
cr2$fecha <- as.Date(cr2$fecha)
stopifnot(!anyNA(cr2$fecha), !anyDuplicated(cr2$fecha),
          all(diff(cr2$fecha) == 1), all(cr2$P_mm >= 0, na.rm = TRUE))

p_diaria <- data.frame(fecha = format(cr2$fecha), P_mm = cr2$P_mm)
write.csv(p_diaria, file.path(dir_proc, "p_diaria.csv"), row.names = FALSE)
cat("p_diaria.csv:", nrow(p_diaria), "dias,", min(p_diaria$fecha), "a",
    max(p_diaria$fecha), "| NA:", sum(is.na(p_diaria$P_mm)), "\n")

# ---------------------------------------------------------------------------
# 2. Precipitacion horaria (INIA Agromet)
# ---------------------------------------------------------------------------

archivos <- list.files(file.path(dir_orig, "agromet"), pattern = "^Agromet_.*\\.csv$",
                       full.names = TRUE)
if (!length(archivos)) stop("No hay archivos de Agromet en ", dir_orig, call. = FALSE)

# Quita caracteres invisibles (p. ej. U+200C, que trae la exportacion a Excel)
limpiar <- function(v) trimws(gsub("[​‌‍﻿]", "", v))
num_coma <- function(v) as.numeric(sub(",", ".", limpiar(v), fixed = TRUE))

leer_agromet <- function(f) {
  x <- read.csv(f, colClasses = "character", check.names = FALSE,
                na.strings = c("--", ""), fileEncoding = "UTF-8")
  x[] <- lapply(x, limpiar)
  x[x == "--"] <- NA
  col_p <- grep("^Precipitaci", names(x), value = TRUE)
  if (length(col_p) != 1) stop("No encuentro la columna de precipitacion en ", f, call. = FALSE)
  data.frame(
    t  = as.POSIXct(x[["Fecha Hora"]], format = "%d-%m-%Y %H:%M", tz = "UTC"),
    P  = num_coma(x[[col_p]]),
    T  = num_coma(x[["Temp. promedio aire"]]),
    HR = num_coma(x[["Humed. rel. promedio"]])
  )
}

estacion_de <- function(f) sub("^Agromet_(\\d+_[^_]+)_.*$", "AG\\1", basename(f))

# Agromet a veces corta una consulta larga (en Osorno, en el 15 de junio):
# una misma estacion puede venir en varios archivos y aqui se unen.
por_estacion <- split(archivos, sapply(archivos, estacion_de))

series <- list(); control <- list()
for (est in names(por_estacion)) {
  fs <- por_estacion[[est]]
  a <- do.call(rbind, lapply(fs, leer_agromet))
  f <- paste(basename(fs), collapse = "; ")
  if (anyNA(a$t)) stop("Fechas que no se pueden leer en ", f, call. = FALSE)

  # Duplicados entre archivos que se traslapan: si repiten el valor se deja uno
  conflicto <- tapply(a$P, a$t, function(v) length(unique(v[!is.na(v)])) > 1)
  if (any(conflicto)) stop(est, ": horas repetidas con valores distintos: ",
                           paste(names(conflicto)[conflicto][1:min(3, sum(conflicto))], collapse = ", "),
                           call. = FALSE)
  dup <- sum(duplicated(a$t))
  a <- a[!duplicated(a$t), ]
  a <- a[order(a$t), ]

  sin_medir <- !is.na(a$T) & !is.na(a$HR) & a$T == 0 & a$HR == 0
  negativos <- !is.na(a$P) & a$P < 0
  a$P[sin_medir | negativos] <- NA

  completo <- data.frame(t = seq(min(a$t), max(a$t), by = "hour"))
  faltan_filas <- nrow(completo) - nrow(a)
  a <- merge(completo, a, by = "t", all.x = TRUE)

  # Horas sospechosas: mas de 30 mm en una hora (solo se marcan)
  altas <- sum(a$P > 30, na.rm = TRUE)

  series[[est]] <- setNames(data.frame(a$t, a$P), c("t", est))
  control[[est]] <- data.frame(
    estacion = est, archivos = f,
    inicio = format(min(a$t), "%Y-%m-%d %H:%M"), fin = format(max(a$t), "%Y-%m-%d %H:%M"),
    horas = nrow(a), horas_sin_dato = sum(is.na(a$P)), filas_ausentes = faltan_filas,
    duplicadas = dup, sin_medir_T0_HR0 = sum(sin_medir), negativas = sum(negativos),
    horas_sobre_30mm = altas, P_total_mm = round(sum(a$P, na.rm = TRUE), 1),
    P_max_horaria_mm = max(a$P, na.rm = TRUE)
  )
}

p_sub <- Reduce(function(x, y) merge(x, y, by = "t", all = TRUE), series)
cols <- setdiff(names(p_sub), "t")
p_sub$P_media_mm <- round(rowMeans(p_sub[, cols, drop = FALSE], na.rm = TRUE), 2)
p_sub$P_media_mm[is.nan(p_sub$P_media_mm)] <- NA
p_sub$n_estaciones <- rowSums(!is.na(p_sub[, cols, drop = FALSE]))
# Hora local de Chile y Agromet marca el INICIO
p_sub$fecha_hora_inicio <- format(p_sub$t, "%Y-%m-%d %H:%M")
p_sub$fecha_hora_fin    <- format(p_sub$t + 3600, "%Y-%m-%d %H:%M")
p_sub <- p_sub[, c("fecha_hora_inicio", "fecha_hora_fin", cols, "P_media_mm", "n_estaciones")]

write.csv(p_sub, file.path(dir_proc, "p_sub.csv"), row.names = FALSE)
control <- do.call(rbind, control)
write.csv(control, file.path(dir_tabla, "control_p_sub.csv"), row.names = FALSE)

cat("p_sub.csv:", nrow(p_sub), "horas,", p_sub$fecha_hora_inicio[1], "a",
    p_sub$fecha_hora_inicio[nrow(p_sub)], "| estaciones:", paste(cols, collapse = ", "), "\n")
print(control[, c("estacion", "horas", "horas_sin_dato", "sin_medir_T0_HR0",
                  "P_total_mm", "P_max_horaria_mm")], row.names = FALSE)

# 04_maximos_p.R - TP-02 Rio Damas en Tacamo (DGA 10362001)
# Autora: Fernanda Ravanal. Tarea F-02 del plan de trabajo.
#
# Que hace:
#   Lee la precipitacion diaria preparada por 02_precipitacion.R, revisa su
#   calidad, aplica el criterio de inclusion de anios y extrae el maximo anual
#   de acumulacion diaria, P1d,max (mm), con su fecha.
#
# Entrada:
#   02_datos_procesados/p_diaria.csv   columnas: fecha (AAAA-MM-DD), P_mm
#
# Salidas:
#   02_datos_procesados/max_p.csv      un maximo por anio, incluido o no, con motivo
#   07_tablas/cobertura_p.csv          cobertura y lagunas de cada anio
#
# Definicion:
#   P1d,max es el maximo anual de la acumulacion DIARIA. No es el maximo movil
#   de 24 h (P24h,max), que exige datos subdiarios. Con CR2MET v2.5 la serie es
#   ademas un promedio AREAL de la cuenca, no un registro puntual.
#
# Regla (B2): no se rellenan maximos anuales faltantes. Un anio que
# no cumple el criterio queda fuera; su maximo se informa, pero no se ajusta.
# Regla (B3): un valor extremo no se elimina solo por ser grande.
# Este script lo marca para revisar y nunca lo excluye.
#
# Solo usa R base. Ejecutar desde la carpeta principal del repositorio.

if (!exists("config_tp02")) source(file.path("04_scripts", "00_setup.R"), encoding = "UTF-8")

# ---------------------------------------------------------------------------
# 1. Parametros del criterio de inclusion
#    Si 03_metadatos/parametros.csv (leido por 00_setup.R como config_tp02) trae columnas con estos nombres, se usan esos valores.
# ---------------------------------------------------------------------------

leer_parametro <- function(nombre, defecto) {
  for (obj in c("config_tp02", "config_tp")) {
    if (exists(obj, inherits = TRUE)) {
      cfg <- get(obj, inherits = TRUE)
      valor <- cfg[[nombre]]
      if (!is.null(valor) && length(valor) == 1 && !is.na(valor) && nzchar(valor)) {
        return(if (is.numeric(defecto)) as.numeric(valor) else valor)
      }
    }
  }
  defecto
}

# "calendario" (enero-diciembre) o "hidrologico" (abril-marzo, rotulado por el
# anio en que empieza: 1987 = abril 1987 a marzo 1988).
tipo_anio <- leer_parametro("p_tipo_anio", "calendario")

# Fraccion minima de dias con dato en el anio.
cobertura_min_anual <- leer_parametro("p_cobertura_min_anual", 0.90)

# Estacion de crecidas: meses donde caen los maximos (en 1960-2021, 53 de los
# 62 maximos de CR2MET cayeron entre abril y agosto).
meses_crecidas <- 4:9

# Laguna (dias seguidos sin dato) mas larga permitida dentro de la estacion de
# crecidas. En una laguna larga en invierno se puede esconder el maximo del anio.
laguna_max_crecidas <- leer_parametro("p_laguna_max_crecidas", 5)

# Anio que se imprime para la verificacion a mano (F-02).
anio_verificacion <- leer_parametro("p_anio_verificacion", 1977)

archivo_entrada <- "02_datos_procesados/p_diaria.csv"
archivo_max <- "02_datos_procesados/max_p.csv"
archivo_cobertura <- "07_tablas/cobertura_p.csv"

# ---------------------------------------------------------------------------
# 2. Comprobaciones de inicio
# ---------------------------------------------------------------------------

if (!file.exists("README.md") || !dir.exists("04_scripts")) {
  stop("Ejecuta el script desde la carpeta principal del repositorio.",
       call. = FALSE)
}
if (!file.exists(archivo_entrada)) {
  stop("No existe ", archivo_entrada, ". Corre antes 02_precipitacion.R.",
       call. = FALSE)
}
if (!tipo_anio %in% c("calendario", "hidrologico")) {
  stop("tipo_anio debe ser 'calendario' o 'hidrologico'.", call. = FALSE)
}

dir.create("02_datos_procesados", showWarnings = FALSE, recursive = TRUE)
dir.create("07_tablas", showWarnings = FALSE, recursive = TRUE)

# ---------------------------------------------------------------------------
# 3. Lectura y control de calidad de la serie diaria
# ---------------------------------------------------------------------------

p <- read.csv(archivo_entrada, stringsAsFactors = FALSE,
              fileEncoding = "UTF-8")

if (!all(c("fecha", "P_mm") %in% names(p))) {
  stop("p_diaria.csv debe traer las columnas 'fecha' y 'P_mm'.", call. = FALSE)
}

p$fecha <- as.Date(p$fecha)
if (anyNA(p$fecha)) {
  stop("Hay fechas que no se pueden leer como AAAA-MM-DD.", call. = FALSE)
}
p$P_mm <- as.numeric(p$P_mm)

# Fechas duplicadas: si repiten el mismo valor se deja una; si no, se detiene
# (no hay forma objetiva de elegir).
dup <- duplicated(p$fecha) | duplicated(p$fecha, fromLast = TRUE)
if (any(dup)) {
  conflicto <- tapply(p$P_mm[dup], p$fecha[dup],
                      function(v) length(unique(v)) > 1)
  if (any(conflicto)) {
    stop("Fechas duplicadas con valores distintos: ",
         paste(names(conflicto)[conflicto], collapse = ", "), call. = FALSE)
  }
  message("Se quitaron ", sum(duplicated(p$fecha)),
          " filas duplicadas con el mismo valor.")
  p <- p[!duplicated(p$fecha), ]
}

# Negativos: imposibles en precipitacion. Pasan a dato faltante y se cuentan.
negativos <- !is.na(p$P_mm) & p$P_mm < 0
if (any(negativos)) {
  message("Valores negativos pasados a NA: ", sum(negativos))
  p$P_mm[negativos] <- NA
}

# Dias que no estan como fila: se completa el calendario para que cuenten
# como faltantes. Un dia saltado no da error y acorta la suma sin avisar.
calendario <- data.frame(fecha = seq(min(p$fecha), max(p$fecha), by = "day"))
dias_sin_fila <- nrow(calendario) - nrow(p)
p <- merge(calendario, p, by = "fecha", all.x = TRUE)
p <- p[order(p$fecha), ]

cat("Serie diaria:", format(min(p$fecha)), "a", format(max(p$fecha)), "|",
    nrow(p), "dias |", sum(is.na(p$P_mm)), "faltantes (",
    dias_sin_fila, "sin fila ) |", sum(negativos), "negativos\n")

# ---------------------------------------------------------------------------
# 4. Anio de cada dia
# ---------------------------------------------------------------------------

anio_cal <- as.integer(format(p$fecha, "%Y"))
mes <- as.integer(format(p$fecha, "%m"))

if (tipo_anio == "calendario") {
  p$anio <- anio_cal
  inicio_anio <- function(a) as.Date(sprintf("%d-01-01", a))
  fin_anio <- function(a) as.Date(sprintf("%d-12-31", a))
} else {
  p$anio <- ifelse(mes >= 4, anio_cal, anio_cal - 1L)
  inicio_anio <- function(a) as.Date(sprintf("%d-04-01", a))
  fin_anio <- function(a) as.Date(sprintf("%d-03-31", a + 1L))
}
p$mes <- mes

# Laguna mas larga: dias seguidos con NA.
laguna_mas_larga <- function(x) {
  if (!length(x) || !anyNA(x)) return(0L)
  r <- rle(is.na(x))
  max(r$lengths[r$values])
}

# ---------------------------------------------------------------------------
# 5. Cobertura, criterio de inclusion y maximo de cada anio
# ---------------------------------------------------------------------------

anios <- sort(unique(p$anio))

filas <- lapply(anios, function(a) {
  # Se mide contra el anio completo, aunque la serie empiece o termine dentro
  # de el: los anios incompletos en los bordes quedan con cobertura baja.
  dias_anio <- as.integer(fin_anio(a) - inicio_anio(a)) + 1L
  x <- p[p$anio == a, ]
  con_dato <- sum(!is.na(x$P_mm))

  cre <- x[x$mes %in% meses_crecidas, ]
  dias_cre_esperados <- sum(as.integer(format(
    seq(inicio_anio(a), fin_anio(a), by = "day"), "%m")) %in% meses_crecidas)
  cre_con_dato <- sum(!is.na(cre$P_mm))
  # Los dias de crecidas fuera del rango de la serie tambien son laguna.
  laguna_cre <- laguna_mas_larga(cre$P_mm) +
    (dias_cre_esperados - nrow(cre))

  cob <- con_dato / dias_anio
  cob_cre <- cre_con_dato / dias_cre_esperados

  motivos <- character(0)
  if (cob < cobertura_min_anual) {
    motivos <- c(motivos, sprintf("cobertura anual %.1f %% < %.0f %%",
                                  100 * cob, 100 * cobertura_min_anual))
  }
  if (laguna_cre > laguna_max_crecidas) {
    motivos <- c(motivos, sprintf(
      "laguna de %d dias en estacion de crecidas (max %d)",
      as.integer(laguna_cre), as.integer(laguna_max_crecidas)))
  }

  if (con_dato > 0) {
    i <- which.max(x$P_mm)
    pmax <- x$P_mm[i]
    fmax <- x$fecha[i]
  } else {
    pmax <- NA_real_
    fmax <- as.Date(NA)
  }

  data.frame(
    anio = a,
    inicio = inicio_anio(a),
    fin = fin_anio(a),
    dias_esperados = dias_anio,
    dias_con_dato = con_dato,
    cobertura_pct = round(100 * cob, 2),
    cobertura_crecidas_pct = round(100 * cob_cre, 2),
    laguna_max_crecidas_dias = as.integer(laguna_cre),
    fecha_max = fmax,
    P1d_max_mm = pmax,
    incluido = length(motivos) == 0,
    motivo_exclusion = if (length(motivos)) paste(motivos, collapse = "; ")
                       else "",
    stringsAsFactors = FALSE
  )
})
tabla <- do.call(rbind, filas)

# ---------------------------------------------------------------------------
# 6. Marcas para revisar (no excluyen nada)
# ---------------------------------------------------------------------------

inc <- tabla$incluido
revisar <- rep("", nrow(tabla))
agregar <- function(txt, cond, nota) ifelse(cond,
  ifelse(nzchar(txt), paste(txt, nota, sep = "; "), nota), txt)

# a) Maximo en el primer o ultimo dia del anio: la tormenta puede estar partida
#    entre dos anios y contarse dos veces.
borde <- !is.na(tabla$fecha_max) &
  (tabla$fecha_max == tabla$inicio | tabla$fecha_max == tabla$fin)
revisar <- agregar(revisar, borde, "maximo en el borde del anio")

# b) Maximos de anios seguidos separados por menos de 3 dias: posible
#    mismo evento.
separacion <- c(NA, diff(as.numeric(tabla$fecha_max)))
mismo_evento <- !is.na(separacion) & separacion < 3
revisar <- agregar(revisar, mismo_evento,
                   "a menos de 3 dias del maximo del anio anterior")

# c) Atipico por la regla de Tukey (Q3 + 1,5 IQR) sobre los anios incluidos.
#    Solo pide revisar la fuente (prensa, estacion vecina); no se elimina.
q <- quantile(tabla$P1d_max_mm[inc], c(0.25, 0.75), na.rm = TRUE)
umbral_atipico <- q[2] + 1.5 * (q[2] - q[1])
atipico <- !is.na(tabla$P1d_max_mm) & tabla$P1d_max_mm > umbral_atipico
revisar <- agregar(revisar, atipico, sprintf(
  "sobre Q3 + 1,5 IQR (%.2f mm): revisar fuente, no excluir", umbral_atipico))

tabla$revisar <- revisar

# ---------------------------------------------------------------------------
# 7. Comprobacion interna y verificacion a mano
# ---------------------------------------------------------------------------

# Cada maximo debe ser igual al mayor valor diario del anio en la serie.
for (k in which(!is.na(tabla$P1d_max_mm))) {
  v <- p$P_mm[p$anio == tabla$anio[k]]
  stopifnot(isTRUE(all.equal(tabla$P1d_max_mm[k], max(v, na.rm = TRUE))))
}

if (anio_verificacion %in% tabla$anio) {
  x <- p[p$anio == anio_verificacion & !is.na(p$P_mm), c("fecha", "P_mm")]
  x <- x[order(-x$P_mm), ][1:3, ]
  cat("\nVerificacion a mano, anio", anio_verificacion,
      "- los tres dias mas lluviosos:\n")
  print(x, row.names = FALSE)
}

# ---------------------------------------------------------------------------
# 8. Escritura
# ---------------------------------------------------------------------------

fuente <- "CR2MET v2.5, P media areal de la cuenca (ver 03_metadatos)"

max_p <- data.frame(
  anio = tabla$anio,
  tipo_anio = tipo_anio,
  fecha_max = format(tabla$fecha_max),
  P1d_max_mm = round(tabla$P1d_max_mm, 3),
  variable = "P1d,max: maximo anual de acumulacion diaria (no movil de 24 h)",
  duracion = "1 dia",
  unidad = "mm",
  fuente = fuente,
  cobertura_pct = tabla$cobertura_pct,
  incluido = tabla$incluido,
  motivo_exclusion = tabla$motivo_exclusion,
  revisar = tabla$revisar,
  stringsAsFactors = FALSE
)

cobertura_p <- data.frame(
  anio = tabla$anio,
  inicio = format(tabla$inicio),
  fin = format(tabla$fin),
  dias_esperados = tabla$dias_esperados,
  dias_con_dato = tabla$dias_con_dato,
  cobertura_pct = tabla$cobertura_pct,
  cobertura_crecidas_pct = tabla$cobertura_crecidas_pct,
  laguna_max_crecidas_dias = tabla$laguna_max_crecidas_dias,
  decision = ifelse(tabla$incluido, "incluido", "excluido"),
  motivo = tabla$motivo_exclusion,
  stringsAsFactors = FALSE
)

write.csv(max_p, archivo_max, row.names = FALSE, fileEncoding = "UTF-8")
write.csv(cobertura_p, archivo_cobertura, row.names = FALSE,
          fileEncoding = "UTF-8")

# ---------------------------------------------------------------------------
# 9. Resumen en consola
# ---------------------------------------------------------------------------

v <- tabla$P1d_max_mm[inc]
cat("\nCriterio: anio", tipo_anio, "| cobertura >=",
    100 * cobertura_min_anual, "% | laguna en meses",
    paste(range(meses_crecidas), collapse = "-"), "<=",
    laguna_max_crecidas, "dias\n")
cat("Anios incluidos:", sum(inc), "de", nrow(tabla),
    "| excluidos:", sum(!inc), "\n")
if (any(!inc)) {
  print(tabla[!inc, c("anio", "cobertura_pct", "motivo_exclusion")],
        row.names = FALSE)
}
cat(sprintf(
  "P1d,max incluidos (mm): n = %d, min %.2f, mediana %.2f, media %.2f, de %.2f, max %.2f\n",
  length(v), min(v), median(v), mean(v), sd(v), max(v)))
if (any(nzchar(tabla$revisar))) {
  cat("\nAnios marcados para revisar:\n")
  print(tabla[nzchar(tabla$revisar),
              c("anio", "fecha_max", "P1d_max_mm", "revisar")],
        row.names = FALSE)
}
cat("\nEscrito:", archivo_max, "y", archivo_cobertura, "\n")

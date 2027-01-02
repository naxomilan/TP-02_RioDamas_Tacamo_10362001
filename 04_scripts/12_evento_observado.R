# V-02. Crecida del Damas en Tacamó. Ejecutar después de 01, 02 y 03.
# Este script usa solo R base.

local({
  leer <- function(ruta) read.csv(ruta, encoding = "UTF-8")
  guardar <- function(x, ruta) write.csv(x, ruta, row.names = FALSE, fileEncoding = "UTF-8")
  p <- leer("02_datos_procesados/p_sub.csv")       # Fernanda, mm por hora
  q <- leer("02_datos_procesados/q_sub.csv")       # Alexis, m³/s cada 30 minutos
  est <- leer("07_tablas/v01_metadatos_estaciones.csv")
  m <- leer("07_tablas/morfometria.csv")

  # 1. Del 2 al 13 de mayo. Las dos series ya están en hora local (UTC-4).
  reloj <- "America/Santiago"
  inicio <- as.POSIXct("2026-05-02 00:00", tz = reloj)
  fin <- as.POSIXct("2026-05-14 00:00", tz = reloj)
  horas <- seq(inicio, fin - 3600, by = "hour")
  medias <- seq(inicio, fin - 1800, by = "30 min")
  rotulo <- function(t) format(t, "%Y-%m-%d %H:%M", tz = reloj)
  ventana <- function(t) t >= rotulo(inicio) & t < rotulo(fin)
  p <- p[ventana(p$fecha_hora_inicio), ]
  q <- q[ventana(q$fecha_hora), ]
  p <- p[order(p$fecha_hora_inicio), ]
  q <- q[order(q$fecha_hora), ]
  stopifnot(identical(p$fecha_hora_inicio, rotulo(horas)),
            identical(p$fecha_hora_fin, rotulo(horas + 3600)),
            identical(q$fecha_hora, rotulo(medias)))

  # 2. Cada pluviómetro aporta un tercio de la lluvia media del script 02.
  pluvios <- est[est$red == "INIA Agromet", ]
  lluvia <- p[pluvios$id]
  P <- p$P_media_mm
  Q <- q$Q_m3s
  stopifnot(ncol(lluvia) == 3, all(p$n_estaciones == 3), all(is.finite(as.matrix(lluvia))),
            all(lluvia >= 0), all(is.finite(P)),
            all(P == round(rowMeans(lluvia), 2)),
            all(is.finite(Q)), all(Q >= 0))
  zona <- est$zona_horaria[est$red == "DGA"]
  stopifnot(identical(zona, "UTC-4"), all(grepl("UTC-4.*inicio", pluvios$zona_horaria)),
            all(format(medias, "%z", tz = reloj) == "-0400"))
  cruce <- "Hora local UTC-4 adoptada para mayo. Sin desplazamiento."

  # Comparar los 48 registros de cada día con la serie diaria de la DGA.
  diario <- leer("02_datos_procesados/q_diario.csv")
  fechas <- substr(q$fecha_hora, 1, 10)
  medias_dia <- tapply(Q, fechas, mean)
  observado <- diario$Q_m3s[match(names(medias_dia), diario$fecha)]
  stopifnot(all(table(fechas) == 48), all(is.finite(observado)))
  error_dia <- abs(medias_dia - observado)

  # 3. Dos trapecios de 30 min por hora. Falta la lectura del 14 a medianoche.
  q0 <- Q[seq(1, length(Q), 2)]
  q30 <- Q[seq(2, length(Q), 2)]
  q60 <- c(q0[-1], NA)
  q_media <- (q0 + 2*q30 + q60) / 4
  punta <- which(Q == max(Q))
  volumen <- sum((head(Q, -1) + tail(Q, -1)) / 2 * 1800)  # Incluye flujo base.
  stopifnot(min(punta) > 1, max(punta) < length(Q), sum(is.na(q_media)) == 1)

  # 4. Tabla horaria, resumen y lluvia incremental para HEC-HMS.
  evento <- data.frame(fecha_hora_inicio = p$fecha_hora_inicio, fecha_hora_fin = p$fecha_hora_fin,
                       lluvia, P_media_mm = P, P_acum_mm = cumsum(P), n_estaciones = p$n_estaciones,
                       Q_inicio_m3s = q0, Q_30min_m3s = q30, Q_fin_m3s = q60,
                       Q_media_trap_m3s = q_media, hora_Q_completa = !is.na(q_media),
                       reloj_P = "UTC-4, inicio de hora", reloj_Q = zona, estado = "Hora local adoptada")
  guardar(evento, "02_datos_procesados/evento_pq.csv")
  resumen <- data.frame(
    inicio = rotulo(inicio), ultima_lectura_Q = rotulo(tail(medias, 1)),
    horas_P = length(P), registros_Q = length(Q), horas_con_Q_media = sum(is.finite(q_media)),
    metodo_lluvia = "Media aritmética de 3 estaciones", P_media_mm = sum(P),
    P_max_horaria_mm = max(P), mediana_km = m$mediana_distancia_pluvio_km,
    porcentaje_mas_de_10km = m$porcentaje_mas_de_10km,
    Q_inicial_m3s = Q[1], Q_final_m3s = tail(Q, 1), ascenso_m3s = max(Q) - Q[1],
    Qmax_inst_m3s = max(Q), horas_de_maximo = paste(rotulo(medias[punta]), collapse = " | "),
    antes_h = (min(punta) - 1)/2, despues_ultimo_h = (length(Q) - max(punta))/2,
    max_media_h_m3s = max(q_media, na.rm = TRUE), volumen_total_observado_m3 = volumen,
    duracion_Q_h = (length(Q) - 1)/2, zona_Q = zona, cruce = cruce,
    dif_max_diaria_m3s = max(error_dia), dif_media_diaria_m3s = mean(error_dia))
  guardar(resumen, "07_tablas/v02_resumen.csv")
  hms <- "05_hec_hms/entradas/v02"
  dir.create(hms, recursive = TRUE, showWarnings = FALSE)
  guardar(data.frame(inicio = p$fecha_hora_inicio, fin = p$fecha_hora_fin, P_incremental_mm = P),
          file.path(hms, "lluvia_media_aritmetica_1h.csv"))

  # 5. Las barras y la curva comparten el mismo eje de tiempo.
  dia_p <- 2 + (seq_along(P) - 1) / 24
  dia_q <- 2 + (seq_along(Q) - 1) / 48
  total <- formatC(sum(P), digits = 2, format = "f", decimal.mark = ",")
  maximo <- formatC(max(Q), digits = 3, format = "f", decimal.mark = ",")
  png("06_figuras/e5_01_hietograma_hidrograma_mayo_2026.png", 1920, 1080, res = 144, pointsize = 19)
  par(mfrow = c(2, 1), las = 1, bty = "l", xaxs = "i", yaxs = "i", mgp = c(2.5, 0.7, 0))
  par(mar = c(1.4, 4.3, 2.6, 1))
  plot(dia_p, P, type = "n", xlim = c(2, 14), ylim = c(0, 1.1*max(P)), xaxt = "n",
       xlab = "", ylab = "Lluvia (mm)", main = paste("Lluvia media horaria en la cuenca  · ", total, "mm en total"))
  rect(dia_p, 0, dia_p + 1/24, P, col = "#007664", border = NA)
  axis(1, at = 2:13 + 0.5, labels = 2:13, tick = FALSE, line = -0.45)

  par(mar = c(3.7, 4.3, 2, 1))
  plot(dia_q, Q, type = "l", col = "#00548F", lwd = 5, xlim = c(2, 14), ylim = c(0, 1.12*max(Q)),
       xaxt = "n", xlab = "", ylab = "Caudal (m³/s)", main = paste("Punta instantánea en Tacamó  · ", maximo, "m³/s"))
  points(dia_q[punta], Q[punta], pch = 19, col = "#AC3C17")
  etiqueta <- paste(format(medias[punta], "%H:%M", tz = reloj), collapse = " y ")
  text(max(dia_q[punta]), max(Q), etiqueta, pos = 4, offset = 1.1, font = 2, col = "#913416")
  axis(1, at = 2:13 + 0.5, labels = 2:13, tick = FALSE)
  mtext("E5 · Script 12 · Días de mayo de 2026 (UTC-4) · INIA Agromet y DGA 10362001", 1, 2.35, cex = 0.87)
  dev.off()
  message("Lluvia = ", total, " mm. Punta = ", maximo, " m³/s. ", cruce)
})

# V-02. Crecida del río Damas en Tacamó. Ejecutar después de 01, 02 y 03.
local({
  leer <- function(ruta) read.csv(ruta, encoding = "UTF-8")
  guardar <- function(x, ruta) write.csv(x, ruta, row.names = FALSE, fileEncoding = "UTF-8")
  p <- leer("02_datos_procesados/p_sub.csv")       # Fernanda, mm por hora
  q <- leer("02_datos_procesados/q_sub.csv")       # Alexis, m³/s cada 30 minutos
  est <- leer("07_tablas/v01_metadatos_estaciones.csv")
  m <- leer("07_tablas/morfometria.csv")

  # 1. Las fechas de P y Q ya vienen en hora local. En mayo rige UTC-4.
  # Conservamos las etiquetas de los archivos, sin sumar ni restar horas.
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

  # 2. Usar la misma media del script 02. Cada estación aporta un tercio.
  pluvios <- est[est$red == "INIA Agromet", ]
  lluvia <- p[pluvios$id]
  P <- p$P_media_mm
  Q <- q$Q_m3s
  stopifnot(ncol(lluvia) == 3, all(p$n_estaciones == 3), !anyNA(lluvia),
            all(lluvia >= 0), length(P) == length(horas), all(is.finite(P)),
            all(P == round(rowMeans(lluvia), 2)),
            length(Q) == length(medias), all(is.finite(Q)), all(Q >= 0))
  zona <- est$zona_horaria[est$red == "DGA"]
  stopifnot(identical(zona, "UTC-4"), all(grepl("UTC-4.*inicio", pluvios$zona_horaria)),
            all(format(medias, "%z", tz = reloj) == "-0400"))
  cruce <- "Hora local UTC-4 adoptada para mayo. Sin desplazamiento."

  # Verificar el corte diario de la DGA. Este control no identifica el huso UTC.
  diario <- leer("02_datos_procesados/q_diario.csv")
  fechas <- substr(q$fecha_hora, 1, 10)
  medias_dia <- tapply(Q, fechas, mean)
  observado <- diario$Q_m3s[match(names(medias_dia), diario$fecha)]
  stopifnot(all(table(fechas) == 48), all(is.finite(observado)))
  error_dia <- abs(medias_dia - observado)

  # 3. Caudal medio de cada hora por dos trapecios de 30 minutos.
  # Falta la lectura del 14 a las 00:00. Conservar la última lluvia y dejar Q media en NA.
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
  # Para el caudal observado, usar directamente q_sub.csv.

  # 5. Hietograma e hidrograma. Cada división vertical marca la medianoche.
  tinta <- "#102F48"
  azul <- "#00559F"
  verde <- "#007363"
  rojo <- "#B2340D"
  numero <- function(x, d = 1) formatC(x, digits = d, format = "f", decimal.mark = ",")
  dias <- 2:13
  t_p <- (seq_along(horas) - 1) / 24 + 2
  t_q <- (seq_along(medias) - 1) / 48 + 2
  dia_punta <- as.integer(format(medias[punta], "%d", tz = reloj))
  hora_punta <- format(medias[punta], "%H:%M", tz = reloj)
  etiqueta <- if (length(unique(dia_punta)) == 1) {
    paste(dia_punta[1], "de mayo,", paste(hora_punta, collapse = " y "))
  } else resumen$horas_de_maximo
  png("06_figuras/e5_01_hietograma_hidrograma_mayo_2026.png", 1920, 1080, res = 144, pointsize = 18, type = "cairo")
  par(mfrow = c(2, 1), oma = c(2.2, 0, 1.9, 0.7), las = 1, col = tinta, col.axis = tinta)
  panel <- function(marcas, titulo, dato, color) {
    plot(NA, xlim = c(2, 14), ylim = c(0, max(marcas)), xaxs = "i", yaxs = "i",
         axes = FALSE, xlab = "", ylab = "")
    abline(v = 2:14, h = marcas, col = "#D8E1E8", lwd = 1.6)
    axis(2, at = marcas, lwd = 0, lwd.ticks = 0)
    mtext(titulo, 3, 0.45, adj = 0, font = 2, col = color, cex = 1.16)
    mtext(dato, 3, 0.45, adj = 1, font = 2, col = color, cex = 1.16)
  }
  par(mar = c(0.65, 3.7, 2.1, 0.6))
  panel(pretty(c(0, 1.06*max(P)), n = 4), "Lluvia por hora (mm)", paste("Media aritmética ·", numero(sum(P), 2), "mm"), verde)
  rect(t_p, 0, t_p + 1/24, P, col = verde, border = NA)
  mtext("Crecida del río Damas en Tacamó   ·   Mayo de 2026", 3, 0.3, outer = TRUE, font = 2, cex = 1.4)
  par(mar = c(1.8, 3.7, 2.0, 0.6))
  panel(seq(0, 25 * ceiling(max(Q)/25), 25), "Caudal instantáneo (m³/s)", paste("Máximo", numero(max(Q), 3), "m³/s"), azul)
  lines(t_q, Q, col = azul, lwd = 5)
  points(t_q[punta], Q[punta], pch = 19, col = rojo, cex = 1.1)
  text(max(t_q[punta]) + 0.35, max(Q), etiqueta, adj = 0, font = 2, col = rojo)
  axis(1, at = dias + 0.5, labels = dias, tick = FALSE, line = -0.3, font = 2)
  mtext("E5   ·   INIA Agromet y DGA 10362001   ·   Días de mayo   ·   Hora local UTC-4",
        1, 0.5, outer = TRUE, cex = 0.92)
  dev.off()

  message("Lluvia = ", numero(sum(P), 2), " mm. Punta = ", numero(max(Q), 3), " m³/s. ", cruce)
})

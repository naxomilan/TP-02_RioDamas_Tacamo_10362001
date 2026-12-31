# V-03. Pérdidas y tiempos en Tacamó. Ejecutar después de 01, 02, 03 y 12.
# Antes de correr el script, cerrar los CSV abiertos en Excel.
library(terra)

local({
  leer <- function(ruta) read.csv(ruta, encoding = "UTF-8")
  guardar <- function(x, ruta) write.csv(x, ruta, row.names = FALSE, fileEncoding = "UTF-8")
  m <- leer("07_tablas/morfometria.csv")
  evento <- leer("07_tablas/v02_resumen.csv")
  pq <- leer("02_datos_procesados/evento_pq.csv")

  # 1. Leer la cobertura de CONAF en los centros de las celdas de la cuenca.
  fuentes <- leer("03_metadatos/data_sources.csv")
  rutas <- setNames(fuentes$archivo_relativo, fuentes$id_fuente)
  cuenca <- vect(rutas["TP01_LIMITE"])
  plantilla <- rast(rutas["TP01_DEM"])
  conaf <- vect(rutas["TP01_CONAF"])
  stopifnot(crs(conaf, describe = TRUE)$code == 32718,
            crs(plantilla, describe = TRUE)$code == 32718, all(res(plantilla) == 30))
  interior <- rasterize(cuenca, plantilla, field = 1, touches = FALSE)
  celdas <- which(values(interior, mat = FALSE) == 1)
  centros <- xyFromCell(plantilla, celdas)

  conaf$registro <- seq_len(nrow(conaf))
  mapa <- rasterize(conaf, plantilla, field = "registro", touches = FALSE)
  registro <- values(mapa, mat = FALSE)[celdas]
  tipo <- conaf$USO[registro]
  detalle <- conaf$USO_TIERRA[registro]
  uso <- rep(NA_character_, length(celdas))
  uso[tipo == "Bosques"] <- "bosque"
  uso[tipo == "Cuerpos de Agua"] <- "agua"
  uso[detalle == "Rotación Cultivo-Pradera"] <- "rotacion"
  uso[detalle == "Terreno de Uso Agrícola"] <- "cultivo"
  uso[detalle == "Praderas Perennes"] <- "pradera"
  uso[startsWith(detalle, "Matorral")] <- "matorral"
  uso[detalle == "Minería Industrial"] <- "mineria"
  uso[detalle == "Ciudades, Pueblos, Zonas Industriales"] <- "urbano"
  if (anyNA(uso)) stop("Hay centros sin cobertura o clases de CONAF sin asignar.")

  # 2. Comprobar los píxeles de suelo que tocan la cuenca, incluso en el borde.
  hsg <- rast(rutas["HYSOGS"])
  limite <- project(cuenca, crs(hsg))
  stopifnot(crs(hsg, describe = TRUE)$code == 4326,
            xmin(hsg) <= xmin(limite), xmax(hsg) >= xmax(limite),
            ymin(hsg) <= ymin(limite), ymax(hsg) >= ymax(limite))
  ventana <- crop(hsg, limite, snap = "out")
  mascara <- setValues(rast(ventana), 1)
  tocadas <- unique(cells(mascara, limite, touches = TRUE)[, "cell"])
  clases <- values(ventana, mat = FALSE)[tocadas]
  stopifnot(length(clases) > 0, all(clases %in% 1:4))

  # Para el CN se cuenta cada centro de 30 m una vez. En esta cuenca hay grupos C y D.
  lonlat <- project(centros, crs(plantilla), crs(hsg))
  codigo <- extract(ventana, lonlat, method = "simple")[[1]]
  stopifnot(length(uso) == m$n_celdas, length(codigo) == length(uso), all(codigo %in% 3:4))
  grupo <- LETTERS[codigo]
  cruce <- as.data.frame(table(uso, grupo), stringsAsFactors = FALSE)
  cruce <- cruce[cruce$Freq > 0, ]
  names(cruce)[3] <- "celdas"
  cruce$area_km2 <- cruce$celdas * 30^2 / 1e6
  cruce$peso <- cruce$area_km2 / sum(cruce$area_km2)

  # 3. CN II de referencia por uso y grupo. Clase 23a y TR-55, tablas 2-2a a 2-2c.
  # Rotación en fase de pradera. Agua con aporte directo. Solo aparecen C y D.
  tabla <- data.frame(
    uso = c("rotacion", "cultivo", "bosque", "pradera", "matorral", "agua", "mineria", "urbano"),
    C   = c(81, 85, 73, 79, 70, 100, 91, 91),
    D   = c(85, 89, 79, 84, 77, 100, 94, 93)
  )
  fila <- match(cruce$uso, tabla$uso)
  stopifnot(!anyNA(fila))
  cruce$CN_II <- ifelse(cruce$grupo == "C", tabla$C[fila], tabla$D[fila])
  cruce$aporte_CN <- cruce$peso * cruce$CN_II
  CN_II <- sum(cruce$aporte_CN)
  stopifnot(abs(sum(cruce$area_km2) - m$area_plana_km2) < 0.001,
            abs(sum(cruce$peso) - 1) < 1e-8, CN_II > 0, CN_II < 100,
            abs(CN_II - weighted.mean(cruce$CN_II, cruce$celdas)) < 1e-8)

  # 4. Revisar el evento de V-02 y sumar la lluvia de los cinco días anteriores.
  P <- sum(pq$P_media_mm)
  horas <- as.POSIXct(pq$fecha_hora_inicio, tz = "America/Santiago")
  stopifnot(nrow(m) == 1, m$codigo_dga == 10362001, nrow(evento) == 1,
            evento$inicio == "2026-05-02 00:00", nrow(pq) == 288,
            is.finite(evento$volumen_total_observado_m3), evento$volumen_total_observado_m3 > 0,
            pq$fecha_hora_inicio[1] == evento$inicio, all(diff(as.numeric(horas)) == 3600),
            all(is.finite(pq$P_media_mm)), all(pq$P_media_mm >= 0), abs(P - evento$P_media_mm) < 1e-6)
  lluvia <- leer("02_datos_procesados/p_sub.csv")
  q <- leer("02_datos_procesados/q_diario.csv")
  dias <- as.Date(evento$inicio) - 5:1
  stopifnot(!anyDuplicated(lluvia$fecha_hora_inicio))
  lluvia_previa <- numeric(5)
  for (i in 1:5) {
    horas_dia <- paste(dias[i], sprintf("%02d:00", 0:23))
    dia <- lluvia[match(horas_dia, lluvia$fecha_hora_inicio), ]
    stopifnot(all(is.finite(dia$P_media_mm)), all(dia$P_media_mm >= 0), all(dia$n_estaciones == 3))
    lluvia_previa[i] <- sum(dia$P_media_mm)
  }
  q_previo <- q$Q_m3s[match(as.character(dias), q$fecha)]
  stopifnot(all(is.finite(q_previo)), all(q_previo >= 0))
  P5 <- sum(lluvia_previa)

  # Clase 23a, lámina 29. Se supone latencia de junio a agosto. De pulgadas a mm.
  mes <- as.integer(format(as.Date(evento$inicio), "%m"))
  limites <- if (mes %in% 6:8) c(0.5, 1.1) * 25.4 else c(1.4, 2.1) * 25.4
  clase <- 2
  if (P5 < limites[1]) clase <- 1
  if (P5 > limites[2]) clase <- 3

  CN_I <- 4.2 * CN_II / (10 - 0.058 * CN_II)
  CN_III <- 23 * CN_II / (10 + 0.13 * CN_II)
  humedad <- data.frame(ARC = c("I seca", "II referencia", "III humeda"),
                        CN = c(CN_I, CN_II, CN_III))
  lambda <- 0.20
  humedad$S_mm <- 25400 / humedad$CN - 254
  humedad$Ia_mm <- lambda * humedad$S_mm
  exceso <- pmax(P - humedad$Ia_mm, 0)
  humedad$Pe_mm <- exceso^2 / (exceso + humedad$S_mm)

  # El volumen observado incluye flujo base y termina 30 min antes.
  A <- m$area_km2
  Q_total_mm <- evento$volumen_total_observado_m3 / (1000 * A)
  humedad$Q_total_mm <- Q_total_mm
  humedad$supera_Q_total <- humedad$Pe_mm > Q_total_mm
  stopifnot(all(humedad$Pe_mm >= 0 & humedad$Pe_mm <= P), all(diff(humedad$Pe_mm) >= 0))

  # 5. Comparar tres tiempos de concentración en horas.
  L <- m$cauce_km                         # km
  J <- m$pendiente_media_terreno_m_m      # m/m
  H <- m$cota_media_m - m$cota_salida_m   # m
  stopifnot(A > 0, abs(A - m$area_plana_km2) < 0.1, L > 0, J > 0, J < 1, H > 0)
  bw <- 14.6 * L / (A^0.1 * J^0.2) / 60  # clase 23b, 2026, lámina 46. Minutos a horas
  esp <- 0.3 * L^0.76 / J^0.19            # clase 23b, 2025, lámina 11
  gia <- (4 * sqrt(A) + 1.5 * L) / (0.8 * sqrt(H))  # 23b, 2026, lámina 44
  tiempos <- data.frame(metodo = c("Bransby Williams", "Espana (clase)", "Giandotti"),
                        tc_h = c(bw, esp, gia), elegido = c(TRUE, FALSE, FALSE))
  tiempos$velocidad_equivalente_m_s <- L * 1000 / (tiempos$tc_h * 3600)
  tiempos$diferencia_pct <- 100 * (tiempos$tc_h / bw - 1)

  # 6. Parámetros iniciales para Ignacio. Retardo SCS de la clase 23c.
  tc <- bw
  paso <- 30   # minutos. Se conserva la lluvia original de 1 h.
  # Probar la otra fase de la rotación sin alterar la propuesta base.
  alternativo <- cruce$CN_II
  rot <- cruce$uso == "rotacion"
  alternativo[rot] <- ifelse(cruce$grupo[rot] == "C", 85, 89)
  CN_cultivo <- sum(cruce$peso * alternativo)

  # Elegir la fila de humedad que corresponde a la lluvia previa.
  inicial <- humedad[clase, ]
  base <- data.frame(
    area_km2 = A, CN = inicial$CN, S_mm = inicial$S_mm, lambda = lambda,
    Ia_mm = inicial$Ia_mm, tc_h = tc, retardo_min = 0.6 * tc * 60,
    paso_min = paso, lluvia_min = 60, metodo = "Bransby Williams",
    ARC = inicial$ARC, P_1mayo_mm = lluvia_previa[5],
    dias_previos = length(dias), P_previa_5dias_mm = P5,
    AMC_segun_P5 = inicial$ARC, CN_segun_P5 = inicial$CN,
    S_segun_P5_mm = inicial$S_mm, Ia_segun_P5_mm = inicial$Ia_mm,
    Pe_segun_P5_mm = inicial$Pe_mm,
    Q_previo_5dias_m3s = mean(q_previo),
    metodo_lluvia = evento$metodo_lluvia, P_evento_mm = P, Pe_mm = inicial$Pe_mm, Q_total_mm = Q_total_mm,
    CN_si_rotacion_en_cultivo = CN_cultivo, cruce_PQ = evento$cruce,
    estado = paste("Base según P5, condición", inicial$ARC,
                   "· Revisar la salida y contrastar con la escorrentía directa."),
    CN_II_referencia = CN_II)

  # 7. Sensibilidad de la pauta. Cambiar solo un factor en cada corrida.
  esc <- data.frame(escenario = c("base", "cn_menos", "cn_mas", "tc_menos", "tc_mas", "lambda_005"),
                    CN = pmin(100, base$CN * c(1, 0.9, 1.1, 1, 1, 1)),
                    tc_h = tc * c(1, 1, 1, 0.8, 1.2, 1),
                    lambda = c(rep(lambda, 5), 0.05), paso_min = paso)
  esc$S_mm <- 25400 / esc$CN - 254
  esc$Ia_mm <- esc$lambda * esc$S_mm
  esc$retardo_min <- 0.6 * esc$tc_h * 60
  stopifnot(esc$CN[1] == base$CN, esc$S_mm[1] == base$S_mm, esc$Ia_mm[1] == base$Ia_mm)
  # Paso menor que 0,29 veces el retardo mínimo (USACE, CPD-74B).
  stopifnot(all(esc$CN > 0 & esc$CN <= 100), all(paso < 0.29 * esc$retardo_min))

  dir.create("05_hec_hms/entradas/v03", recursive = TRUE, showWarnings = FALSE)
  guardar(cruce, "07_tablas/v03_ponderaciones.csv")
  guardar(humedad, "07_tablas/v03_humedad.csv")
  guardar(tiempos, "07_tablas/v03_tiempos.csv")
  guardar(base, "07_tablas/parametros_hms.csv")
  guardar(esc, "05_hec_hms/entradas/v03/escenarios.csv")

  # 8. Comparar los tiempos y mostrar el alcance del archivo de suelos.
  png("06_figuras/e5_02_tiempos_concentracion.png", 1920, 1080, res = 144, pointsize = 20)
  par(mar = c(3.5, 3, 3.5, 1), las = 1)
  barras <- barplot(tiempos$tc_h, names.arg = c("Bransby Williams", "España", "Giandotti"),
                    col = ifelse(tiempos$elegido, "#007664", "#8CAFC8"), border = NA,
                    ylim = c(0, 1.2 * max(tiempos$tc_h)), axes = FALSE,
                    main = "Tiempo de concentración en Tacamó")
  valor <- formatC(tiempos$tc_h, digits = 2, format = "f", decimal.mark = ",")
  text(barras, tiempos$tc_h, paste(valor, "h"), pos = 3, font = 2, cex = 1.2)
  mtext("Método elegido para mayo de 2026  ·  Bransby Williams", 3, 0.1, cex = 0.9)
  mtext("E5 · Script 13 · Morfometría del TP01 y fórmulas de la clase 23b (2025 y 2026)", 1, 2.2, cex = 0.8)
  dev.off()

  png("06_figuras/Cobertura_HYSOGs_Tacamo.png", 1920, 1080, res = 144, pointsize = 18)
  colores <- c("#F1C46D", "#A2DCC8", "#346B8C")
  plot(hsg, breaks = c(1.5, 2.5, 3.5, 4.5), col = colores, colNA = "#E6E8ED",
       legend = FALSE, axes = FALSE, mar = c(4.4, 1, 2.5, 1), main = "Grupos hidrológicos en Tacamó y su entorno")
  lines(limite, col = "white", lwd = 9)
  lines(limite, col = "#A31839", lwd = 5)
  par(xpd = NA)
  legend("bottom", c("Cuenca", "Grupo B", "Grupo C", "Grupo D", "Sin datos"), horiz = TRUE,
         inset = c(0, -0.104), lty = c(1, NA, NA, NA, NA), pch = c(NA, 15, 15, 15, 15),
         col = c("#A31839", colores, "#E6E8ED"), lwd = 5, pt.cex = 1.7, bty = "n", merge = TRUE)
  mtext("E5 · Script 13 · HYSOGs250m, Stanford (2026) y límite del TP01 · WGS 84", 1, 3.1, cex = 0.86)
  dev.off()

  if (base$Pe_mm > Q_total_mm) message("Revisar el balance. La lluvia efectiva supera la lámina total observada.")
  message("Lluvia previa = ", round(P5, 2), " mm. CN = ", round(base$CN, 2), " (", base$ARC, ").",
          " Tc = ", round(tc, 2), " h. Retardo = ", round(base$retardo_min, 1), " min. Paso = ", paso, " min.")
})

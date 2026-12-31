# V-03 | Río Damas en Tacamó | Pérdidas y tiempos para HEC-HMS
# Abrir el .Rproj. Ejecutar 00, 01, 02, 03 y 12 antes de este archivo. R base y terra.
# Fuentes y supuestos en 03_metadatos/V01_V02_V03.md
local({
  leer <- function(ruta) read.csv(ruta, encoding = "UTF-8")
  guardar <- function(x, ruta) write.csv(x, ruta, row.names = FALSE, fileEncoding = "UTF-8")
  m <- leer("07_tablas/morfometria.csv")
  evento <- leer("07_tablas/v02_resumen.csv")
  pq <- leer("02_datos_procesados/evento_pq.csv")
  # 1a. Identificar la cobertura en el centro de cada celda del DEM de V01.
  fuentes <- leer("03_metadatos/data_sources.csv")
  rutas <- setNames(fuentes$archivo_relativo, fuentes$id_fuente)
  cuenca <- terra::vect(rutas["TP01_LIMITE"])
  plantilla <- terra::rast(rutas["TP01_DEM"])
  conaf <- terra::vect(rutas["TP01_CONAF"])
  stopifnot(terra::crs(conaf, describe = TRUE)$code == 32718,
            terra::crs(plantilla, describe = TRUE)$code == 32718, all(terra::res(plantilla) == 30))
  # Mismo criterio que en 01. Se incluyen las celdas cuyo centro está dentro de la cuenca.
  interior <- terra::rasterize(cuenca, plantilla, field = 1, touches = FALSE)
  celdas <- which(terra::values(interior, mat = FALSE) == 1)
  centros <- terra::xyFromCell(plantilla, celdas)

  # Un código por polígono. Después recuperar los dos atributos de CONAF.
  conaf$registro <- seq_len(nrow(conaf))
  mapa <- terra::rasterize(conaf, plantilla, field = "registro", touches = FALSE)
  registro <- terra::values(mapa, mat = FALSE)[celdas]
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

  # 1b. Proyectar los centros al HYSOGs publicado por Stanford. Los grupos duales ya figuran como D.
  hsg <- terra::rast(rutas["HYSOGS"])
  stopifnot(terra::crs(hsg, describe = TRUE)$code == 4326)
  # Control de cobertura del archivo regional. Comprobar también el borde de la cuenca.
  limite <- terra::project(cuenca, terra::crs(hsg))
  stopifnot(terra::xmin(hsg) <= terra::xmin(limite), terra::xmax(hsg) >= terra::xmax(limite),
            terra::ymin(hsg) <= terra::ymin(limite), terra::ymax(hsg) >= terra::ymax(limite))
  ventana <- terra::crop(hsg, limite, snap = "out")
  # La plantilla de unos incluye posibles celdas sin datos al comprobar la cobertura.
  mascara <- terra::setValues(terra::rast(ventana), 1)
  tocadas <- unique(terra::cells(mascara, limite, touches = TRUE)[, "cell"])
  clases <- terra::values(ventana, mat = FALSE)[tocadas]
  stopifnot(length(clases) > 0, all(clases %in% 1:4))
  message(length(clases), " píxeles de suelo en contacto con la cuenca. Todos tienen dato válido.")

  lonlat <- terra::project(centros, terra::crs(plantilla), terra::crs(hsg))
  codigo <- terra::extract(ventana, lonlat, method = "simple")[[1]]
  stopifnot(all(codigo %in% 1:4))
  # Ponderar por uso y grupo en memoria. La tabla de salida resume cada combinación.
  suelo <- data.frame(uso = uso, grupo = LETTERS[codigo])

  # 1c. Verificar que el suelo corresponda a la misma cuenca y el mismo evento.
  P <- sum(pq$P_media_mm)
  horas <- as.POSIXct(pq$fecha_hora_inicio, tz = "America/Santiago")
  stopifnot(nrow(m) == 1, m$codigo_dga == 10362001, nrow(evento) == 1,
            evento$inicio == "2026-05-02 00:00", nrow(pq) == 288,
            is.finite(evento$volumen_total_observado_m3), evento$volumen_total_observado_m3 > 0,
            pq$fecha_hora_inicio[1] == evento$inicio, all(diff(as.numeric(horas)) == 3600),
            all(is.finite(pq$P_media_mm)), all(pq$P_media_mm >= 0), abs(P - evento$P_media_mm) < 1e-6,
            nrow(suelo) == m$n_celdas, !anyNA(suelo),
            all(suelo$grupo %in% c("C", "D")))

  # 2. Contar celdas por cobertura y grupo. Cada una representa 30 x 30 m.
  cruce <- as.data.frame(table(uso = suelo$uso, grupo = suelo$grupo), stringsAsFactors = FALSE)
  cruce <- cruce[cruce$Freq > 0, ]
  names(cruce)[3] <- "celdas"
  cruce$area_km2 <- cruce$celdas * 30 * 30 / 1e6
  cruce$peso <- cruce$area_km2 / sum(cruce$area_km2)

  # CN de referencia, condición II. Clase 23a y tablas 2-2a a 2-2c del TR-55.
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

  # 3. Cinco días previos. Una fecha sin 24 horas completas queda como NA.
  lluvia <- leer("02_datos_procesados/p_sub.csv")
  q <- leer("02_datos_procesados/q_diario.csv")
  stopifnot(!anyDuplicated(lluvia$fecha_hora_inicio))
  dias <- as.Date(evento$inicio) - 5:1
  lluvia_previa <- rep(NA_real_, 5)
  for (i in 1:5) {
    horas_dia <- paste(dias[i], sprintf("%02d:00", 0:23))
    dia <- lluvia[match(horas_dia, lluvia$fecha_hora_inicio), ]
    if (all(is.finite(dia$P_media_mm)) && all(dia$n_estaciones == 3)) {
      lluvia_previa[i] <- sum(dia$P_media_mm)
    }
  }
  q_previo <- q$Q_m3s[match(as.character(dias), q$fecha)]
  stopifnot(all(is.finite(q_previo)), all(q_previo >= 0))
  dias_completos <- sum(!is.na(lluvia_previa))

  # 4. Comparar condiciones secas, medias y húmedas.
  # Clase 23a, lámina 29. Latencia en junio, julio y agosto como aproximación.
  # La lluvia previa orienta la condición inicial del evento (lámina 39).
  P5 <- sum(lluvia_previa)
  mes <- as.integer(format(as.Date(evento$inicio), "%m"))
  latencia <- mes %in% 6:8
  limites <- if (latencia) c(0.5, 1.1) * 25.4 else c(1.4, 2.1) * 25.4
  if (dias_completos < 5) stop("Faltan horas de lluvia en los cinco días previos al evento.")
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

  # Control de escala. El volumen observado incluye el flujo base y termina 30 min antes.
  A <- m$area_km2
  Q_total_mm <- evento$volumen_total_observado_m3 / (1000 * A)
  humedad$Q_total_mm <- Q_total_mm
  humedad$supera_Q_total <- humedad$Pe_mm > Q_total_mm
  stopifnot(all(humedad$Pe_mm >= 0 & humedad$Pe_mm <= P), all(diff(humedad$Pe_mm) >= 0))

  # 5. Tiempo de concentración. Usar la longitud del cauce y la pendiente del terreno.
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

  # En mayo, P5 = 31,22 mm queda bajo 35,56 mm. Se usa la fila I (seca).
  inicial <- humedad[clase, ]
  base <- data.frame(area_km2 = A, CN = inicial$CN, S_mm = inicial$S_mm, lambda = lambda,
                     Ia_mm = inicial$Ia_mm, tc_h = tc, retardo_min = 0.6 * tc * 60,
                     paso_min = paso, lluvia_min = 60, metodo = "Bransby Williams",
                     ARC = inicial$ARC, P_1mayo_mm = lluvia_previa[5],
                     dias_previos = dias_completos, P_previa_5dias_mm = P5,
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
  # La primera fila debe coincidir con los parámetros que recibe Ignacio.
  stopifnot(esc$CN[1] == base$CN, esc$S_mm[1] == base$S_mm, esc$Ia_mm[1] == base$Ia_mm)
  # Paso menor que 0,29 veces el retardo mínimo (USACE, CPD-74B).
  stopifnot(all(esc$CN > 0 & esc$CN <= 100), all(paso < 0.29 * esc$retardo_min))

  dir.create("05_hec_hms/entradas/v03", recursive = TRUE, showWarnings = FALSE)
  guardar(cruce, "07_tablas/v03_ponderaciones.csv")
  guardar(humedad, "07_tablas/v03_humedad.csv")
  guardar(tiempos, "07_tablas/v03_tiempos.csv")
  guardar(base, "07_tablas/parametros_hms.csv")
  guardar(esc, "05_hec_hms/entradas/v03/escenarios.csv")

  # 8. Figura para la presentación. La primera barra corresponde al tiempo propuesto.
  png("06_figuras/e5_02_tiempos_concentracion.png", width = 1920, height = 1080, res = 150)
  par(mar = c(4.6, 11, 4.3, 2), las = 1, cex = 1.42, mgp = c(1.9, 0.55, 0))
  barras <- barplot(rev(tiempos$tc_h), horiz = TRUE, border = NA, xlim = c(0, 1.22 * max(tiempos$tc_h)),
                    names.arg = c("Giandotti", "España", "Bransby Williams"),
                    col = c("#97B4C9", "#97B4C9", "#00756C"), xlab = "Tiempo de concentración (h)")
  etiquetas <- formatC(rev(tiempos$tc_h), digits = 2, format = "f", decimal.mark = ",")
  text(rev(tiempos$tc_h), barras, etiquetas, pos = 4, font = 2)
  title("Río Damas en Tacamó", line = 2)
  mtext("Se propone Bransby Williams para la primera simulación", side = 3, line = 0.5, cex = 1.25)
  mtext("E5   ·   Mayo de 2026   ·   Morfometría TP01 y fórmulas de clase 23b (2025 y 2026)",
        side = 1, line = 3.45, cex = 1.03)
  dev.off()

  # Mapa de control. El marco representa la extensión completa de la descarga regional.
  png("06_figuras/Cobertura_HYSOGs_Tacamo.png", width = 1800, height = 1200,
      res = 150, pointsize = 16, type = "cairo")
  tinta <- "#122F42"
  par(mar = c(4.3, 2.9, 3.3, 0.9), fg = tinta, col = tinta, col.axis = tinta,
      col.main = tinta, xaxs = "i", yaxs = "i", mgp = c(2, 0.5, 0))
  xx <- c(terra::xmin(hsg), terra::xmax(hsg))
  yy <- c(terra::ymin(hsg), terra::ymax(hsg))
  colores <- c("#DCEBAD", "#EBC674", "#9DD5C2", "#34708C", "#E6EAED")
  codigos <- terra::values(hsg, mat = FALSE)
  codigos[is.na(codigos)] <- 5
  imagen <- matrix(colores[codigos], nrow = nrow(hsg), byrow = TRUE)
  plot(NA, xlim = xx, ylim = yy, asp = 1 / cos(mean(yy) * pi / 180),
       axes = FALSE, xlab = "", ylab = "")
  rasterImage(as.raster(imagen), xx[1], yy[1], xx[2], yy[2], interpolate = FALSE)
  rect(xx[1], yy[1], xx[2], yy[2], border = tinta, lwd = 2)
  partes <- terra::geom(limite)
  tramos <- split(seq_len(nrow(partes)), interaction(partes[, "geom"], partes[, "part"]))
  for (i in tramos) {
    lines(partes[i, "x"], partes[i, "y"], col = "white", lwd = 10)
    lines(partes[i, "x"], partes[i, "y"], col = "#961949", lwd = 5)
  }
  lon <- seq(-73.6, -72.2, 0.2)
  lat <- seq(-41, -40.3, 0.1)
  axis(1, at = lon, labels = paste0(format(-lon, nsmall = 1, decimal.mark = ","), "° O"),
       tck = -0.008, lwd = 0, lwd.ticks = 1, cex.axis = 0.76)
  axis(2, at = lat, labels = paste0(format(-lat, nsmall = 1, decimal.mark = ","), "° S"),
       tck = -0.008, lwd = 0, lwd.ticks = 1, las = 1, cex.axis = 0.73)
  title("Cobertura de suelos   ·   Río Damas en Tacamó", line = 1.65, cex.main = 1.34)
  total <- format(length(clases), big.mark = ".", decimal.mark = ",")
  mtext(paste(total, "píxeles de HYSOGs tocan la cuenca y todos tienen datos"), 3, 0.48, cex = 0.94)
  par(xpd = NA)
  legend(mean(xx), par("usr")[3] - 1.18 * par("cxy")[2], xjust = 0.5, yjust = 1,
         legend = c("Límite del TP01", "Grupo B", "Grupo C", "Grupo D", "Sin datos"),
         col = c("#961949", colores[2:5]), lty = c(1, rep(NA, 4)), lwd = 5,
         pch = c(NA, rep(15, 4)), pt.cex = 1.8, cex = 0.9, horiz = TRUE,
         text.col = tinta, merge = TRUE, bty = "n")
  mtext("HYSOGs250m   ·   Stanford Natural Capital Alliance   |   TP01, estación 10362001   |   WGS 84",
        side = 1, line = 3.1, cex = 0.74, col = "#405B67")
  dev.off()

  message("Lluvia previa de cinco días = ", round(P5, 2), " mm. AMC orientativa = ", base$AMC_segun_P5)
  if (base$Pe_mm > Q_total_mm) {
    message("Revisar el balance. La lluvia efectiva del escenario base supera la lámina de Q total observada.")
  }
  message("V03 | CN base = ", round(base$CN, 2), " | CN II de referencia = ", round(CN_II, 2),
          " | Tc = ", round(tc, 2),
          " h | Retardo = ", round(base$retardo_min, 1), " min | Paso = ", paso, " min.")
})

# V-01. Cuenca del río Damas en Tacamó. Ejecutar desde la raíz del TP02.
library(terra)

local({
  for (d in c("06_figuras", "07_tablas")) dir.create(d, showWarnings = FALSE)
  # 1. Leer las capas del TP01 en UTM 18 sur. Cada celda mide 30 m por lado.
  fuentes <- read.csv("03_metadatos/data_sources.csv", encoding = "UTF-8")
  rutas <- setNames(fuentes$archivo_relativo, fuentes$id_fuente)
  limite <- vect(rutas["TP01_LIMITE"])
  principal <- vect(rutas["TP01_CAUCE"])
  red <- vect(rutas["TP01_RED"])
  dem <- rast(rutas["TP01_DEM"])
  corregido <- rast(rutas["TP01_ACOND"])
  acumulacion <- rast(rutas["TP01_ACUM"])
  for (capa in list(limite, principal, red, dem)) {
    stopifnot(crs(capa, describe = TRUE)$code == 32718)
  }
  stopifnot(compareGeom(dem, corregido, acumulacion), all(res(dem) == 30))

  # Trabajamos con las celdas cuyo centro queda dentro de la cuenca.
  interior <- rasterize(limite, dem, field = 1, touches = FALSE)
  celdas <- which(values(interior, mat = FALSE) == 1)
  n <- length(celdas)
  paso <- res(dem)[1]
  xy <- xyFromCell(dem, celdas)
  z <- values(dem, mat = FALSE)[celdas]
  altura <- values(corregido, mat = FALSE)[celdas]
  acum <- values(acumulacion, mat = FALSE)[celdas]
  stopifnot(all(is.finite(z)), all(is.finite(altura)), !anyNA(acum))

  # 2. Comparar la superficie del TP01 con CAMELS y con el conteo de celdas.
  carpeta <- tempfile("camels_")
  dir.create(carpeta)
  partes <- c("catchment_attributes.csv", paste0("polygon/polygon.", c("shp","shx","dbf","prj")))
  archivo <- rutas["CAMELS_ZIP_10362001"]
  stopifnot(all(partes %in% unzip(archivo, list = TRUE)$Name))
  unzip(archivo, files = partes, exdir = carpeta)
  ficha <- read.csv(file.path(carpeta, "catchment_attributes.csv"), header = FALSE)
  camels <- as.numeric(ficha$V2[ficha$V1 == "area_km2"])
  poligono <- project(vect(file.path(carpeta, "polygon/polygon.shp")), crs(limite))
  area <- sum(expanse(limite, unit = "km"))
  area_camels <- sum(expanse(poligono, unit = "km"))
  comun <- sum(expanse(intersect(limite, poligono), unit = "km"))
  area_plana <- n * paso^2 / 1e6
  stopifnot(ficha$V2[ficha$V1 == "gauge_id"] == "10362001", length(camels) == 1,
            abs(area_plana - area) < 0.1, nrow(red) > 0)

  # Medir en metros, sin unir el final de un tramo con el inicio del siguiente.
  largo <- function(capa) {
    g <- geom(capa)
    stopifnot(all(g[, "hole"] == 0))
    mismo <- diff(g[, "geom"]) == 0 & diff(g[, "part"]) == 0
    metros <- sqrt(diff(g[, "x"])^2 + diff(g[, "y"])^2)
    sum(metros[mismo])
  }
  cauce <- largo(principal)
  red_km <- largo(red) / 1000

  # 3. D8. Cada celda drena al vecino de mayor pendiente descendente.
  salida <- which.max(acum)
  referencia <- c(664955, 5500540)  # Punto de partida del TP01 en metros.
  ajuste <- sqrt(sum((xy[salida, ] - referencia)^2))
  stopifnot(acum[salida] == n, ajuste <= 1200)
  rc <- rowColFromCell(dem, celdas)
  # El borde de NA permite consultar los vecinos sin salir de la matriz.
  indice <- matrix(NA_integer_, nrow(dem) + 2, ncol(dem) + 2)
  indice[rc + 1] <- 1:n
  vecino <- function(df, dc) indice[cbind(rc[, 1] + 1 + df, rc[, 2] + 1 + dc)]
  # Desplazamientos de fila y columna desde el noreste, en sentido horario.
  df <- c(-1, 0, 1, 1, 1, 0, -1, -1)
  dc <- c(1, 1, 1, 0, -1, -1, -1, 0)
  mejor <- numeric(n)
  siguiente <- 1:n
  for (i in 1:8) {
    j <- vecino(df[i], dc[i])
    distancia <- paso * sqrt(df[i]^2 + dc[i]^2)
    pendiente <- (altura - altura[j]) / distancia
    usar <- which(pendiente > mejor)
    siguiente[usar] <- j[usar]
    mejor[usar] <- pendiente[usar]
  }
  siguiente[salida] <- salida
  stopifnot(all(acum[siguiente[-salida]] > acum[-salida]))

  # 4. Desde las cotas bajas se suma la distancia que falta hasta la salida.
  tramo <- sqrt(rowSums((xy - xy[siguiente, ])^2))
  falta <- numeric(n)
  for (i in order(altura)) falta[i] <- tramo[i] + falta[siguiente[i]]
  inicio <- which.max(falta)
  ruta <- inicio
  i <- inicio
  while (i != salida) {
    i <- siguiente[i]
    ruta <- c(ruta, i)
  }
  L <- falta[inicio]
  km <- (L - falta[ruta]) / 1000
  desnivel <- z[inicio] - z[salida]
  S <- desnivel / L
  cabecera <- crds(principal)[1, ]
  dist_rio <- sqrt((xy[ruta, 1] - cabecera[1])^2 + (xy[ruta, 2] - cabecera[2])^2)
  origen <- which.min(dist_rio)
  stopifnot(min(dist_rio) < 1, L >= cauce, S > 0, all(diff(km) > 0))

  # La pendiente del terreno se calcula en las dos direcciones del DEM original.
  gx <- (z[vecino(0, 1)] - z[vecino(0, -1)]) / (2 * paso)
  gy <- (z[vecino(-1, 0)] - z[vecino(1, 0)]) / (2 * paso)
  terreno <- sqrt(gx^2 + gy^2)
  tabla <- data.frame(
    codigo_dga = "10362001", area_km2 = area, area_plana_km2 = area_plana,
    camels_ficha_km2 = camels, diferencia_pct = 100 * (area - camels) / camels,
    camels_poligono_km2 = area_camels, comun_km2 = comun,
    comun_sobre_camels_pct = 100 * comun / area_camels,
    perimetro_km = largo(limite) / 1000, cota_min_m = min(z), cota_media_m = mean(z),
    cota_max_m = max(z), relieve_m = diff(range(z)), longitud_hidraulica_km = L / 1000,
    cota_inicio_m = z[inicio], cota_salida_m = z[salida], desnivel_m = desnivel,
    pendiente_m_m = S, pendiente_pct = 100 * S, cauce_km = cauce / 1000,
    cabecera_km = km[origen], pendiente_cauce_pct = 100 * (z[ruta[origen]] - z[salida]) / cauce,
    red_km = red_km, densidad_km_km2 = red_km / area, salida_E_m = xy[salida, 1],
    salida_N_m = xy[salida, 2], ajuste_tp01_m = ajuste, n_celdas = n,
    pendiente_media_terreno_m_m = mean(terreno, na.rm = TRUE), celdas_pendiente = sum(is.finite(terreno)))

  # 5. Ubicar las estaciones y calcular la distancia al pluviómetro más cercano.
  ids <- c("AG137_Osorno", "AG271_DesagueRupanco", "AG376_Rucatayo", "DGA10362001")
  clave <- c(paste0("P_", ids[1:3]), "DGA_Q_10362001_202605")
  datos <- fuentes[match(clave, fuentes$id_fuente), ]
  est <- data.frame(id = ids, nombre = c("Osorno", "Desagüe Rupanco", "Rucatayo", "Tacamó"),
                    latitud = datos$latitud, longitud = datos$longitud,
                    fuente = clave, red = c(rep("INIA Agromet", 3), "DGA"))
  stopifnot(!anyNA(est), !anyDuplicated(fuentes$id_fuente))
  pts <- vect(est, geom = c("longitud", "latitud"), crs = "EPSG:4326")
  utm <- crds(project(pts, "EPSG:32718"))
  est$E_m <- round(utm[, 1], 3)
  est$N_m <- round(utm[, 2], 3)

  distancia <- rep(Inf, n)
  for (i in which(est$red == "INIA Agromet")) {
    d <- sqrt((xy[, 1] - est$E_m[i])^2 + (xy[, 2] - est$N_m[i])^2) / 1000
    distancia <- pmin(distancia, d)
  }
  tabla$mediana_distancia_pluvio_km <- median(distancia)
  tabla$porcentaje_mas_de_10km <- 100 * mean(distancia > 10)
  write.csv(tabla, "07_tablas/morfometria.csv", row.names = FALSE)

  campos <- c("codigo", "variable", "unidades", "escala_temporal", "zona_horaria",
              "inicio", "fin", "fecha_descarga", "url")
  sitios <- cbind(est, datos[campos])
  sitios$dentro <- cellFromXY(dem, utm) %in% celdas
  sitios$crs_grados <- "EPSG:4326"
  sitios$crs_metros <- "EPSG:32718"
  write.csv(sitios, "07_tablas/v01_metadatos_estaciones.csv", row.names = FALSE, fileEncoding = "UTF-8")

  # 6. Para comparar verano e invierno se usan años con ambos meses completos.
  q <- read.csv(rutas["TP01_Q_DIARIO"])
  stopifnot(!anyDuplicated(q$FECHA))
  dias <- seq(as.Date("1987-01-01"), as.Date("2019-12-31"), by = "day")
  caudal <- q$Caudal_diario[match(as.character(dias), q$FECHA)]
  caudal[caudal < 0] <- NA
  mensual <- tapply(caudal, format(dias, "%Y-%m"), mean)
  por_anio <- matrix(mensual, ncol = 12, byrow = TRUE)
  pares <- na.omit(data.frame(febrero = por_anio[, 2], julio = por_anio[, 7]))
  stopifnot(nrow(pares) > 0)
  numero <- function(x, d = 2) formatC(x, digits = d, format = "f", decimal.mark = ",")
  contexto <- data.frame(
    tema = c("Uso del suelo", "Disponibilidad de agua", "Exposición a crecidas"),
    antecedente = c("En la cuenca del Damas se desarrolla actividad agropecuaria.",
      paste("Mediana del caudal medio en", nrow(pares), "años con ambos meses completos (1987-2019).",
            "Febrero", numero(median(pares$febrero), 2), "y julio", numero(median(pares$julio), 2), "m³/s."),
      "El plan de Osorno identifica áreas inundables en la desembocadura del Damas para T = 100 años."),
    fuente = c("Universidad de Los Lagos. ¿Sabes de dónde provienen las aguas del río que atraviesa tu ciudad?",
      "DGA 10362001, serie diaria del TP01", "Municipalidad de Osorno, Plan Comunal de Emergencia 2025, imágenes 2 y 5"),
    decision_para_un_cruce_vial = c("Considerar la cobertura de los predios al estimar la escorrentía.",
      "Evaluar las faenas en cauce durante el estiaje y revisar crecidas antes de programarlas.",
      "Verificar la cota del cruce con la sección de Tacamó. Aguas abajo se suman otros aportes.")
  )
  write.csv(contexto, "07_tablas/v01_contexto_territorial_y_decisiones.csv", row.names = FALSE, fileEncoding = "UTF-8")

  # 7. Mapa y perfil de la ruta hidráulica.
  azul <- "#00548F"
  colores <- c("#A6DBCD", "#D5E9A8", "#F6CE82", "#C97946")
  png("06_figuras/e1_01_mapa_relieve_drenaje_estaciones.png", 1920, 1080, res = 144, pointsize = 18)
  par(mar = c(1.7, 0.4, 2.1, 0.4))
  plot(NA, xlim = c(655000, 712000), ylim = c(5482000, 5512500), asp = 1, axes = FALSE,
       xlab = "", ylab = "", main = paste("Río Damas en Tacamó  · ", numero(area), "km²"))
  # Dibujar el relieve y la red en los mismos ejes UTM que las estaciones.
  relieve <- matrix(NA_character_, nrow(dem), ncol(dem))
  relieve[rc] <- colores[cut(z, breaks = seq(0, 400, 100), include.lowest = TRUE, labels = FALSE)]
  rasterImage(as.raster(relieve), xmin(dem), ymin(dem), xmax(dem), ymax(dem), interpolate = FALSE)
  trazar <- function(capa, color, ancho) {
    g <- geom(capa)
    tramo <- interaction(g[, "geom"], g[, "part"])
    for (i in split(seq_len(nrow(g)), tramo)) {
      lines(g[i, "x"], g[i, "y"], col = color, lwd = ancho)
    }
  }
  trazar(red, "#4784A3", 2)
  trazar(limite, "black", 2)
  trazar(principal, azul, 5)
  par(xpd = NA)
  points(utm, pch = c(17, 17, 17, 19), col = c(rep("#61216E", 3), "#B73413"), cex = 1.7)
  text(utm, est$nombre, pos = c(2, 4, 3, 2), offset = 1.15, font = 2)
  legend("bottomleft", inset = c(0.05, 0.02), c("Cauce principal", "Drenaje", "Pluviómetro", "Estación DGA"),
         col = c(azul, "#4784A3", "#61216E", "#B73413"), lty = c(1, 1, 0, 0),
         lwd = 4, pch = c(NA, NA, 17, 19), bty = "n")
  legend(670000, 5513800, c("0–100", "100–200", "200–300", "300–400"), fill = colores,
         title = "Altitud (m)", horiz = TRUE, bty = "n", cex = 0.9)
  arrows(710000, 5508500, 710000, 5511300, length = 0.15, lwd = 3)
  text(710000, 5512300, "N", font = 2)
  segments(702000, 5482500, 712000, 5482500, lwd = 6)
  text(707000, 5483700, "10 km")
  mtext("E1 · Script 01 · TP01, Copernicus GLO-30, DGA e INIA (2026) · UTM 18 S, EPSG 32718", 1, cex = 0.81)
  dev.off()

  png("06_figuras/e1_02_perfil_longitudinal_ruta_hidraulica.png", 1920, 1080, res = 144, pointsize = 19)
  par(mar = c(5, 4.5, 2.8, 1), las = 1, bty = "l", mgp = c(2.4, 0.7, 0))
  plot(km, z[ruta], type = "l", col = azul, lwd = 4, xlab = "Distancia desde la cabecera (km)",
       ylab = "Cota (m)", main = paste("Perfil de la ruta hidráulica en Tacamó  · ", numero(L/1000), "km"))
  segments(0, z[inicio], L/1000, z[salida], col = "#AC3C17", lty = 2, lwd = 3)
  legend("topright", c("Terreno", paste("Pendiente entre extremos", numero(100*S, 3), "%")),
         col = c(azul, "#AC3C17"), lty = 1:2, lwd = 4, bty = "n")
  mtext("E1 · Script 01 · DEM Copernicus GLO-30 del TP01 (2026) · Ruta D8, celdas de 30 m", 1, 3.7, cex = 0.83)
  dev.off()
  message("Área = ", numero(area), " km². Ruta = ", numero(L/1000), " km. Ajuste de salida = ", numero(ajuste, 1), " m.")
})

# V-01. Reconstruir la cartografía del TP02 desde los productos publicados del TP01.
# Ejecutar run_all.R desde el proyecto. R base y terra.
local({
  for (d in c("02_datos_procesados", "06_figuras", "07_tablas")) dir.create(d, showWarnings = FALSE)
  fuentes <- read.csv("03_metadatos/data_sources.csv", encoding = "UTF-8")
  rutas <- setNames(fuentes$archivo_relativo, fuentes$id_fuente)

  # 1a. Límite, cauce principal y red en UTM 18 sur. Conservar cada tramo separado.
  limite <- terra::vect(rutas["TP01_LIMITE"])
  principal <- terra::vect(rutas["TP01_CAUCE"])
  drenaje <- terra::vect(rutas["TP01_RED"])
  vertices <- function(capa, nombre) {
    g <- terra::geom(capa)
    stopifnot(terra::crs(capa, describe = TRUE)$code == 32718, all(g[, "hole"] == 0))
    tramo <- cumsum(c(TRUE, diff(g[, "geom"]) != 0 | diff(g[, "part"]) != 0))
    data.frame(capa = nombre, tramo = tramo, E_m = g[, "x"], N_m = g[, "y"])
  }
  borde <- vertices(limite, "limite")
  rio <- vertices(principal, "cauce")
  red <- vertices(drenaje, "red")

  # 1b. Conservar solo centros dentro de la cuenca. Los tres rásteres deben coincidir.
  elevacion <- terra::rast(rutas["TP01_DEM"])
  corregido <- terra::rast(rutas["TP01_ACOND"])
  acumulacion <- terra::rast(rutas["TP01_ACUM"])
  stopifnot(terra::compareGeom(elevacion, corregido, acumulacion),
            terra::crs(elevacion, describe = TRUE)$code == 32718, all(terra::res(elevacion) == 30))
  interior <- terra::rasterize(limite, elevacion, field = 1, touches = FALSE)
  celdas <- which(terra::values(interior, mat = FALSE) == 1)
  rc <- terra::rowColFromCell(elevacion, celdas)
  dem <- data.frame(fila = rc[, 1], columna = rc[, 2],
                    z = terra::values(elevacion, mat = FALSE)[celdas],
                    acond = terra::values(corregido, mat = FALSE)[celdas],
                    acum = terra::values(acumulacion, mat = FALSE)[celdas])
  stopifnot(!anyNA(dem))

  # 1c. Calcular las áreas desde los dos polígonos. La ficha CAMELS es otro control.
  # R descomprime la ficha y el polígono en su carpeta temporal.
  carpeta_camels <- tempfile("camels_")
  dir.create(carpeta_camels)
  partes_camels <- c("catchment_attributes.csv", "polygon/polygon.shp", "polygon/polygon.shx",
                     "polygon/polygon.dbf", "polygon/polygon.prj")
  zip_camels <- rutas["CAMELS_ZIP_10362001"]
  stopifnot(all(partes_camels %in% unzip(zip_camels, list = TRUE)$Name))
  unzip(zip_camels, files = partes_camels, exdir = carpeta_camels, overwrite = TRUE)
  poligono <- terra::vect(file.path(carpeta_camels, "polygon/polygon.shp"))
  pol_camels <- terra::project(poligono, terra::crs(limite))
  area <- sum(terra::expanse(limite, unit = "km"))
  area_camels <- sum(terra::expanse(pol_camels, unit = "km"))
  comun <- sum(terra::expanse(terra::intersect(limite, pol_camels), unit = "km"))
  ficha <- read.csv(file.path(carpeta_camels, "catchment_attributes.csv"), header = FALSE)

  # 1d. Proyectar las cuatro coordenadas del catálogo. V02 comprueba los registros.
  ids <- c("AG137_Osorno", "AG271_DesagueRupanco", "AG376_Rucatayo", "DGA10362001")
  clave <- c(paste0("P_", ids[1:3]), "DGA_Q_10362001_202605")
  datos <- fuentes[match(clave, fuentes$id_fuente), ]
  est <- data.frame(id = ids, nombre = c("Osorno", "Desagüe Rupanco", "Rucatayo", "Tacamó"),
                    latitud = datos$latitud, longitud = datos$longitud,
                    fuente = clave, red = c(rep("INIA Agromet", 3), "DGA"))
  stopifnot(!anyNA(est))
  pts <- terra::vect(est, geom = c("longitud", "latitud"), crs = "EPSG:4326")
  utm <- terra::crds(terra::project(pts, "EPSG:32718"))
  est$E_m <- round(utm[, 1], 3)
  est$N_m <- round(utm[, 2], 3)

  # 2. Comparar el área del TP01 con CAMELS y con las celdas de 30 x 30 m
  paso <- 30
  n <- nrow(dem)
  area_plana <- n * paso^2 / 1e6
  camels <- as.numeric(ficha$V2[ficha$V1 == "area_km2"])
  stopifnot(ficha$V2[ficha$V1 == "gauge_id"] == "10362001", length(camels) == 1,
            abs(area_plana - area) < 0.1, nrow(red) > 0, all(is.finite(dem$z)))

  # Sumar solo los segmentos que pertenecen al mismo tramo.
  largo <- function(linea) {metros <- sqrt(diff(linea$E_m)^2 + diff(linea$N_m)^2)
    sum(metros[diff(linea$tramo) == 0])}
  cauce <- largo(rio)
  red_km <- largo(red) / 1000

  # 3. Cada celda drena al vecino con mayor pendiente de bajada (D8).
  f <- dem$fila - min(dem$fila) + 1
  celd <- dem$columna - min(dem$columna) + 1
  oeste <- min(borde$E_m)
  norte <- max(borde$N_m)
  x <- oeste + (celd - 0.5) * paso
  y <- norte - (f - 0.5) * paso
  salida <- which.max(dem$acum)
  # Distancia a la referencia que usó el TP01 para ajustar la salida a la red.
  ajuste <- sqrt((x[salida] - 664955)^2 + (y[salida] - 5500540)^2)
  stopifnot(dem$acum[salida] == n, ajuste <= 1200, all(is.finite(dem$acond)))

  # El margen de NA evita salir de la matriz al consultar las ocho direcciones.
  indice <- matrix(NA_integer_, max(f) + 2, max(celd) + 2)
  indice[cbind(f + 1, celd + 1)] <- 1:n
  vecino <- function(df, dc) indice[cbind(f + 1 + df, celd + 1 + dc)]
  df <- c(-1, 0, 1, 1,  1,  0, -1, -1)
  dc <- c( 1, 1, 1, 0, -1, -1, -1,  0)
  mejor <- numeric(n)
  siguiente <- 1:n
  for (i in 1:8) {
    j <- vecino(df[i], dc[i])
    distancia <- paso * sqrt(df[i]^2 + dc[i]^2)
    pendiente <- (dem$acond - dem$acond[j]) / distancia
    usar <- which(pendiente > mejor)
    siguiente[usar] <- j[usar]
    mejor[usar] <- pendiente[usar]
  }
  siguiente[salida] <- salida
  stopifnot(all(dem$acum[siguiente[-salida]] > dem$acum[-salida]))

  # 4. Desde las cotas bajas se suma la distancia que falta hasta la salida.
  tramo <- sqrt((x - x[siguiente])^2 + (y - y[siguiente])^2)
  falta <- numeric(n)
  for (i in order(dem$acond)) falta[i] <- tramo[i] + falta[siguiente[i]]
  inicio <- which.max(falta)
  L <- falta[inicio]
  ruta <- inicio
  i <- inicio
  while (i != salida) {
    i <- siguiente[i]
    ruta <- c(ruta, i)
  }
  km <- (L - falta[ruta]) / 1000
  z <- dem$z[ruta]  # Las cotas provienen del DEM original.
  desnivel <- dem$z[inicio] - dem$z[salida]
  S <- desnivel / L
  dist_rio <- sqrt((x[ruta] - rio$E_m[1])^2 + (y[ruta] - rio$N_m[1])^2)
  origen <- which.min(dist_rio)
  stopifnot(min(dist_rio) < 1, L >= cauce, S > 0, all(diff(km) > 0))

  # La pendiente media del terreno considera toda la cuenca, no solo la ruta.
  gx <- (dem$z[vecino(0, 1)] - dem$z[vecino(0, -1)]) / (2 * paso)
  gy <- (dem$z[vecino(-1, 0)] - dem$z[vecino(1, 0)]) / (2 * paso)
  terreno <- sqrt(gx^2 + gy^2)
  tabla <- data.frame(codigo_dga = "10362001", area_km2 = area, area_plana_km2 = area_plana,
                      camels_ficha_km2 = camels, diferencia_pct = 100 * (area - camels) / camels,
                      camels_poligono_km2 = area_camels, comun_km2 = comun,
                      comun_sobre_camels_pct = 100 * comun / area_camels,
                      perimetro_km = largo(borde) / 1000, cota_min_m = min(dem$z), cota_media_m = mean(dem$z),
                      cota_max_m = max(dem$z), relieve_m = diff(range(dem$z)), longitud_hidraulica_km = L / 1000,
                      cota_inicio_m = dem$z[inicio], cota_salida_m = dem$z[salida], desnivel_m = desnivel,
                      pendiente_m_m = S, pendiente_pct = 100 * S, cauce_km = cauce / 1000,
                      cabecera_km = km[origen], pendiente_cauce_pct = 100 * (z[origen] - dem$z[salida]) / cauce,
                      red_km = red_km, densidad_km_km2 = red_km / area, salida_E_m = x[salida],
                      salida_N_m = y[salida], ajuste_tp01_m = ajuste, n_celdas = n,
                      pendiente_media_terreno_m_m = mean(terreno, na.rm = TRUE), celdas_pendiente = sum(is.finite(terreno)))

  # Distancia de cada centro al pluviómetro más cercano. Sirve para evaluar la cobertura.
  distancia <- rep(Inf, n)
  for (i in which(est$red == "INIA Agromet")) {
    d <- sqrt((x - est$E_m[i])^2 + (y - est$N_m[i])^2) / 1000
    distancia <- pmin(distancia, d)
  }
  tabla$mediana_distancia_pluvio_km <- median(distancia)
  tabla$porcentaje_mas_de_10km <- 100 * mean(distancia > 10)
  write.csv(tabla, "07_tablas/morfometria.csv", row.names = FALSE)

  # 5. Vincular las estaciones con su fuente y verificar si caen dentro del límite.
  stopifnot(!anyDuplicated(fuentes$id_fuente), nrow(est) == 4, datos$latitud == est$latitud,
            datos$longitud == est$longitud, sum(est$red == "INIA Agromet") == 3)
  campos <- c("codigo", "variable", "unidades", "escala_temporal", "zona_horaria","inicio", "fin", "fecha_descarga", "url")
  sitios <- cbind(est, datos[campos])
  sitios$dentro <- FALSE
  for (i in 1:nrow(est)) {
    fila <- 1 + floor((norte - est$N_m[i]) / paso)
    columna <- 1 + floor((est$E_m[i] - oeste) / paso)
    sitios$dentro[i] <- any(f == fila & celd == columna)}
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
  numero <- function(x, d = 1) formatC(x, digits = d, format = "f", decimal.mark = ",")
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

  # 7. Mapa y perfil para proyectar en formato 16:9
  tinta <- "#102F48"
  azul <- "#0045A0"
  rojo <- "#AF350D"
  png("06_figuras/e1_01_mapa_relieve_drenaje_estaciones.png", 1920, 1080, res = 144, pointsize = 18, type = "cairo")
  par(mar = c(1.7, 0.5, 2.1, 0.5), col = tinta, col.main = tinta)
  plot(NA, xlim = c(658, 710), ylim = c(5481, 5513), asp = 1, axes = FALSE,
       xlab = "", ylab = "", xaxs = "i", yaxs = "i")
  title(paste("Río Damas en Tacamó   ·  ", numero(area, 2), "km²"), line = 0.6, cex.main = 1.48)
  # Invertir el orden de las filas para dejar el norte arriba.
  altura <- matrix(NA, max(f), max(celd))
  altura[cbind(f, celd)] <- dem$z
  colores <- c("#A1DFD1", "#D7E9A8", "#F5D280", "#D68F56")
  image(sort(unique(x))/1000, sort(unique(y))/1000, t(altura[nrow(altura):1, ]),
        col = colores, breaks = seq(0, 400, 100), useRaster = TRUE, add = TRUE)
  for (p in split(red, red$tramo)) lines(p$E_m/1000, p$N_m/1000, col = "#397A9F", lwd = 2.6)
  for (p in split(borde, borde$tramo)) lines(p$E_m/1000, p$N_m/1000, lwd = 2)
  lines(rio$E_m/1000, rio$N_m/1000, col = azul, lwd = 5)
  cab <- ruta[1:origen]
  lines(x[cab]/1000, y[cab]/1000, col = rojo, lwd = 5)
  pluvio <- est$red == "INIA Agromet"
  points(est$E_m/1000, est$N_m/1000, pch = ifelse(pluvio, 17, 19),
         col = ifelse(pluvio, "#652984", rojo), cex = 1.65)
  text(c(664.5, 698.6, 701, 660), c(5511.3, 5486, 5505, 5503.1), est$nombre, adj = 0, font = 2)
  legend(653, 5494, c("Cauce principal", "Red de drenaje", "Cabecera D8", "Pluviómetro", "Estación DGA"),
         col = c(azul, "#397A9F", rojo, "#652984", rojo), lty = c(1, 1, 1, 0, 0),
         lwd = 4, pch = c(NA, NA, NA, 17, 19), bty = "n", y.intersp = 1.2)
  text(682, 5511, "Cota (m)", adj = 1, font = 2)
  rect(683 + 0:3*4, 5510.5, 683 + 1:4*4, 5511.7, col = colores, border = NA)
  text(683 + 0:4*4, 5509.4, seq(0, 400, 100))
  arrows(711, 5508, 711, 5511, length = 0.16, lwd = 3)
  text(711, 5512, "N", font = 2)
  segments(702, 5482.5, 712, 5482.5, lwd = 6)
  text(707, 5483.6, "10 km", font = 2)
  mtext("E1   ·   TP01, Copernicus GLO-30, DGA e INIA (2026)   ·   UTM 18 S / EPSG 32718", 1, 0.3, cex = 0.9)
  dev.off()

  png("06_figuras/e1_02_perfil_longitudinal_ruta_hidraulica.png", 1920, 1080, res = 144, pointsize = 19, type = "cairo")
  par(mar = c(5.35, 5, 3, 1.5), las = 1, col = tinta, col.main = tinta, col.axis = tinta, col.lab = tinta)
  plot(km, z, type = "n", axes = FALSE, ylim = c(0, 340), xlab = "", ylab = "",
       main = paste("Ruta hidráulica del río Damas   ·  ", numero(L/1000, 2), "km"), cex.main = 1.36)
  abline(h = seq(0, 300, 50), col = "#D4DEE4", lwd = 1.5)
  axis(1, at = c(seq(0, 50, 10), 55))
  axis(2, at = seq(0, 300, 50))
  mtext("Cota (m)", 2, 3.4, las = 0)
  mtext("Distancia desde la cabecera (km)", 1, 2.3)
  lines(km, z, lwd = 4, col = azul)
  segments(0, z[1], L/1000, tail(z, 1), lty = 2, lwd = 3, col = rojo)
  points(km[origen], z[origen], pch = 19, col = tinta, cex = 1.3)
  segments(km[origen], 142, km[origen], z[origen], lwd = 2.5)
  text(0, 126, paste("Inicio del cauce a", numero(km[origen]), "km"), adj = 0, font = 2)
  text(54, 325, paste("Pendiente entre extremos", numero(100*S, 3), "%"), adj = 1, col = rojo, font = 2)
  text(54, 276, paste("Desnivel de", numero(desnivel), "m"), adj = 1)
  mtext("E1   ·   DEM Copernicus GLO-30 del TP01, 2026   ·   Recorrido D8 sobre celdas de 30 m", 1, 4, cex = 0.86)
  dev.off()
  message("Área = ", numero(area, 2), " km². Ruta D8 = ", numero(L/1000, 3),
          " km. Revisar el ajuste de la salida de ", numero(ajuste), " m con el equipo.")
})

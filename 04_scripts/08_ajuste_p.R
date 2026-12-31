# 08_ajuste_p.R - TP-02 Rio Damas en Tacamo (DGA 10362001)
# Autora: Fernanda Ravanal. Tarea F-04.
#
# Ajusta Gumbel y GEV por maxima verosimilitud a P1d,max (mm), el maximo anual
# de la precipitacion DIARIA areal (no es el maximo movil de 24 h).
#
# Entrada: 02_datos_procesados/max_p.csv (04_maximos_p.R) y funciones de 07
# Salidas: 02_datos_procesados/ajuste_p.rds   los dos ajustes y el elegido
#          07_tablas/diagnostico_p.csv        parametros y bondad de ajuste
#          07_tablas/influencia_1977_p.csv    cuantiles con y sin el maximo de 1977
#          06_figuras/08_ajuste_p.png         densidad, CDF y Q-Q
# Solo usa R base. Demora menos de un minuto por las simulaciones.

if (!exists("config_tp02")) source(file.path("04_scripts", "00_setup.R"), encoding = "UTF-8")
if (!exists("ajustar_mle")) source(file.path("04_scripts", "07_ajustes_mle.R"), encoding = "UTF-8")

# 1. Maximos anuales validos
max_p <- read.csv("02_datos_procesados/max_p.csv", fileEncoding = "UTF-8")
max_p <- max_p[max_p$incluido, ]
x_p <- max_p$P1d_max_mm

# 2. Ajuste de las dos distribuciones
ajuste_p <- list(Gumbel = ajustar_mle(x_p, "Gumbel"), GEV = ajustar_mle(x_p, "GEV"))
if (!all(sapply(ajuste_p, function(a) a$converge))) {
  stop("Un ajuste de P no convergio o dejo datos fuera del soporte.", call. = FALSE)
}

# 3. Parametros, KS, AD, AIC, BIC y valores p con 1000 simulaciones
set.seed(semilla_tp02)
diagnostico_p <- do.call(rbind, lapply(ajuste_p, fila_diagnostico,
                                       variable = "P1d,max areal", unidad = "mm"))
# IC del 95 % de la forma: si contiene al 0, los datos no descartan Gumbel
diagnostico_p$shape_inf <- diagnostico_p$shape - 1.96 * diagnostico_p$ee_shape
diagnostico_p$shape_sup <- diagnostico_p$shape + 1.96 * diagnostico_p$ee_shape

# 4. Distribucion propuesta. Es una decision del equipo, no un resultado automatico.
#    Motivos: el IC de shape contiene al 0, AIC y BIC son menores con Gumbel y
#    KS y AD no rechazan ninguna. La GEV queda como contraste, porque da
#    cuantiles mayores en la cola. Revisar junto con la sensibilidad (script 10).
elegido_p <- "Gumbel"
diagnostico_p$elegido <- diagnostico_p$modelo == elegido_p

# 5. Influencia del maximo de 1977. No se excluye (B3), solo se mide su efecto
Tr <- c(2, 5, 10, 20, 50, 100)
sin_1977 <- max_p$P1d_max_mm[max_p$anio != 1977]
influencia_p <- do.call(rbind, lapply(names(ajuste_p), function(m) {
  con <- cuantil_T(ajuste_p[[m]], Tr)
  sin <- cuantil_T(ajustar_mle(sin_1977, m), Tr)
  data.frame(modelo = m, T_anios = Tr, con_1977_mm = round(con, 1),
             sin_1977_mm = round(sin, 1), cambio_pct = round(100 * (sin / con - 1), 1))
}))

# 6. Guardar y mostrar
numericas <- sapply(diagnostico_p, is.numeric)
diagnostico_p[numericas] <- round(diagnostico_p[numericas], 4)
write.csv(diagnostico_p, "07_tablas/diagnostico_p.csv", row.names = FALSE, fileEncoding = "UTF-8")
write.csv(influencia_p, "07_tablas/influencia_1977_p.csv", row.names = FALSE, fileEncoding = "UTF-8")
saveRDS(c(ajuste_p, elegido = elegido_p), "02_datos_procesados/ajuste_p.rds")
print(t(diagnostico_p), quote = FALSE)
print(influencia_p, row.names = FALSE)

# 7. Figura. Posicion de grafico de Weibull, m / (n + 1)
png("06_figuras/08_ajuste_p.png", width = 3000, height = 1150, res = 200)
local({
  colores <- c(Gumbel = "red", GEV = "blue")
  leyenda <- function(donde) legend(donde, names(colores), col = colores, lwd = 2, bty = "n")
  n <- length(x_p)
  orden <- sort(x_p)
  F_weibull <- seq_len(n) / (n + 1)
  eje <- "Máximo anual de P diaria areal [mm]"
  malla <- seq(20, 120, length.out = 400)
  curva <- function(m, f) {
    p <- ajuste_p[[m]]$par
    f(malla, p[["loc"]], p[["scale"]], p[["shape"]])
  }
  par(mfrow = c(1, 3), mar = c(5, 5, 4, 1), oma = c(0, 0, 2, 0), cex.lab = 1.2)

  hist(x_p, breaks = seq(30, 110, 10), freq = FALSE, col = "grey90", border = "grey50",
       xlim = c(20, 120), ylim = c(0, 0.045), xlab = eje, ylab = "Densidad [1/mm]",
       main = "Histograma y densidad")
  for (m in names(colores)) lines(malla, exp(curva(m, gev_logf)), col = colores[m], lwd = 2)
  leyenda("topright")

  plot(orden, F_weibull, pch = 16, xlim = c(20, 120), ylim = c(0, 1), xlab = eje,
       ylab = "Probabilidad de no excedencia F(x)", main = "ECDF y CDF teórica",
       panel.first = grid())
  for (m in names(colores)) lines(malla, curva(m, gev_F), col = colores[m], lwd = 2)
  leyenda("bottomright")

  teoricos <- sapply(ajuste_p, function(a) cuantil_T(a, 1 / (1 - F_weibull)))
  limites <- range(teoricos, orden)
  plot(teoricos[, "Gumbel"], orden, pch = 16, col = "red", xlim = limites, ylim = limites,
       xlab = "Cuantiles teóricos [mm]", ylab = "Cuantiles observados [mm]",
       main = "Gráfico Q-Q", panel.first = grid())
  points(teoricos[, "GEV"], orden, pch = 1, col = "blue")
  abline(0, 1)
  text(teoricos[n, "Gumbel"], orden[n], "1977", pos = 2)
  legend("topleft", names(colores), col = colores, pch = c(16, 1), bty = "n")

  mtext(paste0("Cuenca del río Damas en Tacamó, ", min(max_p$anio), "-", max(max_p$anio),
               ", n = ", n, " (fuente: CR2MET v2.5)"), outer = TRUE, cex = 0.9)
})
dev.off()

# 10_sensibilidad_registro.R - TP02 Rio Damas en Tacamo (DGA 10362001). Autor: Alexis Llanquinao (A-04)
# Cuanto cambian los ajustes de P y Q con un registro mas corto? (100, 67 y 50 % de los anios)
# Necesita max_p.csv (script 04 de Fernanda) y max_q.csv (script 05).

# 1. Paquete de clases (18b y 19b): se instala solo si falta
if (!require(extRemes)) install.packages("extRemes", repos = "https://cloud.r-project.org")
library(extRemes)

# 2. Maximos anuales validos de P y Q, en una sola tabla
mp <- read.csv("02_datos_procesados/max_p.csv")
mq <- read.csv("02_datos_procesados/max_q.csv")
datos <- rbind(data.frame(variable = "P", anio = mp$anio, x = mp$P1d_max_mm)[mp$incluido, ],
               data.frame(variable = "Q", anio = mq$anio, x = mq$Qmd_max_m3s)[mq$incluido, ])

# 3. Sacar anios al azar sin reemplazo y ajustar Gumbel y GEV por maxima verosimilitud
set.seed(42202)
res <- data.frame()
for (v in c("P", "Q")) {
  d <- datos[datos$variable == v, ]
  for (pct in c(100, 67, 50)) {
    for (r in 1:ifelse(pct == 100, 1, 100)) {                       # 100 repeticiones de 67 y 50 %
      s <- d[sort(sample(nrow(d), round(nrow(d) * pct / 100))), ]
      for (m in c("Gumbel", "GEV")) {
        fit <- fevd(s$x, type = m)
        par <- c(fit$results$par, 0)[1:3]                           # loc, scale, shape (Gumbel: 0)
        QT  <- qevd(1 - 1 / c(20, 50, 100), par[1], par[2], par[3])     # cuantiles, p = 1 - 1/T
        res <- rbind(res, data.frame(variable = v, pct = pct, rep = r, n = nrow(s), modelo = m,
          loc = par[1], scale = par[2], shape = par[3], T20 = QT[1], T50 = QT[2], T100 = QT[3],
          AIC = summary(fit, silent = TRUE)$AIC, convergencia = fit$results$convergence,
          anios = paste(s$anio, collapse = " ")))
      }
    }
  }
}
write.csv(res, "07_tablas/submuestras_pq.csv", row.names = FALSE)
sum(res$convergencia != 0)                                          # ajustes fallidos

# 4. Dispersion: percentiles 2,5, 50 y 97,5 % de las repeticiones
tabla <- aggregate(cbind(loc, scale, shape, T20, T50, T100) ~ pct + modelo + variable, data = res,
                   FUN = quantile, probs = c(0.025, 0.5, 0.975))
tabla[, 4:9] <- round(tabla[, 4:9], 2)
tabla
write.csv(tabla, "07_tablas/sensibilidad_pq.csv", row.names = FALSE)

# 5. Que modelo gana (menor AIC)? % de las submuestras en que gana Gumbel
Gu <- res[res$modelo == "Gumbel", ]
Gu$gana <- 100 * (Gu$AIC < res$AIC[res$modelo == "GEV"])
aggregate(gana ~ pct + variable, data = Gu, FUN = mean)

# 6. Figura: dispersion del cuantil de 100 anios (eje vertical logaritmico)
png("06_figuras/10_sensibilidad_registro.png", width = 2600, height = 1250, res = 200)
par(mfrow = c(1, 2), cex.axis = 0.7)
boxplot(T100 ~ modelo + pct, data = res[res$variable == "P", ], log = "y", col = c("lightblue", "salmon"),
        xlab = "Modelo y % de los años usados", ylab = "P diaria máxima, T = 100 años [mm]",
        main = "P: CR2MET v2.5, 1960-2021")
boxplot(T100 ~ modelo + pct, data = res[res$variable == "Q", ], log = "y", col = c("lightblue", "salmon"),
        xlab = "Modelo y % de los años usados", ylab = "Q medio diario máximo, T = 100 años [m3/s]",
        main = "Q: DGA, 1986-2025")
dev.off()

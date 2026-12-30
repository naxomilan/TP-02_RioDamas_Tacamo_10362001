# 09_ajuste_q.R - TP02 Rio Damas en Tacamo (DGA 10362001). Autor: Alexis Llanquinao (A-03)
# Ajusta Gumbel y GEV (MLE) al maximo anual del caudal MEDIO DIARIO. Correr despues de 05.

# 1. Paquetes de clases (18b y 20b): se instalan solo si faltan
for (p in c("fitdistrplus", "extRemes"))
  if (!requireNamespace(p, quietly = TRUE)) install.packages(p, repos = "https://cloud.r-project.org")
library(fitdistrplus)
library(extRemes)

# 2. Maximos anuales validos
mq <- read.csv("02_datos_procesados/max_q.csv")
x  <- mq$Qmd_max_m3s[mq$incluido]
n  <- length(x)

# 3. Ajuste por maxima verosimilitud, partiendo del metodo de momentos (19b). Gumbel = GEV con k = 0
ajustar <- function(x, modelo) {
  a   <- sqrt(6) * sd(x) / pi
  ini <- list(loc = mean(x) - 0.5772 * a, scale = a)
  suppressWarnings(                          # oculta un aviso de formato que no afecta el ajuste
    if (modelo == "Gumbel") fitdist(x, "evd", start = ini, fix.arg = list(shape = 0))
    else fitdist(x, "evd", start = c(ini, shape = 0.01)))
}
mod <- list(Gumbel = ajustar(x, "Gumbel"), GEV = ajustar(x, "GEV"))
gof <- gofstat(mod)                          # KS, AD, AIC y BIC (20b)

# 4. Tabla. Valores p: se simulan 1000 muestras, se reajustan y se cuenta cuantas dan KS o AD peor
set.seed(42202)
tabla <- data.frame()
for (m in names(mod)) {
  par <- c(mod[[m]]$estimate, shape = 0)[1:3]      # loc, scale, shape
  ee  <- c(mod[[m]]$sd, shape = NA)[1:3]           # errores estandar
  sim <- replicate(1000, unlist(gofstat(ajustar(revd(n, par[1], par[2], par[3]), m))[c("ks", "ad")]))
  i   <- nrow(tabla) + 1
  tabla <- rbind(tabla, data.frame(modelo = m, variable = "Max. anual de Q medio diario", n = n,
    loc_m3s = par[1], scale_m3s = par[2], shape = par[3], ee_loc = ee[1], ee_scale = ee[2], ee_shape = ee[3],
    limite_m3s = ifelse(par[3] < 0, par[1] - par[2] / par[3], Inf),    # soporte: Q maximo posible
    convergencia = mod[[m]]$convergence, KS = gof$ks[i], AD = gof$ad[i], AIC = gof$aic[i],
    BIC = gof$bic[i], p_KS = mean(sim[1, ] >= gof$ks[i]), p_AD = mean(sim[2, ] >= gof$ad[i]),
    row.names = NULL))
}
tabla[, -(1:2)] <- round(tabla[, -(1:2)], 3)
print(t(tabla), quote = FALSE)

# 5. Guardar para los scripts 10 y 11 (eleccion provisoria: menor AIC)
write.csv(tabla, "07_tablas/diagnostico_q.csv", row.names = FALSE)
saveRDS(c(mod, elegido = tabla$modelo[which.min(tabla$AIC)]), "02_datos_procesados/ajuste_q.rds")

# 6. Figura (a.ppoints = 0 es la posicion de Weibull, m/(N+1))
eje <- "Máximo anual de Q medio diario [m3/s]"
col <- c("red", "blue")
png("06_figuras/09_ajuste_q.png", width = 3000, height = 1150, res = 200)
par(mfrow = c(1, 3), mar = c(5, 5, 4, 1), oma = c(0, 0, 2, 0))
denscomp(mod, xlab = eje, ylab = "Densidad", main = "Histograma y densidad", xlim = c(20, 180),
         legendtext = names(mod), fitcol = col, fitlwd = 2)
cdfcomp(mod, xlab = eje, ylab = "F(x)", main = "ECDF y CDF teórica", a.ppoints = 0,
        legendtext = names(mod), fitcol = col, fitlwd = 2)
qqcomp(mod, xlab = "Cuantiles teóricos [m3/s]", ylab = "Cuantiles observados [m3/s]",
       main = "Gráfico Q-Q", a.ppoints = 0,
       legendtext = names(mod), fitcol = col, fitpch = c(16, 1))
mtext(paste0("Río Damas en Tacamó, 1986-2025, n = ", n, " (fuente: DGA)"), outer = TRUE, cex = 0.9)
dev.off()

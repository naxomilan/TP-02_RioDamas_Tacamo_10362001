# 11_cuantiles_ic.R - TP02 Rio Damas en Tacamo (DGA 10362001). Autor: Alexis Llanquinao (A-04)
# Valores de diseno de P y Q para T = 2 a 100 anios, con intervalo de confianza (IC) del 95 %.
# Necesita max_p.csv (script 04 de Fernanda) y max_q.csv (script 05). Demora cerca de 1 minuto.

# 1. Paquete de clases (18b y 19b): se instala solo si falta
if (!require(extRemes)) install.packages("extRemes", repos = "https://cloud.r-project.org")
library(extRemes)

# 2. Maximos anuales validos y decisiones
mp <- read.csv("02_datos_procesados/max_p.csv")
mq <- read.csv("02_datos_procesados/max_q.csv")
P  <- mp$P1d_max_mm[mp$incluido]
Q  <- mq$Qmd_max_m3s[mq$incluido]
elegido.P <- "Gumbel"                        # PROVISORIO: cambiar aqui si el equipo elige GEV
elegido.Q <- "Gumbel"
Tr <- c(2, 5, 10, 20, 50, 100)               # periodos de retorno

# 3. Ajuste (fevd, MLE) e IC del 95 % por bootstrap parametrico (ci.fevd, citado en la clase 19b)
cuantiles <- function(x, variable, unidad, modelo, elegido) {
  fit <- fevd(x, type = modelo)
  IC  <- ci(fit, type = "return.level", return.period = Tr, method = "boot", R = 1000)
  emp <- quantile(x, 1 - 1 / Tr, type = 6)                        # type 6 = Weibull, m / (N + 1)
  emp[Tr > length(x) + 1] <- NA                                   # no hay dato empirico tan raro
  data.frame(variable, unidad, modelo, elegido = modelo == elegido, n = length(x), Tr,
             p_excedencia = 1 / Tr, empirico = round(emp, 1), cuantil = round(IC[, 2], 1),
             IC_inf = round(IC[, 1], 1), IC_sup = round(IC[, 3], 1), row.names = NULL)
}
set.seed(42202)          # R avisa "Re-setting shape parameter to zero": es solo que Gumbel usa shape = 0
P.Gumbel <- cuantiles(P, "P", "mm", "Gumbel", elegido.P)
P.GEV    <- cuantiles(P, "P", "mm", "GEV", elegido.P)
Q.Gumbel <- cuantiles(Q, "Q", "m3/s", "Gumbel", elegido.Q)
Q.GEV    <- cuantiles(Q, "Q", "m3/s", "GEV", elegido.Q)
tabla <- rbind(P.Gumbel, P.GEV, Q.Gumbel, Q.GEV)
tabla
write.csv(tabla, "07_tablas/cuantiles_pq.csv", row.names = FALSE)

# 4. Figura: cuantil contra periodo de retorno
graficar <- function(x, Gu, GEV, eje, titulo) {
  N <- length(x)
  plot((N + 1) / (1:N), sort(x, decreasing = TRUE), log = "x", pch = 16, xlim = c(1, 100),
       ylim = range(x, Gu$IC_sup, GEV$IC_sup), xlab = "Período de retorno [años]", ylab = eje, main = titulo)
  grid()
  lines(Tr, Gu$cuantil, col = "red", lwd = 2)
  lines(Tr, Gu$IC_inf, col = "red", lty = 2)
  lines(Tr, Gu$IC_sup, col = "red", lty = 2)
  lines(Tr, GEV$cuantil, col = "blue", lwd = 2)
  lines(Tr, GEV$IC_inf, col = "blue", lty = 2)
  lines(Tr, GEV$IC_sup, col = "blue", lty = 2)
  legend("topleft", c("Observado (Weibull)", "Gumbel", "GEV", "IC 95 %"), bty = "n",
         col = c("black", "red", "blue", "gray40"), pch = c(16, NA, NA, NA), lty = c(NA, 1, 1, 2))
}
png("06_figuras/11_cuantiles_ic.png", width = 2600, height = 1250, res = 200)
par(mfrow = c(1, 2))
graficar(P, P.Gumbel, P.GEV, "Máximo anual de P diaria [mm]", "P: CR2MET v2.5, 1960-2021")
graficar(Q, Q.Gumbel, Q.GEV, "Máximo anual de Q medio diario [m3/s]", "Q: DGA, 1986-2025")
dev.off()

# 06_regimen_descriptivos.R - TP02 Rio Damas en Tacamo (DGA 10362001)
# Autor: Alexis Llanquinao (tarea A-02). Solo usa R base.
# Describe P y Q diarios y sus maximos anuales, el ciclo mensual y la curva de duracion.
# Correr despues de 03 y 05. Necesita p_diaria.csv y max_p.csv (scripts 02 y 04 de Fernanda).
 
# 1. Leer las cuatro series
p  <- read.csv("02_datos_procesados/p_diaria.csv")
q  <- read.csv("02_datos_procesados/q_diario.csv")
mp <- read.csv("02_datos_procesados/max_p.csv")
mq <- read.csv("02_datos_procesados/max_q.csv")
p$fecha <- as.Date(p$fecha)
q$fecha <- as.Date(q$fecha)
mq <- mq[mq$anio <= 2025, ]                 # 2026 no ha terminado
mp$P1d_max_mm[!mp$incluido]  <- NA          # los anios excluidos cuentan como faltantes
mq$Qmd_max_m3s[!mq$incluido] <- NA
 
# 2. Tabla de estadisticos descriptivos
resumen <- function(serie, periodo, x) {
  falta <- 100 * mean(is.na(x))             # % de datos faltantes
  x <- x[!is.na(x)]
  n <- length(x)
  pc <- quantile(x, c(0.025, 0.25, 0.5, 0.75, 0.975), names = FALSE)
  Cs <- n * sum((x - mean(x))^3) / ((n - 1) * (n - 2) * sd(x)^3)   # asimetria, clase 17a
  data.frame(serie, periodo, n, falta_pct = round(falta, 1), min = min(x), p2.5 = pc[1],
             p25 = pc[2], p50 = pc[3], p75 = pc[4], p97.5 = pc[5], max = max(x),
             media = mean(x), desv = sd(x), IQR = IQR(x), asimetria = Cs)
}
tabla <- rbind(resumen("P diaria (mm)", "1960-2021", p$P_mm),
               resumen("Q medio diario (m3/s)", "1986-2026", q$Q_m3s),
               resumen("Max. anual de P diaria (mm)", "1960-2021", mp$P1d_max_mm),
               resumen("Max. anual de Q medio diario (m3/s)", "1986-2025", mq$Qmd_max_m3s))
tabla[, 5:15] <- round(tabla[, 5:15], 2)
print(t(tabla), quote = FALSE)
 
# 3. Ciclo medio mensual en el periodo comun de P y Q (1987-2021, sin rellenar Q)
pq <- merge(p, q, by = "fecha")
pq <- pq[pq$fecha >= as.Date("1987-01-01"), ]
pq$mes <- as.numeric(format(pq$fecha, "%m"))
n.anios <- 2021 - 1987 + 1
ciclo <- data.frame(mes = 1:12, P_mm = NA, Q_m3s = NA)
for (m in 1:12) {
  x <- pq[pq$mes == m, ]
  ciclo$P_mm[m]  <- round(sum(x$P_mm) / n.anios, 1)          # lluvia total del mes, promedio
  ciclo$Q_m3s[m] <- round(mean(x$Q_m3s, na.rm = TRUE), 1)    # caudal medio del mes
}
print(ciclo, row.names = FALSE)
 
# 4. Curva de duracion (FDC) con TODOS los caudales diarios observados
Q   <- sort(q$Q_m3s, decreasing = TRUE)          # de mayor a menor, sort() quita los NA
exc <- 100 * (1:length(Q)) / (length(Q) + 1)     # % del tiempo igualado o excedido, m/(N+1)
pct <- c(5, 10, 20, 50, 70, 90, 95)
fdc <- data.frame(excedencia_pct = pct, Q_m3s = NA)
for (i in 1:length(pct)) fdc$Q_m3s[i] <- round(Q[which.min(abs(exc - pct[i]))], 2)
print(fdc, row.names = FALSE)
 
# 5. Guardar tablas
write.csv(tabla, "07_tablas/descriptivos.csv", row.names = FALSE)
write.csv(ciclo, "07_tablas/ciclo_mensual.csv", row.names = FALSE)
write.csv(fdc, "07_tablas/fdc_q.csv", row.names = FALSE)
 
# 6. Figura del ciclo mensual
meses <- c("Ene", "Feb", "Mar", "Abr", "May", "Jun", "Jul", "Ago", "Sep", "Oct", "Nov", "Dic")
png("06_figuras/06_ciclo_mensual.png", width = 2000, height = 1600, res = 200)
par(mfrow = c(2, 1), mar = c(3, 4.5, 3, 1))
barplot(ciclo$P_mm, names.arg = meses, col = "skyblue", ylab = "P media mensual [mm]",
        main = "Precipitación areal de la cuenca, 1987-2021 (fuente: CR2MET v2.5)")
barplot(ciclo$Q_m3s, names.arg = meses, col = "blue", ylab = "Q medio mensual [m3/s]",
        main = "Río Damas en Tacamó, 1987-2021 (fuente: DGA)")
dev.off()
 
# 7. Figura de la curva de duracion: escala normal y logaritmica (clase 13a)
png("06_figuras/06_fdc.png", width = 2200, height = 1100, res = 200)
par(mfrow = c(1, 2))
plot(exc, Q, type = "l", col = "blue", lwd = 2, xlab = "% del tiempo igualado o excedido",
     ylab = "Q medio diario [m3/s]", main = "FDC, escala normal", panel.first = grid())
plot(exc, Q, type = "l", col = "blue", lwd = 2, log = "y", xlab = "% del tiempo igualado o excedido",
     ylab = "Q medio diario [m3/s]", main = "FDC, escala logarítmica", yaxt = "n", panel.first = grid())
axis(2, at = c(0.1, 1, 10, 100), labels = c("0.1", "1", "10", "100"))
mtext("Río Damas en Tacamó, 1986-2026 (DGA)", side = 3, outer = TRUE, line = -1.2, cex = 0.9)
dev.off()
 
# 8. Histograma y ECDF de las cuatro series
dibujar <- function(x, nombre) {
  hist(x, breaks = 10, col = "skyblue", xlab = nombre, ylab = "Frecuencia", main = "Histograma")
  plot(ecdf(x), xlab = nombre, ylab = "F(x)", main = "ECDF", col = "blue", pch = 20, cex = 0.5)
}
png("06_figuras/06_histogramas_ecdf.png", width = 2000, height = 2800, res = 200)
par(mfrow = c(4, 2), mar = c(4.5, 4.5, 2.5, 1))
dibujar(p$P_mm, "P diaria [mm], CR2MET 1960-2021")
dibujar(q$Q_m3s, "Q medio diario [m3/s], DGA 1986-2026")
dibujar(mp$P1d_max_mm, "Máximo anual de P diaria [mm], CR2MET 1960-2021")
dibujar(mq$Qmd_max_m3s, "Máximo anual de Q medio diario [m3/s], DGA 1986-2025")
dev.off()
 
# 9. Series de maximos anuales (los anios excluidos quedan en blanco)
png("06_figuras/06_series_maximos.png", width = 2000, height = 1600, res = 200)
par(mfrow = c(2, 1), mar = c(4, 4.5, 3, 1))
plot(mp$anio, mp$P1d_max_mm, type = "b", pch = 16, col = "skyblue3", xlim = c(1960, 2025),
     xlab = "Año", ylab = "P1d,max [mm]", panel.first = grid(),
     main = "Máximo anual de P diaria areal, 1960-2021 (fuente: CR2MET v2.5)")
plot(mq$anio, mq$Qmd_max_m3s, type = "b", pch = 16, col = "blue", xlim = c(1960, 2025),
     xlab = "Año", ylab = "Q medio diario máx. [m3/s]", panel.first = grid(),
     main = "Máximo anual de Q medio diario, 1986-2025 (fuente: DGA)")
dev.off()
 
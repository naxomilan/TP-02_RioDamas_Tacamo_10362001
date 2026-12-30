# 05_maximos_q.R - TP02 Rio Damas en Tacamo (DGA 10362001). Autor: Alexis Llanquinao (A-01)
# Maximo anual del caudal MEDIO DIARIO (no es la punta instantanea). Correr despues de 03. Solo R base.

# 1. Leer la serie diaria y dejar solo los dias observados
q <- read.csv("02_datos_procesados/q_diario.csv")
q <- q[!is.na(q$Q_m3s), ]
q$fecha <- as.Date(q$fecha)
q$anio  <- as.numeric(format(q$fecha, "%Y"))
q$mes   <- as.numeric(format(q$fecha, "%m"))

# 2. Para cada anio: maximo, fecha, cobertura y laguna mas larga entre abril y septiembre
tabla <- data.frame()
for (a in 1986:2026) {
  x      <- q[q$anio == a, ]
  i      <- which.max(x$Q_m3s)                                # posicion del caudal mas alto
  dias   <- ifelse(a %% 4 == 0, 366, 365)                     # dias del anio
  fechas <- c(as.Date(paste0(a, "-03-31")), x$fecha[x$mes %in% 4:9], as.Date(paste0(a, "-10-01")))
  tabla  <- rbind(tabla, data.frame(anio = a, fecha_max = x$fecha[i], Qmd_max_m3s = x$Q_m3s[i],
                                    tipo = "Q medio diario",
                                    cobertura_pct = round(100 * nrow(x) / dias, 1),
                                    laguna_dias = max(as.numeric(diff(fechas))) - 1))
}

# 3. Criterio (el mismo de 04_maximos_p.R): cobertura >= 90 % y laguna de 5 dias o menos
tabla$incluido <- tabla$cobertura_pct >= 90 & tabla$laguna_dias <= 5
tabla$motivo   <- ifelse(tabla$incluido, "",
                  ifelse(tabla$laguna_dias > 5, "laguna larga en crecidas", "pocos dias con dato"))

# 4. Guardar y mostrar
write.csv(tabla[, c("anio", "fecha_max", "Qmd_max_m3s", "tipo", "incluido", "motivo")],
          "02_datos_procesados/max_q.csv", row.names = FALSE)
write.csv(tabla[, c("anio", "cobertura_pct", "laguna_dias", "incluido", "motivo")],
          "07_tablas/cobertura_q.csv", row.names = FALSE)
si <- tabla[tabla$incluido, ]
no <- tabla[!tabla$incluido, ]
no
c(n = nrow(si), media = mean(si$Qmd_max_m3s), desv = sd(si$Qmd_max_m3s), maximo = max(si$Qmd_max_m3s))

# 5. Figura
png("06_figuras/05_maximos_anuales_q.png", width = 2000, height = 1100, res = 200)
plot(si$anio, si$Qmd_max_m3s, pch = 16, col = "blue", xlim = c(1986, 2026), ylim = c(0, 180),
     xlab = "Año", ylab = "Máximo anual de Q medio diario [m3/s]",
     main = "Río Damas en Tacamó: máximos anuales, 1986-2026 (fuente: DGA)")
grid()
points(no$anio, no$Qmd_max_m3s, pch = 4, col = "red")
text(no$anio, no$Qmd_max_m3s, no$anio, pos = 3, cex = 0.7, col = "red")
legend("topleft", c("Incluido", "Excluido por falta de datos"), pch = c(16, 4),
       col = c("blue", "red"), bty = "n")
dev.off()

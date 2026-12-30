# 03_caudales.R - TP02 Rio Damas en Tacamo (DGA 10362001)
# Autor: Alexis Llanquinao (tarea A-01). Solo usa R base.
# Ordena y revisa el caudal observado. No rellena ningun dato.
 
# 1. Leer el archivo original de la DGA y dejar solo nuestra estacion
archivo <- unz("01_datos_originales/dga/caudal_diario_historico_dga_los_lagos.zip",
               "caudal_diario_historico_10.txt")
dga <- read.csv(archivo)
dga <- dga[dga$CODIGO.ESTACION == 10362001, ]
dga <- data.frame(fecha = as.Date(dga$FECHA, format = "%d/%m/%Y"),
                  Q_m3s = dga$Caudal_diario)
 
# 2. Completar el calendario: los dias que no vienen en el archivo quedan como NA
dias <- data.frame(fecha = seq(min(dga$fecha), max(dga$fecha), by = "day"))
q <- merge(dias, dga, by = "fecha", all.x = TRUE)
q$estado <- ifelse(is.na(q$Q_m3s), "faltante", "observado")
 
# 3. Caudal cada 30 minutos de la crecida de mayo de 2026
# El .xls de la DGA es una pagina web: se eligen sus lineas y se borran las etiquetas <...>
lineas <- readLines("01_datos_originales/dga/Q_instantaneo_DGA_10362001_20260502_20260513.xls",
                    warn = FALSE)
hora   <- trimws(gsub("<[^>]*>", "", lineas[grepl("&nbsp;", lineas)]))
caudal <- gsub("<[^>]*>", "", lineas[grepl("align=\"right\"", lineas)])
q.sub  <- data.frame(fecha_hora = as.POSIXct(hora, format = "%d/%m/%Y %H:%M", tz = "UTC"),
                     Q_m3s = as.numeric(caudal))
 
# 4. Revision de la serie diaria
n <- nrow(q)
anio  <- as.numeric(format(q$fecha, "%Y"))
razon <- q$Q_m3s[2:n] / q$Q_m3s[1:(n - 1)]          # caudal de hoy / caudal de ayer
revision <- data.frame(
  control = c("Dias del periodo", "Dias sin dato", "Porcentaje sin dato",
              "Fechas repetidas", "Caudales negativos", "Caudal minimo (m3/s)",
              "Caudal maximo (m3/s)", "Dias rellenados en el TP01, aqui NA",
              "Caidas a menos del 20 % en un dia", "Punta de mayo 2026, cada 30 min (m3/s)"),
  valor = c(n, sum(is.na(q$Q_m3s)), round(100 * mean(is.na(q$Q_m3s)), 1),
            sum(duplicated(dga$fecha)), sum(q$Q_m3s < 0, na.rm = TRUE),
            min(q$Q_m3s, na.rm = TRUE), max(q$Q_m3s, na.rm = TRUE),
            sum(is.na(q$Q_m3s) & anio >= 1987 & anio <= 2019),
            sum(razon < 0.2, na.rm = TRUE), max(q.sub$Q_m3s)))
print(revision)
 
# 5. Guardar
write.csv(q, "02_datos_procesados/q_diario.csv", row.names = FALSE)
write.csv(data.frame(fecha_hora = format(q.sub$fecha_hora, "%Y-%m-%d %H:%M"), Q_m3s = q.sub$Q_m3s),
          "02_datos_procesados/q_sub.csv", row.names = FALSE)
write.csv(revision, "07_tablas/auditoria_q.csv", row.names = FALSE)
 
# 6. Figura
png("06_figuras/03_caudales.png", width = 2000, height = 1600, res = 200)
par(mfrow = c(2, 1))
plot(q$fecha, q$Q_m3s, type = "l", col = "blue", xlab = "Fecha", ylab = "Q medio diario [m3/s]",
     main = "Río Damas en Tacamó, 1986-2026 (fuente: DGA)")
grid()
plot(q.sub$fecha_hora, q.sub$Q_m3s, type = "l", col = "blue", xlab = "Mayo de 2026",
     ylab = "Q instantáneo [m3/s]", main = "Crecida de mayo de 2026, cada 30 min (DGA, provisorio)")
grid()
dev.off()


# 07_ajustes_mle.R - TP-02 Rio Damas en Tacamo (DGA 10362001)
# Autora: Fernanda Ravanal. Tarea F-03.
#
# Funciones comunes para ajustar Gumbel y GEV por maxima verosimilitud (MLE).
# Sirven para P y para Q. Este script define las funciones (no escribe archivos)
# y las prueba con un caso conocido. Solo usa R base.
#
# Parametros (misma convencion que el paquete extRemes):
#   loc   = posicion, en la unidad de los datos
#   scale = escala, en la unidad de los datos, siempre > 0
#   shape = forma, sin unidad. Gumbel es la GEV con shape = 0
# Soporte: 1 + shape * (x - loc) / scale > 0
#   shape < 0: hay un maximo posible, loc - scale / shape
#   shape > 0: hay un minimo posible y la cola superior es mas pesada

# ---------------------------------------------------------------------------
# 1. Distribucion GEV (con shape = 0 es Gumbel)
# ---------------------------------------------------------------------------

# Probabilidad de no excedencia, F(x)
gev_F <- function(x, loc, scale, shape = 0) {
  z <- (x - loc) / scale
  if (abs(shape) < 1e-6) return(exp(-exp(-z)))
  exp(-pmax(1 + shape * z, 0)^(-1 / shape))
}

# Logaritmo de la densidad. Fuera del soporte la densidad es 0 (log = -Inf)
gev_logf <- function(x, loc, scale, shape = 0) {
  z <- (x - loc) / scale
  if (abs(shape) < 1e-6) return(-log(scale) - z - exp(-z))
  w <- 1 + shape * z
  r <- rep(-Inf, length(x))
  ok <- w > 0
  r[ok] <- -log(scale) - (1 + 1 / shape) * log(w[ok]) - w[ok]^(-1 / shape)
  r
}

# Cuantil para una probabilidad de no excedencia p. Para un periodo de
# retorno T se usa p = 1 - 1/T
gev_cuantil <- function(p, loc, scale, shape = 0) {
  if (abs(shape) < 1e-6) return(loc - scale * log(-log(p)))
  loc + scale * ((-log(p))^(-shape) - 1) / shape
}

# ---------------------------------------------------------------------------
# 2. Ajuste por maxima verosimilitud
# ---------------------------------------------------------------------------

# Entrada: x = maximos anuales validos, modelo = "Gumbel" o "GEV"
# Salida: lista con parametros, errores estandar, log-verosimilitud, AIC, BIC
#         y convergencia (TRUE o FALSE)
ajustar_mle <- function(x, modelo = c("Gumbel", "GEV"), errores = TRUE) {
  modelo <- match.arg(modelo)
  stopifnot(is.numeric(x), !anyNA(x), length(x) >= 10, sd(x) > 0)

  # optim() minimiza, por eso se usa el logaritmo de la verosimilitud negativo
  menos_logL <- function(par) {
    forma <- if (modelo == "GEV") par[3] else 0
    if (par[2] <= 0) return(1e10)
    v <- -sum(gev_logf(x, par[1], par[2], forma))
    if (is.finite(v)) v else 1e10
  }

  # Valores iniciales: metodo de momentos de Gumbel (clase 20, 2026)
  escala0 <- sqrt(6) * sd(x) / pi
  inicio <- c(loc = mean(x) - 0.5772 * escala0, scale = escala0)
  if (modelo == "Gumbel") {
    inicios <- list(inicio)
  } else {
    # La GEV se parte desde tres formas para no quedar en un optimo local
    inicios <- lapply(c(-0.1, 0.01, 0.1), function(k) c(inicio, shape = k))
  }

  corridas <- lapply(inicios, function(p0) {
    pasos <- c(escala0, escala0, 0.1)[seq_along(p0)]
    op <- list(parscale = pasos, maxit = 2000, reltol = 1e-10)
    r <- optim(p0, menos_logL, control = op)          # Nelder-Mead
    optim(r$par, menos_logL, control = op)            # se repite para afinar
  })
  mejor <- corridas[[which.min(sapply(corridas, function(r) r$value))]]
  par <- mejor$par
  forma <- if (modelo == "GEV") par[["shape"]] else 0

  # El ajuste vale si optim() convergio, todos los datos caen en el soporte y
  # shape > -1 (con shape <= -1 la verosimilitud no tiene maximo)
  en_soporte <- all(1 + forma * (x - par[["loc"]]) / par[["scale"]] > 0)
  converge <- mejor$convergence == 0 && mejor$value < 1e10 &&
    en_soporte && forma > -1

  # Errores estandar: inversa del Hessiano observado (clase 20, 2026)
  ee <- c(loc = NA_real_, scale = NA_real_, shape = NA_real_)
  if (errores && converge) {
    H <- optimHess(par, menos_logL,
                   control = list(parscale = c(escala0, escala0, 0.1)[seq_along(par)]))
    V <- try(solve(H), silent = TRUE)
    if (!inherits(V, "try-error") && all(diag(V) > 0)) {
      ee[names(par)] <- sqrt(diag(V))
    }
  }

  k <- length(par)
  n <- length(x)
  list(modelo = modelo, n = n, datos = x,
       par = c(loc = par[["loc"]], scale = par[["scale"]], shape = forma),
       ee = ee, logL = -mejor$value,
       AIC = 2 * mejor$value + 2 * k, BIC = 2 * mejor$value + k * log(n),
       en_soporte = en_soporte, converge = converge)
}

# Valores de diseno de un ajuste para los periodos de retorno Tr (anios)
cuantil_T <- function(ajuste, Tr) {
  gev_cuantil(1 - 1 / Tr, ajuste$par[["loc"]], ajuste$par[["scale"]],
              ajuste$par[["shape"]])
}

# ---------------------------------------------------------------------------
# 3. Bondad de ajuste
# ---------------------------------------------------------------------------

# Estadisticos de Kolmogorov-Smirnov (KS) y Anderson-Darling (AD).
# KS mira la mayor diferencia entre la ECDF y F(x). AD da mas peso a las colas.
estadisticos_ks_ad <- function(ajuste) {
  x <- sort(ajuste$datos)
  n <- length(x)
  i <- seq_len(n)
  Fx <- gev_F(x, ajuste$par[["loc"]], ajuste$par[["scale"]], ajuste$par[["shape"]])
  Fx <- pmin(pmax(Fx, 1e-12), 1 - 1e-12)              # evita log(0)
  c(KS = max(i / n - Fx, Fx - (i - 1) / n),
    AD = -n - mean((2 * i - 1) * (log(Fx) + log(1 - rev(Fx)))))
}

# Valores p por remuestreo parametrico. Los parametros salen de los mismos
# datos, asi que los valores p de tabla no son validos (C7 de la pauta).
# Se simulan B muestras del modelo ajustado, cada una se vuelve a ajustar y se
# cuenta cuantas dan un KS o un AD mayor o igual al observado.
# Usar set.seed() antes de llamar a esta funcion.
valor_p_simulado <- function(ajuste, B = 1000) {
  obs <- estadisticos_ks_ad(ajuste)
  sim <- replicate(B, {
    y <- gev_cuantil(runif(ajuste$n), ajuste$par[["loc"]],
                     ajuste$par[["scale"]], ajuste$par[["shape"]])
    a <- ajustar_mle(y, ajuste$modelo, errores = FALSE)
    if (a$converge) estadisticos_ks_ad(a) else c(KS = NA, AD = NA)
  })
  validas <- !is.na(sim["KS", ])
  c(p_KS = mean(sim["KS", validas] >= obs[["KS"]]),
    p_AD = mean(sim["AD", validas] >= obs[["AD"]]),
    simulaciones = B, fallidas = sum(!validas))
}

# Una fila con todo lo que pide la pauta para un ajuste
fila_diagnostico <- function(ajuste, variable, unidad, B = 1000) {
  g <- estadisticos_ks_ad(ajuste)
  p <- valor_p_simulado(ajuste, B)
  par <- ajuste$par
  ee <- ajuste$ee
  sin_limite <- abs(par[["shape"]]) < 1e-6
  limite <- if (sin_limite) NA else par[["loc"]] - par[["scale"]] / par[["shape"]]
  data.frame(
    variable = variable, unidad = unidad, modelo = ajuste$modelo, n = ajuste$n,
    loc = par[["loc"]], scale = par[["scale"]], shape = par[["shape"]],
    ee_loc = ee[["loc"]], ee_scale = ee[["scale"]], ee_shape = ee[["shape"]],
    limite_inferior = if (par[["shape"]] > 0) limite else NA,
    limite_superior = if (par[["shape"]] < 0) limite else NA,
    en_soporte = ajuste$en_soporte, converge = ajuste$converge,
    logL = ajuste$logL, AIC = ajuste$AIC, BIC = ajuste$BIC,
    KS = g[["KS"]], AD = g[["AD"]], p_KS = p[["p_KS"]], p_AD = p[["p_AD"]],
    simulaciones = p[["simulaciones"]], simulaciones_fallidas = p[["fallidas"]])
}

# ---------------------------------------------------------------------------
# 4. Prueba con un caso conocido: ejemplo de la clase 20 (2026), 30 maximos
#    Laminas 19 (Gumbel) y 26 (GEV). Si no se reproduce, el script se detiene.
# ---------------------------------------------------------------------------

local({
  x <- c(56.14, 47.86, 50.40, 51.20, 52.98, 49.54, 58.07, 62.48, 53.05, 51.33,
         49.95, 48.15, 58.81, 53.62, 46.90, 47.35, 55.77, 57.19, 54.12, 50.68,
         59.01, 45.80, 52.33, 49.47, 50.89, 54.53, 48.30, 60.21, 52.44, 50.96)
  gu <- ajustar_mle(x, "Gumbel")
  ge <- ajustar_mle(x, "GEV")
  prueba <- data.frame(
    valor = c("Gumbel loc", "Gumbel scale", "Gumbel x50",
              "GEV loc", "GEV scale", "GEV shape", "GEV x50"),
    clase = c(50.6706, 3.4541, 64.15, 50.798, 3.5387, -0.0684, 62.92),
    script = c(gu$par[1:2], cuantil_T(gu, 50), ge$par, cuantil_T(ge, 50)))
  prueba$script <- round(prueba$script, 4)
  cat("Prueba de las funciones con el ejemplo de la clase 20:\n")
  print(prueba, row.names = FALSE)
  if (!gu$converge || !ge$converge ||
      any(abs(prueba$script - prueba$clase) > 0.01)) {
    stop("07_ajustes_mle.R no reproduce el ejemplo de la clase 20.", call. = FALSE)
  }
})

# LQ5. Is inflow moving?
# Are first-time shelter entries falling since HPS launched, and can one CoC tell?
#
# Three readings of the same 36 months (24 before launch, 12 after):
#   1. Before/after  - the last 12 months before launch vs the first 12 after,
#                      the way a board reads it (with a simple t-test).
#   2. ITS           - interrupted time series: trend + seasonality + a level
#                      change at launch (quasi-Poisson).
#   3. ITS + comparison - the same, adjusting for a neighbouring CoC with no HPS
#                      (shares part of Riverbend's month-to-month shocks).
# Then a power check: how often each reading detects the planted drop
# (none / early 5% / full 11%) across many simulated Riverbends.
#
# Input:  data/riverbend_world_<W>_monthly.csv, _truth.csv
# Output: output/tables/lq5_*.csv, output/figures/lq5_inflow_<W>.png
# Env:    HPS_WORLD (default A), HPS_POWER_DRAWS (default 300; 0 = skip)

source("R/00_setup.R")
source("R/01_simulate.R")
library(ggplot2)

world <- Sys.getenv("HPS_WORLD", "A")
draws <- as.integer(Sys.getenv("HPS_POWER_DRAWS", "300"))

# ---- The three readings ------------------------------------------------------
add_terms <- function(m) {
  cal <- ((m$month + 23) %% 12) + 1
  m |> mutate(t = month, s1 = sin(2 * pi * cal / 12), c1 = cos(2 * pi * cal / 12))
}

read_inflow <- function(m) {
  m <- add_terms(m)
  pre12 <- m$first_time_entries[m$month %in% -11:0]
  post  <- m$first_time_entries[m$post]
  tt <- t.test(post, pre12)
  ba <- tibble(method = "1. Before/after (board reading)",
               change_pct = 100 * (mean(post) / mean(pre12) - 1),
               lo = 100 * tt$conf.int[1] / mean(pre12),   # CI of the difference,
               hi = 100 * tt$conf.int[2] / mean(pre12),   # as % of the pre-launch mean
               p = tt$p.value)
  fit_one <- function(f, label) {
    g  <- glm(f, family = quasipoisson, data = m)
    b  <- coef(g)["postTRUE"]; se <- sqrt(vcov(g)["postTRUE", "postTRUE"])
    tibble(method = label, change_pct = 100 * (exp(b) - 1),
           lo = 100 * (exp(b - 1.96 * se) - 1), hi = 100 * (exp(b + 1.96 * se) - 1),
           p = summary(g)$coefficients["postTRUE", 4])
  }
  bind_rows(
    ba,
    fit_one(first_time_entries ~ t + s1 + c1 + post, "2. ITS with seasonality"),
    fit_one(first_time_entries ~ log(comparison_entries) + t + s1 + c1 + post,
            "3. ITS + comparison CoC")
  ) |> mutate(signal = p < 0.05 & change_pct < 0)
}

true_drop <- function(m) {
  postm <- m[m$post, ]
  100 * sum(postm$prevented_first_time) /
    (sum(postm$first_time_entries) + sum(postm$prevented_first_time))
}

# ---- Illustrative draw ----------------------------------------------------------
m <- read_csv(file.path(paths$data, sprintf("riverbend_world_%s_monthly.csv", world)),
              show_col_types = FALSE)
res <- read_inflow(m)
cat(sprintf("World %s. First-time entries: %.0f/month in the year before launch, %.0f/month after.\n",
            world, mean(m$first_time_entries[m$month %in% -11:0]),
            mean(m$first_time_entries[m$post])))
cat(sprintf("True drop from HPS this year (entries prevented / would-be entries): %.1f%%\n\n",
            true_drop(m)))
print(res |> mutate(across(c(change_pct, lo, hi), ~ round(.x, 1)), p = round(p, 3)))
write_csv(res, file.path(paths$tables, sprintf("lq5_inflow_%s.csv", world)))

long <- m |>
  select(month, Riverbend = first_time_entries, `Comparison CoC (no HPS)` = comparison_entries) |>
  pivot_longer(-month, names_to = "series", values_to = "entries")
fig <- ggplot(long, aes(month, entries, colour = series)) +
  geom_vline(xintercept = 0.5, linetype = 2, colour = "grey40") +
  geom_line(linewidth = 0.7) + geom_point(size = 1.2) +
  annotate("text", x = 1, y = max(long$entries), label = "HPS launch", hjust = 0, size = 3.2) +
  scale_colour_manual(values = c("Riverbend" = "#1f4e79", "Comparison CoC (no HPS)" = "grey60")) +
  labs(x = "Month (1 = launch)", y = "First-time shelter entries", colour = NULL,
       title = sprintf("First-time entries, World %s (simulated)", world)) +
  theme_minimal(base_size = 11) + theme(legend.position = "bottom")
ggsave(file.path(paths$figs, sprintf("lq5_inflow_%s.png", world)), fig,
       width = 7.5, height = 4.2, dpi = 150)

# ---- Power: how often does each reading catch the drop? -------------------------
if (draws > 0) {
  t0 <- Sys.time()
  pw <- map_dfr(c("none", "early", "full"), function(ef) {
    map_dfr(seq_len(draws), function(s) {
      sim <- simulate_riverbend(world, ef, seed = 50000 + s)
      read_inflow(sim$monthly) |> mutate(effect = ef, draw = s, truth = true_drop(sim$monthly))
    })
  })
  summ <- pw |>
    group_by(effect, method) |>
    summarise(true_drop = mean(truth),
              mean_estimate = -mean(change_pct),
              flagged_pct = 100 * mean(signal),
              mcse = 100 * sqrt(mean(signal) * (1 - mean(signal)) / n()),
              wrong_direction_pct = 100 * mean(change_pct > 0),
              .groups = "drop") |>
    mutate(effect = factor(effect, c("none", "early", "full"))) |>
    arrange(effect, method)
  cat(sprintf("\nPower check, %d simulated Riverbends per effect level (World %s):\n", draws, world))
  print(summ |> mutate(across(where(is.numeric), ~ round(.x, 1))), width = 120)
  write_csv(summ, file.path(paths$tables, sprintf("lq5_power_%s.csv", world)))
  print(Sys.time() - t0)
}

cat("\nAnswer key: every world plants the early effect (5% fewer first-time entries) in the",
    "illustrative draw. 'none' in the power check plants no effect, so its flagged % is the",
    "false-alarm rate (should be about 2.5% for a one-sided reading of a 5% test).\n")

# Monte Carlo study (docs/design.md, section 6).
# For each condition, simulate B Riverbends over 24 months after launch and run
# the diagnostic read at the year-1 review (month 12) and year-2 review
# (month 24) on the SAME simulated CoC. Records the diagnosed first break and
# the inflow reading.
#
# Conditions: worlds A-H plus Fc (the governance contrast), all with the early
# effect; plus World A with no effect and with the full effect, for inflow
# false alarms and power.
# Seeds 100000 + r, shared across conditions (common random numbers).
#
# Output: output/tables/mc_raw.csv, mc_diagnostic_accuracy.csv, mc_inflow.csv
# Env:    HPS_MC_B (default 1000), HPS_MC_CORES (default 4)

source("R/00_setup.R")
source("R/01_simulate.R")
source("R/09_diagnosis.R")
library(parallel)

B     <- as.integer(Sys.getenv("HPS_MC_B", "1000"))
cores <- as.integer(Sys.getenv("HPS_MC_CORES", "4"))
targets$months_post <- 24

conds <- tibble(world  = c("A", "B", "C", "D", "E", "F", "Fc", "G", "H", "A", "A"),
                effect = c(rep("early", 9), "none", "full"))
planted <- c(A = "none", B = "1. Purpose & Reduction", C = "2. Incentive & Metric",
             D = "3. Feasibility & Capacity", E = "4. Measurement Integrity",
             F = "5. Feedback & Governance", Fc = "none", G = "Theory (Assumption 4)",
             H = "2. Incentive & Metric")

one_rep <- function(i, r) {
  w <- conds$world[i]; ef <- conds$effect[i]
  sim <- simulate_riverbend(w, ef, seed = 100000 + r)
  map_dfr(c(12, 24), function(h) {
    d <- diagnose(sim$people, sim$monthly, sim$params$governance_acts, h)
    pm <- sim$monthly |> filter(post, month <= h)
    tibble(world = w, effect = ef, rep = r, horizon = h, diagnosed = d$first,
           inflow_est = d$inflow["est"], inflow_lo = d$inflow["lo"], inflow_hi = d$inflow["hi"],
           inflow_p = d$inflow["p"],
           true_drop = 100 * sum(pm$prevented_first_time) /
                       (sum(pm$first_time_entries) + sum(pm$prevented_first_time)))
  })
}

t0 <- Sys.time()
jobs <- expand.grid(i = seq_len(nrow(conds)), r = seq_len(B))
raw <- bind_rows(mclapply(seq_len(nrow(jobs)), function(k) {
  tryCatch(one_rep(jobs$i[k], jobs$r[k]),
           error = function(e) tibble(world = conds$world[jobs$i[k]], effect = conds$effect[jobs$i[k]],
                                      rep = jobs$r[k], error = conditionMessage(e)))
}, mc.cores = cores))
cat("Run time:", format(Sys.time() - t0), "\n")
write_csv(raw, file.path(paths$tables, "mc_raw.csv"))
if ("error" %in% names(raw)) cat("Errors:", sum(!is.na(raw$error)), "\n")
raw <- raw |> filter(!is.na(diagnosed))

# ---- Diagnostic accuracy (planted vs diagnosed), with MCSE ---------------------------
acc <- raw |> filter(effect == "early") |>
  mutate(correct = diagnosed == planted[world]) |>
  group_by(world, horizon) |>
  summarise(n = n(), correct_pct = 100 * mean(correct),
            mcse = 100 * sqrt(mean(correct) * (1 - mean(correct)) / n()),
            most_common_miss = {x <- diagnosed[!correct]; if (length(x)) names(sort(table(x), decreasing = TRUE))[1] else "-"},
            .groups = "drop") |>
  mutate(year = horizon / 12) |> select(world, year, n, correct_pct, mcse, most_common_miss)
cat("\nDiagnostic accuracy (% of draws where the diagnosed first break = the planted one):\n")
print(acc |> mutate(across(c(correct_pct, mcse), ~ round(.x, 1))), n = Inf, width = 140)
write_csv(acc, file.path(paths$tables, "mc_diagnostic_accuracy.csv"))

conf <- raw |> filter(effect == "early") |> count(world, horizon, diagnosed) |>
  pivot_wider(names_from = diagnosed, values_from = n, values_fill = 0)
write_csv(conf, file.path(paths$tables, "mc_confusion.csv"))

# ---- Inflow (World A): false alarms, power, bias, coverage ---------------------------
infl <- raw |> filter(world == "A") |>
  group_by(effect, horizon) |>
  summarise(n = n(), true_drop = mean(true_drop), mean_est_drop = -mean(inflow_est),
            bias = -mean(inflow_est) - mean(true_drop),
            coverage = 100 * mean(-inflow_hi <= true_drop & true_drop <= -inflow_lo),
            flagged_pct = 100 * mean(inflow_p < .05 & inflow_est < 0),
            mcse_flag = 100 * sqrt(mean(inflow_p < .05 & inflow_est < 0) *
                                   (1 - mean(inflow_p < .05 & inflow_est < 0)) / n()),
            .groups = "drop") |>
  mutate(year = horizon / 12, effect = factor(effect, c("none", "early", "full"))) |>
  arrange(effect, year) |> select(effect, year, everything(), -horizon)
cat("\nInflow, ITS with seasonality (World A):\n")
print(infl |> mutate(across(where(is.double), ~ round(.x, 1))), width = 140)
write_csv(infl, file.path(paths$tables, "mc_inflow.csv"))

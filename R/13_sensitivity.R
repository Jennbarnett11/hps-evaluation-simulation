# Sensitivity analyses and the returns power validation (docs/design.md,
# section 6.4; settings and correct answers fixed in advance in
# docs/sensitivity_plan.md). The diagnostic rule in R/09_diagnosis.R is NOT
# changed here; only the simulated CoC changes.
#
#   S1  tier split drawn from its uncertainty (all 11 main conditions)
#   S2  follow-up missing in a way related to the outcome (worlds other than E)
#   S3  CoC size at the 25th and 75th percentiles (all 11 main conditions)
#   S4  smaller versions of each planted problem (25%, 50%, 75%)
#   S5  two problems at once (six pairs)
#   S6  returns power: simulation vs. the two-proportion formula
#
# Seeds 100000 + r, the same as the main Monte Carlo.
# Output: output/tables/sens_raw.csv (not kept in the repo), sens_accuracy.csv,
#         sens_inflow.csv, sens_returns_power.csv
# Env:    HPS_SENS_B (default 1000), HPS_MC_CORES (default 4),
#         HPS_SENS_PARTS (default "S1,S2,S3,S4,S5,S6")

source("R/00_setup.R")
source("R/01_simulate.R")
source("R/09_diagnosis.R")
library(parallel)

B     <- as.integer(Sys.getenv("HPS_SENS_B", "1000"))
cores <- as.integer(Sys.getenv("HPS_MC_CORES", "4"))
parts <- strsplit(Sys.getenv("HPS_SENS_PARTS", "S1,S2,S3,S4,S5,S6"), ",")[[1]]
targets$months_post <- 24
base_targets <- targets

layer <- c(A = "none", B = "1. Purpose & Reduction", C = "2. Incentive & Metric",
           D = "3. Feasibility & Capacity", E = "4. Measurement Integrity",
           F = "5. Feedback & Governance", Fc = "none", G = "Theory (Assumption 4)",
           H = "2. Incentive & Metric")
layer_order <- c("1. Purpose & Reduction", "2. Incentive & Metric", "3. Feasibility & Capacity",
                 "4. Measurement Integrity", "5. Feedback & Governance", "Theory (Assumption 4)")
# Correct answer (fixed in advance): for a pair, the planted layer that comes
# first in the ALEA order; for one problem, its layer.
correct_for <- function(world) {
  l <- layer[strsplit(world, "+", fixed = TRUE)[[1]]]
  l <- l[l != "none"]
  if (!length(l)) "none" else l[order(match(l, layer_order))][1]
}
any_planted <- function(world) unname(layer[strsplit(world, "+", fixed = TRUE)[[1]]])

# Size (S3): FY2024 SPM first-time homeless, 60 "Other Largely Urban" CoCs.
size_scale <- c(p25 = 486 / 815, median = 1, p75 = 1554 / 815)

main11 <- tibble(world  = c("A", "B", "C", "D", "E", "F", "Fc", "G", "H", "A", "A"),
                 effect = c(rep("early", 9), "none", "full"))
conds <- bind_rows(
  if ("S1" %in% parts) main11 |> mutate(part = "S1", setting = "tier split drawn"),
  if ("S2" %in% parts) tibble(part = "S2", setting = "follow-up related to outcome",
                              world = c("A", "B", "C", "D", "F", "Fc", "G", "H"), effect = "early"),
  if ("S3" %in% parts) bind_rows(main11 |> mutate(setting = "p25"), main11 |> mutate(setting = "p75")) |>
    mutate(part = "S3"),
  if ("S4" %in% parts) expand_grid(world = c("B", "C", "D", "E", "F", "G", "H"),
                                   setting = c("25%", "50%", "75%")) |>
    mutate(part = "S4", effect = "early"),
  if ("S5" %in% parts) tibble(part = "S5", setting = "two problems", effect = "early",
                              world = c("B+D", "C+E", "H+D", "D+E", "D+G", "E+F"))
) |> mutate(cond = row_number())

one_rep <- function(i, r) {
  cd <- conds[i, ]
  targets <<- base_targets
  if (cd$part == "S3") {
    k <- size_scale[[cd$setting]]
    targets$contacts_per_month   <<- base_targets$contacts_per_month * k
    targets$first_time_per_month <<- base_targets$first_time_per_month * k
  }
  sim <- simulate_riverbend(
    cd$world, cd$effect, seed = 100000 + r,
    tier_uncertainty = cd$part == "S1",
    strength = if (cd$part == "S4") as.numeric(sub("%", "", cd$setting)) / 100 else 1,
    overrides = if (cd$part == "S2") list(followup_depends_on_outcome = TRUE) else list())
  map_dfr(c(12, 24), function(h) {
    d <- diagnose(sim$people, sim$monthly, sim$params$governance_acts, h)
    flagged <- d$tab |> filter(holds %in% FALSE) |> pull(layer) |> unique()
    pm <- sim$monthly |> filter(post, month <= h)
    tibble(cond = i, rep = r, horizon = h, diagnosed = d$first,
           flagged = paste(flagged, collapse = " | "),
           inflow_est = d$inflow["est"], inflow_lo = d$inflow["lo"], inflow_hi = d$inflow["hi"],
           inflow_p = d$inflow["p"],
           true_drop = 100 * sum(pm$prevented_first_time) /
                       (sum(pm$first_time_entries) + sum(pm$prevented_first_time)))
  })
}

# HPS_SENS_SUMMARY_ONLY=1 re-reads output/tables/sens_raw.csv instead of
# simulating (useful when the parts were run separately and combined).
summary_only <- Sys.getenv("HPS_SENS_SUMMARY_ONLY", "0") == "1"
if (summary_only) raw <- read_csv(file.path(paths$tables, "sens_raw.csv"), show_col_types = FALSE)
if (nrow(conds) && !summary_only) {
  t0 <- Sys.time()
  jobs <- expand.grid(i = seq_len(nrow(conds)), r = seq_len(B))
  raw <- bind_rows(mclapply(seq_len(nrow(jobs)), function(k) {
    tryCatch(one_rep(jobs$i[k], jobs$r[k]),
             error = function(e) tibble(cond = jobs$i[k], rep = jobs$r[k], error = conditionMessage(e)))
  }, mc.cores = cores))
  cat("Run time:", format(Sys.time() - t0), "\n")
  raw <- left_join(conds, raw, by = "cond")
  write_csv(raw, file.path(paths$tables, "sens_raw.csv"))
}
if (exists("raw")) {
  if ("error" %in% names(raw)) cat("Errors:", sum(!is.na(raw$error)), "\n")
  raw <- raw |> filter(!is.na(diagnosed))

  # ---- Diagnostic accuracy ---------------------------------------------------------
  acc <- raw |> filter(effect == "early") |>
    mutate(correct = diagnosed == map_chr(world, correct_for),
           either  = map2_lgl(diagnosed, world, ~ .x %in% any_planted(.y)),
           both    = correct & map2_lgl(flagged, world, function(f, w) {
             l <- any_planted(w); l <- l[l != "none"]
             all(map_lgl(l, ~ grepl(.x, f, fixed = TRUE)))
           }),
           none    = diagnosed == "none") |>
    group_by(part, setting, world, horizon) |>
    summarise(n = n(), correct_answer = correct_for(world[1]),
              correct_pct = 100 * mean(correct),
              mcse = 100 * sqrt(mean(correct) * (1 - mean(correct)) / n()),
              either_pct = 100 * mean(either), both_flagged_pct = 100 * mean(both),
              read_as_no_break_pct = 100 * mean(none),
              most_common_miss = {x <- diagnosed[!correct]; if (length(x)) names(sort(table(x), decreasing = TRUE))[1] else "-"},
              .groups = "drop") |>
    mutate(year = horizon / 12) |> select(part, setting, world, year, everything(), -horizon)
  print(acc |> mutate(across(where(is.double), ~ round(.x, 1))), n = Inf, width = 200)
  write_csv(acc, file.path(paths$tables, "sens_accuracy.csv"))

  # ---- Inflow, World A ---------------------------------------------------------------
  infl <- raw |> filter(world == "A", part %in% c("S1", "S3")) |>
    group_by(part, setting, effect, horizon) |>
    summarise(n = n(), true_drop = mean(true_drop), bias = -mean(inflow_est) - mean(true_drop),
              coverage = 100 * mean(-inflow_hi <= true_drop & true_drop <= -inflow_lo),
              flagged_pct = 100 * mean(inflow_p < .05 & inflow_est < 0), .groups = "drop") |>
    mutate(year = horizon / 12) |> select(-horizon)
  if (nrow(infl)) {
    print(infl |> mutate(across(where(is.double), ~ round(.x, 1))), n = Inf, width = 200)
    write_csv(infl, file.path(paths$tables, "sens_inflow.csv"))
  }
}

# ---- S6. Returns power validation --------------------------------------------------------
if ("S6" %in% parts && !summary_only) {
  targets <- base_targets
  ret <- bind_rows(mclapply(seq_len(B), function(r) {
    sim <- simulate_riverbend("A", "early", seed = 100000 + r)
    set.seed(200000 + r)
    map_dfr(c(12, 24), function(h) {
      x <- sim$people |> filter(month <= h, closed %in% 1, tier %in% c("T1", "T2"))
      # each person's own chance of returning (see R/01_simulate.R, step 9)
      p_own <- ifelse(x$collapse_day <= 90, .35, .05)
      g <- sample(rep(0:1, length.out = nrow(x)))
      y <- x$returned_12m
      bump <- g == 1 & y == 0 & runif(nrow(x)) < .05 / (1 - p_own)
      y[bump] <- 1L
      n1 <- sum(g == 1); n0 <- sum(g == 0)
      tibble(rep = r, horizon = h, n0 = n0, n1 = n1, p0 = mean(y[g == 0]), p1 = mean(y[g == 1]),
             reject = prop.test(c(sum(y[g == 1]), sum(y[g == 0])), c(n1, n0), correct = FALSE)$p.value < .05)
    })
  }, mc.cores = cores))
  pw <- ret |> group_by(horizon) |>
    summarise(draws = n(), n_per_group = mean((n0 + n1) / 2), base_rate = mean(p0),
              simulated_power = 100 * mean(reject),
              mcse = 100 * sqrt(mean(reject) * (1 - mean(reject)) / n()), .groups = "drop") |>
    mutate(formula_power = 100 * map2_dbl(n_per_group, base_rate, ~ power.prop.test(
             n = .x, p1 = .y, p2 = .y + .05, sig.level = .05)$power),
           within_2_mcse = abs(simulated_power - formula_power) <= 2 * mcse,
           year = horizon / 12) |> select(year, everything(), -horizon)
  cat("\nReturns power validation (5-point difference, two-sided 5% test):\n")
  print(pw |> mutate(across(where(is.double), ~ round(.x, 1))), width = 200)
  write_csv(pw, file.path(paths$tables, "sens_returns_power.csv"))
}

# =============================================================================
# 03_fit_check.R
# Design step 3 (same logic as Table 2 in the SRM620 study): simulate 500
# Riverbends in World A and ask whether each calibration target falls inside
# the middle 95% of the simulated values.
#
# Two kinds of targets:
#   HUD-based (size, returns, demographics): the target is a benchmark from
#     public data; it should sit inside the simulated range.
#   Pilot-based (tiers, strategies, exits, prior HMIS, disability): the target
#     itself comes from a small pilot (139 clients; 20 closed cases), so it has
#     its own uncertainty. We also report the pilot's 95% interval and call it a
#     pass if the simulated range and the pilot interval overlap.
# =============================================================================

source("R/01_simulate.R")
R_DRAWS <- as.integer(Sys.getenv("HPS_FIT_DRAWS", "500"))

features <- function(sim) {
  p  <- sim$people; e <- p |> filter(engaged == 1); cl <- e |> filter(closed == 1)
  m  <- sim$monthly
  c(contacts_36m        = nrow(p),
    engagements_yr1     = nrow(e),
    prior_hmis          = 100 * mean(e$prior_hmis),
    disability          = 100 * mean(e$disability),
    tier1_closed        = 100 * mean(cl$tier == "T1"),
    tier2_closed        = 100 * mean(cl$tier == "T2"),
    tier3_closed        = 100 * mean(cl$tier == "T3"),
    tier4_closed        = 100 * mean(cl$tier == "T4"),
    positive_exit       = 100 * mean(cl$positive_exit),
    mediation           = 100 * mean(e$strat_mediation),
    temp_housing        = 100 * mean(e$strat_temp_housing),
    referral            = 100 * mean(e$strat_referral),
    financial           = 100 * mean(e$strat_financial),
    landlord            = 100 * mean(e$strat_landlord),
    returns_12m         = 100 * mean(e$returned_12m, na.rm = TRUE),
    black               = 100 * mean(e$race == "Black"),
    hispanic            = 100 * mean(e$race == "Hispanic/Latina/o"),
    women               = 100 * mean(e$gender == "Woman"),
    first_time_pre_mo   = mean(m$first_time_entries[!m$post]))
}

# Target value, source, and (for pilot targets) the pilot denominator.
tgt <- tibble::tribble(
  ~feature,            ~target,                              ~source,                 ~pilot_n,
  "contacts_36m",      5000,                                 "SPM 3 and 5 (median CoC)", NA,
  "engagements_yr1",   1600,                                 "Scaled from pilot",     NA,
  "prior_hmis",        100 * 44 / 139,                       "Pilot",                 139,
  "disability",        76,                                   "Pilot",                 139,
  "tier1_closed",      20,                                   "Pilot case review",     20,
  "tier2_closed",      17,                                   "Pilot case review",     20,
  "tier3_closed",      27,                                   "Pilot case review",     20,
  "tier4_closed",      36,                                   "Pilot case review",     20,
  "positive_exit",     60,                                   "Pilot (12 of 20)",      20,
  "mediation",         35,                                   "Pilot",                 139,
  "temp_housing",      33,                                   "Pilot",                 139,
  "referral",          18,                                   "Pilot",                 139,
  "financial",         14,                                   "Pilot",                 139,
  "landlord",          12,                                   "Pilot",                 139,
  "returns_12m",       100 * targets$return_12m,             "SPM 2 (median comparable CoC)", NA,
  "black",             100 * demo$race[["Black"]],           "2024 PIT (comparable CoCs)", NA,
  "hispanic",          100 * demo$race[["Hispanic/Latina/o"]], "2024 PIT (comparable CoCs)", NA,
  "women",             100 * demo$gender[["Woman"]],         "2024 PIT (comparable CoCs)", NA,
  "first_time_pre_mo", 68,                                   "SPM 5 (median CoC, 815/yr)", NA)

if (sys.nframe() == 0) {
  t0 <- Sys.time()
  sims <- t(sapply(seq_len(R_DRAWS), function(s) features(simulate_riverbend("A", "early", seed = 10000 + s))))
  q <- apply(sims, 2, quantile, c(.025, .5, .975))

  out <- tgt |> mutate(
    sim_lo  = q[1, feature], sim_med = q[2, feature], sim_hi = q[3, feature],
    # Wilson-style 95% interval for pilot proportions
    pilot_lo = ifelse(is.na(pilot_n), NA, 100 * (target/100 + 1.96^2/(2*pilot_n) - 1.96*sqrt(target/100*(1-target/100)/pilot_n + 1.96^2/(4*pilot_n^2))) / (1 + 1.96^2/pilot_n)),
    pilot_hi = ifelse(is.na(pilot_n), NA, 100 * (target/100 + 1.96^2/(2*pilot_n) + 1.96*sqrt(target/100*(1-target/100)/pilot_n + 1.96^2/(4*pilot_n^2))) / (1 + 1.96^2/pilot_n)),
    target_inside = target >= sim_lo & target <= sim_hi,
    overlaps_pilot = ifelse(is.na(pilot_n), NA, sim_hi >= pilot_lo & sim_lo <= pilot_hi),
    passes = ifelse(is.na(pilot_n), target_inside, target_inside | overlaps_pilot))

  write_csv(out, file.path(paths$tables, "fit_check_world_A.csv"))
  print(as.data.frame(out |> mutate(across(where(is.numeric), \(x) round(x, 1)))), right = FALSE)
  cat("\nPasses:", sum(out$passes), "of", nrow(out), "  draws:", R_DRAWS, "\n")
  print(Sys.time() - t0)
}

# =============================================================================
# 02_check_calibration.R
# Does the simulated CoC look like what it is supposed to look like?
# Compares one draw of World A (and, for the noisy quantities, 200 draws)
# against the pilot summary and the public SPM benchmarks it was calibrated to.
# Run this before trusting any analysis built on the simulation.
# =============================================================================

source("R/01_simulate.R")

pct_t <- function(x) as.character(round(x, 1))

check_one <- function(sim) {
  p <- sim$people; e <- p |> filter(engaged == 1); cl <- e |> filter(closed == 1)
  pct <- function(x) as.character(round(100 * mean(x, na.rm = TRUE), 1))
  tibble::tribble(
    ~quantity, ~target, ~simulated, ~source,
    "Front-door contacts, 36 months", "about 5,000", format(nrow(p), big.mark = ","), "SPM 3 and 5, median CoC",
    "HPS engagements, first year", "about 1,600", format(nrow(e), big.mark = ","), "Scaled from pilot",
    "Prior HMIS history, %", "32", pct(e$prior_hmis), "Pilot: 44 of 139",
    "Disabling condition, %", "76", pct(e$disability), "Pilot",
    "Tier 1, % of closed", "about 20", pct(cl$tier == "T1"), "Pilot case review",
    "Tier 2, % of closed", "about 17", pct(cl$tier == "T2"), "Pilot case review",
    "Tier 3, % of closed", "about 27", pct(cl$tier == "T3"), "Pilot case review",
    "Tier 4, % of closed", "about 36", pct(cl$tier == "T4"), "Pilot case review",
    "Tier 4, % of all engagements", "higher (about 45)", pct(e$tier_true == "T4"), "Pilot: Tier 4 largest overall",
    "Positive exits, % of closed", "about 60", pct(cl$positive_exit), "Pilot: 12 of 20",
    "Mediation used, %", "35", pct(e$strat_mediation), "Pilot",
    "Temporary housing solution, %", "33", pct(e$strat_temp_housing), "Pilot",
    "Referral, %", "18", pct(e$strat_referral), "Pilot",
    "Financial assistance, %", "14", pct(e$strat_financial), "Pilot",
    "Landlord negotiation, %", "12", pct(e$strat_landlord), "Pilot",
    "Returns within 12 months, Tier 1-2 resolutions, %", pct_t(100 * targets$return_12m), pct(e$returned_12m), "SPM 2, median comparable CoC",
    "Black, %", pct_t(100 * demo$race[["Black"]]), pct(e$race == "Black"), "2024 PIT, comparable CoCs",
    "Hispanic/Latina/o, %", pct_t(100 * demo$race[["Hispanic/Latina/o"]]), pct(e$race == "Hispanic/Latina/o"), "2024 PIT, comparable CoCs",
    "Women, %", pct_t(100 * demo$gender[["Woman"]]), pct(e$gender == "Woman"), "2024 PIT, comparable CoCs",
    "First-time entries per month, before launch", "about 68",
      as.character(round(mean(sim$monthly$first_time_entries[!sim$monthly$post]))), "SPM 5, median CoC (815/yr)"
  )
}

# Noise and the planted effect only make sense across many draws.
check_many <- function(n = 200, effect = "early") {
  map_dfr(seq_len(n), function(s) {
    sim <- simulate_riverbend("A", effect, seed = s)
    m <- sim$monthly
    pre <- m$first_time_entries[!m$post]
    tibble(seed = s,
           cv_pre = sd(pre) / mean(pre),
           # Share of would-be first-time entries (after launch) that HPS prevented
           prevented_share = {
             pp <- sim$people |> filter(post, prior_hmis == 0)
             sum(pp$prevented) / sum(pp$would_enter) },
           per100 = sim$truth$prevented_per_100_engaged)
  })
}

if (sys.nframe() == 0) {
  one <- check_one(simulate_riverbend("A", "early", seed = 2026))
  write_csv(one, file.path(paths$tables, "calibration_world_A.csv"))
  print(as.data.frame(one), right = FALSE)

  for (ef in c("early", "full")) {
    many <- check_many(200, ef)
    cat(sprintf("\n%s implementation, 200 draws: month-to-month noise in first-time entries %.0f%%; first-time entries prevented %.1f%% (planted %.0f%%); %.1f prevented per 100 engaged\n",
                ef, 100 * mean(many$cv_pre), 100 * mean(many$prevented_share),
                100 * targets$effect_drop[ef], mean(many$per100)))
  }
}

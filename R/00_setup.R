# =============================================================================
# 00_setup.R
# Packages, folder paths, and the calibration targets every other script uses.
# Run scripts from the project root (the folder that holds R/, docs/, ...).
# =============================================================================

pkgs <- c("dplyr", "tidyr", "readr", "purrr", "stringr", "ggplot2", "MASS",
          "lme4", "survival", "broom")
missing <- pkgs[!vapply(pkgs, requireNamespace, logical(1), quietly = TRUE)]
if (length(missing) > 0) install.packages(missing)
suppressPackageStartupMessages({
  library(dplyr); library(tidyr); library(readr); library(purrr)
  library(stringr); library(ggplot2)
})
select <- dplyr::select   # MASS also has a select(); make sure dplyr's wins

paths <- list(data = "data", figs = "output/figures", tables = "output/tables")
invisible(lapply(paths, dir.create, recursive = TRUE, showWarnings = FALSE))

# ---- Calibration targets ----------------------------------------------------
# Where each number comes from is documented in docs/design.md, section 3.
# Riverbend is sized at the MEDIAN of HUD's "other urban / smaller city" CoCs
# (FY2022-2024 public SPM data): ~815 first-time homeless a year (SPM 5) and
# ~1,250 people served in ES/SH/TH (SPM 3).
targets <- list(
  months_pre        = 24,     # history before launch (from existing HMIS)
  months_post       = 12,     # first operating year
  contacts_per_month = 139,   # people at the front door (~5,000 over 36 months)
  first_time_per_month = 68,  # first-time shelter entries before launch (815 / 12)
  prior_hmis        = 0.32,   # pilot: 44 of 139
  engage_rate       = 0.96,   # share of front-door contacts who get an HPS conversation
  close_rate        = 0.85,   # engagements closed within 90 days (vs. left open)
  tier_closed       = c(T1 = 0.20, T2 = 0.17, T3 = 0.27, T4 = 0.36),  # pilot case review
  strategies        = c(mediation = .35, temp_housing = .33, referral = .18,
                        financial = .14, landlord = .12, transport = .03), # pilot
  disability        = 0.76,   # pilot
  veteran           = 0.07,   # pilot
  # Planted HPS effect on first-time shelter entries (docs/design.md):
  effect_drop       = c(early = 0.05, full = 0.11, none = 0),
  # Comparison CoC for the inflow ITS (ASSUMED): a neighbouring CoC of the same
  # size, no HPS, sharing part of Riverbend's month-to-month shocks.
  comp_shared       = 0.5,    # correlation of its monthly shock with Riverbend's
  comp_noise_sd     = 0.15    # log-scale shock SD (plus Poisson noise -> ~20%)
)

# Demographics and return rates for a TYPICAL comparable CoC, from public HUD
# data (2024 PIT; SPM 2 for FY2022-2024), built by R/calibrate_from_hud.R.
# Earlier drafts used the pilot cohort's demographics; those describe one
# pilot site, not a typical CoC.
hud_cal <- read_csv("data/hud_calibration.csv", show_col_types = FALSE)
from_hud <- function(g) with(hud_cal[hud_cal$group == g, ], setNames(value, level))
demo <- list(gender = from_hud("gender"), race = from_hud("race"), age = from_hud("age"))
targets$return_12m <- from_hud("returns")[["12 months"]]   # ~11%: people exiting to housing who return within a year

# Four anchor agencies and their Community Support Specialists (CSS).
agencies <- tibble(
  agency  = c("Anchor A", "Anchor B", "Anchor C", "Anchor D"),
  county  = c("North County", "North County", "South County", "South County"),
  share   = c(.35, .25, .25, .15),
  n_css   = c(4, 3, 3, 2)
)

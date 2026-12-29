# Runs the whole study in order, from the project root.
# Each script runs in its own R session (Rscript), because several scripts
# only run their main block when called directly.
#
# Quick check: set QUICK <- TRUE for small draw counts (a few minutes).
# Full run: QUICK <- FALSE. On 4 cores the Monte Carlo takes about 6-15 minutes
# and the sensitivity analyses about 30-90 minutes. On Windows set
# HPS_MC_CORES=1, which is much slower.

QUICK <- FALSE

run <- function(script, ...) {
  env <- c(...)
  cat("\n==== ", script, if (length(env)) paste0(" [", paste(env, collapse = " "), "]"), "\n", sep = "")
  status <- system2("Rscript", file.path("R", script), env = env)
  if (status != 0) stop(script, " failed")
}

# 1. Build the illustrative CoC for every world (one draw each, seed 2026)
run("01_simulate.R", "HPS_WORLDS=A,B,C,D,E,F,Fc,G,H")
run("02_check_calibration.R")
run("03_fit_check.R", paste0("HPS_FIT_DRAWS=", if (QUICK) 50 else 500))

# 2. Learning questions on the illustrative draw (World A, plus the worlds where each matters)
run("04_lq1_fidelity.R", "HPS_WORLD=A")
run("05_lq2_resolution.R", "HPS_WORLD=A")
run("06_lq3_durability.R", "HPS_WORLD=A")
run("06_lq3_durability.R", "HPS_WORLD=E")
run("07_lq4_equity.R", "HPS_WORLD=A")
run("07_lq4_equity.R", "HPS_WORLD=H")
run("08_lq5_inflow.R", "HPS_WORLD=A", paste0("HPS_POWER_DRAWS=", if (QUICK) 30 else 300))
run("10_lq6_review.R", "HPS_WORLD=F")
run("10_lq6_review.R", "HPS_WORLD=Fc")

# 3. Diagnostic read for each world's illustrative draw
for (w in c("A", "B", "C", "D", "E", "F", "Fc", "G", "H")) run("09_diagnosis.R", paste0("HPS_WORLD=", w))

# 4. Monte Carlo: diagnostic accuracy and inflow performance, years 1 and 2
run("12_monte_carlo.R", paste0("HPS_MC_B=", if (QUICK) 50 else 1000))

# 5. Sensitivity analyses and the returns power check (plan fixed in advance in
#    docs/sensitivity_plan.md). The longest step: about 30-40 minutes on a
#    recent Mac with 4 cores, longer on older machines.
run("13_sensitivity.R", paste0("HPS_SENS_B=", if (QUICK) 20 else 1000))

# Quick diagnostic-accuracy check (before the full Monte Carlo).
# For each world, simulate N Riverbends, run the diagnostic read (R/09), and
# tabulate planted vs diagnosed first break.
# Env: HPS_CHECK_DRAWS (default 100). About 4-5 minutes for 100 draws x 9 worlds.

source("R/00_setup.R"); source("R/01_simulate.R")
n_draws <- as.integer(Sys.getenv("HPS_CHECK_DRAWS", "100"))
worlds  <- c("A", "B", "C", "D", "E", "F", "Fc", "G", "H")
Sys.setenv(HPS_WORLD = "tmp"); out <- list()
for (w in worlds) for (s in seq_len(n_draws)) {
  sim <- simulate_riverbend(w, "early", seed = 70000 + s)
  write_csv(sim$people,  file.path(paths$data, "riverbend_world_tmp_people.csv"))
  write_csv(sim$monthly, file.path(paths$data, "riverbend_world_tmp_monthly.csv"))
  write_csv(tibble(world = "tmp", acts_on_flags = sim$params$governance_acts),
            file.path(paths$data, "riverbend_world_tmp_governance.csv"))
  invisible(capture.output(source("R/09_diagnosis.R")))
  out[[length(out) + 1]] <- tibble(world = w, diagnosed = ifelse(is.na(first), "none", first))
}
tab <- bind_rows(out) |> count(world, diagnosed) |>
  pivot_wider(names_from = diagnosed, values_from = n, values_fill = 0)
print(tab, width = 160)
write_csv(tab, file.path(paths$tables, "diagnostic_check.csv"))
invisible(file.remove(list.files(paths$data, "_tmp_", full.names = TRUE),
                      list.files(paths$tables, "_tmp", full.names = TRUE)))

# LQ6. Does the system learn?
# Builds the quarterly review record: finding -> change -> re-measure.
#
# Each quarter, every agency's fidelity (3 of 4 conditions) is compared with
# its own Q1 baseline. A flag is raised when it is below baseline by more than
# chance (one-sided z < -1.96) or a condition falls below the 70% floor.
# The governance log says whether the review assigned a change. The next
# quarter's re-measure shows whether the problem is gone.
#
# The loop is NOT closed when a flag is still there at the re-measure and no
# change was assigned. Once a unit is flagged, the problem counts as persisting
# if the next quarter is still below baseline at z < -1.28 (a lower bar than
# the first flag, since recovery is what has to be shown). (A change that was assigned but has not worked yet is
# "loop working, problem persists" - a layer 3 matter, not layer 5.)
#
# Input:  data/riverbend_world_<W>_people.csv, _governance.csv
# Output: output/tables/lq6_review_<W>.csv
# Env:    HPS_WORLD (default A)

source("R/00_setup.R")
world <- Sys.getenv("HPS_WORLD", "A")
p <- read_csv(file.path(paths$data, sprintf("riverbend_world_%s_people.csv", world)),
              show_col_types = FALSE)
gov <- read_csv(file.path(paths$data, sprintf("riverbend_world_%s_governance.csv", world)),
                show_col_types = FALSE)

review_record <- function(p, acts) {
  e <- p |> filter(engaged == 1) |>
    mutate(fid3 = est_path_doc + strengths_doc + housing_anchored + fields_complete >= 3,
           quarter = ceiling(month / 3))
  base <- e |> filter(quarter == 1) |> group_by(agency) |> summarise(b = mean(fid3), nb = n())
  q <- e |> group_by(agency, quarter) |>
    summarise(n = n(), rate = mean(fid3),
              min_cond = min(mean(est_path_doc), mean(strengths_doc),
                             mean(housing_anchored), mean(fields_complete)), .groups = "drop") |>
    left_join(base, by = "agency") |>
    mutate(pp = (rate * n + b * nb) / (n + nb),
           z = (rate - b) / sqrt(pp * (1 - pp) * (1 / n + 1 / nb)),
           flag = quarter > 1 & (z < -1.96 | min_cond < 0.70))
  q |> arrange(agency, quarter) |> group_by(agency) |>
    mutate(change_assigned = ifelse(flag, ifelse(acts, "Coaching and caseload review assigned",
                                                 "Noted; no change assigned"), NA),
           # Once flagged, the burden is on showing recovery: the problem
           # "persists" if the re-measure is still below baseline at z < -1.28.
           remeasure_flag = lead(z) < -1.28,
           loop = case_when(!flag ~ NA_character_,
                            is.na(remeasure_flag) ~ "Re-measure due next quarter",
                            !remeasure_flag ~ "Closed: problem gone at re-measure",
                            acts ~ "Change made, problem persists (capacity question)",
                            TRUE ~ "NOT closed: flagged, no change, problem persists")) |>
    ungroup() |> select(agency, quarter, n, baseline = b, rate, z, flag, change_assigned, remeasure_flag, loop)
}

if (sys.nframe() == 0) {
  rr <- review_record(p, gov$acts_on_flags)
  cat(sprintf("World %s: quarterly review record (fidelity vs each agency's Q1 baseline)\n\n", world))
  print(rr |> filter(quarter > 1) |>
          mutate(across(c(baseline, rate), ~ round(100 * .x)), z = round(z, 2)) |>
          select(-remeasure_flag), n = Inf, width = 140)
  write_csv(rr, file.path(paths$tables, sprintf("lq6_review_%s.csv", world)))
  truth <- p |> filter(engaged == 1) |> mutate(quarter = ceiling(month / 3)) |>
    group_by(agency, quarter) |> summarise(true_fid = round(100 * mean(fidelity)), .groups = "drop") |>
    pivot_wider(names_from = quarter, names_prefix = "Q", values_from = true_fid)
  cat("\nAnswer key, true fidelity by quarter (hidden in real data):\n"); print(truth)
}

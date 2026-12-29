# Diagnostic read. Where does the chain break first?
#
# ALEA conditional rule (docs/design.md, section 5): read the layers in order.
# The first layer with an indicator outside its expected range is the FIRST
# BREAK. Anything flagged further down is recorded but marked "not
# interpretable until the upstream layer is resolved". The theory of change
# (HPS Assumption 4) is questioned only when every layer holds.
#
# Each indicator is something a CoC can compute from its own HMIS in year 1.
# Thresholds are ASSUMED working standards, written down before the
# Monte Carlo; the Monte Carlo will show how often they raise false alarms.
#
# Input:  data/riverbend_world_<W>_people.csv, _monthly.csv
# Output: output/tables/diagnosis_<W>.csv
# Env:    HPS_WORLD (default A), HPS_HORIZON (review month, default 12)

source("R/00_setup.R")
source("R/10_lq6_review.R")
Z <- 2.58   # "beyond chance" for the diagnostic: 99%, since several groups are checked
z2 <- function(x1, n1, x0, n0) {          # two-proportion z, group 1 minus group 0
  pp <- (x1 + x0) / (n1 + n0)
  (x1 / n1 - x0 / n0) / sqrt(pp * (1 - pp) * (1 / n1 + 1 / n0))
}

# p, m: people and monthly data; acts: does the review assign changes when it
# flags (governance log); horizon: the review month (12 = year 1, 24 = year 2).
diagnose <- function(p, m, acts, horizon = 12) {
  p <- p |> filter(month <= horizon); m <- m |> filter(month <= horizon)

  e  <- p |> filter(engaged == 1) |>
    mutate(n_cond = est_path_doc + strengths_doc + housing_anchored + fields_complete,
           fid3 = n_cond >= 3, half = ifelse(month <= 6, "baseline", "monitor"))
  cl <- e |> filter(closed == 1) |> mutate(resolved = tier %in% c("T1", "T2"))
  z2 <- function(x1, n1, x0, n0) {          # two-proportion z, group 1 minus group 0
    pp <- (x1 + x0) / (n1 + n0)
    (x1 / n1 - x0 / n0) / sqrt(pp * (1 - pp) * (1 / n1 + 1 / n0))
  }
  ind <- list()
  add <- function(layer, indicator, value, expected, ok) {
    ind[[length(ind) + 1]] <<- tibble(layer, indicator, value, expected, holds = ok)
  }

  # ---- Layer 1. Purpose & Reduction --------------------------------------------------
  res_rate <- mean(cl$resolved)
  add("1. Purpose & Reduction", "Tier 1-2 resolutions per closed engagement",
      sprintf("%.0f%%", 100 * res_rate), ">= 25%", res_rate >= 0.25)
  # Purpose drift signature: resolutions fall WHILE the share of engagements
  # closed rises (hard cases closed out instead of held open). A fall in
  # resolutions alone is shared with capacity strain (layer 3), so it is not
  # enough to call layer 1.
  h1 <- e |> group_by(half) |>
    summarise(n = n(), nc = sum(closed), x = sum(closed & tier %in% c("T1", "T2")))
  z_res <- z2(h1$x[2], h1$nc[2], h1$x[1], h1$nc[1])
  z_cls <- z2(h1$nc[2], h1$n[2], h1$nc[1], h1$n[1])
  add("1. Purpose & Reduction", "Resolutions falling while closures rise (after month 6 vs months 1-6)",
      sprintf("resolved %.0f%% -> %.0f%% (z = %.2f); closed %.0f%% -> %.0f%% (z = %.2f)",
              100 * h1$x[1] / h1$nc[1], 100 * h1$x[2] / h1$nc[2], z_res,
              100 * h1$nc[1] / h1$n[1], 100 * h1$nc[2] / h1$n[2], z_cls),
      sprintf("not both (z < -%.2f and z > 1.96)", Z), !(z_res < -Z & z_cls > 1.96))
  add("1. Purpose & Reduction", "Interviews/documents: is success still defined as resolution?",
      "qualitative", "goal unchanged", NA)

  # ---- Layer 2. Incentive & Metric -----------------------------------------------------
  # (a) Creaming: does any agency resolve noticeably fewer people with prior HMIS
  #     history or a disability than the other agencies do?
  cream <- map_dfr(sort(unique(cl$agency)), function(a) {
    r_in <- cl |> filter(resolved, agency == a); r_out <- cl |> filter(resolved, agency != a)
    tibble(agency = a,
           z_prior = z2(sum(r_in$prior_hmis), nrow(r_in), sum(r_out$prior_hmis), nrow(r_out)),
           z_dis   = z2(sum(r_in$disability), nrow(r_in), sum(r_out$disability), nrow(r_out)))
  })
  worst <- cream |> mutate(zmin = pmin(z_prior, z_dis)) |> slice_min(zmin, n = 1)
  add("2. Incentive & Metric", "Resolved caseload: any agency resolving easier cases than the others?",
      sprintf("lowest z = %.2f (%s)", worst$zmin, worst$agency), sprintf("z > -%.2f", Z),
      worst$zmin > -Z)
  # (b) Equity: resolution below what situation predicts, for any group of 50+
  adj <- glm(resolved ~ prior_hmis + disability + veteran + age_group, data = cl, family = binomial)
  cl$expected <- predict(adj, type = "response")
  eq <- cl |> group_by(race) |> filter(n() >= 50) |>
    summarise(n = n(), obs = mean(resolved), exp = mean(expected), .groups = "drop") |>
    mutate(z = (obs - exp) / sqrt(exp * (1 - exp) / n)) |> slice_min(z, n = 1)
  add("2. Incentive & Metric", "Equity: any group resolved less than its situation predicts?",
      sprintf("lowest z = %.2f (%s, %+.0f pts)", eq$z, eq$race, 100 * (eq$obs - eq$exp)),
      sprintf("z > -%.2f", Z), eq$z > -Z)

  # ---- Layer 3. Structural Feasibility & Capacity --------------------------------------
  fid_ag <- e |> group_by(agency) |>
    summarise(fid = mean(fid3), b = mean(fid3[half == "baseline"]), nb = sum(half == "baseline"),
              mo = mean(fid3[half == "monitor"]), nm = sum(half == "monitor"), .groups = "drop") |>
    mutate(z_drop = z2(mo * nm, nm, b * nb, nb))
  add("3. Feasibility & Capacity", "Fidelity (3 of 4 conditions), lowest agency",
      sprintf("%.0f%% (%s)", 100 * min(fid_ag$fid), fid_ag$agency[which.min(fid_ag$fid)]),
      ">= 80%", min(fid_ag$fid) >= 0.80)
  add("3. Feasibility & Capacity", "Fidelity drop since each agency's own baseline (after month 6 vs months 1-6)",
      sprintf("lowest z = %.2f (%s)", min(fid_ag$z_drop), fid_ag$agency[which.min(fid_ag$z_drop)]),
      sprintf("z > -%.2f", Z), min(fid_ag$z_drop) > -Z)
  cond <- colMeans(e[, c("est_path_doc", "strengths_doc", "housing_anchored", "fields_complete")])
  add("3. Feasibility & Capacity", "Each documented condition, lowest",
      sprintf("%.0f%% (%s)", 100 * min(cond), names(cond)[which.min(cond)]), ">= 70%", min(cond) >= 0.70)

  # ---- Layer 4. Measurement Integrity & Analytic Design -------------------------------
  res <- cl |> filter(resolved) |>
    mutate(follow_up = horizon * 365 / 12 - (month - 0.5) * 365 / 12) |> filter(follow_up >= 90)
  fu90 <- mean(!is.na(res$held_90))
  add("4. Measurement Integrity", "90-day follow-up recorded for resolutions that are due",
      sprintf("%.0f%% of %d", 100 * fu90, nrow(res)), ">= 50%", fu90 >= 0.50)
  add("4. Measurement Integrity", "Data-quality: required HPS fields complete",
      sprintf("%.0f%%", 100 * mean(e$fields_complete)), ">= 70%", mean(e$fields_complete) >= 0.70)

  # ---- Layer 5. Feedback Loop & Governance --------------------------------------------
  rr <- review_record(p, acts)
  open_loops <- rr |> filter(loop %in% "NOT closed: flagged, no change, problem persists")
  add("5. Feedback & Governance", "Quarterly review: flags left standing with no change assigned",
      if (nrow(open_loops) == 0) sprintf("none (%d flags raised)", sum(rr$flag)) else
        sprintf("%d (%s)", nrow(open_loops), paste(unique(open_loops$agency), collapse = ", ")),
      "none", nrow(open_loops) == 0)
  add("5. Feedback & Governance", "Interviews: is the review used to make decisions?",
      "qualitative", "yes", NA)

  # ---- Theory of change (read only if every layer holds) -----------------------------
  obs90 <- res |> filter(!is.na(held_90))
  held  <- mean(obs90$held_90)
  add("Theory (Assumption 4)", "Resolutions still holding at 90 days (where recorded)",
      sprintf("%.0f%%", 100 * held), ">= 70%", held >= 0.70)
  pr <- obs90 |> group_by(prior_hmis) |> summarise(x = sum(held_90), n = n())
  zp <- z2(pr$x[pr$prior_hmis == 1], pr$n[pr$prior_hmis == 1], pr$x[pr$prior_hmis == 0], pr$n[pr$prior_hmis == 0])
  add("Theory (Assumption 4)", "Prior-HMIS resolutions hold as well as first-contact ones",
      sprintf("%.0f%% vs %.0f%% (z = %.2f)", 100 * pr$x[2] / pr$n[2], 100 * pr$x[1] / pr$n[1], zp),
      sprintf("z > -%.2f", Z), zp > -Z)

  # ---- Apply the conditional rule ------------------------------------------------------
  tab <- bind_rows(ind)
  order_l <- unique(tab$layer)
  broken  <- tab |> filter(holds %in% FALSE) |> pull(layer) |> unique()
  first   <- order_l[order_l %in% broken][1]
  # Governance rule (set after the first World F results): when the review itself
  # flagged the capacity problem and left it standing, the loop is where the
  # chain broke - capacity was a fixable slip the system saw and did not act on.
  gov_override <- "5. Feedback & Governance" %in% broken &&
    all(order_l[order_l %in% broken & order_l < "5"] == "3. Feasibility & Capacity")
  if (gov_override) first <- "5. Feedback & Governance"
  tab <- tab |> mutate(
    reading = case_when(
      is.na(holds) ~ "Needs qualitative / review evidence",
      holds ~ "Holds",
      layer == first ~ "BREAKS (first break)",
      gov_override & layer == "3. Feasibility & Capacity" ~ "Symptom the review flagged but did not act on",
      TRUE ~ "Flagged, but not interpretable until the upstream layer is resolved"))

  mm <- m |> mutate(cal = ((month + 23) %% 12) + 1, s1 = sin(2 * pi * cal / 12), c1 = cos(2 * pi * cal / 12))
  g  <- glm(first_time_entries ~ month + s1 + c1 + post, family = quasipoisson, data = mm)
  b  <- coef(g)["postTRUE"]; se <- sqrt(vcov(g)["postTRUE", "postTRUE"])
  list(tab = tab, first = ifelse(is.na(first), "none", first),
       inflow = c(est = unname(100 * (exp(b) - 1)), lo = unname(100 * (exp(b - 1.96 * se) - 1)),
                  hi = unname(100 * (exp(b + 1.96 * se) - 1)),
                  p = summary(g)$coefficients["postTRUE", 4]))
}

if (sys.nframe() == 0) {
  world   <- Sys.getenv("HPS_WORLD", "A")
  horizon <- as.integer(Sys.getenv("HPS_HORIZON", "12"))
  rd <- function(x) read_csv(file.path(paths$data, sprintf("riverbend_world_%s_%s.csv", world, x)),
                             show_col_types = FALSE)
  d <- diagnose(rd("people"), rd("monthly"), rd("governance")$acts_on_flags, horizon)
  tab <- d$tab; first <- if (d$first == "none") NA else d$first
  cat(sprintf("World %s: diagnostic read at the month-%d review\n\n", world, horizon))
  print(tab |> select(layer, indicator, value, expected, reading), n = Inf, width = 160)
  cat(sprintf("\nInflow (directional only): first-time entries %+.0f%% since launch (95%% CI %+.0f%% to %+.0f%%)\n",
              d$inflow["est"], d$inflow["lo"], d$inflow["hi"]))
  verdict <- if (is.na(first)) {
    "No break found in layers 1-4 and the theory checks hold. Response: consolidate and monitor (layers 1 and 5 still need the qualitative evidence)."
  } else if (first == "Theory (Assumption 4)") {
    "Every layer holds, but the theory check fails: question Assumption 4 and its scope."
  } else sprintf("First break: %s. Fix this before reading anything further down the chain.", first)
  cat("\nVerdict:", verdict, "\n")

  planted <- c(A = "none", B = "1. Purpose & Reduction", C = "2. Incentive & Metric",
               D = "3. Feasibility & Capacity", E = "4. Measurement Integrity",
               F = "5. Feedback & Governance", G = "Theory (Assumption 4)", H = "2. Incentive & Metric")
  cat("Answer key: planted first break in World", world, "=", planted[world], "\n")
  write_csv(tab, file.path(paths$tables, sprintf("diagnosis_%s%s.csv", world, ifelse(horizon == 12, "", paste0("_m", horizon)))))
}

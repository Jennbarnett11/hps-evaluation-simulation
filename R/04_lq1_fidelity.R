# =============================================================================
# 04_lq1_fidelity.R
# Learning question 1: Is HPS delivered as designed, and where is it slipping?
# ALEA layers 3 (Structural Feasibility & Capacity) and 4 (Measurement Integrity).
#
# Uses only what a real CoC would have in HMIS: the four documentation
# indicators for the HPS conditions, agency, worker (CSS) and observable client
# characteristics. The simulation's hidden "fidelity" flag is NOT used here;
# it is the answer key, checked at the end.
#
#   1. Fidelity rate (all four conditions documented) by agency and quarter
#   2. Funnel check: which workers sit outside the range chance alone produces
#      (the same logic as the SRM620 funnel plot)
#   3. Multilevel logistic model: engagements within workers within agencies,
#      adjusting for client mix, to split variation into practice (agency,
#      worker) and population (client characteristics)
# Input: data/riverbend_world_A_people.csv (the illustrative draw, seed 2026)
# =============================================================================

source("R/00_setup.R")
suppressPackageStartupMessages(library(lme4))

world <- Sys.getenv("HPS_WORLD", "A")
p <- read_csv(file.path(paths$data, sprintf("riverbend_world_%s_people.csv", world)),
              show_col_types = FALSE)

e <- p |> filter(engaged == 1) |>
  mutate(n_cond   = est_path_doc + strengths_doc + housing_anchored + fields_complete,
         all_four = n_cond == 4,
         fid3     = n_cond >= 3,                 # fidelity definition: at least 3 of 4
         quarter  = paste0("Q", ceiling(month / 3)),
         period   = ifelse(month <= 6, "baseline", "monitor"))

# ---- 1. Fidelity by agency and quarter --------------------------------------
cond <- e |> summarise(
  `1 Establishment path documented` = mean(est_path_doc),
  `2 Strengths documented`          = mean(strengths_doc),
  `3 Housing-anchored plan`         = mean(housing_anchored),
  `4 Required fields complete`      = mean(fields_complete),
  `All four`                        = mean(all_four),
  `At least 3 of 4 (fidelity)`      = mean(fid3)) |>
  pivot_longer(everything(), names_to = "condition", values_to = "rate")
cat("CoC-wide, % of engagements meeting each documented condition:\n")
print(cond |> mutate(rate = round(100 * rate, 1)))

by_agency_q <- e |> group_by(agency, quarter) |>
  summarise(n = n(), fidelity = round(100 * mean(fid3), 1), .groups = "drop") |>
  pivot_wider(names_from = quarter, values_from = c(fidelity, n))
cat("\nFidelity (3 of 4 conditions), % by agency and quarter:\n")
print(by_agency_q |> select(agency, starts_with("fidelity")))
write_csv(by_agency_q, file.path(paths$tables, sprintf("lq1_fidelity_by_agency_quarter_%s.csv", world)))

# ---- 2. Funnel check by worker ---------------------------------------------
pbar <- mean(e$fid3)
workers <- e |> group_by(agency, css) |>
  summarise(n = n(), rate = mean(fid3), .groups = "drop") |>
  mutate(se = sqrt(pbar * (1 - pbar) / n),
         z  = (rate - pbar) / se,
         flag = case_when(z < -3.09 ~ "Below 99.8% limit",
                          z < -1.96 ~ "Below 95% limit (watch)",
                          TRUE ~ "Within range"))
cat("\nWorkers (CSS) by funnel check:\n")
print(count(workers, flag))
print(workers |> arrange(z) |> mutate(rate = round(100 * rate, 1), z = round(z, 2)) |>
        select(agency, css, n, rate, z, flag))
write_csv(workers, file.path(paths$tables, sprintf("lq1_worker_funnel_%s.csv", world)))

grid <- tibble(n = seq(min(workers$n), max(workers$n), length.out = 200)) |>
  mutate(se = sqrt(pbar * (1 - pbar) / n),
         lo95 = pbar - 1.96 * se, hi95 = pbar + 1.96 * se,
         lo998 = pbar - 3.09 * se, hi998 = pbar + 3.09 * se)
fig <- ggplot(workers, aes(n, rate)) +
  geom_line(data = grid, aes(n, lo95), linetype = "dashed", colour = "grey40") +
  geom_line(data = grid, aes(n, hi95), linetype = "dashed", colour = "grey40") +
  geom_line(data = grid, aes(n, lo998), colour = "grey30") +
  geom_line(data = grid, aes(n, hi998), colour = "grey30") +
  geom_hline(yintercept = pbar, colour = "grey60") +
  geom_point(aes(colour = agency), size = 2.5) +
  scale_y_continuous(labels = scales::percent) +
  labs(x = "HPS engagements in year 1 (per worker)", y = "Fidelity (3 of 4 conditions)",
       colour = NULL, title = sprintf("World %s: fidelity by worker", world),
       subtitle = "Dashed: 95% limits; solid: 99.8% limits around the CoC rate") +
  theme_minimal()
ggsave(file.path(paths$figs, sprintf("lq1_worker_funnel_%s.png", world)), fig, width = 7, height = 4.5, dpi = 200)

# ---- 3. Multilevel model: practice vs. population ---------------------------
# Client mix uses only what HMIS records (no latent "need").
m0 <- glmer(fid3 ~ 1 + (1 | agency/css), data = e, family = binomial)
m1 <- glmer(fid3 ~ prior_hmis + disability + veteran + age_group + (1 | agency/css),
            data = e, family = binomial)
vc <- as.data.frame(VarCorr(m1))
v_css <- vc$vcov[vc$grp == "css:agency"]; v_ag <- vc$vcov[vc$grp == "agency"]
tot <- v_css + v_ag + pi^2 / 3              # latent-scale total variance
cat("\nMultilevel model (engagements in workers in agencies), adjusted for client mix:\n")
cat(sprintf("  Share of variation between agencies: %.1f%%\n", 100 * v_ag / tot))
cat(sprintf("  Share of variation between workers (within agency): %.1f%%\n", 100 * v_css / tot))
cat("  Client characteristics (odds ratios):\n")
print(round(exp(fixef(m1))[-1], 2))
cat(sprintf("  Singular fit (variance estimated at zero): %s\n", isSingular(m1)))

# ---- 4. Fidelity monitor: each unit against its own baseline ---------------
# Baseline = months 1-6. Monitoring = months 7-12. A unit is flagged when its
# monitoring-period rate is below its own baseline by more than chance
# (one-sided two-proportion z, z < -1.96 watch, z < -3.09 act), or when any
# single condition falls below the 70% floor.
FLOOR <- .70
monitor <- function(d, unit) {
  d |> group_by(across(all_of(unit))) |>
    summarise(n_base = sum(period == "baseline"), n_mon = sum(period == "monitor"),
              base = mean(fid3[period == "baseline"]), mon = mean(fid3[period == "monitor"]),
              min_condition = min(mean(est_path_doc[period == "monitor"]), mean(strengths_doc[period == "monitor"]),
                                  mean(housing_anchored[period == "monitor"]), mean(fields_complete[period == "monitor"])),
              .groups = "drop") |>
    mutate(pp = (base * n_base + mon * n_mon) / (n_base + n_mon),
           z = (mon - base) / sqrt(pp * (1 - pp) * (1 / n_base + 1 / n_mon)),
           flag = case_when(z < -3.09 ~ "Act: dropped below own baseline",
                            min_condition < FLOOR ~ "Act: a condition below 70% floor",
                            z < -1.96 ~ "Watch: dropped below own baseline",
                            TRUE ~ "On track")) |>
    mutate(across(c(base, mon, min_condition), \(x) round(100 * x, 1)), z = round(z, 2)) |>
    select(-pp)
}
mon_ag <- monitor(e, "agency"); mon_w <- monitor(e, c("agency", "css"))
cat("\nFidelity monitor, agencies (baseline months 1-6 vs months 7-12):\n"); print(mon_ag)
cat("\nFidelity monitor, workers:\n"); print(count(mon_w, flag))
write_csv(bind_rows(mutate(mon_ag, level = "agency"), mutate(mon_w, level = "worker")),
          file.path(paths$tables, sprintf("lq1_fidelity_monitor_%s.csv", world)))

# ---- Answer key (not available to a real CoC) --------------------------------
truth <- e |> group_by(agency) |> summarise(true_fidelity = round(100 * mean(fidelity), 1))
cat("\nAnswer key, true fidelity by agency (hidden in real data):\n"); print(truth)

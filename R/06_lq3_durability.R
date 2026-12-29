# =============================================================================
# 06_lq3_durability.R
# Learning question 3: Do resolutions hold?  ALEA layer 4 (Measurement
# Integrity) and the theory of change (Assumption 4: a brief, focused
# intervention can produce a durable resolution).
#
# Tier 1-2 resolutions only. Two realities a CoC faces at its year-1 review:
#   * Follow-up calls are missed (about 20% at 30 days, 40% at 90 days).
#   * People resolved late in the year have not been followed for long, so
#     their 90-day and 12-month outcomes are not known yet (censoring).
#   1. Held at 30/60/90 days: complete cases vs. inverse-probability weighting
#      (IPW) for missed follow-up
#   2. Returns: Kaplan-Meier time to return with censoring at the review date,
#      vs. the naive "returned / resolved" count
#   3. Cox model: do people with prior HMIS history return sooner? (the
#      Assumption 4 check)
# Input: data/riverbend_world_<W>_people.csv
# =============================================================================

source("R/00_setup.R")
suppressPackageStartupMessages(library(survival))

world  <- Sys.getenv("HPS_WORLD", "A")
review <- as.numeric(Sys.getenv("HPS_REVIEW_DAY", "365"))   # year-1 review = day 365 after launch
p <- read_csv(file.path(paths$data, sprintf("riverbend_world_%s_people.csv", world)),
              show_col_types = FALSE)

r <- p |> filter(engaged == 1, closed == 1, tier %in% c("T1", "T2")) |>
  mutate(res_day   = (month - 0.5) * 365 / 12,                # resolution date (mid-month)
         follow_up = review - res_day,                        # days of follow-up available
         prior     = ifelse(prior_hmis == 1, "Prior HMIS", "First contact"))
cat("Tier 1-2 resolutions in year 1:", nrow(r), "\n")

# ---- 1. Held at 30 / 60 / 90 days ------------------------------------------------
held_tab <- map_dfr(c(30, 60, 90), function(d) {
  due <- r |> filter(follow_up >= d)                          # outcome is due by the review
  obs <- !is.na(due[[paste0("held_", d)]])
  # IPW: model the chance of a completed follow-up from what HMIS records
  fit <- glm(obs ~ tier + prior_hmis + agency, data = mutate(due, obs = obs), family = binomial)
  w   <- 1 / predict(fit, type = "response")
  y   <- due[[paste0("held_", d)]]
  tibble(day = d, n_due = nrow(due), followed_up = round(100 * mean(obs), 1),
         complete_case = round(100 * mean(y, na.rm = TRUE), 1),
         ipw           = round(100 * weighted.mean(y[obs], w[obs]), 1),
         truth         = round(100 * mean(due[[paste0("held_", d, "_true")]]), 1))
})
cat("\nResolutions still holding (% of those due), by follow-up day:\n"); print(held_tab)

# ---- 2. Returns within 12 months ----------------------------------------------------
r <- r |> mutate(
  event = as.integer(returned_12m == 1 & days_to_return <= pmin(follow_up, 365)),
  time  = ifelse(event == 1, days_to_return, pmin(follow_up, 365)))
naive <- mean(r$event)
km    <- survfit(Surv(time, event) ~ 1, data = r)
km12  <- 1 - summary(km, times = min(365, max(r$time)), extend = TRUE)$surv
truth_ret <- mean(r$returned_12m)
cat(sprintf("\nReturns within 12 months: naive count %.1f%%, Kaplan-Meier %.1f%% (estimate at day %d), truth %.1f%%\n",
            100 * naive, 100 * km12, round(min(365, max(r$time))), 100 * truth_ret))
cat("  Median follow-up available at the review:", round(median(r$follow_up)), "days\n")

# ---- 3. Assumption 4: do people with prior HMIS history return sooner? ------------
cox <- coxph(Surv(time, event) ~ prior_hmis + tier, data = r)
hr  <- summary(cox)$conf.int["prior_hmis", c(1, 3, 4)]
cat(sprintf("\nCox model, prior HMIS history: hazard ratio %.2f (95%% CI %.2f to %.2f)\n", hr[1], hr[2], hr[3]))
by_prior <- r |> group_by(prior) |>
  summarise(resolutions = n(), held_90_truth = round(100 * mean(held_90_true), 1),
            returned_truth = round(100 * mean(returned_12m), 1))
cat("  Answer key by prior history (hidden in real data):\n"); print(by_prior)

km_p <- survfit(Surv(time, event) ~ prior, data = r)
png(file.path(paths$figs, sprintf("lq3_returns_km_%s.png", world)), width = 1400, height = 900, res = 200)
plot(km_p, fun = "event", col = c("#2F4B7C", "#B5651D"), lwd = 2, xlab = "Days since resolution",
     ylab = "Returned to the homeless system", xlim = c(0, 365), ylim = c(0, .25),
     main = sprintf("World %s: returns after a Tier 1-2 resolution (year-1 review)", world))
legend("topleft", c("First contact", "Prior HMIS"), col = c("#2F4B7C", "#B5651D"), lwd = 2, bty = "n")
dev.off()
write_csv(held_tab, file.path(paths$tables, sprintf("lq3_held_%s.csv", world)))

# =============================================================================
# 05_lq2_resolution.R
# Learning question 2: Which situations does HPS resolve, and which strategies
# do the work?  ALEA layers 2 (Incentive & Metric Architecture) and 3 (Capacity).
#
# Closed engagements only (tier is read at closure).
#   1. Tier by prior HMIS history and by agency (descriptive)
#   2. Multinomial logistic regression of tier (reference: Tier 4) on what HMIS
#      records about the person, plus documented fidelity
#   3. Multilevel logistic regression of resolution (Tier 1-2) with workers
#      nested in agencies, and predicted resolution rates
#   4. Strategies by tier, and why "which strategy works" is not a causal
#      question this data can answer
# Input: data/riverbend_world_<W>_people.csv
# =============================================================================

source("R/00_setup.R")
suppressPackageStartupMessages({ library(lme4); library(nnet) })

world <- Sys.getenv("HPS_WORLD", "A")
p <- read_csv(file.path(paths$data, sprintf("riverbend_world_%s_people.csv", world)),
              show_col_types = FALSE)
cl <- p |> filter(engaged == 1, closed == 1) |>
  mutate(fid3     = (est_path_doc + strengths_doc + housing_anchored + fields_complete) >= 3,
         resolved = tier %in% c("T1", "T2"),
         tier     = relevel(factor(tier), ref = "T4"),
         prior    = factor(ifelse(prior_hmis == 1, "Prior HMIS", "First contact"),
                           levels = c("First contact", "Prior HMIS")))

# ---- 1. Descriptive ----------------------------------------------------------
tab_prior <- cl |> count(prior, tier) |> group_by(prior) |>
  mutate(pct = round(100 * n / sum(n), 1)) |> select(-n) |>
  pivot_wider(names_from = tier, values_from = pct)
cat("Tier at closure (% of closed), by prior HMIS history:\n"); print(tab_prior)
tab_ag <- cl |> group_by(agency) |> summarise(closed = n(), resolved_pct = round(100 * mean(resolved), 1))
cat("\nResolved (Tier 1-2), % of closed, by agency:\n"); print(tab_ag)

# ---- 2. Multinomial model ----------------------------------------------------
mn <- multinom(tier ~ prior + disability + veteran + age_group + fid3, data = cl, trace = FALSE)
co <- summary(mn)$coefficients; se <- summary(mn)$standard.errors
rrr <- function(v) tibble(tier = rownames(co), RRR = round(exp(co[, v]), 2),
                          lo = round(exp(co[, v] - 1.96 * se[, v]), 2),
                          hi = round(exp(co[, v] + 1.96 * se[, v]), 2))
cat("\nMultinomial model, relative risk vs Tier 4 (95% CI):\n")
cat("  Prior HMIS history:\n"); print(rrr("priorPrior HMIS"))
cat("  Disabling condition:\n"); print(rrr("disability"))
cat("  Fidelity documented (3 of 4):\n"); print(rrr("fid3TRUE"))

# ---- 3. Multilevel logistic: resolution --------------------------------------
ml <- glmer(resolved ~ prior + disability + veteran + age_group + fid3 + (1 | agency/css),
            data = cl, family = binomial)
ors <- exp(cbind(OR = fixef(ml), confint(ml, method = "Wald", parm = "beta_")))
cat("\nMultilevel logistic, odds of resolution (Tier 1-2):\n")
print(round(ors[c("priorPrior HMIS", "disability", "fid3TRUE"), ], 2))
vc <- as.data.frame(VarCorr(ml)); tot <- sum(vc$vcov) + pi^2 / 3
cat(sprintf("  Variation between agencies %.1f%%, between workers %.1f%%\n",
            100 * vc$vcov[vc$grp == "agency"] / tot, 100 * vc$vcov[vc$grp == "css:agency"] / tot))
pred <- cl |> mutate(p = predict(ml, type = "response")) |>
  group_by(prior) |> summarise(predicted_resolution = round(100 * mean(p), 1))
cat("  Predicted resolution rate:\n"); print(pred)

# ---- 4. Strategies -------------------------------------------------------------
strat <- cl |> group_by(tier) |>
  summarise(across(c(strat_mediation, strat_temp_housing, strat_referral, strat_financial, strat_landlord),
                   \(x) round(100 * mean(x), 0)), n = n()) |>
  rename_with(\(x) sub("strat_", "", x))
cat("\nStrategies used (% of closed engagements), by tier:\n"); print(strat)

# The tempting (wrong) analysis: regress resolution on strategies.
naive <- glm(resolved ~ strat_mediation + strat_financial + strat_landlord + strat_referral +
               strat_temp_housing, data = cl, family = binomial)
cat("\nNaive 'what works' model, odds of resolution by strategy used (NOT causal):\n")
print(round(exp(coef(naive))[-1], 2))
cat("  Strategies are chosen after the situation is understood, so these mostly\n",
    " describe which strategies go with which situations, not which ones cause resolution.\n")

write_csv(tab_prior, file.path(paths$tables, sprintf("lq2_tier_by_prior_%s.csv", world)))
write_csv(strat, file.path(paths$tables, sprintf("lq2_strategies_by_tier_%s.csv", world)))

# ---- Answer key ------------------------------------------------------------------
cat("\nAnswer key (simulation settings): prior HMIS lowers Tier 1 odds directly (-0.5 on the",
    "log scale) and through higher unmeasured need; fidelity raises Tier 1 (+0.6) and Tier 2",
    "(+0.5); strategies are assigned FROM the tier, so they have no causal effect on it.\n")

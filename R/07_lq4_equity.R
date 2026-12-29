# =============================================================================
# 07_lq4_equity.R
# Learning question 4: Is HPS equitable?  ALEA layers 2 (Incentive & Metric
# Architecture) and 4 (Measurement Integrity).
#
#   1. Access: who reaches HPS, compared with who comes to the front door
#   2. Outcomes: resolution (Tier 1-2) by race/ethnicity and gender, raw and
#      adjusted for what HMIS records, with funnel limits so small groups are
#      not over-read
#   3. Decomposition: how much of a gap is explained by differences in
#      situation (prior HMIS, disability, age) and how much is not
#   4. Durability: returns by group
# Input: data/riverbend_world_<W>_people.csv
# =============================================================================

source("R/00_setup.R")

world <- Sys.getenv("HPS_WORLD", "A")
p <- read_csv(file.path(paths$data, sprintf("riverbend_world_%s_people.csv", world)),
              show_col_types = FALSE)
post <- p |> filter(month >= 1)
cl <- post |> filter(engaged == 1, closed == 1) |> mutate(resolved = tier %in% c("T1", "T2"))

# ---- 1. Access ------------------------------------------------------------------
access <- post |> group_by(race) |>
  summarise(front_door = n(), engaged_pct = round(100 * mean(engaged), 1)) |>
  mutate(share_of_front_door = round(100 * front_door / sum(front_door), 1))
cat("Access: % of front-door contacts engaged in HPS, by race/ethnicity:\n"); print(access)

# ---- 2. Outcomes by group, with funnel limits ------------------------------------
adj_model <- glm(resolved ~ prior_hmis + disability + veteran + age_group, data = cl, family = binomial)
cl$expected <- predict(adj_model, type = "response")
pbar <- mean(cl$resolved)
grp_tab <- function(var) {
  cl |> group_by(group = .data[[var]]) |>
    summarise(closed = n(), resolved = mean(resolved), expected = mean(expected), .groups = "drop") |>
    mutate(gap_vs_expected = resolved - expected,
           z = gap_vs_expected / sqrt(expected * (1 - expected) / closed),
           read = case_when(closed < 50 ~ "Too few to read",
                            z < -3.09 ~ "Below expected: act",
                            z < -1.96 ~ "Below expected: watch",
                            z >  1.96 ~ "Above expected",
                            TRUE ~ "Within chance"),
           across(c(resolved, expected, gap_vs_expected), \(x) round(100 * x, 1)), z = round(z, 2))
}
eq_race <- grp_tab("race"); eq_gender <- grp_tab("gender")
cat("\nResolution (Tier 1-2) by race/ethnicity, observed vs expected given situation:\n"); print(eq_race)
cat("\nBy gender:\n"); print(eq_gender)

# ---- 3. Decomposition (Black vs White) ---------------------------------------------
# Expected gap from situation = predicted rate for Black clients using White
# clients' model, minus White clients' rate (Oaxaca-Blinder style for a binary outcome).
decomp <- function(a, b) {
  da <- filter(cl, race == a); db <- filter(cl, race == b)
  fit_b <- glm(resolved ~ prior_hmis + disability + veteran + age_group, data = db, family = binomial)
  raw <- mean(da$resolved) - mean(db$resolved)
  explained <- mean(predict(fit_b, newdata = da, type = "response")) - mean(db$resolved)
  tibble(comparison = paste(a, "vs", b), n_a = nrow(da), n_b = nrow(db),
         raw_gap = round(100 * raw, 1), explained_by_situation = round(100 * explained, 1),
         unexplained = round(100 * (raw - explained), 1))
}
dec <- bind_rows(decomp("Black", "White"), decomp("Hispanic/Latina/o", "White"))
cat("\nDecomposition of resolution gaps (percentage points):\n"); print(dec)

# ---- 4. Returns by group ---------------------------------------------------------------
ret <- cl |> filter(resolved) |> group_by(race) |>
  summarise(resolutions = n(), returned_12m_truth = round(100 * mean(returned_12m), 1))
cat("\nReturns within 12 months by race/ethnicity (full follow-up; small groups are noisy):\n"); print(ret)

write_csv(bind_rows(mutate(eq_race, dimension = "race"), mutate(eq_gender, dimension = "gender")),
          file.path(paths$tables, sprintf("lq4_equity_%s.csv", world)))
write_csv(dec, file.path(paths$tables, sprintf("lq4_decomposition_%s.csv", world)))

if (world == "H") {
  cat("\nAnswer key (World H): Black clients' odds of a Tier 1-2 resolution are cut by",
      "0.45 log-odds for the same situation (about 9 points). Every other true gap is zero;",
      "any other flag is chance. Black and AIAN clients also more often have prior HMIS",
      "history (assumed structural difference), which the 'explained' column picks up.\n")
} else {
  cat("\nAnswer key (World A): race never changes how HPS treats a person. Black and AIAN",
      "clients more often have prior HMIS history (assumed structural difference), so a",
      "small gap is 'explained by situation'; the true unexplained gap is zero.\n")
}

# =============================================================================
# 01_simulate.R
# Simulates one draw of "Riverbend Two-County CoC": every person who comes to
# a front door over 36 months (24 before HPS launches CoC-wide, 12 after),
# their HPS engagement, tier finding, follow-up, and whether they enter shelter
# or return to the system.
#
# THIS IS SIMULATED DATA. No real person, record, or quote is used. The
# numbers are calibrated to public HUD SPM data and to the pilot
# summary (see docs/design.md, section 3, and R/00_setup.R).
#
# Why simulate? Because the true cause of every result is known. Each
# "world" plants a different reason HPS outcomes could miss (docs/design.md,
# section 4), and the analysis is judged on whether it finds that reason.
#
# This file builds World A (HPS working as designed). Other worlds change
# the parameters returned by world_params() and are added one at a time.
# =============================================================================

source("R/00_setup.R")

# ---- World settings -----------------------------------------------------------
# Every world starts from World A and changes only what it plants.
# strength (sensitivity analysis S4): 1 = the planted problem at full size;
#   0.5 = each planted setting moved half way from World A's value.
# Two problems at once (S5): join worlds with "+", e.g. "D+E".
world_params <- function(world = "A", strength = 1) {
  base <- list(
    world = world,
    fidelity = c(`Anchor A` = .88, `Anchor B` = .88, `Anchor C` = .88, `Anchor D` = .88),
    # True tier shares among ALL engagements, and the chance each tier is closed
    # within 90 days. Tier 4 cases are left open more often, so the closed split
    # lands on the pilot case review (about 20 / 17 / 27 / 36).
    tier_all   = c(T1 = .18, T2 = .15, T3 = .24, T4 = .43),
    close_by_tier = c(T1 = .92, T2 = .92, T3 = .90, T4 = .75),
    # Chance a Tier 1-2 resolution has collapsed by day 90.
    collapse90 = c(T1 = .20, T2 = .15),
    collapse_prior_hmis_extra = .05,   # Assumption 4 holds: only a small gap
    # Chance a follow-up is recorded at 30 / 60 / 90 days (World A: built and staffed)
    followup_rate = c(d30 = .80, d60 = .70, d90 = .60),
    followup_depends_on_outcome = FALSE,
    followup_mult = c(held = 1.3, lost = 0.5),   # used when follow-up depends on the outcome
    # Structural differences (ASSUMED, all worlds): Black and American Indian/
    # Alaska Native clients are more likely to arrive with prior HMIS history,
    # reflecting structural racism in housing and prior system contact. Relative
    # risk 1.25 vs. other groups; overall prior-HMIS share stays at 32%.
    prior_rr = c(`American Indian/Alaska Native` = 1.25, Black = 1.25, `Hispanic/Latina/o` = 1,
                 Multiracial = 1, Other = 1, White = 1),
    # Practice gap (World H only): for the SAME situation, Black clients are
    # less likely to reach a Tier 1-2 resolution (log-odds penalty).
    equity_penalty = 0,
    # Purpose drift (World B only): success quietly becomes "engagements
    # completed". Conversations get shorter, fewer reach a Tier 1-2
    # resolution, and Tier 4 cases are closed faster instead of left open.
    # Log-odds penalty on Tiers 1-2 that ramps up from month 3 to month 8.
    drift_max = 0, drift_close_t4 = NA,
    # Creaming (World C only): one agency, paid on positive exits, steers
    # easier households to Tier 1-2 and routes complex ones (prior HMIS
    # history or high need) to Tier 4. Its quick resolutions hold less well.
    cream_agency = NA_character_,
    cream_collapse_extra = 0,
    cream_easy = 0, cream_complex = 0, cream_t4 = 0, cream_t4_close = NA,
    # Capacity strain (World D only): turnover and overload at two agencies
    # pull fidelity down from month 4 to month 9; a tightening rental market
    # makes Tier 2 (housing access) harder everywhere over the same months.
    strain_agencies = character(0),
    strain_fid_drop = 0,
    market_tier2_drop = 0,
    # Governance (World F): a fidelity slip at one agency from month 4 (Q2).
    # The Q2 review flags it. If the CoC acts (governance_acts = TRUE), the
    # agency's fidelity is restored from month 7; in World F nothing changes.
    # World "Fc" is the contrast: the same slip, with the loop closed.
    slip_agency = NA_character_, slip_drop = 0,
    governance_acts = TRUE
  )
  s <- strength
  mid <- function(a, b) if (s == 1) b else a + s * (b - a)   # World A value -> full planted value
  for (w in strsplit(world, "+", fixed = TRUE)[[1]]) {
    if (w == "A") next
    else if (w == "B") {          # Purpose drift: counting engagements, not resolutions
      base$drift_max <- 1.2 * s
      base$drift_close_t4 <- mid(.75, .95)  # Tier 4 closure rises with the drift
    } else if (w == "C") {        # Incentives: one agency rewarded on positive exits
      base$cream_agency <- "Anchor B"
      base$cream_collapse_extra <- .15 * s
      base$cream_easy <- .7 * s; base$cream_complex <- -1.0 * s; base$cream_t4 <- 1.0 * s
      base$cream_t4_close <- mid(.75, .40)
    } else if (w == "D") {        # Capacity: turnover, overload, rental market
      base$strain_agencies <- c("Anchor C", "Anchor D")
      base$strain_fid_drop <- .30 * s
      base$market_tier2_drop <- .8 * s
    } else if (w == "E") {        # Measurement: follow-up rarely recorded, and
      base$followup_rate <- mid(base$followup_rate, c(d30 = .40, d60 = .30, d90 = .25))  # mostly when it held
      base$followup_depends_on_outcome <- TRUE
      base$followup_mult <- c(held = mid(1, 1.3), lost = mid(1, 0.5))
    } else if (w %in% c("F", "Fc")) {  # Governance: flagged, then acted on (Fc) or not (F)
      base$slip_agency <- "Anchor A"
      base$slip_drop <- .25 * s
      base$governance_acts <- w == "Fc"
    } else if (w == "G") {        # Theory: Assumption 4 fails for people with
      base$collapse_prior_hmis_extra <- mid(.05, .40)   # prior HMIS history (brief resolutions collapse)
    } else if (w == "H") {        # Equity failure: unequal practice, unmeasured
      base$equity_penalty <- 0.45 * s
    } else stop("World ", w, " is not built yet. See docs/design.md, section 4.")
  }
  base
}

# ---- Helpers -------------------------------------------------------------------
# Bernoulli draws that skip missing probabilities (people not engaged).
rbin <- function(prob) {
  out <- rep(NA_integer_, length(prob)); ok <- !is.na(prob)
  out[ok] <- rbinom(sum(ok), 1, prob[ok]); out
}

draw_cat <- function(n, probs) {
  factor(sample(names(probs), n, replace = TRUE, prob = probs), levels = names(probs))
}

# ---- The simulation --------------------------------------------------------------
simulate_riverbend <- function(world = "A", effect = c("early", "full", "none"), seed = 1,
                               tier_uncertainty = FALSE, strength = 1, overrides = list()) {
  effect <- match.arg(effect)
  set.seed(seed)
  wp <- world_params(world, strength)
  wp[names(overrides)] <- overrides      # sensitivity analyses (R/13_sensitivity.R)
  tg <- targets

  # The pilot tier split rests on only 20 closed cases. With
  # tier_uncertainty = TRUE (used in the Monte Carlo), each run draws its own
  # closed-tier split from a Dirichlet distribution centred on the pilot
  # (counts of about 4 / 3.4 / 5.4 / 7.2 out of 20, plus 1), so results carry
  # that uncertainty instead of treating 20/17/27/36 as known.
  if (tier_uncertainty) {
    a <- 20 * tg$tier_closed + 1
    g <- rgamma(4, a); closed_share <- setNames(g / sum(g), names(tg$tier_closed))
    ta <- closed_share / wp$close_by_tier
    wp$tier_all <- ta / sum(ta)
  }

  # 1. Front-door contacts, month by month. Month 1 is the launch month;
  #    months -23 to 0 are history. Winter months run a little higher.
  months <- seq(-tg$months_pre + 1, tg$months_post)
  cal_month <- ((months + 23) %% 12) + 1                 # Jan = 1 for month -23
  season <- 1 + 0.08 * cos(2 * pi * (cal_month - 1) / 12) # peak in January
  n_by_month <- rpois(length(months), tg$contacts_per_month * season)
  # Month-level shock to shelter-entry risk: the "bounce" that is not HPS
  # (weather, an eviction wave, a shelter opening). Gives ~18% monthly noise
  # in first-time entries, matching the power analysis.
  month_shock <- rnorm(length(months), 0, 0.55)

  # Race-specific prior-HMIS probability, scaled so the overall share = target.
  rr <- wp$prior_rr[names(demo$race)]
  prior_p <- setNames(tg$prior_hmis * rr / sum(demo$race * rr), names(demo$race))

  p <- tibble(month = rep(months, n_by_month)) |>
    mutate(
      person_id = row_number(),
      post      = month >= 1,
      agency    = draw_cat(n(), setNames(agencies$share, agencies$agency)),
      gender    = draw_cat(n(), demo$gender),
      race      = draw_cat(n(), demo$race),
      age_group = draw_cat(n(), demo$age),
      prior_hmis = rbinom(n(), 1, prior_p[as.character(race)]),
      disability = rbinom(n(), 1, tg$disability),
      veteran    = rbinom(n(), 1, tg$veteran),
      # Latent housing need: higher with prior system contact and disability.
      need = rnorm(n()) + 0.5 * prior_hmis + 0.3 * disability
    ) |>
    left_join(agencies |> select(agency, county, n_css), by = "agency") |>
    mutate(css = paste0(agency, "-", ceiling(runif(n()) * n_css))) |>   # worker
    select(-n_css)

  # 2. Would this person enter shelter WITHOUT HPS? Intercept chosen so that,
  #    before launch, first-time entries average ~68 a month.
  shock <- month_shock[match(p$month, months)]
  noprior_share <- 1 - tg$prior_hmis
  target_p <- tg$first_time_per_month / (tg$contacts_per_month * noprior_share)
  b0 <- uniroot(function(b) mean(plogis(b + 0.6 * p$need[p$prior_hmis == 0] +
                                        shock[p$prior_hmis == 0])) - target_p,
                c(-5, 5))$root
  p <- p |> mutate(p_enter = plogis(b0 + 0.6 * need + shock),
                   would_enter = rbinom(n(), 1, p_enter))

  # 3. HPS engagement after launch.
  p <- p |> mutate(engaged = as.integer(post & rbinom(n(), 1, tg$engage_rate) == 1))
  e <- p$engaged == 1
  fid_p <- wp$fidelity[as.character(p$agency)]
  ramp_d <- pmin(1, pmax(0, (p$month - 3) / 6))          # World D strain: months 4-9
  fid_p <- fid_p - wp$strain_fid_drop * ramp_d * (p$agency %in% wp$strain_agencies)
  slip_on <- p$month >= 4 & (p$month <= 6 | !wp$governance_acts)       # World F / Fc
  fid_p <- fid_p - wp$slip_drop * slip_on * (p$agency %in% wp$slip_agency)
  p$fidelity <- ifelse(e, rbinom(nrow(p), 1, fid_p), NA)

  # 4. Tier finding. People with prior HMIS history resolve relationally less
  #    often (pilot); higher need and low fidelity push toward Tier 4.
  pen <- wp$equity_penalty * (p$race == "Black")
  lp_of <- function(f) cbind(
    T1 = log(wp$tier_all["T1"]) - 0.5 * p$prior_hmis - 0.3 * p$need + 0.6 * f - pen,
    T2 = log(wp$tier_all["T2"]) - 0.2 * p$need + 0.5 * f - pen,
    T3 = log(wp$tier_all["T3"]) + 0.3 * p$disability,
    T4 = log(wp$tier_all["T4"]) + 0.3 * p$need)
  # Re-centre intercepts so the overall shares match tier_all. In World D the
  # centring is done at the DESIGNED fidelity, so the strain's drop in fidelity
  # shows up in the tiers instead of being centred away.
  strain <- wp$strain_fid_drop > 0 || wp$slip_drop > 0
  lp <- if (strain) lp_of(wp$fidelity[as.character(p$agency)]) else lp_of(p$fidelity %in% 1)
  adj_tot <- 0
  for (k in 1:25) {
    pr <- exp(lp) / rowSums(exp(lp))
    adj <- log(wp$tier_all / colMeans(pr[e, , drop = FALSE]))
    lp <- sweep(lp, 2, adj, "+"); adj_tot <- adj_tot + adj
  }
  pr <- exp(lp) / rowSums(exp(lp))
  pr12_base <- pr[, "T1"] + pr[, "T2"]          # Tier 1-2 chance as designed
  if (strain) {
    lp <- sweep(lp_of(p$fidelity %in% 1), 2, adj_tot, "+")
    pr <- exp(lp) / rowSums(exp(lp))
  }
  if (wp$drift_max > 0) {                        # World B: drift ramps in, months 3-8
    d <- wp$drift_max * pmin(1, pmax(0, (p$month - 2) / 6))
    lp[, "T1"] <- lp[, "T1"] - d; lp[, "T2"] <- lp[, "T2"] - d
    pr <- exp(lp) / rowSums(exp(lp))
  }
  if (wp$market_tier2_drop > 0) {                # World D: rental market tightens
    lp[, "T2"] <- lp[, "T2"] - wp$market_tier2_drop * ramp_d
    pr <- exp(lp) / rowSums(exp(lp))
  }
  if (!is.na(wp$cream_agency)) {                 # World C: creaming at one agency
    at <- p$agency == wp$cream_agency
    complex <- p$prior_hmis == 1 | p$need > 1
    up   <- at * ifelse(complex, wp$cream_complex, wp$cream_easy)  # easy cases pushed to Tier 1-2
    lp[, "T1"] <- lp[, "T1"] + up; lp[, "T2"] <- lp[, "T2"] + up
    lp[, "T4"] <- lp[, "T4"] + at * complex * wp$cream_t4    # complex cases routed out
    pr <- exp(lp) / rowSums(exp(lp))
  }
  tier_draw <- apply(pr, 1, function(r) sample(names(wp$tier_all), 1, prob = r))
  p$tier_true <- ifelse(e, tier_draw, NA)
  close_p <- wp$close_by_tier[p$tier_true]
  if (!is.na(wp$drift_close_t4))                 # World B: hard cases closed out, not held open
    close_p <- ifelse(p$tier_true %in% "T4", close_p + (wp$drift_close_t4 - close_p) *
                        pmin(1, pmax(0, (p$month - 2) / 6)), close_p)
  if (!is.na(wp$cream_agency))                   # World C: Tier 4 cases left open or
    close_p <- ifelse(p$agency == wp$cream_agency & p$tier_true %in% "T4", wp$cream_t4_close, close_p)  # handed off, so they never count against its exits
  p$closed <- ifelse(e, rbin(close_p), NA)
  p$tier <- ifelse(p$closed %in% 1, p$tier_true, NA)   # tier is only read at closure

  # 5. Planted HPS effect: some Tier 1-2 resolutions prevent a shelter entry
  #    that would otherwise have happened. Prevention is likelier for
  #    higher-risk people (targeting evidence). q is set so first-time
  #    entries fall by the chosen drop, in expectation.
  t12 <- p$tier_true %in% c("T1", "T2")
  w   <- plogis(p$need)                                   # risk weight
  elig_ft <- p$post & p$prior_hmis == 0
  # q is what HPS-as-designed would need. Under drift (World B) it is set from
  # the pre-drift Tier 1-2 chances (Worlds B, C), so the planted break changes
  # how many are prevented.
  t12_q <- if (!all(strsplit(wp$world, "+", fixed = TRUE)[[1]] %in% c("A", "H"))) pr12_base else t12
  q <- tg$effect_drop[effect] * sum(p$p_enter[elig_ft]) /
       sum((p$p_enter * t12_q * w)[elig_ft])
  p <- p |> mutate(
    prevented = as.integer(would_enter == 1 & t12 & rbinom(n(), 1, pmin(1, q * w)) == 1),
    entered_shelter = as.integer(would_enter == 1 & prevented == 0),
    first_time_entry = as.integer(entered_shelter == 1 & prior_hmis == 0)
  )

  # 6. Strategies (multi-select), tied to the tier the conversation reaches.
  strat_p <- function(tier, s) {
    m <- c(mediation = c(T1 = .90, T2 = .15, T3 = .30, T4 = .15),
           temp_housing = c(T1 = .45, T2 = .20, T3 = .55, T4 = .25),
           referral = c(T1 = .05, T2 = .05, T3 = .25, T4 = .25),
           financial = c(T1 = .10, T2 = .60, T3 = .05, T4 = .02),
           landlord = c(T1 = .02, T2 = .65, T3 = .03, T4 = .01),
           transport = c(T1 = .06, T2 = .02, T3 = .03, T4 = .02))
    m[paste0(s, ".", tier)]
  }
  for (s in names(tg$strategies)) {
    p[[paste0("strat_", s)]] <- ifelse(e, rbin(strat_p(p$tier_true, s)), NA)
  }
  p <- p |> mutate(
    fa_amount = ifelse(strat_financial %in% 1, round(rlnorm(n(), log(600), 0.6)), NA),
    fund_type = case_when(strat_financial %in% 1 & tier_true == "T2" ~ "Housing access",
                          strat_financial %in% 1 ~ "Barrier removal"),
    fund_source = ifelse(strat_financial %in% 1,
                         ifelse(runif(n()) < .8, "HPS", "External"), NA)
  )

  # 7. Fidelity indicators recorded in HMIS (from the HPS Evaluation Framework).
  rec <- function(fid, hi, lo) rbin(ifelse(fid == 1, hi, lo))
  p <- p |> mutate(
    est_path_doc     = rec(fidelity, .90, .40),   # Condition 1
    strengths_doc    = rec(fidelity, .92, .45),   # Condition 2
    housing_anchored = rec(fidelity, .90, .50),   # Condition 3
    fields_complete  = rec(fidelity, .93, .55)    # Condition 4
  )

  # 8. Exit destination at closure.
  dest <- function(t) {
    u <- runif(length(t))
    case_when(
      t == "T1" ~ ifelse(u < .8, "Staying with family, permanent", "Staying with friends, permanent"),
      t == "T2" ~ ifelse(u < .8, "Rental, no ongoing subsidy", "Rental, with ongoing subsidy"),
      t == "T3" ~ ifelse(u < .85, "Rental, with ongoing subsidy / PSH", "Transitional housing"),
      t == "T4" ~ ifelse(u < .9, "Emergency shelter / hotel / host home", "Other or unknown"))
  }
  p$exit_destination <- ifelse(p$closed %in% 1, dest(p$tier), NA)
  p$positive_exit <- ifelse(p$closed %in% 1,
    as.integer(str_detect(p$exit_destination, "permanent|Rental")), NA)

  # 9. Durability of Tier 1-2 resolutions, and follow-up records.
  res <- p$closed %in% 1 & p$tier %in% c("T1", "T2")
  c90 <- wp$collapse90[ifelse(res, p$tier, "T1")] +
         wp$collapse_prior_hmis_extra * p$prior_hmis +
         wp$cream_collapse_extra * (p$agency %in% wp$cream_agency)
  rate <- -log(1 - c90) / 90                                  # exponential hazard
  p$collapse_day <- ifelse(res, rexp(nrow(p), rate), NA)
  for (d in c(30, 60, 90)) {
    held <- ifelse(res, as.integer(p$collapse_day > d), NA)
    fr   <- wp$followup_rate[paste0("d", d)]
    if (wp$followup_depends_on_outcome) fr <- fr * ifelse(held %in% 1, wp$followup_mult[["held"]], wp$followup_mult[["lost"]])
    got  <- ifelse(res, rbin(rep_len(pmin(1, fr), nrow(p))), NA)   # one draw per person
    p[[paste0("held_", d, "_true")]] <- held
    p[[paste0("held_", d)]] <- ifelse(got %in% 1, held, NA)    # what HMIS shows
  }
  # Return to the homeless system within 12 months (re-enrollment), for
  # Tier 1-2 resolutions. An arrangement that collapsed within 90 days is far
  # more likely to come back. The two rates are set so that, in World A,
  # about 11% return within a year: the median comparable CoC's SPM 2
  # 12-month return rate for people who exited to housing.
  collapsed90 <- p$collapse_day <= 90
  ret_p <- ifelse(collapsed90, .35, .05)
  p$returned_12m <- ifelse(res, rbin(ret_p), NA)
  p$days_to_return <- ifelse(p$returned_12m %in% 1,
                             ifelse(collapsed90, pmin(365, p$collapse_day + rexp(nrow(p), 1 / 30)),
                                    runif(nrow(p), 90, 365)), NA)

  monthly <- p |>
    group_by(month) |>
    summarise(contacts = n(), engaged = sum(engaged),
              first_time_entries = sum(first_time_entry),
              prevented_first_time = sum(prevented * (prior_hmis == 0)),
              prevented = sum(prevented), .groups = "drop") |>
    mutate(post = month >= 1)

  # Comparison series: a neighbouring CoC with no HPS whose monthly shock is
  # partly shared with Riverbend's (tg$comp_shared). Drawn last, so it does not
  # change any other part of the simulation.
  z <- tg$comp_shared * as.numeric(scale(month_shock)) +
       sqrt(1 - tg$comp_shared^2) * rnorm(length(months))
  lam <- tg$first_time_per_month * season * exp(tg$comp_noise_sd * z - tg$comp_noise_sd^2 / 2)
  monthly$comparison_entries <- rpois(length(months), lam)[match(monthly$month, months)]

  truth <- tibble(world = world, effect = effect, seed = seed,
                  planted_drop = tg$effect_drop[effect], q = q,
                  prevented_total = sum(p$prevented),
                  prevented_per_100_engaged = 100 * sum(p$prevented) / sum(p$engaged))

  list(people = p, monthly = monthly, truth = truth, params = wp)
}

if (sys.nframe() == 0) {
  for (w in strsplit(Sys.getenv("HPS_WORLDS", "A"), ",")[[1]]) {
    sim <- simulate_riverbend(w, "early", seed = 2026)
    write_csv(sim$people,  file.path(paths$data, sprintf("riverbend_world_%s_people.csv", w)))
    write_csv(sim$monthly, file.path(paths$data, sprintf("riverbend_world_%s_monthly.csv", w)))
    write_csv(sim$truth,   file.path(paths$data, sprintf("riverbend_world_%s_truth.csv", w)))
    # The CoC's own governance log: does the review assign a change when it flags?
    write_csv(tibble(world = w, acts_on_flags = sim$params$governance_acts),
              file.path(paths$data, sprintf("riverbend_world_%s_governance.csv", w)))
    message("World ", w, ": ", nrow(sim$people), " people, ",
            sum(sim$people$engaged), " HPS engagements")
  }
}

# What is real and what is assumed in the simulation

Every number that shapes simulated Riverbend has one of three sources:
- **HUD:** public HUD data for comparable CoCs, meaning HUD's "other urban / smaller city" group of 60 CoCs. Each CoC is weighted equally.
- **Pilot:** an aggregate summary of a 139-client Housing Problem Solving pilot at one site over five months.
- **Assumed:** a modeling choice, not checked against data.

The calibration check (`R/02_check_calibration.R`) shows the simulated values next to the HUD and pilot targets.

## Grounded in data

| Quantity | Value | Source |
|---|---|---|
| CoC size | About 815 first-time homeless a year (SPM 5), about 1,250 people served in ES/SH/TH (SPM 3) | HUD SPM, FY2022–2024, median comparable CoC |
| Front-door contacts | About 5,000 over 36 months | Derived from the CoC size above |
| Age, gender, race and ethnicity | For example: Black 36%, Hispanic/Latina/o 12%, women 37% | HUD 2024 PIT, mean across comparable CoCs (adults for age) |
| Returns within 12 months after a housing exit | About 11% (6 months: 7%; 24 months: 16%) | HUD SPM 2, all project types, FY2022–2024 median |
| Prior HMIS history | 32% | Pilot: 44 of 139 |
| Disabling condition | 76% | Pilot |
| Veterans | 7% | Pilot |
| Strategies used | Mediation 35%, temporary housing 33%, referral 18%, financial assistance 14%, landlord negotiation 12% | Pilot, 184 strategy instances |
| Positive exits | About 60% of closed engagements | Pilot: 12 of 20 exits |
| Tier split, closed engagements | About 20 / 17 / 27 / 36% | Pilot case review of **20** exits. The Monte Carlo draws the split from its uncertainty in each run; the 90% range for Tier 1 is about 8–34%. |
| Planted effect on first-time entries | 5% (early implementation) or 11% (full implementation) | NYC Homebase evidence: 10–20 fewer shelter entries per 100 enrolled, 5–11% community-level drops. The pilot's untrained start points to the low end. |
| Month-to-month noise in first-time entries | About 19% | Set to typical monthly variation in a CoC of this size |

## Assumed

| Assumption | Choice | Why, and what would change it |
|---|---|---|
| Anchor agencies | 4 agencies with 35 / 25 / 25 / 15% of contacts and 4 / 3 / 3 / 2 CSS staff | Invented to make a realistic two-county system. A real CoC would use its own access-point volumes. |
| Seasonality | Contacts about 8% higher in winter than in summer | Common pattern; not estimated. |
| Prior HMIS history by race | Black and AIAN clients 1.25 times as likely as others to have prior HMIS history; overall share kept at 32% | Stands in for documented structural differences in housing access. Not estimated; a real CoC would use its own HMIS. |
| Purpose drift (World B only) | From month 3 to month 8, Tier 1-2 log-odds fall by up to 1.2 (resolutions about 27% -> 14% of closures); Tier 4 closure rises from 75% to 95% over the same months | Stands in for a program that starts counting engagements completed instead of resolutions. Strength assumed; the Monte Carlo will also try a weaker drift. |
| Creaming (World C only) | At Anchor B, Tier 1-2 log-odds +0.7 for easier households and -1.0 for complex ones (prior HMIS or high need), Tier 4 +1.0 for complex; its Tier 4 cases closed only 40% of the time (left open or handed off); its resolutions collapse 15 points more often by day 90 | Stands in for an agency paid on positive exits. Strengths assumed. |
| Capacity strain (World D only) | Fidelity at Anchors C and D falls from 88% to 58% between months 4 and 9 (turnover, overload); Tier 2 log-odds fall by up to 0.8 everywhere over the same months (rental market) | Strengths assumed. Tier shares are centred at the designed fidelity so the drop shows up in outcomes. |
| Weak follow-up (World E only) | Follow-up recorded for 40 / 30 / 25% at 30 / 60 / 90 days, 1.3 times as often when the resolution held and half as often when it collapsed | Stands in for follow-up done informally, mostly with households that are easy to reach. Strengths assumed. |
| Governance slip (World F, contrast Fc) | Anchor A fidelity falls 25 points from month 4. The Q2 review flags it. In Fc the review assigns coaching and fidelity is restored from month 7; in F nothing is assigned and the slip continues | Stands in for a review that sees a problem and does not act. Size assumed. |
| Theory failure (World G only) | Tier 1-2 resolutions for people with prior HMIS history collapse by day 90 40 points more often (about 60% vs 20%) | Stands in for HPS Assumption 4 failing for this group. Size assumed. |
| Equity failure (World H only) | Black clients' log-odds of a Tier 1 or Tier 2 resolution reduced by 0.45 for the same situation (about 9 points) | Planted so the equity checks have a real, unexplained gap to find. Zero in every other world. |
| Comparison CoC (inflow check) | A neighbouring CoC of the same size with no HPS; its monthly ups and downs correlate 0.5 with Riverbend's | Invented. A real CoC would pick a neighbour and check how closely its history tracks. |
| Housing need | A bell-shaped score, higher with prior HMIS history and disability | Standard modeling choice. Real need would come from assessment data. |
| Who would enter shelter without HPS | Depends on need and a monthly shock; calibrated so first-time entries match SPM 5 | The size is grounded; the link to need is assumed. |
| Who HPS prevents | More likely for higher-need people | Follows the targeting literature (Shinn & Greer). The strength of the gradient is assumed. |
| Tier drivers | Prior HMIS history lowers Tier 1; higher need pushes toward Tier 4; disability raises Tier 3; fidelity raises Tiers 1–2 | Direction from the pilot and the HPS theory of change; strengths assumed. |
| Engagement and closure | 96% of front-door contacts engaged; Tier 4 left open more often (75% closed vs. about 91%) | Reflects full rollout with exit guidance; the pilot had none. |
| Fidelity indicators | 88% of engagements at fidelity in World A; documentation rates 90–93% at fidelity, 40–55% without | Assumed working levels for a trained workforce. |
| Durability | 15–20% of Tier 1–2 resolutions collapse by day 90, with steady risk over time | No data yet (the pilot had follow-up on 5 of 139). Chosen so 12-month returns match SPM 2. |
| Follow-up recorded | 80% / 70% / 60% at 30 / 60 / 90 days in World A | Assumes the follow-up mechanism is built and staffed. |
| Financial assistance amounts | Typical amount about $600, right-skewed | Plausible for barrier removal and move-in costs; not from data. |
| Exit destinations by tier | Tier 1 → family or friends; Tier 2 → unsubsidized rental (80%); Tier 3 → subsidized rental or PSH (85%); Tier 4 → shelter (90%) | Follows the tier definitions; shares assumed. |

## What this means for the results

The analysis is judged on whether it **recovers what was planted**. The assumed pieces shape *how hard* that is, not *what the answer is*. The Monte Carlo study reports results across many draws, including draws of the uncertain tier split. Where a result depends on an assumption, the write-up says so.

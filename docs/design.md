# From Good Intentions to Real Change: Using Evaluation to Learn What's Working and What to Fix

## An ALEA™ evaluation of Housing Problem Solving, using simulated data

*Design document. Jenn Barnett, Homelessness Response Lab*

## 1. Purpose

This project shows how a CoC can evaluate a newly launched Housing Problem Solving (HPS) program and, when outcomes fall short, locate **where** the program first breaks down. The headline number can look the same each time while the breaking point differs. It applies two frameworks:

- **ALEA™** (Apex Learning and Evaluation Architecture), the system-level frame. Its five conditional layers are purpose, incentives, capacity, measurement and governance. A miss can only be attributed to the intervention once every upstream layer holds.
- **The HPS evaluation sequence**, the program-level frame. Implementation fidelity is read before impact, and the theory of change is questioned only when fidelity holds and outcomes still miss.

Both frames make the same claim at different levels. The project tests whether an analysis built on them can **locate the first break**. It runs on simulated data where the planted problem is known.

**What a reader learns:** the same headline result can come from five different failures, and the evaluation design is what separates them.

## 2. What is public and what stays private

| Public (this repository) | Private (the author's implementation materials) |
|---|---|
| Simulated data and the code that generates it | Conversation field guide |
| Analysis code, outputs, and this design | Workflow and decision logic |
| Evaluation design options and the power analysis | Full data specification and HMIS build list |
| Qualitative protocol and codebook templates (planned) | Training design and CSS role materials |
| A short, credited summary of the HPS ideas used: the four tiers; the six practice conditions (regulated-state establishment, strengths-based stance, housing-focused framing, semi-structured documentation, living resource toolkit, trained skills); fidelity before impact | Agency-ready implementation architecture |

**Licensing:** code under MIT; written content under CC BY-NC 4.0. ALEA™ is credited as a trademark of Nobilis Rogue Inc.

## 3. The simulated CoC

- **Riverbend Two-County CoC.** Fictional, with mixed urban and rural areas. It is sized at the **median** of HUD's "other urban / smaller city" CoCs (61 CoCs, FY2022–2024 SPM data): about 815 first-time homeless a year (M5) and about 1,250 people served in ES, SH and TH (M3). That is a typical CoC, not a favorable one.
- **Launch:** HPS launches CoC-wide in a single month through **four anchor agencies** and a shared **resource website** that connects people to community resources.
- **Timeline:**
  - 24 months of pre-launch history, drawn from existing HMIS, so nobody waits for it.
  - 12 months after launch.
  - Implementation is monitored monthly and reviewed quarterly from month 1.
- **People:** each person who comes to a front door gets an HMIS-shaped record. It uses HMIS CSV conventions plus the HPS fields: establishment path, strengths, strategies, tier, fund type and source, 30/60/90-day follow-up, and re-enrollment within 12 months. Worker, agency, county and demographics are included.

**Calibration:**

| Quantity | Value used | Source |
|---|---|---|
| People at the front door | About 5,000 over 36 months | Scaled from M3 and M5 at the median |
| HPS engagements | About 1,600 in the first year (about 130 per month across the four anchors) | Pilot: 25–33 per month at one site |
| Tier 1–2 resolutions | About 600 in the first year | Follows from the tier split |
| Prior HMIS history | 32% | Pilot: 44 of 139 |
| Strategies | Mediation 35%, temporary housing 33%, referral 18%, financial assistance 14%, landlord negotiation 12% (multiple allowed; 74% use one strategy) | Pilot |
| Financial assistance | About 7% of engagements | Pilot: 10 of 139 |
| Positive exits | About 60% of exits | Pilot: 12 of 20 |
| Disabling condition | About 76% | Pilot |
| Tier split, closed engagements | Tier 1 about 20%, Tier 2 about 17%, Tier 3 about 27%, Tier 4 about 36% | Pilot case review of 20 exits |
| Tier split, all engagements | Tier 4 runs higher (about 45%), with a sensitivity check | Pilot: Tier 4 the largest group overall |
| Tier split uncertainty | Each run can draw the split from its uncertainty (20 reviewed cases), so Tier 1 ranges from about 8% to 34% | Dirichlet draw around the pilot split |
| Age, gender, race and ethnicity | Black 36%, Hispanic 12%, women 37%; full age bands in `data/hud_calibration.csv` | 2024 PIT, average of 60 comparable CoCs (`R/calibrate_from_hud.R`) |
| Returns to homelessness | About 11% within 12 months (7% at 6 months, 16% at 24) | SPM Measure 2, median comparable CoC, FY2022–24 |
| First-time shelter entries | About 68 per month before launch, with seasonality and realistic month-to-month noise | Median comparable CoC |
| True HPS effect on first-time entries | Two settings. **Early implementation:** about a 5% drop, roughly 3 prevented entries per 100 engaged. **Full implementation** (training, toolkit, resource website): about an 11% drop, roughly 6–8 per 100 engaged. Prevention is more likely for higher-risk people. | NYC Homebase evidence: 10–20 fewer entries per 100 enrolled; 5–11% community-level drops (Messeri, O'Flaherty & Goodman 2016). Pilot conditions point to the low end. |

## 4. Eight simulated worlds

Every world uses the same people, launch and analysis. Only the planted problem changes.

| World | ALEA layer that breaks first | What is planted | What the analysis should find |
|---|---|---|---|
| A | None | HPS works as designed | Fidelity holds and outcomes appear. Response: consolidate and monitor. |
| B | 1. Purpose & Reduction | Success is redefined as engagements completed, not resolutions | Mainly a **qualitative** finding: interviews and documents show the goal has drifted. Quantitatively, the data shows rising engagement counts and flat resolutions. |
| C | 2. Incentive & Metric | One agency, rewarded on positive exits, resolves easy cases and routes complex households to Tier 4 | Tier 1–2 rates rise at that agency, but the people it resolves shift toward lower need (lower prior HMIS share and lower disability rate) and returns climb. |
| D | 3. Feasibility & Capacity | Worker turnover and caseload overload at two agencies, plus a tightening rental market | Fidelity falls where caseloads rise. Tier 2 declines across all agencies. Context explains the miss. |
| E | 4. Measurement Integrity | Follow-up is recorded for few cases, and more often for resolutions that held | Naive durability looks strong. Correcting for missing follow-up shows the real rate. |
| F | 5. Feedback & Governance | The quarterly review flags drift, but nothing changes | The re-measure a quarter later shows the same pattern, so the loop is not closed. |
| G | None (all layers hold) | HPS Theory of Change **Assumption 4** fails for people with prior HMIS history: brief resolutions happen but collapse by 60–90 days | Only here is the theory itself in question. Response: refine the assumption and its scope. |
| H | 2. Incentive & Metric (equity is not part of the metric set; decided by the author) | HPS resolves Black clients less often for the same situation (0.45 lower log-odds of Tier 1–2, about 9 points) | The observed-vs-expected funnel flags Black clients below expected, and the decomposition shows the gap is mostly unexplained by situation. |

## 5. Learning questions and methods

These are run in every world.

| Question | Method | ALEA layers |
|---|---|---|
| 1. Is HPS delivered as designed, and where is it slipping? | Fidelity indicators by agency and worker; multilevel logistic models (engagements within workers within agencies) that split variation into practice and population | 3, 4 |
| 2. Which situations does HPS resolve, and which strategies do the work? | Multinomial or logistic regression of tier outcome on prior HMIS status, strategy and establishment path | 2, 3 |
| 3. Do resolutions hold? | Survival analysis of time to re-enrollment; durability at 30, 60 and 90 days, with inverse-probability weighting for missing follow-up | 4, theory |
| 4. Is it equitable? | Outcome gaps by race, ethnicity and gender, adjusted for situation, with a decomposition of explained and unexplained gaps | 2, 4 |
| 5. Is inflow moving? | Interrupted time series of first-time entries, with seasonality, plus a comparison series. A **power analysis** shows why a single CoC's inflow is directional, not proof. | 4 |
| 6. Does the system learn? | A finding, change and re-measure record for each quarterly review | 5 |

**Qualitative strand:**
- Interview protocols for the CoC director, board members, agency leads and CSS staff.
- Focus group guides for participants. These are templates only; no real data.
- A codebook organized by ALEA layer.
- A **joint display** that puts the qualitative and quantitative findings for each layer side by side.

Layers 1 and 5 rest mainly on the qualitative strand, and layers 2–4 mainly on the quantitative strand.

**The diagnostic rule** (ALEA conditional logic, made explicit in code): read the layers in order. The first layer whose indicators fall outside the expected range is reported as the first break. Findings further down the chain are recorded but marked "not interpretable until the upstream layer is resolved." Implemented in `R/09_diagnosis.R` with 13 indicators (thresholds assumed, "beyond chance" = z beyond 2.58). Layer 1 needs resolutions falling *and* closures rising, because falling resolutions alone are shared with capacity strain (a first version misread World D as layer 1 about a third of the time). Layer 5 reads the quarterly review record (`R/10_lq6_review.R`): a flag left standing at the next re-measure with no change assigned means the loop is not closed. Rule (a design decision made after early results): when the review itself flagged a capacity slip and did not act, the first break is layer 5, with layer 3 shown as the symptom. Check of 100 draws per world (year 1): A "no break" 87/100; B 100; C 100; D 94; E 91; F 96; Fc (same slip, loop closed) "no break" 86; G 91; H 56. Script: `R/11_diagnostic_check.R`.

## 6. Simulation study design

The simulation follows the same structure as the author's SRM620 study of HUD's returns scoring (Barnett, 2026): calibrate the data-generating mechanism to real data, check that it reproduces the real data, plan the study with ADEMP (Morris et al., 2019), validate the code against analytic results, report a Monte Carlo standard error with every estimate, and test whether the conclusions survive sensitivity analyses.

### 6.1 Study overview

The study proceeds in six steps. Steps 1–3 build and check the simulated CoC. Steps 4–6 answer the learning questions.

1. **Calibrate.** Size, demographics and returns come from HUD's public SPM and PIT data for the 60 comparable CoCs (`R/calibrate_from_hud.R`). HPS-specific quantities (tiers, strategies, positive exits) come from the pilot. Every number is labeled grounded or assumed in `docs/assumptions.md`.
2. **Generate.** `R/01_simulate.R` builds one Riverbend per world, with a planted truth.
3. **Check the fit.** Draw 500 Riverbends in World A and confirm that the real target falls inside the middle 95% of simulated values for each calibrated feature. This is the same check as Table 2 in SRM620, applied to the HUD targets and the pilot's figures.
4. **Monte Carlo.** Regenerate each world B times and run the core analysis on every copy.
5. **Validate.** Check the simulation against results that can be calculated by hand (below), and report the Monte Carlo standard error (MCSE) for every estimate.
6. **Sensitivity.** Repeat the key results under different assumptions.

### 6.2 ADEMP

| Element | This study |
|---|---|
| **Aims** | Evaluate whether a CoC using the ALEA sequence can (a) detect whether HPS is working, and (b) locate where the chain first breaks, using the data a CoC actually has in year 1 and year 2. Compare the methods proposed here with the simple readings boards usually make. |
| **Data-generating mechanism** | Riverbend Two-County CoC at the median of comparable CoCs (Section 3). Eight worlds (Section 4): World A with no break and seven with one planted break each (B–H), plus Fc, a contrast to World F with the same slip and the review loop closed. All diagnostic runs use the early effect (5%); World A is also run with no effect and with the full effect (11%) for the inflow checks. When the tier split is drawn from its uncertainty, each replication draws it from a Dirichlet distribution. |
| **Estimands** | The true reduction in first-time entries; the true tier rates and durability by prior-HMIS status; the true equity gap; and the planted first-break layer. |
| **Methods** | For inflow: (1) a simple before/after comparison, the way a board reads it; (2) an interrupted time series with seasonality; (3) an ITS with a comparison series. For practice and outcomes: the multilevel, multinomial, survival-with-IPW and decomposition models in Section 5. For diagnosis: the ALEA conditional rule, compared with reading each indicator on its own. |
| **Performance measures** | Bias, 95% interval coverage, power, false-alarm rate (a flag raised when nothing is wrong, i.e. Type I error), and diagnostic accuracy (planted against diagnosed first break, `mc_confusion.csv`). Each is reported with its MCSE, at 1 year and at 2 years. |
| **Conditions** | 9 worlds (A–H plus Fc) with the early effect, plus World A with no effect and with the full effect: 11 conditions, each read at 12 and 24 months after launch on the same simulated CoC. |
| **Replications** | B = 1,000 per condition, which keeps the MCSE at or below 1.6 points for any percentage; the plan is to raise B if a key comparison needs more precision. |

### 6.3 Validation against analytic results

- **Inflow false alarms (done).** With no effect planted, the false-alarm rate is about 3% (`mc_inflow.csv`), in line with a one-sided reading of a 5% test.
- **Returns power (done).** With a 5-point difference planted between two random halves of the Tier 1–2 resolutions, simulated power matches the two-proportion formula at the simulated group sizes: 37.6% vs. 37.1% in year 1 (about 243 per group) and 62.2% vs. 63.3% in year 2 (about 486 per group), both within 2 MCSE (`sens_returns_power.csv`).
- **Planted effect recovered.** The average prevented share across replications should equal the planted 5% or 11% within MCSE (done: 5.0% and 10.9–11.0% over 1,000 draws, `mc_inflow.csv`).

### 6.4 Sensitivity analyses

The settings and the correct answer for each test were written down before any results were seen (`docs/sensitivity_plan.md`), and the diagnostic rule and thresholds were not changed. `R/13_sensitivity.R`, B = 1,000 per condition, the same seeds as the main run. Full results: `output/tables/sens_accuracy.csv` and `sens_inflow.csv`.

**S1. Tier split drawn from its uncertainty.** Accuracy falls by about 5–20 points: A (no break) 82% / 78% (year 1 / year 2), D 82% / 75%, E–G about 86%, H 60% / 89%. Most new misses are false purpose (layer 1) reads. The layer 1 floor (Tier 1–2 resolutions at least 25% of closed engagements) is a fixed number set from the pilot split. When a CoC's true split has fewer Tier 1–2 cases, the floor fires even though nothing is wrong. **Lesson:** a CoC should set that floor from its own first-year baseline, as the framework already does for fidelity, not from the pilot.

**S2. Follow-up missing in a way related to the outcome.** Almost no change: every world is within 3 points of the main run, and only one is worse: G (theory) in year 1, 90% vs. 94%. Follow-up stayed above the 50% threshold, so layer 4 did not fire, and the theory check still caught most collapses.

**S3. CoC size.** At the 75th percentile (about 1,550 first-time homeless a year), the read is as good or better, and equity is found in 95% of year-one reviews. At the 25th percentile (about 490 a year), equity is found in only 31% of year-one reviews and 73% by year two, and the creaming and governance problems take longer to show (C 91%, F 88% in year 1, both 93–100% by year 2). One cost of size: in large CoCs, World A is read as a theory failure more often by year two (13%), because the small difference built into World A (prior-HMIS resolutions collapse 5 points more often) becomes statistically clear. The theory check tests for any difference, not for a difference big enough to matter. Inflow: false alarms stay at 3% or below at every size; power for the full 11% drop is 12% at the 25th percentile and 19–20% at the 75th; in small CoCs the estimate runs about 1.4 points too low.

**S4. Smaller problems.** The read needs a problem of roughly half to three-quarters of the planted size before it catches it reliably. At half size, year-one accuracy is 35% (B), 55% (C), 54% (D), 90% (E), 56% (F), 69% (G) and 9% (H), rising to 71–94% by year two except H (25%). At a quarter size most draws are read as "no break". Equity is the hardest: even at three-quarters size it is found in 30% of year-one and 72% of year-two reviews. When the read misses a smaller problem, it almost always says "no break" rather than naming the wrong layer.

**S5. Two problems at once** (correct answer: the planted problem earlier in the ALEA order).

| Pair | Correct answer | Year 1 | Year 2 | Names either problem (year 1) |
|---|---|---|---|---|
| B+D Purpose + capacity | Purpose | 100% | 100% | 100% |
| C+E Creaming + follow-up | Incentives | 100% | 100% | 100% |
| H+D Equity + capacity | Incentives (equity) | 58% | 92% | 100% |
| D+E Capacity + follow-up | Capacity | 95% | 95% | 95% |
| D+G Capacity + theory | Capacity | 95% | 95% | 95% |
| E+F Follow-up + governance | Measurement | **0%** | **0%** | **0%** |

Four pairs read as well as the single problems. H+D behaves like H alone: until the equity gap is clear, the read names capacity, the other real problem. **E+F fails completely:** the read names capacity (layer 3) in 95% of draws. The governance rule (a flagged capacity slip that the review left standing reads as layer 5) only applies when capacity is the only upstream break, so once measurement also breaks, the slip at Anchor A is read as a capacity problem. This was expected before the run (`docs/sensitivity_plan.md`) and is a real gap in the rule: a CoC reading these results would fix staffing at one agency and miss both the follow-up gap and the review that did not act. A revised rule should be tested on fresh draws in a later version, not tuned to these.

### 6.5 One illustrative CoC

Alongside the Monte Carlo, one draw per world is walked through the way a CoC would experience it, including the slower multilevel models. Monte Carlo does not make any one CoC's answer more certain. A real CoC gets one draw. The two together show what one CoC sees and how much to trust it.

### 6.6 Expected power at the median size (preliminary)

- **Inflow.** A 5% drop is about 3–4 people a month against roughly 19% month-to-month noise, so a single CoC detects it rarely. Checked in `R/08_lq5_inflow.R` (300 draws per level, World A): with no effect, false alarms run 2–3%; the early 5% drop is flagged only about 6% of the time and the full 11% drop 16–29% of the time, by any of the three readings. All three are unbiased on average. A comparison CoC barely helps, even one sharing 90% of Riverbend's monthly shocks. Inflow is reported as directional.
- **Returns.** Comparing two halves of the Tier 1–2 resolutions (about 240 per group after year 1, 490 after year 2), a 5-point difference is detected about 37% of the time after year 1 and about 63% after year 2 (validated in section 6.3).
- **Fidelity.** Implementation patterns are visible from the first quarter.

**The lesson**, which matches the SRM620 finding: one year of data from a typical CoC cannot separate a small real change from noise. It can, however, read implementation clearly. That is why the framework reads implementation first and treats year one as the baseline.

### 6.7 Monte Carlo results

`R/12_monte_carlo.R`, B = 1,000 per condition, the same simulated CoC read at month 12 and month 24, early effect. Diagnostic accuracy (% of draws where the diagnosed first break is the planted one; MCSE ≤ 1.5 points):

| World | Year 1 | Year 2 |
|---|---|---|
| A (no break) | 90.9 | 88.4 |
| B Purpose | 100 | 100 |
| C Incentives | 99.8 | 100 |
| D Capacity | 95.4 | 94.6 |
| E Measurement | 94.3 | 94.3 |
| F Governance | 94.7 | 94.5 |
| Fc (loop closed, no break) | 90.2 | 87.5 |
| G Theory | 94.2 | 94.3 |
| H Equity | 63.0 | 95.8 |

Most misses are chance flags upstream (usually layer 2, which checks several groups and agencies). Two rules were refined after early results, before the full run: the layer 1 check now requires resolutions to fall *and* closures to rise (a first version misread World D as layer 1 about a third of the time), and the governance rule for Worlds F and D was settled after the first F results. Equity needs a second year. Inflow (ITS with seasonality, World A): unbiased (within 0.5 points), 95% intervals cover 94%, false alarms 3%, power 7% for the early 5% drop and 16% for the full 11% drop, and a second year barely helps because the model has to separate a level drop from a slow trend.

## 7. Outputs

1. `R/`: commented, reproducible code. The pipeline simulates, analyzes and reports.
2. **A diagnostic report for each world** answering: where did the chain first break, what is the evidence, and what would change?
3. **A cross-world summary**: the headline numbers look alike while the diagnoses differ.
4. **Monte Carlo results**: bias, coverage, power by year, and the diagnostic-accuracy table.
5. The power analysis for inflow.
6. Qualitative templates and the joint display (planned).
7. A plain-language walkthrough for colleagues, covering the data-literacy and internal-capacity side (planned).

## 8. Limits to state openly

- The data is simulated. The project shows that the methods can separate these failures when they occur. It does not show how often they occur in real CoCs.
- The planted effects are deliberately clean. Six overlapping pairs were tested (section 6.4); one of them (weak follow-up plus a governance failure) defeats the current rule.
- Problems smaller than about half the planted size usually go undetected in year 1, and the equity check needs a large gap or a larger CoC.
- ALEA's layers are partly qualitative. The simulation shows only their measurable signatures.

## 9. Design decisions

- Eight worlds mapped to ALEA layers (A–H), plus the Fc contrast.
- The simulation follows the SRM620 design: calibrate, fit check, ADEMP, analytic validation, MCSE for every estimate, sensitivity analyses.
- Median comparable CoC for sizing.
- Tier split from the pilot case review, with its uncertainty carried into each run.
- Demographics from the 2024 PIT and returns from SPM Measure 2 (comparable CoCs), not the pilot.
- Every number is labeled grounded or assumed in `docs/assumptions.md`.
- The six conditions are named in the public summary.
- A Monte Carlo study of 1,000 replications per world.
- World C uses an agency rewarded on positive exits.
- Structural differences: Black and AIAN clients more often have prior HMIS history in every world (assumed, 1.25x). New World H plants a true equity failure.
- The planted effect has two levels, early and full implementation, set from the NYC Homebase evidence (Messeri, O'Flaherty & Goodman, 2016).
- The tool and monitoring logic will be offered free to CoCs, including the pilot CoC.

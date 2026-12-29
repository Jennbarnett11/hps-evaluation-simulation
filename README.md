# From Good Intentions to Real Change: Using Evaluation to Learn What's Working and What to Fix

**A simulation study of evaluating and monitoring a new Housing Problem Solving program**

[![DOI](https://zenodo.org/badge/DOI/10.5281/zenodo.25735620.svg)](https://doi.org/10.5281/zenodo.25735620)

When a new homelessness program falls short of its goals, the headline number rarely shows where it is falling short. The program's purpose may have drifted, agencies may be rewarded for the wrong things, staff may be stretched too thin, the data may be unreliable, the review process may not act on what it finds, or the program's theory may not hold. Each calls for a different fix.

This study asks whether an evaluation built on the ALEA™ framework, which reads these layers in order and judges outcomes only once delivery is confirmed, can locate where the program first breaks down, using the data a Continuum of Care (CoC) actually has in its first two years. It builds a fictional CoC calibrated to public HUD data and to a Housing Problem Solving (HPS) pilot, plants one problem at a time, and checks how often the evaluation names the right one.

All data in this repository are simulated. No real clients, staff, or agencies appear.

## Key findings

Share of 1,000 simulated CoCs per scenario where the evaluation named the planted problem (Monte Carlo standard error ≤ 1.5 points):

| Scenario | Planted problem | Year 1 | Year 2 |
|---|---|---|---|
| A | None, HPS works as designed | 91% | 88% |
| B | Purpose drift: success becomes "engagements completed" | 100% | 100% |
| C | Incentives: one agency rewarded on positive exits takes the easier cases | 100% | 100% |
| D | Capacity: turnover and overload at two agencies, tighter rental market | 95% | 95% |
| E | Measurement: follow-up recorded rarely, and mostly when the resolution held | 94% | 94% |
| F | Governance: the quarterly review flags a slip and nothing changes | 95% | 95% |
| Fc | Same slip as F, but the review acts (should read as no problem) | 90% | 88% |
| G | Theory: resolutions for people with prior HMIS history do not last | 94% | 94% |
| H | Equity: Black clients resolved less often for the same situation | **63%** | **96%** |

- **Headline numbers hide where the problem is.** Five of the seven broken scenarios show nearly the same Tier 1–2 resolution rate as the one that works (37–40% of closed engagements).
- **Reading the layers in order separates them**, about 95% of the time or better. Most misses are chance flags in the checks that compare many groups and agencies.
- **Equity needs two years.** A real gap is confirmed in 63% of year-one reviews and 96% by year two.
- **Inflow is directional only.** Estimates of the drop in first-time homelessness are unbiased and their 95% intervals cover 94% of the time, but a 5% drop is detected only 7% of the time (16% for an 11% drop), and a second year barely helps.

## Stress tests

Six further tests, with the settings and the correct answers written down before running them (see the [stress-test plan](docs/sensitivity_plan.md)). The diagnostic rule was not changed. Details are in the [study design](docs/design.md), section 6.4.

| Test | What happened |
|---|---|
| Pilot tier split treated as uncertain | Accuracy drops 5–20 points, mostly false "purpose" reads. The fixed 25% resolution floor came from the pilot; a CoC should set it from its own first year. |
| Follow-up missing more often when a resolution failed | Little change (within 3 points). |
| Smaller CoC (25th percentile) | Equity found in 31% of year-one reviews and 73% by year two. Other problems still found 88–100%. |
| Larger CoC (75th percentile) | As good or better; equity found 95% in year one. Small built-in differences start to be flagged as theory failures (13% by year two). |
| Smaller problems | Reliable only at about half to three-quarters of the planted size or more. Missed problems are read as "no break", not as the wrong layer. Equity is the hardest to see. |
| Two problems at once (six pairs) | Four pairs read as well as single problems; equity plus capacity needs year two. **Weak follow-up plus a governance failure is never read correctly**: the read names capacity in 95% of draws. This is a gap in the current rule. |
| Returns power check | Simulation matches the textbook formula (38% vs. 37% in year 1; 62% vs. 63% in year 2). |

## Methods at a glance

- **Simulated CoC.** "Riverbend Two-County CoC," sized at the median of HUD's "other urban / smaller city" CoCs (about 815 people homeless for the first time each year). Demographics come from the 2024 Point-in-Time count and returns from System Performance Measure 2. HPS practice (tier split, strategies, exits) comes from a 139-person pilot. Every setting is labeled grounded or assumed in the [list of assumptions](docs/assumptions.md).
- **Fit check.** 500 simulated CoCs; all 19 calibration targets fall inside the middle 95% of simulated values.
- **Learning questions.** Fidelity (multilevel logistic models, funnel limits, each unit against its own baseline); which situations HPS resolves (multinomial models); whether resolutions last (Kaplan-Meier and Cox with censoring at the review date, inverse-probability weighting for missed follow-up); equity (observed vs. expected given situation, Oaxaca-Blinder-style decomposition); inflow (interrupted time series with seasonality, with and without a comparison CoC); and the quarterly review record (finding, change, re-measure).
- **Diagnostic rule.** 12 indicators a CoC can pull from its own HMIS, plus two qualitative checks, read layer by layer. The first layer outside its expected range is the first break; findings further down are held until it is resolved. The theory is questioned only when every layer holds.
- **Monte Carlo.** Planned with ADEMP (Morris et al., 2019). Eleven conditions × 1,000 replications, each read at month 12 and month 24 on the same simulated CoC.
- **Rules refined during development.** Two rules were settled after early results and before the full run: the purpose check requires resolutions to fall *and* closures to rise, and a capacity slip that the review flagged and left standing is read as a governance break. See the [study design](docs/design.md), section 6.7.

## Figures

| | |
|---|---|
| ![First-time entries](output/figures/lq5_inflow_A.png) | ![Worker fidelity funnel](output/figures/lq1_worker_funnel_A.png) |
| ![Returns after resolution](output/figures/lq3_returns_km_A.png) | |

## Repository layout

```
R/
  00_setup.R               packages, paths, calibration targets
  01_simulate.R            the data-generating mechanism; one CoC per world
  02_check_calibration.R   simulated vs. target values
  03_fit_check.R           500-draw fit check against 19 targets
  04_lq1_fidelity.R        is HPS delivered as designed?
  05_lq2_resolution.R      which situations does HPS resolve?
  06_lq3_durability.R      do resolutions last?
  07_lq4_equity.R          is it equitable?
  08_lq5_inflow.R          is first-time homelessness moving? (with power check)
  09_diagnosis.R           the layer-by-layer diagnostic read
  10_lq6_review.R          the quarterly review record
  11_diagnostic_check.R    quick accuracy check (100 draws per world)
  12_monte_carlo.R         full Monte Carlo, years 1 and 2
  13_sensitivity.R         stress tests and the returns power check
  calibrate_from_hud.R     derives calibration values from HUD files (not needed to run)
  run_all.R                runs everything in order
data/                      calibration values and one illustrative draw per world
docs/design.md             study design, ADEMP, results
docs/assumptions.md        every setting, grounded or assumed
docs/sensitivity_plan.md   stress-test settings, fixed before running
output/tables/             every result as CSV
output/figures/            figures as PNG
```

## How to run

Requires R (4.x) with `dplyr`, `tidyr`, `readr`, `purrr`, `stringr`, `ggplot2`, `lme4`, `nnet` and `survival`.

```r
# from the project root (open hps-evaluation-simulation.Rproj)
source("R/run_all.R")
```

Seeds are fixed, so a full run reproduces the tables in `output/tables/`. The stress tests (`13_sensitivity.R`) are the slowest step, from about 30 minutes to 1.5 hours on 4 cores. Set `QUICK <- TRUE` at the top of `run_all.R` for a short check. The Monte Carlo uses 4 cores by default; on Windows set the environment variable `HPS_MC_CORES=1`.

## Data

Calibration values come from HUD's public *System Performance Measures* and *Point-in-Time Count* data (CoC level). HPS practice values are aggregate figures from a pilot. No person-level data are used or included.

## Limits

- This is a working simulation study shared for transparency and reuse. It has not been peer reviewed.
- The data are simulated. The study shows the methods can separate these problems when they occur, not how often they occur in real CoCs.
- Each main scenario plants one clean problem. Six overlapping pairs were tested; one defeats the current rule (above).
- The checks are tuned for problems about the size planted here. Smaller problems usually go unnoticed in year one.
- The purpose and governance layers are partly qualitative. The simulation captures only their measurable signatures.
- Thresholds are working assumptions, not validated standards. Two rules were refined after early results (above).
- Still planned: a revised rule for overlapping measurement and governance problems, tested on fresh draws; the qualitative templates.

## Citation

Barnett, J. (2026). *From good intentions to real change: Using evaluation to learn what's working and what to fix. A simulation study of a Housing Problem Solving program* (Version 1.0.0) [Computer software]. Zenodo. https://doi.org/10.5281/zenodo.25735620

## Credits

The four-tier HPS typology and the six methodology conditions summarized here are the author's work. Implementation materials (field guide, workflow, data specification, training) are not included. ALEA™ (Apex Learning and Evaluation Architecture) is a trademark of Nobilis Rogue Inc. (APEX Consultant Group).

## AI use

I used Claude (Anthropic) as a thought partner. The research questions, framework and design decisions are mine. Claude wrote the R code, which I ran and checked; a full run on my machine reproduced every Monte Carlo result.

## License

Code: MIT (see the [license](LICENSE)). Documentation and written content: CC BY-NC 4.0.

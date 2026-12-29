# Sensitivity and validation plan (written before any results were seen)

*Written 28 December 2026, before running `R/13_sensitivity.R`. The diagnostic rule, its 13 indicators and every threshold in `R/09_diagnosis.R` are frozen at the version used for the main Monte Carlo (`docs/design.md`, section 6.7). Nothing in the rule is changed in response to these results. Whatever comes out is reported, including where the method fails.*

## Common settings

- Replications: B = 1,000 per condition, seeds 100000 + r (the same seeds as the main run, so conditions share random numbers).
- Every condition is read at month 12 (year 1) and month 24 (year 2) on the same simulated CoC, with the early (5%) effect unless stated.
- Performance measure: diagnostic accuracy, the share of draws where the diagnosed first break equals the correct answer, with its Monte Carlo standard error (MCSE). For World A conditions, inflow false alarms and power are also reported.
- The main run (tier split fixed at the pilot values, follow-up at random, median size, full-size problems, one problem at a time) is the reference.

## S1. Tier split drawn from its uncertainty

All 11 main conditions, with the tier split drawn in each replication from a Dirichlet distribution centred on the pilot's 20 reviewed cases (`tier_uncertainty = TRUE`). Correct answers as in the main run.

## S2. Follow-up missing in a way related to the outcome

Worlds A, B, C, D, F, Fc, G, H with World A's follow-up rates (80/70/60% at 30/60/90 days), but follow-up is recorded more often when the resolution held (rate × 1.3) and less often when it collapsed (rate × 0.5), the same mechanism as World E. World E is left out because it already plants this. Correct answers as in the main run. This tests whether outcome-related missingness that stays above the 50% follow-up threshold hides other problems, especially the theory check in World G.

## S3. CoC size

All 11 main conditions at the 25th and 75th percentiles of the comparable CoCs, using the FY2024 SPM first-time homeless counts for the 60 "Other Largely Urban" CoCs (the median, 817, matches Riverbend's 815):

| Size | First-time homeless a year | Scale factor applied to contacts and first-time entries |
|---|---|---|
| 25th percentile | 486 | 0.596 |
| Median (main run) | 815 | 1 |
| 75th percentile | 1,554 | 1.907 |

The number of anchor agencies (4) and workers is held fixed. The comparison CoC is scaled with Riverbend. Correct answers as in the main run.

## S4. Smaller versions of each planted problem

Worlds B, C, D, E, F, G and H at 25%, 50% and 75% of the planted problem's size (100% is the main run). "Size" scales each planted setting between World A's value and the full world's value:

| World | Setting(s) scaled |
|---|---|
| B | Drift penalty on Tier 1–2 (1.2 log-odds); Tier 4 closure rate (0.75 toward 0.95) |
| C | Creaming shifts at Anchor B (+0.7 easy, −1.0 complex, +1.0 complex to Tier 4); Tier 4 closure (0.75 toward 0.40); extra collapse (0.15) |
| D | Fidelity drop at two agencies (0.30); Tier 2 market drop (0.8 log-odds) |
| E | Follow-up rates (80/70/60% toward 40/30/25%); outcome dependence (×1.3 / ×0.5 toward ×1) |
| F | Fidelity slip at Anchor A (0.25) |
| G | Extra 90-day collapse for prior-HMIS resolutions (0.05 toward 0.40) |
| H | Equity penalty for Black clients (0.45 log-odds) |

Correct answer: the planted layer, as in the main run. Also reported: the share read as "no break", which shows how big a problem must be before the read catches it.

## S5. Two problems at once

Six pairs, each planted at full size. Settings are combined as written; neither problem is changed to make room for the other.

| Pair | Problems | Correct answer (upstream layer) |
|---|---|---|
| B+D | Purpose drift + capacity strain | 1. Purpose & Reduction |
| C+E | Creaming + weak follow-up | 2. Incentive & Metric |
| H+D | Equity gap + capacity strain | 2. Incentive & Metric |
| D+E | Capacity strain + weak follow-up | 3. Feasibility & Capacity |
| D+G | Capacity strain + theory failure | 3. Feasibility & Capacity |
| E+F | Weak follow-up + governance failure | 4. Measurement Integrity |

Correct-answer rule, fixed in advance: **the read is correct when it names the planted problem that sits earlier in the ALEA order** (layers 1 to 5, then the theory check). Two further measures are reported: (a) the read names either planted problem, and (b) the read names the upstream problem *and* also flags the downstream one. In E+F the governance rule (a capacity slip that the review flagged and left standing reads as layer 5) does not apply, because layer 4 is also broken; we expect this to be a hard case and report it as it comes out.

## S6. Returns power validation

World A, early effect, 1,000 draws. Take every Tier 1–2 resolution in the first year (and, separately, in the first two years), with full 12-month follow-up (no censoring), and split them at random into two equal groups. In one group, raise each person's chance of returning by 5 points (a non-returner is switched to returned with probability 0.05 / (1 − p), where p is that person's own return chance). Test the difference with a two-sided two-proportion z-test at 5%. Compare simulated power with the analytic formula at the simulated group sizes and base rate. Pass if the two differ by no more than 2 MCSE.

## Not part of this release

The qualitative templates (interview guides, codebook, joint display) are still planned.

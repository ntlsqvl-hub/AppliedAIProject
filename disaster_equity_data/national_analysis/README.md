# National-scale test of the funding-vs-vulnerability finding

This extends the case-study comparison to every state and territory in the
aggregated data, and controls for disaster frequency/severity — the two
data-driven steps identified as the highest-value, lowest-effort ways to
stress-test the criteria matrix's equity-impact claims. **This analysis was
originally run against the first 6 case-study states; the percentile ranks it
computed are what led to adding Alabama and New Mexico as a 7th and 8th case
study (see `state_case_study_sources.md`) — the figure and underlying table
below have since been regenerated to reflect all 8.**

**Script**: [`national_analysis.R`](national_analysis.R). Run with `cd disaster_equity_data && Rscript national_analysis/national_analysis.R` (requires `aggregated/openfema_funding_by_state_2017_2026.csv`, `aggregated/cejst_by_state.csv`, and `aggregated/nri_by_state.csv`, all already in the repo).

## What this found — read carefully, the headline is not simple

**Pooling all ~56 states and territories together initially showed a *positive*, statistically significant correlation (r = 0.58, log dollars) between vulnerability and per-capita funding — the opposite sign from the case-study pattern.** Investigating this, it turned out to be an artifact: Puerto Rico, the U.S. Virgin Islands, American Samoa, Guam, and the Northern Mariana Islands all have small populations and very high CEJST vulnerability scores, so even modest absolute dollar amounts translate into extreme per-capita figures (the Virgin Islands rank #1 nationally in per-capita funding on this basis alone). That's a population-denominator effect, not evidence that the federal system targets vulnerability well — it would be a mistake to report the pooled correlation as a finding.

**Restricting to the 50 states + DC (the primary analysis), that relationship disappears: r = -0.06, not statistically significant (p = 0.68).** Nationally, a state's CEJST vulnerability percentage does not predict its per-capita federal disaster funding — in either direction. The honest conclusion is **not** "the national data confirms the case-study mismatch" and **not** "the national data refutes it" — it's that there is no detectable linear relationship nationally, and the case-study states (chosen specifically to illustrate a contrast) sit within that noise rather than on top of a strong national pattern.

**One real nuance**: once disaster frequency (`pa_disasters`, the count of distinct declared disasters per state) is added as a control, the vulnerability coefficient becomes negative and borderline significant (coefficient -0.013, p = 0.07) — weakly consistent with the case-study story, though not conventionally significant. Disaster count itself is a strong, highly significant predictor of funding (p < 0.001), which is expected and mechanical (more declared disasters -> more Public Assistance activity) rather than itself a finding about equity.

**Severity-weighted control (added 2026-11-29)**: disaster *count* has an obvious limitation — it treats a catastrophic hurricane the same as a minor storm, and it's mechanically tied to the outcome (a declared disaster is what triggers PA funding in the first place). To test whether that was driving the controlled result, `eal_score` — FEMA's National Risk Index Expected Annual Loss score (a pre-existing, independently modeled 0-100 hazard-exposure measure covering 18 natural hazards; see `../data/nri/README.md`) — was added as an alternative control. **It does not work as a control at all**: `eal_score` is not a significant predictor of per-capita funding on its own (p = 0.40) or alongside disaster count (p = 0.95), and adding it barely moves the vulnerability coefficient (-0.005 with EAL alone vs. -0.013 with disaster count) or the model's R-squared (0.018 vs. 0.208). Disaster *count* remains the only control that does real work. This makes mechanistic sense: PA/HMA dollars are triggered by an actual declared disaster and sized to its damages, not by a state's long-run structural hazard exposure — a state can have high modeled risk (high EAL) and receive little funding simply because it hasn't had a recent declared disaster, while a state with moderate structural risk but several recent declared disasters receives a lot. So the earlier, borderline-significant result (Model 2, disaster-count control) is the one worth citing; the severity-weighted version (Model 3) is a negative result, not a stronger confirmation.

## Files

- `national_funding_vulnerability.png` — scatter plot, 50 states + DC with fitted trend line, all 8 case-study states labeled in red, territories shown separately as purple triangles (excluded from the trend line, for the reason above)
- `national_funding_vulnerability_table.csv` — full joined dataset (all ~56 jurisdictions, including territories, with per-capita funding computed) for anyone who wants to redo this differently
- `regression_summary.txt` — full `lm()` output for all four models (uncontrolled; disaster-count control; NRI-severity control; both controls together), the correlation coefficients, and the territory table

## How this should change the project's claims

- The case-study comparison should be presented as **illustrative case studies of a real, well-documented pattern in those specific states** (backed by the GAO reports, legislative records, and other primary sources in `state_case_study_sources.md`) — **not** as evidence of a general national rule. That distinction was implicit before; this analysis makes it explicit and testable.
- The weak, borderline-significant result after controlling for disaster *count* is worth mentioning in the memo as suggestive, not conclusive. Having now tested a severity-weighted alternative (NRI) and found it does not explain funding at all, the honest framing is: **funding tracks whether and how often a state had a declared disaster, not its underlying hazard risk or its vulnerability** — a finding about how the federal system is structured (reactive to declared events, not proactive on exposure) that is itself relevant to the Vulnerability-targeted BRIC reform option (C).
- This is a case where running the numbers changed the claim twice, not just once — worth being upfront about in any write-up, since it's exactly the kind of iterative self-correction a methodology section should show.

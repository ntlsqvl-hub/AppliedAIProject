# Methodology & Reproduction Guide

This document is the single entry point for reproducing this project's data,
figures, and findings end to end. Each pipeline stage also has its own
README with more detail; this guide ties them together in order and names
exactly what to run.

**Policy question**: How can federal disaster-recovery and restoration
mechanisms address the disproportionate harm that extreme weather events
impose on marginalized communities in the United States? (See root
[README.md](README.md) for the full problem statement and audience.)

**Scope note**: this repository also contains an unrelated coursework
exercise (`In Class Exercises/`) that is not part of this project and is not
covered by this guide.

---

## Pipeline overview

```
1. Pull raw data  →  2. Aggregate to state level  →  3. Build figures/tables/analysis  →  4. Qualitative case studies  →  5. Website
   (OpenFEMA,          (aggregate.R)                  (figures/, national_analysis/,        (77 documents,                 (docs/)
    CEJST, EJSCREEN,                                   outcomes_evidence/, docs/scripts/)     topic model)
    Federal Register,
    NRI)
```

Every stage recomputes its outputs from source data rather than hardcoding
results — rerunning a script should reproduce the same numbers (modulo any
upstream data the live APIs/mirrors have updated since the pull date noted
in each README).

---

## 1. Raw data pulls

All raw pulls are documented with their exact API filters, pull dates, and
record counts in per-source READMEs. Raw files over ~40MB are excluded from
git (see `disaster_equity_data/.gitignore`) since they're reproducible from
the documented URLs; everything under 40MB is committed.

### OpenFEMA (Public Assistance & Hazard Mitigation)
- **Where**: `disaster_equity_data/data/openfema/` — see its [README](disaster_equity_data/data/openfema/README.md)
- **Source**: OpenFEMA's public REST API, no authentication required
  - Public Assistance: `https://www.fema.gov/api/open/v1/PublicAssistanceFundedProjectsSummaries`, filtered to `declarationDate` in calendar years 2017–2026
  - Hazard Mitigation: `https://www.fema.gov/api/open/v2/HmaSubapplications`, filtered to `fiscalYear` 2017–2026 (this dataset has no per-record obligation date, only fiscal year — see the README's caveat on why this doesn't align exactly with PA's calendar-year filter)
- **Not committed** (gitignored, reproducible): `pa_2017_2026_raw.jsonl` (50,071 records), `hma_2017_2026_raw.jsonl` (26,289 records)
- **To reproduce**: re-run the paginated `$filter`/`$skip` queries documented in the README; both endpoints are public and require no API key.

### CEJST (vulnerability)
- **Where**: `disaster_equity_data/data/cejst/` — see its [README](disaster_equity_data/data/cejst/README.md)
- **Source**: the original CEQ-hosted tool (`screeningtool.geoplatform.gov`) is offline. This project uses the Public Environmental Data Partners (PEDP) community mirror, Version 2.0: `https://dblew8dgr6ajz.cloudfront.net/data-versions/2.0/data/score/downloadable/2.0-communities.csv`
- **Not committed** (gitignored, 43MB): `2.0-communities.csv`, 74,134 census tracts
- **Caveat**: this is a third-party mirror, not a CEQ-maintained source. If CEQ restores the original tool, prefer that as the primary source going forward.

### EJSCREEN (environmental justice)
- **Where**: `disaster_equity_data/data/ejscreen/` — see its [README](disaster_equity_data/data/ejscreen/README.md)
- **Source**: EPA discontinued public access on 2025-02-05. This project uses a Harvard Dataverse mirror of EPA's own Version 4.0 (2024) release: `https://dataverse.harvard.edu/api/access/datafile/10775972` (dataset DOI: `10.7910/DVN/RLR5AX`, CC0 licensed)
- **Not committed** (gitignored, 417MB): `EJSCREEN_2024_BG_with_AS_CNMI_GU_VI.csv`, 243,022 census block groups

### Federal Register (EPA rules)
- **Where**: `federal_register_extreme_weather/` — see its [README](federal_register_extreme_weather/README.md) and [scripts/fetch_rules.py](federal_register_extreme_weather/scripts/fetch_rules.py)
- **Source**: Federal Register's public REST API (`https://www.federalregister.gov/api/v1/documents.json`), no authentication required
- **Filters**: document type `RULE`/`PRORULE`, publication year 2025, agency Environmental Protection Agency, full-text term `extreme weather` (19 matches) or `community` (128 matches)
- **Committed**: both result CSVs, plus a raw-response/request-metadata snapshot in `data/` for the "extreme weather" pull (committed as an example of the script's audit trail)
- **To reproduce**: `python3 scripts/fetch_rules.py --agency environmental-protection-agency --year 2025 --limit 100` (edit the script's term filter to switch between "extreme weather" and "community")

---

## 2. State-level aggregation

- **Script**: [`disaster_equity_data/aggregate.R`](disaster_equity_data/aggregate.R)
- **Run**: `cd disaster_equity_data && Rscript aggregate.R` (requires the raw pulls above to exist locally first, since the raw files themselves are gitignored)
- **Inputs**: the three raw pulls (OpenFEMA PA+HMA, CEJST, EJSCREEN)
- **Outputs** (committed, small, in `disaster_equity_data/aggregated/`, documented in its own [README](disaster_equity_data/aggregated/README.md)):
  - `openfema_funding_by_state_2017_2026.csv` — PA + HMA federal funding by state
  - `cejst_by_state.csv` — population-weighted % of population in disadvantaged tracts, by state
  - `ejscreen_by_state.csv` — population-weighted environmental/demographic indices, by state
- **R packages required**: `readr`, `dplyr`, `jsonlite`, `tidyr`

---

## 3. Figures and tables

### Data overview table (home page)
- **Script**: [`docs/scripts/make_overview_table.R`](docs/scripts/make_overview_table.R)
- **Run**: `cd <repo root> && Rscript docs/scripts/make_overview_table.R`
- **Outputs**: `docs/assets/data_overview.png` and `.csv` — a 6-row summary of every dataset in the project (source, time range, record count, granularity), recomputed from the actual files each run
- **R packages required**: `dplyr`, `gridExtra`, `grid`, `readr`

### Funding-vs-vulnerability figure
- **Status**: committed (`disaster_equity_data/figures/`).
- **Script**: `funding_vs_vulnerability.R`
- **Inputs**: `aggregated/openfema_funding_by_state_2017_2026.csv` and `aggregated/cejst_by_state.csv`, filtered to all 8 case-study states (Louisiana, Kentucky, Mississippi, Oklahoma, West Virginia, Arkansas, New Mexico, Alabama)
- **Outputs**: `funding_vs_vulnerability.png` (two-panel chart, states ordered by vulnerability: a vulnerability bar chart + a log-scaled per-capita funding lollipop chart — a lollipop, not a bar, because `geom_col()` can't render on a log-scaled axis) and `_table.csv`
- **R packages required**: `readr`, `dplyr`, `ggplot2`, `gridExtra`, `grid`, `scales`
- **Key finding**: Oklahoma (73.2% population in disadvantaged tracts, the most vulnerable of the eight) receives $345 per capita, near the bottom of the set; Alabama has the lowest per-capita funding of all eight ($178) despite high vulnerability; Kentucky (45.8%) is the least vulnerable of the eight, not Louisiana (50.5%) — a correction from an earlier draft of this figure; Louisiana receives far more per capita than any other state in the set ($3,161).

### Disaster timeline (8 case-study states)
- **Status**: committed (`disaster_equity_data/figures/`).
- **Script**: `disaster_timeline.R`
- **Inputs**: the raw OpenFEMA PA and HMA pulls in `data/openfema/` (not the state-level aggregates used elsewhere — this needs per-disaster declaration dates, which only the raw pulls have)
- **Outputs**: `disaster_timeline.png` (also copied to `docs/assets/` for the website) and `disaster_timeline_table.csv` — one row per declared disaster per case-study state, with declaration date, hazard type, and combined PA+HMA federal funding
- **Caveat**: HMA dollars are matched to a PA record by disaster number; a disaster with HMA funding but no matching PA record in this pull is undercounted.
- **R packages required**: `readr`, `dplyr`, `jsonlite`, `ggplot2`, `scales`

### National-scale analysis (50 states + DC)
- **Status**: committed (`disaster_equity_data/national_analysis/`).
- **Script**: `national_analysis.R`
- **What it does**: extends the 8-state comparison above to every state and territory, testing whether the funding-vs-vulnerability mismatch is a general national pattern or specific to the 8 chosen states, and runs the disaster-count and NRI-severity controls described under "Evidence composition" above.
- **Key finding**: no significant national relationship between vulnerability and per-capita funding (r = -0.06, 50 states + DC); a weak, borderline-significant one appears once disaster *count* is controlled for, but FEMA's National Risk Index (a severity-weighted alternative) does not work as a control at all — see the folder's README for the full account, including a pooled-territories artifact that initially produced the opposite (wrong) sign.

### Outcomes/effectiveness evidence (does mitigation funding actually work, once spent?)
- **Status**: committed (`disaster_equity_data/outcomes_evidence/`).
- **What it does**: a literature-based check (not a new dataset) on a question the rest of the pipeline doesn't address — this project otherwise measures *allocation* (who gets how much), not *effectiveness* (did the money that was spent actually reduce future losses).
- **Key finding**: national mitigation-funding effectiveness is well-established and positive (NIBS 2019: ~$6 avoided in future losses per $1 of federal mitigation grant spending; an earlier 2005 study found ~$4-to-$1), but FEMA's own loss-avoidance studies only cover 3 of many hazard types (hurricanes, floods, tornadoes — not wildfire, earthquake, or winter storm), and no state-specific effectiveness study was found for any of the 8 case-study states. The synthesis: the mitigation mechanism itself works when deployed — this project's documented equity problem is about who gets access to it, not whether it's a sound investment.

---

## 4. Qualitative case studies (77 documents, 8 states)

- **File**: [`disaster_equity_data/state_case_study_sources.md`](disaster_equity_data/state_case_study_sources.md)
- **State selection — how "low-funding" vs. "high-funding" was actually determined**: two different methods were used at two different stages of the project, and it's worth being explicit about both rather than treating the 8-state split as one uniform method.
  - **Original six (first pass, relative comparison only)**: all six were chosen for relatively high CEJST vulnerability (% of state population in a disadvantaged census tract), then split into two groups of three by comparing their own OpenFEMA per-capita funding (2017–2026, PA + HMA combined) *against each other* — not against the full national distribution, which hadn't been computed yet at this stage. The actual split: Louisiana ($3,161/capita), Kentucky ($520), and Mississippi ($421) were the three higher-funded of the six; Oklahoma ($345), West Virginia ($385), and Arkansas ($297) were the three lower-funded. The gap between the lowest "high-funding" state (Mississippi, $421) and the highest "low-funding" state (West Virginia, $385) is narrow — about 9% — so this grouping should be read as "relatively higher/lower within this specific six-state set," not as a sharp, independently-validated threshold.
  - **Alabama and New Mexico (second pass, true national percentile)**: added later using each state's actual percentile rank in the full 50-state-plus-DC per-capita funding distribution (computed in `national_analysis/`, median ≈ $428/capita). This is a different, stricter method than the one above. New Mexico ranks at the 78th percentile nationally (high-funding) while being the 5th-most-vulnerable state nationally — New Mexico and Louisiana are the only two of the eight that solidly clear the national median. Alabama ranks at the 9.8th percentile nationally — the lowest per-capita funding of all eight case-study states, and one of the lowest in the entire country — while being the 7th-most-vulnerable state nationally, making it the single starkest documented mismatch in the set.
  - **Caveat worth flagging**: by the *national* percentile standard (the stricter of the two methods), Mississippi (49th percentile) and Kentucky (58.8th percentile) are both close to the median, not clear national outliers on the "high-funding" side — their "high-funding" label only holds up relative to the other members of the original six. Oklahoma (35.3rd percentile), West Virginia (43.1st), and Arkansas (27.5th) are more convincingly below-median nationally. Alabama and New Mexico remain the two cleanest national-percentile cases in either direction.
- **Document selection method**: for each state, targeted research (GAO.gov, congress.gov, agency press releases, state legislature records, congressional delegation press releases) for primary-source documents addressing cost/fiscal feasibility, political feasibility, and administrative complexity, restricted to documents published 2017–2026. Only sources that could be independently verified as real (a working URL with matching title/date/content) were included; unverifiable leads are listed separately in each state's "not verified / excluded" note rather than cited as fact. Alabama and New Mexico were researched identically to the original six, in a separate later pass.
- **AI-assisted research disclosure**: this corpus was assembled with the help of AI subagents conducting web research in parallel, one per state. Each agent was instructed to report only sources it could directly confirm and to flag (not guess at) anything it could not verify. All sources in the file carry real, checkable URLs; a human (the repo owner, with Claude's assistance) reviewed and compiled the consolidated list, but did not independently re-verify every URL after the fact. Treat this corpus as a well-sourced starting point for the eight-state comparison, not an exhaustive or independently audited census of all relevant documents.
- **Scope restriction**: the file was later filtered to 2017–2026 only, dropping older Katrina-era (2005–2009) sources that had been included in an earlier draft; see the file's own revision note.

### Evidence composition / source-reliability check
- **What this is**: a categorization of each of the 77 documents by *institutional source type* — congressional delegation press release/letter, GAO report, federal Inspector General report, state legislature record, state agency page, news media, etc. — as opposed to the topic model's content-based sort. It's an evidence-quality audit of the corpus, not a replacement for it.
- **Script**: `disaster_equity_data/topic_model/categorize_sources.py`, run against `manifest.csv`. Categorization is by URL host for most documents (e.g. `*.senate.gov`/`*.house.gov` → delegation letter, `gao.gov` → GAO report, a host containing `legis`/`legislature` → state legislature record); 10 of the 77 documents needed a manual override because the host didn't resolve cleanly (e.g. a DHS OIG report mirrored on the generic `oversight.gov` portal, or a document with no distinct URL because it cross-references another state's identical citation) — each override is commented in the script with its reasoning, and the script prints a warning if any future document fails to match a category or an override. **Output**: `source_type_by_document.csv`, one row per document.
- **Finding**: reliance on self-interested political communication (a delegation letter or press release asking the federal government for money or a declaration) versus independent fact-finding (GAO, an Inspector General, a state legislative auditor) is unevenly distributed across the 8 states:
  - **Mississippi's qualitative corpus is the thinnest**: 5 of 7 documents are delegation letters/press releases, with zero independent oversight or audit material.
  - **Oklahoma leans heavily on journalism** (4 of 9 documents are news coverage rather than official records).
  - **Louisiana and New Mexico have the most institutionally diverse evidence**, each including an independent federal Inspector General or GAO report alongside the political communications.
- **What this does and doesn't mean**: this is a limitation on claims the *qualitative* corpus is evidence for — administrative complexity, political feasibility, and cost/fiscal feasibility, per the sourcing note above — not on the project's equity-impact claims. A state's position in the funding-vs-vulnerability comparison (`figures/funding_vs_vulnerability.R`, `national_analysis/`) comes from CEJST and OpenFEMA, independent administrative data unaffected by this corpus's composition. What's weaker for a state like Mississippi is any claim about *why* or *how* its funding mismatch plays out administratively or politically — that claim rests on politicians' own framing of their state's need rather than on an independent audit, since no audit exists in its corpus. Treat this as a reason to qualify specific criterion claims per state, not as a reason to discount the underlying equity pattern.

### Topic model
- **Status**: committed (`disaster_equity_data/topic_model/`).
- **Scope note**: re-fit on the full 77-document, 8-state corpus (originally fit on the first 62 documents/6 states only; re-run after Alabama and New Mexico were added). All 77 documents are now recovered — two temporary host outages (`wvlegislature.gov` for 3 West Virginia documents, `nmlegis.gov` for 1 New Mexico document) were rechecked later and both resolved; see the folder's README.
- **A data-integrity bug was caught and fixed during an earlier re-fit** (file-copy collisions corrupted ~33 documents during reconciliation; all were deleted, re-fetched, and verified) — see the folder's README for the full account.
- **Method**: Latent Dirichlet Allocation (`topicmodels` package, Gibbs sampling, k=8 topics, seed=42), fit on the full text of all 77 case-study documents (fetched directly from their source URLs, not from the one-paragraph summaries in `state_case_study_sources.md`)
- **Scripts**: `parse_manifest.py` (extracts document URLs from the sources file), `fetch_documents.py` (downloads and extracts text; a handful required manual browser-based recovery from bot-blocked sources and will not be reproduced by this script alone — see the folder's README for which ones and why), `topic_model.R` (fits the model), `categorize_sources.py` (the evidence-composition check below)
- **R packages required**: `tm`, `topicmodels`, `tidytext`, `dplyr`, `stringr`, `readr`, `tidyr`
- **Python packages required** (`fetch_documents.py` only): `pip install -r disaster_equity_data/topic_model/requirements.txt` (`requests`, `beautifulsoup4`, `pypdf`)
- **Stability caveat**: this model has been re-fit three times as corpus gaps were recovered (73 → 76 → 77 documents), and each re-fit meaningfully reorganized which documents belong to which topic, not just the percentages — a real property of fitting 8 topics on fewer than 100 documents, not a bug. Treat the topic breakdown as a reasonable reading of this exact corpus, not a stable ground truth — see the folder's README.
- **Headline finding**: formulaic "please approve this disaster declaration" letters/testimony remain the single largest topic by a wide margin across all three re-fits (48% of the corpus in the current, complete 77-document run) — see the folder's README for the full topic breakdown.

---

## 5. Website

- **Where**: `docs/`, published via GitHub Pages at https://ntlsqvl-hub.github.io/AppliedAIProject/
- **Pages** (5): `index.html` (home — data overview table, an interactive map of the 8 case-study states, links to this repository's data files), `analysis.html` (the 4 policy alternatives, the 5 ranked criteria, and the scored criteria matrix), `mechanics.html` (how a disaster becomes a federal dollar, a timeline of the case-study states' declared disasters, and an interactive cost-share calculator), `action-guide.html` (the project walked through Bardach's eight-step policy-analysis framework, applied to this project specifically), and `sources.html` (methodology — how each dataset was obtained from its origin, with external links)
- **Accessibility**: the site's green accent color and muted-text color were both adjusted to meet WCAG AA contrast (4.5:1) against every background they appear on, verified by computing contrast ratios directly rather than eyeballing them.
- **To preview locally**: `cd docs && python3 -m http.server 8000`, then open `http://localhost:8000/`
- **Auto-deploys**: any push to `main` that touches `docs/` rebuilds the live site within 1–2 minutes; no separate publish step.

---

## Sources informing each policy alternative

The four alternatives below come from the project's policy-analysis write-up (not
yet committed as a standalone memo). Each entry links the specific documents
from `state_case_study_sources.md` that provide evidence for or against that
alternative, with a one-line note on what the source actually shows.

### A. Status quo
- [GAO-26-107774](https://files.gao.gov/reports/GAO-26-107774/index.html), "FEMA: Billions in Building Resilient Infrastructure and Communities Subgrants Remain Unawarded" (Sept. 2026) — shows the current BRIC pipeline still has billions in unawarded subgrants and FEMA's own stakeholders flagging inequity, i.e., the baseline problem is ongoing, not resolved.
- [GAO-22-104039](https://www.gao.gov/products/gao-22-104039), "Disaster Recovery: Additional Actions Needed..." (Dec. 2021) — documents that federal recovery programs still don't collect demographic data on applicants, so the status quo can't even measure its own disparate impact.
- [DHS OIG-25-18](https://oig.dhs.gov/sites/default/files/assets/2025-02/OIG-25-18-Feb25.pdf) (Feb. 2025) — the sharpest single status-quo failure in the whole corpus: FEMA missed its own statutory deadlines administering the Hermit's Peak/Calf Canyon Fire Assistance Act, a program created specifically to compensate New Mexico wildfire victims after a federal prescribed burn escaped control — even a program built from scratch for one disaster, with no competitive-grant design issues to blame, still ran behind schedule.
- [Alabama Single Audit, Report 26-367](https://alison.legislature.state.al.us/files/pdf/eopa/audit_reports/26-367_26-367-Single%20Audit.pdf) (FY2025) — hard numbers on the status quo's funding mix: Alabama's FEMA Public Assistance spending ($38.2M) dwarfs its Pre-Disaster Mitigation/BRIC spending ($453,462) by roughly two orders of magnitude, concrete evidence of how little competitive mitigation funding reaches at least one high-vulnerability, low-funding state.

### B. PA/HMA cost-share formula reform
- [LA delegation letters](https://clayhiggins.house.gov/media/press-releases/higgins-requests-cost-share-adjustment-fema-public-assistance-funds) (Higgins/Johnson/Kennedy, Sept.–Oct. 2020) — real precedent: FEMA used existing Stafford Act §1232/DRRA discretion to cut Louisiana's Hurricane Laura cost share from 25% to 10%, showing this reform doesn't require new legislation.
- [WV delegation letter](https://www.capito.senate.gov/news/press-releases/wv-delegation-asks-president-trump-to-approve-federal-cost-share-increase-for-natural-disaster-recovery-projects-) (Capito/Manchin et al., Feb. 2020) — an explicit, documented ask to raise the PA federal cost share from 75% to 90% for 2016-flood projects, citing funding that already exceeded the statutory per-capita threshold.
- [Louisiana House Concurrent Resolution No. 3](https://www.legis.la.gov/Legis/BillInfo.aspx?i=239447) (2020, adopted 95-0 / 36-0) — a formal state legislature resolution demanding 100% federal cost share or the ability to use other federal funds to meet the match, showing this is a position states are willing to legislate, not just request informally.
- [KY Dept. of Military Affairs budget presentation](https://apps.legislature.ky.gov/CommitteeDocuments/10/26554/2.%20Military%20Affairs%20Update.pdf) (2022) — documents the mechanics of the current cost-share step-down (100% for 30 days, then 75/25%), the concrete baseline this reform would change.
- [Sen. Katie Britt / Alabama delegation](https://www.britt.senate.gov/press-releases/senator-katie-britt-alabama-delegation-secure-100-federal-cost-share-increase-for-fema-assistance) (Feb. 2023) — a third real precedent for this exact reform: all nine Alabama delegation members secured a 75%→100% cost-share increase after the Jan. 2023 Selma-area storms, reinforcing that this change happens case-by-case under existing authority rather than through a durable formula change.

### C. Vulnerability-targeted BRIC reform
- [GAO-21-140](https://www.gao.gov/products/gao-21-140), "Disaster Resilience: FEMA Should Take Additional Steps to Streamline Hazard Mitigation Grants..." (Feb. 2021) — 10 of 12 jurisdictions GAO visited called the HMA application process "complex and lengthy," and 8 of 12 cited applicants' limited technical capacity — the core mechanism this option targets.
- [GAO-26-107774](https://files.gao.gov/reports/GAO-26-107774/index.html) (Sept. 2026) — quotes FEMA's own 2023 stakeholder report acknowledging that consultant-dependency in BRIC applications "may be inequitable for small, rural, and disadvantaged communities."
- [Headwaters Economics, "FEMA's BRIC Program Continues to Fund Innovative Risk Reduction but Community Capacity Limits Access"](https://headwaterseconomics.org/natural-hazards/flooding/femas-bric-program-continues-to-fund-innovative-risk-reduction-but-community-capacity-limits-access/) — quantifies the mechanism directly: 3% of national-competition BRIC funding went to low-capacity counties vs. 83% to high-capacity counties.
- [Headwaters Economics, "Capacity-limited states still struggle to access FEMA BRIC grants"](https://headwaterseconomics.org/equity/capacity-limited-fema-bric-grants/) — 94% of FY2020 BRIC funding went to coastal/wealthier states; only 19 states received any award in the FY2021 national competition.

### D. State-level match-relief funds
- [Oklahoma HB 2912 & HB 2913](https://www.kosu.org/local-news/2024-05-14/oklahoma-lawmakers-approve-disaster-relief-package-to-rebuild-rural-towns-hit-by-tornadoes) (signed May 2024) — the clearest direct template: a dedicated state fund created specifically to cover the FEMA Public Assistance cost-share match for rural tornado-damaged towns.
- [KY General Assembly EKSAFE fund](https://apps.legislature.ky.gov/record/interim_records/Interim_Sep22.pdf) (HB1/SB1, 2022 Third Extraordinary Session) — a ~$213M state fund created in special session to bridge federal recovery gaps after the 2022 Eastern Kentucky flood.
- [KY HB 544 / "SAFE 4860"](https://www.wvxu.org/politics/2025-03-11/last-minute-legislation-creates-disaster-relief-fund-for-kentucky-2025-flooding) (2025) — raised Kentucky's annual governor-declared-emergency flood-spending cap from $50M to $100M, with Gov. Beshear on record saying it "isn't enough" — evidence this approach is real but insufficient on its own.
- [Louisiana Office of Community Development, Non-Federal Cost Share Match Program guidance](https://watershed.la.gov/non-federal-cost-share-program) — documents $105M in CDBG-DR funds Louisiana used specifically to cover its own FEMA match, the most financially substantial example of this strategy in the corpus.
- [WV Senate Bill 677](https://code.wvlegislature.gov/signed_bills/2023/2023-RS-SB677-SUB1%20ENR_signed.pdf) (2023) — created a state Flood Resiliency Trust Fund, but a [subsequent committee presentation](https://www.capito.senate.gov/news/in-the-news/state-official-says-west-virginias-economic-future-depends-on-proper-flood-mitigation-and-resiliency-strategies) (Apr. 2023) shows it remained unfunded — the clearest cautionary case that creating this kind of fund legislatively doesn't guarantee it's actually capitalized, especially in a lower-capacity state.
- [New Mexico Senate Bill 6](https://www.governor.state.nm.us/2023/02/14/governor-hails-bipartisan-passage-of-hermits-peak-calf-canyon-fire-recovery-funds-legislation/) (2023) — a $100M state loan fund letting local governments borrow against FEMA Public Assistance-approved projects, repaid once federal reimbursement arrives; a cleaner "bridge loan" structure than an outright grant fund, worth comparing to Louisiana's and Oklahoma's models.
- [Code of Alabama 1975 § 31-9-81](https://law.justia.com/codes/alabama/2020/title-31/chapter-9/article-4/section-31-9-81/), Alabama Disaster Recovery Fund — a state fund the Legislature *may* capitalize from General Fund revenue or federal monies, but with no evidence found that it has actually been capitalized or used for a FEMA cost-share match — a second cautionary case (alongside WV's SB 677) that authorizing a fund legislatively is not the same as funding it.

---

## Known limitations (see also the policy analysis's own "what this cannot answer")

- **Mirrors, not originals**: CEJST and EJSCREEN are both served from third-party mirrors because the original federal hosts (CEQ, EPA) took them offline in early 2025. If those are restored, re-pulling from the original source is preferable.
- **Date-field mismatch**: OpenFEMA's PA data is filtered by exact declaration date; its HMA data only has fiscal year, so the two "2017–2026" windows are close but not identical.
- **Small, non-representative qualitative sample**: 8 states and 77 documents are illustrative of the funding-vs-vulnerability pattern (confirmed against the full national distribution in `national_analysis/`), not a statistically representative sample of all states or of federal disaster-recovery discourse generally.
- **No state-specific outcome data**: every quantitative dataset here measures dollars *allocated*; `outcomes_evidence/` adds a literature-based national answer on whether mitigation funding is effective once spent, but no state-specific effectiveness study was found for any of the 8 case-study states.
- **AI-assisted throughout**: data collection, document verification, aggregation code, figures, and the topic model were all built with Claude's assistance across an extended session. Code and figures were spot-checked by the repo owner during that session, but a future analyst extending this work should re-verify key numbers before relying on them in a final deliverable, the same as with any inherited codebase.

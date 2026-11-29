# Topic model of the state case-study documents

## Setup

`fetch_documents.py` needs three Python packages not in the standard library: `pip install -r requirements.txt` (run from this folder). `parse_manifest.py`, `categorize_sources.py`, and `topic_model.R` need nothing beyond the R packages listed below.

## Method

- **Corpus**: full text of 73 of the 77 documents in `../state_case_study_sources.md`, fetched directly from their source URLs (not the short summaries in that file). Four documents could not be fetched — see "Fetch notes" below.
- **Re-fit note**: this model was originally fit on the first 62 documents (6 states) and has since been re-run on the full set after Alabama and New Mexico were added as a 7th and 8th case study. Document IDs (`docNNN`) shifted when the source file was re-parsed (New Mexico's section was inserted before Oklahoma's), so IDs in this run do not match IDs from the original 62-document run.
- **A data-integrity bug was found and fixed during this re-fit, worth disclosing**: the first attempt at re-fitting tried to reuse already-fetched text from the original 62-document run by copying each file to its new (shifted) ID. That copy step read from and wrote to overlapping filenames within the same directory and silently clobbered content — roughly 33 documents (effectively all of Oklahoma, West Virginia, and Arkansas, plus two Alabama citations) ended up with another document's text under the wrong ID. This was caught by hashing every file and checking for duplicate content against mismatched source URLs, not by inspection — it produced a topic model that looked plausible (a new "boilerplate" topic) but was built on wrong text. All 33 were deleted and re-fetched fresh from their actual source URLs; a full duplicate-content re-scan afterward found only the two *intentional* same-source reuses (two GAO reports cited identically for multiple states). The numbers below are from the corrected corpus.
- **Preprocessing**: lowercased, punctuation/numbers stripped, curly quotes/em-dashes/bullets normalized, English stopwords removed plus a custom list of procedural/legal boilerplate terms (`shall`, `pursuant`, `section`, state/agency names, month names, etc.) that would otherwise dominate topics without being substantively informative. Terms appearing in fewer than ~2% of documents were dropped.
- **Model**: Latent Dirichlet Allocation (`topicmodels::LDA`, Gibbs sampling, k = 8 topics, seed = 42), fit in R (`tm`, `topicmodels`, `tidytext`). Script: `topic_model.R`.
- **k = 8 was a judgment call**, not tuned against a fit statistic — with only 73 documents, formal tuning (e.g., perplexity on a held-out split) wasn't likely to be reliable. Treat the topic count as a reasonable starting point, not a precise estimate of "the true number of topics."

## The 8 topics

| # | Top terms | Interpretation | Docs |
|---|---|---|---|
| 1 | disaster, recovery, request, declaration, emergency, assistance, source, delegation, storms, severe, local, fund, news, support | Formulaic delegation letters requesting a disaster declaration — **still the dominant topic** | 43 |
| 2 | people, chairman, well, get, flood, home, back, know, just, work, edwards, now | Informal/oral testimony language (congressional hearing transcripts) | 2 |
| 3 | bric, fiscal, subapplications, funding, subgrants, year, review, communities, femas, performance, award, officials | BRIC program funding and equity-critique sources (GAO-26-107774, two Headwaters Economics reports) | 4 |
| 4 | response, education, board, lrc, meeting, committee, tax, question, stated, department, services, general | Kentucky legislative committee/task force process documents | 2 |
| 5 | claims, fire, process, claimants, response, funds, hermits, comment, claim, compensation, canyon, peakcalf | New Mexico's Hermit's Peak/Calf Canyon Fire Assistance Act claims process (OIG report, the interim/final rule, SB 6, a congressional press release) | 5 |
| 6 | department, audit, costs, agency, compliance, health, services, financial, management, award, assistance, grant | Financial audit/compliance findings (Louisiana's HMGP reimbursement audit, Alabama's Single Audit) | 2 |
| 7 | fiscal, year, sec, note, inserting, striking, usc, amount, provided, drug, title, available, amended | A single document's own vocabulary — the Hermit's Peak/Calf Canyon Fire Assistance Act's bill text itself (Public Law 117-180), distinct from the claims-process topic (5) built from documents *about* implementing it | 1 |
| 8 | assistance, disaster, emergency, administrator, agency, management, mitigation, including, usc, relief, hazard, project | Formal Stafford Act / general program-administration legal language (GAO reports, admin codes, agency program pages) | 14 |

**Topic 1 is still the dominant topic at 59% of the corpus (43/73 documents)** — essentially unchanged from the original 62-document run's 60%. An earlier pass at this re-fit (before the data-integrity bug above was caught and fixed) had reported this dropping to 30%, with a new "boilerplate" topic appearing in its place; that finding was wrong and has been retracted — it was an artifact of corrupted input text, not a real effect of adding Alabama and New Mexico. The real, corrected result is that the delegation-letter genre's dominance holds up almost exactly as it did in the smaller corpus.

**What genuinely changed with the expanded corpus**: Alabama and New Mexico didn't dilute Topic 1's share, but they did add two topics that didn't exist before — a distinct Hermit's Peak/Calf Canyon claims-process topic (5) and the Act's own bill-text topic (7), both entirely New Mexico-driven — and they reinforced the financial-audit topic (6) with Alabama's Single Audit alongside Louisiana's HMGP audit.

**A caveat on what's *not* in this run**: the original 62-document model had a distinct topic built around West Virginia's RISE program case-tracking data. That topic doesn't clearly appear here, most likely because its key source (the WV Legislative Auditor's RISE report, `doc050`) is one of the four documents this run couldn't fetch — see Fetch notes. This looks like a gap caused by missing input, not a real finding that the RISE pattern disappeared.

## State-level topic prevalence

Average topic proportion (gamma) per state — see `state_topic_prevalence.csv` for exact numbers. Highlights:
- **Mississippi** (0.55) and **Kentucky** (0.35) are the most concentrated in Topic 1 (delegation letters) of any state.
- **New Mexico** is overwhelmingly concentrated in Topic 5 (0.39, the Hermit's Peak/Calf Canyon claims process) and also carries most of Topic 7's weight (0.19, the Act's own bill text) — together, over half of New Mexico's corpus is this one program.
- **Alabama** has the highest Topic 3 share (0.19, BRIC equity critiques) and a strong Topic 8 share (0.21, formal program-administration language) — reflecting its mix of GAO citations and state administrative code.
- **Oklahoma** (0.19) also scores notably on Topic 3 — consistent with its case relying on national BRIC-equity evidence.
- **Louisiana** is the most evenly spread state across topics — no single topic exceeds 0.23, reflecting its genuinely varied document mix (testimony, audits, legislative resolution, delegation letters).
- **West Virginia** remains concentrated in Topic 1 (0.43) with no other topic standing out — a reflection of the RISE-topic gap noted above as much as of its actual document mix.

## Files

- `manifest.csv` — the 77 documents parsed from `state_case_study_sources.md`, with their URLs
- `fetch_results.csv` — fetch status for all 77 (73 ok, 4 failed — see Fetch notes)
- `raw_text/*.txt` — fetched full text per document, 73 files (kept in git despite the project's usual practice of excluding raw pulls, because a number of these required manual browser-based recovery from bot-blocked sources and `fetch_documents.py` alone won't reproduce them)
- `topic_top_terms.csv` — top 12 terms per topic with their beta weights
- `document_dominant_topic.csv` — each document's single most probable topic and its probability
- `state_topic_prevalence.csv` — average topic proportions by state
- `categorize_sources.py` / `source_type_by_document.csv` — a separate, non-LDA categorization: each document's *institutional source type* (congressional delegation letter, GAO report, state legislature record, news media, etc.), used for the evidence-composition check in `METHODOLOGY.md`. This groups documents by who produced them, not by their content, so it's a different sort from the 8 topics above — a document can be, say, Topic 1 (a delegation letter's language) and also categorized here as "congressional delegation press release/letter" (its institutional origin); the two sorts usually agree for that genre but are answering different questions.

## Fetch notes

The original 62 documents were re-used directly where their URLs hadn't changed. Of the 15 new Alabama/New Mexico documents (two shared a URL already fetched for other states' GAO citations, leaving 13 genuinely new fetches):

- 8 fetched successfully via direct HTTP request.
- 5 were recovered via browser after a direct request failed:
  - **New Mexico's GAO-25-106862** ("Wildfires: Additional Actions Needed...") — GAO.gov blocked the direct request.
  - **New Mexico's Hermit's Peak/Calf Canyon Fire Assistance Interim Final Rule** — FEMA.gov serves this PDF only as a forced download. Substituted with the **final rule** (88 FR 59730, Aug. 29, 2023), the rule currently in effect, via its official govinfo.gov HTML mirror.
  - **Alabama's FEMA disaster-summary page** (DR-4419-AL), **Alabama Code § 31-9-81** (Justia), and **Arkansas's Hazard Mitigation Grants page** (dps.arkansas.gov) — each recovered via browser after a direct-request block.
- 2 required finding a corrected URL: **GAO-21-140** and **West Virginia's Headwaters Economics BRIC report** (`femas-bric-program-continues-to-fund-innovative-risk-reduction...`) had moved; the correct current URLs were located and used.
- 1 could not be recovered by any method: **New Mexico's Legislative Finance Committee handout** ("LFC Fire Recovery Funding") — `nmlegis.gov` would not resolve/connect either way. Same gap already noted in `state_case_study_sources.md`.

Separately, after the corruption bug above was found and the 33 affected documents were wiped and re-fetched, **2 of those re-fetches failed and could not be recovered**: **WV Legislature's Joint Committee on Flooding interim presentation** and **WV Legislative Auditor's RISE West Virginia report** — both on `wvlegislature.gov`, which timed out on every attempt (direct request and browser), suggesting a server-side outage rather than a dead link. Worth re-trying later rather than treating as permanently gone.

From the original 62-document fetch (unchanged from the first run):
- **doc009** (Louisiana, Gov. Landry's Hurricane Francine proclamation JML 24-142): the original proclamation PDF was never accessible. The text used instead is the companion Louisiana State Police federal motor-carrier emergency declaration for the same storm and date — related and from the same event, but not the governor's proclamation itself.

## Caveats

- Document lengths vary enormously (from ~600 characters for a one-page executive order to 200,000+ characters for full bill/rule/report text like H.R. 4669, New Mexico's Hermit's Peak Fire Assistance Act, its implementing rule, or GAO-26-107774). LDA works on word proportions, so this doesn't break the model, but a handful of very long legal texts contribute disproportionately more *unique vocabulary* than the much more numerous short press releases — Topic 7 (a single document, the Hermit's Peak Act itself) is the clearest example.
- This models the documents' *own* language, not the earlier summaries of them in `state_case_study_sources.md`.
- Topic labels above are interpretation of the top terms, not an output of the model itself.
- Document IDs in this run do not match IDs from the original 62-document run — don't cross-reference old `docNNN` citations against this version's files without re-checking the id against `manifest.csv`.
- The West Virginia RISE-topic gap (see above) is a known limitation of this specific run, not a substantive finding — re-running once `wvlegislature.gov` is reachable again would likely restore it.

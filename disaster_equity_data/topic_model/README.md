# Topic model of the state case-study documents

## Setup

`fetch_documents.py` needs three Python packages not in the standard library: `pip install -r requirements.txt` (run from this folder). `parse_manifest.py`, `categorize_sources.py`, and `topic_model.R` need nothing beyond the R packages listed below.

## Method

- **Corpus**: full text of all 77 documents in `../state_case_study_sources.md`, fetched directly from their source URLs (not the short summaries in that file). As of this writing, every document has been recovered — see "Fetch notes" below for the two outages that initially blocked some of them.
- **Re-fit note**: this model was originally fit on the first 62 documents (6 states) and has since been re-run on the full set after Alabama and New Mexico were added as a 7th and 8th case study. Document IDs (`docNNN`) shifted when the source file was re-parsed (New Mexico's section was inserted before Oklahoma's), so IDs in this run do not match IDs from the original 62-document run.
- **A data-integrity bug was found and fixed during an earlier re-fit, worth disclosing**: an attempt to reuse already-fetched text from the original 62-document run by copying each file to its new (shifted) ID read from and wrote to overlapping filenames within the same directory and silently clobbered content — roughly 33 documents ended up with another document's text under the wrong ID. This was caught by hashing every file and checking for duplicate content against mismatched source URLs, not by inspection. All 33 were deleted and re-fetched fresh from their actual source URLs; a full duplicate-content re-scan afterward (repeated on every subsequent re-fit) found only the two *intentional* same-source reuses (two GAO reports cited identically for multiple states).
- **Two temporary server outages, both since resolved**: 3 West Virginia documents (`doc049`, `doc050`, `doc056`, on `wvlegislature.gov`) and 1 New Mexico document (`doc038`, on `nmlegis.gov`) were unfetchable at different points because their host domains were timing out, not because the URLs were dead. Both were rechecked later, found reachable again, and fetched cleanly (verified against the duplicate-content safety check each time). The corpus is now complete at 77/77.
- **Preprocessing**: lowercased, punctuation/numbers stripped, curly quotes/em-dashes/bullets normalized, English stopwords removed plus a custom list of procedural/legal boilerplate terms (`shall`, `pursuant`, `section`, state/agency names, month names, etc.) that would otherwise dominate topics without being substantively informative. Terms appearing in fewer than ~2% of documents were dropped.
- **Model**: Latent Dirichlet Allocation (`topicmodels::LDA`, Gibbs sampling, k = 8 topics, seed = 42), fit in R (`tm`, `topicmodels`, `tidytext`). Script: `topic_model.R`.
- **k = 8 was a judgment call**, not tuned against a fit statistic — with only 77 documents, formal tuning (e.g., perplexity on a held-out split) wasn't likely to be reliable. Treat the topic count as a reasonable starting point, not a precise estimate of "the true number of topics."

## An honest note on stability, before the results

This model has now been re-fit three times as the corpus grew from 73 to 76 to 77 documents (recovering documents lost to the issues above, not adding new material each time). **Each re-fit meaningfully reorganized which documents belong to which topic, not just the percentages.** For example, West Virginia's RISE program report (`doc050`) has landed in a distinct oversight topic in one run and in the dominant delegation-letter topic in another; Louisiana's DHS OIG report has moved between an audit topic and a claims-process topic across runs. This is a real property of fitting an 8-topic model on fewer than 100 documents with Gibbs sampling, not a bug — small corpora make topic assignments genuinely sensitive to which specific documents are present. **Treat the topic *labels and rough proportions* below as a reasonable reading of this exact corpus, not as a stable, document-level ground truth** — a different k, a different seed, or a handful of different documents could reasonably reassign specific borderline documents to a different topic.

## The 8 topics

| # | Top terms | Interpretation | Docs |
|---|---|---|---|
| 1 | people, chairman, get, well, back, know, home, just, edwards, flood, like, now | Informal/oral register: testimony and interim-committee presentations | 4 |
| 2 | response, board, education, lrc, committee, meeting, tax, stated, question, department, general, motion | State legislative process documents (Louisiana's HCR 3, Kentucky's EKSAFE and SAFE 4860 funds) | 3 |
| 3 | department, audit, costs, agency, compliance, management, services, financial, award, grant | Financial audit/compliance findings (Louisiana's HMGP audit, West Virginia's flooding committee presentation, Alabama's Single Audit) | 3 |
| 4 | cases, active, disaster, assistance, total, request, declaration, source, recovery, applications, rise, inactive | Delegation letters/declarations merged with program case-tracking language &mdash; **the dominant topic** | 37 |
| 5 | claims, fire, process, claimants, response, hermits, canyon, funds, claim, comment, compensation, peakcalf | New Mexico's Hermit's Peak/Calf Canyon Fire Assistance Act claims process, joined by Louisiana's DHS OIG oversight report | 6 |
| 6 | fiscal, year, sec, usc, inserting, striking, title, note, amount, provided, amended | A single document's own vocabulary &mdash; the Hermit's Peak/Calf Canyon Act's bill text itself | 1 |
| 7 | disaster, assistance, emergency, administrator, agency, management, mitigation, recovery, including, local, fund, flood | Formal Stafford Act / general program-administration legal language (GAO reports, admin codes, program pages, executive orders) | 19 |
| 8 | bric, fiscal, subapplications, funding, subgrants, review, femas, communities, performance, award | BRIC program funding and equity-critique sources | 4 |

**Topic 4 is the dominant topic at 48% of the corpus (37/77 documents)**, down from 51% (76 documents) and 59% (73 documents) across the last three re-fits. As the stability note above explains, don't read this declining percentage as a trend &mdash; it reflects which specific documents LDA groups together shifting with each re-fit, not a steadily diluting genre. The consistent finding across all three re-fits: formulaic delegation letters/declarations remain the largest single category by a wide margin, somewhere in the high-40s to high-50s percent of the corpus.

## State-level topic prevalence

Average topic proportion (gamma) per state &mdash; see `state_topic_prevalence.csv` for exact numbers. Highlights:
- **Mississippi** (0.48) is the most concentrated in Topic 4 (delegation letters) of any state, with almost no oversight or legislative-process material.
- **New Mexico** is overwhelmingly concentrated in Topic 5 (0.39, the Hermit's Peak/Calf Canyon claims process, now including its own Legislative Finance Committee funding-status handout) and carries most of Topic 6's weight (0.16, the Act's own bill text).
- **Alabama** splits across Topic 7 (0.25, formal program-administration language) and Topic 8 (0.18, BRIC equity critiques), with a real Topic 3 presence too (0.18, its Single Audit).
- **Kentucky** has the highest Topic 2 share (0.21, legislative process) of any state, consistent with its unusually large number of task-force and committee documents.
- **West Virginia** and **Oklahoma** both lean on Topic 7 (0.17, 0.18) in addition to Topic 4, reflecting their mix of formal agency/program documents alongside delegation letters.

## Files

- `manifest.csv` &mdash; the 77 documents parsed from `state_case_study_sources.md`, with their URLs
- `fetch_results.csv` &mdash; fetch status for all 77 (77 ok)
- `raw_text/*.txt` &mdash; fetched full text per document, 77 files (kept in git despite the project's usual practice of excluding raw pulls, because a number of these required manual browser-based recovery from bot-blocked sources and `fetch_documents.py` alone won't reproduce them)
- `topic_top_terms.csv` &mdash; top 12 terms per topic with their beta weights
- `document_dominant_topic.csv` &mdash; each document's single most probable topic and its probability
- `state_topic_prevalence.csv` &mdash; average topic proportions by state
- `categorize_sources.py` / `source_type_by_document.csv` &mdash; a separate, non-LDA categorization: each document's *institutional source type* (congressional delegation letter, GAO report, state legislature record, news media, etc.), used for the evidence-composition check in `METHODOLOGY.md`. This groups documents by who produced them, not by their content, so it's a different sort from the 8 topics above.

## Fetch notes

The original 62 documents were re-used directly where their URLs hadn't changed. Of the 15 new Alabama/New Mexico documents (two shared a URL already fetched for other states' GAO citations, leaving 13 genuinely new fetches):

- 8 fetched successfully via direct HTTP request.
- 5 were recovered via browser after a direct request failed:
  - **New Mexico's GAO-25-106862** ("Wildfires: Additional Actions Needed...") &mdash; GAO.gov blocked the direct request.
  - **New Mexico's Hermit's Peak/Calf Canyon Fire Assistance Interim Final Rule** &mdash; FEMA.gov serves this PDF only as a forced download. Substituted with the **final rule** (88 FR 59730, Aug. 29, 2023), the rule currently in effect, via its official govinfo.gov HTML mirror.
  - **Alabama's FEMA disaster-summary page** (DR-4419-AL), **Alabama Code § 31-9-81** (Justia), and **Arkansas's Hazard Mitigation Grants page** (dps.arkansas.gov) &mdash; each recovered via browser after a direct-request block.
- 2 required finding a corrected URL: **GAO-21-140** and **West Virginia's Headwaters Economics BRIC report** (`femas-bric-program-continues-to-fund-innovative-risk-reduction...`) had moved; the correct current URLs were located and used.

Two documents were temporarily unreachable due to what turned out to be host outages, not dead links, and were recovered on a later recheck:
- **New Mexico's Legislative Finance Committee handout** ("LFC Fire Recovery Funding") &mdash; `nmlegis.gov` would not resolve/connect on the first several attempts; rechecked later, the domain was reachable, and the document fetched cleanly (a real 208KB PDF, verified before use).
- **3 West Virginia documents** (`doc049`, `doc050`, `doc056`) &mdash; `wvlegislature.gov`/`code.wvlegislature.gov` timed out on every attempt at the time of the data-integrity-bug fix above; rechecked later, both subdomains were reachable, and all 3 fetched cleanly.

From the original 62-document fetch (unchanged from the first run):
- **doc009** (Louisiana, Gov. Landry's Hurricane Francine proclamation JML 24-142): the original proclamation PDF was never accessible. The text used instead is the companion Louisiana State Police federal motor-carrier emergency declaration for the same storm and date &mdash; related and from the same event, but not the governor's proclamation itself.

## Caveats

- **Topic assignments are not stable across re-fits of this corpus size** &mdash; see "An honest note on stability" above. This is the most important caveat on this page.
- Document lengths vary enormously (from ~600 characters for a one-page executive order to 200,000+ characters for full bill/rule/report text like H.R. 4669, West Virginia's SB 677, New Mexico's Hermit's Peak Fire Assistance Act, its implementing rule, Alabama's Single Audit, or GAO-26-107774). LDA works on word proportions, so this doesn't break the model, but a handful of very long legal texts contribute disproportionately more *unique vocabulary* than the much more numerous short press releases.
- This models the documents' *own* language, not the earlier summaries of them in `state_case_study_sources.md`.
- Topic labels above are interpretation of the top terms, not an output of the model itself.
- Document IDs in this run do not match IDs from the original 62-document run &mdash; don't cross-reference old `docNNN` citations against this version's files without re-checking the id against `manifest.csv`.

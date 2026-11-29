# FEMA National Risk Index data pull

Pulled: 2026-11-29

- **File**: `NRI_Table_States.csv` (414 KB zipped on the source, ~310 KB as CSV — one row per state/territory)
- **Source**: FEMA's National Risk Index (NRI), state-level summary table.
- **Original publisher**: FEMA. The original site (`hazards.fema.gov/nri`) now redirects to FEMA's Resilience Analysis and Planning Tool (RAPT) page, which surfaces the data only through an interactive GIS viewer, not a direct bulk CSV download — the same post-early-2025 pattern as CEJST and EJSCREEN going offline (see `../cejst/README.md`, `../ejscreen/README.md`).
- **Mirror used**: ICPSR's DataLumos archive, `FEMA National Risk Index`, V1 (archived 2025-02-07) — https://doi.org/10.3886/E218382V1, file `NRI_Table_States.zip`. Requires an ICPSR account (institutional sign-in) to download; downloaded manually by the project author rather than fetched programmatically.
- **Key columns used**: `STATE`, `POPULATION`, `EAL_SCORE` (Expected Annual Loss score, 0-100 percentile, FEMA's composite measure of expected annual dollar loss across 18 natural hazards, combining exposure, event frequency, and historical loss ratio), `EAL_VALT` (Expected Annual Loss, total dollar value).
- **Why this instead of a disaster count**: `pa_disasters` (used elsewhere in this project as a crude severity control) only counts declared disasters and is mechanically close to the funding outcome itself (more declared disasters -> more Public Assistance activity by definition). `EAL_SCORE` is a FEMA-modeled, pre-existing hazard-exposure measure computed independently of whether any disaster was ever declared or funded, making it a cleaner control for "how severe/exposed is this state's disaster risk" when testing whether funding tracks vulnerability.
- **Not yet done**: aggregation (trivial here — the file is already one row per state).

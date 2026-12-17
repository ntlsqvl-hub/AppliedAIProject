# AppliedAIProject

### Policy question: How can federal disaster-recovery and restoration mechanisms address the disproportionate harm that extreme weather events impose on marginalized communities in the United States?

**Audience**: State/local emergency management officials and legislators deciding how to allocate climate-resilience and disaster-recovery funding.

**Data sources**: OpenFEMA (Public Assistance and Hazard Mitigation funding), mirrors of EJSCREEN and CEJST (vulnerability indicators), FEMA's National Risk Index, and the Federal Register.

**Case studies**: 8 states (Louisiana, Kentucky, Mississippi, Oklahoma, West Virginia, Arkansas, New Mexico, Alabama), backed by 77 qualitative source documents — see `disaster_equity_data/state_case_study_sources.md`.

**Policy product**: the public website below — a 5-page web application (data, analysis, mechanics, a recommendation, and sourcing), not a separate memo document. The recommendation itself is stated plainly on the [Action Guide page](https://ntlsqvl-hub.github.io/AppliedAIProject/action-guide.html#decide).

**Project website**: https://ntlsqvl-hub.github.io/AppliedAIProject/ (5 pages: Home, Analysis, How It Works, Action Guide, Sources)

**To reproduce any result in this repo, start with [METHODOLOGY.md](METHODOLOGY.md)** — it's the single entry point tying every pipeline stage to the exact script/command that produces it, in order.

## Repository structure

```
AppliedAIProject/
├── METHODOLOGY.md            # Start here to reproduce anything
├── LICENSE
├── disaster_equity_data/     # Core pipeline: OpenFEMA + CEJST + EJSCREEN + NRI
│   ├── data/                 # Raw pulls (gitignored; see each source's own README to re-fetch)
│   ├── aggregated/           # State-level outputs tracked in git
│   ├── figures/              # The flagship funding-vs-vulnerability figure + script
│   ├── national_analysis/    # 50-state regression testing the equity-impact claim
│   ├── topic_model/          # LDA topic model + source-type/evidence-quality check
│   ├── outcomes_evidence/    # Does mitigation funding actually work once spent?
│   └── state_case_study_sources.md   # The 77-document qualitative corpus
├── federal_register_extreme_weather/ # EPA rules mentioning extreme weather/community
├── docs/                     # The GitHub Pages site — the policy product itself (Home / Analysis / How It Works / Action Guide / Sources)
└── In Class Exercises/       # Unrelated coursework, not part of this project
```

"""
Categorizes each document in manifest.csv by institutional source type
(congressional delegation letter, GAO report, state legislature record,
news media, etc.) -- an evidence-quality/provenance check on the
state_case_study_sources.md corpus, not a content-based grouping like
topic_model.R's LDA topics.

Most documents are categorized by matching the host of their first URL
against a set of known patterns. A handful of documents don't resolve
cleanly this way -- the host is a generic clearinghouse (oversight.gov),
a county/trade association reporting on a government action rather than
the government's own site (kaco.org), or there's no distinct URL at all
(a document that cross-references another state's citation instead of
repeating the URL) -- and are listed explicitly in OVERRIDES below with
the reasoning in a comment, rather than left to a heuristic that would
get them wrong.
"""
import csv
from collections import defaultdict
from pathlib import Path
from urllib.parse import urlparse

BASE = Path(__file__).parent
MANIFEST = BASE / "manifest.csv"
OUT = BASE / "source_type_by_document.csv"

# doc_id -> category, for cases the host-matching rules below can't
# resolve correctly on their own.
OVERRIDES = {
    "doc002": "state agency page",  # watershed.la.gov -- LA Office of Community Development
    "doc003": "federal Inspector General report",  # mirrored on oversight.gov; the document is a DHS OIG report
    "doc006": "governor's office (proclamation/EO)",  # gohsep.la.gov hosts the governor's own emergency declaration
    "doc008": "state legislative auditor report",  # lla.la.gov -- Louisiana Legislative Auditor, distinct from a bill/committee record
    "doc011": "news media",  # kaco.org (Kentucky Association of Counties) reporting on the governor's declaration, not the state's own site
    "doc026": "news media",  # mississippitoday.org
    "doc028": "news media",  # mississippitoday.org
    "doc031": "congressional delegation press release/letter",  # primary URL is wicker.senate.gov; mississippitoday.org is a secondary mirror
    "doc076": "state statute/regulation (legal mirror)",  # law.cornell.edu mirror of Alabama Administrative Code
    "doc077": "state statute/regulation (legal mirror)",  # law.justia.com mirror of the Code of Alabama
}

NEWS_HOSTS = (
    "kosu.org", "kgou.org", "newson6.com", "theblackwallsttimes.com",
    "oklahomafarmreport.com", "wvxu.org", "gaylordnews",
)


def categorize(doc_id: str, url: str) -> str:
    if doc_id in OVERRIDES:
        return OVERRIDES[doc_id]
    if not url:
        return "cross-reference (no distinct URL; shares another state's citation)"
    host = urlparse(url).netloc.lower()
    if "gao.gov" in host:
        return "GAO report"
    if "oig.dhs.gov" in host or "hudoig.gov" in host:
        return "federal Inspector General report"
    if "fema.gov" in host:
        return "FEMA (federal agency)"
    if "fmcsa.dot.gov" in host:
        return "federal agency (DOT/FMCSA)"
    if host.endswith(".senate.gov") or host.endswith(".house.gov"):
        return "congressional delegation press release/letter"
    if "govinfo.gov" in host:
        return "federal bill/rule text"
    if "legis" in host or "legislature" in host:
        return "state legislature (bill/committee record)"
    if "governor" in host:
        return "governor's office (proclamation/EO)"
    if host.endswith(".arkansas.gov") or "oklahoma.gov" in host or host.endswith("ppc.ky.gov"):
        return "state agency page"
    if "law.justia.com" in host or "law.cornell.edu" in host:
        return "state statute/regulation (legal mirror)"
    if "headwaterseconomics.org" in host:
        return "nonprofit research (Headwaters Economics)"
    if any(d in host for d in NEWS_HOSTS):
        return "news media"
    return f"UNRESOLVED ({host}) -- add an override"


def main():
    with open(MANIFEST, newline="", encoding="utf-8") as f:
        rows = list(csv.DictReader(f))

    out_rows = []
    by_state = defaultdict(lambda: defaultdict(int))
    for r in rows:
        url = r["urls"].split("|")[0] if r["urls"] else ""
        category = categorize(r["id"], url)
        out_rows.append({"id": r["id"], "state": r["state"], "title": r["title"],
                          "url": url, "source_type": category})
        by_state[r["state"]][category] += 1

    with open(OUT, "w", newline="", encoding="utf-8") as f:
        w = csv.DictWriter(f, fieldnames=["id", "state", "title", "url", "source_type"])
        w.writeheader()
        w.writerows(out_rows)

    unresolved = [r for r in out_rows if r["source_type"].startswith("UNRESOLVED")]
    if unresolved:
        print(f"WARNING: {len(unresolved)} documents could not be categorized -- add an override:")
        for r in unresolved:
            print(f"  {r['id']} {r['state']} - {r['title'][:60]} ({r['url']})")

    print(f"\nWrote {len(out_rows)} rows to {OUT.name}\n")
    for state in by_state:
        total = sum(by_state[state].values())
        breakdown = ", ".join(f"{n} {c}" for c, n in sorted(by_state[state].items(), key=lambda x: -x[1]))
        print(f"{state} ({total}): {breakdown}")


if __name__ == "__main__":
    main()

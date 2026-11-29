import re, csv, json

SRC = "/Users/natalieesquivel/Downloads/AppliedAIProject/disaster_equity_data/state_case_study_sources.md"
OUT = "/Users/natalieesquivel/Downloads/AppliedAIProject/disaster_equity_data/topic_model/manifest.csv"

with open(SRC, encoding="utf-8") as f:
    text = f.read()

# Split into state sections by "## StateName (" headers
sections = re.split(r"^## (.+?) \(\d+\)\s*$", text, flags=re.M)
# sections[0] is preamble; then alternating: state, body, state, body...
rows = []
item_id = 1
for i in range(1, len(sections), 2):
    state = sections[i].strip()
    body = sections[i+1]
    # numbered list items: start with "N. **Title**" up to next "N." or end
    items = re.findall(r"^\d+\.\s+(.*?)(?=^\d+\.\s|\Z)", body, flags=re.S | re.M)
    for item in items:
        title_match = re.search(r"\*\*(.+?)\*\*", item)
        title = title_match.group(1) if title_match else item[:80]
        urls = re.findall(r"https?://[^\s)>\]]+", item)
        urls = [u.rstrip('.,;') for u in urls]
        rows.append({
            "id": f"doc{item_id:03d}",
            "state": state,
            "title": title.strip(),
            "urls": "|".join(urls),
        })
        item_id += 1

with open(OUT, "w", newline="", encoding="utf-8") as f:
    w = csv.DictWriter(f, fieldnames=["id", "state", "title", "urls"])
    w.writeheader()
    w.writerows(rows)

print(f"Wrote {len(rows)} rows to {OUT}")
for r in rows:
    print(r["id"], r["state"], "-", r["title"][:70], "->", len(r["urls"].split("|")), "url(s)")

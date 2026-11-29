import csv
import io
import re
import time
from pathlib import Path

import requests
from bs4 import BeautifulSoup
from pypdf import PdfReader

BASE = Path("/Users/natalieesquivel/Downloads/AppliedAIProject/disaster_equity_data/topic_model")
MANIFEST = BASE / "manifest.csv"
RAW_DIR = BASE / "raw_text"
RAW_DIR.mkdir(exist_ok=True)

HEADERS = {
    "User-Agent": "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 "
                  "(KHTML, like Gecko) Chrome/120.0 Safari/537.36"
}

MIN_CHARS = 200  # below this, treat as failed/too-thin extraction


def fetch_url(url, timeout=25):
    resp = requests.get(url, headers=HEADERS, timeout=timeout, allow_redirects=True)
    resp.raise_for_status()
    content_type = resp.headers.get("Content-Type", "").lower()
    is_pdf = "pdf" in content_type or url.lower().endswith(".pdf")
    return resp.content, is_pdf


def extract_pdf_text(raw_bytes):
    reader = PdfReader(io.BytesIO(raw_bytes))
    pages = []
    for page in reader.pages:
        try:
            pages.append(page.extract_text() or "")
        except Exception:
            pages.append("")
    return "\n".join(pages)


def extract_html_text(raw_bytes):
    soup = BeautifulSoup(raw_bytes, "html.parser")
    for tag in soup(["script", "style", "nav", "header", "footer", "noscript"]):
        tag.decompose()
    text = soup.get_text(separator="\n")
    lines = [ln.strip() for ln in text.splitlines()]
    lines = [ln for ln in lines if ln]
    return "\n".join(lines)


def clean_text(text):
    text = re.sub(r"\n{3,}", "\n\n", text)
    return text.strip()


def main():
    with open(MANIFEST, newline="", encoding="utf-8") as f:
        rows = list(csv.DictReader(f))

    results = []
    for row in rows:
        doc_id = row["id"]
        state = row["state"]
        title = row["title"]
        urls = [u for u in row["urls"].split("|") if u]

        if not urls:
            results.append({"id": doc_id, "state": state, "title": title, "status": "no_url",
                             "chars": 0, "urls": ""})
            continue

        combined_text = []
        errors = []
        for url in urls:
            try:
                raw, is_pdf = fetch_url(url)
                if is_pdf:
                    text = extract_pdf_text(raw)
                else:
                    text = extract_html_text(raw)
                text = clean_text(text)
                if text:
                    combined_text.append(f"[SOURCE: {url}]\n{text}")
            except Exception as e:
                errors.append(f"{url} -> {type(e).__name__}: {e}")
            time.sleep(0.5)

        full_text = "\n\n".join(combined_text)
        n_chars = len(full_text)

        if n_chars >= MIN_CHARS:
            out_path = RAW_DIR / f"{doc_id}.txt"
            out_path.write_text(full_text, encoding="utf-8")
            status = "ok"
        else:
            status = "failed_thin_or_empty"

        results.append({
            "id": doc_id, "state": state, "title": title, "status": status,
            "chars": n_chars, "urls": " | ".join(urls),
            "errors": " ;; ".join(errors) if errors else "",
        })
        print(f"{doc_id} [{status}] {n_chars} chars - {title[:60]}")

    with open(BASE / "fetch_results.csv", "w", newline="", encoding="utf-8") as f:
        w = csv.DictWriter(f, fieldnames=["id", "state", "title", "status", "chars", "urls", "errors"])
        w.writeheader()
        for r in results:
            r.setdefault("errors", "")
            w.writerow(r)

    ok = sum(1 for r in results if r["status"] == "ok")
    print(f"\n{ok}/{len(results)} succeeded")


if __name__ == "__main__":
    main()

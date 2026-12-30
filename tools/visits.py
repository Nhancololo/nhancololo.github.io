# Writes visit totals by country, read from GoatCounter, to a JSON file.
import json
import os
import sys
import time
import urllib.error
import urllib.parse
import urllib.request
from datetime import datetime, timezone

API = os.environ.get("GOATCOUNTER_API",
                     "https://alex-monito-nhancololo.goatcounter.com/api/v0")


def get(query):
    request = urllib.request.Request(
        API + "/stats/locations?" + urllib.parse.urlencode(query),
        headers={"Authorization": "Bearer " + os.environ["GOATCOUNTER_TOKEN"],
                 "Content-Type": "application/json"})
    for wait in (10, 30, 60, None):
        try:
            with urllib.request.urlopen(request, timeout=30) as reply:
                return json.load(reply)
        except OSError as error:
            body = error.read() if hasattr(error, "read") else b""
            print(error, body[:300].decode(errors="replace"), file=sys.stderr)
            if wait is None or getattr(error, "code", 0) in (401, 403):
                raise
            time.sleep(wait)


def totals(name):
    rows, more = [], True
    while more:
        page = get({"include_paths": "visit-" + name, "path_by_name": "true",
                    "start": "2026-01-01T00:00:00Z", "limit": 100,
                    "offset": len(rows)})
        rows += page["stats"]
        more = page["more"] and bool(page["stats"])
        time.sleep(0.5)
    countries = [{"id": r["id"], "count": r["count"]} for r in rows]
    return {"total": sum(r["count"] for r in rows), "countries": countries}


try:
    data = {name: totals(name) for name in ("site", "book")}
except OSError as error:
    if getattr(error, "code", 0) in (401, 403):
        raise
    # no output file, so the totals already published are kept
    print(f"::warning::GoatCounter unavailable, totals not updated: {error}")
    sys.exit(0)
data["updated"] = datetime.now(timezone.utc).isoformat(timespec="seconds")
with open(sys.argv[1], "w", encoding="utf-8") as out:
    json.dump(data, out)

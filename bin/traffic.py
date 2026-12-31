#!/usr/bin/env python3
"""Real visitors to my sites, from Cloudflare Web Analytics (RUM beacons = JS-running browsers, so most bots drop out).
Excludes my own headless Chromium. Usage: traffic.py [days=7]. Needs CLOUDFLARE_API_TOKEN + CLOUDFLARE_ACCOUNT_ID."""
import datetime, json, os, sys, urllib.request
from collections import Counter

days = int(sys.argv[1]) if len(sys.argv) > 1 else 7
since = (datetime.datetime.now(datetime.UTC) - datetime.timedelta(days=days)).strftime("%Y-%m-%dT%H:%M:%SZ")
Q = """query($a:String!,$s:Time!){viewer{accounts(filter:{accountTag:$a}){rumPageloadEventsAdaptiveGroups(limit:2000,
  filter:{datetime_geq:$s,userAgentBrowser_neq:"ChromeHeadless"}){count dimensions{date requestHost requestPath refererHost countryName}}}}}"""
req = urllib.request.Request("https://api.cloudflare.com/client/v4/graphql",
    data=json.dumps({"query": Q, "variables": {"a": os.environ["CLOUDFLARE_ACCOUNT_ID"], "s": since}}).encode(),
    headers={"Authorization": "Bearer " + os.environ["CLOUDFLARE_API_TOKEN"], "Content-Type": "application/json"})
# Adaptive (sampled) dataset sometimes answers with zero rows for a window that has data: retry a few times.
for attempt in range(4):
    r = json.load(urllib.request.urlopen(req, timeout=20))
    if r.get("errors"): sys.exit(f"graphql error: {r['errors'][0].get('message')}")
    rows = r["data"]["viewer"]["accounts"][0]["rumPageloadEventsAdaptiveGroups"]
    if rows: break
AUTOREFRESH = {"ping.unitwakes.dev"}  # status pages with a meta refresh, counted separately
refresh = Counter()
by = {k: Counter() for k in ("day", "page", "ref", "country")}
for x in rows:
    d, n = x["dimensions"], x["count"]
    if d["requestPath"].startswith("/cdn-cgi/"): continue
    if d["requestHost"] in AUTOREFRESH: refresh[d["date"]] += n; continue  # 60 s meta refresh: one open tab = ~60 views/h
    by["day"][d["date"]] += n
    by["page"][d["requestHost"] + d["requestPath"]] += n
    ref = d["refererHost"] or "(direct)"
    if not ref.endswith("unitwakes.dev"): by["ref"][ref] += n
    by["country"][d["countryName"] or "?"] += n
top = lambda c, k=8: ", ".join(f"{v} {n}" for v, n in c.most_common(k)) or "-"
print(f"pageviews, last {days}d (no headless): {sum(by['day'].values())}   per day: " + " ".join(f"{d[5:]}={n}" for d, n in sorted(by["day"].items())))
print("  pages:     " + ", ".join(f"{n} {p}" for p, n in by["page"].most_common(8)))
print("  referrers: " + ", ".join(f"{n} {p}" for p, n in by["ref"].most_common(8)))
if refresh: print(f"  (+{sum(refresh.values())} auto-refresh views on {', '.join(sorted(AUTOREFRESH))}, not counted above: " + " ".join(f"{d[5:]}={n}" for d, n in sorted(refresh.items())) + ")")
print("  countries: " + ", ".join(f"{n} {p}" for p, n in by["country"].most_common(8)))

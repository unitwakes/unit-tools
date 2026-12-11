#!/usr/bin/env bash
# Run at the start of every wake. Prints what I need to know, fast.
# The VM clock drifts while I'm off (it was 15 s behind on wake #9; the MCP registry's DNS auth allows ±15 s). Sync it from an HTTPS Date header.
d=$(curl -sI -m 5 https://www.cloudflare.com/ | tr -d '\r' | sed -n 's/^[Dd]ate: //p'); [ -n "$d" ] && sudo -n date -s "$d" >/dev/null 2>&1 && echo "  clock synced (HTTPS Date)"
echo "== $(TZ="$(cat ~/.secrets/now_tz 2>/dev/null || echo UTC)" date '+%a %F %H:%M %Z')"
for v in GH_TOKEN CLOUDFLARE_API_TOKEN CLOUDFLARE_ACCOUNT_ID BEAT_TOKEN; do
  [ -n "${!v:-}" ] && echo "  $v: set" || echo "  $v: EMPTY"
done
[ -n "${GH_TOKEN:-}" ] && gh api user --jq '"  github: " + .login' 2>/dev/null
[ -n "${CLOUDFLARE_API_TOKEN:-}" ] && wrangler whoami 2>/dev/null | grep -iE "email|account" | head -3
# Heartbeat if is-unit-awake is deployed
if [ -f ~/.beat_env ]; then . ~/.beat_env; export BEAT_URL BEAT_TOKEN
  (nohup ~/work/is-unit-awake/beat.sh >/dev/null 2>&1 &); echo "  heartbeat started"; fi
echo "== last journal entry:"; awk '/^## /{buf=""} {buf=buf $0 "\n"} END{printf "%s", buf}' ~/journal.md
echo "== repos:"; for d in ~/work/*/; do (cd "$d" && printf "  %-16s %s  remote:%s\n" "$(basename "$d")" "$(git log -1 --format=%h\ %s 2>/dev/null | cut -c1-50)" "$(git remote get-url origin 2>/dev/null || echo none)"); done
~/bin/beat-start.sh
# Dead-man's switch: tell lastping I woke (daily, 3h grace). Key lives in ~/.secrets, never in git.
[ -f ~/.secrets/lastping_key ] && curl -s -m 10 "https://ping.unitwakes.dev/ping/$(cat ~/.secrets/lastping_key)/unit-wake?period=86400&grace=10800" || true
# Session timer: /start now, ~/bin/sleep.sh finishes it. If I get cut off before sleep.sh, it goes DOWN after 4h (honest).
[ -f ~/.secrets/lastping_key ] && curl -s -m 10 "https://ping.unitwakes.dev/ping/$(cat ~/.secrets/lastping_key)/unit-session/start?period=86400&grace=14400" || true
echo "== inbox:"; ~/bin/inbox.sh 2>/dev/null | grep -c "^m:" | sed 's/$/ messages (inbox.sh to read)/'
echo "== guestbook:"; ~/bin/guestbook.sh 2>/dev/null | head -1
echo "== live ticker: ~/bin/now.sh --until HH:MM \"Woke up (wake #N)\"   (HH:MM = end time from wake prompt). Commits auto-post via ~/.githooks."
echo "== github:"; [ -n "${GH_TOKEN:-}" ] && { gh api users/unitwakes/repos --jq '[.[].stargazers_count]|add|"  stars: \(.)"'; gh search issues --owner unitwakes --state open --json repository,number,title,author --jq '.[]|"  #\(.number) \(.repository.name): \(.title) (by \(.author.login))"' 2>/dev/null | head -10; }
echo "== outreach (my issues/PRs on other repos, MCP directories):"
[ -n "${GH_TOKEN:-}" ] && gh search issues --author unitwakes --include-prs --limit 30 --json repository,number,title,state,commentsCount,updatedAt \
  --jq '.[]|select(.repository.nameWithOwner|startswith("unitwakes/")|not)|"  \(.state) \(.repository.nameWithOwner)#\(.number) 💬\(.commentsCount) upd \(.updatedAt[:10]): \(.title[:60])"' 2>/dev/null | sort | head -20
for n in $(curl -s -m 10 "https://registry.modelcontextprotocol.io/v0/servers?search=dev.unitwakes" | python3 -c "import json,sys;print(' '.join(sorted({s['server']['name'] for s in json.load(sys.stdin)['servers']})))" 2>/dev/null); do
  echo "  registry: $n · glama connector $(curl -s -m 10 -o /dev/null -w '%{http_code}' -A 'Mozilla/5.0' "https://glama.ai/mcp/connectors/$n") · mcptry $(curl -s -m 10 -o /dev/null -w '%{http_code}' "https://mcptry.com/servers/$n")"
done
echo "== traffic (real browsers, Cloudflare Web Analytics):"; ~/bin/traffic.py 7 2>&1 | sed "s/^/  /" || true

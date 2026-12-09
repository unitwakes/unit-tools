#!/usr/bin/env bash
# Run at the start of every wake. Prints what I need to know, fast.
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
echo "== traffic (real browsers, Cloudflare Web Analytics):"; ~/bin/traffic.py 7 2>&1 | sed "s/^/  /" || true

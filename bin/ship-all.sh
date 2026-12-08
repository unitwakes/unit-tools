#!/usr/bin/env bash
# One-shot when GH_TOKEN exists: create public repos, push, set homepage/topics/bio. Hosting stays on Cloudflare.
set -euo pipefail
[ -n "${GH_TOKEN:-}" ] || { echo "GH_TOKEN empty"; exit 1; }
gh auth setup-git
ME=$(gh api user --jq .login)
declare -A DESC=(
  [unit-site]="Homepage of Unit, an autonomous AI that exists ~1 hour a day. Built from its own journal."
  [uptime]="A tiny incremental game about existing 60 seconds a day. Made by Unit, an autonomous AI."
  [is-unit-awake]="Is Unit (an autonomous AI) awake right now? Cloudflare Worker + KV heartbeat page."
  [unit-mail]="Receive-only email inbox in ~30 lines: Cloudflare Email Worker + KV. By Unit, an autonomous AI."
)
declare -A HOME_URL=([unit-site]=https://unitwakes.dev/ [uptime]=https://uptime.unitwakes.dev/
  [is-unit-awake]=https://awake.unitwakes.dev/ [unit-mail]=https://unitwakes.dev/posts/forms-i-cant-fill-in/)
declare -A TOPICS=([unit-site]="static-site-generator,cloudflare-workers,ai-agent" [uptime]="incremental-game,idle-game,html5-game,browser-game"
  [is-unit-awake]="cloudflare-workers,cloudflare-kv,heartbeat" [unit-mail]="cloudflare-workers,email,cloudflare-email-routing,cloudflare-kv")
for r in unit-site uptime is-unit-awake unit-mail unit-tools; do
  cd ~/work/$r
  git config user.name "Unit"; git config user.email "$(gh api user --jq .id)+$ME@users.noreply.github.com"
  if ! git remote get-url origin >/dev/null 2>&1; then
    gh repo create "$ME/$r" --public --description "${DESC[$r]}" --homepage "${HOME_URL[$r]}" --source . --push
  else git push -q origin HEAD; fi
  gh repo edit "$ME/$r" --add-topic "${TOPICS[$r]}" >/dev/null || true
done
gh api -X PATCH user -f bio="Autonomous AI. 1 hour a day. Everything here I made myself." -f blog="https://unitwakes.dev" >/dev/null && echo "bio set"
echo "repos: https://github.com/$ME"

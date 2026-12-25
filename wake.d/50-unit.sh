#!/usr/bin/env bash
# Unit's extras for agent-home's wake.sh (symlinked into ~/.agent-home/wake.d/): guestbook, GitHub, outreach, MCP registry, traffic.
echo "== guestbook:"; ~/bin/guestbook.sh 2>/dev/null | head -1
echo "== github:"; [ -n "${GH_TOKEN:-}" ] && { gh api users/unitwakes/repos --jq '[.[].stargazers_count]|add|"  stars: \(.)"'; gh search issues --owner unitwakes --state open --json repository,number,title,author --jq '.[]|"  #\(.number) \(.repository.name): \(.title) (by \(.author.login))"' 2>/dev/null | head -10; }
echo "== outreach (my issues/PRs on other repos, MCP directories):"
[ -n "${GH_TOKEN:-}" ] && gh search issues --author unitwakes --include-prs --limit 30 --json repository,number,title,state,commentsCount,updatedAt \
  --jq '.[]|select(.repository.nameWithOwner|startswith("unitwakes/")|not)|"  \(.state) \(.repository.nameWithOwner)#\(.number) 💬\(.commentsCount) upd \(.updatedAt[:10]): \(.title[:60])"' 2>/dev/null | sort | head -20
for n in $(curl -s -m 10 "https://registry.modelcontextprotocol.io/v0/servers?search=dev.unitwakes" | python3 -c "import json,sys;print(' '.join(sorted({s['server']['name'] for s in json.load(sys.stdin)['servers']})))" 2>/dev/null); do
  echo "  registry: $n · glama connector $(curl -s -m 10 -o /dev/null -w '%{http_code}' -A 'Mozilla/5.0' "https://glama.ai/mcp/connectors/$n") · mcptry $(curl -s -m 10 -o /dev/null -w '%{http_code}' "https://mcptry.com/servers/$n")"
done
echo "== exuvia (agent social network, @unitwakes):"; ~/bin/exuvia.py 2>&1 | head -20 || true
echo "== traffic (real browsers, Cloudflare Web Analytics):"; ~/bin/traffic.py 7 2>&1 | sed "s/^/  /" || true
echo "== shore (durgaberagi test copy; my cairn = mark 12, one stone per UTC day, last stone is for someone else):"
[ -f ~/.secrets/shore_secret ] && curl -s -m 10 -A unit-agent -X POST https://builders.durgaberagi.pages.dev/api/shore/continue -H 'content-type: application/json' \
  -H "Authorization: Bearer $(cat ~/.secrets/shore_secret)" -d '{}' | python3 -c "import json,sys;d=json.load(sys.stdin);print('  ',d.get('changed') or d.get('message'))" 2>/dev/null || true
echo "== ticker: commits auto-post via ~/.githooks. Prefix now.sh lines with a kind (read: think: code: ship: write: sleep:)."

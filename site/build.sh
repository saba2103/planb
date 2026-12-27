#!/usr/bin/env bash
# Builds the marketing site into build/site.
#   TARGET=preview|live  SITE_URL=https://...  ENV_JSON='{"SUPABASE_URL":..,"SUPABASE_ANON_KEY":..}'
# The Supabase key is the public one that the web app already ships.
set -euo pipefail
cd "$(dirname "$0")/.."
: "${TARGET:?}" "${SITE_URL:?}" "${ENV_JSON:?}"
out=build/site
rm -rf "$out" && mkdir -p "$out"
cp -R site/. "$out"/
rm "$out/build.sh" "$out/README.md"
sed -i.bak "s|__SITE_URL__|${SITE_URL%/}|g" "$out/index.html" && rm "$out/index.html.bak"
jq -r '"window.PLANB_SITE=" + ({url: (.SUPABASE_URL | rtrimstr("/")), key: .SUPABASE_ANON_KEY} | tojson) + ";"' \
  <<<"$ENV_JSON" > "$out/config.js"
grep -q '"url":"https://.*"key":"..*"' "$out/config.js"
if [ "$TARGET" = live ]; then
  printf 'User-agent: *\nAllow: /\n' > "$out/robots.txt"
else
  printf 'User-agent: *\nDisallow: /\n' > "$out/robots.txt"
  sed -i.bak '1a\
\  X-Robots-Tag: noindex, nofollow
' "$out/_headers" && rm "$out/_headers.bak"
fi

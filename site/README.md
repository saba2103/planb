# Marketing site

Plain HTML, CSS and JavaScript, separate from the Flutter app. It has its own Cloudflare Pages project, `planbapp-site`.

- `index.html` + `app.js`: the landing page. `privacy.html`, `terms.html`: copies of the drafts kept in the planning project; change both together.
- The day ring hands over to the calculator: past the end of the day section, `fly()` in `app.js` moves the calculator's own ring from the day ring's place to its own, driven by scroll. The day's blocks (`D`) and the calculator's (`blocks`) must keep the same order and count. It is off when the visitor prefers reduced motion.
- `404.html` + `404.js`: the "25th hour" page, shown for any address that doesn't exist. The script is a separate file because `_headers` blocks inline scripts, and every path starts with `/` because the page can appear at any depth. The web app has its own copy in `web/lost/`; change both together.
- `img/`: app screens exported from the landing page section in Figma (node 2394:80088). Export them again when the app's look changes.
- `_headers` allows Cloudflare Web Analytics (no cookies). Turn it on in Cloudflare: Pages project → Metrics → Web Analytics; the script is added on the next deployment.
- "Request an invite" calls the `request_invite` database function (`supabase/migrations/20261227000001_invite_requests.sql`). Nobody can read the list with the public key; see it in the Supabase dashboard, table `invite_requests`.
- `.github/workflows/site-deploy.yml` publishes a preview, hidden from search engines, on pull requests and on `main`. The live site is published only by hand: Actions → Site Deploy → Run workflow → `live`.

Build locally: `TARGET=preview SITE_URL=http://localhost:8080 ENV_JSON="$(cat env/staging.json)" site/build.sh`, then serve `build/site`.

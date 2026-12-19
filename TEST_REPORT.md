# V13 test report — 2026-12-19

## Passed checks executed
- Extracted source V12 HTML and ZIP, confirmed 191 unique SKU items and 23 categories. Compared the full set of SKU, English names and category triples against V12; identical.
- Generated an independent responsive HTML frontend with bundled WebP cover and the supplied logo. Both image assets decode and were inspected separately. HTML IDs unique, XML pom parsed, 191 SQL seed entries verified.
- JavaScript syntax checked with Node.
- Executed the actual page script with a simulated DOM (see unit-test.cjs): unique SKU, English/Arabic/Spanish fields and translation dictionary parity; Arabic RTL and Spanish LTR, SKU/Arabic/Spanish and alias search, category-and-color filter, quantity bounds, cart state persistence, 23 department buttons, escaped dynamic HTML, CSV injection guard, preview flag, initial owner hidden, two embedded image assets.
- ZIP integrity check at packaging.

## Not passed / not run
- Playwright tried to start Chromium, but /usr/lib/chromium/chromium was missing. No actual browser rendering, device layout or interactive end-to-end test completed. The Playwright script is included for retest with compatible Chromium installed.
- No Maven, PostgreSQL or Docker binaries available in execution environment. Java source, SQL migration and Docker build not compiled or executed. SQL permissions and stock transitions have been designed, not verified against live Supabase.
- No Supabase credentials, SMTP secrets or business email supplied; customer sign-up, real auth, password reset, database writes, cross-user isolation, email delivery and admin stock/photo actions require staging verification. No real requests sent.
- No exact product photos were rights-verified; authorized photo manifest has 191 pending records. Cover is AI-generated representative photography-style art. No third-party product photography copied.
- Translation coverage verified structurally and reviewed in text, but no independent native linguist certified each translation.
- Existing V12 published site not changed.

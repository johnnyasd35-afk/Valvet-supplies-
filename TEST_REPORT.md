# V14 verification report (2026-12-19)

## Executed and passed
- 191 unique catalog SKUs, 23 departments; English, Arabic and Spanish localized product names/categories and UI dictionary.
- Node simulated-DOM execution of real JavaScript: localized search and aliases, SKU search, filters, Arabic RTL, language selection, cart quantity and persistence, department count, escaping, CSV formula injection protection, preview mode and no default owner access, bulk list validation.
- 191 embedded supplier photographic SKU mappings; 171 unique WebP files decoded/optimized; 136 matched by supplier catalog description, 55 reference photos, labels and traceability. Supplier listing is not a physical inventory verification. A collage of downloaded files was inspected.
- Java 17 standalone OrderPdf renderer executable: 3-item sample generated and opened, US Letter one page; 191-item stress test generated 16 pages; visual quality of sample inspected. No actual order or email sent.
- Source JS syntax validation (script content only, without HTML closing tags).

## Not verified end-to-end
- A full Chromium/Playwright browser run was blocked by browser binaries/downloads in the execution environment; simulated DOM is not browser layout testing. The supplied browser script is for follow-up testing.
- Maven dependency download was blocked by network/proxy errors, so the complete Spring Boot build and Docker/Render deployment were not executed here. Test in staging; the standalone Java PDF generator, not the full backend, was executed.
- No live Supabase database changes, login, authorization/RLS integration tests, or stock concurrency tests performed. Schema and migration supplied; stage with real configuration.
- No Resend or SMTP sender credentials/verified sender supplied. Code targets Velvetusa@outlook.com, builds PDF attachment and has persistent delivery queue, but actual delivery, retries and receipt are unverified. Verify an actual test order and the receiving mailbox before going live.
- The same product catalog from V13 is preserved. Translations are authored, not certified; verify specialized terminology with suppliers.
- The published site, GitHub repo, Render service and production database were left untouched.

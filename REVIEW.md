# REVIEW.md — Fireshark Tech website

Instructions for AI code review, including the headless review that runs on
every PR (Codex with no tools: it sees only this file, the PR text and the
diff, so the rules it needs are written out here). Findings never approve or
block a merge on their own; the agent that opened the PR reads them and fixes
each valid P0/P1 or says on the PR why it is not valid.

## Baseline

- Report actionable P0, P1 and P2 defects, and P3 only when there is a concrete
  correctness or operational impact. Do not inflate severity.
- For each finding give severity, file/line, a reproducible failure scenario,
  impact and a short fix. Skip speculative, cosmetic or unrelated pre-existing
  issues.
- A bug fix must come with a regression test that fails without the fix; a
  weakened, skipped or deleted test is a finding unless the PR explains why and
  replaces it with stronger coverage.
- Secrets, tokens, credentials or private keys in the diff are always P0.

This is a static GitHub Pages site (`fireshark.tech`) with no build and no test
suite. The full rules are in `AGENTS.md`. Merging to `main` publishes the
site.

## Passes (report only what the diff touches)

1. **Store and brand rules** — never put Sony, BRAVIA or another manufacturer
   brand in an app name, card `<h3>`, page `<title>`, `og:title`,
   `twitter:title`, H1 or structured-data `name`. SonLink must say it supports
   Sony BRAVIA TVs only; any page that names a brand carries a trademark /
   non-affiliation notice (`scripts/check_sonlink_brand_neutral.rb` enforces
   this). Breaking any of these is a P1.
2. **Products** — SonLink and SuperMote stay separate products, so a change that
   merges or removes either is a finding. Pon Pon Math stays App Store only.
3. **Must-keep files** — `CNAME` (the domain), `app-ads.txt` (AdMob; a removed
   or broken line stops ad revenue) and `robots.txt` / `sitemap.xml`
   consistency. Changing `CNAME` or `app-ads.txt` without a reason is a P1.
4. **Links** — store links point at the right app; detail pages are linked as
   `apps/<slug>/index.html`; no broken relative paths, images or anchors; the
   clickable-card overlay keeps the download buttons clickable
   (`z-index`).
5. **Pages** — each page stays self-contained (inline CSS, own meta, OG tags and
   favicon); the layout works at the 900px (and 600px on SonLink) breakpoints;
   images have `alt` text and stay a sensible size.
6. **Privacy and legal** — pages under `legal/` stay accurate for the apps'
   ads and data use; no third-party trackers or scripts are added unasked.

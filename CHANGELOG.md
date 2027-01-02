# Moonfin build changelog

Per‑version release notes for every platform build published to terfin, newest first.
Each build run **prepends** its entry here and updates `updates.json` (the manifest apps check for updates).

<!-- NEW ENTRIES ARE PREPENDED BELOW THIS LINE -->

## android v3.0.14 — 2027-01-02

Update prompt now reliably appears on app launch whenever a newer version is available (and again each launch until you install it) — previously a 24h check throttle could suppress it. Plus the 'unable to retrieve' detail-page fix from 3.0.13.


## android v3.0.13 — 2027-01-02

Fix: 'Unable to retrieve movie' on detail pages no longer appears on a transient hiccup — the app now silently auto-retries failed reads everywhere (not just the discover grid), so a momentary Jellyseerr/TMDB blip recovers on its own.


## android v3.0.12 — 2026-12-31

Backend (live): regional titles no longer mis-match to a same-named older film — year-gated at grab + auto-import, with a Radarr-bypass for titles not on TMDB; finished downloads import headlessly; wrong-year posters/metadata (e.g. Sathyavan) auto-correct to the right film.


## android v3.0.11 — 2026-12-30

Update popup no longer gets stuck: 'notified' is only latched after the prompt actually shows (fixes Windows no-popup); cooldown only on successful check.


## android v3.0.10 — 2026-12-30

4K badge now resolves compound quality strings (WEBDL-2160p → 4K/ULTRA HD). Backend (live): canonical poster/metadata per Content ID, year-gated matching + wrong-year poster repair.


## android v3.0.9 — 2026-12-29

Update prompt is now a modal popup on launch (Android/Windows) instead of an easy-to-miss 7s banner — Download / release notes / Later.


## android v3.0.8 — 2026-12-28

Picker polish: smooth Download→Cancel pill morph, arrow-only download animation, instant Cancel→Download. Backend (live): universal Content ID identity across components, IMDb-preferred ratings, orphaned-download rescue + Delete cleanup.


## android v3.0.7 — 2026-12-27

UHD-style 4K/1080p/720p quality badges app-wide (gold/silver/bronze); IMDb rating fallback for near-full ratings coverage


## android v3.0.6 — 2026-12-25

Storage Manager (attach local/NAS/cloud), smart search + movie ratings (TMDB/IMDb/OMDb), regional & picker rating badges, discover auto-retry


## android v3.0.5 — 2026-12-19

mobile Discover tab opens Terfin


## android v3.0.4 — 2026-12-19

single updater (our repo, one-click); Terfin; android release signing


## android v3.0.2 — 2026-12-19

test one-command release


## windows v3.0.1 — 2026-12-19

v3.0.1 self-update test


## android v3.0.1 — 2026-12-19

v3.0.1 self-update test


## android v3.0.0 — 2026-12-19

in-app self-updater + android build


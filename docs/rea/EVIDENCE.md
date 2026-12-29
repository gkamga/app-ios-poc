# REA Session — TapCook public web target

Tooling: REA MCP (`rea-agents` 7.1.0) browser scenario provider
`rea-playwright-browser-scenario` v1, connected to a controlled headless
Chromium (`159.0.8154.113`) over loopback CDP (`http://127.0.0.1:9222`).
Viewport 430×932 @2x, en-US, light, reduced-motion, service workers blocked.

Operations ran as declared controlled replays (status: completed). Coverage is
"incomplete" for `events` because no event families were requested; this does
not affect DOM/accessibility/screenshot capture, which are complete.

## Retained Evidence (MCP session, memory — inspectable now)

| Page | Observed record (provider: rea-playwright-browser-scenario) | Derived summary |
|---|---|---|
| https://tapcook.co/ | `ev_acfc2210d4a0ccfbca800f005f3e5153e86a70d3f3990a58bee15c5a77ae567e` | `ev_69cf9dc1d4dfebac7270fc0bc6d51e72bdaf8dc1a97f0bb7490db8cd74bc798b` |
| https://tapcook.co/privacy | `ev_786bbf60adb661022bc421477dc9214519ffe1f7263a4ba2723ce7e3e7519ced` | `ev_84c0734a9528780c89cd8e2cb7d2a8d105576db2e0a3f4805f14ddb17192838e` |
| https://tapcook.co/terms | `ev_ef787a7371b15a8427eab367f83d4aa1ad0b69d5a49770fd9aba81f25eb36e1c` | `ev_6b2aed731477c04fd97caa66ef61b845bc69d8ae0132d0b3e5fbfbd8a15655fb` |

Each observed record carries DOM, accessibility text, URL and (for `/`) a
430×932 PNG screenshot (sha256 `8b097282b16216a91ab64d78ab362602f15c7247c7ca31ebee4a8b9d49b96d41`).

## Durable export (disk)

- `tapcook-home-evidence.json` — complete canonical Evidence bundle, 165,245
  bytes, one `capture_browser_scenario` record, for https://tapcook.co/.
- `tapcook-home-shot.png` — screenshot decoded from that bundle (73,954 bytes,
  430×932).
- `scenario-home.json` — the exact replay input used for the export.

## What the captured DOM/accessibility confirms (observed)

- Hero claim: "A week of dinners, priced at your store"; "Loved by 400,000+
  home cooks with 4.8 rating".
- Real app screens (Plan/Week/Grocery) embedded as images: e.g. grocery example
  "$115.02 / 30 items / Price Chopper"; plan "5 dinners planned / cooking for 4
  / nights M–F / shopping day Sunday".
- Pricing section: whole packs ("a teaspoon of cumin… you still go home with
  the whole jar"), regular prices only, pantry crossed off, "an estimate, not a
  quote".
- FAQ: household code shares the week; yearly plan starts with a 7-day trial;
  works in the US and Canada.
- Privacy: backend Supabase, anonymous ID; RevenueCat; local notifications;
  on-device planning and pricing.
- Terms: estimates from national reference × chain × region; no retailer
  connection; dietary filters not safety features; yearly trial only.

## Limitations of this evidence

- Controlled replay of public web pages, not the iOS app runtime; in-app
  behavior is inferred from the published screens/terms/privacy.
- CDP attach: locale applies to Intl only; detaching may clear caller-owned
  navigator emulation. Process ownership: external (the owning Chrome was
  launched for this session and killed after capture).
- No event families or network bodies were captured, so no request/response
  evidence is claimed.

---

## Second REA capture — ScreensDesign audit (2026-12-29)

MCP tools were not reachable in this session (`unknown tool`), so the CLI
fallback was used: `rea capture-browser-scenario` (rea-agents 7.1.0) against a
controlled headless Chromium over loopback CDP, viewport 1400×1000.

- Target: https://screensdesign.com/apps/tapcook-budget-meal-plans/
- Evidence: `docs/rea/screensdesign-evidence.json` (299,195 bytes, sha256
  `c057cb5678f28e8481393904a695d32355e35f09017c7f00b958b49ecf54d0fd`)
- Accessibility text extracted: `docs/rea/screensdesign-a11y.txt` (35,388 chars)
- Captured: DOM + accessibility + URL. No event families or network bodies
  requested (completeness marked incomplete for events only).

Observed content: the 24-chapter onboarding/inside-app outline with timestamps,
and image alt descriptions for 80+ screens (tapcook-app screen inventory).

Key findings beyond the earlier tapcook.co capture:
- Welcome carousel before ZIP, with Get Started + Log in / Join with a household code.
- "Searching stores nearby" transition with a map illustration and dots.
- System notification permission prompt during onboarding (over household).
- Household size screen: big − 2 +, "Show kid friendly dinners", Continue.
- Pantry selection grid with savings summary.
- Budget slider + "Cheapest week" toggle.
- Primary goal, diet type, specific diets, appliance selection, allergies, dislikes.
- Social proof & rating screens (app rating prompt + feedback modal).
- Referral code entry + skip.
- Onboarding completion screen, then "Finding the cheapest week that works"
  loading (pricing a cart of items at the store), then the hard paywall.
- Inside: Home with tonight's meal + Start Cooking, weekly progress; Plan with
  date tabs and settings; Swap modal with price deltas; Reschedule modal;
  "I cooked it"/cooked state; Kitchen inventory with savings + search;
  You/Profile with Previous weeks (3), Favorites, Hidden recipes, Household
  code, Notifications, Creator code, Dietary preferences, Pro.
- Paywall has "Continue for FREE" plus monthly/yearly with a trial.

Limitations: controlled replay of the public audit page (not the iOS app
runtime). Screen thumbnails are paywalled on the source; descriptions come from
the page's accessibility text.

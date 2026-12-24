# Changelog

All notable changes to `discourse-marketplace` are documented here.
This file starts at `1.0.0`; earlier development happened on `main` without
tags and is summarized below instead of reproduced commit by commit
(78 commits, 2026-08-26 → 2026-08-31).

## [1.0.0] - 2026-12-25

First tagged release. Everything below is included; it is the sum of the
pre-release development line plus the 1.0.0 hardening work.

### Added

- Listings: create, edit, publish, archive, mine, browse, search, sorting,
  category filtering, and seller storefronts.
- Inventory modes: `single`, `finite`, `unlimited`, with reserved/sold counters
  and optional listing expiry.
- Transactions: buyer/seller two-sided confirmation, cancellation, immutable
  price/title/currency snapshots, and a participant-scoped Transaction Center.
- Offers: propose, counter, accept, reject, withdraw, expiry, and an offer event
  trail.
- Favorites and a favorites feed.
- Admin-managed categories with safe deletion of unused categories.
- Category-specific structured fields (text, textarea, integer, boolean,
  select) with server-side validation and dynamic browse filters.
- Native Discourse notifications for transaction and offer lifecycle events.
- Uploads through the core Discourse upload pipeline, with lightbox rendering
  for listing images.
- Public integration contract `Marketplace::TradeContract` (versioned, read-only)
  for companion plugins.
- Chinese (zh_CN) localization, alongside English and Turkish.

### Changed

- Default allowed currencies now start at `CNY|USD` (previously `TRY|EUR|USD|GBP`).
- Listing dates and prices render through Discourse locale formatting instead of
  the browser locale.
- Listing page payloads no longer embed full category schemas per card.

### Fixed

- Cancelled or invalidated transactions can no longer leave reputation-bearing
  state behind (companion plugin contract now exposes invalidation).
- Concurrent last-unit purchases and duplicate confirmations are serialized by
  row locks and compare-and-set updates.

### Security

- Rate limiting on listing creation, offers, purchases, and feedback.
- Feedback creation refuses silenced and suspended users.
- Migrations are rollback-safe; no `execute`-only DDL left in `change`.
- Boot-time dependency guard for `discourse-trade-reputation`.

### Internal

- ESLint/Stylelint/RuboCop clean.
- 10-thread concurrency specs for inventory and confirmation.
- Locale parity check for `zh_CN` in CI.

## Pre-release development (2026-08-26 → 2026-08-31)

- Marketplace foundation: categories, listings, browse API, transactions,
  trade contract.
- Category administration and structured fields.
- Inventory modes and listing expiration.
- Transaction Center and immutable snapshots.
- Favorites, offers/counteroffers, seller storefronts, dynamic filters.
- Turkish localization.
- Notifications, uploads, lightbox images.
- Responsive desktop/mobile redesign of browse, detail, and secondary pages.
- Official Discourse linting in CI, purchase system spec, transaction-center tests.

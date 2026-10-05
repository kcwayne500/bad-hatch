# Track: Tournament Season Loop

- **Track ID:** `tournament-season_20261006`
- **Type:** Feature
- **Status:** new
- **Branch:** `tournament-season_20261006`

## Handshake

- [Specification](spec.md) — approved Source of Truth for scope (7-round bracket, stocks, food draft, seeded opponents, 2v2 stablemate, collision separation, season config, full-loop UI, arena backdrops, season CLI).
- [Implementation Plan](plan.md) — approved, TDD-first, 8 phases with workflow checkpoint protocol.
- [Metadata](metadata.json) — track registry metadata.

## Summary

Replaces the playable slice's fixed 3-rung ladder (`slice_flow.gd`) with the product's real run loop: a 7-round tournament season with stocks, deterministic seeded opponents scaled to the player's build, 2v2 team fights with a same-species stablemate, a 3-option food draft, deterministic sim collision separation, polished full-loop UI with in-battle HUD, and AI-painted parallax arena backdrops (Backyard Meadow / Tournament Hall). Verified headlessly via a season CLI (run + batch win-rate reports).

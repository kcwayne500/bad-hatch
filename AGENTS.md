# Bad Hatch development

Phase 1 is the evaluation build of Battle Pets. Begin the redesign only after the owner evaluates this build and approves Phase 2.

- Work from the fork's `master`. Fetch original sources from `upstream`. Keep the baseline tag immutable. Restore a separate checkout using the command in `docs/UPSTREAM_BASELINE.md`.
- Read `docs/ARCHITECTURE.md` before touching the sim. Preserve fixed-tick resolution, seeded random streams, stable iteration order and the separation between rules and presentation. Exercise both CLI and season scene for changes to shared rules.
- Use the pinned engine, templates and gd-tools version in `scripts/setup.sh`. Run `scripts/test.sh`. Perform export-level smoke tests for runtime art changes because manifests and textures load by path.
- Commit the genome, atlas, manifest and import metadata for intentional rebakes. Verify deterministic output with the .NET harness. Keep experimental artwork outside the playable roster.
- Record changes to third-party sources and retain all notices in source and exports. Keep build outputs, private signing keys and credentials out of source control. Publish only exported files to Pages.

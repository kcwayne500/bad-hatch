# Vendored Procedural Pixel Creatures — pinned source

A pinned copy of the engine-independent **Core** of
[Procedural Pixel Creatures](https://github.com/idlerunner00/procedural-pixel-creatures),
used by this repository as an offline art generator.

| | |
|---|---|
| Upstream | `https://github.com/idlerunner00/procedural-pixel-creatures.git` |
| Commit | `24d26df10e9f0d369f1caf5b6ba0e8e724ec0888` |
| Commit subject | Add Procedural Pixel Creatures source release |
| License | MIT — see `LICENSE.upstream` |
| Attribute notices | See `THIRD_PARTY_NOTICES.md.upstream` (fdlibm kernels, PCG32) |

## What is vendored, and what is not

Vendored — everything needed to **generate** creatures headlessly:

```
tools/ppc/Core/        60 files   the framework Core: genetics, anatomy, motion,
                                 palettes, shapes, rendering, serialization
tools/ppc/Plantfolk/    2 files   a public-API extension addon, kept so the core
                                 harness test suite stays byte-for-byte comparable
                                 with upstream (17/17)
tools/ppc/tests/        2 files   the upstream core test suite, same reason
tools/ppc/harness/                 console entry point + csproj
```

Deliberately **not** vendored:

- `workshop/` — a Godot GUI for curating genomes. This is a curation *tool*, not a
  build dependency. Curation happens in an external checkout of the upstream repo
  (see the track plan, Phase 5). It never enters this repository.
- `addons/procedural_creatures/Runtime/` — the Godot-side layer. Battle Pets does
  not render generated creatures at runtime; it consumes baked PNG atlases.
- `examples/`, `docs/`, `scripts/`, `tools/core_harness/` at large.

Only `.cs` files were copied. Godot `.uid` sidecars and `bin/`/`obj/` build output
were excluded — the `.uid` files are editor metadata and the build output is
machine-specific.

### Patched files

`Core/` is **not** entirely byte-identical to upstream. Three files are patched, to add
the knockout animation upstream does not have. They are listed, with the reasoning, in
[`PATCHES.md`](./PATCHES.md). The other 57 of the 60 Core files are untouched.

## Why a vendored copy rather than a submodule or a package reference

The generator needs to be **pinned exactly**. Its determinism guarantee is the point:
the same genome must produce the same creature bytes forever, so that committed
artwork stays reproducible years later. A submodule would work but adds a second
clone step and a moving target for anyone building the project; a package reference
would defeat pinning. A plain directory in-tree is the simplest thing that is
reproducible offline, which matters because this is a build-time asset pipeline with
no CI network dependency.

## Updating to a newer upstream commit

1. Re-copy `addons/procedural_creatures/Core`, `addons/procedural_creatures_plantfolk/Core`
   and `tests/Core` from the new checkout, `.cs` files only.
2. Update the commit hash in this file.
3. Run the harness and confirm the golden-value tests still pass. If they do not,
   the upstream generator changed its output and **every previously baked creature
   would change on re-bake** — see the reproducibility note in the track spec.
4. Do not re-bake unless a genome actually changed. Baked PNGs are committed, so a
   generator upgrade does not invalidate them retroactively.

## Building and testing

```
cd tools/ppc/harness
dotnet build -c Release
dotnet run -c Release -- test reports all 100
```

Requires the .NET 8 SDK and nothing else. No Godot installation, no network access.

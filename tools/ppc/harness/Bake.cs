using System;
using System.Collections.Generic;
using System.Globalization;
using System.IO;
using System.Text.Json;
using System.Text.Json.Serialization;
using System.Threading;
using PixelCreatures.Core;
using PixelCreatures.Core.Export;
using PixelCreatures.Core.Genetics;
using PixelCreatures.Core.Serialization;

namespace PixelCreatures.Harness
{
    /// <summary>
    /// Offline spritesheet bake.
    ///
    /// Genome (from a JSON file or sampled from a seed) -> CreatureModel -> atlas pages +
    /// metadata. Nothing here runs at game runtime; battle-pets consumes the committed PNGs.
    ///
    /// Everything in Core/ is upstream and must stay byte-identical (see PINNED.md). This file
    /// is the only place we are allowed to add code, which keeps "is the vendored Core still
    /// pristine?" answerable with a plain directory diff against the pinned commit.
    ///
    /// Usage:
    ///   CoreHarness bake &lt;outDir&gt; &lt;genome.json | family:seed&gt; [key=value ...]
    ///
    /// Options (all optional):
    ///   name=FoxFeral        image base name, also the manifest name
    ///   clips=Idle,Walk,Action,Hit    ClipKind list. Default is the five states Battle Pets plays.
    ///   dirs=0               dir8 indices. We only bake 0 (East) and flip in-engine,
    ///                         because profile pixel art mirrors cleanly and it halves the art.
    ///   fps=12               must divide 60
    ///   padding=1            transparent gutter between atlas cells
    ///   quality=2            PNG compression level
    ///   shadow=1             draw the contact shadow
    ///   upscale=1            integer nearest-neighbour upscale of the whole page
    /// </summary>
    public static class Bake
    {
        /// <summary>ClipKind -> the animation state name battle-pets uses.</summary>
        private static string StateName(ClipKind kind) => kind switch
        {
            ClipKind.Idle => "idle",
            ClipKind.Walk => "walk",
            ClipKind.Run => "run",
            ClipKind.Action => "attack",
            ClipKind.Hit => "hurt",
            // "ko", not "down": these names are the game's five battle states, and
            // BattleController plays "ko". The default arm would emit "down" and the
            // clip would sit in the atlas unused.
            ClipKind.Down => "ko",
            ClipKind.RestEnter => "rest_enter",
            ClipKind.Sleep => "sleep",
            ClipKind.RestExit => "rest_exit",
            _ => kind.ToString().ToLowerInvariant(),
        };

        /// <param name="args">Full argument array, already including the "bake" verb.</param>
        /// <param name="start">Index of the first argument after the verb.</param>
        public static int Run(string[] args, int start)
        {
            string outDir = args.Length > start ? args[start] : "out";
            string source = args.Length > start + 1 ? args[start + 1] : throw new ArgumentException(
                "bake needs a genome source: <genome.json> or <family>:<seed>");
            var opts = ParseOptions(args, start + 2);

            string name = opts.TryGetValue("name", out var n) ? n : "creature";
            var reg = Program.CreateRegistry();

            CreatureGenome genome = LoadGenome(reg, source);
            if (opts.TryGetValue("set", out var setSpec))
            {
                var (overridden, applied) = ApplyGeneOverrides(genome, setSpec);
                genome = overridden;
                Console.WriteLine($"  applied {applied} gene override(s)");
            }
            var factory = new CreatureFactory(reg);
            CreatureModel model = factory.Build(genome);

            var sheet = new SpritesheetOptions
            {
                Clips = ParseClips(opts.TryGetValue("clips", out var c) ? c : "Idle,Walk,Action,Hit,Down"),
                Directions = ParseInts(opts.TryGetValue("dirs", out var d) ? d : "0"),
                Fps = ParseInt(opts, "fps", 12),
                Padding = ParseInt(opts, "padding", 1),
                Quality = ParseInt(opts, "quality", 2),
                DrawShadow = !opts.TryGetValue("shadow", out var s) || s != "0",
            };
            int upscale = Math.Max(1, ParseInt(opts, "upscale", 1));
            // 0 = nearest (the pixel-art default), 1 = bilinear, 2 = bicubic. See Resample.
            int smooth = Math.Max(0, ParseInt(opts, "smooth", 0));

            Console.WriteLine($"Baking '{genome.Name}' ({model.Genome.FamilyId}) -> {outDir}");
            Console.WriteLine($"  clips={string.Join(",", sheet.Clips)} dirs={string.Join(",", sheet.Directions)} fps={sheet.Fps} upscale={upscale}");

            var progress = new Progress<double>(p => Console.Write($"\r  {p * 100:F0}%"));
            var result = SpritesheetExporter.Export(model, reg, sheet, name, CancellationToken.None, progress);
            Console.WriteLine();

            Directory.CreateDirectory(outDir);

            // The exporter auto-crops every cell to the union of all frame content, so the
            // native frame size is an OUTPUT, not a setting: 91x42 for one quadruped.
            //
            // That means the sprite can almost never divide 640 evenly (42 = 2*3*7 does not
            // divide 640), so "scale to exactly 640" is the wrong target. The real
            // requirement is that the in-engine scale is a WHOLE NUMBER: the source project
            // snaps 2D transforms and vertices to the pixel grid, and a fractional scale makes
            // sprites jitter as they move. So pick the nearest whole scale and let the on-screen
            // height land slightly off 640.
            int fw = result.FrameWidth * upscale, fh = result.FrameHeight * upscale;
            int scale = Math.Max(1, (int)Math.Round(640.0 / fh));
            Console.WriteLine($"  frame {result.FrameWidth}x{result.FrameHeight} native -> {fw}x{fh} baked");
            Console.WriteLine($"  in-engine integer scale: {scale}x  ({fw * scale}x{fh * scale} on screen, target was 640 tall)");

            var pageNames = new List<string>();
            for (int i = 0; i < result.Pages.Count; i++)
            {
                var (rgba, w, h) = result.Pages[i];
                // Upscale returns a NEW buffer; it does not resize in place.
                int pw = w, ph = h;
                if (upscale > 1)
                {
                    rgba = smooth > 0 ? Resample(rgba, w, h, upscale, smooth) : PngEncoder.Upscale(rgba, w, h, upscale);
                    pw = w * upscale;
                    ph = h * upscale;
                }
                byte[] png = PngEncoder.Encode(rgba, pw, ph);
                string file = $"{name}_{i}.png";
                File.WriteAllBytes(Path.Combine(outDir, file), png);
                pageNames.Add(file);
                Console.WriteLine($"  page {i}: {pw}x{ph} -> {file} ({png.Length / 1024} KB)");
            }

            // Upstream metadata verbatim, for provenance. Not consumed by the game.
            File.WriteAllText(Path.Combine(outDir, $"{name}.ppc.json"), result.MetadataJson);

            // The genome that produced this atlas. This is the source of truth: the
            // atlas is a build product, and without this file a curated creature could
            // not be regenerated or adjusted. Written whether the genome was sampled
            // from a seed or read from disk, so re-baking a committed genome
            // round-trips through the same serialiser.
            string genomeJson = new GenomeSerializer(reg).Serialize(genome);
            File.WriteAllText(Path.Combine(outDir, $"{name}.genome.json"), genomeJson);
            Console.WriteLine($"  genome: {name}.genome.json");

            // The manifest the game consumes. Consumed by SpriteFramesBuilder once it learns to
            // read atlas sub-regions instead of loose per-frame PNGs.
            var manifest = new Manifest
            {
                Generator = new ManifestGenerator
                {
                    Source = "https://github.com/idlerunner00/procedural-pixel-creatures",
                    Commit = "24d26df10e9f0d369f1caf5b6ba0e8e724ec0888",
                    Version = CreatureFramework.GeneratorVersion,
                },
                Name = name,
                GenomeName = genome.Name,
                Family = model.Genome.FamilyId,
                FrameWidth = fw,
                FrameHeight = fh,
                OriginX = result.OriginX * upscale,
                OriginY = result.OriginY * upscale,
                Fps = sheet.Fps,
                Scale = scale,
                OnScreenWidth = fw * scale,
                OnScreenHeight = fh * scale,
                Pages = pageNames,
            };
            foreach (var clip in result.Clips)
            {
                var mclip = new ManifestClip
                {
                    State = StateName(clip.Kind),
                    Clip = clip.Kind.ToString(),
                    Direction = clip.Direction,
                    Fps = clip.Fps,
                    Loop = clip.Loop,
                };
                foreach (var f in clip.Frames)
                    mclip.Frames.Add(new ManifestFrame
                    {
                        Page = pageNames[f.Page],
                        X = f.X * upscale,
                        Y = f.Y * upscale,
                        DurationMs = f.DurationMs,
                    });
                manifest.Clips.Add(mclip);
            }

            var json = JsonSerializer.Serialize(manifest, JsonOpts);
            // Named manifest.json rather than {name}.json so both art layouts share one
            // manifest filename. SpriteFramesBuilder reads a single manifest.json and
            // decides the layout from its contents, so a per-creature name would force
            // the engine side to glob for it.
            File.WriteAllText(Path.Combine(outDir, "manifest.json"), json);

            Console.WriteLine($"  {result.TotalFrames} frames, {result.Clips.Count} clips, {result.Pages.Count} page(s)");
            Console.WriteLine($"  manifest: manifest.json");
            return 0;
        }

        /// <summary>Applies "id=value" gene overrides to a sampled or loaded genome.
    ///
    /// Curation is mostly a matter of pinning a handful of genes on top of a seed that
    /// already looks roughly right, so this exists to make that reproducible from the
    /// command line. A numeric value goes through With(), a non-numeric one through
    /// WithChoice(), which is how the discrete genes such as form ("canine", "rodent")
    /// are set.
    ///
    /// The result is written out as the genome file either way, so a committed genome
    /// fully describes the creature and this option is only how you arrive at it.
    /// </summary>
    private static (CreatureGenome genome, int applied) ApplyGeneOverrides(CreatureGenome genome, string spec)
    {
        if (string.IsNullOrWhiteSpace(spec)) return (genome, 0);
        var g = genome;
        int applied = 0;
        foreach (var pair in spec.Split(',', StringSplitOptions.RemoveEmptyEntries))
        {
            int eq = pair.IndexOf('=');
            if (eq <= 0) throw new ArgumentException($"gene override must be id=value, got '{pair}'");
            string id = pair[..eq].Trim();
            string raw = pair[(eq + 1)..].Trim();
            if (double.TryParse(raw, NumberStyles.Float, CultureInfo.InvariantCulture, out double d))
                g = g.With(id, d);
            else
                g = g.WithChoice(id, raw);
            applied++;
        }
        // "edited" rather than "sampled": these genomes are hand-curated art assets, and
        // the lineage is what tells a future reader that the values were chosen rather
        // than rolled.
        g = g.WithLineage(new GenomeLineage("edited", g.Lineage.Generation, g.Lineage.ParentIds,
            g.Lineage.Provenance, g.Lineage.MutationStrength));
        return (g, applied);
    }

    private static readonly JsonSerializerOptions JsonOpts = new()
        {
            WriteIndented = true,
            PropertyNamingPolicy = JsonNamingPolicy.CamelCase,
            DefaultIgnoreCondition = JsonIgnoreCondition.Never,
        };

        private static Dictionary<string, string> ParseOptions(string[] args, int start)
        {
            var d = new Dictionary<string, string>(StringComparer.OrdinalIgnoreCase);
            for (int i = start; i < args.Length; i++)
            {
                int eq = args[i].IndexOf('=');
                if (eq <= 0) throw new ArgumentException($"bad option '{args[i]}', expected key=value");
                d[args[i].Substring(0, eq)] = args[i].Substring(eq + 1);
            }
            return d;
        }

        /// <summary>
/// Smooth magnification of a finished page, as an alternative to the nearest-neighbour
/// upscale the generator ships. This exists because "less pixel art" was asked for and the
/// renderer offers no edge softening at all: the rasteriser keeps a binary inside/outside
/// array per pixel, there is no anti-aliasing, supersampling or dithering anywhere in Core,
/// and one world unit is hard-wired to one pixel. Magnifying smoothly is NOT the same as
/// rendering at higher resolution -- it interpolates what is already there and cannot
/// recover detail. Expect softer and less crisp, not higher fidelity. Real anti-aliasing
/// needs an RGBA intermediate rendered oversize and dithered back to a palette, which is a
/// much larger change than this spike.
/// </summary>
/// <param name="mode">1 = bilinear, 2 = Catmull-Rom bicubic.</param>
private static byte[] Resample(byte[] src, int w, int h, int factor, int mode)
{
    int w2 = w * factor, h2 = h * factor;

    // Premultiply before filtering. The background is fully transparent but still carries
    // an RGB value, so filtering the colour channels independently would drag that dead
    // colour into every visible edge and ring the silhouette. Multiplying by alpha first
    // makes transparent pixels contribute nothing but their alpha.
    var pm = new float[src.Length];
    for (int i = 0; i < src.Length; i += 4)
    {
        float a = src[i + 3] / 255f;
        pm[i] = src[i] * a;
        pm[i + 1] = src[i + 1] * a;
        pm[i + 2] = src[i + 2] * a;
        pm[i + 3] = src[i + 3];
    }

    var dst = new byte[w2 * h2 * 4];
    for (int y = 0; y < h2; y++)
    {
        // Map destination pixel centre back into source space. The half-pixel offset keeps
        // an integer upscale symmetric about each source pixel rather than half a pixel off.
        float sy = (y + 0.5f) / factor - 0.5f;
        for (int x = 0; x < w2; x++)
        {
            float sx = (x + 0.5f) / factor - 0.5f;
            int di = (y * w2 + x) * 4;

            if (mode == 1)
            {
                int x0 = (int)MathF.Floor(sx), y0 = (int)MathF.Floor(sy);
                float fx = sx - x0, fy = sy - y0;
                for (int c = 0; c < 4; c++)
                {
                    float v =
                        Tap(pm, w, h, x0, y0, c) * (1 - fx) * (1 - fy) +
                        Tap(pm, w, h, x0 + 1, y0, c) * fx * (1 - fy) +
                        Tap(pm, w, h, x0, y0 + 1, c) * (1 - fx) * fy +
                        Tap(pm, w, h, x0 + 1, y0 + 1, c) * fx * fy;
                    dst[di + c] = (byte)Math.Clamp(v, 0f, 255f);
                }
            }
            else
            {
                int x0 = (int)MathF.Floor(sx), y0 = (int)MathF.Floor(sy);
                float fx = sx - x0, fy = sy - y0;
                for (int c = 0; c < 4; c++)
                {
                    float v = 0f;
                    for (int j = -1; j <= 2; j++)
                    {
                        float wy = Cubic(fy - j);
                        for (int i = -1; i <= 2; i++)
                        {
                            v += Tap(pm, w, h, x0 + i, y0 + j, c) * Cubic(fx - i) * wy;
                        }
                    }
                    dst[di + c] = (byte)Math.Clamp(v, 0f, 255f);
                }
            }
        }
    }

    // Undo the premultiply so the PNG carries straight alpha again. Where alpha collapsed
    // to zero the colour is undefined, so it is pinned to zero rather than divided by it.
    for (int i = 0; i < dst.Length; i += 4)
    {
        float a = dst[i + 3];
        if (a <= 0.5f)
        {
            dst[i] = dst[i + 1] = dst[i + 2] = 0;
        }
        else
        {
            float f = 255f / a;
            dst[i] = (byte)Math.Clamp(dst[i] * f, 0f, 255f);
            dst[i + 1] = (byte)Math.Clamp(dst[i + 1] * f, 0f, 255f);
            dst[i + 2] = (byte)Math.Clamp(dst[i + 2] * f, 0f, 255f);
        }
    }
    return dst;
}

/// <summary>Clamped source fetch of one premultiplied channel.</summary>
private static float Tap(float[] pm, int w, int h, int x, int y, int c)
{
    x = Math.Clamp(x, 0, w - 1);
    y = Math.Clamp(y, 0, h - 1);
    return pm[(y * w + x) * 4 + c];
}

/// <summary>
/// Cubic convolution kernel on the distance from the sample centre. The four weights sum
/// to 1 across the taps, which is what keeps the result free of brightness shifts. Written
/// against absolute distance so it handles taps on either side of the centre.
/// </summary>
private static float Cubic(float d)
{
    d = MathF.Abs(d);
    if (d < 1f) return (1.5f * d * d * d) - (2.5f * d * d) + 1f;
    if (d < 2f) return (-0.5f * d * d * d) + (2.5f * d * d) - (4f * d) + 2f;
    return 0f;
}

private static int ParseInt(Dictionary<string, string> o, string key, int fallback)
            => o.TryGetValue(key, out var v) ? int.Parse(v, CultureInfo.InvariantCulture) : fallback;

        private static List<int> ParseInts(string s)
        {
            var list = new List<int>();
            foreach (var part in s.Split(',', StringSplitOptions.RemoveEmptyEntries))
                list.Add(int.Parse(part.Trim(), CultureInfo.InvariantCulture));
            return list;
        }

        private static List<ClipKind> ParseClips(string s)
        {
            var list = new List<ClipKind>();
            foreach (var part in s.Split(',', StringSplitOptions.RemoveEmptyEntries))
                list.Add(Enum.Parse<ClipKind>(part.Trim(), ignoreCase: true));
            return list;
        }

        private static CreatureGenome LoadGenome(CreatureRegistry reg, string source)
        {
            int colon = source.IndexOf(':');
            bool isSeed = colon > 0 && !source.EndsWith(".json", StringComparison.OrdinalIgnoreCase);
            if (isSeed)
            {
                string familyId = source.Substring(0, colon);
                ulong seed = ulong.Parse(source.Substring(colon + 1), CultureInfo.InvariantCulture);
                var family = reg.GetFamily(familyId);
                Console.WriteLine($"  sampling {familyId} from seed {seed}");
                return GenomeFactory.Sample(family, seed);
            }

            if (!File.Exists(source)) throw new FileNotFoundException($"genome file not found: {source}");
            var result = new GenomeSerializer(reg).Deserialize(File.ReadAllText(source));
            foreach (var m in result.Migrations) Console.WriteLine($"  migrated: {m}");
            if (result.Errors.Count > 0)
                throw new ArgumentException("genome failed to load: " + string.Join("; ", result.Errors));
            foreach (var w in result.Warnings) Console.WriteLine($"  warning: {w}");
            return result.Genome ?? throw new ArgumentException($"genome file deserialized to nothing: {source}");
        }

        // ---- manifest DTOs -------------------------------------------------------------
        // Deliberately flat and AtlasTexture-shaped: a page name plus a rectangle per frame.

        private sealed class Manifest
        {
            public ManifestGenerator Generator { get; set; } = new();
            public string Name { get; set; } = "";
            public string GenomeName { get; set; } = "";
            public string Family { get; set; } = "";
            public int FrameWidth { get; set; }
            public int FrameHeight { get; set; }
            public int OriginX { get; set; }
            public int OriginY { get; set; }
            public int Fps { get; set; }
            /// <summary>Whole-number in-engine scale. Must stay integral or sprites jitter.</summary>
            public int Scale { get; set; }
            public int OnScreenWidth { get; set; }
            public int OnScreenHeight { get; set; }
            public List<string> Pages { get; set; } = new();
            public List<ManifestClip> Clips { get; set; } = new();
        }

        private sealed class ManifestGenerator
        {
            public string Source { get; set; } = "";
            public string Commit { get; set; } = "";
            public int Version { get; set; }
        }

        private sealed class ManifestClip
        {
            public string State { get; set; } = "";
            public string Clip { get; set; } = "";
            public int Direction { get; set; }
            public int Fps { get; set; }
            public bool Loop { get; set; }
            public List<ManifestFrame> Frames { get; set; } = new();
        }

        private sealed class ManifestFrame
        {
            public string Page { get; set; } = "";
            public int X { get; set; }
            public int Y { get; set; }
            public int DurationMs { get; set; }
        }
    }
}

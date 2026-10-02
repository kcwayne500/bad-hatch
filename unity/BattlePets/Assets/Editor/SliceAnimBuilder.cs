using System.Collections.Generic;
using System.IO;
using System.Linq;
using UnityEditor;
using UnityEditor.Animations;
using UnityEngine;

/// <summary>
/// Builds playable-slice rigs from pipeline-exported frame sequences
/// (art/scripts/build_unity_strips.py output under Assets/Art/<Species>/):
/// configures sprite import (feet pivot), creates AnimationClips at the
/// loop-approved 24 fps, an AnimatorController per species (trigger
/// transitions, one-shots return to idle, ko terminal), and a prefab with
/// SpriteRenderer + Animator. Run via the Unity CLI bridge:
///   unity command eval "return BattlePets.Editor.SliceAnimBuilder.BuildAll();"
/// Fps/loop flags mirror each species' manifest.json (walk/attack loop at
/// 24 fps; hurt/ko play once).
/// </summary>
namespace BattlePets.Editor
{
    public static class SliceAnimBuilder
    {
        private const string ArtRoot = "Assets/Art";
        private const string AnimDir = "Assets/Animation";
        private const string PrefabDir = "Assets/Prefabs";

        private static readonly (string name, float fps, bool loop)[] States =
        {
            ("idle", 24f, true),
            ("walk", 24f, true),
            ("attack", 24f, true),
            ("hurt", 24f, false),
            ("ko", 24f, false),
        };

        private static string[] Species()
        {
            return AssetDatabase.GetSubFolders(ArtRoot)
                .Select(Path.GetFileName)
                .Where(f => File.Exists($"{ArtRoot}/{f}/manifest.json"))
                .ToArray();
        }

        private static string[] StateFrames(string species, string state)
        {
            var dir = $"{ArtRoot}/{species}/{state}";
            return Directory.GetFiles(Path.GetFullPath(dir), "frame-*.png")
                .Select(Path.GetFileName)
                .OrderBy(n => n)
                .Select(n => $"{dir}/{n}")
                .ToArray();
        }

        private static void ConfigureSpriteImport(string path)
        {
            var importer = (TextureImporter)AssetImporter.GetAtPath(path);
            if (importer == null) return;
            importer.textureType = TextureImporterType.Sprite;
            importer.spriteImportMode = SpriteImportMode.Single;
            var tex = new TextureImporterSettings();
            importer.ReadTextureSettings(tex);
            tex.spriteAlignment = (int)SpriteAlignment.BottomCenter; // origin at the feet
            importer.SetTextureSettings(tex);
            importer.mipmapEnabled = false;
            importer.alphaIsTransparency = true;
            importer.filterMode = FilterMode.Bilinear;
            importer.SaveAndReimport();
        }

        private static AnimationClip BuildClip(string species, (string name, float fps, bool loop) state)
        {
            var frames = StateFrames(species, state.name)
                .Select(AssetDatabase.LoadAssetAtPath<Sprite>)
                .Where(s => s != null)
                .ToArray();
            var clip = new AnimationClip { name = state.name };
            clip.frameRate = state.fps;
            var binding = EditorCurveBinding.PPtrCurve("", typeof(SpriteRenderer), "m_Sprite");
            float seconds = 0f;
            var keys = new ObjectReferenceKeyframe[frames.Length + (state.loop ? 1 : 0)];
            for (int i = 0; i < frames.Length; i++)
            {
                keys[i] = new ObjectReferenceKeyframe { time = seconds, value = frames[i] };
                seconds += 1f / state.fps;
            }
            if (state.loop) // loop clips repeat: wrap to frame 0 at the end
                keys[frames.Length] = new ObjectReferenceKeyframe { time = seconds, value = frames[0] };
            AnimationUtility.SetObjectReferenceCurve(clip, binding, keys);
            var settings = AnimationUtility.GetAnimationClipSettings(clip);
            settings.loopTime = state.loop;
            AnimationUtility.SetAnimationClipSettings(clip, settings);
            return clip;
        }

        private static void BuildSpecies(string species)
        {
            var clipNames = States.Select(s => s.name).ToArray();

            var clips = new Dictionary<string, AnimationClip>();
            foreach (var state in States)
            {
                var clip = BuildClip(species, state);
                AssetDatabase.CreateAsset(clip, $"{AnimDir}/{species}_{state.name}.anim");
                clips[state.name] = clip;
            }

            var controller = AnimatorController.CreateAnimatorControllerAtPath($"{AnimDir}/{species}.controller");
            var sm = controller.layers[0].stateMachine;
            var stateNodes = new Dictionary<string, AnimatorState>();
            for (int i = 0; i < clipNames.Length; i++)
            {
                var node = sm.AddState(clipNames[i], new Vector3(300 + 220 * (i % 3), 120 * (i / 3), 0));
                node.motion = clips[clipNames[i]];
                stateNodes[clipNames[i]] = node;
            }
            var idleNode = stateNodes["idle"];
            sm.defaultState = idleNode;

            foreach (var p in clipNames)
                controller.AddParameter(p, AnimatorControllerParameterType.Trigger);
            controller.AddParameter("stop", AnimatorControllerParameterType.Trigger);

            AnimatorStateTransition NewTransition(AnimatorState dest, string param, bool hasExitTime, float t, float d)
            {
                var tr = new AnimatorStateTransition { destinationState = dest, hasExitTime = hasExitTime, exitTime = t, duration = d };
                if (param != null) tr.AddCondition(AnimatorConditionMode.If, 0, param);
                return tr;
            }

            foreach (var p in new[] { "walk", "attack", "hurt", "ko" })
                idleNode.AddTransition(NewTransition(stateNodes[p], p, false, 0f, 0f));

            stateNodes["walk"].AddTransition(NewTransition(idleNode, "stop", false, 0f, 0f));

            foreach (var oneShot in new[] { "attack", "hurt" })
                stateNodes[oneShot].AddTransition(NewTransition(idleNode, null, true, 0.95f, 0.05f));
            // ko is terminal: no auto-return.

            var go = new GameObject(species);
            var renderer = go.AddComponent<SpriteRenderer>();
            renderer.sprite = AssetDatabase.LoadAssetAtPath<Sprite>(StateFrames(species, "idle")[0]);
            var animator = go.AddComponent<Animator>();
            animator.runtimeAnimatorController = controller;
            PrefabUtility.SaveAsPrefabAsset(go, $"{PrefabDir}/{species}.prefab");
            Object.DestroyImmediate(go);
        }

        /// <summary>Batch-mode entry point (-executeMethod).</summary>
        public static void RunBatch()
        {
            Debug.Log($"[SliceAnimBuilder] {BuildAll()}");
        }

        /// <summary>Builds every species folder under Assets/Art. Returns a
        /// status summary for the CLI bridge.</summary>
        public static string BuildAll()
        {
            AssetDatabase.Refresh();
            foreach (var folder in AssetDatabase.GetSubFolders(ArtRoot))
                foreach (var file in Directory.GetFiles(Path.GetFullPath(folder), "*.png", SearchOption.AllDirectories))
                    ConfigureSpriteImport("Assets" + file.Replace('\\', '/').Replace(Application.dataPath, ""));
            AssetDatabase.Refresh();

            if (!AssetDatabase.IsValidFolder(AnimDir)) AssetDatabase.CreateFolder("Assets", "Animation");
            if (!AssetDatabase.IsValidFolder(PrefabDir)) AssetDatabase.CreateFolder("Assets", "Prefabs");

            var species = Species();
            if (species.Length == 0)
                return "FAIL: no species with manifest.json under Assets/Art";
            foreach (var s in species) BuildSpecies(s);
            AssetDatabase.SaveAssets();
            return $"OK: built {string.Join(", ", species)} (clips + controllers + prefabs)";
        }
    }
}

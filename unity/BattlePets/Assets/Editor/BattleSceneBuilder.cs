using System.IO;
using System.Linq;
using BattlePets.Client;
using BattlePets.Sim;
using UnityEditor;
using UnityEditor.SceneManagement;
using UnityEngine;
using UnityEngine.UI;

namespace BattlePets.Editor
{
    /// <summary>
    /// Builds the battle scene (slice Phase 4): two pets on the arena,
    /// health bars both sides, battle log line, blob shadows. Batch entry
    /// point replays a full battle headlessly and verifies presentation.
    /// </summary>
    public static class BattleSceneBuilder
    {
        private const string ScenePath = "Assets/Scenes/SliceBattle.unity";
        private const string BlobPath = "Assets/Art/_generated/BlobShadow.png";

        private static readonly PetStats FoxStats = new(
            MaxHp: 100f, AttackDamage: 12f, AttackCooldownTicks: 15,
            MoveSpeed: 1f, Range: 0.5f, Armor: 0f, DodgeChance: 0f);
        private static readonly PetStats HamsterStats = new(
            MaxHp: 80f, AttackDamage: 8f, AttackCooldownTicks: 15,
            MoveSpeed: 1f, Range: 0.5f, Armor: 0f, DodgeChance: 0f);

        public static void RunBatch()
        {
            Debug.Log($"[BattleSceneBuilder] {Build()}");
            Debug.Log($"[BattleSceneBuilder] {SmokeTest()}");
        }

        public static string Build()
        {
            EnsureBlobTexture();
            var scene = EditorSceneManager.NewScene(NewSceneSetup.EmptyScene, NewSceneMode.Single);

            var cam = new GameObject("Main Camera", typeof(Camera)) { tag = "MainCamera" };
            cam.transform.position = new Vector3(10f, 7f, -14f);
            cam.transform.rotation = Quaternion.Euler(15f, 0f, 0f);
            var light = new GameObject("Directional Light", typeof(Light));
            light.GetComponent<Light>().type = LightType.Directional;
            light.transform.rotation = Quaternion.Euler(50f, -30f, 0f);

            var fox = (GameObject)PrefabUtility.InstantiatePrefab(
                AssetDatabase.LoadAssetAtPath<Object>("Assets/Prefabs/Fox.prefab"));
            fox.transform.position = new Vector3(6f, 0f, 4f);
            AddBlob(fox.transform, 1.6f);

            var hamster = (GameObject)PrefabUtility.InstantiatePrefab(
                AssetDatabase.LoadAssetAtPath<Object>("Assets/Prefabs/Hamster.prefab"));
            hamster.transform.position = new Vector3(14f, 0f, 6f);
            hamster.transform.rotation = Quaternion.Euler(0f, 180f, 0f);
            AddBlob(hamster.transform, 1.3f);

            var canvas = new GameObject("Canvas", typeof(Canvas), typeof(CanvasScaler));
            canvas.GetComponent<Canvas>().renderMode = RenderMode.ScreenSpaceOverlay;
            canvas.GetComponent<CanvasScaler>().uiScaleMode = CanvasScaler.ScaleMode.ScaleWithScreenSize;

            var controllerGo = new GameObject("BattleController", typeof(BattleController));
            var controller = controllerGo.GetComponent<BattleController>();
            controller.LogText = MakeLabel(canvas.transform, "LogText", new Vector2(0, -220));
            controller.LogText.text = "";

            var playerBar = MakeHpBar(canvas.transform, "PlayerHp", new Vector2(-300, 180), Color.green);
            var enemyBar = MakeHpBar(canvas.transform, "EnemyHp", new Vector2(300, 180), Color.red);
            controller.RegisterSide(PlayerPetId(), fox.GetComponent<Animator>(), playerBar);
            controller.RegisterSide(EnemyPetId(), hamster.GetComponent<Animator>(), enemyBar);

            if (!AssetDatabase.IsValidFolder("Assets/Scenes"))
                AssetDatabase.CreateFolder("Assets", "Scenes");
            EditorSceneManager.SaveScene(scene, ScenePath);
            return $"OK: built {ScenePath}";
        }

        /// <summary>Replays a battle headlessly through the scene controller.</summary>
        public static string SmokeTest()
        {
            EditorSceneManager.OpenScene(ScenePath);
            var controller = Object.FindAnyObjectByType<BattleController>();
            if (controller == null) return "FAIL: no BattleController in scene";

            controller.Begin(MakeConfig());
            for (int i = 0; i < 3600 && !controller.Finished; i++)
                controller.Advance(1f / 30f);

            bool hpTracked = controller.LogText.text.Length > 0;
            return controller.Finished && controller.Winner != null && hpTracked
                ? $"OK: battle presented to completion, winner={controller.Winner}, log='{controller.LogText.text}'"
                : $"FAIL: finished={controller.Finished} winner={controller.Winner} log='{controller.LogText.text}'";
        }

        internal static BattleConfig MakeConfig() => new(
            Seed: 20261002,
            Bounds: new ArenaBounds(20f, 10f),
            TeamA: [new PetConfig("Rusty", FoxStats)],
            TeamB: [new PetConfig("Nibbles", HamsterStats)]);

        internal static PetId PlayerPetId()
        {
            var sim = new Simulator(MakeConfig());
            sim.RunToCompletion(10_000);
            return sim.Events.OfType<SpawnedEvent>().First(e => e.Pet.Team == Team.A).Pet.Id;
        }

        internal static PetId EnemyPetId()
        {
            var sim = new Simulator(MakeConfig());
            sim.RunToCompletion(10_000);
            return sim.Events.OfType<SpawnedEvent>().First(e => e.Pet.Team == Team.B).Pet.Id;
        }

        private static void AddBlob(Transform pet, float size)
        {
            var blob = new GameObject("BlobShadow", typeof(SpriteRenderer));
            blob.GetComponent<SpriteRenderer>().sprite =
                AssetDatabase.LoadAssetAtPath<Sprite>(BlobPath);
            blob.transform.SetParent(pet, false);
            blob.transform.position = new Vector3(pet.position.x, 0.02f, pet.position.z);
            blob.transform.localScale = Vector3.one * size;
            blob.transform.rotation = Quaternion.Euler(90f, 0f, 0f);
        }

        private static void EnsureBlobTexture()
        {
            if (AssetDatabase.LoadAssetAtPath<Sprite>(BlobPath) != null) return;
            if (!AssetDatabase.IsValidFolder("Assets/Art/_generated"))
                AssetDatabase.CreateFolder("Assets/Art", "_generated");

            const int size = 64;
            var tex = new Texture2D(size, size, TextureFormat.ARGB32, false);
            var pixels = new Color32[size * size];
            for (int y = 0; y < size; y++)
                for (int x = 0; x < size; x++)
                {
                    float dx = x - size / 2 + 0.5f, dy = y - size / 2 + 0.5f;
                    float d = Mathf.Sqrt(dx * dx + dy * dy) / (size / 2f);
                    byte a = d >= 1f ? (byte)0 : (byte)(150 * Mathf.Pow(1f - d, 1.6f));
                    pixels[y * size + x] = new Color32(0, 0, 0, a);
                }
            tex.SetPixels32(pixels);
            tex.Apply();
            File.WriteAllBytes(Path.GetFullPath(BlobPath), tex.EncodeToPNG());
            AssetDatabase.ImportAsset(BlobPath);
        }

        private static Image MakeHpBar(Transform parent, string name, Vector2 pos, Color color)
        {
            var back = new GameObject(name, typeof(Image));
            var backRt = back.GetComponent<RectTransform>();
            backRt.SetParent(parent, false);
            backRt.sizeDelta = new Vector2(300, 26);
            backRt.anchoredPosition = pos;
            back.GetComponent<Image>().color = new Color(0.15f, 0.15f, 0.15f);

            var fillGo = new GameObject(name + "Fill", typeof(Image));
            var fill = fillGo.GetComponent<Image>();
            fill.color = color;
            fill.type = Image.Type.Filled;
            fill.fillMethod = Image.FillMethod.Horizontal;
            var fillRt = fill.rectTransform;
            fillRt.SetParent(backRt, false);
            fillRt.anchorMin = Vector2.zero;
            fillRt.anchorMax = Vector2.one;
            fillRt.offsetMin = Vector2.zero;
            fillRt.offsetMax = Vector2.zero;
            fill.fillAmount = 1f;
            return fill;
        }

        private static Text MakeLabel(Transform parent, string name, Vector2 pos)
        {
            var go = new GameObject(name, typeof(Text));
            var text = go.GetComponent<Text>();
            text.text = name;
            text.font = Resources.GetBuiltinResource<Font>("LegacyRuntime.ttf");
            text.fontSize = 26;
            text.color = Color.white;
            var rt = text.rectTransform;
            rt.SetParent(parent, false);
            rt.sizeDelta = new Vector2(800, 40);
            rt.anchoredPosition = pos;
            return text;
        }
    }
}

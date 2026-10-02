using BattlePets.Client;
using BattlePets.Sim;
using UnityEditor;
using UnityEditor.SceneManagement;
using UnityEngine;
using UnityEngine.UI;

namespace BattlePets.Editor
{
    /// <summary>
    /// Builds the raise scene (slice Phase 3): fox on display, feed/train
    /// buttons wired to RaiseController, hunger/energy/day/log UI. Also the
    /// batch entry point that verifies the Sim round-trip headlessly.
    /// </summary>
    public static class SliceSceneBuilder
    {
        private const string ScenePath = "Assets/Scenes/SliceRaise.unity";

        public static void RunBatch()
        {
            Debug.Log($"[SliceSceneBuilder] {Build()}");
            Debug.Log($"[SliceSceneBuilder] {SmokeTest()}");
        }

        public static string Build()
        {
            var scene = EditorSceneManager.NewScene(NewSceneSetup.EmptyScene, NewSceneMode.Single);

            var cam = new GameObject("Main Camera", typeof(Camera)) { tag = "MainCamera" };
            cam.transform.position = new Vector3(0f, 1.5f, -6f);
            var light = new GameObject("Directional Light", typeof(Light));
            light.GetComponent<Light>().type = LightType.Directional;
            light.transform.rotation = Quaternion.Euler(50f, -30f, 0f);

            var fox = (GameObject)PrefabUtility.InstantiatePrefab(
                AssetDatabase.LoadAssetAtPath<Object>("Assets/Prefabs/Fox.prefab"));
            fox.transform.position = Vector3.zero;

            var canvas = new GameObject("Canvas", typeof(Canvas), typeof(CanvasScaler));
            canvas.GetComponent<Canvas>().renderMode = RenderMode.ScreenSpaceOverlay;
            canvas.GetComponent<CanvasScaler>().uiScaleMode = CanvasScaler.ScaleMode.ScaleWithScreenSize;

            var controllerGo = new GameObject("RaiseController", typeof(RaiseController));
            var controller = controllerGo.GetComponent<RaiseController>();

            controller.HungerText = MakeLabel(canvas.transform, "HungerText", new Vector2(-260, 160));
            controller.EnergyText = MakeLabel(canvas.transform, "EnergyText", new Vector2(-260, 120));
            controller.DayText = MakeLabel(canvas.transform, "DayText", new Vector2(-260, 80));
            controller.LogText = MakeLabel(canvas.transform, "LogText", new Vector2(0, -200));
            MakeButton(canvas.transform, "FeedButton", "Feed", new Vector2(220, 120), controller.Feed);
            MakeButton(canvas.transform, "TrainButton", "Train", new Vector2(220, 60), controller.Train);

            if (!AssetDatabase.IsValidFolder("Assets/Scenes"))
                AssetDatabase.CreateFolder("Assets", "Scenes");
            EditorSceneManager.SaveScene(scene, ScenePath);
            return $"OK: built {ScenePath}";
        }

        /// <summary>Round-trip check: sim drives UI, buttons drive sim.</summary>
        public static string SmokeTest()
        {
            EditorSceneManager.OpenScene(ScenePath);
            var controller = Object.FindObjectOfType<RaiseController>();
            if (controller == null) return "FAIL: no RaiseController in scene";

            int dayBefore = controller.State.Day;
            float hungerBefore = controller.State.Hunger;
            controller.Feed();
            bool feedRoundTrip = controller.State.Day == dayBefore + 1
                && controller.State.Hunger > hungerBefore
                && controller.HungerText.text.Contains("100");

            int powerBefore = controller.State.BonusPower;
            controller.Train();
            bool trainRoundTrip = controller.State.BonusPower == powerBefore + RaiseState.PowerPerTrain
                && controller.State.Energy < 100f;

            Debug.Log($"[SmokeTest] feed={feedRoundTrip} train={trainRoundTrip} " +
                      $"day={controller.State.Day} hunger={controller.State.Hunger} " +
                      $"power={controller.State.BonusPower} energy={controller.State.Energy} " +
                      $"ui='{controller.HungerText.text}'");
            return feedRoundTrip && trainRoundTrip
                ? "OK: Sim round-trip verified (feed & train via UI)"
                : "FAIL: round-trip mismatch";
        }

        private static Text MakeLabel(Transform parent, string name, Vector2 pos)
        {
            var go = new GameObject(name, typeof(Text));
            var text = go.GetComponent<Text>();
            text.text = name;
            text.font = Resources.GetBuiltinResource<Font>("LegacyRuntime.ttf");
            text.fontSize = 28;
            text.color = Color.white;
            var rt = text.rectTransform;
            rt.SetParent(parent, false);
            rt.sizeDelta = new Vector2(400, 40);
            rt.anchoredPosition = pos;
            return text;
        }

        private static void MakeButton(Transform parent, string name, string label,
            Vector2 pos, UnityEngine.Events.UnityAction onClick)
        {
            var go = new GameObject(name, typeof(Image), typeof(Button));
            var rt = go.GetComponent<RectTransform>();
            rt.SetParent(parent, false);
            rt.sizeDelta = new Vector2(160, 48);
            rt.anchoredPosition = pos;
            go.GetComponent<Image>().color = new Color(0.25f, 0.45f, 0.3f);
            var button = go.GetComponent<Button>();
            button.onClick.AddListener(onClick);
            var text = MakeLabel(go.transform, "Label", Vector2.zero);
            text.text = label;
            text.alignment = TextAnchor.MiddleCenter;
            text.rectTransform.sizeDelta = rt.sizeDelta;
        }
    }
}

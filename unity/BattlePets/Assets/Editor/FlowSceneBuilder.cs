using BattlePets.Client;
using BattlePets.Sim;
using UnityEditor;
using UnityEditor.SceneManagement;
using UnityEngine;
using UnityEngine.UI;

namespace BattlePets.Editor
{
    /// <summary>
    /// Builds the slice flow scene (slice Phase 5): name screen → raise
    /// panel → 3-battle ladder → victory/defeat/slice-complete. Includes a
    /// headless playthrough smoke test driven entirely through the
    /// controller's public methods.
    /// </summary>
    public static class FlowSceneBuilder
    {
        private const string ScenePath = "Assets/Scenes/SliceFlow.unity";

        /// <summary>Batch-mode entry point (-executeMethod).</summary>
        public static void RunBatch()
        {
            Debug.Log($"[FlowSceneBuilder] {Build()}");
            Debug.Log($"[FlowSceneBuilder] {SmokeTest()}");
        }

        public static string Build()
        {
            var scene = EditorSceneManager.NewScene(NewSceneSetup.EmptyScene, NewSceneMode.Single);

            var cameraGo = new GameObject("Main Camera");
            cameraGo.tag = "MainCamera";
            cameraGo.AddComponent<Camera>();
            cameraGo.transform.position = new Vector3(10f, 7f, -14f);
            cameraGo.transform.rotation = Quaternion.Euler(15f, 0f, 0f);
            var lightGo = new GameObject("Dir Light");
            lightGo.AddComponent<Light>().type = LightType.Directional;
            lightGo.transform.rotation = Quaternion.Euler(50f, -30f, 0f);

            var canvasGo = new GameObject("Canvas");
            var canvas = canvasGo.AddComponent<Canvas>();
            canvas.renderMode = RenderMode.ScreenSpaceOverlay;
            var scaler = canvasGo.AddComponent<CanvasScaler>();
            scaler.uiScaleMode = CanvasScaler.ScaleMode.ScaleWithScreenSize;
            // Without a raycaster the EventSystem never hits any UI element
            // (everything renders but nothing is clickable).
            canvasGo.AddComponent<UnityEngine.UI.GraphicRaycaster>();
            scaler.referenceResolution = new Vector2(1920f, 1080f);

            var controller = canvasGo.AddComponent<SliceFlowController>();
            controller.NamePanel = MakePanel(canvasGo, "NamePanel");
            controller.RaisePanel = MakePanel(canvasGo, "RaisePanel");
            controller.BattlePanel = MakePanel(canvasGo, "BattlePanel");
            controller.EndPanel = MakePanel(canvasGo, "EndPanel");
            controller.BattleLogText = MakeLabel(controller.BattlePanel.transform, "BattleLog", new Vector2(0f, -220f));
            controller.EndText = MakeLabel(controller.EndPanel.transform, "EndText", new Vector2(0f, 60f));
            controller.EndText.fontSize = 40;

            // Name screen
            MakeLabel(controller.NamePanel.transform, "Title", new Vector2(0f, 280f)).text = "Battle Pets — Slice";
            MakeLabel(controller.NamePanel.transform, "Prompt", new Vector2(0f, 180f)).text = "Name your fox:";
            var input = controller.NamePanel.AddComponent<InputField>();
            input.targetGraphic = null;
            var inputText = MakeLabel(controller.NamePanel.transform, "InputText", Vector2.zero);
            input.textComponent = inputText;
            input.text = "Rusty";
            MakeButton(controller.NamePanel.transform, "StartButton", "Begin", new Vector2(0f, -120f), controller.StartGame);

            // Raise panel
            controller.HungerText = MakeLabel(controller.RaisePanel.transform, "Hunger", new Vector2(-260f, 160f));
            controller.EnergyText = MakeLabel(controller.RaisePanel.transform, "Energy", new Vector2(-260f, 120f));
            controller.DayText = MakeLabel(controller.RaisePanel.transform, "Day", new Vector2(-260f, 80f));
            controller.RaiseLogText = MakeLabel(controller.RaisePanel.transform, "RaiseLog", new Vector2(0f, -160f));
            MakeButton(controller.RaisePanel.transform, "FeedButton", "Feed", new Vector2(220f, 120f), controller.Feed);
            MakeButton(controller.RaisePanel.transform, "TrainButton", "Train", new Vector2(220f, 60f), controller.Train);
            MakeButton(controller.RaisePanel.transform, "BattleButton", "To the Arena!", new Vector2(0f, -80f), controller.BeginBattle);

            // Battle panel: HP bars
            controller.PlayerHpFill = MakeHpBar(controller.BattlePanel, "PlayerHp", new Vector2(-300f, 180f));
            controller.EnemyHpFill = MakeHpBar(controller.BattlePanel, "EnemyHp", new Vector2(300f, 180f));

            // End panel retry button
            MakeButton(controller.EndPanel.transform, "RetryButton", "Back to Raising", new Vector2(0f, -120f), controller.Retry);

            // Prefabs wired by name under Assets/Prefabs
            controller.PlayerPrefab = AssetDatabase.LoadAssetAtPath<GameObject>("Assets/Prefabs/Fox.prefab");
            controller.OpponentPrefabs = new GameObject[SliceFlow.Ladder.Count];
            string[] prefabNames = { "Hamster", "FoxFrost", "FoxChampion" };
            for (int i = 0; i < prefabNames.Length; i++)
                controller.OpponentPrefabs[i] = AssetDatabase.LoadAssetAtPath<GameObject>($"Assets/Prefabs/{prefabNames[i]}.prefab");

            // Battle controller lives on its own object
            var battleGo = new GameObject("BattleController");
            var battle = battleGo.AddComponent<BattleController>();
            battle.LogText = controller.BattleLogText;
            controller.Battle = battle;

            // UI input: without an EventSystem, buttons and the name InputField
            // render but never receive clicks. This project uses the Input
            // System package (Player Settings → Active Input Handling), so the
            // module must be InputSystemUIInputModule — StandaloneInputModule
            // would throw InvalidOperationException every frame.
            if (Object.FindAnyObjectByType<UnityEngine.EventSystems.EventSystem>() == null)
            {
                var es = new GameObject("EventSystem",
                    typeof(UnityEngine.EventSystems.EventSystem));
                es.AddComponent<UnityEngine.InputSystem.UI.InputSystemUIInputModule>();
            }

            // Initial screen state: panels are children of the Canvas, so they
            // never appear as root objects — deactivate them explicitly.
            controller.RaisePanel.SetActive(false);
            controller.BattlePanel.SetActive(false);
            controller.EndPanel.SetActive(false);
            controller.NamePanel.SetActive(true);

            EditorSceneManager.SaveScene(scene, ScenePath);
            return $"OK: built {ScenePath}";
        }

        public static string SmokeTest()
        {
            EditorSceneManager.OpenScene(ScenePath);
            var controller = Object.FindAnyObjectByType<SliceFlowController>();
            if (controller == null) return "FAIL: no SliceFlowController";
            string result = controller.RunHeadlessPlaythrough();
            return result;
        }

        private static Text MakeLabel(Transform parent, string name, Vector2 pos)
        {
            var go = new GameObject(name, typeof(Text));
            var text = go.GetComponent<Text>();
            text.text = name;
            text.font = Resources.GetBuiltinResource<Font>("LegacyRuntime.ttf");
            text.fontSize = 30;
            text.color = Color.white;
            var rt = text.rectTransform;
            rt.SetParent(parent, false);
            rt.sizeDelta = new Vector2(500, 44);
            rt.anchoredPosition = pos;
            return text;
        }

        private static Button MakeButton(Transform parent, string name, string label,
            Vector2 pos, UnityEngine.Events.UnityAction onClick)
        {
            var go = new GameObject(name, typeof(Image), typeof(Button));
            var rt = go.GetComponent<RectTransform>();
            rt.SetParent(parent, false);
            rt.sizeDelta = new Vector2(280, 48);
            rt.anchoredPosition = pos;
            go.GetComponent<Image>().color = new Color(0.25f, 0.45f, 0.3f);
            var button = go.GetComponent<Button>();
            button.onClick.AddListener(onClick);
            var text = MakeLabel(go.transform, "Label", Vector2.zero);
            text.text = label;
            text.alignment = TextAnchor.MiddleCenter;
            text.rectTransform.sizeDelta = rt.sizeDelta;
            return button;
        }

        private static GameObject MakePanel(GameObject canvas, string name)        {
            var panel = new GameObject(name, typeof(RectTransform));
            panel.transform.SetParent(canvas.transform, false);
            var rect = (RectTransform)panel.transform;
            rect.anchorMin = Vector2.zero;
            rect.anchorMax = Vector2.one;
            rect.offsetMin = rect.offsetMax = Vector2.zero;
            panel.AddComponent<Image>().color = new Color(0.12f, 0.11f, 0.15f, 0.6f);
            return panel;
        }

        private static Image MakeHpBar(GameObject panel, string name, Vector2 pos)
        {
            var back = new GameObject(name, typeof(RectTransform));
            back.transform.SetParent(panel.transform, false);
            var backRect = (RectTransform)back.transform;
            backRect.sizeDelta = new Vector2(300f, 26f);
            backRect.anchoredPosition = pos;
            back.AddComponent<Image>().color = new Color(0f, 0f, 0f, 0.7f);
            var fillGo = new GameObject(name + "Fill", typeof(RectTransform));
            fillGo.transform.SetParent(back.transform, false);
            var fillRect = (RectTransform)fillGo.transform;
            fillRect.anchorMax = Vector2.one;
            fillRect.offsetMin = fillRect.offsetMax = Vector2.zero;
            var fill = fillGo.AddComponent<Image>();
            fill.color = name.StartsWith("Player") ? new Color(0.3f, 0.9f, 0.3f) : new Color(0.9f, 0.3f, 0.3f);
            fill.type = Image.Type.Filled;
            fill.fillMethod = Image.FillMethod.Horizontal;
            return fill;
        }
    }
}

using System.Collections.Generic;
using UnityEditor;
using UnityEditor.Animations;
using UnityEngine;

/// <summary>
/// Builds the hamster proof rig: 5 hand-keyed animation clips (idle, walk,
/// attack, hurt, ko) + AnimatorController with trigger transitions + Animator
/// on the Hamster root. Run once via the Unity CLI bridge:
///   unity command eval "BattlePets.Editor.HamsterRigBuilder.Build()"
/// </summary>
namespace BattlePets.Editor
{
    public static class HamsterRigBuilder
    {
        private const string BodyPath = "Body_Root";
        private const string HeadPath = "Head_Neck";
        private const string TailPath = "Tail_Base";
        private const string LegsPath = "Legs_Hips";

        private const float BodyBaseY = -1.38f;

        private static AnimationClip NewClip(string name, bool loop)
        {
            var clip = new AnimationClip { name = name };
            var settings = new AnimationClipSettings { loopTime = loop };
            AnimationUtility.SetAnimationClipSettings(clip, settings);
            return clip;
        }

        private static void Curve(AnimationClip clip, string path, string prop, params Keyframe[] keys)
        {
            clip.SetCurve(path, typeof(Transform), prop, new AnimationCurve(keys));
        }

        private static AnimationClip Idle()
        {
            var clip = NewClip("idle", true);
            Curve(clip, BodyPath, "localPosition.y",
                new Keyframe(0f, BodyBaseY), new Keyframe(1f, BodyBaseY - 0.08f), new Keyframe(2f, BodyBaseY));
            Curve(clip, HeadPath, "localEulerAnglesRaw.z",
                new Keyframe(0f, 0f), new Keyframe(1f, 3f), new Keyframe(2f, 0f));
            Curve(clip, TailPath, "localEulerAnglesRaw.z",
                new Keyframe(0f, 0f), new Keyframe(0.5f, 8f), new Keyframe(1.5f, -8f), new Keyframe(2f, 0f));
            return clip;
        }

        private static AnimationClip Walk()
        {
            var clip = NewClip("walk", true);
            Curve(clip, BodyPath, "localPosition.y",
                new Keyframe(0f, BodyBaseY), new Keyframe(0.15f, BodyBaseY - 0.10f),
                new Keyframe(0.3f, BodyBaseY), new Keyframe(0.45f, BodyBaseY - 0.10f), new Keyframe(0.6f, BodyBaseY));
            Curve(clip, LegsPath, "localEulerAnglesRaw.z",
                new Keyframe(0f, 10f), new Keyframe(0.3f, -10f), new Keyframe(0.6f, 10f));
            Curve(clip, HeadPath, "localEulerAnglesRaw.z",
                new Keyframe(0f, -2f), new Keyframe(0.3f, 2f), new Keyframe(0.6f, -2f));
            Curve(clip, TailPath, "localEulerAnglesRaw.z",
                new Keyframe(0f, 6f), new Keyframe(0.3f, -6f), new Keyframe(0.6f, 6f));
            return clip;
        }

        private static AnimationClip Attack()
        {
            var clip = NewClip("attack", false);
            Curve(clip, HeadPath, "localEulerAnglesRaw.z",
                new Keyframe(0f, 0f), new Keyframe(0.12f, -20f), new Keyframe(0.2f, -16f), new Keyframe(0.45f, 0f));
            Curve(clip, BodyPath, "localEulerAnglesRaw.z",
                new Keyframe(0f, 0f), new Keyframe(0.15f, -5f), new Keyframe(0.45f, 0f));
            Curve(clip, BodyPath, "localPosition.x",
                new Keyframe(0f, 0f), new Keyframe(0.15f, 0.35f), new Keyframe(0.45f, 0f));
            Curve(clip, TailPath, "localEulerAnglesRaw.z",
                new Keyframe(0f, 0f), new Keyframe(0.15f, 14f), new Keyframe(0.45f, 0f));
            return clip;
        }

        private static AnimationClip Hurt()
        {
            var clip = NewClip("hurt", false);
            Curve(clip, BodyPath, "localEulerAnglesRaw.z",
                new Keyframe(0f, 0f), new Keyframe(0.1f, 9f), new Keyframe(0.35f, 0f));
            Curve(clip, BodyPath, "localPosition.x",
                new Keyframe(0f, 0f), new Keyframe(0.1f, -0.3f), new Keyframe(0.35f, 0f));
            Curve(clip, HeadPath, "localEulerAnglesRaw.z",
                new Keyframe(0f, 0f), new Keyframe(0.1f, 12f), new Keyframe(0.35f, 0f));
            Curve(clip, LegsPath, "localEulerAnglesRaw.z",
                new Keyframe(0f, 0f), new Keyframe(0.1f, -6f), new Keyframe(0.35f, 0f));
            return clip;
        }

        private static AnimationClip Ko()
        {
            var clip = NewClip("ko", false);
            Curve(clip, BodyPath, "localEulerAnglesRaw.z",
                new Keyframe(0f, 0f), new Keyframe(0.35f, 14f), new Keyframe(0.9f, -86f),
                new Keyframe(1.05f, -90f), new Keyframe(1.2f, -90f));
            Curve(clip, BodyPath, "localPosition.y",
                new Keyframe(0f, BodyBaseY), new Keyframe(0.9f, -2.6f), new Keyframe(1.2f, -2.65f));
            Curve(clip, HeadPath, "localEulerAnglesRaw.z",
                new Keyframe(0f, 0f), new Keyframe(0.5f, 10f), new Keyframe(1.2f, 18f));
            Curve(clip, TailPath, "localEulerAnglesRaw.z",
                new Keyframe(0f, 0f), new Keyframe(0.4f, 18f), new Keyframe(1.2f, 10f));
            return clip;
        }

        private static AnimatorStateTransition TriggerTransition(AnimatorState from, AnimatorState to, string trigger)
        {
            var t = from.AddTransition(to);
            t.exitTime = 0f;
            t.duration = 0f;
            t.AddCondition(AnimatorConditionMode.If, 0, trigger);
            return t;
        }

        public static string Build()
        {
            var idle = Idle();
            var walk = Walk();
            var attack = Attack();
            var hurt = Hurt();
            var ko = Ko();

            string[] names = { "idle", "walk", "attack", "hurt", "ko" };
            AnimationClip[] clips = { idle, walk, attack, hurt, ko };
            for (int i = 0; i < clips.Length; i++)
            {
                const string dir = "Assets/Animation";
                if (!AssetDatabase.IsValidFolder(dir))
                    AssetDatabase.CreateFolder("Assets", "Animation");
                AssetDatabase.CreateAsset(clips[i], $"{dir}/Hamster_{names[i]}.anim");
            }

            var controller = AnimatorController.CreateAnimatorControllerAtPath("Assets/Animation/Hamster.controller");
            var sm = controller.layers[0].stateMachine;

            var idleState = sm.AddState("idle", new Vector3(300, 0, 0));
            var walkState = sm.AddState("walk", new Vector3(520, 120, 0));
            var attackState = sm.AddState("attack", new Vector3(520, -30, 0));
            var hurtState = sm.AddState("hurt", new Vector3(520, -180, 0));
            var koState = sm.AddState("ko", new Vector3(520, -330, 0));
            idleState.motion = idle;
            walkState.motion = walk;
            attackState.motion = attack;
            hurtState.motion = hurt;
            koState.motion = ko;
            sm.defaultState = idleState;

            foreach (var p in names)
                controller.AddParameter(p, AnimatorControllerParameterType.Trigger);

            TriggerTransition(idleState, walkState, "walk");
            TriggerTransition(idleState, attackState, "attack");
            TriggerTransition(idleState, hurtState, "hurt");
            TriggerTransition(idleState, koState, "ko");
            TriggerTransition(walkState, idleState, "stop");

            foreach (var oneShot in new[] { attackState, hurtState })
            {
                var back = oneShot.AddTransition(idleState);
                back.hasExitTime = true;
                back.exitTime = 0.95f;
                back.duration = 0.05f;
            }
            // ko is terminal within a battle: no auto-return.

            var hamster = GameObject.Find("Hamster");
            if (hamster == null)
                return "FAIL: no GameObject named 'Hamster' in the open scene";
            var animator = hamster.AddComponent<Animator>();
            animator.runtimeAnimatorController = controller;

            var scene = UnityEditor.SceneManagement.EditorSceneManager.GetActiveScene();
            UnityEditor.SceneManagement.EditorSceneManager.MarkSceneDirty(scene);
            UnityEditor.SceneManagement.EditorSceneManager.SaveScene(scene);
            return "OK: 5 clips + controller + animator built and scene saved";
        }
    }
}

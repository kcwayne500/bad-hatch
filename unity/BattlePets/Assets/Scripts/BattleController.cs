using System.Collections.Generic;
using System.Linq;
using BattlePets.Sim;
using UnityEngine;
using UnityEngine.UI;

namespace BattlePets.Client
{
    /// <summary>
    /// Presentation glue for battles (slice Phase 4). Runs the deterministic
    /// Simulator to completion, maps its event stream via BattleDirector and
    /// replays the resulting ViewCommands in tick order. No battle logic
    /// lives here — decisions were made by BattlePets.Sim.
    /// </summary>
    public class BattleController : MonoBehaviour
    {
        /// <summary>Sim ticks replayed per second of wall-clock playback.</summary>
        public const float TicksPerSecond = 30f;

        private List<ViewCommand> _commands = [];
        private List<BattleEvent> _events = [];
        private float _playhead;
        private int _cursor;
        private readonly Dictionary<PetId, string> _currentAnim = [];
        private readonly List<Side> _sides = [];

        private sealed class Side
        {
            public PetId Id;
            public Animator Anim;
            public Image HpFill;
            public string LastAnim = "";
        }

        public Text LogText;
        public bool Finished { get; private set; }
        public Team? Winner { get; private set; }

        public void Begin(BattleConfig config)
        {
            var sim = new Simulator(config);
            var result = sim.RunToCompletion(10_000);

            _commands = BattleDirector.Map(sim.Events);
            _events = sim.Events.ToList();
            _sides.Clear();
            _playhead = 0f;
            _cursor = 0;
            _currentAnim.Clear();
            Finished = false;
            Winner = result.Winner;
        }

        public void RegisterSide(PetId id, Animator anim, Image hpFill)
        {
            _sides.Add(new Side { Id = id, Anim = anim, HpFill = hpFill });
        }

        /// <summary>Registers one side per team from the spawn events, so
        /// callers don't need to know spawn order (slice Phase 5).</summary>
        public void RegisterSidesFromSpawns(Animator playerAnim, Image playerHp, Animator enemyAnim, Image enemyHp)
        {
            foreach (var spawn in _events.OfType<SpawnedEvent>())
            {
                if (spawn.Pet.Team == Team.A) RegisterSide(spawn.Pet.Id, playerAnim, playerHp);
                else RegisterSide(spawn.Pet.Id, enemyAnim, enemyHp);
            }
        }

        public void Advance(float seconds)
        {
            if (Finished) return;
            _playhead += seconds * TicksPerSecond;

            while (_cursor < _commands.Count && _commands[_cursor].Tick <= _playhead)
            {
                Apply(_commands[_cursor]);
                _cursor++;
            }
            if (_cursor >= _commands.Count) Finished = true;
        }

        private void Apply(ViewCommand command)
        {
            switch (command)
            {
                case PlayAnimCommand a:
                    var side = _sides.Find(s => s.Id.Equals(a.Pet));
                    // One-shot anims (attack/hurt/ko) auto-return to idle, so
                    // repeats must always retrigger; loopers dedup instead.
                    bool oneShot = a.Anim is "attack" or "hurt" or "ko";
                    if (side != null && (oneShot || a.Anim != side.LastAnim))
                    {
                        side.LastAnim = a.Anim;
                        side.Anim.SetTrigger(a.Anim);
                    }
                    break;
                case HpCommand h:
                    var s2 = _sides.Find(s => s.Id.Equals(h.Pet));
                    if (s2 != null && h.MaxHp > 0f)
                        s2.HpFill.fillAmount = h.Hp / h.MaxHp;
                    break;
                case LogCommand l:
                    if (LogText != null) LogText.text = l.Message;
                    break;
                case BattleEndCommand end:
                    Finished = true;
                    break;
            }
        }

        private void Update() => Advance(Time.deltaTime);
    }
}

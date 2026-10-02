using BattlePets.Sim;
using UnityEngine;
using UnityEngine.UI;

namespace BattlePets.Client
{
    /// <summary>
    /// Presentation glue for the raise phase (spec FR1/FR4). All state lives
    /// in BattlePets.Sim.RaiseState — this class only forwards button input
    /// and paints UI. No game rules here.
    /// </summary>
    public class RaiseController : MonoBehaviour
    {
        public RaiseState State { get; private set; } = new RaiseState(new PetStats(
            MaxHp: 100f,
            AttackDamage: 10f,
            AttackCooldownTicks: 15,
            MoveSpeed: 1f,
            Range: 0.5f,
            Armor: 0f,
            DodgeChance: 0f));

        public Text HungerText;
        public Text EnergyText;
        public Text DayText;
        public Text LogText;

        public void Feed()
        {
            bool ok = State.Feed();
            LogText.text = ok ? $"{State.Name} eats happily." : $"{State.Name} is not hungry right now.";
            Refresh();
        }

        public void Train()
        {
            bool ok = State.Train();
            LogText.text = ok
                ? $"Training pays off (+{RaiseState.PowerPerTrain} power)."
                : "Too tired to train. Feed first!";
            Refresh();
        }

        public void Refresh()
        {
            HungerText.text = $"Hunger {State.Hunger:0}/{RaiseState.HungerMax:0}";
            EnergyText.text = $"Energy {State.Energy:0}/{RaiseState.EnergyMax:0}";
            DayText.text = $"Day {State.Day}";
        }

        private void Start() => Refresh();
    }
}

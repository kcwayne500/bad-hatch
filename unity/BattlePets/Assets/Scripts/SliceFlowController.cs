using BattlePets.Sim;
using System.Collections.Generic;
using UnityEngine;
using UnityEngine.UI;

namespace BattlePets.Client;

/// <summary>
/// Playable-slice flow glue (slice Phase 5). Owns a SliceFlow and shows
/// exactly one panel at a time: Name → Raise → Battle → (Raise | End).
/// All rules live in BattlePets.Sim; this class only moves UI state.
/// </summary>
public class SliceFlowController : MonoBehaviour
{
    private static readonly PetStats PlayerBaseStats = new(
        MaxHp: 100f, AttackDamage: 10f, AttackCooldownTicks: 15,
        MoveSpeed: 1f, Range: 0.5f, Armor: 0f, DodgeChance: 0f);

    private SliceFlow _flow = null!;

    public BattleController Battle = null!;

    public GameObject NamePanel = null!, RaisePanel = null!, BattlePanel = null!, EndPanel = null!;
    public InputField NameInput = null!;
    public Text HungerText = null!, EnergyText = null!, DayText = null!, RaiseLogText = null!;
    public Text BattleLogText = null!, EndText = null!;
    public Image PlayerHpFill = null!, EnemyHpFill = null!;
    public GameObject PlayerPrefab = null!;
    public GameObject[] OpponentPrefabs = null!; // indexed by ladder rung
    public Vector3 PlayerSpawn = new(6f, 0f, 4f);
    public Vector3 OpponentSpawn = new(14f, 0f, 6f);

    private GameObject _playerView = null!, _opponentView = null!;

    public void StartGame()
    {
        string name = NameInput != null && !string.IsNullOrWhiteSpace(NameInput.text)
            ? NameInput.text.Trim()
            : "Rusty";
        _flow = new SliceFlow(PlayerBaseStats, name);
        RaiseLogText.text = $"{name} joins the arena!";
        Show(RaisePanel);
        RefreshRaise();
    }

    public void Feed()
    {
        if (_flow == null) return;
        RaiseLogText.text = _flow.Raise.Feed()
            ? $"{_flow.Raise.Name} eats happily."
            : "Not hungry right now.";
        RefreshRaise();
    }

    public void Train()
    {
        if (_flow == null) return;
        RaiseLogText.text = _flow.Raise.Train()
            ? $"Training pays off (+{RaiseState.PowerPerTrain} power)."
            : "Too tired to train. Feed first!";
        RefreshRaise();
    }

    public void BeginBattle()
    {
        if (_flow == null) return;
        if (_playerView != null) Destroy(_playerView);
        if (_opponentView != null) Destroy(_opponentView);
        _playerView = Instantiate(PlayerPrefab, PlayerSpawn, Quaternion.identity);
        _playerView.transform.rotation = Quaternion.Euler(0f, -90f, 0f);
        _opponentView = Instantiate(OpponentPrefabs[_flow.BattleIndex], OpponentSpawn, Quaternion.identity);
        _opponentView.transform.rotation = Quaternion.Euler(0f, 90f, 0f);
        Battle.Begin(_flow.NextBattle());
        Battle.RegisterSidesFromSpawns(
            _playerView.GetComponent<Animator>(), PlayerHpFill,
            _opponentView.GetComponent<Animator>(), EnemyHpFill);
        Show(BattlePanel);
    }

    public void Retry()
    {
        EndText.text = "";
        Show(RaisePanel);
        RefreshRaise();
    }

    private void Update()
    {
        if (_flow == null || Battle == null || !Battle.Finished
            || !BattlePanel.activeSelf || EndPanel.activeSelf) return;
        bool won = _flow.ReportResult(Battle.Winner);
        if (_flow.SliceComplete)
        {
            EndText.text = $"Slice complete! {_flow.Raise.Name} is champion of the ladder.";
            Show(EndPanel);
        }
        else if (won)
        {
            RaiseLogText.text = $"Victory! Next opponent: {_flow.OpponentName}.";
            Show(RaisePanel);
            RefreshRaise();
        }
        else
        {
            EndText.text = "Defeat. Feed and train, then try again!";
            Show(EndPanel);
        }
    }

    private void Show(GameObject panel)
    {
        NamePanel.SetActive(panel == NamePanel);
        RaisePanel.SetActive(panel == RaisePanel);
        BattlePanel.SetActive(panel == BattlePanel);
        EndPanel.SetActive(panel == EndPanel);
    }

    private void RefreshRaise()
    {
        HungerText.text = $"Hunger {_flow.Raise.Hunger:0}/100";
        EnergyText.text = $"Energy {_flow.Raise.Energy:0}/100";
        DayText.text = $"Day {_flow.Raise.Day} — next: {_flow.OpponentName}";
    }

    /// <summary>Headless playthrough used by the batch smoke test.</summary>
    public string RunHeadlessPlaythrough()
    {
        StartGame();
        while (_flow.Raise.Train()) { }
        for (int battle = 0; battle < SliceFlow.Ladder.Count; battle++)
        {
            BeginBattle();
            int guard = 0;
            while (!Battle.Finished && guard++ < 10_000) Battle.Advance(1f / 30f);
            if (!Battle.Finished) return "FAIL: battle did not finish";
            bool advanced = _flow.ReportResult(Battle.Winner);
            if (!advanced && !_flow.SliceComplete) return $"FAIL: lost ladder battle {battle}";
            EndPanel.SetActive(false);
        }
        return _flow.SliceComplete
            ? $"OK: playthrough complete, player={_flow.Raise.Name}"
            : "FAIL: slice not complete after ladder";
    }
}

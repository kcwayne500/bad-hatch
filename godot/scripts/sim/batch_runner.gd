class_name BatchRunner
extends RefCounted
## Batches many seeded battles into aggregate balance statistics, ported from
## BattleReport.cs BatchRunner (spec FR4). Battle i uses seed template.seed + i.


static func run(template: BattleConfig, count: int, tick_limit: int) -> BatchSummary:
	var a_wins := 0
	var b_wins := 0
	var draws := 0
	var total_ticks := 0
	var ko_counts := {}
	for i in count:
		var config := BattleConfig.new(
			template.seed + i, template.bounds, template.team_a, template.team_b
		)
		var sim := Simulator.new(config)
		var result := sim.run_to_completion(tick_limit)
		if result.winner == BattleEnums.Team.A:
			a_wins += 1
		elif result.winner == BattleEnums.Team.B:
			b_wins += 1
		else:
			draws += 1
		total_ticks += result.ticks_elapsed
		for event in sim.events:
			var ko := event as BattleEvents.KoedEvent
			if ko != null:
				var pet_name: String = ko.pet.config.name
				ko_counts[pet_name] = int(ko_counts.get(pet_name, 0)) + 1
	var average := 0.0 if count == 0 else float(total_ticks) / count
	return BatchSummary.new(count, a_wins, b_wins, draws, average, ko_counts)

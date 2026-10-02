class_name BattleReport
extends RefCounted
## Renders a single battle's outcome as a readable text report, ported from
## BattleReport.cs (spec FR4).


static func render(result: BattleResult, events: Array) -> String:
	var lines: Array[String] = []
	if result.winner == null:
		lines.append("Draw")
	else:
		lines.append("Winner: Team %s" % BattleEnums.Team.find_key(result.winner))
	lines.append("Ticks: %d" % result.ticks_elapsed)
	var koed: Array[String] = []
	for event in events:
		var ko := event as BattleEvents.KoedEvent
		if ko != null:
			koed.append(ko.pet.config.name)
	if not koed.is_empty():
		lines.append("KO'd: %s" % ", ".join(koed))
	return "\n".join(lines)

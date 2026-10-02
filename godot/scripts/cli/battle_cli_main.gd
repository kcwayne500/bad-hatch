extends SceneTree
## Entry point wrapper so battle_cli.gd can run standalone:
## godot --headless --script res://scripts/cli/battle_cli_main.gd -- <args>


func _initialize() -> void:
	var code: int = BattleCli.main(OS.get_cmdline_user_args())
	quit(code)

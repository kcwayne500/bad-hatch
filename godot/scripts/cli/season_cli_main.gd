extends SceneTree
## Entry point wrapper so season_cli.gd can run standalone:
## godot --headless --script res://scripts/cli/season_cli_main.gd -- <args>


func _initialize() -> void:
	var code: int = SeasonCli.main(OS.get_cmdline_user_args())
	quit(code)

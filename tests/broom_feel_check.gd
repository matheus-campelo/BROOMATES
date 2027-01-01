extends SceneTree # seconds: 40 # green: ^SUMMARY: [1-9][0-9]* passed, 0 failed
## Wrapper standalone da BroomFeelTestSuite p/ o CI (step proprio com
## audio/VFX): vazia nao decola, input por assento via snapshot do
## ocupante, deriva/turbo com custo, pouso legivel, wobble.
## Rodar: godot --headless --path . --script res://tests/broom_feel_check.gd


func _initialize() -> void:
	call_deferred(&"_run")


func _run() -> void:
	var suite: BroomFeelTestSuite = BroomFeelTestSuite.new()
	root.add_child(suite)
	var result: Array[int] = await suite.run()
	print("SUMMARY: %d passed, %d failed" % [result[0], result[1]])
	quit(0 if result[1] == 0 else 1)

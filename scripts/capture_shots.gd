extends SceneTree
## Deterministic screenshot and pointer-hit driver for Compile Errors: The Night Camp.
## Run: NC_SHOT_DIR=shots godot --path . --resolution 360x640 --script scripts/capture_shots.gd

const E = preload("res://scripts/engine.gd")

var main: Control
var out_dir := ""
var tag := ""
var pointer_ok := false


func _initialize() -> void:
	out_dir = OS.get_environment("NC_SHOT_DIR")
	if out_dir == "":
		out_dir = "res://shots"
	tag = OS.get_environment("NC_SHOT_TAG")
	DirAccess.make_dir_recursive_absolute(out_dir)
	_run.call_deferred()


func _frames(n: int = 2) -> void:
	for i in range(n):
		await process_frame


func _shot(file_name: String) -> void:
	await _frames(3)
	await RenderingServer.frame_post_draw
	var img: Image = get_root().get_texture().get_image()
	var path := out_dir.path_join(file_name)
	var err := img.save_png(path)
	print("SHOT ", tag, " ", file_name, " ", img.get_width(), "x", img.get_height(), " err=", err)


func _reset_progress(sound_on: bool = false) -> void:
	main.progress = {"solved": {}, "ratings": {}, "daily": {}, "seen": {},
		"settings": {"sound": sound_on}, "current": 0}
	main._normalize_progress()


func _hit_idx(idx: int) -> void:
	for h in main.cell_hits:
		if int(h["idx"]) == idx:
			main._pointer_down((h["rect"] as Rect2).get_center())
			return


func _tap_cell(idx: int) -> void:
	_hit_idx(idx)


func _apply_mid(tent_cap: int = -1, marks: int = 3) -> void:
	# Place all but the last tent correctly, then add a few harmless fern markers.
	var lv: Dictionary = main.level
	var n: int = int(lv.get("size", 4))
	var sol: Array = E.solution_grid(lv)
	var par: int = int(lv.get("par", 0))
	var allowed_tents: int = par - 1 if tent_cap < 0 else min(tent_cap, par - 1)
	var tents := 0
	var marked := 0
	for i in range(n * n):
		if main.solved:
			break
		if E.is_given(lv, i):
			continue
		var target: int = int(sol[i])
		if target == E.TENT and tents < allowed_tents:
			_tap_cell(i)
			tents += 1
	if bool(main.solved):
		return
	for i in range(n * n):
		if main.solved or marked >= marks:
			break
		if E.is_given(lv, i):
			continue
		if int(sol[i]) == 0 and int(main.board_values[i]) == 0:
			_tap_cell(i)
			_tap_cell(i)
			marked += 1


func _solve_pointer() -> void:
	var lv: Dictionary = main.level
	var n: int = int(lv.get("size", 4))
	var sol: Array = E.solution_grid(lv)
	for i in range(n * n):
		if main.solved:
			break
		if E.is_given(lv, i):
			continue
		var target: int = int(sol[i])
		var guard := 0
		while not main.solved and int(main.board_values[i]) != target and guard < 5:
			_hit_idx(i)
			guard += 1
			await _frames(1)


func _run() -> void:
	var scene: PackedScene = load("res://scenes/Main.tscn")
	main = scene.instantiate()
	get_root().add_child(main)
	await _frames(3)
	main.today_override = "2026-12-30"
	_reset_progress(false)
	main._go_title()
	main.clock_t = 0.85
	await _frames(2)
	await _shot("01_title.png")

	# Camp 1 fresh: opening ground with fixed pines and clues.
	main._start_level(0, true)
	await _frames(3)
	await _shot("02_camp_01_fresh.png")

	# Camp 5 midway: some tents pitched, some fern markers noted.
	main._start_level(4, true)
	await _frames(3)
	_apply_mid()
	main.tap_pulse_t = 0.0
	await _frames(3)
	await _shot("03_camp_05_mid.png")

	# Finish camp 5 from a fresh opening through pointer taps for a par-clean result.
	main._start_level(4, true)
	await _frames(2)
	await _solve_pointer()
	var solved_ptr: bool = bool(main.solved) and str(main.stored_rating) == E.RATING_CLEAN
	main.tap_pulse_t = 0.0
	await _shot("04_camp_05_solved.png")

	# Pointer sanity on camp 2: tap one lawn -> tent, then UNDO restores opening board.
	main._start_level(1, true)
	await _frames(3)
	var lv1: Dictionary = main.level
	var open_sig := str(E.initial_grid(lv1))
	var edit_idx := -1
	for i in range(int(lv1.get("size", 4)) * int(lv1.get("size", 4))):
		if not E.is_given(lv1, i):
			edit_idx = i
			break
	_hit_idx(edit_idx)
	var turn_ok: bool = main.turns_used == 1 and int(main.board_values[edit_idx]) == E.TENT
	main._pointer_down((main.buttons["undo"] as Rect2).get_center())
	var undo_ok: bool = main.turns_used == 0 and str(main.board_values) == open_sig
	print("POINTER ", tag, " solve=", solved_ptr, " turn=", turn_ok, " undo=", undo_ok)
	pointer_ok = solved_ptr and turn_ok and undo_ok

	# Clearing II opener, camp 16, partly pitched.
	main._start_level(16, true)
	await _frames(3)
	_apply_mid()
	main.tap_pulse_t = 0.0
	await _frames(3)
	await _shot("05_camp_16_clearing2.png")

	# Clearing IV opener, camp 46, larger 5x5 grid partly pitched.
	main._start_level(45, true)
	await _frames(3)
	_apply_mid(-1, 4)
	main.tap_pulse_t = 0.0
	await _frames(3)
	await _shot("06_camp_46_clearing4.png")

	# Final camp 90 fresh (large ridge grid).
	main._start_level(89, true)
	await _frames(3)
	await _shot("07_camp_90_final.png")

	# Ledger with believable progress in clearing III.
	_reset_progress(false)
	for i in [0, 1, 2, 4, 5, 6, 7, 8, 9, 10, 11]:
		main.progress["solved"][str(i)] = true
		main.progress["ratings"][str(i)] = E.RATING_CLEAN if i % 3 != 1 else E.RATING_STEADY
	for i in [15, 16, 18, 19, 20, 22, 24, 25, 27, 28]:
		main.progress["solved"][str(i)] = true
		main.progress["ratings"][str(i)] = E.RATING_CLEAN if i % 4 != 2 else E.RATING_STEADY
	for i in [30, 31, 32, 34, 35, 37]:
		main.progress["solved"][str(i)] = true
		main.progress["ratings"][str(i)] = E.RATING_CLEAN if i != 32 else E.RATING_LATE
	main._go_ledger(2)
	await _frames(3)
	await _shot("08_ledger_clearing3.png")

	# Camp notes page 1: six visible files, return note unlocked, evening locked.
	_reset_progress(false)
	for lid in ["first", "pair", "line", "diag", "ridge", "crown"]:
		main.progress["seen"][lid] = true
	main._go_codex(0)
	await _frames(3)
	await _shot("09_notes_p1.png")

	# Camp notes page 2: evening note still locked.
	main._go_codex(1)
	await _frames(3)
	await _shot("10_notes_p2.png")

	# Note file: THE HIGH RIDGE.
	main._go_detail(4)
	await _frames(3)
	await _shot("11_note_ridge.png")

	# Manual.
	main._go_manual("title")
	await _frames(3)
	await _shot("12_manual.png")

	# Daily camp for 30 Dec 2026, partly pitched.
	main._go_title()
	main._start_daily()
	await _frames(2)
	_apply_mid(-1, 3)
	main.tap_pulse_t = 0.0
	await _frames(3)
	await _shot("13_daily.png")

	# Settings.
	main.progress["settings"]["sound"] = true
	main._go_settings()
	await _frames(3)
	await _shot("14_settings.png")

	# Clean demo save.
	_reset_progress(true)
	main._write_save()
	await _frames(1)
	print("CAPTURE DONE ", tag, " pointer_ok=", pointer_ok)
	quit(0 if pointer_ok else 2)
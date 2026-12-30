extends SceneTree
## Headless full-flow UI smoke test for Compile Errors: The Night Camp.
## Run: godot --headless --path . --quit-after 4000 --script tests/smoke_ui.gd

const E = preload("res://scripts/engine.gd")

var main: Control
var fails := 0
var checks := 0


func _ck(cond: bool, msg: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL ", msg)


func _frames(n: int = 2) -> void:
	for i in range(n):
		await process_frame


func _initialize() -> void:
	_run.call_deferred()


func _reset(sound: bool = false) -> void:
	main.progress = {"solved": {}, "ratings": {}, "daily": {}, "seen": {},
		"settings": {"sound": sound}, "current": 0}
	main._normalize_progress()


func _center_of(idx: int) -> Vector2:
	for h in main.cell_hits:
		if int(h["idx"]) == idx:
			return (h["rect"] as Rect2).get_center()
	return Vector2(-1, -1)


func _tap_cell(idx: int) -> void:
	var c := _center_of(idx)
	_ck(c.x >= 0.0, "cell %d has hit rect" % idx)
	main._pointer_down(c)


func _first_editable(lv: Dictionary) -> int:
	for i in range(int(lv.get("size", 4)) * int(lv.get("size", 4))):
		if not E.is_given(lv, i):
			return i
	return -1


func _solve_by_pointer(with_frames: bool = false) -> void:
	var lv: Dictionary = main.level
	var n: int = int(lv.get("size", 4))
	var sol: Array = E.solution_grid(lv)
	for i in range(n * n):
		if main.solved:
			break
		if E.is_given(lv, i):
			continue
		var cur: int = int(main.board_values[i])
		var target: int = int(sol[i])
		var guard := 0
		while not main.solved and int(main.board_values[i]) != target and guard < 5:
			_tap_cell(i)
			guard += 1
			if with_frames:
				await _frames(1)


func _run() -> void:
	var scene: PackedScene = load("res://scenes/Main.tscn")
	main = scene.instantiate()
	get_root().add_child(main)
	await _frames(3)

	main.today_override = "2026-12-30"
	_reset(false)
	_ck(main.screen == "title", "boot to title")
	_ck(main.font_display != null and main.font_bold != null and main.font_body != null and main.font_mono != null, "fonts loaded")
	_ck(main.levels.size() == 90 and main.daily.size() == 366 and main.daily_by_key.size() == 366, "data loaded")
	_ck(main.lenses.size() == 8 and main.chapters.size() == 6 and main.lens_by_id.size() == 8, "notes and chapters loaded")
	_ck(main.buttons.has("begin") and main.buttons.has("daily") and main.buttons.has("codex") and main.buttons.has("manual") and main.buttons.has("settings"), "title buttons registered")

	# Title -> manual -> back.
	main._pointer_down((main.buttons["manual"] as Rect2).get_center())
	await _frames(2)
	_ck(main.screen == "manual" and main.buttons.has("manual_back") and main.buttons.has("manual_start"), "manual opens with back and start")
	main._on_button("manual_back")
	await _frames(1)
	_ck(main.screen == "title", "manual back returns title")

	# Begin starts level 1 fresh (4x4 with givens).
	main._on_button("begin")
	await _frames(3)
	_ck(main.screen == "game" and not main.is_daily and main.level_index == 0, "begin starts flight 1")
	_ck(not main.solved and not main.failed and main.turns_used == 0 and main.history.is_empty(), "initial flight fresh")
	_ck(main.board_values.size() == int(main.level.get("size", 4)) * int(main.level.get("size", 4)), "board initialized")
	_ck(main.cell_hits.size() == 16, "4x4 flight exposes 16 cell hit zones")
	_ck(main.buttons.has("undo") and main.buttons.has("restart") and main.buttons.has("manual_game"), "game controls registered")

	# Given taps are free no-ops; empty taps cycle and consume turns.
	var lv0: Dictionary = main.level
	var given_idx := -1
	for i in range(16):
		if E.is_given(lv0, i):
			given_idx = i
			break
	_ck(given_idx >= 0, "flight 1 has a given")
	_tap_cell(given_idx)
	_ck(main.turns_used == 0 and main.message == "A PINE IS FIXED TO ITS SPOT.", "given tap is a no-op")
	var edit0 := _first_editable(lv0)
	_tap_cell(edit0)
	_ck(main.turns_used == 1 and int(main.board_values[edit0]) == E.TENT and main.history.size() == 1, "empty tap pitches a tent")
	main._on_button("undo")
	_ck(main.turns_used == 0 and int(main.board_values[edit0]) == 0 and main.history.is_empty(), "undo restores opening ground")
	# A second tap turns the tent into a fern marker, a third returns it to open grass.
	main._tap_at(edit0)
	main._tap_at(edit0)
	_ck(main.turns_used == 2 and int(main.board_values[edit0]) == E.MARK, "second tap marks a fern")
	main._on_button("restart")
	_ck(main.turns_used == 0 and int(main.board_values[edit0]) == 0, "restart clears the fern marker")

	# Solve flight 1 through real pointer hit zones.
	var par0: int = int(lv0.get("par", 1))
	await _solve_by_pointer(true)
	_ck(main.solved, "flight 1 solved via pointer cells")
	_ck(main.turns_used == par0, "flight 1 uses par turns")
	_ck(main.run_rating == E.RATING_CLEAN and main.stored_rating == E.RATING_CLEAN, "clean peal recorded")
	_ck(bool(main.progress["solved"].get("0", false)), "flight 1 saved solved")
	_ck(str(main.progress["ratings"].get("0", "")) == E.RATING_CLEAN, "flight 1 rating saved")
	_ck(bool(main.progress["seen"].get("first", false)), "flight 1 unlocks first note")
	_ck(main.buttons.has("next") and main.buttons.has("replay") and main.buttons.has("pass_done"), "solved overlay controls registered")
	var saved = JSON.parse_string(FileAccess.get_file_as_string(main.SAVE_PATH))
	_ck(typeof(saved) == TYPE_DICTIONARY and saved["solved"].has("0"), "save file contains flight 1")
	# Input locks after solve.
	var locked_turns: int = main.turns_used
	var locked_sig: String = str(main.board_values)
	main._tap_at(edit0)
	main._on_button("undo")
	_ck(str(main.board_values) == locked_sig and main.turns_used == locked_turns, "solved flight ignores taps and undo")
	main._on_button("next")
	await _frames(3)
	_ck(main.level_index == 1 and not main.solved and main.turns_used == 0, "next advances to flight 2")

	# Reopen solved flight 1 shows solution and rating.
	main._start_level(0)
	await _frames(2)
	_ck(main.solved and main.stored_rating == E.RATING_CLEAN and main.turns_used == par0, "reopened solved flight shows solution")
	_ck(main.board_values == E.solution_grid(main.level), "reopened board equals stored solution")
	main._on_button("replay")
	await _frames(1)
	_ck(not main.solved and main.turns_used == 0 and main.history.is_empty(), "replay restarts a solved flight")

	# Wrong turn then undo and restart restore the opening board.
	main._start_level(2, true)
	await _frames(2)
	lv0 = main.level
	var open_sig := str(E.initial_grid(lv0))
	main._tap_at(_first_editable(lv0))
	_ck(main.turns_used == 1 and main.history.size() == 1, "window tap consumes a turn")
	main._on_button("undo")
	_ck(main.turns_used == 0 and main.history.is_empty() and str(main.board_values) == open_sig, "undo restores opening board")
	main._tap_at(_first_editable(lv0))
	main._on_button("restart")
	_ck(main.turns_used == 0 and str(main.board_values) == open_sig, "restart returns fresh flight")

	# Budget exhaustion fails the board; undo and restart recover.
	main._start_level(0, true)
	await _frames(2)
	var burn_lv: Dictionary = main.level
	var budget: int = int(burn_lv.get("budget", 35))
	var burn_idx := _first_editable(burn_lv)
	for k in range(budget):
		if not main.solved and not main.failed:
			main._tap_at(burn_idx)
	_ck(main.failed and not main.solved and main.turns_used == budget, "budget exhaustion fails the flight")
	main._tap_at(burn_idx)
	_ck(main.turns_used == budget, "failed flight ignores taps")
	main._on_button("undo")
	_ck(not main.failed and main.turns_used == budget - 1, "undo recovers from spent peal")
	main._on_button("restart")
	_ck(not main.failed and main.turns_used == 0 and str(main.board_values) == str(E.initial_grid(burn_lv)), "restart recovers fresh board")

	# Daily peal for 30 Dec 2026.
	_reset(false)
	main._on_button("daily")
	await _frames(3)
	_ck(main.screen == "game" and main.is_daily and str(main.level.get("key", "")) == "12-30", "daily starts 12-30 board")
	await _solve_by_pointer(true)
	_ck(main.solved and str(main.progress["daily"].get("2026-12-30", "")) == main.run_rating, "daily solved and stamped")
	main._on_button("next")
	await _frames(2)
	_ck(main.screen == "title", "daily next returns title")
	main._on_button("daily")
	await _frames(2)
	_ck(main.screen == "game" and main.is_daily and main.solved, "completed daily reopens solved")
	main._on_button("to_title")
	await _frames(1)

	# Solve one flight per chapter to unlock six notes and sweep all three board sizes.
	for ch in range(6):
		var idx := ch * 15
		main._start_level(idx, true)
		await _frames(2)
		_ck(main.cell_hits.size() == int(main.level.get("size", 4)) * int(main.level.get("size", 4)), "chapter %d hit zones match board" % ch)
		await _solve_by_pointer(false)
		_ck(main.solved and main.run_rating == E.RATING_CLEAN, "chapter %d opener solved clean" % ch)
	var seen_n := 0
	for l in main.lenses:
		if bool(main.progress["seen"].get(str((l as Dictionary).get("id", "")), false)):
			seen_n += 1
	_ck(seen_n == 6, "six chapter openers unlock six distinct notes")

	# Ledger navigation and continue.
	main._go_ledger(0)
	await _frames(2)
	_ck(main.screen == "ledger" and main.chapter_view == 0, "ledger opens")
	_ck(main.buttons.has("ch_prev") and main.buttons.has("ch_next") and main.buttons.has("lvl:0"), "ledger controls registered")
	main._on_button("ch_next")
	_ck(main.chapter_view == 1, "ledger next chapter")
	main._on_button("continue")
	await _frames(2)
	_ck(main.screen == "game" and main.level_index == 16, "continue skips solved chapter opener")

	# Notes pages, locked and unlocked detail.
	main._go_codex(0)
	await _frames(2)
	_ck(main.screen == "codex" and main.buttons.has("lens:0") and not main.buttons.has("lens:4"), "notes page 1 shows unlocked page-1 notes")
	main._on_button("codex_next")
	await _frames(1)
	_ck(main.codex_page == 1 and main.buttons.has("lens:4") and main.buttons.has("lens:7") and not main.buttons.has("lens:5") and not main.buttons.has("lens:6"), "notes page 2 shows unlocked ridge and crown notes but hides locked return and evening")
	main._on_button("lens:4")
	await _frames(1)
	_ck(main.screen == "detail" and main.codex_detail == 4, "unlocked ridge note opens detail")
	main._on_button("detail_back2")
	await _frames(1)
	_ck(main.screen == "codex", "detail back returns notes")
	main._on_button("codex_prev")
	await _frames(1)
	main._on_button("lens:0")
	await _frames(1)
	_ck(main.screen == "detail" and main.codex_detail == 0, "note 1 detail opens")
	main._on_button("detail_back")
	await _frames(1)
	main._on_button("to_title")
	await _frames(1)
	_ck(main.screen == "title", "notes return title")

	# Settings: sound toggle persisted; erase arms then clears.
	main._on_button("settings")
	await _frames(2)
	_ck(main.screen == "settings", "settings opens")
	var before_sound: bool = main._sound_on()
	main._on_button("sound")
	_ck(main._sound_on() != before_sound, "sound toggles")
	var raw_after_sound = JSON.parse_string(FileAccess.get_file_as_string(main.SAVE_PATH))
	_ck(typeof(raw_after_sound) == TYPE_DICTIONARY and bool(raw_after_sound["settings"]["sound"]) == main._sound_on(), "sound setting persisted")
	main._on_button("erase")
	_ck(main.reset_armed_t > 0.0 and main.progress["solved"].size() > 0, "first erase arms without clearing")
	main._on_button("erase")
	await _frames(2)
	_ck(main.screen == "title" and main.progress["solved"].is_empty() and main.progress["seen"].is_empty(), "second erase clears progress and returns title")

	# Full 90-flight UI sweep through pointer taps.
	_reset(false)
	for i in range(main.levels.size()):
		main._start_level(i, true)
		await _frames(1)
		await _solve_by_pointer(false)
		if not (main.solved and main.run_rating == E.RATING_CLEAN):
			_ck(false, "flight %d sweep failed (solved=%s rating=%s)" % [i, str(main.solved), main.run_rating])
	_ck(E.count_solved(main.levels, main.progress["solved"]) == 90, "all 90 flights solved in UI sweep")
	_ck(main.progress["seen"].size() == 8, "UI sweep unlocks all 8 notes")

	print("SMOKE %s %d checks, %d fails" % ["PASS" if fails == 0 else "FAIL", checks, fails])
	quit(0 if fails == 0 else 1)
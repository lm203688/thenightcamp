extends Control
## Compile Errors: The Night Camp - a calm pine-and-tent grid puzzle.
## Screens: title, manual, ledger, game (campaign or daily), codex, detail, settings.
## All artwork is drawn in code; all audio is synthesized at runtime.

const E = preload("res://scripts/engine.gd")
const LEVELS_PATH := "res://data/levels.json"
const SAVE_PATH := "user://the_night_camp_save.json"

const BG := Color("0b1418")
const BG2 := Color("101d20")
const PANEL := Color("15262a")
const PANEL_HI := Color("1d3436")
const LINE := Color("2f5150")
const CREAM := Color("f3ead2")
const IVORY := Color("e8ddc2")
const IVORY_EDGE := Color("b09a7a")
const GOLD := Color("f3c56e")
const GOLD_HI := Color("ffe3a6")
const BRASS := Color("c9954e")
const BRASS_DK := Color("7a5930")
const BEAM := Color("ffd884")
const TEAL := Color("4f9a92")
const TEAL_DK := Color("1f4a4c")
const MINT := Color("9ad8c2")
const WALL := Color("243a36")
const WALL_HI := Color("355650")
const LAMP_OFF := Color("55756d")
const LAMP_LIT := Color("ffd96b")
const TEXT := Color("f3ead2")
const MUTED := Color("9fb5ae")
const DIM := Color("6c827e")
const RED := Color("b54a3f")
const RED_HI := Color("f08a74")

var data: Dictionary = {}
var lenses: Array = []
var lens_by_id: Dictionary = {}
var chapters: Array = []
var levels: Array = []
var daily: Array = []
var daily_by_key: Dictionary = {}

var font_display: Font
var font_bold: Font
var font_body: Font
var font_mono: Font

var screen := "title"
var level_index := 0
var level: Dictionary = {}
var chapter_view := 0
var is_daily := false
var daily_date := ""
var board_values: Array = []
var turns_used := 0
var history: Array = []
var solved := false
var failed := false
var run_rating := ""
var stored_rating := ""
var message := ""
var message_kind := "hint"
var codex_page := 0
var codex_detail := -1
var manual_from := "title"

var progress: Dictionary = {}
var today_override := ""
var buttons: Dictionary = {}
var cell_hits: Array = []
var tap_pulse_t := 0.0
var tap_pulse_idx := -1
var solved_pulse_t := 0.0
var reset_armed_t := 0.0
var clock_t := 0.0

var audio_player: AudioStreamPlayer
var streams: Dictionary = {}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_load_fonts()
	_load_levels()
	_load_save()
	_setup_audio()
	resized.connect(queue_redraw)
	set_process(true)
	_go_title()


func _load_fonts() -> void:
	font_display = ThemeDB.fallback_font
	font_bold = ThemeDB.fallback_font
	font_body = ThemeDB.fallback_font
	font_mono = ThemeDB.fallback_font
	var a = load("res://assets/fonts/Lato-Black.ttf")
	if a is Font:
		font_display = a
	var b = load("res://assets/fonts/Lato-Bold.ttf")
	if b is Font:
		font_bold = b
	var c = load("res://assets/fonts/Lato-Regular.ttf")
	if c is Font:
		font_body = c
	var d = load("res://assets/fonts/ShareTechMono-Regular.ttf")
	if d is Font:
		font_mono = d


func _load_levels() -> void:
	var f := FileAccess.open(LEVELS_PATH, FileAccess.READ)
	if f == null:
		push_error("levels.json missing")
		return
	var parsed = JSON.parse_string(f.get_as_text())
	if typeof(parsed) == TYPE_DICTIONARY:
		data = parsed
		lenses = data.get("lenses", [])
		chapters = data.get("chapters", [])
		levels = data.get("levels", [])
		daily = data.get("daily", [])
		for l in lenses:
			lens_by_id[str((l as Dictionary).get("id", ""))] = l
		for d in daily:
			daily_by_key[str((d as Dictionary).get("key", ""))] = d


func _normalize_progress() -> void:
	if typeof(progress) != TYPE_DICTIONARY:
		progress = {}
	for k in ["solved", "ratings", "daily", "seen"]:
		if typeof(progress.get(k)) != TYPE_DICTIONARY:
			progress[k] = {}
	var st = progress.get("settings")
	if typeof(st) != TYPE_DICTIONARY:
		st = {}
		progress["settings"] = st
	if typeof(st.get("sound")) != TYPE_BOOL:
		st["sound"] = true
	if typeof(progress.get("current")) != TYPE_FLOAT and typeof(progress.get("current")) != TYPE_INT:
		progress["current"] = 0


func _load_save() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
		var parsed = JSON.parse_string(f.get_as_text())
		if typeof(parsed) == TYPE_DICTIONARY:
			progress = parsed
	_normalize_progress()


func _write_save() -> void:
	_normalize_progress()
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(progress))


func _sound_on() -> bool:
	var st: Dictionary = progress.get("settings", {})
	return bool(st.get("sound", true))


func _setup_audio() -> void:
	audio_player = AudioStreamPlayer.new()
	audio_player.name = "Tones"
	add_child(audio_player)
	streams["click"] = _make_wav([360.0, 480.0], 0.03, 0.18, "soft")
	streams["turn"] = _make_wav([440.0, 587.33], 0.05, 0.22, "soft")
	streams["success"] = _make_wav([392.0, 523.25, 659.25, 783.99, 1046.5], 0.085, 0.25, "glass")
	streams["alarm"] = _make_wav([180.0, 130.0], 0.12, 0.26, "soft")


func _make_wav(freqs: Array, step: float, vol: float, timbre: String = "soft") -> AudioStreamWAV:
	var rate := 22050
	var total := int(float(freqs.size()) * step * rate)
	var bytes := PackedByteArray()
	bytes.resize(total * 2)
	for i in range(total):
		var t := float(i) / float(rate)
		var idx: int = min(int(t / step), freqs.size() - 1)
		var f := float(freqs[idx])
		var local := fmod(t, step) / step
		var env := (1.0 - local) * 0.8 + 0.06
		var s := sin(TAU * f * t)
		if timbre == "glass":
			s = s * 0.72 + sin(TAU * f * 2.0 * t) * 0.18 + sin(TAU * f * 3.0 * t) * 0.08
		else:
			s = s * 0.85 + sin(TAU * f * 2.0 * t) * 0.1
		var v := int(clamp(s * vol * env, -1.0, 1.0) * 32767.0)
		bytes.encode_s16(i * 2, v)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.stereo = false
	wav.data = bytes
	return wav


func _play(kind: String) -> void:
	if not _sound_on() or audio_player == null:
		return
	var s = streams.get(kind)
	if s is AudioStreamWAV:
		audio_player.stream = s
		audio_player.play()


func _today() -> String:
	if today_override != "":
		return today_override
	var d := Time.get_date_dict_from_system()
	return "%04d-%02d-%02d" % [int(d["year"]), int(d["month"]), int(d["day"])]


func _today_md() -> String:
	var t := _today()
	if t.length() >= 5:
		return t.substr(t.length() - 5)
	return "12-30"


func _today_pretty() -> String:
	var t := _today()
	if t.length() < 10:
		return t
	var months := ["JAN", "FEB", "MAR", "APR", "MAY", "JUN", "JUL", "AUG", "SEP", "OCT", "NOV", "DEC"]
	var mi: int = int(t.substr(5, 2)) - 1
	if mi < 0 or mi > 11:
		mi = 0
	return "%s %s" % [t.substr(8, 2), months[mi]]


func _process(delta: float) -> void:
	clock_t += delta
	tap_pulse_t = maxf(0.0, tap_pulse_t - delta)
	solved_pulse_t = maxf(0.0, solved_pulse_t - delta)
	if reset_armed_t > 0.0:
		reset_armed_t = maxf(0.0, reset_armed_t - delta)
	queue_redraw()


# ------------------------------------------------------------------ navigation
func _go_title() -> void:
	screen = "title"
	level = {}
	is_daily = false
	reset_armed_t = 0.0
	message = ""
	queue_redraw()


func _go_manual(from_screen: String = "title") -> void:
	manual_from = from_screen
	screen = "manual"
	queue_redraw()


func _go_ledger(chapter: int = -1) -> void:
	screen = "ledger"
	is_daily = false
	if chapter >= 0:
		chapter_view = clampi(chapter, 0, chapters.size() - 1)
	elif not level.is_empty() and level.has("chapter"):
		chapter_view = clampi(int(level.get("chapter", 0)), 0, chapters.size() - 1)
	else:
		var first_i: int = E.first_unsolved(levels, progress["solved"])
		if first_i >= 0 and first_i < levels.size():
			chapter_view = clampi(int((levels[first_i] as Dictionary).get("chapter", 0)), 0, chapters.size() - 1)
		chapter_view = clampi(chapter_view, 0, chapters.size() - 1)
	queue_redraw()


func _go_codex(page: int = 0) -> void:
	screen = "codex"
	codex_detail = -1
	codex_page = clampi(page, 0, 1)
	queue_redraw()


func _go_detail(idx: int) -> void:
	if idx < 0 or idx >= lenses.size():
		return
	codex_detail = idx
	screen = "detail"
	_play("click")
	queue_redraw()


func _go_settings() -> void:
	screen = "settings"
	reset_armed_t = 0.0
	queue_redraw()


func _lens_for(lv: Dictionary) -> Dictionary:
	var lid := str(lv.get("lens", "first"))
	var l = lens_by_id.get(lid)
	if l is Dictionary:
		return l
	return lenses[0]


func _set_fresh() -> void:
	board_values = E.initial_grid(level)
	turns_used = 0
	history = []
	solved = false
	failed = false
	run_rating = ""
	message = ""
	message_kind = "hint"
	tap_pulse_t = 0.0
	tap_pulse_idx = -1
	solved_pulse_t = 0.0


func _load_solved_view() -> void:
	board_values = E.solution_grid(level)
	history = []
	var par: int = int(level.get("par", 1))
	if stored_rating == E.RATING_CLEAN:
		turns_used = par
	elif stored_rating == E.RATING_STEADY:
		turns_used = par + 2
	elif stored_rating == E.RATING_LATE:
		turns_used = par + 5
	else:
		turns_used = par
	solved = true
	failed = false
	run_rating = stored_rating
	message = ""
	message_kind = "hint"
	tap_pulse_t = 0.0
	tap_pulse_idx = -1
	solved_pulse_t = 0.8


func _start_level(idx: int, fresh: bool = false) -> void:
	if idx < 0 or idx >= levels.size():
		return
	level_index = idx
	level = levels[idx]
	is_daily = false
	stored_rating = str(progress["ratings"].get(str(int(level.get("id", idx))), ""))
	var already: bool = bool(progress["solved"].get(str(int(level.get("id", idx))), false))
	if already and not fresh:
		_load_solved_view()
	else:
		_set_fresh()
	screen = "game"
	chapter_view = clampi(int(level.get("chapter", 0)), 0, chapters.size() - 1)
	progress["current"] = idx
	_write_save()
	_play("click")
	queue_redraw()


func _start_daily() -> void:
	daily_date = _today()
	var key := _today_md()
	var lv = daily_by_key.get(key)
	if lv == null and daily.size() > 0:
		lv = daily[0]
	if lv == null:
		return
	level = lv
	is_daily = true
	var done := str(progress["daily"].get(daily_date, ""))
	stored_rating = done
	if done == E.RATING_CLEAN or done == E.RATING_STEADY or done == E.RATING_LATE:
		_load_solved_view()
	else:
		_set_fresh()
	run_rating = stored_rating
	screen = "game"
	_play("click")
	queue_redraw()


# ------------------------------------------------------------------ gameplay
func _lens() -> Dictionary:
	return _lens_for(level)


func _tap_at(idx: int) -> void:
	if level.is_empty() or solved or failed:
		return
	if E.is_given(level, idx):
		message = "A PINE IS FIXED TO ITS SPOT."
		message_kind = "hint"
		_play("alarm")
		queue_redraw()
		return
	history.append({"grid": board_values.duplicate(), "turns": turns_used})
	var old: int = int(board_values[idx])
	if old == E.OPEN:
		board_values[idx] = E.TENT
	elif old == E.TENT:
		board_values[idx] = E.MARK
	else:
		board_values[idx] = E.OPEN
	turns_used += 1
	tap_pulse_t = 0.36
	tap_pulse_idx = idx
	if E.is_solved(level, board_values):
		_on_solved()
		return
	var par: int = int(level.get("par", 1))
	var budget: int = int(level.get("budget", par + 8))
	if turns_used >= budget:
		failed = true
		message = "PITCH SPENT. NO TURNS LEFT."
		message_kind = "warn"
		_play("alarm")
	else:
		message = "TURN %d: %d TENTS ON %d PINES." % [turns_used, E.tent_count(board_values), par]
		message_kind = "info"
		_play("turn")
	queue_redraw()


func _on_solved() -> void:
	solved = true
	failed = false
	var par: int = int(level.get("par", 1))
	var r: String = E.rating_for(turns_used, par)
	run_rating = r
	var lid := str(level.get("lens", "first"))
	progress["seen"][lid] = true
	if is_daily:
		var old_d := str(progress["daily"].get(daily_date, ""))
		if E.rating_rank(r) >= E.rating_rank(old_d):
			progress["daily"][daily_date] = r
			stored_rating = r
		else:
			stored_rating = old_d
	else:
		var key := str(level_index)
		progress["solved"][key] = true
		var old := str(progress["ratings"].get(key, ""))
		if E.rating_rank(r) >= E.rating_rank(old):
			progress["ratings"][key] = r
			stored_rating = r
		else:
			stored_rating = old
	_write_save()
	solved_pulse_t = 0.9
	_play("success")


func _undo() -> void:
	if level.is_empty() or solved:
		return
	if history.is_empty():
		message = "NOTHING TO UNDO."
		message_kind = "hint"
		_play("alarm")
		queue_redraw()
		return
	var snap: Dictionary = history.pop_back()
	board_values = snap["grid"]
	turns_used = int(snap["turns"])
	failed = false
	run_rating = ""
	message = "LAST TAP LIFTED."
	message_kind = "hint"
	tap_pulse_t = 0.0
	tap_pulse_idx = -1
	_play("click")
	queue_redraw()


func _restart() -> void:
	if level.is_empty():
		return
	_set_fresh()
	message = "FRESH CAMP."
	message_kind = "hint"
	_play("click")
	queue_redraw()


func _on_button(id: String) -> void:
	if id == "begin":
		_start_level(E.first_unsolved(levels, progress["solved"]))
	elif id == "continue":
		_start_level(E.first_unsolved_in_chapter(levels, progress["solved"], chapter_view))
	elif id == "manual":
		_go_manual("title")
	elif id == "manual_ledger":
		_go_manual("ledger")
	elif id == "manual_game":
		_go_manual("game")
	elif id == "manual_back":
		if manual_from == "ledger":
			_go_ledger()
		elif manual_from == "game":
			screen = "game"
			queue_redraw()
		else:
			_go_title()
	elif id == "manual_start":
		_start_level(E.first_unsolved(levels, progress["solved"]))
	elif id == "title" or id == "to_title":
		_go_title()
	elif id == "ledger" or id == "to_ledger":
		_go_ledger()
	elif id == "daily":
		_start_daily()
	elif id == "codex":
		_go_codex(0)
	elif id == "settings":
		_go_settings()
	elif id == "ch_prev":
		chapter_view = clampi(chapter_view - 1, 0, chapters.size() - 1)
		_play("click")
	elif id == "ch_next":
		chapter_view = clampi(chapter_view + 1, 0, chapters.size() - 1)
		_play("click")
	elif id.begins_with("lvl:"):
		_start_level(int(id.substr(4)))
	elif id == "undo":
		_undo()
	elif id == "restart":
		_restart()
	elif id == "replay":
		_restart()
	elif id == "next":
		if is_daily:
			_go_title()
		elif level_index + 1 < levels.size():
			_start_level(level_index + 1)
		else:
			_go_ledger()
	elif id == "codex_prev":
		codex_page = clampi(codex_page - 1, 0, 1)
		_play("click")
	elif id == "codex_next":
		codex_page = clampi(codex_page + 1, 0, 1)
		_play("click")
	elif id.begins_with("lens:"):
		var si := int(id.substr(5))
		if si >= 0 and si < lenses.size():
			var lid := str((lenses[si] as Dictionary).get("id", ""))
			if bool(progress["seen"].get(lid, false)):
				_go_detail(si)
	elif id == "detail_back" or id == "detail_back2":
		_go_codex(codex_page)
	elif id == "back_settings":
		_go_title()
	elif id == "pass_done":
		if is_daily:
			_go_title()
		else:
			_go_ledger()
	elif id == "sound":
		progress["settings"]["sound"] = not _sound_on()
		_write_save()
		if _sound_on():
			_play("click")
	elif id == "erase":
		if reset_armed_t > 0.0:
			progress = {"solved": {}, "ratings": {}, "daily": {}, "seen": {},
				"settings": {"sound": true}, "current": 0}
			_write_save()
			reset_armed_t = 0.0
			_go_title()
		else:
			reset_armed_t = 3.0
			_play("alarm")
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_pointer_down(event.position)
		accept_event()
	elif event is InputEventScreenTouch and event.pressed:
		_pointer_down(event.position)
		accept_event()


func _pointer_down(pos: Vector2) -> void:
	for id in buttons.keys():
		var r: Rect2 = buttons[id]
		if r.has_point(pos):
			_on_button(str(id))
			return
	if screen == "game" and not level.is_empty() and not solved and not failed:
		for hit in cell_hits:
			var cr: Rect2 = hit["rect"]
			if cr.has_point(pos):
				_tap_at(int(hit["idx"]))
				return


# ------------------------------------------------------------------ drawing helpers
func _panel(rect: Rect2, fill: Color = PANEL, border: Color = LINE, border_w: float = 1.0) -> void:
	draw_rect(rect, fill, true)
	if border_w > 0.0:
		draw_rect(rect, border, false, border_w)


func _button(id: String, rect: Rect2, label: String, style: String = "secondary", fsize: int = 11, mono: bool = true) -> void:
	buttons[id] = rect
	var f: Font = font_mono if mono else font_bold
	var fill := PANEL_HI
	var border := LINE
	var fg := CREAM
	if style == "primary":
		fill = GOLD
		border = GOLD_HI
		fg = Color("1a1408")
	elif style == "copper":
		fill = Color("8a5a33")
		border = BRASS
		fg = CREAM
	elif style == "ghost":
		fill = Color(PANEL, 0.55)
		border = Color(LINE, 0.7)
		fg = MUTED
	elif style == "danger":
		fill = RED
		border = RED_HI
		fg = CREAM
	elif style == "small":
		fill = PANEL_HI
		border = LINE
		fg = MINT
	draw_rect(Rect2(rect.position.x + 1.5, rect.position.y + 2.0, rect.size.x, rect.size.y), Color(0, 0, 0, 0.30), true)
	draw_rect(rect, fill, true)
	if style != "primary" and style != "danger":
		draw_rect(Rect2(rect.position.x, rect.position.y, rect.size.x, 1.0), Color(border, 0.9), true)
		draw_rect(Rect2(rect.position.x, rect.position.y + rect.size.y - 1.0, rect.size.x, 1.0), Color(border, 0.55), true)
	draw_rect(rect, border, false, 1.0)
	if rect.size.x >= 120.0 and style != "ghost":
		draw_circle(Vector2(rect.position.x + 8.0, rect.position.y + rect.size.y * 0.5), 1.6, Color(border, 0.9))
		draw_circle(Vector2(rect.position.x + rect.size.x - 8.0, rect.position.y + rect.size.y * 0.5), 1.6, Color(border, 0.9))
	var baseline := rect.position.y + rect.size.y * 0.5 + float(fsize) * 0.34
	draw_string(f, Vector2(rect.position.x, baseline), label, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, fsize, fg)


func _draw_bg(w: float, h: float) -> void:
	draw_rect(Rect2(0, 0, w, h), BG, true)
	draw_circle(Vector2(w * 0.86, h * 0.08), minf(w, h) * 0.62, Color(TEAL, 0.055))
	draw_circle(Vector2(w * 0.10, h * 0.90), minf(w, h) * 0.55, Color(BRASS, 0.050))
	# Blueprint grid lines.
	var cols := 12
	for i in range(cols + 1):
		var xx := w * float(i) / float(cols)
		draw_line(Vector2(xx, 0), Vector2(xx, h), Color(TEAL, 0.028 if i % 2 == 0 else 0.016), 1.0)
	var rows := 20
	for i in range(rows + 1):
		var yy := h * float(i) / float(rows)
		draw_line(Vector2(0, yy), Vector2(w, yy), Color(TEAL, 0.026 if i % 2 == 0 else 0.014), 1.0)
	# A faint diagonal shaft of warm light from the upper right.
	draw_line(Vector2(w * 0.78, 0), Vector2(w * 0.30, h * 0.62), Color(BEAM, 0.022), 34.0, true)
	draw_line(Vector2(w * 0.92, 0), Vector2(w * 0.46, h * 0.58), Color(BEAM, 0.018), 18.0, true)
	draw_rect(Rect2(0, 0, w, 8), Color(0, 0, 0, 0.28), true)
	draw_rect(Rect2(0, h - 10, w, 10), Color(0, 0, 0, 0.32), true)


func _wrap_lines(text: String, font: Font, fsize: int, max_w: float) -> Array:
	var words := text.split(" ", false)
	var lines: Array = []
	var cur := ""
	for wd in words:
		var word := str(wd)
		var trial := word if cur == "" else cur + " " + word
		if font.get_string_size(trial, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x > max_w and cur != "":
			lines.append(cur)
			cur = word
		else:
			cur = trial
	if cur != "":
		lines.append(cur)
	if lines.is_empty():
		lines.append("")
	return lines


func _draw_wrapped(text: String, pos: Vector2, font: Font, fsize: int, color: Color, max_w: float, line_h: float) -> float:
	var lines: Array = _wrap_lines(text, font, fsize, max_w)
	for i in range(lines.size()):
		draw_string(font, Vector2(pos.x, pos.y + float(i) * line_h), str(lines[i]), HORIZONTAL_ALIGNMENT_LEFT, max_w, fsize, color)
	return float(lines.size()) * line_h


func _draw_header(w: float, title: String, sub: String = "", size: int = 22) -> void:
	draw_string(font_display, Vector2(0, 44.0), title, HORIZONTAL_ALIGNMENT_CENTER, w, size, GOLD)
	if sub != "":
		draw_string(font_mono, Vector2(0, 61.0), sub, HORIZONTAL_ALIGNMENT_CENTER, w, 8, MUTED)


func _draw_small_back(id: String, label: String, x: float, y: float) -> void:
	_button(id, Rect2(x, y, 78.0, 28.0), label, "small", 9, true)


func _draw_pine(cx: float, cy: float, s: float, ink: Color = Color("8fd3b6"), dim: bool = false) -> void:
	var alpha := 0.42 if dim else 1.0
	var leaf := Color(ink, alpha)
	draw_rect(Rect2(cx - s * 0.08, cy + s * 0.20, s * 0.16, s * 0.26), Color("8a6a4a", alpha), true)
	for k in range(3):
		var top_y: float = cy - s * 0.56 + float(k) * s * 0.25
		var half: float = s * (0.17 + float(k) * 0.125)
		var base_y: float = top_y + s * 0.35
		draw_colored_polygon(PackedVector2Array([Vector2(cx, top_y + 1.5), Vector2(cx - half + 1.0, base_y + 1.5), Vector2(cx + half + 1.0, base_y + 1.5)]), Color(0, 0, 0, 0.22 * alpha))
		draw_colored_polygon(PackedVector2Array([Vector2(cx, top_y), Vector2(cx - half, base_y), Vector2(cx + half, base_y)]), leaf)
		# A lighter left facet gives the pine a folded paper look.
		draw_colored_polygon(PackedVector2Array([Vector2(cx, top_y), Vector2(cx - half, base_y), Vector2(cx, base_y)]), Color("c7f0df", 0.18 * alpha))
	draw_circle(Vector2(cx, cy - s * 0.53), maxf(1.1, s * 0.045), Color("ffe6a0", alpha))


func _draw_tent(cx: float, cy: float, s: float, hot: bool = false) -> void:
	var body := Color("f0a34e") if not hot else Color("e06a52")
	var shade := Color("c3762c") if not hot else Color("a84435")
	var lit := Color("ffe9b0") if not hot else Color("ffd0c0")
	var dark := Color("3a2018")
	draw_circle(Vector2(cx, cy + s * 0.08), s * 0.58, Color(body, 0.12))
	var top := Vector2(cx, cy - s * 0.50)
	var left := Vector2(cx - s * 0.55, cy + s * 0.42)
	var right := Vector2(cx + s * 0.55, cy + s * 0.42)
	draw_colored_polygon(PackedVector2Array([top + Vector2(s * 0.06, s * 0.07), left + Vector2(s * 0.06, s * 0.07), right + Vector2(s * 0.06, s * 0.07)]), Color(0, 0, 0, 0.36))
	draw_colored_polygon(PackedVector2Array([top, left, right]), body)
	draw_colored_polygon(PackedVector2Array([top, Vector2(cx, right.y), right]), shade)
	draw_line(top, Vector2(cx, right.y), lit, maxf(1.2, s * 0.055), true)
	draw_colored_polygon(PackedVector2Array([Vector2(cx, cy - s * 0.12), Vector2(cx - s * 0.16, cy + s * 0.42), Vector2(cx + s * 0.16, cy + s * 0.42)]), dark)
	draw_line(Vector2(cx + s * 0.47, right.y - s * 0.05), Vector2(cx + s * 0.66, right.y - s * 0.02), lit, maxf(1.0, s * 0.045), true)
	draw_circle(right + Vector2(s * 0.07, 0.0), maxf(1.1, s * 0.05), lit)


func _draw_fern(cx: float, cy: float, s: float, col: Color = Color("8bb3a4")) -> void:
	var w := maxf(1.4, s * 0.095)
	draw_line(Vector2(cx - s * 0.24, cy - s * 0.24), Vector2(cx + s * 0.24, cy + s * 0.24), col, w, true)
	draw_line(Vector2(cx + s * 0.24, cy - s * 0.24), Vector2(cx - s * 0.24, cy + s * 0.24), col, w, true)
	draw_circle(Vector2(cx, cy), maxf(1.0, s * 0.05), Color(col, 0.75))


func _dead_lamp_at() -> void:
	pass


func _dead_emitter_at() -> void:
	pass


func _dead_beam_cells() -> void:
	pass


# ------------------------------------------------------------------ main draw
func _draw() -> void:
	buttons.clear()
	cell_hits.clear()
	var w := size.x
	var h := size.y
	if screen == "title":
		_draw_title(w, h)
	elif screen == "manual":
		_draw_manual(w, h)
	elif screen == "ledger":
		_draw_ledger(w, h)
	elif screen == "game":
		_draw_game(w, h)
	elif screen == "codex":
		_draw_codex(w, h)
	elif screen == "detail":
		_draw_detail(w, h)
	elif screen == "settings":
		_draw_settings(w, h)


# ------------------------------------------------------------------ title
func _draw_tower_illustration(cx: float, cy: float, radius: float) -> void:
	draw_circle(Vector2(cx + 3.0, cy + 5.0), radius + 7.0, Color(0, 0, 0, 0.40))
	draw_circle(Vector2(cx, cy), radius + 6.0, BRASS_DK)
	draw_circle(Vector2(cx, cy), radius + 2.0, BRASS)
	draw_arc(Vector2(cx, cy), radius + 4.5, 0.0, TAU, 48, GOLD_HI, 1.2, true)
	draw_circle(Vector2(cx, cy), radius - 3.0, Color("0d2028"))
	draw_circle(Vector2(cx - radius * 0.18, cy - radius * 0.20), radius * 0.92, Color("13303a"))
	# Stars inside the night medallion.
	var stars := [[-0.52, -0.46, 1.6], [-0.24, -0.66, 1.2], [0.05, -0.52, 1.8], [0.48, -0.08, 1.3], [-0.64, -0.08, 1.2], [0.08, -0.22, 1.1], [0.28, -0.62, 1.3]]
	for st in stars:
		var sp := Vector2(cx + radius * float(st[0]), cy + radius * float(st[1]))
		draw_circle(sp, float(st[2]), Color("ffe9a8", 0.86))
	# Crescent moon, carved with the sky colour.
	draw_circle(Vector2(cx + radius * 0.42, cy - radius * 0.40), radius * 0.22, GOLD_HI)
	draw_circle(Vector2(cx + radius * 0.50, cy - radius * 0.46), radius * 0.20, Color("13303a"))
	# Low hills.
	draw_colored_polygon(PackedVector2Array([Vector2(cx - radius * 0.86, cy + radius * 0.40), Vector2(cx - radius * 0.55, cy + radius * 0.18), Vector2(cx - radius * 0.18, cy + radius * 0.38), Vector2(cx + radius * 0.12, cy + radius * 0.24), Vector2(cx + radius * 0.50, cy + radius * 0.44), Vector2(cx + radius * 0.86, cy + radius * 0.34), Vector2(cx + radius * 0.86, cy + radius * 0.72), Vector2(cx - radius * 0.86, cy + radius * 0.72)]), Color("153b36"))
	draw_colored_polygon(PackedVector2Array([Vector2(cx - radius * 0.84, cy + radius * 0.56), Vector2(cx - radius * 0.42, cy + radius * 0.44), Vector2(cx, cy + radius * 0.57), Vector2(cx + radius * 0.42, cy + radius * 0.46), Vector2(cx + radius * 0.84, cy + radius * 0.58), Vector2(cx + radius * 0.84, cy + radius * 0.80), Vector2(cx - radius * 0.84, cy + radius * 0.80)]), Color("1d5044"))
	# Pines on the left slope and one bright tent on the right.
	_draw_pine(cx - radius * 0.48, cy + radius * 0.10, radius * 0.78, Color("6fc4a8"))
	_draw_pine(cx - radius * 0.20, cy + radius * 0.24, radius * 0.56, Color("8fd3b6"))
	_draw_tent(cx + radius * 0.24, cy + radius * 0.20, radius * 0.74)
	# Two fireflies over the meadow.
	for f in [Vector2(cx - radius * 0.04, cy + radius * 0.06), Vector2(cx + radius * 0.66, cy + radius * 0.18)]:
		draw_circle(f, radius * 0.10, Color("ffe08a", 0.14))
		draw_circle(f, radius * 0.035, Color("fff0b8", 0.95))
	for k in range(20):
		var ang := float(k) * TAU / 20.0
		draw_circle(Vector2(cx, cy) + Vector2(cos(ang), sin(ang)) * (radius + 3.0), 1.6, Color(GOLD_HI, 0.80 if k % 5 == 0 else 0.32))


func _draw_title(w: float, h: float) -> void:
	_draw_bg(w, h)
	var oy := maxf(0.0, (h - 640.0) * 0.22)
	draw_string(font_mono, Vector2(0, 30.0 + oy), "COMPILE ERRORS  /  VOLUME II", HORIZONTAL_ALIGNMENT_CENTER, w, 9, MINT)
	draw_string(font_display, Vector2(0, 80.0 + oy), "THE NIGHT CAMP", HORIZONTAL_ALIGNMENT_CENTER, w, 32, GOLD)
	draw_string(font_mono, Vector2(0, 102.0 + oy), "NINETY CAMPS. EVERY PINE PAIRED.", HORIZONTAL_ALIGNMENT_CENTER, w, 9, MUTED)
	draw_string(font_body, Vector2(24.0, 120.0 + oy), "Pitch one tent beside every pine.", HORIZONTAL_ALIGNMENT_CENTER, w - 48.0, 10, Color(CREAM, 0.84))
	draw_string(font_body, Vector2(24.0, 134.0 + oy), "Keep the tents apart and match every count.", HORIZONTAL_ALIGNMENT_CENTER, w - 48.0, 10, Color(CREAM, 0.84))
	_draw_tower_illustration(w * 0.5, 224.0 + oy, minf(82.0, w * 0.235))
	var solved_n: int = E.count_solved(levels, progress["solved"])
	var seen_n := 0
	for l in lenses:
		if bool(progress["seen"].get(str((l as Dictionary).get("id", "")), false)):
			seen_n += 1
	draw_string(font_mono, Vector2(0, 336.0 + oy), "CAMPS %d / 90    NOTES %d / 8" % [solved_n, seen_n], HORIZONTAL_ALIGNMENT_CENTER, w, 10, GOLD_HI)
	var bw := minf(w - 72.0, 280.0)
	var bx := (w - bw) * 0.5
	var begin_label := "BEGIN" if solved_n == 0 else "CONTINUE"
	_button("begin", Rect2(bx, 352.0 + oy, bw, 42.0), begin_label, "primary", 14, true)
	_button("daily", Rect2(bx, 402.0 + oy, bw, 34.0), "DAILY CAMP  /  " + _today_pretty(), "copper", 10, true)
	_button("codex", Rect2(bx, 442.0 + oy, bw, 32.0), "CAMP NOTES", "secondary", 10, true)
	_button("manual", Rect2(bx, 480.0 + oy, bw, 32.0), "HOW TO PLAY", "secondary", 10, true)
	_button("settings", Rect2(bx, 518.0 + oy, bw, 32.0), "SETTINGS", "secondary", 10, true)
	draw_string(font_mono, Vector2(0, h - 22.0), "OFFLINE  /  NO ADS  /  NO ACCOUNTS  /  NO IAP", HORIZONTAL_ALIGNMENT_CENTER, w, 8, DIM)


# ------------------------------------------------------------------ manual
func _draw_legend_chip(pos: Vector2, kind: String, label: String, fsize: int = 8) -> void:
	var sz := 16.0
	var r := Rect2(pos.x, pos.y - 13.0, sz, sz)
	if kind == "given" or kind == "tree":
		draw_rect(r, Color("153329"), true)
		draw_rect(r, LINE, false, 1.0)
		_draw_pine(r.get_center().x, r.get_center().y, sz * 0.92, Color("8fd3b6"))
	elif kind == "tent":
		draw_rect(r, WALL, true)
		draw_rect(r, LINE, false, 1.0)
		_draw_tent(r.get_center().x, r.get_center().y, sz * 0.88)
	elif kind == "mark":
		draw_rect(r, WALL, true)
		draw_rect(r, LINE, false, 1.0)
		_draw_fern(r.get_center().x, r.get_center().y, sz * 0.70)
	elif kind == "conflict":
		draw_rect(r, WALL, true)
		draw_rect(r, RED_HI, false, 1.6)
		_draw_tent(r.get_center().x, r.get_center().y, sz * 0.88, true)
	elif kind == "clue":
		draw_circle(r.get_center(), sz * 0.48, Color("102022"))
		draw_arc(r.get_center(), sz * 0.48, 0.0, TAU, 20, GOLD, 1.4, true)
		draw_string(font_mono, Vector2(r.position.x, r.position.y + 12.0), "2", HORIZONTAL_ALIGNMENT_CENTER, sz, 9, GOLD_HI)
	else:
		draw_rect(r, WALL, true)
		draw_rect(r, Color(LINE, 0.9), false, 1.0)
		draw_circle(r.get_center(), 1.4, Color("6f978a"))
	draw_string(font_mono, Vector2(pos.x + sz + 5.0, pos.y), label, HORIZONTAL_ALIGNMENT_LEFT, 120.0, fsize, MUTED)


func _draw_manual(w: float, h: float) -> void:
	_draw_bg(w, h)
	_draw_small_back("manual_back", "< BACK", 10.0, 12.0)
	draw_string(font_display, Vector2(88.0, 34.0), "HOW TO PLAY", HORIZONTAL_ALIGNMENT_LEFT, w - 98.0, 20, GOLD)
	draw_string(font_mono, Vector2(88.0, 50.0), "FIVE RULES IN ONE FOREST GRID", HORIZONTAL_ALIGNMENT_LEFT, w - 98.0, 8, MUTED)
	var card := Rect2(12.0, 66.0, w - 24.0, h - 146.0)
	_panel(card, Color(PANEL, 0.92), LINE, 1.0)
	draw_rect(Rect2(card.position.x + 1, card.position.y + 1, card.size.x - 2, 3), Color(TEAL, 0.42), true)
	var x0 := card.position.x + 14.0
	var y := card.position.y + 26.0
	var tw := card.size.x - 28.0
	draw_string(font_mono, Vector2(x0, y), "01", HORIZONTAL_ALIGNMENT_LEFT, 24, 10, BRASS)
	y = _draw_wrapped("A CAMP IS A GRID OF FOREST GROUND. PINES ARE FIXED. EVERY PINE NEEDS EXACTLY ONE TENT ON A SIDE-NEIGHBOR CELL.", Vector2(x0 + 26.0, y), font_bold, 9, TEXT, tw - 26.0, 13.0) + y + 2.0
	y += 6.0
	_draw_legend_chip(Vector2(x0, y), "tree", "PINE", 8)
	_draw_legend_chip(Vector2(x0 + tw * 0.25, y), "tent", "TENT", 8)
	_draw_legend_chip(Vector2(x0 + tw * 0.49, y), "clue", "COUNT", 8)
	_draw_legend_chip(Vector2(x0 + tw * 0.74, y), "conflict", "CONFLICT", 8)
	y += 22.0
	draw_string(font_mono, Vector2(x0, y), "02", HORIZONTAL_ALIGNMENT_LEFT, 24, 10, BRASS)
	y = _draw_wrapped("EACH TENT BELONGS TO EXACTLY ONE PINE. NO TWO TENTS MAY TOUCH, NOT EVEN DIAGONALLY. THE EDGE NUMBERS COUNT TENTS IN EACH ROW AND COLUMN.", Vector2(x0 + 26.0, y), font_bold, 9, TEXT, tw - 26.0, 13.0) + y + 2.0
	y += 8.0
	draw_string(font_mono, Vector2(x0, y), "03", HORIZONTAL_ALIGNMENT_LEFT, 24, 10, BRASS)
	y = _draw_wrapped("TAP OPEN GROUND TO CYCLE: TENT, FERN MARKER, OPEN. PINES NEVER MOVE. A FERN MARKER IS ONLY A NOTE TO YOURSELF.", Vector2(x0 + 26.0, y), font_bold, 9, TEXT, tw - 26.0, 13.0) + y + 2.0
	y += 8.0
	draw_string(font_mono, Vector2(x0, y), "04", HORIZONTAL_ALIGNMENT_LEFT, 24, 10, BRASS)
	y = _draw_wrapped("THE CAMP CLOSES WHEN EVERY PINE IS PAIRED, EVERY TENT STANDS ALONE AND EVERY ROW AND COLUMN COUNT AGREES. EVERY CAMP HAS EXACTLY ONE ANSWER.", Vector2(x0 + 26.0, y), font_bold, 9, TEXT, tw - 26.0, 13.0) + y + 2.0
	y += 8.0
	draw_string(font_mono, Vector2(x0, y), "05", HORIZONTAL_ALIGNMENT_LEFT, 24, 10, BRASS)
	y = _draw_wrapped("EACH TAP COSTS ONE TURN. PITCH EVERY TENT AT PAR FOR A CLEAR PITCH; UP TO FOUR EXTRA TURNS STILL EARN A STEADY PITCH. THE BUDGET IS PAR PLUS EIGHT.", Vector2(x0 + 26.0, y), font_bold, 9, TEXT, tw - 26.0, 13.0) + y + 2.0
	draw_string(font_mono, Vector2(x0, card.position.y + card.size.y - 32.0), "UNDO LIFTS THE LAST TAP. RESTART RESETS EVERY OPEN CELL.", HORIZONTAL_ALIGNMENT_LEFT, tw, 8, MINT)
	var bw := minf(w - 72.0, 260.0)
	var bx := (w - bw) * 0.5
	_button("manual_start", Rect2(bx, h - 68.0, bw, 38.0), "ENTER THE CAMP", "primary", 12, true)


# ------------------------------------------------------------------ ledger
func _draw_ledger(w: float, h: float) -> void:
	_draw_bg(w, h)
	_draw_header(w, "THE CAMP LEDGER", "SIX CLEARINGS  /  NINETY CAMPS", 22)
	var ch: Dictionary = chapters[chapter_view]
	var top := 78.0
	var panel_rect := Rect2(12.0, top, w - 24.0, 86.0)
	_panel(panel_rect, PANEL, LINE, 1.0)
	_button("ch_prev", Rect2(18.0, top + 29.0, 34.0, 28.0), "<", "small", 13, true)
	_button("ch_next", Rect2(w - 52.0, top + 29.0, 34.0, 28.0), ">", "small", 13, true)
	var ch_title := str(ch.get("name", ""))
	draw_string(font_bold, Vector2(56.0, top + 28.0), ch_title, HORIZONTAL_ALIGNMENT_CENTER, w - 112.0, 13, GOLD)
	draw_string(font_mono, Vector2(56.0, top + 44.0), "CAMP %s  /  %d OF 15" % [_roman(chapter_view + 1), _chapter_solved(chapter_view)], HORIZONTAL_ALIGNMENT_CENTER, w - 112.0, 8, MUTED)
	var ln: Dictionary = lens_by_id.get(str(ch.get("lens", "first")), lenses[0])
	draw_string(font_body, Vector2(20.0, top + 66.0), str(ch.get("subtitle", "")), HORIZONTAL_ALIGNMENT_CENTER, w - 40.0, 9, TEXT)
	draw_string(font_mono, Vector2(20.0, top + 80.0), "NOTE: " + str(ln.get("name", "")), HORIZONTAL_ALIGNMENT_CENTER, w - 40.0, 8, MINT)
	var gx := 16.0
	var gy := top + 100.0
	var cols := 5
	var gap := 8.0
	var tw := (w - gx * 2.0 - gap * float(cols - 1)) / float(cols)
	var th := minf(64.0, (h - gy - 130.0) / 3.0 - 8.0)
	for k in range(15):
		var lid := chapter_view * 15 + k
		var rr := k / 5
		var cc := k % 5
		var r := Rect2(gx + float(cc) * (tw + gap), gy + float(rr) * (th + gap), tw, th)
		var is_s: bool = bool(progress["solved"].get(str(lid), false))
		var rating := str(progress["ratings"].get(str(lid), ""))
		var fill := Color(PANEL_HI)
		var border := LINE
		if is_s:
			if rating == E.RATING_CLEAN:
				fill = Color("4a3a18")
				border = GOLD
			elif rating == E.RATING_STEADY:
				fill = Color("4a3323")
				border = BRASS
			else:
				fill = Color("1d3a4a")
				border = MINT
		_button("lvl:%d" % lid, r, "", "small", 8, true)
		draw_rect(r, fill, true)
		draw_rect(r, border, false, 1.5 if is_s else 1.0)
		draw_string(font_mono, Vector2(r.position.x, r.position.y + 22.0), "%02d" % (lid + 1), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 13, GOLD if is_s else TEXT)
		var tag := "OPEN"
		if is_s:
			if rating == E.RATING_CLEAN:
				tag = "CLEAR"
			elif rating == E.RATING_STEADY:
				tag = "STEADY"
			else:
				tag = "LATE"
		draw_string(font_mono, Vector2(r.position.x, r.position.y + r.size.y - 11.0), tag, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 7, border if is_s else DIM)
		if is_s:
			draw_circle(Vector2(r.position.x + r.size.x - 9.0, r.position.y + 9.0), 2.2, border)
	var bw := minf(w - 60.0, 280.0)
	var bx := (w - bw) * 0.5
	var by := h - 118.0
	_button("continue", Rect2(bx, by, bw, 34.0), "CONTINUE CAMP", "primary", 11, true)
	_button("manual_ledger", Rect2(bx, by + 40.0, bw, 28.0), "HOW TO PLAY", "secondary", 9, true)
	_button("to_title", Rect2(bx, by + 72.0, bw, 28.0), "TITLE", "secondary", 9, true)


func _chapter_solved(chapter: int) -> int:
	var n := 0
	for k in range(15):
		if bool(progress["solved"].get(str(chapter * 15 + k), false)):
			n += 1
	return n


func _roman(n: int) -> String:
	var rom := ["", "I", "II", "III", "IV", "V", "VI", "VII", "VIII"]
	if n >= 0 and n < rom.size():
		return rom[n]
	return str(n)


# ------------------------------------------------------------------ game
func _draw_room_cell(cr: Rect2, idx: int, conflict: bool, n: int, lv: Dictionary) -> void:
	var val: int = int(board_values[idx])
	var given: bool = E.is_given(lv, idx)
	var cc := cr.get_center()
	var s: float = minf(cr.size.x, cr.size.y)
	if given:
		draw_rect(cr, Color("14382f"), true)
		draw_rect(Rect2(cr.position.x, cr.position.y, cr.size.x, 1.4), Color("2a6a57"), true)
		draw_rect(cr, RED_HI if conflict else Color("3f806c"), false, 2.2 if conflict else 1.2)
		_draw_pine(cc.x, cc.y + s * 0.02, s * 0.94, Color("8fd3b6"), false)
	else:
		draw_rect(cr, WALL, true)
		draw_rect(Rect2(cr.position.x, cr.position.y, cr.size.x, 1.4), WALL_HI, true)
		draw_rect(cr, RED_HI if conflict else Color("355650", 0.95), false, 2.2 if conflict else 1.0)
		if val == E.TENT:
			_draw_tent(cc.x, cc.y, s * 0.92, conflict)
		elif val == E.MARK:
			_draw_fern(cc.x, cc.y, s * 0.42, RED_HI if conflict else Color("8bb3a4"))
		else:
			draw_circle(cc, maxf(1.1, s * 0.035), Color("55786e", 0.70))
	if tap_pulse_t > 0.0 and idx == tap_pulse_idx:
		draw_rect(cr, Color(GOLD_HI, 0.80 * clampf(tap_pulse_t / 0.36, 0.0, 1.0)), false, 2.4)


func _draw_game(w: float, h: float) -> void:
	_draw_bg(w, h)
	var lv: Dictionary = level
	if lv.is_empty():
		return
	var n: int = int(lv.get("size", 4))
	var lens: Dictionary = _lens()
	var back_id := "to_title" if is_daily else "to_ledger"
	var back_label := "TITLE" if is_daily else "< LEDGER"
	_draw_small_back(back_id, back_label, 10.0, 12.0)
	var title := "DAILY CAMP  /  " + _today_pretty() if is_daily else "CAMP %02d / 90" % (level_index + 1)
	draw_string(font_bold, Vector2(92.0, 30.0), title, HORIZONTAL_ALIGNMENT_CENTER, w - 102.0, 16, GOLD)
	var sub := ""
	if is_daily:
		sub = "ONE FRESH CLEARING  /  " + str(lens.get("tag", ""))
	else:
		var ch: Dictionary = chapters[clampi(int(lv.get("chapter", 0)), 0, chapters.size() - 1)]
		sub = "CLEARING %s  /  %s" % [_roman(int(lv.get("chapter", 0)) + 1), str(ch.get("name", ""))]
	draw_string(font_mono, Vector2(92.0, 46.0), sub, HORIZONTAL_ALIGNMENT_CENTER, w - 102.0, 8, MUTED)
	var par: int = int(lv.get("par", 1))
	var budget: int = int(lv.get("budget", par + 8))
	var badge_y := 58.0
	draw_string(font_mono, Vector2(12.0, badge_y + 13.0), "TURNS %d / %d" % [turns_used, budget], HORIZONTAL_ALIGNMENT_LEFT, 120.0, 9, CREAM if not failed else RED_HI)
	draw_string(font_mono, Vector2(w * 0.5 - 40.0, badge_y + 13.0), "PAR %d" % par, HORIZONTAL_ALIGNMENT_CENTER, 80.0, 9, GOLD_HI)
	var tag_txt := str(lens.get("tag", "CAMP"))
	draw_string(font_mono, Vector2(w - 118.0, badge_y + 13.0), tag_txt, HORIZONTAL_ALIGNMENT_RIGHT, 106.0, 9, MINT)
	var extra := maxf(0.0, (h - 640.0) * 0.16)
	var board_px := minf(w - 78.0, maxf(210.0, h - 82.0 - 220.0))
	var bx := (w - board_px) * 0.5
	var by := 104.0 + extra
	# Mossy timber frame with room for column counts above and row counts left.
	draw_rect(Rect2(bx - 26.0, by - 26.0, board_px + 52.0, board_px + 52.0), Color(PANEL, 0.96), true)
	draw_rect(Rect2(bx - 26.0, by - 26.0, board_px + 52.0, board_px + 52.0), Color(LINE, 0.98), false, 1.2)
	for bpx in [Vector2(bx - 22.0, by - 22.0), Vector2(bx + board_px + 22.0, by - 22.0), Vector2(bx - 22.0, by + board_px + 22.0), Vector2(bx + board_px + 22.0, by + board_px + 22.0)]:
		draw_circle(bpx, 1.8, BRASS)
	var cell: float = board_px / float(n)
	var cols: Array = lv.get("cols", [])
	var rows: Array = lv.get("rows", [])
	for c in range(n):
		var cx := bx + (float(c) + 0.5) * cell
		var ccnt: int = E.col_tents(board_values, n, c)
		var target_c: int = int(cols[c])
		var ccol := GOLD_HI if ccnt == target_c else (RED_HI if ccnt > target_c else MUTED)
		draw_string(font_mono, Vector2(cx - 14.0, by - 10.0), str(ccnt) + "/" + str(target_c), HORIZONTAL_ALIGNMENT_CENTER, 28.0, 10, ccol)
		draw_colored_polygon(PackedVector2Array([Vector2(cx - 3.0, by - 6.0), Vector2(cx + 3.0, by - 6.0), Vector2(cx, by - 3.0)]), Color(TEAL, 0.75))
	for r in range(n):
		var cy := by + (float(r) + 0.5) * cell
		var rcnt: int = E.row_tents(board_values, n, r)
		var target_r: int = int(rows[r])
		var rcol := GOLD_HI if rcnt == target_r else (RED_HI if rcnt > target_r else MUTED)
		draw_string(font_mono, Vector2(bx - 25.0, cy + 4.0), str(rcnt) + "/" + str(target_r), HORIZONTAL_ALIGNMENT_CENTER, 23.0, 10, rcol)
		draw_colored_polygon(PackedVector2Array([Vector2(bx - 7.0, cy - 3.0), Vector2(bx - 7.0, cy + 3.0), Vector2(bx - 3.0, cy)]), Color(TEAL, 0.75))
	var bad: Dictionary = E.conflicts(lv, board_values)
	var gap: float = maxf(1.2, cell * 0.040)
	for r in range(n):
		for c in range(n):
			var idx := r * n + c
			var crect := Rect2(bx + float(c) * cell + gap, by + float(r) * cell + gap, cell - gap * 2.0, cell - gap * 2.0)
			_draw_room_cell(crect, idx, bad.has(idx), n, lv)
			cell_hits.append({"rect": crect, "idx": idx})
	var sy := by + board_px + 40.0
	var mcolor := MUTED
	if message_kind == "warn":
		mcolor = RED_HI
	elif message_kind == "info":
		mcolor = MINT
	var shown := message
	if shown == "":
		shown = "TAP OPEN GROUND TO PITCH A TENT. TAP AGAIN TO MARK A FERN."
	draw_string(font_mono, Vector2(12.0, sy), shown, HORIZONTAL_ALIGNMENT_CENTER, w - 24.0, 8, mcolor)
	if solved:
		var ov := Rect2(bx - 4.0, by + board_px * 0.24, board_px + 8.0, board_px * 0.52)
		draw_rect(ov, Color(11.0 / 255.0, 20.0 / 255.0, 24.0 / 255.0, 0.94), true)
		draw_rect(ov, GOLD_HI if run_rating == E.RATING_CLEAN else LINE, false, 2.0)
		var rcolor := GOLD if run_rating == E.RATING_CLEAN else (GOLD_HI if run_rating == E.RATING_STEADY else MINT)
		draw_string(font_display, Vector2(ov.position.x, ov.position.y + 30.0), run_rating, HORIZONTAL_ALIGNMENT_CENTER, ov.size.x, 20, rcolor)
		draw_string(font_mono, Vector2(ov.position.x, ov.position.y + 48.0), "%d TAPS  /  PAR %d" % [turns_used, par], HORIZONTAL_ALIGNMENT_CENTER, ov.size.x, 9, CREAM)
		var sub2 := "EVERY PINE PAIRED AT PAR." if run_rating == E.RATING_CLEAN else "EVERY PINE PAIRED. TRY FOR PAR NEXT TIME."
		draw_string(font_body, Vector2(ov.position.x + 8.0, ov.position.y + 66.0), sub2, HORIZONTAL_ALIGNMENT_CENTER, ov.size.x - 16.0, 8, MUTED)
		if stored_rating != "" and stored_rating != run_rating:
			draw_string(font_mono, Vector2(ov.position.x, ov.position.y + 82.0), "BEST: " + stored_rating, HORIZONTAL_ALIGNMENT_CENTER, ov.size.x, 8, DIM)
	elif failed:
		var fov := Rect2(bx - 4.0, by + board_px * 0.29, board_px + 8.0, board_px * 0.42)
		draw_rect(fov, Color(28.0 / 255.0, 13.0 / 255.0, 18.0 / 255.0, 0.94), true)
		draw_rect(fov, RED_HI, false, 2.0)
		draw_string(font_display, Vector2(fov.position.x, fov.position.y + 30.0), "PITCH SPENT", HORIZONTAL_ALIGNMENT_CENTER, fov.size.x, 20, RED_HI)
		draw_string(font_mono, Vector2(fov.position.x, fov.position.y + 50.0), "NO TURNS LEFT BEFORE THE CAMP CLOSED.", HORIZONTAL_ALIGNMENT_CENTER, fov.size.x, 8, CREAM)
		draw_string(font_body, Vector2(fov.position.x + 8.0, fov.position.y + 68.0), "Lift the last tap or open a fresh camp.", HORIZONTAL_ALIGNMENT_CENTER, fov.size.x - 16.0, 8, MUTED)
	var card_y := by + board_px + 48.0
	var card_h := maxf(72.0, h - card_y - 54.0)
	var card := Rect2(12.0, card_y, w - 24.0, card_h)
	_panel(card, Color(PANEL, 0.94), LINE, 1.0)
	draw_string(font_mono, Vector2(card.position.x + 12.0, card.position.y + 16.0), "CAMP NOTE", HORIZONTAL_ALIGNMENT_LEFT, 150.0, 8, MUTED)
	draw_string(font_bold, Vector2(card.position.x + 12.0, card.position.y + 32.0), str(lens.get("name", "")), HORIZONTAL_ALIGNMENT_LEFT, card.size.x - 86.0, 12, MINT)
	var note_w := card.size.x - 84.0
	_draw_wrapped(str(lens.get("note", "")), Vector2(card.position.x + 12.0, card.position.y + 47.0), font_body, 8, Color(TEXT, 0.84), note_w, 11.0)
	var eside := minf(56.0, card_h - 14.0)
	var er := Rect2(card.position.x + card.size.x - eside - 10.0, card.position.y + 8.0, eside, eside)
	_draw_optic_emblem(lens, er, true)
	if card_h >= 172.0:
		var ly := card.position.y + card_h * 0.5 + 8.0
		draw_string(font_mono, Vector2(card.position.x + 12.0, ly), "HOW A CAMP WORKS", HORIZONTAL_ALIGNMENT_LEFT, 180.0, 8, MUTED)
		_draw_legend_chip(Vector2(card.position.x + 12.0, ly + 22.0), "tree", "PINE", 8)
		_draw_legend_chip(Vector2(card.position.x + 114.0, ly + 22.0), "tent", "TENT", 8)
		_draw_legend_chip(Vector2(card.position.x + 206.0, ly + 22.0), "mark", "FERN", 8)
		_draw_wrapped("Tap open ground to pitch a tent, then to mark a fern. Every pine, every count and the no-touch rule must agree at once.", Vector2(card.position.x + 12.0, ly + 44.0), font_body, 8, Color(TEXT, 0.72), card.size.x - 24.0, 11.0)
	if card_h >= 112.0:
		draw_string(font_mono, Vector2(card.position.x + 12.0, card.position.y + card_h - 26.0), str(lens.get("lab", "")).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, card.size.x - 24.0, 7, DIM)
		draw_string(font_mono, Vector2(card.position.x + 12.0, card.position.y + card_h - 12.0), "EVERY PINE  /  EVERY TENT  /  EVERY COUNT", HORIZONTAL_ALIGNMENT_LEFT, card.size.x - 24.0, 7, GOLD_HI)
	var bw := (w - 36.0) / 3.0
	var by2 := h - 42.0
	if solved:
		_button("next", Rect2(12.0, by2, bw, 32.0), "NEXT CAMP" if not is_daily else "TITLE", "primary", 9, true)
		_button("replay", Rect2(18.0 + bw, by2, bw, 32.0), "REPLAY", "secondary", 9, true)
		_button("pass_done", Rect2(24.0 + bw * 2.0, by2, bw, 32.0), "LEDGER" if not is_daily else "TITLE", "secondary", 9, true)
	else:
		_button("undo", Rect2(12.0, by2, bw, 32.0), "UNDO", "secondary", 9, true)
		_button("restart", Rect2(18.0 + bw, by2, bw, 32.0), "RESTART", "copper", 9, true)
		_button("manual_game" if not is_daily else "manual", Rect2(24.0 + bw * 2.0, by2, bw, 32.0), "HOW TO PLAY", "secondary", 8, true)


# ------------------------------------------------------------------ codex
func _draw_optic_emblem(l: Dictionary, r: Rect2, seen: bool) -> void:
	draw_rect(r, Color("0f2528") if seen else Color("0c1a1c"), true)
	draw_rect(r, Color("3f7a70") if seen else Color(LINE, 0.50), false, 1.0)
	var cx := r.position.x + r.size.x * 0.5
	var cy := r.position.y + r.size.y * 0.5
	var rad := minf(r.size.x, r.size.y) * 0.5
	if not seen:
		draw_arc(Vector2(cx, cy), rad * 0.62, 0.0, TAU, 28, Color(DIM, 0.5), 1.4, true)
		draw_line(Vector2(cx - rad * 0.36, cy + rad * 0.36), Vector2(cx + rad * 0.36, cy - rad * 0.36), Color(DIM, 0.45), 2.0, true)
		return
	var tag := str(l.get("tag", ""))
	draw_circle(Vector2(cx + rad * 0.48, cy - rad * 0.48), rad * 0.17, Color(GOLD_HI, 0.95))
	draw_circle(Vector2(cx + rad * 0.56, cy - rad * 0.56), rad * 0.16, Color("0f2528"))
	draw_circle(Vector2(cx - rad * 0.44, cy - rad * 0.42), rad * 0.055, Color("ffe9a8", 0.9))
	draw_circle(Vector2(cx - rad * 0.08, cy - rad * 0.56), rad * 0.04, Color("ffe9a8", 0.8))
	_draw_pine(cx - rad * 0.34, cy + rad * 0.10, rad * 0.82, Color("8fd3b6"))
	_draw_tent(cx + rad * 0.26, cy + rad * 0.20, rad * 0.72)
	draw_line(Vector2(cx - rad * 0.72, cy + rad * 0.62), Vector2(cx + rad * 0.72, cy + rad * 0.62), Color("3f7a70", 0.7), 1.4, true)
	if tag == "LINE" or tag == "PAIR":
		draw_circle(Vector2(cx + rad * 0.28, cy - rad * 0.08), rad * 0.09, Color(GOLD_HI, 0.75))
	elif tag == "RIDGE" or tag == "CROWN":
		draw_arc(Vector2(cx, cy), rad * 0.80, PI * 1.08, PI * 1.92, 18, Color(GOLD_HI, 0.55), 1.4, true)


func _draw_mini_card(l: Dictionary, r: Rect2, seen: bool) -> void:
	var fill := PANEL if seen else Color(PANEL, 0.55)
	var border := LINE if seen else Color(LINE, 0.5)
	draw_rect(r, fill, true)
	draw_rect(r, border, false, 1.0)
	var eside := minf(r.size.x - 18.0, r.size.y - 58.0)
	var er := Rect2(r.position.x + (r.size.x - eside) * 0.5, r.position.y + 7.0, eside, eside)
	_draw_optic_emblem(l, er, seen)
	var name_txt := str(l.get("name", ""))
	draw_string(font_bold, Vector2(r.position.x + 4.0, r.position.y + r.size.y - 27.0), name_txt, HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 8.0, 9, MINT if seen else DIM)
	draw_string(font_mono, Vector2(r.position.x + 4.0, r.position.y + r.size.y - 12.0), "IN THE NOTES" if seen else "NOT YET FILED", HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 8.0, 7, GOLD_HI if seen else DIM)


func _draw_codex(w: float, h: float) -> void:
	_draw_bg(w, h)
	_draw_header(w, "CAMP NOTES", "EIGHT CAMP NOTES  /  PAGE %d OF 2" % (codex_page + 1), 22)
	var gx := 14.0
	var gy := 78.0
	var gap := 10.0
	var cw := (w - gx * 2.0 - gap) * 0.5
	var chh := minf(170.0, (h - gy - 130.0) * 0.5 - gap * 0.5)
	for k in range(4):
		var si := codex_page * 4 + k
		if si >= lenses.size():
			continue
		var l: Dictionary = lenses[si]
		var lid := str(l.get("id", ""))
		var seen := bool(progress["seen"].get(lid, false))
		var rr := k / 2
		var cc := k % 2
		var r := Rect2(gx + float(cc) * (cw + gap), gy + float(rr) * (chh + gap), cw, chh)
		_draw_mini_card(l, r, seen)
		if seen:
			buttons["lens:%d" % si] = r
	var by := h - 104.0
	_button("codex_prev", Rect2(w * 0.5 - 110.0, by, 70.0, 30.0), "< PREV", "secondary", 9, true)
	_button("codex_next", Rect2(w * 0.5 + 40.0, by, 70.0, 30.0), "NEXT >", "secondary", 9, true)
	_button("to_title", Rect2(w * 0.5 - 80.0, by + 38.0, 160.0, 30.0), "TITLE", "secondary", 9, true)
	draw_string(font_mono, Vector2(0, by - 12.0), "CLOSE A CAMP TO FILE ITS NOTE IN THE CABIN.", HORIZONTAL_ALIGNMENT_CENTER, w, 8, DIM)


func _draw_detail(w: float, h: float) -> void:
	_draw_bg(w, h)
	_draw_small_back("detail_back", "< NOTES", 10.0, 12.0)
	draw_string(font_display, Vector2(102.0, 34.0), "CAMP NOTE", HORIZONTAL_ALIGNMENT_LEFT, w - 112.0, 20, GOLD)
	draw_string(font_mono, Vector2(102.0, 50.0), "FIELD NOTE  /  %d OF 8" % (codex_detail + 1), HORIZONTAL_ALIGNMENT_LEFT, w - 112.0, 8, MUTED)
	if codex_detail < 0 or codex_detail >= lenses.size():
		return
	var l: Dictionary = lenses[codex_detail]
	var seen := bool(progress["seen"].get(str(l.get("id", "")), false))
	var top := 72.0
	_panel(Rect2(12.0, top, w - 24.0, h - 160.0), Color(PANEL, 0.94), LINE, 1.0)
	var dside := minf(170.0, w - 110.0)
	var dr := Rect2((w - dside) * 0.5, top + 14.0, dside, dside)
	_draw_optic_emblem(l, dr, seen)
	var name_txt := str(l.get("name", ""))
	var name_size := 20 if name_txt.length() <= 18 else 17
	draw_string(font_display, Vector2(16.0, dr.position.y + dside + 28.0), name_txt, HORIZONTAL_ALIGNMENT_CENTER, w - 32.0, name_size, GOLD)
	draw_string(font_mono, Vector2(16.0, dr.position.y + dside + 45.0), str(l.get("lab", "")).to_upper() + "  /  " + ("IN THE NOTES" if seen else "NOT YET FILED"), HORIZONTAL_ALIGNMENT_CENTER, w - 32.0, 8, MINT if seen else DIM)
	var note := str(l.get("note", ""))
	var body := str(l.get("body", ""))
	var ny := dr.position.y + dside + 66.0
	var used := _draw_wrapped(note, Vector2(26.0, ny), font_body, 10, TEXT, w - 52.0, 14.0)
	_draw_wrapped(body, Vector2(26.0, ny + used + 10.0), font_body, 9, Color(TEXT, 0.82), w - 52.0, 13.0)
	draw_string(font_mono, Vector2(26.0, h - 108.0), "EVERY PINE. EVERY TENT. EVERY COUNT.", HORIZONTAL_ALIGNMENT_LEFT, w - 52.0, 8, GOLD_HI)
	draw_string(font_mono, Vector2(26.0, h - 92.0), "CLOSE A CAMP TO FILE A CAMP NOTE.", HORIZONTAL_ALIGNMENT_LEFT, w - 52.0, 8, MUTED)
	var bw := minf(w - 72.0, 260.0)
	var bx := (w - bw) * 0.5
	_button("detail_back2", Rect2(bx, h - 68.0, bw, 36.0), "BACK TO NOTES", "primary", 11, true)


# ------------------------------------------------------------------ settings
func _draw_settings(w: float, h: float) -> void:
	_draw_bg(w, h)
	_draw_header(w, "SETTINGS", "QUIET BY DESIGN", 22)
	var top := 84.0
	var pw := w - 32.0
	var x := 16.0
	_panel(Rect2(x, top, pw, 62.0), PANEL, LINE, 1.0)
	draw_string(font_bold, Vector2(x + 14.0, top + 26.0), "SOUND", HORIZONTAL_ALIGNMENT_LEFT, 120.0, 12, TEXT)
	draw_string(font_body, Vector2(x + 14.0, top + 44.0), "Runtime tones for tents, pines and clean pitches.", HORIZONTAL_ALIGNMENT_LEFT, pw - 110.0, 8, MUTED)
	_button("sound", Rect2(x + pw - 86.0, top + 16.0, 72.0, 28.0), "ON" if _sound_on() else "OFF", "primary" if _sound_on() else "secondary", 10, true)
	var top2 := top + 74.0
	_panel(Rect2(x, top2, pw, 62.0), PANEL, LINE, 1.0)
	draw_string(font_bold, Vector2(x + 14.0, top2 + 26.0), "ERASE PROGRESS", HORIZONTAL_ALIGNMENT_LEFT, 150.0, 12, TEXT)
	draw_string(font_body, Vector2(x + 14.0, top2 + 44.0), "Two taps within three seconds. Gone for good.", HORIZONTAL_ALIGNMENT_LEFT, pw - 110.0, 8, MUTED)
	_button("erase", Rect2(x + pw - 86.0, top2 + 16.0, 72.0, 28.0), "CONFIRM" if reset_armed_t > 0.0 else "ERASE", "danger" if reset_armed_t > 0.0 else "secondary", 9, true)
	var top3 := top2 + 82.0
	_panel(Rect2(x, top3, pw, minf(170.0, h - top3 - 92.0)), PANEL, LINE, 1.0)
	var tx := x + 14.0
	var ty := top3 + 22.0
	draw_string(font_mono, Vector2(tx, ty), "LOCAL SAVE", HORIZONTAL_ALIGNMENT_LEFT, pw - 28.0, 9, MINT)
	ty += 15.0
	ty = ty + _draw_wrapped("Progress lives in one local file on this device. No account, no network, no analytics, no ads and no in-app purchases.", Vector2(tx, ty), font_body, 9, Color(TEXT, 0.85), pw - 28.0, 13.0) + 12.0
	draw_string(font_mono, Vector2(tx, ty), "FICTION", HORIZONTAL_ALIGNMENT_LEFT, pw - 28.0, 9, MINT)
	ty += 15.0
	_draw_wrapped("Every camp, pine, tent, note and rule here is original fiction. The Night Camp is a puzzle, not advice about camping, forestry or outdoor safety.", Vector2(tx, ty), font_body, 9, Color(TEXT, 0.85), pw - 28.0, 13.0)
	draw_string(font_mono, Vector2(0, h - 96.0), "COMPILE ERRORS: THE NIGHT CAMP  /  VERSION 1.0", HORIZONTAL_ALIGNMENT_CENTER, w, 8, DIM)
	var bw := minf(w - 80.0, 240.0)
	_button("back_settings", Rect2((w - bw) * 0.5, h - 68.0, bw, 38.0), "TITLE", "primary", 13, true)


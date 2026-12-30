extends SceneTree
## Rules, content and invariant tests for Compile Errors: The Night Camp.
## Run: godot --headless --path . --script tests/test_rules.gd

const E = preload("res://scripts/engine.gd")
const DATA_PATH := "res://data/levels.json"

var checks := 0
var fails := 0


func check(cond: bool, label: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		if fails <= 50:
			printerr("FAIL ", label)


func _finish() -> void:
	if fails == 0:
		print("RULES PASS %d checks, 0 fails" % checks)
		quit(0)
	else:
		printerr("RULES FAIL %d checks, %d fails" % [checks, fails])
		quit(1)


func _check_level(lv: Dictionary, label: String) -> void:
	var n: int = int(lv.get("size", 0))
	var par: int = int(lv.get("par", -1))
	var budget: int = int(lv.get("budget", -1))
	var sol: Array = E.solution_grid(lv)
	check(n >= 4 and n <= 7, label + " size 4..7")
	check(par >= 2, label + " par positive")
	check(budget == par + 8, label + " budget par + 8")
	var init: Array = E.initial_grid(lv)
	check(init.size() == n * n and sol.size() == n * n, label + " grid size")
	check(E.tent_count(sol) == par, label + " par equals tent count")
	check(E.tent_count(init) == 0, label + " opening has no tents")
	check(E.counts_match(lv, sol), label + " solution matches row column counts")
	check(E.no_touch(sol, n), label + " solution tents do not touch")
	check(E.pairing_ok(lv, sol), label + " solution pairs every pine and tent")
	check(E.is_solved(lv, sol), label + " solution solved")
	check(not E.is_solved(lv, init), label + " opening grid unsolved")
	check(E.conflicts(lv, sol).is_empty(), label + " solved grid has no conflicts")
	var rows: Array = lv.get("rows", [])
	var cols: Array = lv.get("cols", [])
	check(rows.size() == n and cols.size() == n, label + " row and column clue arrays")
	var rsum := 0
	var csum := 0
	for r in rows:
		rsum += int(r)
	for c in cols:
		csum += int(c)
	check(rsum == par and csum == par, label + " clue sums equal par")
	var trees: Array = lv.get("trees", [])
	check(trees.size() == par, label + " one pine per tent")
	for t in trees:
		var p: Array = t
		var idx: int = int(p[0]) * n + int(p[1])
		check(int(init[idx]) == E.TREE, label + " pine fixed at %d" % idx)
		check(E.is_given(lv, idx), label + " is_given at %d" % idx)
		check(int(sol[idx]) == E.TREE, label + " solution preserves pine at %d" % idx)
		check(E.adjacent_tents(sol, n, idx) == 1, label + " pine paired at %d" % idx)
	var tent_total := 0
	for i in range(n * n):
		if int(sol[i]) == E.TENT:
			tent_total += 1
			check(E.adjacent_trees(lv, sol, i) == 1, label + " tent paired at %d" % i)
			check(not E.touches_other_tent(sol, n, i), label + " tent alone at %d" % i)
			check(int(init[i]) == 0, label + " tent starts empty at %d" % i)
		elif int(sol[i]) == 0:
			check(int(init[i]) == 0, label + " open starts empty at %d" % i)
	check(tent_total == par, label + " tent total counted")
	# A single correct tent never conflicts, and a fern marker does not disturb a solve.
	if par > 0:
		var partial: Array = E.initial_grid(lv)
		for i in range(n * n):
			if int(sol[i]) == E.TENT:
				partial[i] = E.TENT
				check(E.conflicts(lv, partial).is_empty(), label + " first correct tent has no conflict")
				break
	var marked: Array = sol.duplicate()
	for i in range(n * n):
		if int(marked[i]) == 0:
			marked[i] = E.MARK
			check(E.is_solved(lv, marked), label + " fern marker does not block solved")
			break
	# Rating thresholds.
	check(E.rating_for(par, par) == E.RATING_CLEAN, label + " rating clean")
	check(E.rating_for(par + 4, par) == E.RATING_STEADY, label + " rating steady +4")
	check(E.rating_for(par + 5, par) == E.RATING_LATE, label + " rating late +5")


func _initialize() -> void:
	var f := FileAccess.open(DATA_PATH, FileAccess.READ)
	if f == null:
		check(false, "levels.json exists")
		_finish()
		return
	var data = JSON.parse_string(f.get_as_text())
	check(typeof(data) == TYPE_DICTIONARY, "data is dictionary")
	if typeof(data) != TYPE_DICTIONARY:
		_finish()
		return
	# Toy 3x3 clearing with two pines and two tents.
	var toy := {"size": 3, "trees": [[0, 0], [2, 1]], "rows": [1, 0, 1], "cols": [0, 1, 1], "solution": [[1, 2, 0], [0, 0, 0], [0, 1, 2]]}
	var toy_sol: Array = E.solution_grid(toy)
	check(toy_sol == [1, 2, 0, 0, 0, 0, 0, 1, 2], "solution_grid flattens rows")
	check(E.is_solved(toy, toy_sol), "toy solved")
	check(E.is_given(toy, 0) and E.is_given(toy, 7) and not E.is_given(toy, 1), "toy given lookup")
	check(E.tent_count(toy_sol) == 2 and E.filled_count(toy_sol) == 2, "toy tent count")
	check(E.row_tents(toy_sol, 3, 0) == 1 and E.col_tents(toy_sol, 3, 2) == 1, "toy row col counts")
	var init_toy: Array = E.initial_grid(toy)
	check(int(init_toy[0]) == E.TREE and int(init_toy[7]) == E.TREE and E.tent_count(init_toy) == 0, "toy initial pines only")
	# Touch violation including diagonals.
	var bad := toy_sol.duplicate()
	bad[4] = E.TENT
	check(E.touches_other_tent(bad, 3, 4), "diagonal and side touch detected")
	var conf: Dictionary = E.conflicts(toy, bad)
	check(conf.has(4) and conf.has(1) and conf.has(8), "conflicts mark touching tents")
	check(not E.is_solved(toy, bad), "touching tents rejected")
	# Count violation.
	var bad_count := toy_sol.duplicate()
	bad_count[4] = E.TENT
	check(not E.counts_match(toy, bad_count), "overfull row and column rejected")
	# Missing pairing.
	var missing := toy_sol.duplicate()
	missing[1] = E.OPEN
	check(not E.pairing_ok(toy, missing), "unpaired pine rejected")
	check(not E.is_solved(toy, missing), "removed tent rejected")
	# Fern markers are harmless.
	var marked := toy_sol.duplicate()
	marked[4] = E.MARK
	check(E.is_solved(toy, marked), "fern marker ignored by solver")
	# Data shape.
	var levels: Array = data.get("levels", [])
	var daily: Array = data.get("daily", [])
	var lenses: Array = data.get("lenses", [])
	var chapters: Array = data.get("chapters", [])
	check(levels.size() == 90, "90 campaign camps")
	check(daily.size() == 366, "366 daily camps")
	check(lenses.size() == 8, "8 camp notes")
	check(chapters.size() == 6, "6 clearings")
	var lens_ids := {}
	for l in lenses:
		lens_ids[str((l as Dictionary).get("id", ""))] = true
	for ch in range(6):
		var cnt := 0
		for lv in levels:
			if int((lv as Dictionary).get("chapter", -1)) == ch:
				cnt += 1
		check(cnt == 15, "clearing %d has 15 camps" % ch)
	var keys := {}
	var seen_lenses := {}
	for i in range(levels.size()):
		_check_level(levels[i], "C%d" % i)
		check(int((levels[i] as Dictionary).get("id", -1)) == i, "C%d id sequential" % i)
		var lid := str((levels[i] as Dictionary).get("lens", ""))
		check(lens_ids.has(lid), "C%d note exists" % i)
		seen_lenses[lid] = true
	for lv in daily:
		var key := str((lv as Dictionary).get("key", ""))
		check(not keys.has(key), "daily key unique " + key)
		keys[key] = true
		_check_level(lv, "D" + key)
	check(keys.size() == 366 and keys.has("01-01") and keys.has("02-29") and keys.has("12-31"), "daily keys cover leap year")
	check(seen_lenses.size() == 8, "campaign files all eight notes")
	# Helpers.
	var solved_map := {"0": true, "1": true, "15": true}
	check(E.count_solved(levels, solved_map) == 3, "count solved")
	check(E.first_unsolved(levels, solved_map) == 2, "first unsolved")
	check(E.first_unsolved_in_chapter(levels, solved_map, 1) == 16, "first unsolved in clearing II")
	check(E.level_by_id(levels, 44) == 44 and E.level_by_id(levels, 999) == -1, "level_by_id")
	check(E.rating_rank(E.RATING_CLEAN) > E.rating_rank(E.RATING_STEADY), "rank clean > steady")
	check(E.rating_rank(E.RATING_STEADY) > E.rating_rank(E.RATING_LATE), "rank steady > late")
	check(E.rating_rank("") == 0, "rank empty")
	_finish()
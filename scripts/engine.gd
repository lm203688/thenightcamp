extends RefCounted
## Pure rules for Compile Errors: The Night Camp.
## Grid values: 0 open ground, 1 pine tree (fixed), 2 tent, 3 fern marker.
## Every pine has exactly one orthogonally adjacent tent, every tent belongs
## to exactly one pine, no two tents touch even diagonally, and every row and
## column tent count is matched.

const RATING_CLEAN := "CLEAR PITCH"
const RATING_STEADY := "STEADY PITCH"
const RATING_LATE := "LATE PITCH"

const OPEN := 0
const TREE := 1
const TENT := 2
const MARK := 3


static func initial_grid(level: Dictionary) -> Array:
	var n: int = int(level.get("size", 4))
	var grid: Array = []
	grid.resize(n * n)
	for i in range(grid.size()):
		grid[i] = OPEN
	for t in level.get("trees", []):
		var p: Array = t
		grid[int(p[0]) * n + int(p[1])] = TREE
	return grid


static func solution_grid(level: Dictionary) -> Array:
	var n: int = int(level.get("size", 4))
	var sol: Array = level.get("solution", [])
	var out: Array = []
	for r in range(n):
		for c in range(n):
			out.append(int(sol[r][c]))
	return out


static func is_given(level: Dictionary, idx: int) -> bool:
	var n: int = int(level.get("size", 4))
	var r: int = idx / n
	var c: int = idx % n
	for t in level.get("trees", []):
		var p: Array = t
		if int(p[0]) == r and int(p[1]) == c:
			return true
	return false


static func given_value(level: Dictionary, idx: int) -> int:
	return TREE if is_given(level, idx) else 0


static func _dirs8() -> Array:
	return [[-1, -1], [-1, 0], [-1, 1], [0, -1], [0, 1], [1, -1], [1, 0], [1, 1]]


static func _dirs4() -> Array:
	return [[-1, 0], [1, 0], [0, -1], [0, 1]]


static func tent_count(grid: Array) -> int:
	var k := 0
	for v in grid:
		if int(v) == TENT:
			k += 1
	return k


static func filled_count(grid: Array) -> int:
	return tent_count(grid)


static func row_tents(grid: Array, n: int, r: int) -> int:
	var k := 0
	for c in range(n):
		if int(grid[r * n + c]) == TENT:
			k += 1
	return k


static func col_tents(grid: Array, n: int, c: int) -> int:
	var k := 0
	for r in range(n):
		if int(grid[r * n + c]) == TENT:
			k += 1
	return k


static func adjacent_trees(level: Dictionary, grid: Array, idx: int) -> int:
	var n: int = int(level.get("size", 4))
	var r: int = idx / n
	var c: int = idx % n
	var k := 0
	for d in _dirs4():
		var rr: int = r + int(d[0])
		var cc: int = c + int(d[1])
		if rr >= 0 and rr < n and cc >= 0 and cc < n and int(grid[rr * n + cc]) == TREE:
			k += 1
	return k


static func adjacent_tents(grid: Array, n: int, idx: int) -> int:
	var r: int = idx / n
	var c: int = idx % n
	var k := 0
	for d in _dirs4():
		var rr: int = r + int(d[0])
		var cc: int = c + int(d[1])
		if rr >= 0 and rr < n and cc >= 0 and cc < n and int(grid[rr * n + cc]) == TENT:
			k += 1
	return k


static func touches_other_tent(grid: Array, n: int, idx: int) -> bool:
	var r: int = idx / n
	var c: int = idx % n
	for d in _dirs8():
		var rr: int = r + int(d[0])
		var cc: int = c + int(d[1])
		if rr >= 0 and rr < n and cc >= 0 and cc < n and int(grid[rr * n + cc]) == TENT:
			return true
	return false


static func no_touch(grid: Array, n: int) -> bool:
	for r in range(n):
		for c in range(n):
			if int(grid[r * n + c]) == TENT and touches_other_tent(grid, n, r * n + c):
				return false
	return true


static func counts_match(level: Dictionary, grid: Array) -> bool:
	var n: int = int(level.get("size", 4))
	var rows: Array = level.get("rows", [])
	var cols: Array = level.get("cols", [])
	if rows.size() != n or cols.size() != n:
		return false
	for r in range(n):
		if row_tents(grid, n, r) != int(rows[r]):
			return false
	for c in range(n):
		if col_tents(grid, n, c) != int(cols[c]):
			return false
	return true


static func pairing_ok(level: Dictionary, grid: Array) -> bool:
	var n: int = int(level.get("size", 4))
	for r in range(n):
		for c in range(n):
			var idx: int = r * n + c
			var v: int = int(grid[idx])
			if v == TENT:
				if adjacent_trees(level, grid, idx) != 1:
					return false
			elif v == TREE:
				if adjacent_tents(grid, n, idx) != 1:
					return false
	return true


static func is_solved(level: Dictionary, grid: Array) -> bool:
	var n: int = int(level.get("size", 4))
	if grid.size() != n * n:
		return false
	if not counts_match(level, grid):
		return false
	if not no_touch(grid, n):
		return false
	return pairing_ok(level, grid)


static func conflicts(level: Dictionary, grid: Array) -> Dictionary:
	var n: int = int(level.get("size", 4))
	var bad := {}
	var rows: Array = level.get("rows", [])
	var cols: Array = level.get("cols", [])
	for r in range(n):
		if row_tents(grid, n, r) > int(rows[r]):
			for c in range(n):
				if int(grid[r * n + c]) == TENT:
					bad[r * n + c] = true
	for c in range(n):
		if col_tents(grid, n, c) > int(cols[c]):
			for r in range(n):
				if int(grid[r * n + c]) == TENT:
					bad[r * n + c] = true
	for r in range(n):
		for c in range(n):
			var idx: int = r * n + c
			var v: int = int(grid[idx])
			if v == TENT:
				if touches_other_tent(grid, n, idx):
					bad[idx] = true
					for d in _dirs8():
						var rr: int = r + int(d[0])
						var cc: int = c + int(d[1])
						if rr >= 0 and rr < n and cc >= 0 and cc < n and int(grid[rr * n + cc]) == TENT:
							bad[rr * n + cc] = true
				if adjacent_trees(level, grid, idx) != 1:
					bad[idx] = true
			elif v == TREE:
				if adjacent_tents(grid, n, idx) > 1:
					bad[idx] = true
					for d in _dirs4():
						var rr2: int = r + int(d[0])
						var cc2: int = c + int(d[1])
						if rr2 >= 0 and rr2 < n and cc2 >= 0 and cc2 < n and int(grid[rr2 * n + cc2]) == TENT:
							bad[rr2 * n + cc2] = true
	return bad


static func rating_for(turns: int, par: int) -> String:
	if turns <= par:
		return RATING_CLEAN
	if turns <= par + 4:
		return RATING_STEADY
	return RATING_LATE


static func rating_rank(r: String) -> int:
	if r == RATING_CLEAN:
		return 3
	if r == RATING_STEADY:
		return 2
	if r == RATING_LATE:
		return 1
	return 0


static func first_unsolved(levels: Array, solved: Dictionary) -> int:
	for i in range(levels.size()):
		var lv: Dictionary = levels[i]
		if not bool(solved.get(str(int(lv.get("id", i))), false)):
			return i
	return 0


static func first_unsolved_in_chapter(levels: Array, solved: Dictionary, chapter: int) -> int:
	var first_in_ch := -1
	for i in range(levels.size()):
		var lv: Dictionary = levels[i]
		if int(lv.get("chapter", -1)) != chapter:
			continue
		if first_in_ch < 0:
			first_in_ch = i
		if not bool(solved.get(str(int(lv.get("id", i))), false)):
			return i
	return first_in_ch if first_in_ch >= 0 else 0


static func count_solved(levels: Array, solved: Dictionary) -> int:
	var n := 0
	for lv in levels:
		if bool(solved.get(str(int((lv as Dictionary).get("id", -1))), false)):
			n += 1
	return n


static func level_by_id(levels: Array, id: int) -> int:
	for i in range(levels.size()):
		if int((levels[i] as Dictionary).get("id", -1)) == id:
			return i
	return -1
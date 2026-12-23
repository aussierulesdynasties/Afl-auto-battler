extends Container
## Rows top to bottom in `columns` columns, as many as the room holds; the rest
## wait for the next page. The PC layouts never scroll (director, 2026-11-26:
## "No scrolling: split a screen into stages instead"), so a list too long for
## its room turns pages instead. `first` is the first row on the page; rows
## before it and past the room are hidden. Emits `paged` whenever the page or
## the rows on it change, so a pager line can say "1-14 of 37". A row's meta "air"
## is the clear space it wants over it, none at the top of a column; its meta
## "with_next" keeps it in the column of the row after it, as a heading is, or a few rows that
## are read together.

## Emitted when the page or the rows on it change.
signal paged

## How many columns the rows fill.
var columns := 1
## The space between columns (px).
var col_gap := 32.0
## Space between rows in a column.
var gap := 0.0
## The index of the first row on the page.
var first := 0
## False where nothing turns the pages: the rows that don't fit are left out, a heading with its
## rows.
var turns := true
## Rows on this page, and rows in all.
var shown := 0
## How many rows there are in all.
var total := 0
## Each earlier page's first row, for prev_page.
var _back: Array = []
## The first, shown and total last reported by paged.
var _said := Vector3i(-1, -1, -1)
## The row the next page laid out must hold, or null (see keep).
var _kept: Control = null
## Turns of the queue a new row is given to wrap at the column's width (SETTLE), 0 when none is.
var _settling := 0
## Enough turns for the lines deepest in a row to have their width.
const SETTLE := 10
## The first row of the second column on a page that holds every row left (_level), and the page
## it was worked out for: a row that opens where it is moves no other to the other column.
var _split := -1
var _levelled := Vector4.ZERO


## Clips the rows to the room.
func _init() -> void:
	clip_contents = true


## Zero: the container takes the room it is given.
func _get_minimum_size() -> Vector2:
	return Vector2.ZERO   # fills the room it is given; never pushes the screen


## Lays out the rows when the children are sorted.
func _notification(what: int) -> void:
	if what == NOTIFICATION_SORT_CHILDREN and _settling == 0:
		_lay()


## The rows: child controls not top-level, not being freed and not named "Leaving_...".
func rows() -> Array:
	var out := []
	for c in get_children():
		if c is Control and not (c as Control).top_level and not c.is_queued_for_deletion() \
				and not str(c.name).begins_with("Leaving_"):
			out.append(c)
	return out


## True when rows follow this page.
func can_next() -> bool:
	return first + shown < total


## True when the page is not the first.
func can_prev() -> bool:
	return first > 0


## `force`: the caller has just added the rows the next page shows.
func next_page(force := false) -> void:
	if not force and not can_next():
		return
	_back.append(first)
	first += maxi(shown, 1)
	queue_sort()


## Back to the page before (the first when there is none).
func prev_page() -> void:
	first = int(_back.pop_back()) if not _back.is_empty() else 0
	queue_sort()


## Back to the first page.
func to_start() -> void:
	first = 0
	_back.clear()
	queue_sort()


## Lay the page out again and say so even when nothing moved (the words around
## it changed).
func repage() -> void:
	_said = Vector3i(-1, -1, -1)
	queue_sort()


## Lays the page out again with `row` on it, however tall it has become: where it no longer
## fits, the page starts as many rows later as it takes.
func keep(row: Control) -> void:
	_kept = row
	row.remove_meta("paged_w")   # what has opened in it has lines to wrap
	repage()


## Shows every row new to the column's width `w` at it, and lays the page out once their lines
## have wrapped: until then a row that wraps measures far taller than it is, and would be left
## for the next page. All within the frame, so nothing is drawn between. True when it waits.
func _settle(kids: Array, w: float) -> bool:
	for c in kids:
		if float((c as Control).get_meta("paged_w", -1.0)) != w:
			c.set_meta("paged_w", w)
			c.visible = true
			c.size.x = w
			_settling = SETTLE
	if _settling == 0:
		return false
	_settled.call_deferred()
	return true


## One turn of the queue less to wait (see _settle).
func _settled() -> void:
	_settling -= 1
	if _settling > 0:
		_settled.call_deferred()
	elif is_inside_tree():
		_lay()


## Places the rows from first down each column in turn, hides the rest, and emits paged when
## the page changed.
func _lay() -> void:
	var kids := rows()
	total = kids.size()
	if first >= total:
		first = 0
		_back.clear()
	var cols := maxi(1, columns)
	var w := (size.x - col_gap * (cols - 1)) / cols
	if w > 0.0 and _settle(kids, w):
		return
	_place(kids, w, cols)
	var kept := kids.find(_kept) if is_instance_valid(_kept) else -1
	_kept = null
	while kept >= first + shown and first < kept:
		first += 1
		_place(kids, w, cols)
	if cols == 2 and first + shown >= total:
		_level(kids, w)
	while not turns and shown > 0 and first + shown < total and (kids[first + shown - 1] as Control).has_meta("with_next"):
		shown -= 1
		(kids[first + shown] as Control).visible = false
	var now := Vector3i(first, shown, total)
	if now != _said:
		_said = now
		paged.emit.call_deferred()


## Shares a page that holds every row left between its two columns as evenly as it can: the first
## is the shortest that is no shorter than the second.
func _level(kids: Array, w: float) -> void:
	var page := Vector4(first, total, size.x, size.y)
	if page != _levelled:
		_levelled = page
		_split = first + 1
		while _split < total and ((kids[_split - 1] as Control).has_meta("with_next")
				or _tall(kids, first, _split) < _tall(kids, _split, total)):
			_split += 1
	if maxf(_tall(kids, first, _split), _tall(kids, _split, total)) <= size.y:
		_place(kids, w, 2, _split)


## How tall the rows from `from` up to `to` stand in one column.
func _tall(kids: Array, from: int, to: int) -> float:
	var y := 0.0
	for i in range(from, to):
		y += (kids[i] as Control).get_combined_minimum_size().y + (gap + _air(kids[i]) if i > from else 0.0)
	return y


## Stands the rows from `first` on down the columns, each `w` wide, and hides the others. The
## second column begins at row `split` where that is known.
func _place(kids: Array, w: float, cols: int, split := -1) -> void:
	var col := 0
	var y := 0.0
	var led := false
	shown = 0
	for i in range(kids.size()):
		var c: Control = kids[i]
		if i < first or col >= cols:
			c.visible = false
			continue
		c.size.x = w
		var h := c.get_combined_minimum_size().y
		# A row that keeps the next one with it needs room for both: asked where they begin, so
		# that more of them than a column holds still fill it.
		var need := h
		var with := i
		while not led and with + 1 < kids.size() and (kids[with] as Control).has_meta("with_next"):
			with += 1
			need += gap + _air(kids[with]) + (kids[with] as Control).get_combined_minimum_size().y
		led = c.has_meta("with_next")
		if y > 0.0 and (i == split or (split < 0 and y + _air(c) + need > size.y)):
			col += 1
			y = 0.0
			if col >= cols:
				c.visible = false
				continue
		y += _air(c) if y > 0.0 else 0.0
		c.visible = true
		fit_child_in_rect(c, Rect2(col * (w + col_gap), y, w, h))
		y += h + gap
		shown += 1


## The clear space a row wants over it.
static func _air(row: Control) -> float:
	return float(row.get_meta("air", 0.0))

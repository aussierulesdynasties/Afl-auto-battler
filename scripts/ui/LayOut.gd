extends RefCounted
## Lays part of a screen out at once, as the engine does over its next frames, so that what it needs is known
## before it is seen: a page can then take the largest type it has the room for, and never starts to scroll
## for it. What is measured has to be on the screen's tree.


## Lays `c` and all that is in it out at the size it has.
static func out(c: Control) -> void:
	# Twice: a line's height is only known once its width is.
	for i in 2:
		_sort(c)


## How tall `c` needs to stand at `w` wide.
static func needs(c: Control, w: float) -> float:
	c.size = Vector2(w, 0.0)
	out(c)
	return c.get_combined_minimum_size().y


## One pass of it, from `c` down.
static func _sort(c: Control) -> void:
	if not c.visible:
		return
	if c is Container:
		c.notification(Container.NOTIFICATION_SORT_CHILDREN)
	for child in c.get_children():
		if child is Control:
			_sort(child)
	if c is Button and (c as Button).autowrap_mode != TextServer.AUTOWRAP_OFF:
		c.custom_minimum_size.y = maxf(c.custom_minimum_size.y, words_h(c, (c as Button).text, c.size.x))
	if c is Label:
		c.update_minimum_size()
	if c is UiParts.RowButton:
		# Setting it measures the row again.
		(c as UiParts.RowButton).least = (c as UiParts.RowButton).least


## How tall the key `b` would stand `w` wide with `words` on it: it only knows that itself once it is drawn.
static func words_h(b: Button, words: String, w: float) -> float:
	var box := b.get_theme_stylebox("normal").get_minimum_size()
	return ceilf(b.get_theme_font("font").get_multiline_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, w - box.x,
			b.get_theme_font_size("font_size")).y + box.y)

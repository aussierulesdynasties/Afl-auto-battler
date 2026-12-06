extends Control
## Your club's best-and-fairest night as its own screen, after the match that
## ends your season (awards season spec 4.5): the hub opens it by itself the
## first time it opens in that week, and its button opens it again until it is
## seen or skipped. Back leaves it where it stands and returns to the hub; Done
## does too, once the top three are named.

## The night's sheet on this screen.
var sheet: Control


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	if GameState.season == null:
		Router.replace("main")
		return
	add_child(ClubBackdrop.new().setup(GameState.my_club))
	ClubNight.opened()
	sheet = SeasonAwards.open(self, "club", false, _leave)
	if sheet == null:
		_leave.call_deferred()


## Back: the night is left as it stands (its place is kept as the sheet goes).
func handle_back() -> bool:
	# Taken out of the tree first, so the sheet keeps its place (and marks the
	# save) before the way back saves.
	if is_instance_valid(sheet):
		if sheet.get_parent() != null:
			sheet.get_parent().remove_child(sheet)
		sheet.queue_free()
	_leave()
	return true


## To the screen the night was opened from (the hub), or the hub itself.
func _leave() -> void:
	if Router.can_go_back():
		Router.back()
	else:
		Router.replace("hub")

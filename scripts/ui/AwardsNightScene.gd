extends Control
## AFL Awards night as its own screen (awards season spec 4.1): the hub opens
## it by itself the first time it opens in the night's week, and its "AFL
## Awards night" button opens it again until it is seen or skipped. Back and
## Done return to the hub; Back keeps the place.

## The night on this screen.
var night: AwardsNight


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	if GameState.season == null:
		Router.replace("main")
		return
	night = AwardsNight.open(self)
	night.closed.connect(_leave)


## Back on any beat or the results sheet: the night is left as it stands.
func handle_back() -> bool:
	if is_instance_valid(night):
		return night.handle_back()
	return false


## To the screen the night was opened from (the hub), or the hub itself.
func _leave() -> void:
	if Router.can_go_back():
		Router.back()
	else:
		Router.replace("hub")

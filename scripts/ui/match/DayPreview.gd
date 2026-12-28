extends WeekPreview
## The week's preview as match day opens with it: the same page as Team selection's week column, its two
## guernseys standing taller, as they are what this page is about.

## A guernsey's size on a phone, and on a PC with the height for it.
const TALL := 96.0
const TALL_PC := 104.0
## The least a PC's window is tall for the larger one.
const ROOMY_H := 700.0


## A guernsey's size on the board.
func _crest_size() -> float:
	if _low():
		return CREST_LOW
	if not _roomy():
		return TALL
	return TALL_PC if UiKit.view_height(host) >= ROOMY_H else CREST_PC

## The overlays that open over many screens, by name, in one place: the
## first-visit tips, a player's profile and the links that open it, a trait's
## or a club's page, a coach's profile, Settings, the stat guide, the story
## cards, the sim orders, the season plan, the training report, the rookie
## draft, the draft room's spots, the top-up list, and the top bar's Back.
## See tests/screens/screen.gd. An overlay seen on one screen only lives in
## that screen's file.
##
## Getters return the visible control or null (S.find); `under` narrows the
## search to a node (a sheet, a row). List getters return every visible
## match. Verbs tap, wait a few frames and return "" or why not.

const S := preload("res://tests/screens/screen.gd")


## Every visible control under `under` (or the screen) whose name matches
## `pattern` (a find_children pattern, e.g. "Event_*").
static func _all(t: SceneTree, pattern: String, under: Node = null, hidden := false) -> Array:
	return S.find_all(t, pattern, under, "Control", hidden)


## "<prefix><key>", or "<prefix>*" (the first) when `key` is "".
static func _key(prefix: String, key: String) -> String:
	return prefix + (key if key != "" else "*")


# ---------------------------------------------------------------------------
# Shared furniture: the top bar's Back, a sheet's rise
# ---------------------------------------------------------------------------

## The top bar's Back (every screen with a top bar).
static func back_button(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "TopBarBack", under, hidden)


static func tap_back(t: SceneTree) -> String:
	return await S.tap(t, "TopBarBack")


## The wrapper a sheet rises in on (UiKit's sheet motion).
static func sheet_rise(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "SheetRise", under, hidden)


## A section's title row (UiKit.section_title).
static func section_title(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "SectionTitle", under, hidden)


# ---------------------------------------------------------------------------
# First-visit tips (FirstVisitIntro): "<Screen>Intro" with "<Screen>IntroOk"
# ---------------------------------------------------------------------------

## The tips over the screen, by its node word (e.g. "Selection"); "" = any.
static func tips(t: SceneTree, screen := "", under: Node = null, hidden := false) -> Control:
	return S.find(t, (screen if screen != "" else "*") + "Intro", under, hidden)


## The tips' Got it; "" = any screen's.
static func tips_ok(t: SceneTree, screen := "", under: Node = null, hidden := false) -> Control:
	return S.find(t, (screen if screen != "" else "*") + "IntroOk", under, hidden)


## Close the tips by their Got it (up to three in a row).
static func close_tips(t: SceneTree) -> String:
	return await S.close_tips(t)


# ---------------------------------------------------------------------------
# A player's profile (PlayerSheet, "PlayerProfile") and what opens it
# ---------------------------------------------------------------------------

static func profile(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "PlayerProfile", under, hidden)


## A name's tap target (NameLink) inside `under` (a row, a label).
static func name_hit(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "NameHit", under)


## A row's Profile button for player `id`; "" = the first.
static func profile_link(t: SceneTree, id := "", under: Node = null) -> Control:
	return S.find(t, _key("Profile_", id), under)


static func profile_links(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "Profile_*", under)


## Open a player's profile from his row's Profile button.
static func open_profile(t: SceneTree, id: String) -> String:
	return await S.tap(t, "Profile_" + id)


static func profile_name(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "ProfileName", under, hidden)


static func profile_club(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "ProfileClub", under, hidden)


static func profile_form(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "ProfileForm", under, hidden)


static func profile_state(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "ProfileState", under, hidden)


static func profile_readiness(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "ProfileReadiness", under, hidden)


static func profile_concussions(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "ProfileConcussions", under, hidden)


static func profile_familiarity(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "ProfileFamiliarity", under, hidden)


static func profile_familiarity_cost(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "ProfileFamiliarityCost", under, hidden)


static func profile_attributes(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "ProfileAttributes", under, hidden)


static func profile_development(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "ProfileDevelopment", under, hidden)


static func profile_leadership(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "ProfileLeadership", under, hidden)


static func profile_leadership_note(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "ProfileLeadershipNote", under, hidden)


static func profile_backing(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "ProfileBacking", under, hidden)


static func profile_relations(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "ProfileRelations", under, hidden)


static func profile_bonds(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "ProfileBonds", under, hidden)


static func profile_career(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "ProfileCareer", under)


static func profile_with_us(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "ProfileWithUs", under, hidden)


## The "created by you" line on a prospect you made.
static func profile_created_by_you(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "ProfileCreatedByYou", under, hidden)


## A group's grid of ratings, by group key; "" = the first.
static func attr_grid(t: SceneTree, group := "", under: Node = null) -> Control:
	return S.find(t, _key("AttrGrid_", group), under)


static func attr_grids(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "AttrGrid_*", under)


## A group's heading, by group key; "" = the first.
static func attr_group(t: SceneTree, group := "", under: Node = null) -> Control:
	return S.find(t, _key("AttrGroup_", group), under)


static func attr_groups(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "AttrGroup_*", under)


static func top_attributes_head(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "TopAttributesHead", under, hidden)


## One of his top ratings, by stat key; "" = the first.
static func top_attr(t: SceneTree, key := "", under: Node = null) -> Control:
	return S.find(t, _key("TopAttr_", key), under)


static func top_attrs(t: SceneTree, under: Node = null, hidden := false) -> Array:
	return _all(t, "TopAttr_*", under, hidden)


## A rating row's stat name and value labels (pass the row).
static func attr_label(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "Attr", under)


static func attr_value(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "Value", under)


static func top_three(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "TopThree", under, hidden)


static func needs_work(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "NeedsWork", under)


## A Football DNA trait's chip, by trait key; "" = the first.
static func trait_chip(t: SceneTree, key := "", under: Node = null, hidden := false) -> Control:
	return S.find(t, _key("Trait_", key), under, hidden)


static func trait_chips(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "Trait_*", under)


## A detail line (a role's or trait's explanation), by key; "" = the first.
static func detail(t: SceneTree, key := "", under: Node = null, hidden := false) -> Control:
	return S.find(t, _key("Detail_", key), under, hidden)


## The foot of the sheet `part` stands in (its buttons and what is said beside them,
## which stay put while the page scrolls), or null when it is on the page itself.
static func foot_of(part: Node) -> Node:
	while part != null and part.name != "SheetFoot":
		part = part.get_parent()
	return part


## Turns the open profile to one of its tabs ("ratings", "season", "club", "career"), so what stands
## on it can be tapped. Nothing when the profile has no such tab.
static func turn_profile(t: SceneTree, key: String, under: Node = null) -> void:
	var tab := S.find(t, "ProfileTab_" + key, under, true) as Button
	if tab != null:
		tab.pressed.emit()
		await t.process_frame
		await t.process_frame


static func trust_words(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "TrustWords", under, hidden)


static func trust_why(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "TrustWhy", under, hidden)


static func trust_reasons(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "TrustReasons", under, hidden)


static func opinion_memory(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "OpinionMemory", under, hidden)


static func opinion_marks(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "OpinionMarks", under, hidden)


static func opinion_scars(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "OpinionScars", under, hidden)


static func temperament_words(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "TemperamentWords", under, hidden)


static func bond_name(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "BondName", under, hidden)


static func with_us_title(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "WithUsTitle", under, hidden)


## A remembered moment with us, `i` from 0; -1 = the first.
static func remembered(t: SceneTree, i := -1, under: Node = null, hidden := false) -> Control:
	return S.find(t, "Remembered_*" if i < 0 else "Remembered_%d" % i, under, hidden)


static func career_story(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "CareerStory", under, hidden)


## His highest honour's line, set large beside its medal above his story; null when he has none.
static func career_honour(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "CareerHonour", under, hidden)


static func career_story_box(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "CareerStoryBox", under, hidden)


## A career fact, `i` from 0; -1 = the first.
static func career_fact(t: SceneTree, i := -1, under: Node = null) -> Control:
	return S.find(t, "CareerFact_*" if i < 0 else "CareerFact_%d" % i, under)


static func career_facts(t: SceneTree, under: Node = null, hidden := false) -> Array:
	return _all(t, "CareerFact_*", under, hidden)


## The nickname's edit button, its field and its shown text.
static func nickname_edit(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "NicknameEdit", under, hidden)


static func nickname_field(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "NicknameField", under, hidden)


static func nickname_text(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "NicknameText", under, hidden)


static func edit_nickname(t: SceneTree) -> String:
	return await S.tap(t, "NicknameEdit")


# ---------------------------------------------------------------------------
# A trait's explanation (TraitLink, "TraitInfo")
# ---------------------------------------------------------------------------

static func trait_info(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "TraitInfo", under, hidden)


static func trait_title(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "TraitTitle", under, hidden)


static func trait_effect(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "TraitEffect", under, hidden)


## An extra rule line, `i` from 0.
static func trait_rule(t: SceneTree, i := 0, under: Node = null) -> Control:
	return S.find(t, "TraitRule%d" % i, under)


static func trait_close(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "TraitClose", under, hidden)


static func close_trait(t: SceneTree) -> String:
	return await S.tap(t, "TraitClose")


# ---------------------------------------------------------------------------
# A club's page (ClubLink / ClubPage) and the sheets it opens
# ---------------------------------------------------------------------------

static func club_page(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "ClubPage", under, hidden)


## The club's name on its page (and on a match-up's header, ClubName*).
static func club_name(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "ClubName", under, hidden)


static func honour_board_button(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "HonourBoardButton", under, hidden)


## The side on the ground (it opens the club's side, ClubSide).
static func side_on_ground(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "SideOnGround", under)


static func premiership_side(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "PremiershipSide", under, hidden)


static func trophies_link(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "TrophiesLink", under, hidden)


static func captain(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "Captain", under)


## Who coaches the club, as its page says it: "Senior coach" over his name, "You" at your own.
static func senior_coach(t: SceneTree, under: Node = null, hidden := false) -> RichTextLabel:
	return S.find(t, "Coach", under, hidden) as RichTextLabel


## A line of the best side, by line code ("MID"...); "" = the first.
static func side_line(t: SceneTree, line := "", under: Node = null, hidden := false) -> Control:
	return S.find(t, _key("Line", line), under, hidden)


## One of the last five results, `i` from 0 (the latest last).
static func last_result(t: SceneTree, i: int, under: Node = null) -> Control:
	return S.find(t, "Result%d" % i, under)


static func close_club_button(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "CloseClub", under, hidden)


static func close_club(t: SceneTree) -> String:
	return await S.tap(t, "CloseClub")


static func open_honour_board(t: SceneTree) -> String:
	return await S.tap(t, "HonourBoardButton")


static func open_side(t: SceneTree) -> String:
	return await S.tap(t, "SideOnGround")


static func open_trophies(t: SceneTree) -> String:
	return await S.tap(t, "TrophiesLink")


# --- the club's side (ClubSide) ---------------------------------------------

static func club_side(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "ClubSide", under)


static func team_outlook(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "TeamOutlook", under)


static func side_note(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "SideNote", under)


## The side's ground (TeamBuilder: on ClubSide here; Team selection has its own).
static func team_builder(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "TeamBuilder", under)


static func close_side(t: SceneTree) -> String:
	return await S.tap(t, "CloseSide")


# --- the trophy cabinet -----------------------------------------------------

static func trophies_sheet(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "ClubTrophiesSheet", under)


static func close_trophies(t: SceneTree) -> String:
	return await S.tap(t, "CloseTrophies")


# --- the honour board and a name's facts ------------------------------------

static func honour_board(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "HonourBoardSheet", under)


## A name's head on the board (the first, the one with the face).
static func board_head(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "BoardHead", under, hidden)


## A row on the board, by person id; "" = the first.
static func board_row(t: SceneTree, id := "", under: Node = null, hidden := false) -> Control:
	return S.find(t, _key("Board_", id), under, hidden)


static func board_rows(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "Board_*", under)


## A row's name (pass the row).
static func board_name(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "BoardName", under, hidden)


static func close_board(t: SceneTree) -> String:
	return await S.tap(t, "CloseBoard")


## A name's facts (opened from the board).
static func honour_facts(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "HonourFacts", under)


static func close_facts(t: SceneTree) -> String:
	return await S.tap(t, "CloseFacts")


# ---------------------------------------------------------------------------
# A coach's profile (CoachSheet, "CoachProfile")
# ---------------------------------------------------------------------------

static func coach_profile(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "CoachProfile", under)


static func coach_skills(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "CoachSkills", under, hidden)


static func coach_career(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "CoachCareer", under, hidden)


# ---------------------------------------------------------------------------
# Settings (OptionsSheet, "Settings"), from the menu, the hub or pre-season
# ---------------------------------------------------------------------------

static func settings(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "Settings", under, hidden)


## A setting's choice button, e.g. ("TextSize", "standard") for
## SettingsTextSize_standard; a slider or row with no value, e.g. ("Volume").
static func setting(t: SceneTree, key: String, value := "", under: Node = null, hidden := false) -> Control:
	return S.find(t, "Settings" + key + ("_" + value if value != "" else ""), under, hidden)


## Turns Settings to the page that holds `c`, by a tap on its tab ("" when that page is up).
static func turn_to(t: SceneTree, c: Node) -> String:
	var page := c
	while page != null and not str(page.name).begins_with("SettingsPage_"):
		page = page.get_parent()
	if page == null or (page as Control).visible:
		return ""
	var tab := "SettingsPart_" + str(page.name).trim_prefix("SettingsPage_")
	var sheet := page.get_parent()
	while sheet != null and S.find(t, tab, sheet) == null:
		sheet = sheet.get_parent()
	return await S.tap(t, tab, sheet)


## Every choice of one setting (e.g. "TextSize").
static func setting_choices(t: SceneTree, key: String, under: Node = null) -> Array:
	return _all(t, "Settings%s_*" % key, under)


static func volume(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "SettingsVolume", under, hidden)


static func volume_value(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "SettingsVolumeValue", under, hidden)


static func settings_done(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "SettingsDone", under)


static func options_main_menu(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "OptionsMainMenu", under, hidden)


static func options_new_career(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "OptionsNewCareer", under, hidden)


static func options_delete(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "OptionsDelete", under, hidden)


static func options_delete_cancel(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "OptionsDeleteCancel", under, hidden)


static func options_delete_confirm(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "OptionsDeleteConfirm", under, hidden)


static func options_career_dials(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "OptionsCareerDials", under, hidden)


static func options_version(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "OptionsVersion", under, hidden)


static func quit_game(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "QuitGame", under, hidden)


static func report_problem(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "ReportProblem", under, hidden)


## The short note Settings shows after an action (e.g. copied).
static func toast(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "Toast", under, hidden)


static func saves_export(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "SavesExport", under, hidden)


static func saves_import(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "SavesImport", under, hidden)


## An earlier save's line, by slot.
static func earlier_save(t: SceneTree, slot: int, under: Node = null, hidden := false) -> Control:
	return S.find(t, "EarlierSave%d" % slot, under, hidden)


## An earlier save's Restore (pass its line as `under`).
static func restore_save(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "Restore", under)


## Tap a setting's choice (e.g. "TextSize", "large"), on whichever page it is.
static func pick_setting(t: SceneTree, key: String, value: String) -> String:
	var why := await turn_to(t, setting(t, key, value, null, true))
	return why if why != "" else await S.tap(t, "Settings%s_%s" % [key, value])


static func close_settings(t: SceneTree) -> String:
	return await S.tap(t, "SettingsDone")


## Main menu, from Settings: waits for the menu.
static func to_main_menu(t: SceneTree) -> String:
	var why := await S.tap(t, "OptionsMainMenu")
	if why != "":
		return why
	return "" if await S.at(t, "main") else "Main menu did not reach the menu"


## Delete career, then Delete on its question.
static func delete_career(t: SceneTree) -> String:
	var why := await turn_to(t, options_delete(t, null, true))
	if why != "":
		return why
	why = await S.tap(t, "OptionsDelete")
	if why != "":
		return why
	return await S.tap(t, "OptionsDeleteConfirm")


# ---------------------------------------------------------------------------
# The stat guide (StatGuide), from the menu's help or Training
# ---------------------------------------------------------------------------

static func stat_guide(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "StatGuide", under, hidden)


static func guide_grid(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "GuideGrid", under, hidden)


## A topic's tile on the grid, by topic id; "" = the first.
static func guide_tile(t: SceneTree, id := "", under: Node = null, hidden := false) -> Control:
	return S.find(t, _key("Tile_", id), under, hidden)


static func guide_tiles(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "Tile_*", under)


## A topic's page, by topic id; "" = the open one.
static func guide_page(t: SceneTree, id := "", under: Node = null, hidden := false) -> Control:
	return S.find(t, _key("GuidePage_", id), under, hidden)


## A stat's line on a page, by stat key; "" = the first.
static func guide_item(t: SceneTree, key := "", under: Node = null, hidden := false) -> Control:
	return S.find(t, _key("Guide_", key), under, hidden)


static func guide_items(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "Guide_*", under)


static func guide_all_topics(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "GuideAllTopics", under)


static func open_guide_topic(t: SceneTree, id: String) -> String:
	return await S.tap(t, "Tile_" + id)


static func close_stat_guide(t: SceneTree) -> String:
	return await S.tap(t, "CloseStatGuide")


# ---------------------------------------------------------------------------
# A story card (EventCardView), on the hub's event sheet or pre-season
# ---------------------------------------------------------------------------

## Card `index` (0 = "WeekEvent", then "WeekEvent_1"...).
static func event_card(t: SceneTree, index := 0, under: Node = null, hidden := false) -> Control:
	return S.find(t, "WeekEvent" if index == 0 else "WeekEvent_%d" % index, under, hidden)


## A card's answer, `i` from 0 (pass the card when two are up); -1 = the first.
static func event_choice(t: SceneTree, i := -1, under: Node = null, hidden := false) -> Control:
	return S.find(t, "Event_*" if i < 0 else "Event_%d" % i, under, hidden)


static func event_choices(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "Event_*", under)


static func event_title(t: SceneTree, index := 0, under: Node = null, hidden := false) -> Control:
	return S.find(t, "EventTitle_%d" % index, under, hidden)


## The card's scene (its vignette).
static func event_stage(t: SceneTree, index := 0, under: Node = null, hidden := false) -> Control:
	return S.find(t, "EventStage_%d" % index, under, hidden)


static func event_stakes(t: SceneTree, index := 0, under: Node = null, hidden := false) -> Control:
	return S.find(t, "EventStakes_%d" % index, under, hidden)


## What silence costs (the card's no-answer line).
static func event_silence(t: SceneTree, index := 0, under: Node = null, hidden := false) -> Control:
	return S.find(t, "EventSilence_%d" % index, under, hidden)


## The answer's outcome, once answered.
static func event_outcome(t: SceneTree, index := 0, under: Node = null, hidden := false) -> Control:
	return S.find(t, "EventOutcome_%d" % index, under, hidden)


## What the pitch says (a council card's first line).
static func event_pitch_said(t: SceneTree, index := 0, under: Node = null, hidden := false) -> Control:
	return S.find(t, "EventPitchSaid_%d" % index, under, hidden)


## A choice's "See the rule" link, `i` from 0.
static func event_rule(t: SceneTree, i := 0, under: Node = null, hidden := false) -> Control:
	return S.find(t, "EventRule_%d" % i, under, hidden)


## The rule's sheet over the card, its words and its Close.
static func rule_sheet(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "RuleSheet", under, hidden)


static func rule_text(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "RuleText", under, hidden)


static func rule_close(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "RuleClose", under, hidden)


## Answer `i` (from 0) on the card (pass the card when two are up).
static func answer_event(t: SceneTree, i: int, under: Node = null) -> String:
	return await S.tap(t, "Event_%d" % i, under)


static func open_rule(t: SceneTree, i := 0, under: Node = null) -> String:
	return await S.tap(t, "EventRule_%d" % i, under)


static func close_rule(t: SceneTree) -> String:
	return await S.tap(t, "RuleClose")


# ---------------------------------------------------------------------------
# When I sim the week (SimOrdersSheet, "SimOrders"), from the hub or Coaching
# ---------------------------------------------------------------------------

static func sim_orders(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "SimOrders", under)


## One order's options, by order key; "" = the first.
static func sim_order_options(t: SceneTree, key := "", under: Node = null) -> Control:
	return S.find(t, _key("SimOrderOptions_", key), under)


static func sim_order_options_all(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "SimOrderOptions_*", under)


## An order's option button, e.g. ("questions", "ask").
static func sim_order(t: SceneTree, order: String, option: String, under: Node = null) -> Control:
	return S.find(t, "SimOrder_%s_%s" % [order, option], under)


## Turns to the order's page (its tab; a full PC has all three on show) and picks the option.
static func pick_sim_order(t: SceneTree, order: String, option: String) -> String:
	if S.find(t, "SimOrdersTab_" + order) != null:
		var why := await S.tap(t, "SimOrdersTab_" + order)
		if why != "":
			return why
	return await S.tap(t, "SimOrder_%s_%s" % [order, option])


static func close_sim_orders(t: SceneTree) -> String:
	return await S.tap(t, "SimOrdersDone")


# ---------------------------------------------------------------------------
# The season plan (SeasonPlanSheet), from the hub or Training
# ---------------------------------------------------------------------------

## The plan's line on the screen (it opens the sheet), its words and second line.
static func season_plan_line(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "SeasonPlanLine", under, hidden)


static func season_plan_words(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "SeasonPlanWords", under, hidden)


static func season_plan_sub(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "SeasonPlanSub", under, hidden)


static func season_plan(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "SeasonPlanSheet", under, hidden)


static func season_plan_sheet_words(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "SeasonPlanSheetWords", under, hidden)


static func season_line_chart(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "SeasonLineChart", under, hidden)


static func season_plan_department(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "SeasonPlanDepartment", under, hidden)


## The box of plans to pick from.
static func season_plans(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "SeasonPlans", under, hidden)


static func season_plan_note(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "SeasonPlanNote", under, hidden)


static func season_plan_close(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "SeasonPlanClose", under, hidden)


static func season_plan_confirm(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "SeasonPlanConfirm", under, hidden)


## A plan's row, what it gains and costs, and its pick button, by plan key; "" = the first.
static func plan_row(t: SceneTree, key := "", under: Node = null) -> Control:
	return S.find(t, _key("PlanRow_", key), under)


static func plan_effect(t: SceneTree, key := "", under: Node = null) -> Control:
	return S.find(t, _key("PlanEffect_", key), under)


static func plan_button(t: SceneTree, key := "", under: Node = null) -> Control:
	return S.find(t, _key("Plan_", key), under)


static func plan_buttons(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "Plan_*", under)


static func open_season_plan(t: SceneTree) -> String:
	return await S.tap(t, "SeasonPlanLine")


static func pick_plan(t: SceneTree, key: String) -> String:
	return await S.tap(t, "Plan_" + key)


static func confirm_season_plan(t: SceneTree) -> String:
	return await S.tap(t, "SeasonPlanConfirm")


static func close_season_plan(t: SceneTree) -> String:
	return await S.tap(t, "SeasonPlanClose")


# ---------------------------------------------------------------------------
# The training report (TrainingReportSheet), over the hub or from Training
# ---------------------------------------------------------------------------

## Training's link to the last report.
static func training_report_link(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "TrainingReportLink", under)


static func training_report(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "TrainingReportSheet", under)


static func training_report_close(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "TrainingReportClose", under)


## The note that every retrain slot is full.
static func report_retrain_full(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "ReportRetrainFull", under)


## A player's row on the report, by id; "" = the first.
static func report_row(t: SceneTree, id := "", under: Node = null) -> Control:
	return S.find(t, _key("Row_", id), under)


static func report_rows(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "Row_*", under)


## A row's name button (opens his profile), by id; "" = the first.
static func report_name(t: SceneTree, id := "", under: Node = null) -> Control:
	return S.find(t, _key("Name_", id), under)


## A row's ratings line (pass the row).
static func report_stats(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "Stats", under)


## A player's retrain box, by id; "" = the first.
static func retrain(t: SceneTree, id := "", under: Node = null) -> Control:
	return S.find(t, _key("Retrain_", id), under)


## A retrain box's "learn this" button, by key; "" = the first.
static func learn_go(t: SceneTree, key := "", under: Node = null) -> Control:
	return S.find(t, _key("LearnGo_", key), under)


static func learn_gos(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "LearnGo_*", under)


## The retrain box's way to Training's jobs.
static func report_jobs(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "Jobs", under)


static func open_training_report(t: SceneTree) -> String:
	return await S.tap(t, "TrainingReportLink")


static func close_training_report(t: SceneTree) -> String:
	return await S.tap(t, "TrainingReportClose")


# ---------------------------------------------------------------------------
# The rookie draft (RookieDraftSheet), over the hub or pre-season
# ---------------------------------------------------------------------------

static func rookie_draft(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "RookieDraft", under)


## A rookie's Pick, by player id; "" = the first.
static func rookie_pick_button(t: SceneTree, id := "", under: Node = null, hidden := false) -> Control:
	return S.find(t, _key("RookiePick_", id), under, hidden)


static func rookie_pick_buttons(t: SceneTree, under: Node = null, hidden := false) -> Array:
	return _all(t, "RookiePick_*", under, hidden)


static func rookie_pass_button(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "RookiePass", under, hidden)


static func rookie_pick(t: SceneTree, id: String) -> String:
	return await S.tap(t, "RookiePick_" + id)


static func rookie_pass(t: SceneTree) -> String:
	return await S.tap(t, "RookiePass")


# ---------------------------------------------------------------------------
# Before the national draft (DraftSpotsSheet, "DraftSpots")
# ---------------------------------------------------------------------------

static func draft_spots(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "DraftSpots", under, hidden)


## The sheet's lines: what the room says, the passing note, the rule.
static func draft_room_gate(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "DraftRoomGate", under, hidden)


static func draft_spots_passing(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "DraftSpotsPassing", under, hidden)


static func draft_spots_rule(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "DraftSpotsRule", under, hidden)


## The room's ways to make spots: Delist and Trade.
static func draft_room_delist(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "DraftRoomDelist", under, hidden)


static func draft_room_trade(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "DraftRoomTrade", under, hidden)


static func draft_spots_delist(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "DraftSpotsDelist", under)


static func draft_spots_start(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "DraftSpotsStart", under, hidden)


static func start_draft(t: SceneTree) -> String:
	return await S.tap(t, "DraftSpotsStart")


# ---------------------------------------------------------------------------
# The top-up list (TopUpSheet), over the hub or pre-season
# ---------------------------------------------------------------------------

static func top_up(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "TopUpSheet", under, hidden)


static func top_up_count(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "TopUpCount", under, hidden)


## A player's Sign, by id; "" = the first.
static func top_up_sign_button(t: SceneTree, id := "", under: Node = null, hidden := false) -> Control:
	return S.find(t, _key("TopUpSign_", id), under, hidden)


static func top_up_sign_buttons(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "TopUpSign_*", under)


static func top_up_done(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "TopUpDone", under, hidden)


static func top_up_sign(t: SceneTree, id: String) -> String:
	return await S.tap(t, "TopUpSign_" + id)


static func close_top_up(t: SceneTree) -> String:
	return await S.tap(t, "TopUpDone")


## The football word's rule sheet (a held word): entry `i`'s title
## (WordTitle_<i>), its rule `j` (WordRule_<i>_<j>), and Close (WordClose).
static func word_title(t: SceneTree, i: int, under: Node = null, hidden := false) -> Control:
	return S.find(t, "WordTitle_%d" % i, under, hidden)


static func word_rule(t: SceneTree, i: int, j: int, under: Node = null, hidden := false) -> Control:
	return S.find(t, "WordRule_%d_%d" % [i, j], under, hidden)


static func word_close(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "WordClose", under, hidden)


## One choice's note, gain and cost lines on event card `index`.
static func event_note(t: SceneTree, index: int, i: int, under: Node = null, hidden := false) -> Control:
	return S.find(t, "EventNote_%d_%d" % [index, i], under, hidden)


static func event_gain(t: SceneTree, index: int, i: int, under: Node = null, hidden := false) -> Control:
	return S.find(t, "EventGain_%d_%d" % [index, i], under, hidden)


static func event_cost(t: SceneTree, index: int, i: int, under: Node = null, hidden := false) -> Control:
	return S.find(t, "EventCost_%d_%d" % [index, i], under, hidden)


## Every top-three box on the screen (one per player card).
static func top_threes(t: SceneTree, under: Node = null, hidden := false) -> Array:
	return S.find_all(t, "TopThree", under, "Control", hidden)


## The gain and cost marks beside choice `choice` on event card `index`.
static func event_gain_mark(t: SceneTree, index: int, choice: int, under: Node = null, hidden := false) -> Control:
	return S.find(t, "EventGainMark_%d_%d" % [index, choice], under, hidden)


static func event_cost_mark(t: SceneTree, index: int, choice: int, under: Node = null, hidden := false) -> Control:
	return S.find(t, "EventCostMark_%d_%d" % [index, choice], under, hidden)


## Line `k` of what choice `choice` on event card `index` does (its icon, words and
## condition), and its whole sentence in the bubble.
static func event_stake(t: SceneTree, index: int, choice: int, k, under: Node = null, hidden := false) -> Control:
	return S.find(t, "EventStake_%d_%d_%s" % [index, choice, k], under, hidden)


static func event_stake_text(t: SceneTree, index: int, choice: int, k, under: Node = null, hidden := false) -> Control:
	return S.find(t, "EventStakeText_%d_%d_%s" % [index, choice, k], under, hidden)


## The target over a choice's lines: a tap opens its sentences ("why" bubble).
static func event_why(t: SceneTree, index: int, choice: int, under: Node = null, hidden := false) -> Button:
	return S.find(t, "EventWhy_%d_%d" % [index, choice], under, hidden) as Button


static func event_bubble(t: SceneTree, index: int, choice: int, under: Node = null, hidden := false) -> Control:
	return S.find(t, "EventBubble_%d_%d" % [index, choice], under, hidden)


## The rating grids and group headings sitting directly in the profile's
## ratings block (its own children only, hidden or not).
static func attr_grids_in(_t: SceneTree, block: Node) -> Array:
	return block.find_children("AttrGrid_*", "GridContainer", false, false)


static func attr_groups_in(_t: SceneTree, block: Node) -> Array:
	return block.find_children("AttrGroup_*", "Label", false, false)


## His condition on the profile sheet: `word` is Fatigue, Morale or Form (Sheet<word>_<id>).
static func profile_condition(t: SceneTree, word: String, id: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "Sheet%s_%s" % [word, id], under, hidden)


## The family line on the profile sheet (FamilyTies): "Brother of ...".
static func profile_family_ties(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "FamilyTies", under, hidden)


## A relative's name on the profile's family line, a button to his profile (FamilyTie_<i>).
static func profile_family_tie(t: SceneTree, i: int, under: Node = null, hidden := false) -> Control:
	return S.find(t, "FamilyTie_%d" % i, under, hidden)


## A stakes line under a council member's pitch: choice `index`, line `line` (EventPitchStake_<index>_<line>).
static func event_pitch_stake(t: SceneTree, index: int, line: int, under: Node = null, hidden := false) -> Control:
	return S.find(t, "EventPitchStake_%d_%d" % [index, line], under, hidden)

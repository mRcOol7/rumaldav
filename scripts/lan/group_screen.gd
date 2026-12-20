extends CanvasLayer

## Phase 7.1 Offline Group Multiplayer UI (2v2 - 5v5, default 3v3).
## Mirrors lan_screen.gd styling; supports English & Gujarati and safe-area layout.

const GroupNet = preload("res://scripts/lan/group_session.gd")
const QR = preload("res://scripts/lan/room_qr.gd")
const GOLD := Color("#ffcf40")
const BLUE := Color("#64ceff")
const NAVY := Color("#081d4a")
const BADGE_BLUE_PATH := "res://assets/ui/team_badge_blue.png"
const BADGE_GOLD_PATH := "res://assets/ui/team_badge_gold.png"
const TROPHY_MVP_PATH := "res://assets/ui/award_trophy_mvp.png"

var app
var net := GroupNet.new()
var safe_root := Control.new()
var shade := ColorRect.new()
var box: VBoxContainer
var page := ""
var gu := false
var player := ""
var pin: LineEdit
var address: LineEdit
var notice: Label
var nearby: VBoxContainer
var room_stamp := ""
var board: Label
var sub_board: Label
var prompt: Label
var call_banner: Label
var spectators_layer: Control
var reactions_bar: HBoxContainer
var cheers_layer: Control
var ping_label: Label
var call_badge_row: HBoxContainer
var _last_call_sfx_key := ""
var _tex_badge_blue: Texture2D
var _tex_badge_gold: Texture2D
var _tex_trophy_mvp: Texture2D
var previous_cd := 0
var scanner
var scanning := false

func setup(owner_app) -> void:
	app = owner_app
	layer = 46
	hide()
	add_child(net)
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color("#071b51ed")
	add_child(safe_root)
	safe_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	safe_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	net.changed.connect(_changed)
	net.failed.connect(_error)
	net.event.connect(_event)
	get_tree().on_request_permissions_result.connect(_permission)
	if ResourceLoader.exists(BADGE_BLUE_PATH):
		_tex_badge_blue = load(BADGE_BLUE_PATH) as Texture2D
	if ResourceLoader.exists(BADGE_GOLD_PATH):
		_tex_badge_gold = load(BADGE_GOLD_PATH) as Texture2D
	if ResourceLoader.exists(TROPHY_MVP_PATH):
		_tex_trophy_mvp = load(TROPHY_MVP_PATH) as Texture2D

func _make_team_badge(team: int, number: int, size_px := 36, pid := "") -> Control:
	var wrap := Control.new()
	wrap.custom_minimum_size = Vector2(size_px, size_px)
	wrap.size = Vector2(size_px, size_px)
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.set_meta("participant_id", pid)
	var tex := _tex_badge_blue if team == 0 else _tex_badge_gold
	if tex != null:
		var icon := TextureRect.new()
		icon.texture = tex
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		wrap.add_child(icon)
	var num := Label.new()
	num.text = str(number)
	num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	num.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	num.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	num.add_theme_font_override("font", UIThemeHelper.get_gujarati_bold())
	num.add_theme_font_size_override("font_size", maxi(13, int(round(size_px * 0.44))))
	num.add_theme_color_override("font_color", Color.WHITE if team == 0 else NAVY)
	if team == 0:
		num.add_theme_color_override("font_outline_color", Color("#041538"))
		num.add_theme_constant_override("outline_size", 2)
	else:
		num.add_theme_color_override("font_outline_color", Color(1.0, 0.96, 0.78, 0.85))
		num.add_theme_constant_override("outline_size", 1)
	num.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(num)
	return wrap

func t(en: String, gj: String) -> String:
	return gj if gu else en

func open() -> void:
	gu = app.data_store.settings.get("language", "en") == "gu"
	player = GroupNet.clean(str(app.data_store.profile.get("playerName", "Player")))
	if player.is_empty():
		player = "Player"
	app.menu_shell.show_screen(MenuShell.Screen.NONE, false)
	app._set_gameplay_active(false)
	show()
	_home()

func back() -> void:
	if page == "home":
		hide()
		app.menu_shell.show_screen(MenuShell.Screen.MODE_SELECT, false)
	else:
		_home()

func go_home() -> void:
	net.close()
	hide()
	app.menu_shell.show_screen(MenuShell.Screen.HOME, false)

func _clear(next: String) -> void:
	page = next
	scanning = false
	shade.visible = (page != "play")
	app.touch_layer.visible = (page == "play" and net.is_active_player())
	app.human_input.clear_inputs()
	for child in safe_root.get_children():
		safe_root.remove_child(child)
		child.queue_free()

func _row(parent: Control, sep := 12) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", sep)
	parent.add_child(row)
	return row

func _label(parent: Control, value: String, size := 22, color := Color.WHITE) -> Label:
	var label := UIThemeHelper.make_label(value, size, color, 2)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", UIThemeHelper.get_gujarati_bold())
	parent.add_child(label)
	return label

func _button(parent: Control, value: String, action: Callable, gold := false, width := 180, height := 52) -> Button:
	var b := UIThemeHelper.make_gold_button(value, Vector2(width, height), 20) if gold else UIThemeHelper.make_blue_button(value, Vector2(width, height), 19)
	b.add_theme_font_override("font", UIThemeHelper.get_gujarati_bold())
	b.pressed.connect(func():
		app.audio.play_sfx("ui_click")
		action.call())
	parent.add_child(b)
	return b

func _field(parent: Control, hint: String, secret := false) -> LineEdit:
	var f := LineEdit.new()
	f.placeholder_text = hint
	f.secret = secret
	f.max_length = 12 if secret else 26
	f.custom_minimum_size = Vector2(260, 50)
	f.add_theme_font_override("font", UIThemeHelper.get_gujarati_regular())
	f.add_theme_font_size_override("font_size", 19)
	f.add_theme_color_override("font_placeholder_color", Color("#ceddfd"))
	parent.add_child(f)
	return f

func _cycle(parent: Control, title: String, options: Array, initial: int) -> Button:
	var row := _row(parent, 8)
	var lbl := _label(row, title, 18)
	lbl.custom_minimum_size.x = 180
	var b := _button(row, "", func(): pass, false, 200, 44)
	var update := func(idx: int):
		b.set_meta("index", idx)
		b.text = "%s  >" % str(options[idx])
	update.call(initial)
	b.pressed.connect(func(): update.call((int(b.get_meta("index")) + 1) % options.size()))
	return b

func _page(next: String, title: String) -> void:
	_clear(next)
	var center := CenterContainer.new()
	safe_root.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box = VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	center.add_child(box)
	_label(box, title, 34, GOLD)

func _arena_label(id: String) -> String:
	var idx := ArenaRenderer.ARENA_IDS.find(id)
	if idx < 0:
		return id
	return str(ArenaRenderer.ARENA_LABELS[id]) if not gu else ["શાળા", "ગામ", "સોસાયટી", "બીચ", "ચોમાસું", "સ્ટેડિયમ"][idx]

func _home(message := "") -> void:
	net.close()
	app.arena_renderer.opponent_label = "CPU"
	app._apply_character_selection()
	app._apply_arena_selection()
	_page("home", t("Group Multiplayer (2v2 – 5v5)", "ગ્રુપ મલ્ટિપ્લેયર (2v2 – 5v5)"))
	_label(box, t("Local Wi-Fi or hotspot • No internet needed", "સ્થાનિક Wi-Fi કે હોટસ્પોટ • ઇન્ટરનેટ જરૂરી નથી"), 20)
	var row := _row(box)
	_button(row, t("Create Group Room", "ગ્રુપ રૂમ બનાવો"), _create, true, 300, 56)
	_button(row, t("Join Group Room", "ગ્રુપ રૂમમાં જોડાઓ"), _join, false, 300, 56)
	if message != "":
		_label(box, message, 20, GOLD)
	elif GroupNet.addresses().is_empty():
		_label(box, t("No local IPv4 address found", "સ્થાનિક IP મળ્યું નથી"), 19, GOLD)
	_button(_row(box), t("Back", "પાછા"), back)

func _create() -> void:
	_page("create", t("Create Group Room", "ગ્રુપ રૂમ બનાવો"))
	var row := _row(box)
	var title := _field(row, t("Room name", "રૂમનું નામ"))
	title.max_length = 16
	pin = _field(row, t("Optional PIN", "વૈકલ્પિક PIN"), true)

	var grid := HBoxContainer.new()
	grid.alignment = BoxContainer.ALIGNMENT_CENTER
	grid.add_theme_constant_override("separation", 24)
	box.add_child(grid)
	var left_col := VBoxContainer.new()
	left_col.add_theme_constant_override("separation", 6)
	var right_col := VBoxContainer.new()
	right_col.add_theme_constant_override("separation", 6)
	grid.add_child(left_col)
	grid.add_child(right_col)

	var sizes := [2, 3, 4, 5]
	var size_btn := _cycle(left_col, t("Team size", "ટીમનું કદ"), ["2v2 (4)", "3v3 (6)", "4v4 (8)", "5v5 (10)"], 1)
	var cycles := [1, 2, 3, 4]
	var cycle_btn := _cycle(left_col, t("Cycles", "સાયકલ"), [1, 2, 3, 4], 2)
	var durs := [10, 15, 20, 30]
	var dur_btn := _cycle(left_col, t("Round sec", "રાઉન્ડ સેકન્ડ"), ["10 s", "15 s", "20 s", "30 s"], 1)
	var arenas := ArenaRenderer.ARENA_IDS
	var arena_btn := _cycle(right_col, t("Arena", "મેદાન"), arenas.map(_arena_label), maxi(0, arenas.find(app.data_store.profile.get("selectedArena", "school"))))
	var auto_btn := _cycle(right_col, t("Auto balance", "સંતુલન"), [t("ON", "ચાલુ"), t("OFF", "બંધ")], 0)
	var bot_btn := _cycle(right_col, t("Allow bots", "બોટ મંજૂર"), [t("YES", "હા"), t("NO", "ના")], 0)
	var react_btn := _cycle(right_col, t("Reactions", "પ્રતિક્રિયા"), [t("ON", "ચાલુ"), t("OFF", "બંધ")], 0)

	row = _row(box)
	_button(row, t("Back", "પાછા"), back)
	_button(row, t("Create", "બનાવો"), func():
		net.create(player, title.text if not title.text.strip_edges().is_empty() else player,
			arenas[arena_btn.get_meta("index")], sizes[size_btn.get_meta("index")],
			cycles[cycle_btn.get_meta("index")], pin.text, {
				"seconds": durs[dur_btn.get_meta("index")],
				"auto_balance": int(auto_btn.get_meta("index")) == 0,
				"allow_bots": int(bot_btn.get_meta("index")) == 0,
				"allow_reactions": int(react_btn.get_meta("index")) == 0,
			}), true)

func _join() -> void:
	_page("join", t("Join Group Room", "ગ્રુપ રૂમમાં જોડાઓ"))
	var row := _row(box)
	address = _field(row, t("Host IP or room code", "હોસ્ટ IP અથવા કોડ"))
	pin = _field(row, t("PIN if required", "જરૂર હોય તો PIN"), true)
	_button(row, t("Join", "જોડાઓ"), _connect_room, true, 140)
	notice = _label(box, t("Enter host IP if room is not listed", "રૂમ ન દેખાય તો હોસ્ટનો IP દાખલ કરો"), 18)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(960, 200)
	box.add_child(scroll)
	nearby = VBoxContainer.new()
	nearby.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(nearby)
	row = _row(box)
	_button(row, t("Back", "પાછા"), back)
	_button(row, t("Refresh", "ફરી શોધો"), net.refresh)
	if OS.get_name() == "Android":
		_button(row, t("Scan QR", "QR સ્કેન કરો"), _scan)
	room_stamp = "start"
	net.search()

func _scan() -> void:
	if OS.request_permission("CAMERA"):
		_permission("CAMERA", true)

func _permission(permission: String, granted: bool) -> void:
	if page != "join" or not permission.ends_with("CAMERA") or scanning:
		return
	if granted and Engine.has_singleton("AndroidRuntime") and Engine.has_singleton("JavaClassWrapper"):
		scanner = Engine.get_singleton("JavaClassWrapper").wrap("com.rumaldav.lan.RoomScanner")
		if scanner:
			scanning = true
			scanner.open(Engine.get_singleton("AndroidRuntime").getActivity())
			return
	notice.text = t("Camera unavailable. Enter the IP.", "કેમેરા ઉપલબ્ધ નથી. IP દાખલ કરો.")

func _connect_room() -> void:
	var val := address.text.strip_edges().to_upper()
	if val.begins_with("RD7G:"):
		var parts := val.split(":")
		if parts.size() >= 3 and GroupNet.local_ip(parts[1]):
			net.join(parts[1], player, pin.text, parts[2])
			return
	if net.rooms.has(val):
		net.join(net.rooms[val]["ip"], player, pin.text, val)
	elif GroupNet.local_ip(val):
		net.join(val, player, pin.text)
	else:
		notice.text = t("Use a discovered code or local IPv4", "મળેલો કોડ અથવા સ્થાનિક IP વાપરો")

func _list() -> void:
	var stamp := str(net.rooms)
	if stamp == room_stamp:
		return
	room_stamp = stamp
	for b in nearby.get_children():
		nearby.remove_child(b)
		b.queue_free()
	for code in net.rooms:
		var r: Dictionary = net.rooms[code]
		var total: int = int(r["team_size"]) * 2
		var line := "%s  |  %dv%d  |  %d/%d  |  %s  |  %s  |  %d ms %s" % [
			r["name"], r["team_size"], r["team_size"], r["count"], total,
			_arena_label(r["arena"]), code, r["ms"], "PIN" if r["locked"] else ""
		]
		var btn := _button(nearby, line, func(): net.join(r["ip"], player, pin.text, code), false, 900, 48)
		btn.disabled = bool(r["playing"]) or int(r["count"]) >= total

func _error(reason: String) -> void:
	var msgs := {
		"pin": t("Incorrect PIN", "ખોટો PIN"),
		"host": t("Host disconnected", "હોસ્ટનું જોડાણ તૂટ્યું"),
		"full": t("Room full or playing", "રૂમ ભરેલ છે અથવા રમત ચાલુ છે"),
		"version": t("Version or code mismatch", "વર્ઝન અથવા કોડ મેળ ખાતો નથી"),
		"timeout": t("Connection timed out", "જોડાણ નિષ્ફળ ગયું"),
	}
	_home(msgs.get(reason, t("Local network unavailable", "સ્થાનિક નેટવર્ક ઉપલબ્ધ નથી")))

func _changed() -> void:
	match net.state:
		GroupNet.State.CONNECTING:
			_page("connecting", t("Joining group room…", "ગ્રુપ રૂમમાં જોડાઈ રહ્યા છીએ…"))
			_label(box, net.address)
			_button(_row(box), t("Cancel", "રદ કરો"), back)
		GroupNet.State.LOBBY:
			_lobby()
		GroupNet.State.PLAY:
			_play()
		GroupNet.State.RESULT:
			_result()

func _lobby() -> void:
	var c := net.config
	var ts: int = int(c.get("team_size", 3))
	var total := ts * 2
	_page("lobby", "%s  •  %dv%d  •  %s" % [c.get("title", "Group"), ts, ts, c.get("code", "")])
	_label(box, "%s  •  %d %s (%d %s)  •  %d s  •  %d/%d" % [
		_arena_label(str(c.get("arena", "school"))),
		int(c.get("cycles", 3)), t("cycles", "સાયકલ"),
		ts * int(c.get("cycles", 3)), t("rounds", "રાઉન્ડ"),
		int(c.get("seconds", 15)),
		net.filled_count(), total,
	], 18, GOLD)
	ping_label = _label(box, t("Waiting for players…", "ખેલાડીઓની રાહ…"), 15, Color("#ceddfd"))

	var main_row := _row(box, 20)
	var ips := GroupNet.addresses()
	if net.host and ips.size() > 0:
		var qr_col := VBoxContainer.new()
		qr_col.alignment = BoxContainer.ALIGNMENT_CENTER
		main_row.add_child(qr_col)
		var qr := TextureRect.new()
		qr.texture = ImageTexture.create_from_image(QR.image("RD7G:%s:%s" % [ips[0], c.get("code", "")]))
		qr.custom_minimum_size = Vector2(140, 140)
		qr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		qr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		qr_col.add_child(qr)
		_label(qr_col, ips[0], 16, GOLD)

	for team in range(2):
		var col := VBoxContainer.new()
		col.custom_minimum_size.x = 320
		col.add_theme_constant_override("separation", 5)
		main_row.add_child(col)
		_label(col, t("TEAM BLUE", "ટીમ વાદળી") if team == 0 else t("TEAM GOLD", "ટીમ સોનેરી"), 22, BLUE if team == 0 else GOLD)
		for s in net.slots:
			if int(s["team"]) != team:
				continue
			var pid := int(s["peer_id"])
			var sname := str(s["name"]) if pid != -2 else t("(empty)", "(ખાલી)")
			var badge_txt := " [BOT]" if bool(s["is_bot"]) else (" [READY]" if bool(s["ready"]) else (" [DC]" if pid > 0 and not bool(s["connected"]) else ""))
			var row_col := Color.WHITE if pid != -2 else Color(0.68, 0.75, 0.88)
			var slot_row := HBoxContainer.new()
			slot_row.alignment = BoxContainer.ALIGNMENT_BEGIN
			slot_row.add_theme_constant_override("separation", 8)
			col.add_child(slot_row)
			slot_row.add_child(_make_team_badge(team, int(s["number"]), 32, str(s.get("participant_id", ""))))
			var nl := _label(slot_row, "%s%s" % [sname, badge_txt], 17, row_col)
			nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT

	var actions := _row(box, 10)
	_button(actions, t("Close Room", "રૂમ બંધ") if net.host else t("Leave", "બહાર"), back, false, 140, 48)
	_button(actions, t("Switch Team", "ટીમ બદલો"), func(): net.switch_team(net.my_slot()), false, 160, 48)
	var my_rdy := bool(net.slots[net.my_slot()]["ready"]) if net.my_slot() < net.slots.size() else false
	_button(actions, t("Unready", "રદ") if my_rdy else t("Ready", "તૈયાર"), net.toggle_ready, false, 130, 48)
	if net.host:
		if bool(c.get("allow_bots", true)):
			_button(actions, t("Fill Bots", "બોટ ઉમેરો"), net.fill_empty_with_bots, false, 135, 48)
			_button(actions, t("Clear Bots", "બોટ હટાવો"), net.clear_bots, false, 135, 48)
		var start_btn := _button(actions, t("Start", "શરૂ કરો"), net.start, true, 150, 48)
		start_btn.disabled = not net.can_start()

func _play() -> void:
	_clear("play")
	previous_cd = 0
	_last_call_sfx_key = ""
	app.runner_a_view.set_participant("aarav")
	app.runner_b_view.set_participant("kavya")
	app.arena_renderer.set_player_is_blue(true)
	app.arena_renderer.opponent_label = "GOLD"
	app.arena_renderer.set_practice_target(Vector2(-1, -1))
	app.arena_renderer.load_arena(str(net.config.get("arena", "school")))
	var wet: bool = str(net.config.get("arena", "school")) == "monsoon"
	app.runner_a_view.is_wet_arena = wet
	app.runner_b_view.is_wet_arena = wet

	# Top team scoreboard bar
	var bar := ColorRect.new()
	safe_root.add_child(bar)
	bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	bar.offset_bottom = 104
	bar.color = Color("#061849dd")
	var row := _row(bar, 10)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 2)
	row.add_child(col)
	board = _label(col, "", 22)
	sub_board = _label(col, "", 16, Color("#d4e4ff"))
	prompt = _label(col, "", 18, GOLD)
	if net.host:
		var bot_btn := _button(row, t("Use Bot", "બોટ મૂકો"), net.replace_disconnected_with_bot, true, 120, 44)
		bot_btn.visible = (net.deadline > 0)
	_button(row, t("Leave", "બહાર"), back, false, 110, 44)

	# Big number announcement banner
	call_banner = _label(safe_root, "", 46, GOLD)
	call_banner.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	call_banner.offset_left = -360
	call_banner.offset_right = 360
	call_banner.offset_top = -54
	call_banner.offset_bottom = 68
	call_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE

	call_badge_row = HBoxContainer.new()
	call_badge_row.alignment = BoxContainer.ALIGNMENT_CENTER
	call_badge_row.add_theme_constant_override("separation", 24)
	call_badge_row.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	call_badge_row.offset_left = -180
	call_badge_row.offset_right = 180
	call_badge_row.offset_top = -130
	call_badge_row.offset_bottom = -62
	call_badge_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	safe_root.add_child(call_badge_row)

	# Waiting players behind home lines
	spectators_layer = Control.new()
	spectators_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	spectators_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	safe_root.add_child(spectators_layer)

	# Floating cheers layer
	cheers_layer = Control.new()
	cheers_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cheers_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	safe_root.add_child(cheers_layer)

	# Spectator reaction bar (only visible to waiting players when enabled)
	reactions_bar = HBoxContainer.new()
	reactions_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	reactions_bar.add_theme_constant_override("separation", 8)
	reactions_bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	reactions_bar.offset_top = -68
	reactions_bar.offset_bottom = -12
	safe_root.add_child(reactions_bar)
	for i in range(GroupNet.REACTION_EMOJIS.size()):
		var emoji: String = GroupNet.REACTION_EMOJIS[i]
		_button(reactions_bar, emoji, func(): net.send_reaction(i), false, 64, 48)
	_rebuild_spectators()

func _rebuild_spectators() -> void:
	if spectators_layer == null:
		return
	for ch in spectators_layer.get_children():
		ch.queue_free()
	if call_badge_row != null:
		for ch in call_badge_row.get_children():
			ch.queue_free()
		if net.active_number > 0:
			var bid := str(net.slots[net.active_slot_blue].get("participant_id", "")) if net.active_slot_blue >= 0 and net.active_slot_blue < net.slots.size() else ""
			var gid := str(net.slots[net.active_slot_gold].get("participant_id", "")) if net.active_slot_gold >= 0 and net.active_slot_gold < net.slots.size() else ""
			call_badge_row.add_child(_make_team_badge(0, net.active_number, 64, bid))
			call_badge_row.add_child(_make_team_badge(1, net.active_number, 64, gid))
	for team in range(2):
		var waiting: Array[Dictionary] = []
		for s in net.slots:
			var idx := int(s["slot"])
			if int(s["team"]) == team and idx != net.active_slot_blue and idx != net.active_slot_gold:
				waiting.append(s)
		var x_pos: float = 12.0 if team == 0 else 1106.0
		var y_pos: float = 136.0
		for s in waiting:
			var item := HBoxContainer.new()
			item.add_theme_constant_override("separation", 5)
			item.position = Vector2(x_pos, y_pos)
			item.mouse_filter = Control.MOUSE_FILTER_IGNORE
			item.add_child(_make_team_badge(team, int(s["number"]), 28, str(s.get("participant_id", ""))))
			var dc := " [DC]" if (int(s["peer_id"]) > 0 and not bool(s["connected"])) else ""
			var lbl := _label(item, "%s%s" % [str(s["name"]).left(8), dc], 13, BLUE if team == 0 else GOLD)
			lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			spectators_layer.add_child(item)
			y_pos += 34.0

func _spawn_cheer(info: Dictionary) -> void:
	if cheers_layer == null:
		return
	var team := int(info.get("team", 0))
	var txt := "%s %s" % [str(info.get("emoji", "👏")), str(info.get("name", "")).left(8)]
	var lbl := _label(cheers_layer, txt, 24, BLUE if team == 0 else GOLD)
	lbl.position = Vector2(80.0 if team == 0 else 960.0, 480.0)
	var tw := create_tween()
	tw.tween_property(lbl, "position:y", 280.0, 1.4)
	tw.parallel().tween_property(lbl, "modulate:a", 0.0, 1.4)
	tw.tween_callback(lbl.queue_free)

func _result() -> void:
	var b := int(net.team_scores[0])
	var g := int(net.team_scores[1])
	var title := t("DRAW!", "બરાબર!") if b == g else (t("TEAM BLUE WINS!", "ટીમ વાદળી જીતી!") if b > g else t("TEAM GOLD WINS!", "ટીમ સોનેરી જીતી!"))
	_page("result", title)
	var reg_info := ("  |  %s %d–%d" % [t("Reg:", "નિયમિત:"), net.regulation_scores[0], net.regulation_scores[1]]) if net.sudden_death else ""
	_label(box, "%s %d  –  %d %s%s  •  %.1fs" % [
		t("BLUE", "વાદળી"), b, g, t("GOLD", "સોનેરી"), reg_info, net.match_duration_sec
	], 24, GOLD)

	# Awards row with MVP Trophy (only when eligible human winner exists)
	var awards := net.compute_awards()
	if not awards["mvp"].is_empty():
		var mvp_row := _row(box, 10)
		if _tex_trophy_mvp != null:
			var trophy := TextureRect.new()
			trophy.texture = _tex_trophy_mvp
			trophy.custom_minimum_size = Vector2(54, 54)
			trophy.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			trophy.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			trophy.mouse_filter = Control.MOUSE_FILTER_IGNORE
			mvp_row.add_child(trophy)
		_label(mvp_row, "%s: %s" % [t("MVP", "MVP"), ", ".join(awards["mvp"])], 20, GOLD)
	else:
		_label(box, t("MVP: No eligible human scorer", "MVP: કોઈ લાયક માનવ સ્કોરર નથી"), 16, Color("#ceddfd"))
	var award_parts: Array[String] = []
	if not awards["best_escaper"].is_empty():
		award_parts.append("%s: %s" % [t("Escaper", "બચાવ"), ", ".join(awards["best_escaper"])])
	if not awards["best_catcher"].is_empty():
		award_parts.append("%s: %s" % [t("Catcher", "પકડ"), ", ".join(awards["best_catcher"])])
	if not awards["fastest_escape"].is_empty():
		award_parts.append("%s: %s" % [t("Fastest", "ઝડપી"), ", ".join(awards["fastest_escape"])])
	if not awards["longest_streak"].is_empty():
		award_parts.append("%s: %s" % [t("Streak", "સ્ટ્રીક"), ", ".join(awards["longest_streak"])])
	if not award_parts.is_empty():
		_label(box, "  •  ".join(award_parts), 15, Color("#ffe99a"))

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(960, 210)
	box.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	_label(list, "TEAM#  NAME             T   G   ESC  TAG  MISS  W-L-D  PTS", 14, Color("#ceddfd"))
	for s in net.slots:
		var team_txt := "B" if int(s["team"]) == 0 else "G"
		var bot_txt := "*" if bool(s["is_bot"]) else ""
		var nm := (str(s["name"]) + bot_txt).left(14)
		var line := "%s#%d    %-14s  %2d  %2d   %2d   %2d   %2d   %d-%d-%d   %2d" % [
			team_txt, int(s["number"]), nm,
			int(s.get("rounds_played", 0)), int(s.get("grabs", 0)),
			int(s.get("escapes", 0)), int(s.get("catches", 0)),
			int(s.get("missed_grabs", 0)),
			int(s.get("wins", 0)), int(s.get("losses", 0)), int(s.get("draws", 0)),
			int(s.get("points_contributed", 0)),
		]
		_label(list, line, 15, BLUE if int(s["team"]) == 0 else GOLD)

	var row := _row(box, 10)
	_button(row, t("Return to Lobby", "લોબીમાં પાછા"), net.return_to_lobby, true, 190, 48)
	_button(row, t("Leave Room", "રૂમ છોડો"), back, false, 150, 48)
	_button(row, t("Home", "હોમ"), go_home, false, 130, 48)

func _event(kind: String, info: Dictionary) -> void:
	match kind:
		"call":
			_rebuild_spectators()
			var rid := int(info.get("round_id", net.round_id))
			if rid <= 0:
				rid = int(info.get("round", net.round_number))
			var sfx_key := "%s|%d|%d" % [net.match_id, net.phase, rid]
			if net.deadline == 0 and net.active_number > 0 and sfx_key != _last_call_sfx_key:
				_last_call_sfx_key = sfx_key
				app.audio.play_sfx("number_call", 250)
		"react":
			_spawn_cheer(info)
		"go":
			app.human_input.on_contest_started()
			app.audio.play_sfx("whistle_go")
		"grab":
			app.audio.play_sfx("rumal_grab")
			app.rumal_view.trigger_pickup_pop()
			if net.is_active_player():
				app.audio.vibrate(35)
		"round":
			var tag := (net.round_reason == MatchTypes.RoundReason.TAG)
			app.audio.play_sfx("tag_pop" if tag else "escape_cheer")
			app.audio.vibrate(55)

func _physics_process(_dt: float) -> void:
	if net.state != GroupNet.State.PLAY:
		return
	var cmd := MatchTypes.PlayerIntent.new()
	if net.is_active_player():
		cmd = app.human_input.get_intent(net.sim.get_snapshot(), net.my_side())
	net.step(cmd)

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED and net.state == GroupNet.State.PLAY and not net.host:
		net._on_connection_lost(1)

func _process(dt: float) -> void:
	if not visible:
		return
	if page == "join":
		_list()
		if scanning and scanner:
			var value := str(scanner.take())
			if value != "":
				scanning = false
				if value.begins_with("RD7G:"):
					address.text = value
					_connect_room()
				else:
					notice.text = t("Scan cancelled. Enter IP or retry.", "સ્કેન રદ થયું. IP દાખલ કરો.")
	elif page == "lobby" and ping_label:
		ping_label.text = ("%d ms  •  %s" % [net.latency, t("Connected", "જોડાયેલ")]) if net.latency >= 0 else t("Local room ready", "સ્થાનિક રૂમ તૈયાર")
	elif page == "play":
		_render(dt)

func _render(dt: float) -> void:
	var snap := net.display_snapshot(dt)
	app.arena_renderer.set_side_a(MatchTypes.Side.LEFT)
	app.arena_renderer.update_snapshot(snap, dt)
	app.runner_a_view.apply_snapshot(snap.get_runner(MatchTypes.Side.LEFT), snap.carrier_side, snap.tag_eligible, dt)
	app.runner_b_view.apply_snapshot(snap.get_runner(MatchTypes.Side.RIGHT), snap.carrier_side, snap.tag_eligible, dt)
	var hand := Vector2.ZERO
	if snap.carrier_side == MatchTypes.Side.LEFT:
		hand = app.runner_a_view.get_hand_global_position()
	elif snap.carrier_side == MatchTypes.Side.RIGHT:
		hand = app.runner_b_view.get_hand_global_position()
	app.rumal_view.apply_snapshot(snap, hand, dt)

	var can_control := net.is_active_player()
	app.touch_layer.visible = can_control
	if reactions_bar:
		reactions_bar.visible = (not can_control) and bool(net.config.get("allow_reactions", true))
	if can_control:
		var me := snap.get_runner(net.my_side())
		if me != null:
			if me.miss_cooldown_ticks > previous_cd:
				app.audio.play_sfx("grab_miss")
			previous_cd = me.miss_cooldown_ticks
			app.grab_button.set_visual_state(me.in_grab_range and previous_cd == 0, float(previous_cd) / net.sim.tuning.miss_cooldown_ticks)

	var blue_name := str(net.slots[net.active_slot_blue]["name"]) if net.active_slot_blue >= 0 and net.active_slot_blue < net.slots.size() else "Blue"
	var gold_name := str(net.slots[net.active_slot_gold]["name"]) if net.active_slot_gold >= 0 and net.active_slot_gold < net.slots.size() else "Gold"
	var sd_tag := ("  •  SD %d/%d" % [net.sudden_death_attempt, GroupNet.MAX_SUDDEN_DEATH]) if net.sudden_death else ""
	board.text = "%s %d – %d %s   |   #%d   |   C%d  R%d/%d%s   |   %02d s" % [
		t("BLUE", "વાદળી"), net.team_scores[0], net.team_scores[1], t("GOLD", "સોનેરી"),
		net.active_number, net.cycle_number, mini(net.round_number, net.regulation_rounds),
		net.regulation_rounds, sd_tag, ceili(snap.ticks_remaining / 60.0)
	]
	var next_txt := ("#%d" % net.next_number) if net.next_number > 0 else "—"
	var ping_txt := ("%d ms" % net.latency) if net.latency >= 0 else "LAN"
	sub_board.text = "%s vs %s  •  %s #%d  •  %s %s  •  %s" % [
		blue_name, gold_name, t("You", "તમે"), net.my_number(), t("Next", "આગળ"), next_txt, ping_txt
	]

	if net.deadline > 0:
		if call_badge_row != null:
			call_badge_row.visible = false
		prompt.text = "%s  %d s" % [t("Active player disconnected…", "ખેલાડીનું જોડાણ તૂટ્યું…"), ceili((net.deadline - Time.get_ticks_msec()) / 1000.0)]
		call_banner.text = ""
	elif net.phase == GroupNet.Phase.COUNTDOWN:
		if call_badge_row != null:
			call_badge_row.visible = true
		prompt.text = t("Get ready!", "તૈયાર થઈ જાઓ!") if can_control else t("Spectating live match", "લાઈવ મેચ જુઓ")
		call_banner.text = "%s %d\n%s vs %s  •  %d" % [
			t("NUMBER", "નંબર"), net.active_number, blue_name, gold_name, ceili(net.countdown_ticks / 60.0)
		]
	elif net.phase == GroupNet.Phase.ROUND_RESULT:
		if call_badge_row != null:
			call_badge_row.visible = false
		var wt := t("Time up!", "સમય પૂરો!") if net.round_winner_team < 0 else (t("BLUE +1!", "વાદળી +1!") if net.round_winner_team == 0 else t("GOLD +1!", "સોનેરી +1!"))
		prompt.text = wt
		call_banner.text = wt
	else:
		if call_badge_row != null:
			call_badge_row.visible = false
		call_banner.text = ""
		if not can_control:
			prompt.text = t("Spectating #%d (%s vs %s)", "લાઈવ જુઓ #%d (%s vs %s)") % [net.active_number, blue_name, gold_name]
		elif snap.carrier_side == -1:
			prompt.text = t("Grab the rumal!", "રૂમાલ ઉપાડો!")
		else:
			prompt.text = t("Run home!", "ઘરે દોડો!") if net.my_side() == snap.carrier_side else t("Tag the runner!", "પકડો!")

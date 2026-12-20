extends CanvasLayer

const Net = preload("res://scripts/lan/session.gd")
const QR = preload("res://scripts/lan/room_qr.gd")
const GOLD := Color("#ffcf40")
var app
var net := Net.new()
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
var ping: Label
var board: Label
var prompt: Label
var scanner
var scanning := false
var last_result := ""
var previous_cd := 0

func setup(owner_app) -> void:
	app = owner_app
	layer = 45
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

func t(en: String, gj: String) -> String:
	return gj if gu else en

func open() -> void:
	gu = app.data_store.settings.get("language","en") == "gu"
	player = Net.clean(str(app.data_store.profile.get("playerName","Player")))
	if player.is_empty():
		player = "Player"
	app.menu_shell.show_screen(MenuShell.Screen.NONE,false)
	app._set_gameplay_active(false)
	show()
	_home()

func back() -> void:
	if page == "home":
		hide()
		app.menu_shell.show_screen(MenuShell.Screen.MODE_SELECT,false)
	else:
		_home()

func _clear(next: String) -> void:
	page = next
	scanning = false
	shade.visible = page != "play"
	app.touch_layer.visible = page == "play" and not net.deadline
	app.human_input.clear_inputs()
	for child in safe_root.get_children():
		safe_root.remove_child(child)
		child.queue_free()

func _row(parent: Control) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation",16)
	parent.add_child(row)
	return row

func _label(parent: Control, value: String, size := 24, color := Color.WHITE) -> Label:
	var label := UIThemeHelper.make_label(value,size,color,2)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font",UIThemeHelper.get_gujarati_bold())
	parent.add_child(label)
	return label

func _button(parent: Control, value: String, action: Callable, gold := false, width := 195) -> Button:
	var dims := Vector2(width,62)
	var b := UIThemeHelper.make_gold_button(value,dims,24) if gold else UIThemeHelper.make_blue_button(value,dims,23)
	b.add_theme_font_override("font",UIThemeHelper.get_gujarati_bold())
	b.pressed.connect(func():
		app.audio.play_sfx("ui_click")
		action.call())
	parent.add_child(b)
	return b

func _field(parent: Control, hint: String, secret := false) -> LineEdit:
	var f := LineEdit.new()
	f.placeholder_text = hint
	f.secret = secret
	f.max_length = 12 if secret else 30
	f.custom_minimum_size = Vector2(305,60)
	f.add_theme_font_override("font",UIThemeHelper.get_gujarati_regular())
	f.add_theme_font_size_override("font_size",23)
	f.add_theme_color_override("font_placeholder_color",Color("#ceddfd"))
	parent.add_child(f)
	return f

func _page(next: String, title: String) -> void:
	_clear(next)
	var center := CenterContainer.new()
	safe_root.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box = VBoxContainer.new()
	box.add_theme_constant_override("separation",14)
	center.add_child(box)
	_label(box,title,40,GOLD)

func _home(message := "") -> void:
	net.close()
	app.arena_renderer.opponent_label = "CPU"
	app._apply_character_selection()
	app._apply_arena_selection()
	_page("home",t("Local Multiplayer","સ્થાનિક મલ્ટિપ્લેયર"))
	_label(box,t("Connect both phones to the same Wi-Fi or hotspot","બંને ફોન એક જ Wi-Fi કે હોટસ્પોટ પર જોડો"))
	var row := _row(box)
	_button(row,t("Create room","રૂમ બનાવો"),_create,true,240)
	_button(row,t("Join room","રૂમમાં જોડાઓ"),_join,false,240)
	_button(row,t("Group (2v2–5v5)","ગ્રુપ (2v2–5v5)"),func():
		hide()
		app.group.open(),false,260)
	if message != "":
		_label(box,message,23,GOLD)
	elif Net.addresses().is_empty():
		_label(box,t("No local IPv4 address found","સ્થાનિક IP મળ્યું નથી"),23,GOLD)
	_button(_row(box),t("Back","પાછા"),back)

func _arena(id: String) -> String:
	return str(ArenaRenderer.ARENA_LABELS[id]) if not gu else ["શાળા","ગામ","સોસાયટી","બીચ","ચોમાસું","સ્ટેડિયમ"][ArenaRenderer.ARENA_IDS.find(id)]

func _cycle(title: String, options: Array, initial: int) -> Button:
	var row := _row(box)
	_label(row,title).custom_minimum_size.x = 305
	var b := _button(row,"",func(): pass,false,305)
	var update := func(idx: int):
		b.set_meta("index",idx)
		b.text = "%s   >" % options[idx]
	update.call(initial)
	b.pressed.connect(func(): update.call((int(b.get_meta("index"))+1)%options.size()))
	return b

func _create() -> void:
	_page("create",t("Create room","રૂમ બનાવો"))
	var row := _row(box)
	var title := _field(row,t("Room name","રૂમનું નામ"))
	title.max_length = 18
	pin = _field(row,t("Optional PIN","વૈકલ્પિક PIN"),true)
	var arenas := ArenaRenderer.ARENA_IDS
	var arena := _cycle(t("Arena","મેદાન"),arenas.map(_arena),maxi(0,arenas.find(app.data_store.profile.get("selectedArena","school"))))
	var points := _cycle(t("First to","જીત માટે ગુણ"),[1,3,5],1)
	var duration := _cycle(t("Round seconds","રાઉન્ડ સેકન્ડ"),[10,15,20,30],1)
	row = _row(box)
	_button(row,t("Back","પાછા"),back)
	_button(row,t("Create","બનાવો"),func():
		net.create(player,title.text if not title.text.strip_edges().is_empty() else player,arenas[arena.get_meta("index")],
			[1,3,5][points.get_meta("index")],[10,15,20,30][duration.get_meta("index")],pin.text,app.data_store.profile.get("selectedCharacter","aarav")),true)

func _join() -> void:
	_page("join",t("Nearby rooms","નજીકના રૂમ"))
	var row := _row(box)
	address = _field(row,t("Local IP or room code","સ્થાનિક IP અથવા કોડ"))
	pin = _field(row,t("PIN if required","જરૂર હોય તો PIN"),true)
	_button(row,t("Join","જોડાઓ"),_connect_room,true)
	notice = _label(box,t("If discovery fails, enter the host IP","રૂમ ન મળે તો હોસ્ટનો IP દાખલ કરો"),21)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(1060,240)
	box.add_child(scroll)
	nearby = VBoxContainer.new()
	nearby.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(nearby)
	row = _row(box)
	_button(row,t("Back","પાછા"),back)
	_button(row,t("Refresh","ફરી શોધો"),net.refresh)
	if OS.has_feature("android"):
		_button(row,t("Scan QR","QR સ્કેન કરો"),_scan)
	room_stamp = "start"
	net.search()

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
		var line := "%s  |  %s  |  %s  |  %s  |  %s ms  |  %s %s" % [r.name.left(13),r.player.left(12),_arena(r.arena),code,r.ms,
			t("Full 2/2","ભરેલ 2/2") if r.full else t("Open 1/2","ખાલી 1/2"),"PIN" if r.locked else ""]
		var button := _button(nearby,line,func(): net.join(r.ip,player,pin.text,code))
		button.disabled = r.full
		button.clip_text = true
		button.add_theme_font_size_override("font_size",20)

func _connect_room() -> void:
	var value := address.text.strip_edges().to_upper()
	var fields := value.split(":")
	if fields.size() == 3 and fields[0] == "RD7" and Net.local_ip(fields[1]) and fields[2].length() == 6 and fields[2].is_valid_hex_number(false):
		net.join(fields[1],player,pin.text,fields[2])
	elif net.rooms.has(value):
		net.join(net.rooms[value].ip,player,pin.text,value)
	elif Net.local_ip(value):
		net.join(value,player,pin.text)
	else:
		notice.text = t("Use a discovered code or a local IPv4 address","મળેલો કોડ કે સ્થાનિક IP વાપરો")

func _scan() -> void:
	if OS.request_permission("CAMERA"):
		_permission("CAMERA",true)

func _permission(permission: String, granted: bool) -> void:
	if page != "join" or not permission.ends_with("CAMERA") or scanning:
		return
	if granted and Engine.has_singleton("AndroidRuntime") and Engine.has_singleton("JavaClassWrapper"):
		scanner = Engine.get_singleton("JavaClassWrapper").wrap("com.rumaldav.lan.RoomScanner")
		if scanner:
			scanning = true
			scanner.open(Engine.get_singleton("AndroidRuntime").getActivity())
			return
	notice.text = t("Camera unavailable. Enter the IP.","કેમેરા ઉપલબ્ધ નથી. IP દાખલ કરો.")


func _error(reason: String) -> void:
	var messages := {
		"pin": t("Incorrect PIN","ખોટો PIN"),
		"host": t("Host disconnected","હોસ્ટનું જોડાણ તૂટ્યું"),
		"guest": t("Guest disconnected","મહેમાનનું જોડાણ તૂટ્યું"),
		"full": t("Room full or already playing","રૂમ ભરેલ છે અથવા રમત ચાલુ છે"),
		"duplicate": t("Already connected","પહેલેથી જોડાયેલ છે"),
		"version": t("Check game version and room code","રમતનું વર્ઝન અને કોડ તપાસો"),
		"timeout": t("Connection refused or timed out. Check IP and network isolation.","જોડાણ નિષ્ફળ. IP અને નેટવર્ક તપાસો."),
	}
	_home(messages.get(reason,t("Local network unavailable. Check Wi-Fi.","સ્થાનિક નેટવર્ક ઉપલબ્ધ નથી. Wi-Fi તપાસો.")))

func _seat() -> int:
	return 0 if net.host else 1

func _blue(i: int) -> bool:
	return net.config.blue == (i == 0)

func _avatar(i: int) -> String:
	return "aarav" if _blue(i) else "kavya"

func _changed() -> void:
	match net.state:
		Net.State.CONNECTING:
			_page("connecting",t("Joining room…","જોડાઈ રહ્યા છીએ…"))
			_label(box,net.address)
			_button(_row(box),t("Cancel","રદ કરો"),back)
		Net.State.LOBBY:
			_lobby()
		Net.State.PLAY:
			_play()
		Net.State.RESULT:
			_result()

func _lobby() -> void:
	var c := net.config
	_page("lobby","%s   /   %s" % [c.title,c.code])
	_label(box,"%s   •   %s %d   •   %d s" % [_arena(c.arena),t("First to","જીત માટે ગુણ"),c.points,c.seconds])
	var row := _row(box)
	var ips := Net.addresses()
	if net.host and ips.size():
		var column := VBoxContainer.new()
		row.add_child(column)
		var qr := TextureRect.new()
		column.add_child(qr)
		var ip := _button(column,ips[0],func(): pass)
		var set_ip := func(value: String):
			ip.text = value
			qr.texture = ImageTexture.create_from_image(QR.image("RD7:%s:%s" % [value,c.code]))
		set_ip.call(ips[0])
		ip.pressed.connect(func(): set_ip.call(ips[(ips.find(ip.text)+1)%ips.size()]))
	elif net.host:
		_label(row,t("No local IP","IP મળ્યું નથી"))
	for i in range(2):
		var col := VBoxContainer.new()
		row.add_child(col)
		var icon := TextureRect.new()
		icon.texture = UIThemeHelper.load_avatar(_avatar(i))
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.custom_minimum_size = Vector2(196,130)
		col.add_child(icon)
		_label(col,t("Blue","વાદળી") if _blue(i) else t("Gold","સોનેરી"),22,Color("#64ceff") if _blue(i) else GOLD)
		_label(col,net.names[i].left(14) if net.names[i] else t("Waiting…","રાહ જુઓ…"))
		_label(col,t("Ready","તૈયાર") if net.ready_seats[i] else t("Not ready","તૈયાર નથી"),21)
	ping = _label(box,"…",20)
	row = _row(box)
	_button(row,t("Close room","રૂમ બંધ કરો") if net.host else t("Leave","બહાર"),back)
	_button(row,t("Cancel ready","રદ કરો") if net.ready_seats[_seat()] else t("Ready","તૈયાર"),net.toggle_ready,true).disabled = not net.remote
	if net.host:
		_button(row,t("Start match","રમત શરૂ કરો"),net.start,true).disabled = false in net.ready_seats

func _result() -> void:
	var c := net.ctrl
	var won := c.score_a > c.score_b if net.host else c.score_b > c.score_a
	_page("result",t("Draw","બરાબર") if c.score_a == c.score_b else (t("Victory","જીત") if won else t("Defeat","હાર")))
	if last_result != c.match_id:
		last_result = c.match_id
		if won:
			app.audio.play_sfx("match_win")
		app.audio.vibrate(120)
	_label(box,"%s   %d  –  %d   %s" % [net.names[0],c.score_a,c.score_b,net.names[1]],32)
	_label(box,"%s %d    %s %d    %s %d" % [t("Grabs","રૂમાલ"),net.totals.grabs[_seat()],t("Tags","પકડ"),net.totals.catches[_seat()],t("Escapes","બચાવ"),net.totals.escapes[_seat()]])
	var row := _row(box)
	_button(row,t("Leave","બહાર"),back)
	_button(row,t("Rematch","ફરી રમો"),net.rematch,true).disabled = not net.remote

func _play() -> void:
	_clear("play")
	previous_cd = 0
	app.runner_a_view.set_participant(_avatar(_seat()))
	app.runner_b_view.set_participant(_avatar(1-_seat()))
	app.arena_renderer.set_player_is_blue(_blue(_seat()))
	app.arena_renderer.opponent_label = "P2" if net.host else "P1"
	app.arena_renderer.set_practice_target(Vector2(-1,-1))
	app.arena_renderer.load_arena(net.config.arena)
	for view in [app.runner_a_view,app.runner_b_view]:
		view.is_wet_arena = net.config.arena == "monsoon"
	var bar := ColorRect.new()
	safe_root.add_child(bar)
	bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	bar.offset_bottom = 107
	bar.color = Color("#061849dd")
	var row := _row(bar)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(col)
	board = _label(col,"",26)
	prompt = _label(col,"",23,GOLD)
	_button(row,t("Leave","બહાર"),back,false,130).size_flags_vertical = Control.SIZE_SHRINK_CENTER

func _event(kind: String, seat: int) -> void:
	var local := seat == _seat()
	var winner = app.runner_a_view if local else app.runner_b_view
	var loser = app.runner_b_view if local else app.runner_a_view
	match kind:
		"go":
			app.human_input.on_contest_started()
			app.audio.play_sfx("whistle_go")
		"grab":
			app.audio.play_sfx("rumal_grab")
			app.rumal_view.trigger_pickup_pop()
			winner.trigger_anim_override("grab",0.2)
			winner.trigger_burst(GameConfig.COLOR_GRAB_READY)
			if local:
				app.audio.vibrate(35)
		"round":
			if seat >= 0:
				var tag := net._round_reason == MatchTypes.RoundReason.TAG
				app.audio.play_sfx("tag_pop" if tag else "escape_cheer")
				app.audio.vibrate(55)
				winner.trigger_anim_override("tag" if tag else "victory",1.0)
				loser.trigger_anim_override("defeat",1.0)
				if tag:
					winner.trigger_tag_impact()

func _physics_process(_dt: float) -> void:
	if net.state != Net.State.PLAY or net.deadline:
		return
	var cmd := MatchTypes.PlayerIntent.new()
	if net.active():
		cmd = app.human_input.get_intent(net.ctrl.simulation.get_snapshot(),net.side(_seat()))
	net.step(cmd)

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED and net.state == Net.State.PLAY and not net.deadline:
		net._lost()

func _process(dt: float) -> void:
	if not visible:
		return
	if page == "join":
		_list()
		if scanning:
			var value := str(scanner.take())
			if value != "":
				scanning = false
				if value.begins_with("RD7:"):
					address.text = value
					_connect_room()
				else:
					notice.text = t("Scan cancelled. Enter IP or retry.","સ્કેન રદ થયું. IP દાખલ કરો.")
	elif page == "lobby":
		ping.text = "%d ms" % net.latency if net.remote and net.latency >= 0 else t("Waiting for connection","જોડાણની રાહ જુઓ")
	elif page == "play":
		_render(dt)

func _render(dt: float) -> void:
	var snap := net.display_snapshot(dt)
	var side := net.side(_seat())
	var a := snap.get_runner(side)
	var b := snap.get_runner(1-side)
	app.arena_renderer.set_side_a(side)
	app.arena_renderer.update_snapshot(snap,dt)
	app.runner_a_view.apply_snapshot(a,snap.carrier_side,snap.tag_eligible,dt)
	app.runner_b_view.apply_snapshot(b,snap.carrier_side,snap.tag_eligible,dt)
	var hand := Vector2.ZERO
	if snap.carrier_side != -1:
		hand = app.runner_a_view.get_hand_global_position() if side == snap.carrier_side else app.runner_b_view.get_hand_global_position()
	app.rumal_view.apply_snapshot(snap,hand,dt)
	if a.miss_cooldown_ticks > previous_cd:
		app.audio.play_sfx("grab_miss")
	previous_cd = a.miss_cooldown_ticks
	var c := net.ctrl
	app.grab_button.set_visual_state(a.in_grab_range and previous_cd == 0,float(previous_cd)/c.tuning.miss_cooldown_ticks)
	board.text = "%s   %d  –  %d   %s     |     %s %d    %02d s    %d ms" % [net.names[0].left(12),c.score_a,c.score_b,net.names[1].left(12),t("Round","રાઉન્ડ"),c.round_number,ceili(snap.ticks_remaining/60.0),maxi(0,net.latency)]
	if net.deadline:
		prompt.text = "%s  %d s" % [t("Reconnecting…","ફરી જોડાઈ રહ્યા છીએ…"),ceili((net.deadline-Time.get_ticks_msec())/1000.0)]
	elif c.phase == Net.Phase.COUNTDOWN:
		prompt.text = "%s  %d" % [t("Ready","તૈયાર"),ceili(c.countdown_ticks_remaining/60.0)]
	elif c.phase == Net.Phase.ROUND_RESULT:
		prompt.text = t("Time up","સમય પૂરો") if net._round_winner < 0 else net.names[net._round_winner]+" +1"
	elif snap.carrier_side == -1:
		prompt.text = t("Grab the rumal","રૂમાલ લો")
	else:
		prompt.text = t("Run home","ઘરે દોડો") if side == snap.carrier_side else t("Tag the runner","પકડો")


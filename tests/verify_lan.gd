extends SceneTree
## Run one -- host and one -- guest in separate Windows processes.
const Net = preload("res://scripts/lan/session.gd")
class Link extends "res://scripts/lan/session.gd":
	var delay := 0
	var loss := 0
	var queue := []
	var rng := RandomNumberGenerator.new()
	var dropped := 0
	func _send(a: Array, reliable := true, target := 0) -> void:
		if not reliable and rng.randi_range(1,100) <= loss:
			dropped += 1
			return
		queue.append([Time.get_ticks_msec()+delay, a.duplicate(true), reliable, target])
	func pump() -> void:
		while queue.size() and queue[0][0] <= Time.get_ticks_msec():
			var item: Array = queue.pop_front()
			super._send(item[1],item[2],item[3])

var link := Link.new()
var server := false
var runs := 0
var pause_until := 0
var finish_at := 0
var killed := false
var first := true
var cut := false
var cases := []
var saw_fake := false
var seen := {}
var tried_pin := false
var bad := false

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	server = OS.get_cmdline_user_args().has("host")
	for lag in [20,50,100,200]:
		for pct in [1,5,10]:
			cases.append([lag,pct])
	if OS.get_cmdline_user_args().has("quick"):
		cases = [[20,1],[100,5]]
	root.add_child(link)
	link.stats_dir = "res://builds/net-" + ("host" if server else "guest")
	link.rng.seed = 627 if server else 312
	link.changed.connect(changed)
	link.failed.connect(error)
	link.event.connect(func(kind,seat): print("EVENT ",kind," ",seat))
	if server:
		link.create("Dev","Playground","school",1,10,"1234","aarav")
	else:
		link.search()
	while Time.get_ticks_msec() < 360000:
		await physics_frame
		link.pump()
		var now := Time.get_ticks_msec()
		if finish_at and now > finish_at:
			print("FAIL " if bad else "PASS ",runs," results, dropped ",link.dropped," fake ",saw_fake)
			quit(0 if runs == cases.size() and not bad and saw_fake else 1)
			return
		if link.state == Net.State.SEARCH and link.rooms.size():
			var code: String = link.rooms.keys()[0]
			print("DISCOVER ",code)
			link.join("127.0.0.1","Guest","1234" if tried_pin else "1111",code)
		if link.state == Net.State.LOBBY and link.remote and now > pause_until:
			if not link.ready_seats[0 if server else 1]:
				link.toggle_ready()
				pause_until = now + 700
			elif server and false not in link.ready_seats:
				link.start()
		if link.state == Net.State.RESULT and now > pause_until and not finish_at:
			if server:
				link.rematch()
		if server and runs == cases.size() and link.active() and not killed:
			print("HOST TERMINATION")
			killed = true
			link.close()
			finish_at = now + 200
		if link.state != Net.State.PLAY or link.deadline:
			continue
		var c := link.ctrl
		var sim := c.simulation
		var cmd := MatchTypes.PlayerIntent.new()
		if link.active():
			if server and first:
				first = false
				var before := link._direction
				link._accept_input(["move",link._epoch,c.round_number,1,sim.tick,Vector2(INF,1)])
				link._accept_input(["move",link._epoch,c.round_number,1,sim.tick,Vector2(9,0)])
				link._accept_input(["move",link._epoch,c.round_number,0,sim.tick,Vector2.ONE])
				link._receive(link.remote, ["score",999])
				if link._direction != before or c.score_b != 0:
					bad = true
				print("INVALID ",not bad)
			if server and runs == 1 and sim.carrier_side != -1:
				cmd.direction = (sim.positions[link.side(1)] - sim.positions[link.side(0)]).normalized()
			if not server:
				var seat := link.side(1)
				var pos: Vector2 = sim.positions[seat]
				var toward := Vector2.LEFT if seat == 1 else Vector2.RIGHT
				if sim.carrier_side == -1:
					cmd.direction = Vector2(clampf((50-pos.x)*0.085,-1,1),0) if link.delay >= 150 else (toward if abs(pos.x-50) > 1.6 else Vector2.ZERO)
					cmd.grab_pressed = abs(pos.x-50) < 3.6 and sim.miss_cooldown_ticks[seat] == 0
					cmd.fake_grab_pressed = sim.tick < 12
				elif sim.carrier_side == seat:
					if not cut:
						cut = true
						print("CUT ",sim.tick)
						link.queue.clear()
						link._lost()
						continue
					cmd.direction = toward if runs == 1 else -toward
			if sim.fake_grab_ticks[link.side(1)] > 0:
				saw_fake = true
		link.step(cmd)
	print("TIMEOUT ", link.state," ", runs," ",link.ctrl.phase," ",link.ctrl.round_number)
	quit(1)

func error(reason: String) -> void:
	print("ERROR PATH ",reason)
	if reason == "pin" and not tried_pin:
		tried_pin = true
		link.search()
	elif reason == "host" and runs == cases.size():
		finish_at = Time.get_ticks_msec()+100
	else:
		bad = true
		finish_at = Time.get_ticks_msec()+100

func changed() -> void:
	print("STATE ",link.state," remote ", link.remote," deadline ",link.deadline)
	if link.state == Net.State.PLAY and not link.deadline and runs < cases.size():
		link.delay = cases[runs][0]
		link.loss = cases[runs][1]
	if link.state == Net.State.RESULT and not seen.has(link.ctrl.match_id):
		var c := link.ctrl
		var tag := runs == 1
		if c.score_a != int(tag) or c.score_b != int(not tag) or link.totals.escapes[1] != int(not tag) or link.totals.catches[0] != int(tag):
			bad = true
		seen[c.match_id] = true
		print("RESULT ", cases[runs], " ", c.match_id, " ", c.score_a," ",c.score_b," ",link.totals, " ",link.interruptions)
		runs += 1
		pause_until = Time.get_ticks_msec()+500
		if runs == cases.size():
			print("Checking host loss on another rematch")


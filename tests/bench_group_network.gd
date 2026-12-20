extends SceneTree

## Real headless benchmark for Phase 7.1 GroupSession:
## Measures frame payload size, packet frequency, simulation CPU time, memory delta,
## and score parity under simulated latency (20/50/100/200 ms) & packet loss (1/5/10%).

const GroupNet = preload("res://scripts/lan/group_session.gd")

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	print("=== PHASE 7.1 NETWORK & SIMULATION BENCHMARK ===")
	var mem_start := OS.get_static_memory_usage()

	# 1. Measure real simulation CPU & snapshot bytes across 2v2..5v5
	for ts in [2, 3, 4, 5]:
		var h := GroupNet.new()
		root.add_child(h)
		h.create("Host", "Bench%d" % ts, "school", ts, 3, "")
		h.fill_empty_with_bots()
		h.start()
		var t0 := Time.get_ticks_usec()
		var ticks := 0
		var frames_sent := 0
		while h.state == GroupNet.State.PLAY and ticks < 18000:
			var before_ser := h._serial
			var intent := MatchTypes.PlayerIntent.new()
			if h.phase in [GroupNet.Phase.CONTEST, GroupNet.Phase.CARRY]:
				intent = h._bot_blue.get_intent(h.sim.get_snapshot(), MatchTypes.Side.LEFT)
			h.step(intent)
			if h._serial > before_ser:
				frames_sent += 1
			ticks += 1
		var elapsed_us := Time.get_ticks_usec() - t0
		var us_per_tick := float(elapsed_us) / float(maxi(1, ticks))
		var hz := float(frames_sent) / (float(maxi(1, ticks)) / 60.0)
		var kbps_per_client := (float(h.last_frame_bytes) * hz * 8.0) / 1000.0
		var kbps_host_out := kbps_per_client * float(ts * 2 - 1)
		print("MODE %dv%d | ticks=%d | us/tick=%.2f | frame=%d B | hz=%.1f | client_rx=%.2f kbps | host_tx=%.2f kbps | scores=%s" % [
			ts, ts, ticks, us_per_tick, h.last_frame_bytes, hz, kbps_per_client, kbps_host_out, str(h.team_scores)
		])
		h.close()
		h.queue_free()

	# 2. Simulated latency & packet loss matrix (deterministic queue -> guest _apply_frame)
	var conditions := [
		{"lat_ms": 20, "loss": 0.01},
		{"lat_ms": 50, "loss": 0.01},
		{"lat_ms": 100, "loss": 0.05},
		{"lat_ms": 200, "loss": 0.10},
	]
	for cond in conditions:
		var lat_ms: int = int(cond["lat_ms"])
		var loss: float = float(cond["loss"])
		var lat_ticks := maxi(1, int(round(float(lat_ms) / 16.6667)))
		var h := GroupNet.new()
		var c := GroupNet.new()
		root.add_child(h)
		root.add_child(c)
		h.create("Host", "SimNet", "school", 3, 1, "")
		h.fill_empty_with_bots()
		h.start()
		c.host = false
		c.config = h.config.duplicate()
		c._epoch = h._epoch
		c._begin_match(false)

		var rng := RandomNumberGenerator.new()
		rng.seed = 7100 + lat_ms
		var in_flight: Array[Dictionary] = []
		var sent := 0
		var dropped := 0
		var delivered := 0
		var tick := 0
		while (h.state == GroupNet.State.PLAY or not in_flight.is_empty()) and tick < 12000:
			tick += 1
			if h.state == GroupNet.State.PLAY:
				var before_ser := h._serial
				var intent := MatchTypes.PlayerIntent.new()
				if h.phase in [GroupNet.Phase.CONTEST, GroupNet.Phase.CARRY]:
					intent = h._bot_blue.get_intent(h.sim.get_snapshot(), MatchTypes.Side.LEFT)
				h.step(intent)
				if h._serial > before_ser:
					sent += 1
					var pkt := ["frame", PackedInt32Array([
						h._epoch, h._serial, h.round_number, h.cycle_number, h.phase, h.countdown_ticks,
						h.sim.tick, h.sim.carrier_side, h.sim.pickup_tick, h.team_scores[0], h.team_scores[1],
						h.active_number, h.active_slot_blue, h.active_slot_gold,
						h.round_winner_team, h.round_reason, int(h.sudden_death), h.sudden_death_attempt,
						h.next_number, h.cycle_id, h.round_id,
						roundi(h.sim.positions[0].x * 100.0), roundi(h.sim.positions[0].y * 100.0),
						roundi(h.sim.velocities[0].x * 100.0), roundi(h.sim.velocities[0].y * 100.0),
						h.sim.miss_cooldown_ticks[0], h.sim.fake_grab_ticks[0],
						roundi(h.sim.positions[1].x * 100.0), roundi(h.sim.positions[1].y * 100.0),
						roundi(h.sim.velocities[1].x * 100.0), roundi(h.sim.velocities[1].y * 100.0),
						h.sim.miss_cooldown_ticks[1], h.sim.fake_grab_ticks[1],
					])]
					var is_reliable := (h.phase == GroupNet.Phase.ROUND_RESULT)
					if not is_reliable and rng.randf() < loss:
						dropped += 1
					else:
						in_flight.append({"due": tick + lat_ticks, "pkt": pkt})
			while not in_flight.is_empty() and int(in_flight[0]["due"]) <= tick:
				var item: Dictionary = in_flight.pop_front()
				c._apply_frame(item["pkt"])
				delivered += 1
		var parity := (c.team_scores == h.team_scores)
		print("NET lat=%dms loss=%.0f%% | sent=%d | dropped=%d | delivered=%d | host=%s | guest=%s | parity=%s" % [
			lat_ms, loss * 100.0, sent, dropped, delivered, str(h.team_scores), str(c.team_scores), str(parity)
		])
		c.close()
		h.close()
		c.queue_free()
		h.queue_free()

	var mem_end := OS.get_static_memory_usage()
	print("MEMORY start=%d B | end=%d B | delta=%d B" % [mem_start, mem_end, mem_end - mem_start])
	quit(0)

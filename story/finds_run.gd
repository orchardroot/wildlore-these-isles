class_name FindsRun
extends RefCounted
## The `detect`, `fossil` and `museum` story commands (wave 59).
##   {"do": "detect", "site": "roaches", "who": "Detectorist"}             a sweep of a ploughed field or a beach
##   {"do": "fossil", "sites": ["charmouth", "wight"], "who": "Fossil Hunter"} split nodules at low tide (one or more trips)
##   {"do": "museum", "who": "Finds Liaison Officer"}                       report Treasure, give finds, see the galleries
## Rules, sites, finds and hoards live in Finds (data/finds.json); the dig is ui/finds_screen.gd and the galleries
## ui/museum_screen.gd.

const BOX_LINES := 4   # finds named one by one before the rest are summed up

var cmd: Commands
var host

func _init(c: Commands) -> void:
	cmd = c
	host = c.host

# ---- the detectorist

func detect(c: Dictionary) -> void:
	var data: GameStateData = host.data
	var sid := str(c.get("site", ""))
	var s := Finds.site(sid)
	var who := str(c.get("who", s.get("who", "Detectorist")))
	if s.is_empty():
		return
	if data.flag(Finds.FLAG_INTRO + sid) != true:
		await host.say(who, str(s.intro))
		await host.say(who, "Landowner's permission, that's the first rule, and I've got it in writing. Fill your holes, bag your rubbish, and anything old we record. Want a go with my spare?")
		data.set_flag(Finds.FLAG_INTRO + sid, true)
	while true:
		var left := Finds.visits_left(data, sid, Finds.week_now())
		var sweep := "Have a sweep (%d left this week)" % left if left > 0 else "Have a sweep (done for the week)"
		var i: int = await host.choice("A sweep of %s?" % str(s.place), [sweep, "How does it work?", "What's the law?", "Not today"])
		match i:
			0:
				if left <= 0:
					await host.say(who, "Farmer says three goes a week and he means it. He's got a field to run. Come back next week.")
					return
				if data.flag(Finds.FLAG_HOWTO) != true:
					await _howto_detect(who)
					data.set_flag(Finds.FLAG_HOWTO, true)
				Finds.use_visit(data, sid, Finds.week_now())
				var res = await host.open_menu("finds:detect:%s" % sid)
				await _settle(who, sid, res)
				return
			1:
				await _howto_detect(who)
			2:
				await host.say(who, Finds.law(Finds.law_for_site(sid)))
				await host.say(who, Finds.law("code"))
			_:
				await host.say(who, "Right you are. The field's not going anywhere. Neither is what's in it, mostly.")
				return

func _howto_detect(who: String) -> void:
	await host.say(who, "Sweep the coil low and slow. The tone tells you the metal: a grunt for iron, a middle note for foil, ring-pulls, lead and gold, a high one for copper and silver. The number says the same, only jumpier.")
	await host.say(who, "Dig on the loudest spot. The spade's quick, the trowel's careful. When the pinpointer in the hole starts screaming, you're close: put the spade down or you'll go straight through it. And mind the clock.")

# ---- the fossil hunter

func fossil(c: Dictionary) -> void:
	var data: GameStateData = host.data
	var ids: Array = c.get("sites", [c.get("site", "")])
	if ids.is_empty() or Finds.site(str(ids[0])).is_empty():
		return
	var who := str(c.get("who", Finds.site(str(ids[0])).get("who", "Fossil Hunter")))
	var first := str(ids[0])
	if data.flag(Finds.FLAG_INTRO + first) != true:
		for sid in ids:
			await host.say(who, str(Finds.site(str(sid)).intro))
		data.set_flag(Finds.FLAG_INTRO + first, true)
	var story := ids.any(func(sid): return str(Finds.site(str(sid)).get("story", "")) == "anning")
	while true:
		var opts: Array = []
		for sid in ids:
			var st := Finds.site(str(sid))
			var left := Finds.visits_left(data, str(sid), Finds.week_now())
			opts.append("%s %s (%s)" % ["Go to" if bool(st.get("trip", false)) else "Search", str(st.place), "%d left this week" % left if left > 0 else "done for the week"])
		var extra: Array = ["How do I split one?", "The fossil code"]
		if story:
			extra.insert(0, "Tell me about Mary Anning")
		var i: int = await host.choice("Low tide's at the right time. Where to?", opts + extra + ["Not today"])
		if i < ids.size():
			var sid := str(ids[i])
			if Finds.visits_left(data, sid, Finds.week_now()) <= 0:
				await host.say(who, "You've had your tides there this week. Give the sea a chance to bring down some more.")
				continue
			if data.flag(Finds.FLAG_HOWTO_FOSSIL) != true:
				await _howto_fossil(who)
				data.set_flag(Finds.FLAG_HOWTO_FOSSIL, true)
			Finds.use_visit(data, sid, Finds.week_now())
			var res = await host.open_menu("finds:fossil:%s" % sid)
			await _settle(who, sid, res)
			return
		var pick: String = (extra + ["Not today"])[i - ids.size()]
		match pick:
			"Tell me about Mary Anning":
				for line in Finds.cfg().get("anning", []):
					await host.say(who, str(line))
			"How do I split one?":
				await _howto_fossil(who)
			"The fossil code":
				await host.say(who, Finds.law("fossil"))
			_:
				await host.say(who, "Fair enough. The cliff will have dropped something new by next time. It always does.")
				return

func _howto_fossil(who: String) -> void:
	await host.say(who, "Look for the grey nodules on the beach, the round ones. A good one shows a keel or a ridge at the edge. Turn your chisel along the seam, then hit it: not too soft, not too hard.")
	await host.say(who, "Get the strength right and it opens like a book. Belt it and it goes to bits. The tide comes in while you dither, and the cliff foot is richer, and stones come down there. Up to you.")

# ---- after a dig or a tide

## What came home: names and facts, a hoard's progress, Treasure to report, and junk in the bag.
func _settle(who: String, sid: String, res: Variant) -> void:
	var data: GameStateData = host.data
	var found: Array = res.get("found", []) if res is Dictionary else []
	var rec := Finds.record(data, found, sid)
	var real := found.filter(func(f): return not Finds.is_junk(str(f.id)))
	if real.is_empty():
		if rec.junk.is_empty():
			await host.say(who, "Nothing today. That's the hobby: ninety-nine days of fresh air and one day you'll talk about for the rest of your life.")
		else:
			await host.say(who, "%d bits of rubbish in the bag and nothing else. You've cleaned a field, and the farmer will thank you for it." % rec.junk.size())
		return
	var named := 0
	for f in real:
		var id := str(f.id)
		var fd := Finds.find(id)
		if Finds.is_hoard_piece(id):
			continue
		named += 1
		if named > BOX_LINES:
			continue
		var dmg := " It's damaged, mind." if bool(f.get("damaged", false)) else ""
		if id in rec.new:
			await host.say("", "%s, %s.%s %s" % [str(fd.name), str(fd.date), dmg, str(fd.fact)])
		else:
			await host.say("", "%s again.%s" % [str(fd.name), dmg])
	if named > BOX_LINES:
		await host.say("", "And %d more besides, all in the finds box." % (named - BOX_LINES))
	if not rec.junk.is_empty():
		await host.say("", "Plus %d bits of rubbish, bagged and binned." % rec.junk.size())
	if Finds.law_for_site(sid) == "scot" and not rec.box.is_empty():
		await host.say(who, "Scots law: we report all of it to the Treasure Trove Unit. If they don't claim it, it comes back to you. I'll send the forms off.")
	if not rec.hoard.is_empty():
		await _hoard_news(who, rec.hoard)
	var scot := Finds.law_for_site(sid) == "scot"
	for id in rec.treasure:
		if scot:
			await host.say(who, "That's Treasure Trove. In Scotland there's no coroner in it: it goes to the Treasure Trove Unit, and I'll send it off with the rest today.")
			await _report(who, {"kind": "single", "id": id, "law": "scot"})
		else:
			await host.say(who, "That's Treasure. Gold or silver and over 300 years old: it has to go to the coroner within 14 days. Take it to the Finds Liaison Officer at the Potteries Museum in Hanley and they'll do the paperwork.")
	if not rec.box.is_empty():
		await host.say("", "The finds box has %d things the Potteries Museum hasn't got yet." % Finds.wanted(data).size())

func _hoard_news(who: String, h: Dictionary) -> void:
	var piece := Finds.find(str(h.piece))
	var hd := Finds.hoard(str(h.id))
	await host.sfx("item")
	await host.say("", "%s. %s" % [str(piece.name), str(piece.fact)])
	if int(h.got) == 1:
		await host.say(who, "Hang on. Nobody drops a thing like that on its own. Stop digging round it, bag it, and note exactly where it came from. If there's more, it'll be near.")
	elif int(h.got) < int(h.of):
		await host.say(who, "That's %d pieces from the same spot. The plough's been spreading it about for years. There's more down there, I'd put money on it." % int(h.got))
	else:
		if Finds.law_for_site(str(hd.site)) == "scot":
			await host.say(who, "That's the lot, I reckon: %d pieces. It's a hoard, and in Scotland it goes to the Treasure Trove Unit in Edinburgh, not a coroner. Take it to the Finds Liaison Officer at the Potteries Museum in Hanley and they'll pass it on." % int(h.of))
		else:
			await host.say(who, "That's the lot, I reckon: %d pieces. It's a hoard, and a hoard is Treasure. It goes to the coroner within 14 days: take it to the Finds Liaison Officer at the Potteries Museum in Hanley. The farmer will want to know, and so will everyone else." % int(h.of))
		await host.say("", "%s: all of it found." % str(hd.name))

# ---- the Finds Liaison Officer

func museum(c: Dictionary) -> void:
	var data: GameStateData = host.data
	var who := str(c.get("who", "Finds Liaison Officer"))
	if data.flag(Finds.FLAG_INTRO + "museum") != true:
		await host.say(who, "Finds Liaison Officer, Portable Antiquities Scheme. Detectorists bring me what they find, I record it, and the important bits come to the galleries. And Treasure goes to the coroner, through me.")
		await host.say(who, "We've got empty cases in every room, from Deep Time to the ring-pull. Anything we haven't got, we'd love. One of each, mind: we're a museum, not a skip.")
		data.set_flag(Finds.FLAG_INTRO + "museum", true)
	while true:
		var opts: Array = []
		var acts: Array = []
		var rep := Finds.to_report(data)
		if not rep.is_empty():
			opts.append("Report Treasure (%d)" % rep.size())
			acts.append("report")
		var want := Finds.wanted(data)
		if not want.is_empty():
			opts.append("Give your finds (%d new)" % want.size())
			acts.append("give")
		opts.append_array(["Walk round the galleries", "What's in my finds box?", "Not today"])
		acts.append_array(["galleries", "box", "bye"])
		var i: int = await host.choice("Finds, records, Treasure. What can I do for you?", opts)
		match acts[i]:
			"report":
				for item in rep:
					await _report(who, item)
				await _keepsakes()
			"give":
				await _give(who, want)
				await _keepsakes()
			"galleries":
				await host.open_menu("museum")
			"box":
				await _box(who)
			_:
				await host.say(who, "Mind how you go. Fill your holes.")
				return

func _report(who: String, item: Dictionary) -> void:
	var data: GameStateData = host.data
	var out := Finds.report(data, item)
	if out.is_empty():
		return
	var potteries := str(Finds.cfg().get("museum_name", "the Potteries Museum"))
	if str(out.law) == "scot":
		await host.say("", "Months pass. The Crown claims %s as Treasure Trove. The Scottish Archaeological Finds Allocation Panel gives it to %s, and the museum pays %s for it." % [str(out.name), str(out.museum), Wallet.fmt(int(out.valuation))])
	elif bool(out.second):
		await host.say(who, "Right. I'll record it and write to the coroner today.")
		await host.say("", "Months pass. At the inquest the coroner declares %s to be Treasure, but %s has one already and lets it go. It comes back to you, and a dealer gives %s for it." % [str(out.name), potteries, Wallet.fmt(int(out.valuation))])
	else:
		await host.say(who, "Right. I'll record it and write to the coroner today.")
		await host.say("", "Months pass. At the inquest the coroner declares %s to be Treasure. The Treasure Valuation Committee puts it at %s, and %s raises the money to buy it." % [str(out.name), Wallet.fmt(int(out.valuation)), str(out.museum)])
	if int(out.damaged) > 0:
		await host.say(who, "The valuation's a bit down for the spade marks. %d of the pieces got a nick. It happens to everyone once." % int(out.damaged))
	var paid := Wallet.earn_here(data, int(out.share), host.zone_id())
	await host.sfx("item")
	if str(out.law) == "scot":
		await host.say("", "Under Scots law the reward is the finder's, and the landowner has no share: %s for you." % Wallet.fmt(int(paid.amount), str(paid.cur)))
	elif bool(out.second):
		await host.say("", "You split it with the landowner, half each, as is usual: %s for you." % Wallet.fmt(int(paid.amount), str(paid.cur)))
	else:
		await host.say("", "The reward is split with the landowner, half each, as is usual: %s for you, the same for the farm." % Wallet.fmt(int(paid.amount), str(paid.cur)))
	if str(item.kind) == "hoard":
		for line in Finds.hoard_story(str(item.id)):
			await host.say(who, line)
		if str(out.museum) == potteries:
			await host.say(who, "It'll go on show in the galleries. Your name goes on the label as the finder. Get used to that.")
		else:
			await host.say(who, "It'll go on show at %s, and they're lending us a few pieces for our case here. Your name goes on both labels as the finder. Get used to that." % str(out.museum))
	elif str(out.law) == "scot":
		await host.say(who, "A museum case in Scotland with your name on the card. Not bad for a field.")
	elif not bool(out.second):
		await host.say(who, "It'll go in the cases. Not bad for a field.")

func _give(who: String, want: Array) -> void:
	var data: GameStateData = host.data
	var total := 0
	var names: Array = []
	var rooms_before := {}
	for r in Finds.rooms():
		rooms_before[str(r.id)] = Finds.room_progress(data, str(r.id))
	for id in want:
		var v := Finds.donate(data, str(id))
		if v >= 0:
			total += v
			names.append(str(Finds.find(str(id)).name))
	if names.is_empty():
		return
	var shown := names.slice(0, BOX_LINES)
	var more := "" if names.size() <= BOX_LINES else ", and %d more" % (names.size() - BOX_LINES)
	await host.say(who, "Oh, lovely. %s%s. Each one gets a case and a card." % [", ".join(PackedStringArray(shown)), more])
	for r in Finds.rooms():
		var p := Finds.room_progress(data, str(r.id))
		var was: Vector2i = rooms_before[str(r.id)]
		if p.x == p.y and was.x < was.y:
			await host.say(who, "And that's %s full. Every case. I may need a sit down." % str(r.name))
	if total > 0:
		var paid := Wallet.earn_here(data, total, host.zone_id())
		await host.sfx("item")
		await host.say(who, "A little something from the Friends of the Museum, for your trouble: %s." % Wallet.fmt(int(paid.amount), str(paid.cur)))

func _box(who: String) -> void:
	var data: GameStateData = host.data
	var ids := Finds.box_ids(data)
	var waiting := Finds.to_report(data).size()
	if ids.is_empty() and waiting == 0:
		await host.say(who, "Empty. Go and find something. Ploughed fields, beaches after a storm, and the coasts for fossils.")
		return
	var lines: Array = []
	for id in ids:
		lines.append("%s x%d%s" % [str(Finds.find(str(id)).name), Finds.box_count(data, str(id)), " (on show)" if Finds.donated(data, str(id)) else ""])
	if not lines.is_empty():
		await host.say("", "In the box: " + ", ".join(PackedStringArray(lines.slice(0, 8))) + ("." if lines.size() <= 8 else ", and more."))
	if waiting > 0:
		await host.say(who, "And Treasure to report. Don't sit on it: 14 days, the law says.")

func _keepsakes() -> void:
	for k in Finds.new_keepsakes(host.data):
		await host.sfx("item")
		await host.say("", "A keepsake for the shelf at home: %s." % str(k.name))

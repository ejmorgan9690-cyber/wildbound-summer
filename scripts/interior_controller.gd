extends Node3D

# Cozy Furnished HD-2D Building Interior Controller (serves all 11 Sunmeadow Village buildings!)
# Highlights:
#  - wayfarer_lab (Wildbound Guildhall): Guildmaster Aldric + 3 Glowing Starter Pedestals (Bramblet, Blazeling, Morphkin)!
#  - sanctuary_lodge (Sanctuary Lodge): Healer Mira + Healing Fountain (Free full party heal!)
#  - outfitter_shop (Outfitter Supply Shop): Merchant Corin (Buy Aether Prisms, Tonics, Bait & Sell!)
#  - talia_cottage (Hearth Bakery): Fresh Sunberry Tarts!
#  - sunmeadow_home (Your Home Cottage): Cozy Bed (Rest & Save!)
#  - Plus every remaining cottage & the Red Barn uniquely furnished!

const PlayerScript := preload("res://scripts/player_controller.gd")
const HudScript := preload("res://scripts/hud_controller.gd")

var player: CharacterBody3D
var hud: CanvasLayer
var _pedestal_nodes: Dictionary = {}

func _ready() -> void:
	var int_id := GameState.current_interior_id
	if int_id.is_empty():
		int_id = "wayfarer_lab"

	_build_room_shell(int_id)

	hud = HudScript.new()
	add_child(hud)
	hud.set_location_name(_get_interior_title(int_id))

	player = PlayerScript.new()
	player.is_interior_mode = true
	player.position = Vector3(0.0, 0.15, 3.2)
	add_child(player)

	var cam := Camera3D.new()
	cam.name = "InteriorCamera"
	cam.fov = 38.0
	add_child(cam)
	player.attach_camera(cam)

	hud.modal_state_changed.connect(func(is_open: bool): player.input_locked = is_open)
	hud.mobile_vector_changed.connect(func(v: Vector2): player.mobile_move_vec = v)
	hud.mobile_interact_pressed.connect(func():
		var ev := InputEventAction.new()
		ev.action = "interact"
		ev.pressed = true
		Input.parse_input_event(ev)
	)
	player.nearest_prompt_changed.connect(hud.set_prompt_text)
	player.interact_triggered.connect(_on_interact)

	_furnish_interior(int_id)
	_register_exit_mat()

func _get_interior_title(int_id: String) -> String:
	for d in GameState.BUILDING_DOORS:
		if str(d["id"]) == int_id:
			return str(d["name"])
	return "Sunmeadow Interior"

func _build_room_shell(int_id: String) -> void:
	# Warm cozy indoor lighting
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.09, 0.07, 0.05)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.95, 0.84, 0.68)
	env.ambient_light_energy = 0.58
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = env
	add_child(we)

	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-48.0, 22.0, 0.0)
	light.light_color = Color(1.0, 0.90, 0.74)
	light.light_energy = 0.88
	light.shadow_enabled = true
	add_child(light)

	var hearth_light := OmniLight3D.new()
	hearth_light.position = Vector3(0.0, 2.8, -2.5)
	hearth_light.light_color = Color(1.0, 0.78, 0.45)
	hearth_light.light_energy = 1.4
	hearth_light.omni_range = 14.0
	add_child(hearth_light)

	# Floor (Warm timber floorboards or stone flagstones for Guildhall/Sanctuary/Barn)
	var floor_tex_path := "res://assets/textures/tex-dirt-trail.jpg"
	var floor_tint := Color(0.56, 0.40, 0.25)
	if int_id in ["wayfarer_lab", "sanctuary_lodge"]:
		floor_tex_path = "res://assets/textures/tex-cobble.jpg"
		floor_tint = Color(0.76, 0.70, 0.60)
	elif int_id == "sunmeadow_barn":
		floor_tex_path = "res://assets/textures/tex-roof-thatch.jpg"
		floor_tint = Color(0.74, 0.62, 0.36)

	var fmat := StandardMaterial3D.new()
	fmat.albedo_color = floor_tint
	fmat.albedo_texture = GameState.load_tex(floor_tex_path)
	fmat.uv1_scale = Vector3(4, 4, 1)
	fmat.roughness = 0.88

	var floor_mi := MeshInstance3D.new()
	var fmesh := BoxMesh.new()
	fmesh.size = Vector3(14.5, 0.4, 10.5)
	floor_mi.mesh = fmesh
	floor_mi.material_override = fmat
	floor_mi.position = Vector3(0.0, -0.2, 0.0)
	add_child(floor_mi)

	var fsb := StaticBody3D.new()
	var fcs := CollisionShape3D.new()
	var fbs := BoxShape3D.new()
	fbs.size = Vector3(14.5, 0.4, 10.5)
	fcs.shape = fbs
	fsb.add_child(fcs)
	floor_mi.add_child(fsb)

	# Cozy Back & Side Half-Timber Walls (Triplanar world-scaled so hand-painted timber & plaster beams read crisply!)
	var wmat := StandardMaterial3D.new()
	wmat.albedo_color = Color(0.92, 0.86, 0.76)
	wmat.albedo_texture = GameState.load_tex("res://assets/textures/tex-wall-timber.jpg")
	wmat.uv1_triplanar = true
	wmat.uv1_world_triplanar = true
	wmat.uv1_scale = Vector3(0.32, 0.32, 0.32)
	wmat.roughness = 0.88

	var back_wall := MeshInstance3D.new()
	var bw := BoxMesh.new(); bw.size = Vector3(14.5, 4.4, 0.4)
	back_wall.mesh = bw; back_wall.material_override = wmat
	back_wall.position = Vector3(0.0, 2.2, -5.2)
	add_child(back_wall)

	for sx in [-1.0, 1.0]:
		var sw := MeshInstance3D.new()
		var sm := BoxMesh.new(); sm.size = Vector3(0.4, 4.4, 10.5)
		sw.mesh = sm; sw.material_override = wmat
		sw.position = Vector3(sx * 7.2, 2.2, 0.0)
		add_child(sw)

	# Woven Welcome / Exit Rug with Gold Trim at the front doorway
	var rug_border := MeshInstance3D.new()
	var rbmesh := BoxMesh.new(); rbmesh.size = Vector3(3.1, 0.04, 1.65)
	var rbmat := StandardMaterial3D.new(); rbmat.albedo_color = Color(0.82, 0.64, 0.24); rbmat.roughness = 0.86
	rug_border.mesh = rbmesh; rug_border.material_override = rbmat
	rug_border.position = Vector3(0.0, 0.02, 4.2)
	add_child(rug_border)

	var rug := MeshInstance3D.new()
	var rmesh := BoxMesh.new(); rmesh.size = Vector3(2.8, 0.055, 1.38)
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color(0.64, 0.20, 0.16)
	rmat.roughness = 0.92
	rug.mesh = rmesh; rug.material_override = rmat
	rug.position = Vector3(0.0, 0.03, 4.2)
	add_child(rug)

func _place_prop(tex_path: String, xz: Vector2, height: float, flip_h := false) -> Node3D:
	var holder := Node3D.new()
	holder.position = Vector3(xz.x, 0.0, xz.y)
	add_child(holder)
	var sp := Sprite3D.new()
	var tex := GameState.load_tex(tex_path)
	if tex != null:
		sp.texture = tex
		sp.pixel_size = height / maxf(1.0, float(tex.get_height()))
		sp.centered = false
		sp.offset = Vector2(-float(tex.get_width()) * 0.5, 0.0)
	sp.flip_h = flip_h
	sp.rotation_degrees = Vector3(-16.0, 0.0, 0.0)
	sp.shaded = true
	sp.double_sided = true
	sp.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	holder.add_child(sp)
	return holder

func _furnish_interior(int_id: String) -> void:
	match int_id:
		"wayfarer_lab":
			# Wildbound Guildhall — Guildmaster Aldric + 3 Glowing Starter Pedestals!
			_place_prop("res://assets/sprites/prop-int-bookshelf.png", Vector2(-4.8, -4.4), 3.1)
			_place_prop("res://assets/sprites/prop-int-bookshelf.png", Vector2(4.8, -4.4), 3.1)
			_place_prop("res://assets/sprites/prop-int-fireplace.png", Vector2(0.0, -4.5), 3.2)
			_place_prop("res://assets/sprites/prop-int-plant.png", Vector2(-6.0, 2.2), 2.1)
			_place_prop("res://assets/sprites/prop-int-plant.png", Vector2(6.0, 2.2), 2.1)

			# Guildmaster Aldric (standing cleanly to the left of the hearth, 100% unobstructed!)
			_place_prop("res://assets/sprites/npc-15-down.png", Vector2(-4.2, -1.6), 2.2)
			player.interactables.append({
				"kind": "aldric",
				"label": "Speak with Guildmaster Aldric",
				"pos_xz": Vector2(-4.2, -1.6),
				"walk_xz": Vector2(-3.2, -0.3),
				"ring_xz": Vector2(-4.2, -1.6),
				"click_radius": 1.6,
			})

			# 3 Stone Starter Pedestals in a clean unobstructed wide arc (Bramblet, Blazeling, Morphkin)
			var ped_stone := StandardMaterial3D.new()
			ped_stone.albedo_color = Color(0.84, 0.80, 0.72)
			ped_stone.albedo_texture = GameState.load_tex("res://assets/textures/tex-fieldstone.jpg")
			ped_stone.uv1_triplanar = true
			ped_stone.uv1_world_triplanar = true
			ped_stone.uv1_scale = Vector3(0.65, 0.65, 0.65)
			ped_stone.roughness = 0.86

			var starters := [
				{"id": "bramblet", "name": "Bramblet", "type": "Verdant", "xz": Vector2(-1.4, -1.2), "color": Color(0.32, 0.84, 0.36)},
				{"id": "blazeling", "name": "Blazeling", "type": "Ember", "xz": Vector2(1.4, -0.7), "color": Color(1.0, 0.45, 0.20)},
				{"id": "morphkin", "name": "Morphkin", "type": "Tide", "xz": Vector2(4.1, -1.2), "color": Color(0.28, 0.72, 1.0)},
			]
			for st in starters:
				var pnode := Node3D.new()
				var xz: Vector2 = st["xz"]
				pnode.position = Vector3(xz.x, 0.0, xz.y)
				add_child(pnode)

				var base := MeshInstance3D.new()
				var cm := CylinderMesh.new(); cm.top_radius = 0.62; cm.bottom_radius = 0.76; cm.height = 0.72
				base.mesh = cm; base.material_override = ped_stone
				base.position = Vector3(0.0, 0.36, 0.0)
				pnode.add_child(base)

				var cap := MeshInstance3D.new()
				var capm := CylinderMesh.new(); capm.top_radius = 0.68; capm.bottom_radius = 0.66; capm.height = 0.12
				var capmat := StandardMaterial3D.new(); capmat.albedo_color = Color(0.86, 0.70, 0.34); capmat.roughness = 0.55
				cap.mesh = capm; cap.material_override = capmat
				cap.position = Vector3(0.0, 0.74, 0.0)
				pnode.add_child(cap)

				var gl := OmniLight3D.new()
				gl.position = Vector3(0.0, 1.4, 0.3)
				gl.light_color = st["color"]
				gl.light_energy = 1.2
				gl.omni_range = 4.0
				pnode.add_child(gl)

				var wk_sp := Sprite3D.new()
				var wtex := GameState.load_tex(str(GameState.SPECIES_DB[st["id"]]["sprite"]))
				if wtex != null:
					wk_sp.texture = wtex
					wk_sp.pixel_size = 1.35 / maxf(1.0, float(wtex.get_height()))
					wk_sp.centered = false
					wk_sp.offset = Vector2(-float(wtex.get_width()) * 0.5, 0.0)
				wk_sp.position = Vector3(0.0, 0.75, 0.0)
				wk_sp.rotation_degrees = Vector3(-16.0, 0.0, 0.0)
				wk_sp.double_sided = true
				wk_sp.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
				pnode.add_child(wk_sp)
				_pedestal_nodes[st["id"]] = pnode

				if not GameState.starter_chosen:
					player.interactables.append({
						"kind": "starter_pedestal",
						"label": "Bond with %s (%s)" % [st["name"], st["type"]],
						"pos_xz": xz,
						"walk_xz": xz + Vector2(0.0, 1.3),
						"ring_xz": xz,
						"click_radius": 1.3,
						"starter_data": st,
					})
				elif GameState.starter_species == str(st["id"]):
					wk_sp.visible = false

		"sanctuary_lodge":
			_place_prop("res://assets/sprites/prop-int-fountain.png", Vector2(0.0, -3.5), 3.1)
			_place_prop("res://assets/sprites/prop-int-healer-bed.png", Vector2(-4.4, -2.5), 2.4)
			_place_prop("res://assets/sprites/prop-int-healer-bed.png", Vector2(4.4, -2.5), 2.4, true)
			_place_prop("res://assets/sprites/prop-int-plant.png", Vector2(-5.8, 2.0), 2.0)
			_place_prop("res://assets/sprites/prop-int-plant.png", Vector2(5.8, 2.0), 2.0)
			_place_prop("res://assets/sprites/npc-12-down.png", Vector2(0.0, -1.2), 2.1)
			player.interactables.append({
				"kind": "healer",
				"label": "Speak with Healer Mira (Free Full Heal)",
				"pos_xz": Vector2(0.0, -1.2),
				"walk_xz": Vector2(0.0, 0.2),
				"ring_xz": Vector2(0.0, -1.2),
				"click_radius": 1.8,
			})

		"outfitter_shop":
			_place_prop("res://assets/sprites/prop-int-apothecary.png", Vector2(-4.2, -4.4), 3.1)
			_place_prop("res://assets/sprites/prop-int-display-case.png", Vector2(4.2, -3.8), 2.6)
			_place_prop("res://assets/sprites/prop-int-counter.png", Vector2(0.0, -2.2), 2.3)
			_place_prop("res://assets/sprites/npc-14-down.png", Vector2(0.0, -3.1), 2.1)
			player.interactables.append({
				"kind": "shop",
				"label": "Trade with Merchant Corin",
				"pos_xz": Vector2(0.0, -2.2),
				"walk_xz": Vector2(0.0, -0.5),
				"ring_xz": Vector2(0.0, -2.2),
				"click_radius": 2.0,
				"shop_title": "Outfitter Supply Shop",
				"stock": ["aether_prism", "herb_tonic", "super_tonic", "earthworm_bait", "wooden_rod"],
			})

		"talia_cottage":
			_place_prop("res://assets/sprites/prop-int-fireplace.png", Vector2(-3.5, -4.4), 3.0)
			_place_prop("res://assets/sprites/prop-int-counter.png", Vector2(1.4, -2.4), 2.2)
			_place_prop("res://assets/sprites/prop-int-plant.png", Vector2(5.4, -3.8), 2.0)
			_place_prop("res://assets/sprites/npc-6-down.png", Vector2(1.4, -3.3), 2.05)
			player.interactables.append({
				"kind": "shop",
				"label": "Buy Fresh Pastries at Hearth Bakery",
				"pos_xz": Vector2(1.4, -2.4),
				"walk_xz": Vector2(1.4, -0.8),
				"ring_xz": Vector2(1.4, -2.4),
				"click_radius": 2.0,
				"shop_title": "Talia's Hearth Bakery",
				"stock": ["sunberry_tart", "crisp_sunapple", "blossom_peach"],
			})

		"sunmeadow_home":
			_place_prop("res://assets/sprites/prop-int-fireplace.png", Vector2(0.0, -4.5), 3.0)
			_place_prop("res://assets/sprites/prop-int-bed.png", Vector2(-4.4, -2.6), 2.3)
			_place_prop("res://assets/sprites/prop-int-desk.png", Vector2(4.2, -3.2), 2.3)
			_place_prop("res://assets/sprites/prop-int-bookshelf.png", Vector2(5.2, -4.4), 2.9)
			player.interactables.append({
				"kind": "home_bed",
				"label": "Rest in Your Bed (Heal & Save)",
				"pos_xz": Vector2(-4.4, -2.6),
				"walk_xz": Vector2(-3.0, -1.6),
				"ring_xz": Vector2(-4.4, -2.6),
				"click_radius": 2.0,
			})

		"sunmeadow_barn":
			_place_prop("res://assets/sprites/prop-horse-25d.png", Vector2(-3.8, -2.6), 2.8)
			_place_prop("res://assets/sprites/prop-chicken-25d.png", Vector2(3.6, -1.8), 1.0)
			_place_prop("res://assets/sprites/prop-chicken-25d.png", Vector2(4.6, -2.4), 1.0, true)
			_place_prop("res://assets/sprites/prop-woodpile.png", Vector2(0.0, -3.8), 2.2)
			_place_prop("res://assets/sprites/npc-11-down.png", Vector2(-0.5, -1.2), 2.05)
			player.interactables.append({
				"kind": "resident",
				"label": "Chat with Stablehand",
				"pos_xz": Vector2(-0.5, -1.2),
				"walk_xz": Vector2(-0.5, 0.2),
				"ring_xz": Vector2(-0.5, -1.2),
				"click_radius": 1.6,
				"speaker": "Stablehand",
				"lines": ["The barn loft is stacked high with sweet autumn hay! Come visit the horses anytime you're passing through the southern farmlands."],
			})

		_:
			# Cozy villager cottage (Rowan, Kael, Orin, Fern, Pip)
			_place_prop("res://assets/sprites/prop-int-fireplace.png", Vector2(0.0, -4.5), 2.9)
			_place_prop("res://assets/sprites/prop-int-bookshelf.png", Vector2(-4.5, -4.3), 2.9)
			_place_prop("res://assets/sprites/prop-int-desk.png", Vector2(4.2, -3.4), 2.2)
			_place_prop("res://assets/sprites/prop-int-bed.png", Vector2(-4.6, 0.2), 2.2)
			_place_prop("res://assets/sprites/npc-10-down.png", Vector2(0.6, -1.6), 2.05)
			player.interactables.append({
				"kind": "resident",
				"label": "Talk with Villager",
				"pos_xz": Vector2(0.6, -1.6),
				"walk_xz": Vector2(0.6, -0.2),
				"ring_xz": Vector2(0.6, -1.6),
				"click_radius": 1.6,
				"speaker": _get_interior_title(int_id) + " Host",
				"lines": ["Make yourself right at home, %s! Sunmeadow Village has always been proud of its young Wildbound initiates." % GameState.player_name],
			})

func _register_exit_mat() -> void:
	player.interactables.append({
		"kind": "exit_door",
		"label": "Step Outside to Sunmeadow Village",
		"pos_xz": Vector2(0.0, 4.2),
		"walk_xz": Vector2(0.0, 3.6),
		"ring_xz": Vector2(0.0, 4.2),
		"click_radius": 2.0,
	})

func _on_interact(target: Dictionary) -> void:
	var kind: String = str(target.get("kind", ""))
	match kind:
		"exit_door":
			GameState.current_interior_id = ""
			GameState.save_game()
			get_tree().change_scene_to_file("res://scenes/sunmeadow_playable.tscn")

		"aldric":
			if not GameState.starter_chosen:
				var choices: Array[Dictionary] = [
					{"label": "Bond with Bramblet (Verdant)", "color": Color(0.18, 0.44, 0.22), "callback": func(): _complete_bonding("bramblet")},
					{"label": "Bond with Blazeling (Ember)", "color": Color(0.56, 0.22, 0.14), "callback": func(): _complete_bonding("blazeling")},
					{"label": "Bond with Morphkin (Tide)", "color": Color(0.16, 0.34, 0.56), "callback": func(): _complete_bonding("morphkin")},
				]
				hud.open_dialogue(
					"Guildmaster Aldric",
					[
						"Ah, %s! Welcome to the Wildbound Guildhall. Today marks your Bonding Rite as an Initiate of Solara." % GameState.player_name,
						"Before you stand three rare starter Wildkin: sturdy Bramblet (Verdant), swift Blazeling (Ember), and resilient Morphkin (Tide). Which partner calls to you?",
					],
					"res://assets/sprites/portrait-aldric.png",
					choices
				)
			else:
				hud.open_dialogue(
					"Guildmaster Aldric",
					[
						"You and %s already share a remarkable bond, %s!" % [GameState.SPECIES_DB[GameState.starter_species]["name"], GameState.player_name],
						"Try shaking the fruit trees in Sunmeadow Village to train Harvesting, cast a fishing line along the riverbend, or explore the outer meadows to catch wild Wildkin!",
					],
					"res://assets/sprites/portrait-aldric.png"
				)

		"starter_pedestal":
			if GameState.starter_chosen:
				hud.show_toast("You have already completed your Bonding Rite!")
				return
			var st: Dictionary = target["starter_data"]
			var sp_id: String = str(st["id"])
			hud.open_dialogue(
				"Starter Pedestal — %s (%s)" % [st["name"], st["type"]],
				["%s looks up at you eagerly with bright eyes. Would you like to choose %s as your first Wildkin partner?" % [st["name"], st["name"]]],
				str(GameState.SPECIES_DB[sp_id]["sprite"]),
				[{"label": "Yes! Bond with %s" % st["name"], "color": Color(0.20, 0.46, 0.24), "callback": func(): _complete_bonding(sp_id)}]
			)

		"healer":
			GameState.heal_party_full()
			GameState.save_game()
			hud.open_dialogue(
				"Healer Mira",
				["Welcome to Sanctuary Lodge! I have restored your Wildkin party to full health — completely free of charge. Travel safely!"],
				"res://assets/sprites/npc-12-down.png"
			)

		"shop":
			var stock_arr: Array[String] = []
			for s in target["stock"]:
				stock_arr.append(str(s))
			hud.open_shop_modal(str(target["shop_title"]), stock_arr)

		"home_bed":
			GameState.heal_party_full()
			GameState.save_game()
			hud.show_toast("Rested warmly at home — your Wildkin are fully healed and your adventure is saved!")

		"resident":
			var lns: Array[String] = []
			for ln in target["lines"]:
				lns.append(str(ln))
			hud.open_dialogue(str(target["speaker"]), lns)

func _complete_bonding(sp_id: String) -> void:
	GameState.choose_starter(sp_id)
	if _pedestal_nodes.has(sp_id):
		var pn: Node3D = _pedestal_nodes[sp_id]
		for c in pn.get_children():
			if c is Sprite3D:
				c.visible = false
	# Remove starter pedestal triggers so they can't double-trigger
	var kept: Array[Dictionary] = []
	for it in player.interactables:
		if str(it.get("kind", "")) != "starter_pedestal":
			kept.append(it)
	player.interactables = kept

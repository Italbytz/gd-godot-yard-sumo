class_name MainRollGame
extends Node3D

const RollConfig = preload("res://scripts/config.gd")
const RollStateManager = preload("res://scripts/state_manager.gd")
const PlayerBall = preload("res://scripts/player_ball.gd")
const MousetrapHazard = preload("res://scripts/mousetrap.gd")
const SharedArenaCamera = preload("res://scripts/shared_camera.gd")
const BaseArena = preload("res://scripts/arenas/base_arena.gd")
const PureRingArena = preload("res://scripts/arenas/pure_ring.gd")
const ClassicRingArena = preload("res://scripts/arenas/classic_ring.gd")
const DizzySpinnerArena = preload("res://scripts/arenas/dizzy_spinner.gd")
const ArcadeArenaPicker = preload("res://addons/arcade_ui/arcade_arena_picker.gd")
const WobblySeesawArena = preload("res://scripts/arenas/wobbly_seesaw.gd")
const BumperPinballArena = preload("res://scripts/arenas/bumper_pinball.gd")
const IMPACT_SHOCKWAVE_SHADER := preload("res://assets/shaders/impact_shockwave.gdshader")
const IceSlickArena = preload("res://scripts/arenas/ice_slick.gd")
const WindyFansArena = preload("res://scripts/arenas/windy_fans.gd")
const SkyPopupsArena = preload("res://scripts/arenas/sky_popups.gd")
const CatapultTowerArena = preload("res://scripts/arenas/catapult_tower.gd")
const ElevatorLifterArena = preload("res://scripts/arenas/elevator_lifter.gd")
const RollSoundManager = preload("res://scripts/sound_manager.gd")
const RollImpactParticles = preload("res://scripts/impact_particles.gd")
const PowerUpSpawner = preload("res://scripts/powerup_spawner.gd")
const PowerUpToken = preload("res://scripts/powerup_token.gd")
const LeaderboardManager = preload("res://scripts/leaderboard_manager.gd")
const Trophy3D = preload("res://scripts/trophy_3d.gd")
const ArcadeNav = preload("res://addons/arcade_ui/arcade_nav.gd")
const ArcadeTheme = preload("res://addons/arcade_ui/arcade_theme.gd")
const ArcadeThemes = preload("res://addons/arcade_ui/arcade_themes.gd")
const ArcadePauseOverlay = preload("res://addons/arcade_ui/arcade_pause_overlay.gd")
const ArcadeTouchOverlay = preload("res://addons/arcade_ui/arcade_touch_overlay.gd")
const ArcadePlayerCard = preload("res://addons/arcade_ui/arcade_player_card.gd")
const ArcadeMenuShell = preload("res://addons/arcade_ui/arcade_menu_shell.gd")
const ArcadeLogoIntro = preload("res://addons/arcade_ui/arcade_logo_intro.gd")
const ArcadeDefaults = preload("res://addons/arcade_ui/arcade_defaults.gd")
const ArcadeMatchOverOverlay = preload("res://addons/arcade_ui/arcade_match_over_overlay.gd")
const ArcadeLeaderboard = preload("res://addons/arcade_ui/arcade_leaderboard.gd")
const ArcadeRankings = preload("res://addons/arcade_ui/arcade_rankings.gd")
const ArcadeLeaderboardView = preload("res://addons/arcade_ui/arcade_leaderboard_view.gd")
const ArcadeNameModal = preload("res://addons/arcade_ui/arcade_name_modal.gd")

var state_manager: RollStateManager
var leaderboard: LeaderboardManager
var current_arena: BaseArena
var selected_arena_type: BaseArena.ArenaType = BaseArena.ArenaType.PURE_RING
var selected_theme_idx: int = 0
var _world_env: Environment
var _sun_light: DirectionalLight3D
var _pause_theme_btn: Button
var arena_pool: Array[int] = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9]
var random_arena_order: bool = true
var _arena_rng := RandomNumberGenerator.new()
var sound_manager: RollSoundManager
var impact_particles: RollImpactParticles
var powerup_spawner: PowerUpSpawner
var active_trophy: Trophy3D
var powerups_enabled: bool = true

var player1: PlayerBall
var player2: PlayerBall
var player3: PlayerBall
var player4: PlayerBall
var players: Array[PlayerBall] = []
var camera: SharedArenaCamera

var ui_lobby_panel: Control
var ui_pause_overlay: ArcadePauseOverlay
var ui_match_over_overlay: ArcadeMatchOverOverlay
var ui_touch_overlay: ArcadeTouchOverlay
var ui_slot_btns: Array[Button] = []
var ui_slot_cards: Array[ArcadePlayerCard] = []
var player_names: Array[String] = ["P1", "P2", "P3", "P4"]
var couch_lb: ArcadeLeaderboard
var rankings: ArcadeRankings
var ui_lb_view: ArcadeLeaderboardView
var rankings_eternal := false
var match_knockouts := {}
var match_falls := {}
var ui_name_modal: ArcadeNameModal
var ui_lb_table_lbl: Label
var ui_arena_picker: ArcadeArenaPicker
var ui_lobby_start_btn: Button
var ui_arena_card: Panel
var ui_arena_title_label: Label
var ui_arena_desc_label: Label

var ui_options_card: Panel
var ui_mode_label: Label
var ui_mode_toggle_btn: Button
var ui_time_toggle_btn: Button
var ui_powerup_label: Label
var ui_powerup_toggle_btn: Button
var ui_leaderboard_btn: Button

var ui_leaderboard_modal: Control
var ui_leaderboard_content_label: Label
var ui_leaderboard_close_btn: Button
var ui_leaderboard_reset_btn: Button

var ui_slot_labels: Array[Label] = []
var ui_timer_label: Label
var ui_series_label: Label
var ui_score_labels: Dictionary = {}
var ui_status_label: Label
var ui_hud_container: Control

const SLOT_CONTROL_OPTIONS = [
	PlayerBall.ControlType.HUMAN_KB1,
	PlayerBall.ControlType.HUMAN_KB2,
	PlayerBall.ControlType.GAMEPAD_0,
	PlayerBall.ControlType.GAMEPAD_1,
	PlayerBall.ControlType.GAMEPAD_2,
	PlayerBall.ControlType.GAMEPAD_3,
	PlayerBall.ControlType.AI_BOT,
	PlayerBall.ControlType.OFF
]

func _ready() -> void:
	var has_qa_shot := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			has_qa_shot = true
			break
	if not has_qa_shot:
		add_child(ArcadeLogoIntro.new())
	leaderboard = LeaderboardManager.new()
	
	state_manager = RollStateManager.new()
	state_manager.state_changed.connect(_on_state_changed)
	state_manager.score_updated.connect(_on_score_updated)
	state_manager.timer_updated.connect(_on_timer_updated)
	state_manager.series_score_updated.connect(_on_series_score_updated)
	state_manager.player_knocked_out.connect(_on_rankings_knockout)
	state_manager.round_finished.connect(_on_round_finished)
	state_manager.tournament_finished.connect(_on_tournament_finished)
	state_manager.match_finished.connect(_on_match_finished)
	
	_build_scene()
	_build_ui()
	
	state_manager.enter_lobby(_get_active_player_ids())
	_handle_qa_cli_args()


func _handle_qa_cli_args() -> void:
	var shot_path := ""
	var arena_idx := -1
	var wait_sec := 1.2
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shot="):
			shot_path = arg.substr(7)
		elif arg.begins_with("--arena="):
			arena_idx = int(arg.substr(8))
		elif arg.begins_with("--wait="):
			wait_sec = maxf(0.1, float(arg.substr(7)))
	if shot_path.is_empty():
		return
	if arena_idx >= 0:
		selected_arena_type = posmod(arena_idx, 6) as BaseArena.ArenaType
		arena_pool = [int(selected_arena_type)]
	for i in range(players.size()):
		if is_instance_valid(players[i]):
			players[i].set_control_type(PlayerBall.ControlType.AI_BOT)
	start_match_from_lobby()
	await get_tree().create_timer(wait_sec).timeout
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img != null:
		var err := img.save_png(shot_path)
		print("[QA] Saved screenshot to %s (err=%d)" % [shot_path, err])
	get_tree().quit(0)

func _build_scene() -> void:
	# 1. Umwelt, Skybox & Lighting (Global für alle Arenen)
	var env = Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky = Sky.new()
	var skybox_path = "res://assets/textures/skybox_celestial.jpg"
	if ResourceLoader.exists(skybox_path):
		var pano_mat = PanoramaSkyMaterial.new()
		pano_mat.panorama = load(skybox_path)
		sky.sky_material = pano_mat
	else:
		var proc_sky = ProceduralSkyMaterial.new()
		proc_sky.sky_top_color = Color(0.2, 0.35, 0.6)
		proc_sky.sky_horizon_color = Color(0.65, 0.72, 0.82)
		proc_sky.ground_bottom_color = Color(0.12, 0.14, 0.18)
		proc_sky.ground_horizon_color = Color(0.35, 0.4, 0.48)
		sky.sky_material = proc_sky
	env.sky = sky
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.glow_enabled = true
	env.glow_intensity = 0.4
	env.glow_bloom = 0.15
	
	var world_env = WorldEnvironment.new()
	world_env.name = "WorldEnvironment"
	world_env.environment = env
	_world_env = env
	add_child(world_env)
	
	var light = DirectionalLight3D.new()
	light.name = "SunLight"
	light.position = Vector3(10, 20, 10)
	light.rotation_degrees = Vector3(-50, 45, 0)
	light.shadow_enabled = true
	_sun_light = light
	add_child(light)
	
	# 2. Audio & Visual Juice Systems
	sound_manager = RollSoundManager.new()
	add_child(sound_manager)
	
	impact_particles = RollImpactParticles.new()
	add_child(impact_particles)
	
	# 3. Phase 3: Power-Up Spawner
	powerup_spawner = PowerUpSpawner.new()
	powerup_spawner.name = "PowerUpSpawner"
	powerup_spawner.enabled = powerups_enabled
	add_child(powerup_spawner)
	
	# 4. 4 Spieler-Kugeln mit smarten Gamepad-Auto-Defaults
	var slot_defaults := ArcadeDefaults.detect_slot_modes(4)
	var p1_ctrl: PlayerBall.ControlType = (PlayerBall.ControlType.GAMEPAD_0 + slot_defaults[0]["device"]) as PlayerBall.ControlType if slot_defaults[0]["kind"] == "gamepad" else PlayerBall.ControlType.HUMAN_KB1
	var p2_ctrl: PlayerBall.ControlType = (PlayerBall.ControlType.GAMEPAD_0 + slot_defaults[1]["device"]) as PlayerBall.ControlType if slot_defaults[1]["kind"] == "gamepad" else PlayerBall.ControlType.AI_BOT
	var p3_ctrl: PlayerBall.ControlType = (PlayerBall.ControlType.GAMEPAD_0 + slot_defaults[2]["device"]) as PlayerBall.ControlType if slot_defaults[2]["kind"] == "gamepad" else PlayerBall.ControlType.OFF
	var p4_ctrl: PlayerBall.ControlType = (PlayerBall.ControlType.GAMEPAD_0 + slot_defaults[3]["device"]) as PlayerBall.ControlType if slot_defaults[3]["kind"] == "gamepad" else PlayerBall.ControlType.OFF
	var p_configs = [
		{"id": 1, "name": "Player1_Red", "color": Color(0.95, 0.25, 0.25), "pos": Vector3(-5.0, RollConfig.BALL_RADIUS + 0.1, 0.0), "ctrl": p1_ctrl},
		{"id": 2, "name": "Player2_Blue", "color": Color(0.2, 0.55, 0.95), "pos": Vector3(5.0, RollConfig.BALL_RADIUS + 0.1, 0.0), "ctrl": p2_ctrl},
		{"id": 3, "name": "Player3_Yellow", "color": Color(0.95, 0.85, 0.15), "pos": Vector3(0.0, RollConfig.BALL_RADIUS + 0.1, -5.0), "ctrl": p3_ctrl},
		{"id": 4, "name": "Player4_Green", "color": Color(0.25, 0.85, 0.35), "pos": Vector3(0.0, RollConfig.BALL_RADIUS + 0.1, 5.0), "ctrl": p4_ctrl}
	]
	
	players.clear()
	for cfg in p_configs:
		var p = PlayerBall.new()
		p.name = cfg["name"]
		p.player_id = cfg["id"]
		p.ball_color = cfg["color"]
		p.position = cfg["pos"]
		p.set_control_type(cfg["ctrl"])
		p.fell_off.connect(_on_player_fell_off)
		p.impact_occurred.connect(_on_ball_impact)
		p.boost_triggered.connect(_on_ball_boost)
		p.respawned.connect(_on_player_respawned)
		add_child(p)
		players.append(p)
	
	player1 = players[0]
	player2 = players[1]
	player3 = players[2]
	player4 = players[3]
	
	for p in players:
		p.potential_targets = players
	player1.target_opponent = player2
	player2.target_opponent = player1
	
	# 5. Shared Camera
	camera = SharedArenaCamera.new()
	camera.name = "SharedCamera"
	camera.position = Vector3(0, RollConfig.CAMERA_BASE_HEIGHT, RollConfig.CAMERA_MIN_DISTANCE)
	camera.target_nodes = players
	camera.current = true
	add_child(camera)
	
	# 6. Aktive Arena laden
	_arena_rng.randomize()
	_load_arena(selected_arena_type)

func _build_ui() -> void:
	var canvas = CanvasLayer.new()
	canvas.name = "UI"
	
	# --- In-Game HUD ---
	ui_hud_container = Control.new()
	ui_hud_container.set_anchors_preset(Control.PRESET_FULL_RECT)
	canvas.add_child(ui_hud_container)
	
	# Tournament Series Tracker Banner oben
	ui_series_label = Label.new()
	ui_series_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ui_series_label.position = Vector2(240, 6)
	ui_series_label.size = Vector2(800, 26)
	ui_series_label.add_theme_font_size_override("font_size", 18)
	ui_series_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
	ui_hud_container.add_child(ui_series_label)
	
	# Timer
	ui_timer_label = Label.new()
	ui_timer_label.text = "60.0"
	ui_timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ui_timer_label.position = Vector2(540, 32)
	ui_timer_label.size = Vector2(200, 48)
	ui_timer_label.add_theme_font_size_override("font_size", 34)
	ui_hud_container.add_child(ui_timer_label)
	
	# Player Scores (P1 Red, P2 Blue, P3 Yellow, P4 Green)
	var score_positions = [
		Vector2(40, 20), Vector2(980, 20),
		Vector2(40, 60), Vector2(980, 60)
	]
	var p_names = ["P1 (Red)", "P2 (Blue)", "P3 (Yellow)", "P4 (Green)"]
	var p_colors = [Color(1.0, 0.3, 0.3), Color(0.3, 0.6, 1.0), Color(0.95, 0.85, 0.2), Color(0.3, 0.9, 0.4)]
	
	ui_score_labels.clear()
	for i in range(4):
		var lbl = Label.new()
		lbl.text = "%s: 0" % p_names[i]
		lbl.position = score_positions[i]
		lbl.add_theme_font_size_override("font_size", 24)
		lbl.add_theme_color_override("font_color", p_colors[i])
		ui_hud_container.add_child(lbl)
		ui_score_labels[i + 1] = lbl
	
	# Status / Countdown / Winner Banner
	ui_status_label = Label.new()
	ui_status_label.text = "READY..."
	ui_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ui_status_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	ui_status_label.position = Vector2(200, 240)
	ui_status_label.size = Vector2(880, 160)
	ui_status_label.add_theme_font_size_override("font_size", 42)
	ui_hud_container.add_child(ui_status_label)
	
	var in_game_hint = Label.new()
	in_game_hint.text = "[R]: Neustart  |  [ESC]: Zurück zur Lobby  |  [B]: P2 Bot Toggle"
	in_game_hint.position = Vector2(40, 670)
	in_game_hint.add_theme_font_size_override("font_size", 16)
	in_game_hint.add_theme_color_override("font_color", Color(0.85, 0.85, 0.85, 0.75))
	ui_hud_container.add_child(in_game_hint)
	
	# --- Pre-Match Hauptmenü (ClanBomber-Stil via ArcadeMenuShell) ---
	var shell := ArcadeMenuShell.new("YARD SUMO")
	shell.auto_lobby_music = false
	shell.apply_theme_preset(ArcadeTheme.Preset.RETRO_GOLD)
	shell.start_requested.connect(start_match_from_lobby)
	shell.master_volume_changed.connect(func(v: float) -> void:
		if sound_manager:
			sound_manager.set_master_volume(v)
	)
	shell.music_volume_changed.connect(func(v: float) -> void:
		if sound_manager:
			sound_manager.set_music_volume(v)
	)
	shell.sfx_volume_changed.connect(func(v: float) -> void:
		if sound_manager:
			sound_manager.set_sfx_volume(v)
	)
	shell.touch_toggled.connect(func() -> void:
		if ui_touch_overlay:
			ui_touch_overlay.toggle_touch_overlay()
	)
	ui_lobby_panel = shell

	# Subpage: PLAYERS
	couch_lb = ArcadeLeaderboard.new("roll_and_rumble")
	rankings = ArcadeRankings.new("roll_and_rumble")
	ui_slot_labels.clear()
	ui_slot_btns.clear()
	ui_slot_cards.clear()
	var cards_row := HBoxContainer.new()
	cards_row.add_theme_constant_override("separation", 16)
	cards_row.alignment = BoxContainer.ALIGNMENT_CENTER
	cards_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	shell.players_box.add_child(cards_row)
	for i in range(4):
		var card := ArcadePlayerCard.new(i, p_colors[i], false)
		card.custom_minimum_size = Vector2(205, 310)
		card.control_cycled.connect(cycle_player_slot)
		card.name_clicked.connect(_on_slot_name_clicked)
		cards_row.add_child(card)
		card.set_title(p_names[i], p_colors[i])
		card.set_player_name(player_names[i])
		ui_slot_cards.append(card)
		ui_slot_labels.append(card.status_label)
		card.ctrl_btn.text = "STEUERUNG"
		ui_slot_btns.append(card.ctrl_btn)

	# Subpage: ARENA
	ui_arena_picker = ArcadeArenaPicker.new()
	ui_arena_picker.min_enabled = 0
	var rr_items: Array[Dictionary] = _build_sumo_arena_items()
	ui_arena_picker.set_arenas(rr_items)
	ui_arena_picker.set_extra_actions([
		{"id": "order", "label": "REIHENFOLGE: ZUFÄLLIG" if random_arena_order else "REIHENFOLGE: DER REIHE NACH"},
	])
	shell.locale_changed.connect(func(_loc: String) -> void:
		ui_arena_picker.set_arenas(_build_sumo_arena_items())
		_update_menu_summary()
	)
	ui_arena_picker.action_pressed.connect(func(action_id: String) -> void:
		if action_id == "order":
			random_arena_order = not random_arena_order
			ui_arena_picker.update_extra_action_label("order", "REIHENFOLGE: ZUFÄLLIG" if random_arena_order else "REIHENFOLGE: DER REIHE NACH")
			_update_menu_summary()
	)
	ui_arena_picker.arena_focused.connect(func(aid: String) -> void:
		selected_arena_type = int(aid) as BaseArena.ArenaType
		_load_arena(selected_arena_type)
	)
	ui_arena_picker.pool_changed.connect(func(ids: Array[String]) -> void:
		arena_pool.clear()
		for s in ids:
			arena_pool.append(int(s))
		if not arena_pool.is_empty() and not arena_pool.has(int(selected_arena_type)):
			selected_arena_type = arena_pool[0] as BaseArena.ArenaType
			_load_arena(selected_arena_type)
		else:
			_update_menu_summary()
	)
	shell.arena_box.add_child(ui_arena_picker)
	var t_ids := ArcadeThemes.all_ids()
	ui_arena_picker.set_extra_actions([{"id": "theme", "label": "THEME: %s" % ArcadeThemes.display_name(t_ids[selected_theme_idx]).to_upper(), "callback": Callable(self, "_cycle_yard_theme")}])
	shell.wire_arena_picker(ui_arena_picker, ArcadeMenuShell.Page.ARENA)

	# Subpage: MATCH & REGELN
	ui_mode_label = Label.new()
	ui_mode_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ui_mode_label.add_theme_font_size_override("font_size", 20)
	shell.match_box.add_child(ui_mode_label)

	const ArcadeTournament = preload("res://addons/arcade_ui/arcade_tournament.gd")
	var series_ctrls := ArcadeTournament.build_match_controls(shell.match_box, ArcadeTournament.Mode.SINGLE, 3, 2, 10, func(m: int, tgt: int):
		if state_manager:
			state_manager.custom_required_wins = 0
			state_manager.custom_fixed_rounds = 0
			match m:
				ArcadeTournament.Mode.SINGLE:
					state_manager.set_match_mode(RollStateManager.MatchMode.SINGLE_MATCH)
				ArcadeTournament.Mode.FIRST_TO:
					state_manager.set_match_mode(RollStateManager.MatchMode.BEST_OF_3)
					state_manager.custom_required_wins = tgt
				ArcadeTournament.Mode.FIXED_ROUNDS:
					state_manager.set_match_mode(RollStateManager.MatchMode.BEST_OF_5)
					state_manager.custom_fixed_rounds = tgt
		_on_series_score_updated(state_manager.series_scores if state_manager else {})
		_update_menu_summary()
	)
	ui_mode_toggle_btn = series_ctrls["mode_btn"]
	var ui_target_toggle_btn: Button = series_ctrls["target_btn"]

	ui_time_toggle_btn = Button.new()
	ui_time_toggle_btn.text = "◀ SPIELZEIT: %s ▶" % RollConfig.match_duration_label()
	ui_time_toggle_btn.custom_minimum_size = Vector2(320, 46)
	ui_time_toggle_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ui_time_toggle_btn.pressed.connect(func() -> void:
		RollConfig.cycle_match_duration(1, true)
		ui_time_toggle_btn.text = "◀ SPIELZEIT: %s ▶" % RollConfig.match_duration_label()
		_update_menu_summary()
	)
	shell.match_box.add_child(ui_time_toggle_btn)

	ui_powerup_label = Label.new()
	ui_powerup_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ui_powerup_label.add_theme_font_size_override("font_size", 20)
	shell.match_box.add_child(ui_powerup_label)

	ui_powerup_toggle_btn = Button.new()
	ui_powerup_toggle_btn.custom_minimum_size = Vector2(320, 46)
	ui_powerup_toggle_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ui_powerup_toggle_btn.pressed.connect(toggle_powerups)
	shell.match_box.add_child(ui_powerup_toggle_btn)
	shell.wire_subpage_focus(ArcadeMenuShell.Page.MATCH, [ui_mode_toggle_btn, ui_target_toggle_btn, ui_time_toggle_btn, ui_powerup_toggle_btn])

	# Subpage: EXTRA (Bestenliste)
	shell.enable_extra_page("BESTENLISTE")
	ui_lb_view = ArcadeLeaderboardView.new()
	ui_lb_view.setup(rankings, {}, "ko_rate", "knockouts", null, true, {
		"highscores": {
			"metric": "ko_rate",
			"tie_breaker": "knockouts",
			"columns": {"ko_rate": "KO/R·G", "knockouts": "KOS", "falls": "STÜRZE", "rounds": "RUNDEN"},
			"options": {"min_wins": 1},
		},
		"eternal": {
			"metric": "damped_win_rate",
			"tie_breaker": "wins",
			"columns": {"win_rate": "SIEG-%", "wins": "SIEGE", "knockouts": "KOS", "falls": "STÜRZE"},
		},
	})
	shell.extra_box.add_child(ui_lb_view)

	ui_leaderboard_btn = Button.new()
	ui_leaderboard_btn.text = "DETAIL-STATISTIK"
	ui_leaderboard_btn.custom_minimum_size = Vector2(240, 42)
	ui_leaderboard_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ui_leaderboard_btn.pressed.connect(func() -> void: toggle_leaderboard(true))
	shell.extra_box.add_child(ui_leaderboard_btn)
	shell.wire_subpage_focus(ArcadeMenuShell.Page.EXTRA, [ui_lb_view.toggle_btn, ui_lb_view.reset_btn, ui_leaderboard_btn])

	shell.enable_help_page("HILFE")
	var help_lbl := RichTextLabel.new()
	help_lbl.bbcode_enabled = true
	help_lbl.scroll_active = true
	help_lbl.custom_minimum_size = Vector2(740, 320)
	help_lbl.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	help_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	help_lbl.text = "\n".join([
		"[color=#66aaff][b]STEUERUNG:[/b][/color]",
		"  • [b]Spieler 1:[/b] WASD + Leertaste (Boost)",
		"  • [b]Spieler 2:[/b] Pfeiltasten + Enter (Boost)",
		"  • [b]Gamepad:[/b] Linker Stick / D-Pad + A (Boost)",
		"",
		"[color=#ffaa44][b]ZIEL & ARENEN:[/b][/color]",
		"  Stoße deine Gegner von der Plattform! Wer übrig bleibt, gewinnt die Runde.",
		"  Arenen: Sumo, Classic, Spinner, Seesaw, Pinball, Ice (mit Fallen & Zufalls-Events).",
		"",
		"[color=#66ff66][b]POWER-UPS:[/b][/color]",
		"  • [b]Amboss:[/b] 3× Masse — rammt Gegner mühelos weg.",
		"  • [b]Stachelkugel:[/b] 2× Stoßimpuls bei Kollisionen.",
		"  • [b]Nitro-Jet:[/b] 3 Sofort-Boosts ohne Abklingzeit.",
		"  • [b]Geisterkugel:[/b] Gleitet durch Hindernisse hindurch.",
		"  • [b]Frost-Aura:[/b] Hinterlässt eine rutschige Glatteis-Spur.",
		"  • [b]Gravitations-Magnet:[/b] Zieht nahe Gegner zu dir heran.",
	])
	shell.help_box.add_child(help_lbl)

	canvas.add_child(ui_lobby_panel)
	call_deferred("_setup_lobby_focus")

	ui_pause_overlay = ArcadePauseOverlay.new()
	_pause_theme_btn = ui_pause_overlay.add_custom_button("THEME: %s" % ArcadeThemes.display_name(ArcadeThemes.all_ids()[selected_theme_idx]).to_upper(), func() -> void:
		_cycle_yard_theme()
	)
	ui_pause_overlay.restarted.connect(func() -> void:
		if state_manager:
			state_manager.reset_match()
	)
	ui_pause_overlay.returned_to_lobby.connect(return_to_lobby)
	ui_pause_overlay.master_volume_changed.connect(func(v: float) -> void:
		if sound_manager:
			sound_manager.set_master_volume(v)
	)
	ui_pause_overlay.music_volume_changed.connect(func(v: float) -> void:
		if sound_manager:
			sound_manager.set_music_volume(v)
	)
	ui_pause_overlay.sfx_volume_changed.connect(func(v: float) -> void:
		if sound_manager:
			sound_manager.set_sfx_volume(v)
	)
	canvas.add_child(ui_pause_overlay)

	ui_match_over_overlay = ArcadeMatchOverOverlay.new()
	ui_match_over_overlay.rematch_pressed.connect(func() -> void:
		_clear_trophy()
		if state_manager:
			match_knockouts.clear()
			match_falls.clear()
			state_manager.start_series(_get_active_player_ids())
	)
	ui_match_over_overlay.lobby_pressed.connect(return_to_lobby)
	canvas.add_child(ui_match_over_overlay)

	ui_name_modal = ArcadeNameModal.new()
	ui_name_modal.name_confirmed.connect(func(slot_idx: int, new_name: String) -> void:
		player_names[slot_idx] = new_name
		if slot_idx < ui_slot_cards.size():
			ui_slot_cards[slot_idx].set_player_name(new_name)
		if couch_lb:
			couch_lb.add_recent_name(new_name)
	)
	canvas.add_child(ui_name_modal)

	ui_touch_overlay = ArcadeTouchOverlay.new()
	ui_touch_overlay.primary_label = "BOOST"
	ui_touch_overlay.pause_pressed.connect(func() -> void:
		if ui_pause_overlay:
			ui_pause_overlay.open()
	)
	ui_touch_overlay.primary_pressed.connect(func() -> void:
		if player1:
			player1.external_boost_pressed = true
	)
	add_child(ui_touch_overlay)
	ui_pause_overlay.set_touch_mode(ui_touch_overlay.is_touch_active)
	
	# --- Modale Bestenliste (Overlay) ---
	ui_leaderboard_modal = Control.new()
	ui_leaderboard_modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui_leaderboard_modal.visible = false
	
	var lb_bg = ColorRect.new()
	lb_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	lb_bg.color = Color(0.04, 0.06, 0.1, 0.94)
	ui_leaderboard_modal.add_child(lb_bg)
	
	var lb_panel = Panel.new()
	lb_panel.position = Vector2(140, 60)
	lb_panel.size = Vector2(1000, 600)
	ui_leaderboard_modal.add_child(lb_panel)
	
	var lb_title = Label.new()
	lb_title.text = tr("LB_TITLE") if tr("LB_TITLE") != "LB_TITLE" else "🏆 YARD SUMO — EWIGE BESTENLISTE 🏆"
	lb_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lb_title.position = Vector2(20, 20)
	lb_title.size = Vector2(960, 45)
	lb_title.add_theme_font_size_override("font_size", 28)
	lb_title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
	lb_panel.add_child(lb_title)
	
	ui_leaderboard_content_label = Label.new()
	ui_leaderboard_content_label.position = Vector2(40, 80)
	ui_leaderboard_content_label.size = Vector2(920, 420)
	ui_leaderboard_content_label.add_theme_font_size_override("font_size", 18)
	ui_leaderboard_content_label.add_theme_color_override("font_color", Color(0.92, 0.95, 1.0))
	lb_panel.add_child(ui_leaderboard_content_label)
	
	ui_leaderboard_close_btn = Button.new()
	ui_leaderboard_close_btn.position = Vector2(620, 520)
	ui_leaderboard_close_btn.size = Vector2(340, 48)
	ui_leaderboard_close_btn.text = "SCHLIESSEN"
	ui_leaderboard_close_btn.add_theme_font_size_override("font_size", 18)
	ui_leaderboard_close_btn.pressed.connect(func(): toggle_leaderboard(false))
	lb_panel.add_child(ui_leaderboard_close_btn)
	
	ui_leaderboard_reset_btn = Button.new()
	ui_leaderboard_reset_btn.position = Vector2(40, 520)
	ui_leaderboard_reset_btn.size = Vector2(260, 48)
	ui_leaderboard_reset_btn.text = "STATISTIKEN ZURÜCKSETZEN"
	ui_leaderboard_reset_btn.add_theme_font_size_override("font_size", 16)
	ui_leaderboard_reset_btn.pressed.connect(_on_leaderboard_reset_pressed)
	lb_panel.add_child(ui_leaderboard_reset_btn)
	
	canvas.add_child(ui_leaderboard_modal)
	add_child(canvas)
	
	_update_lobby_ui()
	_update_menu_summary()
	_update_arena_ui()
	_update_menu_summary()
	_update_powerup_ui()
	_update_mode_ui()
	_update_menu_summary()

func _update_lobby_ui() -> void:
	for i in range(players.size()):
		var p = players[i]
		var txt = _get_control_type_name(p.control_type)
		ui_slot_labels[i].text = txt
		
		# Score Label Sichtbarkeit
		if ui_score_labels.has(p.player_id):
			ui_score_labels[p.player_id].visible = (p.control_type != PlayerBall.ControlType.OFF)

func _get_control_type_name(ct: PlayerBall.ControlType) -> String:
	match ct:
		PlayerBall.ControlType.OFF:
			return "[ INAKTIV ]\n(OFF)"
		PlayerBall.ControlType.HUMAN_KB1:
			return "SPIELER\n(Tastatur 1: WASD + Space)"
		PlayerBall.ControlType.HUMAN_KB2:
			return "SPIELER\n(Tastatur 2: Pfeile + Enter)"
		PlayerBall.ControlType.GAMEPAD_0:
			return "SPIELER\n(Gamepad 1: Stick + A)"
		PlayerBall.ControlType.GAMEPAD_1:
			return "SPIELER\n(Gamepad 2: Stick + A)"
		PlayerBall.ControlType.GAMEPAD_2:
			return "SPIELER\n(Gamepad 3: Stick + A)"
		PlayerBall.ControlType.GAMEPAD_3:
			return "SPIELER\n(Gamepad 4: Stick + A)"
		PlayerBall.ControlType.AI_BOT:
			return "KI-BOT\n(Autonomes Steering)"
	return "UNKNOWN"

func cycle_player_slot(index: int) -> void:
	if index < 0 or index >= players.size():
		return
	var p = players[index]
	var cur_idx = SLOT_CONTROL_OPTIONS.find(p.control_type)
	var next_idx = (cur_idx + 1) % SLOT_CONTROL_OPTIONS.size()
	p.set_control_type(SLOT_CONTROL_OPTIONS[next_idx])
	_update_lobby_ui()
	_update_menu_summary()

func toggle_p2_bot() -> void:
	if player2:
		if player2.control_type == PlayerBall.ControlType.AI_BOT:
			player2.set_control_type(PlayerBall.ControlType.HUMAN_KB2)
		else:
			player2.set_control_type(PlayerBall.ControlType.AI_BOT)
		_update_lobby_ui()
	_update_menu_summary()

func _on_slot_name_clicked(slot_idx: int) -> void:
	if ui_name_modal:
		var rec: Array = couch_lb.data.get("recent_names", []) if couch_lb else []
		ui_name_modal.open(slot_idx, player_names[slot_idx], rec)

func _apply_auto_defaults() -> void:
	var slot_defaults := ArcadeDefaults.detect_slot_modes(4)
	for i in range(4):
		if slot_defaults[i]["kind"] == "gamepad":
			players[i].set_control_type((PlayerBall.ControlType.GAMEPAD_0 + slot_defaults[i]["device"]) as PlayerBall.ControlType)
		elif i == 0:
			players[i].set_control_type(PlayerBall.ControlType.HUMAN_KB1)
		elif i == 1:
			players[i].set_control_type(PlayerBall.ControlType.AI_BOT)
		else:
			players[i].set_control_type(PlayerBall.ControlType.OFF)
	_update_lobby_ui()
	_update_menu_summary()

func _setup_lobby_focus() -> void:
	if not (ui_lobby_panel is ArcadeMenuShell):
		return
	var shell := ui_lobby_panel as ArcadeMenuShell
	ArcadeNav.wire_row_focus(ui_slot_btns, true)
	var name_btns: Array = []
	for c in ui_slot_cards:
		name_btns.append(c.name_btn)
	ArcadeNav.wire_row_focus(name_btns, true)
	var back_p := shell.get_back_button(ArcadeMenuShell.Page.PLAYERS)
	for i in range(ui_slot_cards.size()):
		var c := ui_slot_cards[i]
		c.name_btn.focus_neighbor_bottom = c.name_btn.get_path_to(c.ctrl_btn)
		c.ctrl_btn.focus_neighbor_top = c.ctrl_btn.get_path_to(c.name_btn)
		if is_instance_valid(back_p):
			c.name_btn.focus_neighbor_top = c.name_btn.get_path_to(back_p)
			c.ctrl_btn.focus_neighbor_bottom = c.ctrl_btn.get_path_to(back_p)
	if is_instance_valid(back_p) and not ui_slot_cards.is_empty():
		back_p.focus_neighbor_top = back_p.get_path_to(ui_slot_cards[0].ctrl_btn)
		back_p.focus_neighbor_bottom = back_p.get_path_to(ui_slot_cards[0].name_btn)
		shell._page_first_focus[ArcadeMenuShell.Page.PLAYERS] = ui_slot_cards[0].name_btn
	_update_menu_summary()

func _update_menu_summary() -> void:
	if not (ui_lobby_panel is ArcadeMenuShell):
		return
	var humans := 0
	var bots := 0
	for p in players:
		if p.control_type == PlayerBall.ControlType.AI_BOT:
			bots += 1
		elif p.control_type != PlayerBall.ControlType.OFF:
			humans += 1
	var arena_txt := current_arena.arena_name if current_arena else "Arena"
	var mode_txt := state_manager.get_mode_name() if state_manager else "Einzelmatch"
	(ui_lobby_panel as ArcadeMenuShell).set_summary("%d Mensch(en) + %d KI-Bot(s)   •   %s   •   %s   •   %s" % [humans, bots, arena_txt, mode_txt, RollConfig.match_duration_label()])

func _unhandled_input(event: InputEvent) -> void:
	if ui_pause_overlay and ui_pause_overlay.visible:
		return
	if state_manager.current_state == RollStateManager.MatchState.LOBBY:
		if ui_leaderboard_modal and ui_leaderboard_modal.visible:
			if ArcadeNav.is_back(event) or (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_L):
				toggle_leaderboard(false)
				return
		if ArcadeNav.is_start(event) and not (event is InputEventKey and event.keycode == KEY_ESCAPE):
			start_match_from_lobby()
			return
		if ui_lobby_panel is ArcadeMenuShell and (ui_lobby_panel as ArcadeMenuShell).visible and (ui_lobby_panel as ArcadeMenuShell).current_page == ArcadeMenuShell.Page.MATCH:
			var match_step := -1 if event.is_action_pressed("ui_left") else (1 if event.is_action_pressed("ui_right") else 0)
			if match_step != 0:
				var focused := get_viewport().gui_get_focus_owner()
				if focused == ui_time_toggle_btn:
					RollConfig.cycle_match_duration(match_step, false)
					ui_time_toggle_btn.text = "◀ SPIELZEIT: %s ▶" % RollConfig.match_duration_label()
					_update_menu_summary()
					get_viewport().set_input_as_handled()
					return
				elif focused == ui_mode_toggle_btn:
					cycle_match_mode()
					get_viewport().set_input_as_handled()
					return
				elif focused == ui_powerup_toggle_btn:
					toggle_powerups()
					get_viewport().set_input_as_handled()
					return
		if event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_A:
			if ArcadeNav.activate_focused(get_viewport()):
				return
	else:
		if ArcadeNav.is_start(event):
			if ui_pause_overlay:
				ui_pause_overlay.open()
			else:
				return_to_lobby()
			return
		if ArcadeNav.is_confirm(event):
			if state_manager.current_state == RollStateManager.MatchState.ROUND_OVER:
				state_manager.start_next_round()
				return
			elif state_manager.current_state == RollStateManager.MatchState.MATCH_OVER:
				return_to_lobby()
				return

	if event is InputEventKey and event.pressed and not event.echo:
		if state_manager.current_state == RollStateManager.MatchState.LOBBY:
			if event.keycode == KEY_1:
				cycle_player_slot(0)
			elif event.keycode == KEY_2:
				cycle_player_slot(1)
			elif event.keycode == KEY_3:
				cycle_player_slot(2)
			elif event.keycode == KEY_4:
				cycle_player_slot(3)
			elif event.keycode == KEY_T:
				cycle_arena()
			elif event.keycode == KEY_P:
				toggle_powerups()
			elif event.keycode == KEY_M:
				cycle_match_mode()
			elif event.keycode == KEY_L:
				toggle_leaderboard()
		else:
			if event.keycode == KEY_B:
				toggle_p2_bot()

func _next_arena_from_pool() -> BaseArena.ArenaType:
	if arena_pool.is_empty():
		var total_types = BaseArena.ArenaType.values().size()
		return ((int(selected_arena_type) + 1) % total_types) as BaseArena.ArenaType
	if arena_pool.size() == 1:
		return arena_pool[0] as BaseArena.ArenaType
	if random_arena_order:
		var candidates := arena_pool.filter(func(a: int) -> bool: return a != int(selected_arena_type))
		if candidates.is_empty():
			candidates = arena_pool
		return candidates[_arena_rng.randi_range(0, candidates.size() - 1)] as BaseArena.ArenaType
	var pos := arena_pool.find(int(selected_arena_type))
	return arena_pool[(pos + 1) % arena_pool.size()] as BaseArena.ArenaType


func cycle_arena() -> void:
	if arena_pool.is_empty():
		var total_types = BaseArena.ArenaType.values().size()
		selected_arena_type = ((int(selected_arena_type) + 1) % total_types) as BaseArena.ArenaType
	else:
		var pos := arena_pool.find(int(selected_arena_type))
		selected_arena_type = arena_pool[(pos + 1) % arena_pool.size()] as BaseArena.ArenaType
	_load_arena(selected_arena_type)
	_update_arena_ui()
	_update_menu_summary()

func cycle_match_mode() -> void:
	state_manager.cycle_match_mode()
	_update_mode_ui()
	_update_menu_summary()

func _update_mode_ui() -> void:
	if not ui_mode_label:
		return
	ui_mode_label.text = "🏆 %s" % state_manager.get_mode_name()
	if state_manager.current_match_mode == RollStateManager.MatchMode.SINGLE_MATCH:
		ui_mode_label.add_theme_color_override("font_color", Color(0.8, 0.9, 1.0))
	else:
		ui_mode_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))

func toggle_leaderboard(show: Variant = null) -> void:
	if not ui_leaderboard_modal:
		return
	if show == null:
		ui_leaderboard_modal.visible = not ui_leaderboard_modal.visible
	else:
		ui_leaderboard_modal.visible = bool(show)
	
	if ui_leaderboard_modal.visible:
		_update_leaderboard_content()

func _update_leaderboard_content() -> void:
	if ui_leaderboard_content_label and leaderboard:
		ui_leaderboard_content_label.text = leaderboard.get_formatted_summary()

func _on_leaderboard_reset_pressed() -> void:
	if leaderboard:
		leaderboard.reset_all_stats()
		_update_leaderboard_content()

func _on_player_respawned(_pid: int, spawn_pos: Vector3) -> void:
	if state_manager == null or (state_manager.current_state != RollStateManager.MatchState.PLAYING and state_manager.current_state != RollStateManager.MatchState.SUDDEN_DEATH):
		return
	var pad := StaticBody3D.new()
	pad.position = Vector3(spawn_pos.x, 1.35, spawn_pos.z)
	var col := CollisionShape3D.new()
	var cs := CylinderShape3D.new()
	cs.radius = 1.85
	cs.height = 0.28
	col.shape = cs
	pad.add_child(col)

	var mesh := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 1.85
	cm.bottom_radius = 1.65
	cm.height = 0.28
	mesh.mesh = cm
	var deck_mat := BaseArena.get_surface_material("metal_rim", Color(0.18, 0.24, 0.34))
	deck_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mesh.material_override = deck_mat
	pad.add_child(mesh)

	var rim := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 1.72
	tm.outer_radius = 1.92
	rim.mesh = tm
	rim.position.y = 0.14
	var rim_mat := StandardMaterial3D.new()
	rim_mat.albedo_color = Color(1.0, 0.82, 0.18)
	rim_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rim_mat.emission_enabled = true
	rim_mat.emission = Color(1.0, 0.78, 0.12)
	rim_mat.emission_energy_multiplier = 2.0
	rim.material_override = rim_mat
	pad.add_child(rim)

	add_child(pad)
	var tw := create_tween()
	tw.tween_interval(2.0)
	tw.tween_property(deck_mat, "albedo_color:a", 0.0, 0.45)
	tw.parallel().tween_property(rim_mat, "albedo_color:a", 0.0, 0.45)
	tw.tween_callback(pad.queue_free)

func _build_sumo_arena_items() -> Array[Dictionary]:
	var specs := [
		[BaseArena.ArenaType.PURE_RING, "PURE RING", "ARENA_PURE_SUB", ["Klassik"]],
		[BaseArena.ArenaType.CLASSIC_RING, "CLASSIC RING", "ARENA_CLASSIC_SUB", ["Klassik", "Fallen"]],
		[BaseArena.ArenaType.DIZZY_SPINNER, "DIZZY SPINNER", "ARENA_DIZZY_SUB", ["Drehung"]],
		[BaseArena.ArenaType.WOBBLY_SEESAW, "WOBBLY SEESAW", "ARENA_WOBBLY_SUB", ["Balance"]],
		[BaseArena.ArenaType.BUMPER_PINBALL, "BUMPER PINBALL", "ARENA_PINBALL_SUB", ["Flipper"]],
		[BaseArena.ArenaType.ICE_SLICK, "ICE SLICK", "ARENA_ICE_SUB", ["Eis"]],
		[BaseArena.ArenaType.WINDY_FANS, "WINDY FANS", "ARENA_WINDY_SUB", ["Wind"]],
		[BaseArena.ArenaType.SKY_POPUPS, "SKY POP-UPS", "ARENA_SKY_SUB", ["Dynamisch"]],
		[BaseArena.ArenaType.CATAPULT_TOWER, "CATAPULT TOWER", "ARENA_CATAPULT_SUB", ["Katapult"]],
		[BaseArena.ArenaType.ELEVATOR_LIFTER, "ELEVATOR LIFTER", "ARENA_LIFTER_SUB", ["Höhe"]],
	]
	var out: Array[Dictionary] = []
	for s in specs:
		var aid := int(s[0])
		out.append({
			"id": str(aid),
			"title": s[1],
			"subtitle": tr(s[2]),
			"tags": s[3],
			"enabled": arena_pool.is_empty() or arena_pool.has(aid)
		})
	return out

func _load_arena(type: BaseArena.ArenaType) -> void:
	if current_arena:
		current_arena.queue_free()
		remove_child(current_arena)
		current_arena = null
	
	match type:
		BaseArena.ArenaType.PURE_RING:
			current_arena = PureRingArena.new()
		BaseArena.ArenaType.CLASSIC_RING:
			current_arena = ClassicRingArena.new()
		BaseArena.ArenaType.DIZZY_SPINNER:
			current_arena = DizzySpinnerArena.new()
		BaseArena.ArenaType.WOBBLY_SEESAW:
			current_arena = WobblySeesawArena.new()
		BaseArena.ArenaType.BUMPER_PINBALL:
			current_arena = BumperPinballArena.new()
		BaseArena.ArenaType.ICE_SLICK:
			current_arena = IceSlickArena.new()
		BaseArena.ArenaType.WINDY_FANS:
			current_arena = WindyFansArena.new()
		BaseArena.ArenaType.SKY_POPUPS:
			current_arena = SkyPopupsArena.new()
		BaseArena.ArenaType.CATAPULT_TOWER:
			current_arena = CatapultTowerArena.new()
		BaseArena.ArenaType.ELEVATOR_LIFTER:
			current_arena = ElevatorLifterArena.new()
		_:
			current_arena = PureRingArena.new()
	
	current_arena.name = "ActiveArena"
	add_child(current_arena)
	
	# Juiciness: Fallen-Auslösung erzeugt Kamera-Trauma
	if "traps" in current_arena:
		for trap in current_arena.traps:
			if is_instance_valid(trap) and trap.has_signal("triggered"):
				trap.triggered.connect(_on_trap_triggered)
	
	# Juiciness: Flipper-Bumper-Impulse
	if "bumpers" in current_arena:
		for b in current_arena.bumpers:
			if is_instance_valid(b) and b.has_signal("bumper_hit"):
				b.bumper_hit.connect(_on_bumper_hit)
	
	# Spawn-Punkte für Spieler aktualisieren
	var spawn_spots = current_arena.get_spawn_positions(players.size())
	for i in range(players.size()):
		if i < spawn_spots.size():
			players[i].initial_spawn_point = spawn_spots[i]
			if state_manager.current_state == RollStateManager.MatchState.LOBBY:
				players[i].respawn(spawn_spots[i])
				players[i].freeze = true

func _update_arena_ui() -> void:
	pass

func start_match_from_lobby() -> void:
	var active_ids = _get_active_player_ids()
	if active_ids.size() < 2:
		ui_status_label.text = "Mindestens 2 Spieler erforderlich!"
		return
	
	_clear_trophy()
	ui_lobby_panel.visible = false
	ui_hud_container.visible = true
	
	match_knockouts.clear()
	match_falls.clear()
	state_manager.start_series(active_ids)

func return_to_lobby() -> void:
	_clear_trophy()
	if camera:
		camera.target_nodes = players
	for p in players:
		p.freeze = true
	state_manager.enter_lobby(_get_active_player_ids())
	ui_lobby_panel.visible = true
	_update_lobby_ui()
	_update_menu_summary()
	_update_arena_ui()
	_update_menu_summary()
	_update_mode_ui()
	_update_menu_summary()
	if ui_lobby_panel is ArcadeMenuShell:
		(ui_lobby_panel as ArcadeMenuShell).show_page(ArcadeMenuShell.Page.MAIN)
	_update_menu_summary()

func restart_game() -> void:
	_clear_trophy()
	match_knockouts.clear()
	match_falls.clear()
	if camera:
		camera.target_nodes = players
	state_manager.reset_match()

func _clear_trophy() -> void:
	if is_instance_valid(active_trophy):
		active_trophy.queue_free()
		active_trophy = null

func _get_active_player_ids() -> Array:
	var ids: Array = []
	for p in players:
		if p.control_type != PlayerBall.ControlType.OFF:
			ids.append(p.player_id)
	return ids

func _process(delta: float) -> void:
	if ui_touch_overlay and player1:
		player1.external_input_vec = ui_touch_overlay.input_vector if ui_touch_overlay.is_gameplay_active else Vector2.ZERO
	if state_manager:
		state_manager.update_logic(delta)
	
	if current_arena:
		current_arena.update_arena(delta, players)
	
	if state_manager.current_state == RollStateManager.MatchState.WARMUP:
		var sec = int(ceil(state_manager.warmup_timer))
		if sec > 0:
			ui_status_label.text = str(sec)
		else:
			ui_status_label.text = "RUMBLE!"
	elif state_manager.current_state == RollStateManager.MatchState.ROUND_OVER:
		var sec = int(ceil(state_manager.round_transition_timer))
		var r_win = state_manager.get_winner()
		ui_status_label.text = "RUNDE %d BEENDET!\n🏆 SPIELER %d GEWINNT DIE RUNDE! 🏆\nNächste Runde in %d s... [SPACE]" % [
			state_manager.current_round_number,
			r_win,
			sec
		]
	
	if Input.is_action_just_pressed("restart") and state_manager.current_state != RollStateManager.MatchState.LOBBY:
		restart_game()

func _on_player_fell_off(victim_id: int, kicker_id: int) -> void:
	if sound_manager:
		sound_manager.play_fall()
	state_manager.record_player_fall(victim_id, kicker_id)

func _on_rankings_knockout(victim_id: int, kicker_id: int) -> void:
	match_falls[victim_id] = match_falls.get(victim_id, 0) + 1
	if kicker_id > 0 and kicker_id != victim_id:
		match_knockouts[kicker_id] = match_knockouts.get(kicker_id, 0) + 1

func _populate_rankings(_box: VBoxContainer = null) -> void:
	if ui_lb_view:
		ui_lb_view.refresh()

func _on_state_changed(new_state: RollStateManager.MatchState) -> void:
	if not ui_status_label:
		return
	match new_state:
		RollStateManager.MatchState.LOBBY:
			if ui_match_over_overlay:
				ui_match_over_overlay.visible = false
			if sound_manager:
				sound_manager.play_music("lobby")
			if ui_touch_overlay:
				ui_touch_overlay.set_gameplay_active(false)
			ui_status_label.visible = false
			_clear_trophy()
			if powerup_spawner:
				powerup_spawner.clear_tokens()
				powerup_spawner.enabled = false
			for p in players:
				p.freeze = true
				p.clear_powerup()
		RollStateManager.MatchState.WARMUP:
			if ui_match_over_overlay:
				ui_match_over_overlay.visible = false
			if sound_manager:
				sound_manager.play_music("battle")
			ui_status_label.visible = true
			ui_status_label.text = "3"
			_clear_trophy()
			if camera:
				camera.target_nodes = players
			if powerup_spawner:
				powerup_spawner.clear_tokens()
				powerup_spawner.enabled = false
			
			# Arena wechseln (bei Turnier-Folgerunden) bzw. zurücksetzen & Spieler aufstellen
			if state_manager.current_round_number > 1 and arena_pool.size() > 1:
				selected_arena_type = _next_arena_from_pool()
				_load_arena(selected_arena_type)
				_update_arena_ui()
			elif current_arena:
				current_arena.reset_arena()
			var spawn_spots = current_arena.get_spawn_positions(players.size()) if current_arena else []
			for i in range(players.size()):
				var p = players[i]
				if p.control_type != PlayerBall.ControlType.OFF:
					var spot = spawn_spots[i] if i < spawn_spots.size() else p.initial_spawn_point
					p.respawn(spot)
					p.freeze = true
				p.clear_powerup()
		RollStateManager.MatchState.PLAYING:
			if ui_touch_overlay:
				ui_touch_overlay.set_gameplay_active(true)
			ui_status_label.visible = false
			if powerup_spawner:
				powerup_spawner.enabled = powerups_enabled
				powerup_spawner.reset_timer()
			for p in players:
				if p.control_type != PlayerBall.ControlType.OFF:
					p.freeze = false
		RollStateManager.MatchState.SUDDEN_DEATH:
			if sound_manager:
				sound_manager.play_music("sudden_death")
			ui_status_label.visible = true
			ui_status_label.text = "🔥 SUDDEN DEATH! 🔥"
		RollStateManager.MatchState.ROUND_OVER:
			if ui_touch_overlay:
				ui_touch_overlay.set_gameplay_active(false)
			ui_status_label.visible = true
			if sound_manager:
				sound_manager.play_round_win()
			if camera:
				camera.add_trauma(0.35)
			if powerup_spawner:
				powerup_spawner.clear_tokens()
				powerup_spawner.enabled = false
			for p in players:
				p.freeze = true
				p.clear_powerup()
		RollStateManager.MatchState.MATCH_OVER:
			if ui_touch_overlay:
				ui_touch_overlay.set_gameplay_active(false)
			if sound_manager:
				sound_manager.play_music("none")
			ui_status_label.visible = true
			if powerup_spawner:
				powerup_spawner.clear_tokens()
				powerup_spawner.enabled = false
			for p in players:
				p.freeze = true
				p.clear_powerup()

func _on_round_finished(round_winner_id: int, current_round: int) -> void:
	pass

func _on_tournament_finished(champion_id: int) -> void:
	if sound_manager:
		sound_manager.play_fanfare()
	if camera:
		camera.add_trauma(0.65)
	
	# 3D Pokal-Zeremonie spawnen
	_clear_trophy()
	active_trophy = Trophy3D.new()
	var spawn_pos = Vector3(0, 1.2, 0)
	if champion_id > 0 and champion_id <= players.size():
		var winner_ball = players[champion_id - 1]
		spawn_pos = winner_ball.position + Vector3(0, 1.4, 0)
		if camera:
			camera.target_nodes = [winner_ball]
	active_trophy.position = spawn_pos
	add_child(active_trophy)
	
	if impact_particles:
		impact_particles.spawn_sparks(spawn_pos, 12.0)
	
	var winner_name := player_names[champion_id - 1] if (champion_id > 0 and champion_id <= player_names.size()) else ""
	if rankings:
		var active_count := 0
		for pl in players:
			if pl.control_type != PlayerBall.ControlType.OFF:
				active_count += 1
		var opponents := maxi(1, active_count - 1)
		var total_rounds := maxi(1, state_manager.current_round_number) if state_manager else 1
		for i in range(players.size()):
			if players[i].control_type != PlayerBall.ControlType.OFF and players[i].control_type != PlayerBall.ControlType.AI_BOT:
				var id := i + 1
				rankings.record_result(player_names[i], {
					"wins": int(champion_id == id),
					"knockouts": int(match_knockouts.get(id, 0)),
					"falls": int(match_falls.get(id, 0)),
					"rounds": total_rounds,
					"opponents": opponents,
				})
		if ui_lb_view:
			ui_lb_view.refresh()
	var winner_txt := "👑 CHAMPION: %s! 👑" % winner_name if winner_name != "" else "🤝 UNENTSCHIEDEN! 🤝"
	ui_status_label.text = winner_txt
	ui_status_label.visible = false
	if ui_match_over_overlay:
		var score_txt := ui_series_label.text if ui_series_label else ""
		var final_standings: Array[Dictionary] = []
		if state_manager and (state_manager.current_match_mode != RollStateManager.MatchMode.SINGLE_MATCH or state_manager.custom_required_wins > 0 or state_manager.custom_fixed_rounds > 0):
			for i in range(players.size()):
				if players[i].control_type != PlayerBall.ControlType.OFF:
					var id := i + 1
					final_standings.append({"name": player_names[i], "score": int(state_manager.series_scores.get(id, 0))})
			final_standings.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["score"]) > int(b["score"]))
		ui_match_over_overlay.open(winner_txt, score_txt, "▶ REMATCH", final_standings)

func _on_series_score_updated(series_scores: Dictionary) -> void:
	if not ui_series_label:
		return
	if state_manager.current_match_mode == RollStateManager.MatchMode.SINGLE_MATCH:
		ui_series_label.text = "★ EINZELMATCH (60.0s)"
		return
	var parts: Array[String] = []
	for p in players:
		if p.control_type != PlayerBall.ControlType.OFF:
			var w_count = series_scores.get(p.player_id, 0)
			parts.append("P%d: %d 🏆" % [p.player_id, w_count])
	var target_wins = state_manager.get_required_wins()
	ui_series_label.text = "★ %s (Ziel: %d Siege) — %s — RUNDE %d" % [
		state_manager.get_mode_name(),
		target_wins,
		"  |  ".join(parts),
		state_manager.current_round_number
	]

func _on_score_updated(player_id: int, new_score: int) -> void:
	if ui_score_labels.has(player_id):
		var p_name = "P%d" % player_id
		if player_id <= players.size():
			var p = players[player_id - 1]
			var mode_tag = "AI" if p.is_bot else "Human"
			ui_score_labels[player_id].text = "%s (%s): %d" % [p_name, mode_tag, new_score]
		else:
			ui_score_labels[player_id].text = "%s: %d" % [p_name, new_score]

func _on_timer_updated(time_remaining: float) -> void:
	if ui_timer_label:
		ui_timer_label.text = "%.1f" % time_remaining

func _on_match_finished(_winner_id: int) -> void:
	pass

func _on_ball_impact(force: float, pos: Vector3) -> void:
	if camera:
		camera.add_trauma(clampf(force * 0.04, 0.1, 0.55))
	if sound_manager:
		sound_manager.play_impact(force)
	if impact_particles:
		impact_particles.spawn_sparks(pos, force)
	if force > 6.5:
		_spawn_impact_shockwave(pos, Color(1.0, 0.55, 0.15))

func _on_ball_boost(pos: Vector3, dir: Vector3) -> void:
	if sound_manager:
		sound_manager.play_boost()
	if impact_particles:
		impact_particles.spawn_boost_burst(pos, dir)

func _on_trap_triggered(victim: PlayerBall) -> void:
	if camera:
		camera.add_trauma(0.5)
	if sound_manager:
		sound_manager.play_trap_snap()
	if impact_particles and is_instance_valid(victim):
		var vpos = victim.global_position if victim.is_inside_tree() else victim.position
		impact_particles.spawn_sparks(vpos, 8.0)

func _on_bumper_hit(_ball: PlayerBall, hit_pos: Vector3) -> void:
	if camera:
		camera.add_trauma(0.35)
	if sound_manager:
		sound_manager.play_impact(8.5)
	if impact_particles:
		impact_particles.spawn_sparks(hit_pos, 7.0)
	_spawn_impact_shockwave(hit_pos, Color(0.2, 0.85, 1.0))


func _spawn_impact_shockwave(pos: Vector3, col: Color) -> void:
	if not is_inside_tree():
		return
	var wave := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(3.8, 3.8)
	wave.mesh = plane
	wave.position = Vector3(pos.x, pos.y + 0.1, pos.z)
	var mat := ShaderMaterial.new()
	mat.shader = IMPACT_SHOCKWAVE_SHADER
	mat.set_shader_parameter("u_progress", 0.0)
	mat.set_shader_parameter("u_color", col)
	wave.material_override = mat
	add_child(wave)
	var tw := create_tween()
	tw.tween_method(func(v: float) -> void:
		if is_instance_valid(mat):
			mat.set_shader_parameter("u_progress", v)
	, 0.0, 1.0, 0.36).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_callback(wave.queue_free)

func toggle_powerups() -> void:
	powerups_enabled = !powerups_enabled
	if powerup_spawner:
		powerup_spawner.enabled = powerups_enabled
	_update_powerup_ui()

func _update_powerup_ui() -> void:
	if not ui_powerup_label or not ui_powerup_toggle_btn:
		return
	if powerups_enabled:
		ui_powerup_label.text = "⚡ POWER-UPS: AKTIV"
		ui_powerup_label.add_theme_color_override("font_color", Color(0.4, 0.95, 0.5))
		ui_powerup_toggle_btn.text = "DEAKTIVIEREN [P]"
	else:
		ui_powerup_label.text = "🚫 POWER-UPS: AUS"
		ui_powerup_label.add_theme_color_override("font_color", Color(0.9, 0.45, 0.45))
		ui_powerup_toggle_btn.text = "AKTIVIEREN [P]"


func _cycle_yard_theme() -> void:
	var ids := ArcadeThemes.all_ids()
	selected_theme_idx = (selected_theme_idx + 1) % ids.size()
	var tid := ids[selected_theme_idx]
	_apply_yard_theme(tid)


func _apply_yard_theme(theme_id: String) -> void:
	ArcadeThemes.apply_to_environment(_world_env, _sun_light, theme_id)
	if ui_arena_picker:
		ui_arena_picker.update_extra_action_label("theme", "THEME: %s" % ArcadeThemes.display_name(theme_id).to_upper())
	if _pause_theme_btn:
		_pause_theme_btn.text = "THEME: %s" % ArcadeThemes.display_name(theme_id).to_upper()

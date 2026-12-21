extends Control

const Data = preload("res://menu_data.gd")
const Stage = preload("res://drink_stage.gd")
const Room = preload("res://bar_room.gd")
const IdleShader = preload("res://bartender_idle.gdshader")
const INK := Color("#121510")
const PAPER := Color("#e8dec1")
const MUTED := Color("#bcb292")
const GOLD := Color("#edb86c")
const GREEN := Color("#a5bd78")
const RED := Color("#db8a70")
const EDGE := Color("#514c39")
const START_TIME := 1800.0
var winter := preload("res://winter.gd").new()
var visitor := preload("res://visitor.gd").new()
var retreat: Button
const SKINS = ["Тимофей", "Дмитрий", "Паша"]
const LEFT_EYES = [Vector2(0.421, 0.174), Vector2(0.404, 0.185), Vector2(0.410, 0.185)]
const RIGHT_EYES = [Vector2(0.543, 0.165), Vector2(0.524, 0.176), Vector2(0.526, 0.176)]
const MOUTH_UVS = [Vector2(0.492, 0.246), Vector2(0.469, 0.260), Vector2(0.478, 0.255)]
const SKIN_FILE := "user://bartender.cfg"
const SOUND_FILE := "user://bar_audio.cfg"
const DEFAULT_MUSIC := preload("res://assets/night_shift.wav")
const EXIT_LINE := "на улице такой дубак а идти как то не хочу"
const WEATHER_LINES := [
	"Снег валит крупными хлопьями. Хорошо, что здесь тепло.",
	"Ветер гонит снег по улице. У окна его и слышно лучше.",
	"Снег замёл тропинку. До утра, похоже, так и будет идти.",
]

var screen := "menu"
var tab := "cold"
var skin := 0
var money := 0
var time_left := 0.0
var served := 0
var tasted := 0
var earned := 0
var stock: Dictionary = {}
var premium_stock: Dictionary = {}
var mix: Array[String] = []
var premium_mix: Array[String] = []
var ready_quality := 0
var prepaid := false
var premium_shop := false
var recipe := 0
var ready_recipe := -1
var animation := ""
var anim_start := 0.0
var anim_duration := 1.0
var clock := 0.0
var notice := ""
var notice_color := MUTED
var speech := ""
var speech_started := -10.0
var voices := PackedStringArray()
var book: Control
var index_buttons: Dictionary = {}
var page: Control
var view: Control
var panel: Control
var workbench: Control
var stats: Label
var balance: Label
var stage: Node2D
var visitor_stage: Node2D
var portrait: TextureRect
var room: Node3D
var room_area: Control
var room_render: SubViewport
var room_picture: TextureRect
var room_hud: Control
var room_caption: Label
var weather_line := 0
var caption_until := 0.0
var caption_context := ""
var wind: AudioStreamPlayer
var previews: Array[TextureRect] = []
var background: Texture2D
var faces: Array[Texture2D] = []
var display_font: SystemFont
var body_font: SystemFont
var music: AudioStreamPlayer
var fx: Dictionary = {}
var music_path := ""
var music_level := 0.84
var effects_level := 0.92
var audio_dialog: AcceptDialog
var audio_status: Label
var file_dialog: FileDialog
var sip_queued := false
var pause_panel: Control
var prior_mouse_mode := Input.MOUSE_MODE_VISIBLE
var audio_sliders: Array[HSlider] = []
var pause_cards: Array[Button] = []
var preview_time := 0.0
const DISPLAY_FILE := "user://display.cfg"
const WINDOW_SIZES := [Vector2i(960, 600), Vector2i(1152, 720), Vector2i(1280, 720),
	Vector2i(1366, 768), Vector2i(1440, 900), Vector2i(1600, 900), Vector2i(1920, 1080),
	Vector2i(1920, 1200), Vector2i(2560, 1440), Vector2i(2560, 1600), Vector2i(3840, 2160)]
var window_pixels := Vector2i(1152, 720)
var resolution: OptionButton
var fullscreen: CheckButton
var screen_info: Label
var menu_shade: TextureRect
var bottom_shade: TextureRect
var pause_center: Control
var pause_dim: Control

func _restore_display() -> void:
	resized.connect(_fit_view)
	if DisplayServer.get_name() == "headless":
		return
	var cfg := ConfigFile.new()
	if cfg.load(DISPLAY_FILE) == OK:
		var saved: Vector2i = cfg.get_value("display", "window", window_pixels)
		if saved in WINDOW_SIZES:
			window_pixels = saved
		_apply_display(cfg.get_value("display", "fullscreen", false), false)

func _apply_display(full: bool, save := true) -> void:
	var win := get_window()
	var area := DisplayServer.screen_get_usable_rect(win.current_screen)
	if full:
		win.mode = Window.MODE_FULLSCREEN
	else:
		win.mode = Window.MODE_WINDOWED
		var limit := area.size - Vector2i(24, 64)
		var scale_down := minf(1.0, minf(float(limit.x) / window_pixels.x, float(limit.y) / window_pixels.y))
		win.size = Vector2i(Vector2(window_pixels) * scale_down)
		win.position = area.position + (area.size - win.size) / 2
	if save:
		var cfg := ConfigFile.new()
		cfg.set_value("display", "window", window_pixels)
		cfg.set_value("display", "fullscreen", full)
		cfg.save(DISPLAY_FILE)
	if audio_dialog.visible:
		audio_dialog.popup_centered()
	_sync_display.call_deferred()

func _sync_display() -> void:
	var win := get_window()
	var full := win.mode in [Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN]
	fullscreen.set_pressed_no_signal(full)
	resolution.disabled = full
	resolution.select(WINDOW_SIZES.find(window_pixels))
	screen_info.text = ("Полный экран" if full else "Окно") + "   ·   %d × %d" % [win.size.x, win.size.y]

func _fit_view() -> void:
	visitor.fit()
	if not is_instance_valid(view):
		return
	var margin := ((size - Vector2(1440, 900)) * 0.5).round()
	if is_instance_valid(book):
		book.position = -margin
		book.size = size
		book.get_node("Spread").position = margin + Vector2(48, 52)
	view.position = margin
	view.size = Vector2(1440, 900)
	if screen == "shift" and is_instance_valid(pause_panel):
		pause_panel.position = -margin
		pause_panel.size = size
		pause_dim.size = size
		pause_center.position = margin
	if screen not in ["menu", "shift"] or not is_instance_valid(room_area):
		return
	var menu := screen == "menu"
	var serve: bool = not menu and room.mode == "service"
	var frame := Vector2(1018, 570) if serve else size - Vector2(0, 0 if menu else 86)
	room_area.position = Vector2(0, 86) if serve else Vector2(0, 0 if menu else 86) - margin
	room_area.size = frame
	room_picture.size = frame
	if serve:
		room_render.size = Vector2i(frame)
	else:
		var density := float(get_window().size.y) / maxf(size.y, 1.0)
		room_render.size = Vector2i((frame * maxf(1.0, density)).round())
	if menu:
		menu_shade.position = -margin
		menu_shade.size = Vector2(1140 + margin.x, size.y)
		bottom_shade.position = Vector2(-margin.x, 680)
		bottom_shade.size = Vector2(size.x, 220 + margin.y)
	else:
		room_hud.position = Vector2.ZERO if serve else margin
	if audio_dialog.visible:
		_sync_display()

func _ready() -> void:
	display_font = SystemFont.new()
	display_font.font_names = PackedStringArray(["Georgia", "Times New Roman", "serif"])
	display_font.font_weight = 700
	body_font = SystemFont.new()
	body_font.font_names = PackedStringArray(["Bahnschrift", "Segoe UI", "DejaVu Sans"])
	background = _load_texture("res://assets/bar.png")
	for path in ["res://assets/timofey.png", "res://assets/dmitry.png", "res://assets/pasha.png"]:
		faces.append(_load_texture(path))
	var config := ConfigFile.new()
	if config.load(SKIN_FILE) == OK:
		skin = clampi(int(config.get_value("bar", "skin", 0)), 0, SKINS.size() - 1)
	if DisplayServer.get_name() != "headless":
		voices = DisplayServer.tts_get_voices_for_language("ru")
		for voice in voices:
			if "pavel" in voice.to_lower():
				voices = PackedStringArray([voice])
				break
	visitor.setup(self)
	_init_audio()
	_create_audio_dialog()
	_restore_display()
	_show_menu()

func _load_texture(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	return null

func _process(delta: float) -> void:
	if visitor.mode == "round":
		visitor.booth.step(delta)
		return
	if visitor.mode != "": return
	if is_instance_valid(audio_dialog) and audio_dialog.visible:
		return
	if is_instance_valid(book):
		return
	if is_instance_valid(pause_panel):
		preview_time += delta
		for i in previews.size():
			_animate_portrait(previews[i], i, 0.0, preview_time)
		return
	clock += delta
	if screen == "menu":
		_menu_camera(delta)
		return
	if screen == "skins":
		for i in range(previews.size()):
			_animate_portrait(previews[i], i, 0.0)
	if screen != "shift":
		return
	if winter.outside:
		winter.step(delta)
		return
	visitor.booth.walk_step(delta)
	room.step(delta, Input.mouse_mode == Input.MOUSE_MODE_CAPTURED, visitor.booth.scoped)
	_update_wind()
	_update_room_hud()
	_animate_portrait(portrait, skin, 0.0)
	if not animation.is_empty():
		var phase := clampf((clock - anim_start) / anim_duration, 0.0, 1.0)
		stage.advance(phase)
		if animation == "serve" and phase < Stage.PASS_FRAME:
			_align_handoff()
		visitor_stage.advance(phase)
		if phase >= 1.0:
			_finish_animation()
		elif sip_queued and phase >= (0.46 if animation == "taste" else 0.52):
			sip_queued = false
			_play("sip")
	if screen != "shift":
		return
	# Grace during an action ensures a last-second tasting can still extend the shift.
	time_left = maxf(time_left - delta, 0.0)
	if time_left <= 0.0 and animation.is_empty():
		_show_results()
		return
	_update_stats()

func _input(event: InputEvent) -> void:
	var pressed: bool = event is InputEventKey and event.pressed and not event.echo
	var code: int = (event.physical_keycode if event.physical_keycode else event.keycode) if pressed else 0
	if visitor.mode != "":
		if visitor.mode=="round" and visitor.booth.control(event,code):
			get_viewport().set_input_as_handled()
			return
		if pressed:
			visitor.handle(event,code)
			get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F11 and not audio_dialog.visible:
		_apply_display(get_window().mode != Window.MODE_FULLSCREEN)
		get_viewport().set_input_as_handled()
		return
	if screen != "shift" or not is_instance_valid(room) or audio_dialog.visible:
		return
	if is_instance_valid(book):
		if event is InputEventKey and event.pressed and not event.echo and code in [KEY_ESCAPE, visitor.keys.book]:
			_close_book()
			get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.keycode == KEY_ESCAPE and event.pressed and not event.echo:
		_toggle_pause()
		get_viewport().set_input_as_handled()
		return
	if is_instance_valid(pause_panel):
		return
	if winter.outside and winter.input(event,code):
		get_viewport().set_input_as_handled()
		return
	if room.mode=="walk" and animation.is_empty() and visitor.booth.control(event,code):
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		room.look(event.relative * (0.19 if visitor.booth.scoped else 1.0))
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo:
		var action = visitor.keys.find_key(code)
		match action:
			"use": _interact()
			"leave":
				if room.mode != "walk": _toggle_service()
			"bag": visitor.open("bag")
			"cold","shelf","book","store":
				if room.mode == "service": _set_tab(action)
			"make":
				if room.mode == "service":
					if ready_recipe < 0: _prepare()
					else: _deliver(false)
			_: return
		get_viewport().set_input_as_handled()

func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if is_instance_valid(book) or is_instance_valid(pause_panel) or audio_dialog.visible:
		return
	if event.keycode == KEY_ESCAPE:
		if screen != "menu" and screen != "shift":
			_show_menu()

func _base(next: String) -> void:
	if next != "shift":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		if is_instance_valid(wind):
			wind.stop()
	if not voices.is_empty() and next != "shift":
		DisplayServer.tts_stop()
	screen = next
	if is_instance_valid(view):
		remove_child(view)
		view.queue_free()
	view = Control.new()
	add_child(view)
	view.size = Vector2(1440, 900)
	view.position = ((size - view.size) * 0.5).round()
	_fill(view, Rect2(-3000, -1500, 7440, 3900), INK)
	if background and next in ["skins", "results"]:
		_picture(view, Rect2(0, 0, 1440, 900), background, TextureRect.STRETCH_KEEP_ASPECT_COVERED)

func _show_menu() -> void:
	_base("menu")
	_build_interior()
	room_area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu_shade = _gradient(view, Rect2(0, 0, 1140, 900), Color("#10130f"), Color(0.035, 0.04, 0.025, 0.0))
	bottom_shade = _gradient(view, Rect2(0, 680, 1440, 220), Color(0.03, 0.04, 0.025, 0), Color("#10130f"), true)
	_fit_view()
	_menu_camera(1.0)
	_fill(view, Rect2(57, 61, 27, 2), GOLD)
	_label(view, "31 ДЕКАБРЯ  /  НОЧНАЯ СМЕНА", Rect2(96, 46, 580, 30), 17, GOLD)
	_label(view, "Симулятор", Rect2(57, 141, 980, 101), 96, PAPER, true)
	_label(view, "новогоднего", Rect2(52, 224, 1100, 142), 128, PAPER, true)
	_label(view, "бара", Rect2(56, 345, 790, 131), 123, GOLD, true)
	_button(view, "Новая игра", Rect2(59, 529, 284, 57), _start_shift, true)
	_button(view, "Скины", Rect2(59, 598, 284, 55), _show_skins)
	_button(view, "Выход", Rect2(59, 665, 284, 55), get_tree().quit)
	_fill(view, Rect2(60, 810, 1320, 1), Color("#71634a"))
	_label(view, "ЗА СТОЙКОЙ   /   " + SKINS[skin].to_upper(), Rect2(60, 826, 630, 26), 16, MUTED)
	_button(view, "Экран и звук", Rect2(740, 820, 180, 38), _open_audio)
	_label(view, "ДО ПОЛУНОЧИ", Rect2(1100, 826, 280, 26), 16, GOLD, false, HORIZONTAL_ALIGNMENT_RIGHT)

func _menu_camera(delta: float) -> void:
	var cursor := (view.get_local_mouse_position() / view.size - Vector2(0.5, 0.5)).limit_length(0.7)
	room.walking = Vector3(0.52 + 0.24 * sin(clock * 0.28), 1.53 + 0.035 * sin(clock * 0.45), 1.19 + 0.14 * cos(clock * 0.32))
	room.yaw = atan2(room.walking.x + 0.36, room.walking.z + 1.35) + 0.315 - cursor.x * 0.065
	room.pitch = -0.035 - cursor.y * 0.055
	room.step(delta, false)
	room.camera.fov = 46.0
	_animate_portrait(portrait, skin, 0.0)

func _show_skins() -> void:
	_base("skins")
	previews.clear()
	_fill(view, Rect2(0, 0, 1440, 900), Color(0.028, 0.04, 0.028, 0.8))
	_button(view, "←  В меню", Rect2(58, 46, 155, 44), _show_menu)
	_label(view, "Кто за стойкой?", Rect2(230, 75, 980, 95), 70, PAPER, true, HORIZONTAL_ALIGNMENT_CENTER)
	for index in range(SKINS.size()):
		var x := 126.0 + index * 407.0
		var card := Rect2(x, 200, 375, 568)
		_box(view, card, Color("#1a1e16"), GOLD if index == skin else EDGE)
		_gradient(view, Rect2(x + 2, 202, 371, 405), Color("#2e3829"), Color("#171910"), true)
		previews.append(_make_portrait(view, Rect2(x + 22, 215, 331, 403), index))
		_fill(view, Rect2(x + 20, 628, 335, 1), EDGE)
		_label(view, SKINS[index], Rect2(x + 25, 645, 325, 46), 36, PAPER, true, HORIZONTAL_ALIGNMENT_CENTER)
		_button(view, "Выбран" if index == skin else "Выбрать", Rect2(x + 77, 706, 221, 42),
			_choose_skin.bind(index), index == skin, index == skin)

func _make_portrait(parent: Control, rect: Rect2, index: int) -> TextureRect:
	var sprite := _picture(parent, rect, faces[index])
	sprite.pivot_offset = Vector2(rect.size.x * 0.5, rect.size.y * 0.81)
	var material := ShaderMaterial.new()
	material.shader = IdleShader
	material.set_shader_parameter("left_eye", LEFT_EYES[index])
	material.set_shader_parameter("right_eye", RIGHT_EYES[index])
	material.set_shader_parameter("mouth_center", MOUTH_UVS[index])
	sprite.material = material
	preload("res://cap.gd").new().fit(sprite,index)
	return sprite

func _animate_portrait(sprite: TextureRect, index: int, tilt: float, t := -1.0) -> void:
	if not is_instance_valid(sprite):
		return
	if t < 0:
		t = clock
	var rhythm := t * (1.51 + index * 0.13) + index * 1.7
	var breath := sin(rhythm) * 0.5 + 0.5
	var blink_time := fposmod(t + index * 0.87, 4.8 + index * 0.37)
	var blink := 1.0 - smoothstep(0.027, 0.115, absf(blink_time - 0.17))
	var shift := sin(t * 0.72 + index) * 0.008
	sprite.rotation = tilt + shift
	sprite.scale = Vector2(1.0 + breath * 0.004, 1.0 + breath * 0.009)
	var material := sprite.material as ShaderMaterial
	material.set_shader_parameter("rhythm", rhythm)
	material.set_shader_parameter("breath", breath)
	material.set_shader_parameter("blink", blink)
	var speaking := screen == "shift" and sprite == portrait and not speech.is_empty() and clock - speech_started < clampf(speech.length() * 0.063, 0.6, 6.0)
	var jaw := absf(sin(clock * 21.0) * sin(clock * 11.0))
	material.set_shader_parameter("speech", jaw if speaking else 0.0)

func _say(line: String) -> void:
	speech = line
	speech_started = clock
	if not voices.is_empty():
		var pitches := [0.91, 0.99, 1.08]
		DisplayServer.tts_speak(line, voices[skin % voices.size()], 67, pitches[skin], 0.94, 0, true)

func _choose_skin(index: int) -> void:
	skin = index
	var config := ConfigFile.new()
	config.set_value("bar", "skin", skin)
	config.save(SKIN_FILE)
	if screen == "shift":
		_swap_bartender()
	else:
		_show_skins()

func _swap_bartender() -> void:
	var old := portrait
	portrait = _make_portrait(old.get_parent(), Rect2(old.position, old.size), skin)
	portrait.get_parent().move_child(portrait, old.get_index())
	old.hide()
	old.queue_free()
	stage.performance.setup(portrait, stage.performance.acting, skin)
	speech = ""
	if not animation.is_empty():
		stage.advance(clampf((clock - anim_start) / anim_duration, 0.0, 1.0))
	_refresh_workbench()
	_mark_selected()

func _mark_selected() -> void:
	for i in pause_cards.size():
		var card := pause_cards[i]
		card.disabled = i == skin or animation == "taste"
		card.text = ("✓  " if i == skin else "") + SKINS[i]
		card.add_theme_color_override("font_disabled_color", GOLD if i == skin else MUTED)
		card.add_theme_stylebox_override("disabled", _style(Color("#30291d") if i == skin else INK, GOLD if i == skin else EDGE))

func _toggle_pause() -> void:
	visitor.booth.scope(false)
	if is_instance_valid(pause_panel):
		pause_panel.hide()
		pause_panel.queue_free()
		pause_panel = null
		view.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED
		pause_cards.clear()
		previews.clear()
		Input.mouse_mode = prior_mouse_mode
		for cue in fx:
			fx[cue].stream_paused = false
		return
	prior_mouse_mode = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if not voices.is_empty():
		DisplayServer.tts_stop()
	for cue in fx:
		if cue != "click":
			fx[cue].stream_paused = true
	preview_time = clock
	previews.clear()
	pause_panel = Control.new()
	view.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED
	pause_panel.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_ENABLED
	_place(pause_panel, view, Rect2(0, 0, 1440, 900))
	pause_dim = _fill(pause_panel, Rect2(0, 0, 1440, 900), Color(0.018, 0.026, 0.016, 0.74))
	pause_center = Control.new()
	pause_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pause_panel.add_child(pause_center)
	_fit_view()
	var sheet := Control.new()
	_place(sheet, pause_center, Rect2(337, 112, 766, 700))
	_box(sheet, Rect2(0, 0, 766, 700), Color("#151a13"), EDGE)
	_fill(sheet, Rect2(41, 38, 27, 2), GOLD)
	_label(sheet, "31 ДЕКАБРЯ   /   НОЧНАЯ СМЕНА", Rect2(80, 24, 450, 30), 16, GOLD)
	_label(sheet, "Пауза", Rect2(39, 57, 380, 72), 58, PAPER, true)
	_button(sheet, "Управление", Rect2(329, 75, 186, 39), visitor.open.bind("keys"))
	_button(sheet, "Экран и звук", Rect2(533, 75, 190, 39), _open_audio)
	for i in 2:
		var y := 148 + i * 55
		_label(sheet, ["Музыка", "Эффекты"][i], Rect2(43, y, 150, 40), 21, PAPER)
		var slider := HSlider.new()
		slider.theme = audio_dialog.theme
		slider.max_value = 1.0
		slider.step = 0.01
		slider.value = music_level if i == 0 else effects_level
		_place(slider, sheet, Rect2(210, y, 425, 40))
		var value := _label(sheet, "", Rect2(640, y, 81, 40), 19, GOLD, false, HORIZONTAL_ALIGNMENT_RIGHT)
		var sync := func(level: float):
			slider.set_value_no_signal(level)
			value.text = "%d%%" % roundi(level * 100)
		sync.call(slider.value)
		slider.value_changed.connect(_change_volume.bind(i == 0))
		slider.value_changed.connect(sync)
		audio_sliders[i].value_changed.connect(sync)
		sheet.tree_exiting.connect(audio_sliders[i].value_changed.disconnect.bind(sync))
		if i == 1:
			slider.drag_ended.connect(func(changed: bool):
				if changed: _play("click"))
	_fill(sheet, Rect2(42, 263, 681, 1), EDGE)
	_label(sheet, "ЗА СТОЙКОЙ", Rect2(43, 278, 235, 32), 16, GOLD)
	if animation == "taste":
		_label(sheet, "Сменить бармена можно после дегустации", Rect2(240, 278, 483, 32), 17, MUTED, false, HORIZONTAL_ALIGNMENT_RIGHT)
	for i in SKINS.size():
		var x := 43 + 232 * i
		_gradient(sheet, Rect2(x, 321, 216, 186), Color("#303828"), INK, true)
		previews.append(_make_portrait(sheet, Rect2(x + 16, 328, 184, 179), i))
		_button(sheet, SKINS[i], Rect2(x, 507, 216, 47), _choose_skin.bind(i))
		pause_cards.append(sheet.get_child(-1) as Button)
	_mark_selected()
	_fill(sheet, Rect2(42, 583, 681, 1), EDGE)
	_button(sheet, "Продолжить   ·   Esc", Rect2(43, 610, 327, 53), _toggle_pause, true)
	_button(sheet, "Выйти из игры", Rect2(395, 610, 328, 53), get_tree().quit)
	var tween := sheet.create_tween().set_parallel()
	tween.tween_property(sheet, "position:y", 100.0, 0.23).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(sheet, "modulate:a", 1.0, 0.20).from(0.0)

func _start_shift() -> void:
	winter = preload("res://winter.gd").new()
	winter.g = self
	visitor.reset()
	money = Data.START_CASH
	time_left = START_TIME
	served = 0
	tasted = 0
	earned = 0
	ready_recipe = -1
	ready_quality = 0
	prepaid = false
	premium_shop = false
	animation = ""
	recipe = 0
	mix.clear()
	premium_mix.clear()
	stock.clear()
	premium_stock.clear()
	for id in Data.GOODS:
		stock[id] = 0 if id in Data.SPECIAL_ORDERS else Data.START_PORTIONS
		premium_stock[id] = 0
	stock["absinthe"] = 1
	tab = "cold"
	speech = ""
	notice = "Выбери рецепт и добавь ингредиенты."
	notice_color = MUTED
	_show_shift()

func _build_interior() -> void:
	room_area = Control.new()
	room_area.position = Vector2(0, 86)
	room_area.size = Vector2(1440, 814)
	room_area.clip_contents = true
	room_area.mouse_filter = Control.MOUSE_FILTER_STOP
	room_area.gui_input.connect(_room_click)
	view.add_child(room_area)
	var puppet := SubViewport.new()
	puppet.name = "BartenderSprites"
	puppet.size = Vector2i(1018, 632)
	puppet.transparent_bg = true
	puppet.disable_3d = true
	puppet.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	view.add_child(puppet)
	var canvas := Control.new()
	canvas.size = Vector2(1018, 632)
	puppet.add_child(canvas)
	var portrait_rect := Rect2(280, 76, 459, 483)
	portrait = _make_portrait(canvas, portrait_rect, skin)
	var acting := _picture(canvas, portrait_rect, faces[skin])
	acting.pivot_offset = portrait.pivot_offset
	stage = Stage.new()
	stage.position.y = -31.0
	canvas.add_child(stage)
	stage.performance.setup(portrait, acting, skin)
	room_render = SubViewport.new()
	room_render.name = "BarInterior"
	room_render.size = Vector2i(1440, 814)
	room_render.own_world_3d = true
	room_render.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	view.add_child(room_render)
	room = Room.new()
	room_render.add_child(room)
	room.keys=visitor.keys
	room.setup(puppet.get_texture())
	room.gallery.playing=visitor.track!=-1
	room_picture = _picture(room_area, Rect2(0, 0, 1440, 814), room_render.get_texture(), TextureRect.STRETCH_SCALE)

func _show_shift() -> void:
	_base("shift")
	_build_interior()
	visitor_stage = Stage.new()
	visitor_stage.foreground_only = true
	visitor_stage.position.y = -16.0
	visitor_stage.visitor = _load_texture("res://assets/visitor_grip.png")
	room_area.add_child(visitor_stage)
	_build_room_hud()
	_fill(view, Rect2(0, 0, 1440, 86), INK)
	_fill(view, Rect2(0, 85, 1440, 1), EDGE)
	_label(view, "НОВОГОДНИЙ БАР", Rect2(32, 18, 431, 49), 30, PAPER, true)
	_button(view, "Отойти", Rect2(371, 20, 138, 45), _toggle_service)
	retreat = view.get_child(-1)
	_label(view, "ДО ЗАКРЫТИЯ", Rect2(522, 16, 164, 52), 16, MUTED)
	winter.clock_title = view.get_child(-1)
	stats = _label(view, "", Rect2(684, 12, 144, 58), 36, GOLD)
	balance = _label(view, "", Rect2(848, 15, 147, 56), 28, GREEN, false, HORIZONTAL_ALIGNMENT_RIGHT)
	_button(view, "Esc · Пауза", Rect2(1039, 20, 142, 45), _toggle_pause)
	_button(view, "Завершить смену", Rect2(1209, 20, 197, 45), _end_shift)
	panel = Control.new()
	view.add_child(panel)
	workbench = Control.new()
	view.add_child(workbench)
	_refresh_panel()
	_refresh_workbench()
	_update_stats()
	winter.objective()
	weather_line = 0
	caption_until = 0.0
	_set_room_mode("walk")
	if wind.stream:
		wind.play()

func _build_room_hud() -> void:
	room_hud = Control.new()
	room_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	room_area.add_child(room_hud)
	_fill(room_hud, Rect2(718, 404, 4, 4), Color(0.93, 0.79, 0.58, 0.78))
	room_caption = _label(room_hud, "", Rect2(285, 600, 870, 45), 23, PAPER, true, HORIZONTAL_ALIGNMENT_CENTER)
	room_caption.add_theme_color_override("font_outline_color", INK)
	room_caption.add_theme_constant_override("outline_size", 5)

func _set_room_mode(next: String) -> void:
	if next!="walk":visitor.booth.stow()
	room.set_mode(next)
	retreat.visible = next != "walk"
	retreat.tooltip_text = visitor.key("leave")
	var service := next == "service"
	_fit_view()
	room_hud.visible = not service
	panel.visible = service
	workbench.visible = service
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if next == "walk" and DisplayServer.get_name() != "headless" else Input.MOUSE_MODE_VISIBLE
	_update_room_hud()

func _toggle_service() -> void:
	if not animation.is_empty():
		return
	_set_room_mode("walk" if room.mode == "service" else "service")

func _room_click(event: InputEvent) -> void:
	if room.mode == "walk" and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _interact() -> void:
	if not animation.is_empty():
		return
	if room.mode == "seat" or room.mode == "service":
		_set_room_mode("walk")
	elif room.context() == "service":
		_set_room_mode("service")
	elif room.context() == "seat":
		_set_room_mode("seat")
		_say_room(WEATHER_LINES[weather_line])
		weather_line = (weather_line + 1) % WEATHER_LINES.size()
	elif room.context() == "exit":
		if winter.packed:
			winter.enter()
			return
		room.pull_exit_handle()
		visitor.open("exit")
	elif room.context() == "record":
		visitor.open("record")
	elif room.context() == "vendor":
		visitor.open("vendor")
	elif room.context() == "stairs":
		visitor.open("stairs")

func _say_room(line: String) -> void:
	room_caption.text = line
	caption_context = room.context()
	caption_until = clock + 7.0
	if not voices.is_empty():
		DisplayServer.tts_speak(line, voices[0], 59, 0.99, 0.88, 0, true)

func _update_room_hud() -> void:
	if room.mode == "service":
		return
	var context: String = room.context()
	if context != caption_context or (context == "seat" and room.mode != "seat"):
		caption_until = 0.0
	room_caption.visible = clock < caption_until

func _update_wind() -> void:
	var proximity: float = room.window_proximity()
	wind.volume_db = lerpf(-29.0, -13.5, proximity) + linear_to_db(maxf(effects_level, 0.0001))

func _align_handoff() -> void:
	var plane: Vector2 = stage.handoff_point() + stage.position
	var projected: Vector2 = room.project_puppet_point(plane)
	var rim: Vector2 = room.project_puppet_point(plane - Vector2(0, 90.0))
	visitor_stage.handoff_origin = projected - visitor_stage.position
	visitor_stage.handoff_zoom = projected.distance_to(rim) / 90.0 * 0.49

func _update_stats() -> void:
	if winter.outside:return
	var seconds := ceili(time_left)
	stats.text = "%02d:%02d" % [floori(seconds / 60.0), seconds % 60]
	if seconds >= 3600:
		stats.text = "%d:%02d:%02d" % [floori(seconds / 3600.0), floori(seconds / 60.0) % 60, seconds % 60]
	stats.add_theme_font_size_override("font_size", 29 if seconds >= 3600 else 36)
	stats.modulate = RED if seconds < 30 else Color.WHITE
	balance.text = "$ %d" % money

func _set_tab(next: String) -> void:
	if next == "book":
		_show_recipe_book()
		return
	tab = next
	_refresh_panel()

func _refresh_panel() -> void:
	_clear(panel)
	_box(panel, Rect2(1018, 86, 422, 814), Color("#171b13"), EDGE)
	_label(panel, "Магазин" if tab == "store" else "На рабочем месте",
		Rect2(1040, 105, 360, 43), 29, PAPER, true)
	var tabs := [["cold", "Холодильник", 122], ["shelf", "Полка", 67], ["book", "Рецепты", 82], ["store", "Магазин", 88]]
	var tab_x := 1039
	for i in range(tabs.size()):
		_button(panel, tabs[i][1], Rect2(tab_x, 160, tabs[i][2], 39),
			_set_tab.bind(tabs[i][0]), tabs[i][0] == tab)
		tab_x += tabs[i][2] + 5
	if tab == "store":
		_show_stock(true)
	else:
		_show_stock(false)
	if _can_claim_reserve():
		_button(panel, "Взять дежурный набор бесплатно", Rect2(1040, 842, 377, 37), _claim_reserve, true)

const PRINT := Color("#35251c")
const RUBRIC := Color("#873b29")
const RULE := Color("#bda479")
const PINE := Color("#245442")

func _close_book() -> void:
	book.hide()
	book.queue_free()
	book = null
	index_buttons.clear()
	view.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED

func _show_recipe_book() -> void:
	if is_instance_valid(book):
		return
	view.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED
	book = ColorRect.new()
	book.color = Color(0.02, 0.018, 0.013, 0.82)
	book.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_ENABLED
	_place(book, view, Rect2(-view.position, self.size))
	var spread := Control.new()
	spread.name = "Spread"
	_place(spread, book, Rect2(view.position + Vector2(48, 52), Vector2(1344, 796)))
	_fill(spread, Rect2(-10, -9, 1364, 820), Color("#48261b"))
	_box(spread, Rect2(-5, -4, 1354, 808), Color("#653523"), RULE)
	var paper := _fill(spread, Rect2(0, 0, 1344, 796), Color.WHITE)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://paper.gdshader")
	paper.material = mat
	_label(spread, "Книга рецептов", Rect2(34, 24, 450, 62), 44, PRINT, true)
	_label(spread, "✓  Всё в наличии", Rect2(478, 38, 200, 39), 20, PINE, false, HORIZONTAL_ALIGNMENT_RIGHT)
	_fill(spread, Rect2(35, 96, 644, 2), RUBRIC)
	var ids := range(Data.DRINKS.size())
	ids.sort_custom(func(a, b): return Data.DRINKS[a][0] < Data.DRINKS[b][0])
	var lines := ceili(ids.size() / 2.0)
	for n in ids.size():
		var id: int = ids[n]
		var x := 29 if n < lines else 362
		var y := 111 + (n % lines) * 47
		var btn := Button.new()
		btn.text = ("✓   " if winter.packed or id in winter.collection() else "·    ") + Data.DRINKS[id][0]
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		btn.add_theme_font_override("font", body_font)
		btn.add_theme_font_size_override("font_size", 21)
		btn.add_theme_color_override("font_hover_color", RUBRIC)
		btn.add_theme_color_override("font_focus_color", RUBRIC)
		btn.add_theme_stylebox_override("hover", _style(Color("#e1c797"), RULE))
		btn.add_theme_stylebox_override("pressed", _style(RULE, RULE))
		btn.add_theme_stylebox_override("focus", _style(Color.TRANSPARENT, RUBRIC))
		btn.pressed.connect(_read_recipe.bind(id))
		_place(btn, spread, Rect2(x, y, 322, 44))
		index_buttons[id] = btn
	_fill(spread, Rect2(35, 732, 644, 1), RULE)
	_label(spread, "%d напитков   ·   По алфавиту" % ids.size(), Rect2(35, 739, 345, 42), 18, RUBRIC)
	_label(spread, "Таймер на паузе", Rect2(377, 739, 300, 42), 18, PRINT, false, HORIZONTAL_ALIGNMENT_RIGHT)
	page = Control.new()
	_place(page, spread, Rect2(755, 0, 552, 796))
	_read_recipe(recipe)
	spread.pivot_offset = Vector2(672, 398)
	var tween := spread.create_tween().set_parallel()
	tween.tween_property(spread, "scale", Vector2.ONE, 0.21).from(Vector2(0.94, 0.94)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(spread, "modulate:a", 1.0, 0.16).from(0.0)

func _read_recipe(id: int) -> void:
	_clear(page)
	for key in index_buttons:
		var btn: Button = index_buttons[key]
		btn.add_theme_color_override("font_color", PAPER if key == id else PRINT)
		var color := PINE if key == id else Color.TRANSPARENT
		btn.add_theme_stylebox_override("normal", _style(color, color))
		btn.add_theme_color_override("font_focus_color", PAPER if key == id else PRINT)
	var drink: Array = Data.DRINKS[id]
	var category: int = drink[1]
	_label(page, Data.CATEGORIES[category].to_upper(), Rect2(0, 31, 365, 34), 17, RUBRIC)
	_button(page, "Закрыть  ·  Esc", Rect2(395, 24, 157, 41), _close_book)
	_label(page, drink[0], Rect2(0, 78, 552, 66), 36 if drink[0].length() > 19 else 43, PRINT, true)
	_label(page, "Гостю   $%d       /       Бармену   +%s" % [Data.payout(drink), _format_bonus(Data.bonus(drink))], Rect2(0, 138, 552, 31), 21, PINE)
	_label(page, "Себестоимость $%d     ·     Прибыль $%d" % [Data.cost(drink), Data.payout(drink) - Data.cost(drink)], Rect2(0, 169, 552, 29), 18, RUBRIC)
	_fill(page, Rect2(0, 201, 552, 2), RUBRIC)
	_label(page, "По одной порции", Rect2(0, 212, 280, 33), 19, RUBRIC)
	_label(page, "Где взять", Rect2(290, 212, 150, 33), 19, RUBRIC)
	_label(page, "Запас", Rect2(440, 212, 112, 33), 19, RUBRIC, false, HORIZONTAL_ALIGNMENT_RIGHT)
	for n in drink[3].size():
		var item: String = drink[3][n]
		var good: Array = Data.GOODS[item]
		var count: int = stock[item] + premium_stock[item] + mix.count(item)
		var y: int = 250 + 41 * n
		_label(page, good[0], Rect2(0, y, 285, 39), 21, PRINT)
		_label(page, "Холодильник" if good[2] else "Полка", Rect2(290, y, 145, 39), 20, PRINT)
		_label(page, str(count) if count else "Нет", Rect2(440, y, 112, 39), 21, PINE if count else RUBRIC, false, HORIZONTAL_ALIGNMENT_RIGHT)
		_fill(page, Rect2(0, y + 40, 552, 1), RULE)
	var method: String = {"shake":"Встряхни в шейкере", "heat":"Подогрей смесь", "stir":"Смешай в бокале"}[drink[2]]
	_label(page, method, Rect2(0, 590, 552, 48), 28, PRINT, true)
	var locked := not animation.is_empty() or ready_recipe >= 0
	var note := "Все ингредиенты есть" if _can_make(id) else "Недостающее можно купить в магазине"
	if locked:
		note = "Сначала закончи текущий заказ"
	elif id in Data.DISLIKES[skin]:
		note = "%s не любит этот напиток  ·  −$%d" % [SKINS[skin], Data.TASTE_FINE]
	_label(page, note, Rect2(0, 644, 552, 38), 20, RUBRIC)
	_button(page, "Выбрать рецепт", Rect2(0, 707, 552, 58), _take_recipe.bind(id), true, locked)

func _take_recipe(id: int) -> void:
	_close_book()
	if recipe != id:
		_choose_recipe(id)
	_set_tab("cold" if Data.GOODS[Data.DRINKS[id][3][0]][2] else "shelf")

func _choose_recipe(index: int) -> void:
	if not animation.is_empty() or ready_recipe >= 0:
		return
	recipe = index
	_return_mix()
	speech = ""
	notice = "Рецепт выбран. Добавь ингредиенты из холодильника и с полки."
	notice_color = MUTED
	panel.set_meta("scroll_cold", 0)
	panel.set_meta("scroll_shelf", 0)
	panel.set_meta("scroll_store", 0)
	_set_tab("cold")
	_refresh_workbench()

func _show_stock(shop: bool) -> void:
	if shop:
		_button(panel, "Обычные", Rect2(1040, 211, 176, 33), _select_grade.bind(false), not premium_shop)
		_button(panel, "★ Отборные", Rect2(1224, 211, 182, 33), _select_grade.bind(true), premium_shop)
	else:
		_label(panel, "ХОЛОДИЛЬНИК" if tab == "cold" else "ПОЛКА  /  БУТЫЛКИ И СПЕЦИИ",
			Rect2(1040, 206, 376, 36), 14, GOLD)
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(1040, 251)
	scroll.size = Vector2(377, 576)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", 6)
	scroll.add_child(rows)
	var requirements: Array = Data.DRINKS[recipe][3]
	var order := requirements.duplicate()
	for id in Data.GOODS:
		if not id in order:
			order.append(id)
	for id in order:
		var item: Array = Data.GOODS[id]
		if not shop and item[2] != (tab == "cold"):
			continue
		var row := Control.new()
		row.custom_minimum_size = Vector2(345, 36)
		rows.add_child(row)
		var wanted: bool = id in requirements and id not in mix
		var text_color := GOLD if wanted else MUTED
		_label(row, item[0], Rect2(7, 0, 203, 36), 17, text_color)
		if shop:
			var price := _price(id, premium_shop)
			var remaining: int = premium_stock[id] if premium_shop else stock[id]
			_label(row, "×%d" % remaining, Rect2(208, 0, 48, 36), 16, MUTED)
			_button(row, "$%d" % price, Rect2(263, 0, 79, 35), _buy.bind(id, premium_shop), false, money < price)
		else:
			var locked := ready_recipe >= 0 or not animation.is_empty() or mix.size() >= 10
			_label(row, "×%d" % stock[id], Rect2(200, 0, 34, 36), 16, GREEN if stock[id] else RED)
			_button(row, "+", Rect2(238, 0, 48, 35), _add_ingredient.bind(id), wanted and stock[id] > 0, locked or stock[id] <= 0)
			if premium_stock[id] > 0:
				_button(row, "★%d" % premium_stock[id], Rect2(292, 0, 56, 35), _add_ingredient.bind(id, true), wanted, locked)
	if shop and not _can_claim_reserve():
		var hint := "Цена за порцию. ★ даёт +$%d к выручке." % Data.PREMIUM_TIP
		_label(panel, hint, Rect2(1040, 843, 380, 28), 14, MUTED)
	var scroll_key := "scroll_" + tab
	var old_scroll := int(panel.get_meta(scroll_key, 0))
	if old_scroll:
		scroll.set_deferred("scroll_vertical", old_scroll)
	scroll.get_v_scroll_bar().value_changed.connect(func(value: float): panel.set_meta(scroll_key, int(value)))

func _refresh_workbench() -> void:
	_clear(workbench)
	_box(workbench, Rect2(0, 656, 1018, 244), Color("#151811"), EDGE)
	var entry: Array = Data.DRINKS[recipe]
	_label(workbench, "РЕЦЕПТ   /   " + Data.CATEGORIES[entry[1]].to_upper(), Rect2(30, 671, 595, 25), 14, GOLD)
	_label(workbench, entry[0], Rect2(29, 696, 610, 56), 43, PAPER, true)
	_label(workbench, Data.METHOD_NAMES[entry[2]], Rect2(675, 676, 307, 30), 17, MUTED, false, HORIZONTAL_ALIGNMENT_RIGHT)
	var quality := ready_quality if ready_recipe >= 0 else premium_mix.size()
	var payoff: int = Data.payout(entry, quality)
	var tasting := "+" + _format_bonus(Data.bonus(entry))
	_label(workbench, ("Оплачено  /  " if prepaid else "$%d  /  " % payoff) + tasting,
		Rect2(675, 704, 307, 31), 22, GREEN, false, HORIZONTAL_ALIGNMENT_RIGHT)
	if recipe in Data.DISLIKES[skin]:
		_label(workbench, "%s не любит этот напиток  ·  −$%d" % [SKINS[skin], Data.TASTE_FINE],
			Rect2(652, 736, 330, 19), 14, RED, false, HORIZONTAL_ALIGNMENT_RIGHT)
	var requirements: Array = entry[3]
	var x := 31.0
	var y := 758.0
	for id in requirements:
		var title: String = Data.GOODS[id][0]
		var width := minf(245, 33 + body_font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x)
		if x + width > 985:
			x = 31.0
			y += 28.0
		var used: bool = id in mix or ready_recipe >= 0
		_box(workbench, Rect2(x, y, width, 25), Color("#29311c") if used else Color("#21251a"), EDGE)
		var badge := "★  " if id in premium_mix else ("✓  " if used else "·  ")
		_label(workbench, badge + title, Rect2(x + 6, y, width - 10, 25), 16, GOLD if id in premium_mix else (GREEN if used else MUTED))
		x += width + 6
	_label(workbench, notice, Rect2(30, 818, 498, 62), 17, notice_color, false, HORIZONTAL_ALIGNMENT_LEFT, true)
	if not speech.is_empty():
		_box(workbench, Rect2(26, 551, 966, 87), Color(0.06, 0.07, 0.047, 0.95), EDGE)
		_label(workbench, SKINS[skin].to_upper(), Rect2(43, 560, 870, 25), 14, GOLD)
		_label(workbench, speech, Rect2(43, 586, 926, 40), 20, PAPER, false, HORIZONTAL_ALIGNMENT_LEFT, true)
	if not animation.is_empty():
		_label(workbench, "…", Rect2(871, 818, 108, 57), 35, GOLD, false, HORIZONTAL_ALIGNMENT_RIGHT)
	elif ready_recipe >= 0:
		_button(workbench, visitor.pack_label(), Rect2(517,829,144,45), visitor.pack,false,not visitor.slots.has(null) or money < visitor.pack_cost())
		workbench.get_child(-1).tooltip_text = "Чемодан полон" if not visitor.slots.has(null) else ("Не хватает $%d" % (visitor.pack_cost()-money) if money < visitor.pack_cost() else "Положить в чемодан")
		_button(workbench, "Выпить", Rect2(668, 829, 121, 45), _deliver.bind(false), true)
		_button(workbench, "Дать бармену", Rect2(799, 829, 186, 45), _deliver.bind(true))
	else:
		_button(workbench, "Очистить", Rect2(559, 829, 131, 45), _empty, false, mix.is_empty())
		_button(workbench, Data.METHOD_NAMES[entry[2]], Rect2(701, 829, 284, 45), _prepare, true, mix.is_empty())

func _add_ingredient(id: String, quality := false) -> void:
	var supplies := premium_stock if quality else stock
	if supplies[id] <= 0 or ready_recipe >= 0 or not animation.is_empty() or mix.size() >= 10:
		return
	supplies[id] -= 1
	mix.append(id)
	if quality:
		premium_mix.append(id)
	speech = ""
	var count := mix.count(id)
	var requirements: Array = Data.DRINKS[recipe][3]
	if id not in requirements or count > requirements.count(id):
		notice = "Лишний ингредиент: %s. Можно очистить смесь." % Data.GOODS[id][0]
		notice_color = RED
	elif mix.size() == requirements.size() and _matches_recipe(recipe):
		notice = "Все ингредиенты на месте."
		notice_color = GREEN
	else:
		notice = "Добавлено: %s   ·   %d/%d порций" % [Data.GOODS[id][0], mix.size(), requirements.size()]
		notice_color = MUTED
	_refresh_panel()
	_refresh_workbench()

func _select_grade(quality: bool) -> void:
	premium_shop = quality
	_refresh_panel()

func _price(id: String, quality: bool) -> int:
	return Data.portion(id, quality)

func _buy(id: String, quality := false) -> void:
	var price := _price(id, quality)
	if money < price:
		return
	money -= price
	var supplies := premium_stock if quality else stock
	supplies[id] += Data.PACK
	notice = "%s%s: +%d порция в запасе." % ["★ " if quality else "", Data.GOODS[id][0], Data.PACK]
	notice_color = GREEN
	_play("cash")
	_refresh_panel()
	_refresh_workbench()
	_update_stats()

func _return_mix() -> void:
	for id in mix:
		stock[id] += 1
	for id in premium_mix:
		stock[id] -= 1
		premium_stock[id] += 1
	mix.clear()
	premium_mix.clear()

func _can_make(index: int) -> bool:
	var requirements: Array = Data.DRINKS[index][3]
	for id in requirements:
		if stock[id] + premium_stock[id] + mix.count(id) < requirements.count(id):
			return false
	return true

func _can_claim_reserve() -> bool:
	if not animation.is_empty() or ready_recipe >= 0:
		return false
	for i in range(Data.DRINKS.size()):
		var missing := 0
		for id in Data.DRINKS[i][3]:
			if stock[id] + premium_stock[id] + mix.count(id) == 0:
				missing += Data.portion(id)
		if missing <= money:
			return false
	return true

func _claim_reserve() -> void:
	if not _can_claim_reserve():
		return
	_return_mix()
	for id in Data.DRINKS[Data.HOUSE_RECIPE][3]:
		stock[id] += 1
	recipe = Data.HOUSE_RECIPE
	speech = ""
	notice = "Дежурный набор для «Беллини». Подай его гостю за $%d." % Data.payout(Data.DRINKS[recipe])
	notice_color = GREEN
	_set_tab("cold")
	_refresh_workbench()

func _empty() -> void:
	_return_mix()
	notice = "Смесь очищена. Порции возвращены в запас."
	notice_color = MUTED
	_refresh_panel()
	_refresh_workbench()

func _matches_recipe(index: int) -> bool:
	var ingredients: Array = Data.DRINKS[index][3]
	if mix.size() != ingredients.size():
		return false
	for id in ingredients:
		if mix.count(id) != ingredients.count(id):
			return false
	return true

func _prepare() -> void:
	if ready_recipe >= 0 or not animation.is_empty() or mix.is_empty():
		return
	if not _matches_recipe(recipe):
		notice = "Проверь состав: рецепт и смесь расходятся."
		notice_color = RED
		_refresh_workbench()
		return
	var entry: Array = Data.DRINKS[recipe]
	stage.liquid = Color("#" + entry[4])
	stage.glass_kind = entry[1]
	speech = ""
	notice = "Напиток готовится…"
	notice_color = GOLD
	_begin_animation(entry[2], 1.48)
	_play(entry[2])

func _drink_from_case(id: int) -> void:
	var drink: Array = Data.DRINKS[id]
	room_hud.hide()
	_begin_animation("case_sip", 1.94)
	visitor_stage.liquid = Color("#"+drink[4])
	visitor_stage.glass_kind = drink[1]
	sip_queued = true

func _deliver(taste: bool) -> void:
	if ready_recipe < 0 or not animation.is_empty():
		return
	stage.effect = Data.DRINKS[ready_recipe][1]
	stage.bad_taste = taste and ready_recipe in Data.DISLIKES[skin]
	notice = "%s пробует напиток…" % SKINS[skin] if taste else "Вы пьёте «%s»…" % Data.DRINKS[ready_recipe][0]
	notice_color = MUTED
	speech = ""
	_begin_animation("taste" if taste else "serve", 3.05 if taste else 2.25)
	sip_queued = true

func _begin_animation(kind: String, duration: float) -> void:
	animation = kind
	anim_start = clock
	anim_duration = duration
	stage.action = kind
	stage.advance(0.0)
	if kind == "serve":
		_align_handoff()
	visitor_stage.action = kind
	visitor_stage.liquid = stage.liquid
	visitor_stage.glass_kind = stage.glass_kind
	visitor_stage.advance(0.0)
	_refresh_panel()
	_refresh_workbench()

func _finish_animation() -> void:
	var previous := animation
	animation = ""
	stage.action = ""
	stage.advance(0.0)
	visitor_stage.action = ""
	visitor_stage.advance(0.0)
	sip_queued = false
	if previous == "case_sip":
		room_hud.visible = room.mode != "service"
		_refresh_panel()
		_refresh_workbench()
		return
	if previous == "taste" or previous == "serve":
		var entry: Array = Data.DRINKS[ready_recipe]
		if previous == "taste":
			time_left += Data.bonus(entry)
			tasted += 1
			_say(entry[5 + skin] if entry.size() > 5 + skin else Data.PASHA_ORIGINAL_REACTIONS[ready_recipe])
			notice = "Время смены   +%s" % _format_bonus(Data.bonus(entry))
			if stage.bad_taste:
				var fine := mini(Data.TASTE_FINE, money)
				money -= fine
				notice += "   ·   Штраф −$%d" % fine
			if is_instance_valid(portrait):
				portrait.rotation = 0.0
		else:
			var price: int = 0 if prepaid else Data.payout(entry, ready_quality)
			money += price
			earned += price
			served += 1
			notice = "Оплата за «%s»   +$%d" % [entry[0], price]
			if prepaid:
				notice = "Напиток уже оплачен."
			else:
				_play("cash")
		notice_color = RED if stage.bad_taste else GREEN
		ready_recipe = -1
		ready_quality = 0
		prepaid = false
		premium_mix.clear()
		stage.bad_taste = false
		stage.filled = false
	else:
		ready_quality = premium_mix.size()
		mix.clear()
		ready_recipe = recipe
		stage.filled = true
		_say("Заказ готов!" if (served + tasted) % 2 == 0 else "Ваш напиток «%s» готов." % Data.DRINKS[recipe][0])
		notice = "Выпей, убери в чемодан или дай бармену, чтобы продлить смену."
		notice_color = GOLD
		_play("cash")
	stage.queue_redraw()
	_refresh_panel()
	_refresh_workbench()

	if previous in ["shake","stir","heat"]:
		winter.offer()

func _end_shift() -> void:
	if animation.is_empty():
		_show_results()

func _show_results() -> void:
	_base("results")
	_fill(view, Rect2(0, 0, 1440, 900), Color(0.028, 0.04, 0.028, 0.76))
	_box(view, Rect2(420, 190, 600, 526), Color("#171b13"), EDGE)
	_label(view, "Смена закрыта", Rect2(444, 242, 552, 94), 63, PAPER, true, HORIZONTAL_ALIGNMENT_CENTER)
	_label(view, "Бармен   %s" % SKINS[skin], Rect2(477, 346, 486, 55), 25, GOLD, false, HORIZONTAL_ALIGNMENT_CENTER)
	_fill(view, Rect2(476, 420, 488, 1), EDGE)
	_label(view, "Подано гостям   %d     ·     Дегустаций   %d" % [served, tasted], Rect2(457, 442, 526, 44),
		22, PAPER, false, HORIZONTAL_ALIGNMENT_CENTER)
	_label(view, "Выручка   $%d     ·     В кассе   $%d" % [earned, money], Rect2(457, 490, 526, 50),
		22, GREEN, false, HORIZONTAL_ALIGNMENT_CENTER)
	_button(view, "Ещё смена", Rect2(477, 597, 224, 54), _start_shift, true)
	_button(view, "В меню", Rect2(719, 597, 244, 54), _show_menu)

func _format_bonus(seconds: int) -> String:
	var minutes := floori(seconds / 60.0)
	return "%d мин" % minutes if seconds % 60 == 0 else "%d мин %d сек" % [minutes, seconds % 60]

func _place(node: Control, parent: Control, rect: Rect2) -> void:
	node.position = rect.position
	node.size = rect.size
	parent.add_child(node)

func _clear(node: Control) -> void:
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()

func _fill(parent: Control, rect: Rect2, color: Color) -> ColorRect:
	var node := ColorRect.new()
	node.color = color
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(node, parent, rect)
	return node

func _gradient(parent: Control, rect: Rect2, first: Color, last: Color, vertical := false) -> TextureRect:
	var colors := Gradient.new()
	colors.colors = PackedColorArray([first, last])
	var texture := GradientTexture2D.new()
	texture.gradient = colors
	texture.fill_to = Vector2(0, 1) if vertical else Vector2(1, 0)
	return _picture(parent, rect, texture, TextureRect.STRETCH_SCALE)

func _picture(parent: Control, rect: Rect2, texture: Texture2D, stretch := TextureRect.STRETCH_KEEP_ASPECT_CENTERED) -> TextureRect:
	var node := TextureRect.new()
	node.texture = texture
	node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	node.stretch_mode = stretch
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(node, parent, rect)
	return node

func _style(bg: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(1)
	style.set_content_margin_all(4)
	return style

func _box(parent: Control, rect: Rect2, bg: Color, border: Color) -> void:
	var node := Panel.new()
	node.add_theme_stylebox_override("panel", _style(bg, border))
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(node, parent, rect)

func _label(parent: Control, content: String, rect: Rect2, font_size: int, color: Color,
		display := false, align := HORIZONTAL_ALIGNMENT_LEFT, wrap := false) -> Label:
	var node := Label.new()
	node.text = content
	node.horizontal_alignment = align
	node.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if wrap:
		node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	node.add_theme_font_override("font", display_font if display else body_font)
	node.add_theme_color_override("font_color", color)
	node.add_theme_font_size_override("font_size", font_size)
	_place(node, parent, rect)
	return node

func _button(parent: Control, content: String, rect: Rect2, action: Callable, accent := false, disabled := false) -> void:
	var node := Button.new()
	node.text = content
	node.disabled = disabled
	node.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	node.add_theme_font_override("font", body_font)
	node.add_theme_font_size_override("font_size", 19 if rect.size.y >= 44 else 16)
	node.add_theme_color_override("font_color", INK if accent else PAPER)
	node.add_theme_color_override("font_hover_color", INK if accent else GOLD)
	node.add_theme_color_override("font_pressed_color", INK if accent else PAPER)
	node.add_theme_color_override("font_disabled_color", Color("#7d7968"))
	node.add_theme_stylebox_override("normal", _style(Color("#dca35e") if accent else Color("#22271b"), GOLD if accent else EDGE))
	node.add_theme_stylebox_override("hover", _style(Color("#f4c27e") if accent else Color("#333b27"), GOLD))
	node.add_theme_stylebox_override("pressed", _style(Color("#ba814a") if accent else Color("#3d462c"), GOLD))
	node.add_theme_stylebox_override("disabled", _style(Color("#1b1e16"), Color("#3c3b2e")))
	var focus := _style(Color.TRANSPARENT, GOLD)
	focus.set_border_width_all(2)
	node.add_theme_stylebox_override("focus", focus)
	node.pressed.connect(func():
		_play("click")
		action.call()
	)
	_place(node, parent, rect)

func _init_audio() -> void:
	music = AudioStreamPlayer.new()
	add_child(music)
	wind = AudioStreamPlayer.new()
	add_child(wind)
	var wind_path := "res://assets/window_wind.wav"
	if ResourceLoader.exists(wind_path):
		var atmosphere := load(wind_path) as AudioStreamWAV
		atmosphere.loop_mode = AudioStreamWAV.LOOP_FORWARD
		atmosphere.loop_end = roundi(atmosphere.get_length() * atmosphere.mix_rate)
		wind.stream = atmosphere
		wind.volume_db = -26.0
	var config := ConfigFile.new()
	if config.load(SOUND_FILE) == OK:
		music_level = clampf(float(config.get_value("audio", "music", music_level)), 0.0, 1.0)
		effects_level = clampf(float(config.get_value("audio", "effects", effects_level)), 0.0, 1.0)
		music_path = str(config.get_value("audio", "track", ""))
	music.volume_db = linear_to_db(maxf(music_level, 0.0001))
	if music_path.is_empty() or not _use_local_track(music_path):
		music_path = ""
		_play_music(DEFAULT_MUSIC)
	for cue in ["click", "shake", "heat", "stir", "cash", "sip", "latches","impact0","impact1","impact2","swap","feed","bell"]:
		var cue_path: String = "res://assets/" + cue + ".wav"
		if ResourceLoader.exists(cue_path):
			var player := AudioStreamPlayer.new()
			player.stream = load(cue_path)
			player.max_polyphony = 4 if cue.begins_with("impact") else 2
			add_child(player)
			fx[cue] = player

func _play(cue: String) -> void:
	if fx.has(cue):
		var player: AudioStreamPlayer = fx[cue]
		player.volume_db = linear_to_db(maxf(effects_level, 0.0001)) - (4.0 if cue == "click" else 1.0)
		player.play()

func _play_music(track: AudioStream) -> void:
	if track is AudioStreamWAV:
		track.loop_mode = AudioStreamWAV.LOOP_FORWARD
		track.loop_end = roundi(track.get_length() * track.mix_rate)
	elif track is AudioStreamMP3 or track is AudioStreamOggVorbis:
		track.loop = true
	if is_instance_valid(room): room.gallery.playing=true
	music.stream = track
	music.play()

func _use_local_track(path: String) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var track: AudioStream
	match path.get_extension().to_lower():
		"wav": track = AudioStreamWAV.load_from_file(path)
		"ogg": track = AudioStreamOggVorbis.load_from_file(path)
		"mp3": track = AudioStreamMP3.load_from_file(path)
	if track == null or track.get_length() <= 0.0:
		return false
	music_path = path
	visitor.saved_track=track
	visitor.local_title=path.get_file()
	visitor.track=2
	_play_music(track)
	return true

func _save_audio() -> void:
	var config := ConfigFile.new()
	config.set_value("audio", "music", music_level)
	config.set_value("audio", "effects", effects_level)
	config.set_value("audio", "track", music_path)
	config.save(SOUND_FILE)

func _create_audio_dialog() -> void:
	audio_dialog = AcceptDialog.new()
	audio_dialog.title = "Экран и звук"
	audio_dialog.ok_button_text = "Готово"
	audio_dialog.min_size = Vector2i(610, 480)
	var dialog_theme := Theme.new()
	dialog_theme.default_font = body_font
	dialog_theme.default_font_size = 20
	var settings_bg := _style(Color("#171c14"), EDGE)
	settings_bg.set_content_margin_all(18)
	dialog_theme.set_stylebox("panel", "AcceptDialog", settings_bg)
	var frame := _style(Color("#1b1e16"), EDGE)
	frame.expand_margin_top = 30
	dialog_theme.set_stylebox("embedded_border", "Window", frame)
	dialog_theme.set_stylebox("embedded_unfocused_border", "Window", frame)
	dialog_theme.set_color("title_color", "Window", PAPER)
	dialog_theme.set_color("font_color", "Label", PAPER)
	dialog_theme.set_color("font_color", "Button", PAPER)
	dialog_theme.set_color("font_hover_color", "Button", GOLD)
	dialog_theme.set_stylebox("normal", "Button", _style(Color("#2b3021"), EDGE))
	dialog_theme.set_stylebox("hover", "Button", _style(Color("#393d29"), GOLD))
	dialog_theme.set_stylebox("slider", "HSlider", _style(Color("#252a1c"), EDGE))
	dialog_theme.set_stylebox("grabber_area", "HSlider", _style(Color("#8d623b"), GOLD))
	dialog_theme.set_stylebox("grabber_area_highlight", "HSlider", _style(Color("#a07548"), GOLD))
	audio_dialog.theme = dialog_theme
	add_child(audio_dialog)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 13)
	audio_dialog.add_child(content)
	fullscreen = CheckButton.new()
	fullscreen.text = "На весь экран   ·   F11"
	content.add_child(fullscreen)
	fullscreen.toggled.connect(_apply_display)
	var row := HBoxContainer.new()
	content.add_child(row)
	var caption := Label.new()
	caption.text = "Разрешение окна"
	caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(caption)
	resolution = OptionButton.new()
	resolution.custom_minimum_size.x = 245
	for pixels in WINDOW_SIZES:
		resolution.add_item("%d × %d" % [pixels.x, pixels.y])
	resolution.item_selected.connect(func(index: int):
		window_pixels = WINDOW_SIZES[index]
		_apply_display(false))
	row.add_child(resolution)
	screen_info = Label.new()
	screen_info.add_theme_color_override("font_color", GOLD)
	content.add_child(screen_info)
	content.add_child(HSeparator.new())
	audio_dialog.window_input.connect(func(event: InputEvent):
		if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F11:
			_apply_display(not fullscreen.button_pressed))
	for item in ["Музыка", "Эффекты"]:
		var label := Label.new()
		label.text = item
		content.add_child(label)
		var slider := HSlider.new()
		slider.max_value = 1.0
		slider.step = 0.01
		slider.value = music_level if item == "Музыка" else effects_level
		slider.value_changed.connect(_change_volume.bind(item == "Музыка"))
		if item == "Эффекты":
			slider.drag_ended.connect(func(changed: bool):
				if changed:
					_play("cash")
			)
		content.add_child(slider)
		audio_sliders.append(slider)
	audio_status = Label.new()
	audio_status.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	content.add_child(audio_status)
	var actions := HBoxContainer.new()
	content.add_child(actions)
	var choose := Button.new()
	choose.text = "Выбрать файл…"
	actions.add_child(choose)
	var reset := Button.new()
	reset.text = "Вернуть музыку бара"
	actions.add_child(reset)
	file_dialog = FileDialog.new()
	file_dialog.title = "Фоновая музыка"
	file_dialog.access = FileDialog.ACCESS_FILESYSTEM
	file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	file_dialog.filters = PackedStringArray(["*.wav, *.ogg, *.mp3 ; WAV, OGG, MP3"])
	file_dialog.size = Vector2i(700, 500)
	audio_dialog.add_child(file_dialog)
	choose.pressed.connect(func(): file_dialog.popup_centered())
	reset.pressed.connect(func():
		music_path = ""
		visitor.track=0
		visitor.saved_track=null
		_play_music(DEFAULT_MUSIC)
		_save_audio()
		_update_audio_status()
	)
	file_dialog.file_selected.connect(func(path: String):
		if _use_local_track(path):
			_save_audio()
			_update_audio_status()
		else:
			audio_status.text = "Файл не удалось воспроизвести."
	)

func _change_volume(level: float, is_music: bool) -> void:
	if is_music:
		music_level = level
		music.volume_db = linear_to_db(maxf(level, 0.0001))
	else:
		effects_level = level
		for cue in fx:
			fx[cue].volume_db = linear_to_db(maxf(level, 0.0001)) - (4.0 if cue == "click" else 1.0)
		if screen == "shift":
			_update_wind()
	audio_sliders[0 if is_music else 1].set_value_no_signal(level)
	_save_audio()

func _update_audio_status() -> void:
	audio_status.text = {-1:"Музыка выключена",0:"Ночная смена",1:"Синий час",2:visitor.local_title}[visitor.track]

func _open_audio() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_sync_display()
	_update_audio_status()
	audio_dialog.popup_centered()

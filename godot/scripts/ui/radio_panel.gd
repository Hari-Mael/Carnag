class_name RadioPanel
extends PanelContainer

const RADIO_DIR := "user://radio"
const ALLOWED_EXTENSIONS := ["mp3", "ogg", "wav"]
const AUDIO_EXTENSIONS := ["mp3", "ogg", "wav", "m4a", "flac", "aac", "opus"]

var _settings: GameSettings
var _player: AudioStreamPlayer
var _list: VBoxContainer
var _add_button: Button
var _status: Label
var _browser: PanelContainer
var _browser_path: Label
var _browser_list: VBoxContainer
var _pending_index := -1
var _current := -1
var _shuffle := false
var _repeat := false


func setup(settings: GameSettings) -> void:
	_settings = settings
	custom_minimum_size = Vector2(340.0, 0.0)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	add_child(box)
	var title := Label.new()
	title.text = "RADIO"
	title.add_theme_font_size_override("font_size", 18)
	box.add_child(title)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 4)
	box.add_child(_list)
	var controls := HBoxContainer.new()
	box.add_child(controls)
	_add_control_button(controls, "◀", func() -> void: _step(-1))
	_add_control_button(controls, "⏯", func() -> void: _toggle())
	_add_control_button(controls, "▶", func() -> void: _step(1))
	_add_button = _add_control_button(box, "Ajouter une chanson", func() -> void: _open_dialog(-1))
	_status = Label.new()
	_status.add_theme_font_size_override("font_size", 12)
	box.add_child(_status)
	_player = AudioStreamPlayer.new()
	add_child(_player)
	_player.finished.connect(_on_song_finished)
	_browser = PanelContainer.new()
	_browser.visible = false
	box.add_child(_browser)
	var browser_box := VBoxContainer.new()
	_browser.add_child(browser_box)
	_browser_path = UiKit.label("", 12)
	_browser_path.clip_text = true
	browser_box.add_child(_browser_path)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(320.0, 240.0)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	browser_box.add_child(scroll)
	_browser_list = VBoxContainer.new()
	_browser_list.custom_minimum_size = Vector2(300.0, 0.0)
	scroll.add_child(_browser_list)
	var close := _add_control_button(browser_box, "Fermer", func() -> void: _browser.visible = false)
	close.custom_minimum_size = Vector2(0.0, 36.0)
	refresh()


func set_music_volume(value: float) -> void:
	_player.volume_db = linear_to_db(maxf(0.0001, value))


func refresh() -> void:
	for child in _list.get_children():
		child.queue_free()
	var playlist := _settings.playlist
	for index in range(RadioPlaylist.MAX_SONGS):
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 4)
		_list.add_child(row)
		var label := Label.new()
		label.custom_minimum_size = Vector2(170.0, 0.0)
		label.clip_text = true
		label.text = "%d. %s" % [index + 1, playlist.title_at(index)] if index < playlist.count() else "%d. — vide —" % (index + 1)
		row.add_child(label)
		if index < playlist.count():
			_add_control_button(row, "▶", func() -> void: _play(index))
			_add_control_button(row, "✎", func() -> void: _open_dialog(index))
			_add_control_button(row, "✖", func() -> void: _remove(index))
	_add_button.visible = not playlist.is_full()


func _add_control_button(parent: Control, text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(44.0, 40.0)
	button.pressed.connect(action)
	parent.add_child(button)
	return button


func _open_dialog(index: int) -> void:
	if index < 0 and _settings.playlist.is_full():
		_status.text = "Limite de 10 chansons atteinte : supprime-en une pour ajouter."
		return
	_pending_index = index
	_browser.visible = true
	_browse(_start_directory())


func _start_directory() -> String:
	var music := OS.get_system_dir(OS.SYSTEM_DIR_MUSIC)
	if not music.is_empty() and DirAccess.dir_exists_absolute(music):
		return music
	for candidate in ["/storage/emulated/0/Music", "/storage/emulated/0", OS.get_user_data_dir()]:
		if DirAccess.dir_exists_absolute(candidate):
			return candidate
	return OS.get_user_data_dir()


func _browse(path: String) -> void:
	for child in _browser_list.get_children():
		_browser_list.remove_child(child)
		child.queue_free()
	_browser_path.text = path
	if path != "/" and not path.get_base_dir().is_empty():
		_add_browser_row("⬆  Dossier parent", func() -> void: _browse(path.get_base_dir()))
	var dir := DirAccess.open(path)
	if dir == null:
		_add_browser_row("Dossier inaccessible (autorisation Android requise)", func() -> void: pass)
		return
	var found := false
	for folder in dir.get_directories():
		if folder.begins_with("."):
			continue
		found = true
		_add_browser_row("📁  " + folder, func() -> void: _browse(path.path_join(folder)))
	for file in dir.get_files():
		if AUDIO_EXTENSIONS.has(file.get_extension().to_lower()):
			found = true
			_add_browser_row("🎵  " + file, func() -> void: _choose_file(path.path_join(file)))
	if not found:
		_add_browser_row("Aucun dossier ni fichier audio ici.", func() -> void: pass)


func _add_browser_row(text: String, action: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.custom_minimum_size = Vector2(300.0, 40.0)
	button.add_theme_font_size_override("font_size", 14)
	button.pressed.connect(action)
	_browser_list.add_child(button)


func _choose_file(path: String) -> void:
	_browser.visible = false
	_on_file_selected(path)


func _on_file_selected(path: String) -> void:
	var extension := path.get_extension().to_lower()
	if not ALLOWED_EXTENSIONS.has(extension):
		_status.text = "Format non pris en charge (mp3, ogg ou wav)."
		return
	var stored := _copy_to_storage(path, extension)
	if stored.is_empty():
		_status.text = "Impossible de lire ce fichier."
		return
	var title := path.get_file().get_basename()
	var ok := _settings.playlist.replace(_pending_index, title, stored) if _pending_index >= 0 else _settings.playlist.add(title, stored)
	if not ok:
		_status.text = "Impossible d'ajouter cette chanson."
		return
	_settings.save_file()
	_status.text = "« %s » ajoutée." % title
	refresh()


func _copy_to_storage(source: String, extension: String) -> String:
	var input := FileAccess.open(source, FileAccess.READ)
	if input == null:
		return ""
	DirAccess.make_dir_recursive_absolute(RADIO_DIR)
	var target := "%s/song_%d.%s" % [RADIO_DIR, Time.get_ticks_usec(), extension]
	var output := FileAccess.open(target, FileAccess.WRITE)
	if output == null:
		return ""
	output.store_buffer(input.get_buffer(input.get_length()))
	return target


func _load_stream(path: String) -> AudioStream:
	match path.get_extension().to_lower():
		"mp3":
			return AudioStreamMP3.load_from_file(path)
		"ogg":
			return AudioStreamOggVorbis.load_from_file(path)
		"wav":
			return AudioStreamWAV.load_from_file(path)
	return null


func _play(index: int) -> void:
	var stream := _load_stream(_settings.playlist.path_at(index))
	if stream == null:
		_status.text = "Fichier introuvable : supprime cette chanson et ajoute-la à nouveau."
		return
	_current = index
	_player.stream = stream
	_player.play()
	_status.text = "▶ %s" % _settings.playlist.title_at(index)


func _toggle() -> void:
	if _player.stream == null:
		if _settings.playlist.count() > 0:
			_play(0)
		return
	_player.stream_paused = not _player.stream_paused


func _step(direction: int) -> void:
	var count := _settings.playlist.count()
	if count == 0:
		return
	var next := (maxi(_current, 0) + direction + count) % count
	_play(next)


func _remove(index: int) -> void:
	if index == _current:
		_player.stop()
		_current = -1
	if _settings.playlist.remove(index):
		_settings.save_file()
		_status.text = "Chanson supprimée."
		refresh()


func toggle_playback() -> void:
	_toggle()


func next_song() -> void:
	_step(1)


func previous_song() -> void:
	_step(-1)


func set_shuffle(enabled: bool) -> void:
	_shuffle = enabled


func set_repeat(enabled: bool) -> void:
	_repeat = enabled


func is_shuffle() -> bool:
	return _shuffle


func is_repeat() -> bool:
	return _repeat


func is_playing() -> bool:
	return _player.playing and not _player.stream_paused


func current_title() -> String:
	return _settings.playlist.title_at(_current) if _current >= 0 else "Aucune chanson"


func set_volume(value: float) -> void:
	_settings.set_music_volume(value)
	_settings.save_file()
	set_music_volume(_settings.music_volume)


func _on_song_finished() -> void:
	if _settings.playlist.count() == 0:
		return
	if _repeat and _current >= 0:
		_play(_current)
	elif _shuffle and _settings.playlist.count() > 1:
		_play(randi() % _settings.playlist.count())
	else:
		_step(1)

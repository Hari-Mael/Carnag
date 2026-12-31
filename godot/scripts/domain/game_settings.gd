class_name GameSettings
extends RefCounted

const PATH := "user://settings.cfg"
const MODE_BUTTONS := "buttons"
const MODE_WHEEL := "wheel"

var driving_mode: String = MODE_BUTTONS
var sfx_volume: float = 0.8
var music_volume: float = 0.6
var playlist: RadioPlaylist = RadioPlaylist.new()


static func clamp_volume(value: float) -> float:
	return clampf(value, 0.0, 1.0)


func set_driving_mode(mode: String) -> bool:
	if mode != MODE_BUTTONS and mode != MODE_WHEEL:
		return false
	driving_mode = mode
	return true


func set_sfx_volume(value: float) -> void:
	sfx_volume = clamp_volume(value)


func set_music_volume(value: float) -> void:
	music_volume = clamp_volume(value)


func load_file(path: String = PATH) -> void:
	var config := ConfigFile.new()
	if config.load(path) != OK:
		return
	set_driving_mode(String(config.get_value("driving", "mode", MODE_BUTTONS)))
	set_sfx_volume(float(config.get_value("audio", "sfx", 0.8)))
	set_music_volume(float(config.get_value("audio", "music", 0.6)))
	var titles: Array = config.get_value("radio", "titles", [])
	var paths: Array = config.get_value("radio", "paths", [])
	var entries: Array = []
	for index in range(mini(titles.size(), paths.size())):
		entries.append({"title": String(titles[index]), "path": String(paths[index])})
	playlist.load_from(entries)


func save_file(path: String = PATH) -> int:
	var config := ConfigFile.new()
	config.set_value("driving", "mode", driving_mode)
	config.set_value("audio", "sfx", sfx_volume)
	config.set_value("audio", "music", music_volume)
	var titles: Array = []
	var paths: Array = []
	for song in playlist.songs():
		titles.append(String(song["title"]))
		paths.append(String(song["path"]))
	config.set_value("radio", "titles", titles)
	config.set_value("radio", "paths", paths)
	return config.save(path)

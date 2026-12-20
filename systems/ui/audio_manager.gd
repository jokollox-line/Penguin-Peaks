class_name AudioManager extends Node

var music_player: AudioStreamPlayer2D
var sfx_player: AudioStreamPlayer2D
var ambience_player: AudioStreamPlayer2D
var ui_player: AudioStreamPlayer2D

# Audio bus names (must match project.godot [audio] buses)
const BUS_MUSIC: String = "Music"
const BUS_SFX: String = "SFX"
const BUS_AMBIENCE: String = "Ambience"
const BUS_UI: String = "UI"

# Default volume levels (0.0 to 1.0)
var music_volume: float = 0.7
var sfx_volume: float = 0.8
var ambience_volume: float = 0.5
var ui_volume: float = 0.6

var current_music_track: String = ""
var current_ambience: String = ""

signal music_volume_changed(volume: float)
signal sfx_volume_changed(volume: float)
signal ambience_volume_changed(volume: float)
signal ui_volume_changed(volume: float)

func _ready() -> void:
	# Create audio player nodes (needed when autoloaded as bare script)
	music_player = AudioStreamPlayer2D.new()
	music_player.name = "MusicPlayer"
	add_child(music_player)
	sfx_player = AudioStreamPlayer2D.new()
	sfx_player.name = "SFXPlayer"
	add_child(sfx_player)
	ambience_player = AudioStreamPlayer2D.new()
	ambience_player.name = "AmbiencePlayer"
	add_child(ambience_player)
	ui_player = AudioStreamPlayer2D.new()
	ui_player.name = "UIPlayer"
	add_child(ui_player)

	# Initialize bus volumes from saved settings or defaults
	_set_bus_volume(BUS_MUSIC, music_volume)
	_set_bus_volume(BUS_SFX, sfx_volume)
	_set_bus_volume(BUS_AMBIENCE, ambience_volume)
	_set_bus_volume(BUS_UI, ui_volume)

	# Start ambient alpine soundscape
	play_ambience("alpine_wind")

func _set_bus_volume(bus_name: String, volume: float) -> void:
	var bus_index: int = AudioServer.get_bus_index(bus_name)
	if bus_index >= 0:
		AudioServer.set_bus_volume_db(bus_index, _linear_to_db(volume))

func _linear_to_db(linear: float) -> float:
	if linear <= 0.0:
		return -80.0
	return 20.0 * log(linear) / log(10.0)

func set_music_volume(volume: float) -> void:
	music_volume = clamp(volume, 0.0, 1.0)
	_set_bus_volume(BUS_MUSIC, music_volume)
	music_volume_changed.emit(music_volume)

func set_sfx_volume(volume: float) -> void:
	sfx_volume = clamp(volume, 0.0, 1.0)
	_set_bus_volume(BUS_SFX, sfx_volume)
	sfx_volume_changed.emit(sfx_volume)

func set_ambience_volume(volume: float) -> void:
	ambience_volume = clamp(volume, 0.0, 1.0)
	_set_bus_volume(BUS_AMBIENCE, ambience_volume)
	ambience_volume_changed.emit(ambience_volume)

func set_ui_volume(volume: float) -> void:
	ui_volume = clamp(volume, 0.0, 1.0)
	_set_bus_volume(BUS_UI, ui_volume)
	ui_volume_changed.emit(ui_volume)

func get_music_volume() -> float:
	return music_volume

func get_sfx_volume() -> float:
	return sfx_volume

func get_ambience_volume() -> float:
	return ambience_volume

func get_ui_volume() -> float:
	return ui_volume

# --- Music ---

func play_music(track_id: String, loop: bool = true) -> void:
	if current_music_track == track_id and music_player.playing:
		return
	current_music_track = track_id
	var stream: AudioStream = _load_placeholder_stream("music_" + track_id)
	if stream == null:
		return
	music_player.stream = stream
	music_player.bus = BUS_MUSIC
	music_player.loop = loop
	music_player.play()

func stop_music() -> void:
	music_player.stop()
	current_music_track = ""

# --- SFX ---

func play_sfx(sfx_id: String) -> void:
	var stream: AudioStream = _load_placeholder_stream("sfx_" + sfx_id)
	if stream == null:
		return
	sfx_player.stream = stream
	sfx_player.bus = BUS_SFX
	sfx_player.loop = false
	sfx_player.play()

# --- Ambience ---

func play_ambience(ambience_id: String, loop: bool = true) -> void:
	if current_ambience == ambience_id and ambience_player.playing:
		return
	current_ambience = ambience_id
	var stream: AudioStream = _load_placeholder_stream("ambience_" + ambience_id)
	if stream == null:
		return
	ambience_player.stream = stream
	ambience_player.bus = BUS_AMBIENCE
	ambience_player.loop = loop
	ambience_player.play()

func stop_ambience() -> void:
	ambience_player.stop()
	current_ambience = ""

# --- UI ---

func play_ui(ui_id: String) -> void:
	var stream: AudioStream = _load_placeholder_stream("ui_" + ui_id)
	if stream == null:
		return
	ui_player.stream = stream
	ui_player.bus = BUS_UI
	ui_player.loop = false
	ui_player.play()

# --- Internal ---

func _load_placeholder_stream(id: String) -> AudioStream:
	# Generate a procedural placeholder tone so audio integration is functional
	# without requiring external audio asset files. Production should replace
	# these with actual licensed/original audio assets.
	var generator: AudioStreamGenerator = AudioStreamGenerator.new()
	generator.mix_rate = 48000

	var playback = generator.get_playback()

	# Generate a short tone based on the id hash
	var seed: int = id.hash()
	var tone_freq: float = 220.0 + (seed % 440)
	var duration: float = 0.5
	var sample_rate: float = 48000.0
	var total_samples: int = int(duration * sample_rate)
	var phase: float = 0.0
	var phase_increment: float = tone_freq / sample_rate

	# Build a stereo buffer (PackedFloat32Array for Godot 4)
	var buffer: PackedFloat32Array = []
	for i in range(total_samples):
		var sample: float = sin(phase * 2.0 * PI) * 0.1
		# Envelope: fade in/out to avoid clicks
		var env: float = 1.0
		if i < 100:
			env = i / 100.0
		if i > total_samples - 100:
			env = (total_samples - i) / 100.0
		sample *= env
		buffer.append(sample)
		buffer.append(sample)  # stereo left/right
		phase += phase_increment

	playback.push_buffer(buffer)
	return generator

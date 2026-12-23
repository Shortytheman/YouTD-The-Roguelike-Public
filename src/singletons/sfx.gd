extends Node


# Functions for playing sound effects. All sounds go through
# their own audio bus, which has the volume from the settings.


signal played(sfx_path: String)

const BUS_NAME: StringName = &"Sounds"
# How far away from the middle of the screen a sound in the
# world can still be heard
const MAX_DISTANCE: float = 3000
const PANNING: float = 0.5
# Sounds in the world above this number at once are skipped
const MAX_2D_PLAYERS: int = 24


var _loaded_sfx_map: Dictionary = {}
var _2d_sfx_player_list: Array = []
var _sfx_player_list: Array = []
var _last_played_map: Dictionary = {}
var _last_ui_frame: int = -1


#########################
###     Built-in      ###
#########################

func _ready():
#	NOTE: the game menu pauses the game but still has sounds
	process_mode = Node.PROCESS_MODE_ALWAYS

	AudioServer.add_bus()
	var bus: int = AudioServer.bus_count - 1
	AudioServer.set_bus_name(bus, BUS_NAME)
	AudioServer.set_bus_send(bus, &"Master")

	Settings.changed.connect(_update_volume)
#	NOTE: Settings is loaded after this node
	_update_volume.call_deferred()


#########################
###       Public      ###
#########################

# True if a sound of the interface was already played in this
# frame, see ButtonSounds
func ui_sound_played_this_frame() -> bool:
	return _last_ui_frame == Engine.get_process_frames()


func play_sfx_for_team(team: Team, sfx_path: String, volume_db: float = 0.0, pitch_scale: float = 1.0):
	var player_list: Array[Player] = team.get_players()

	for player in player_list:
		SFX.play_sfx_for_player(player, sfx_path, volume_db, pitch_scale)


func play_sfx_for_player(player: Player, sfx_path: String, volume_db: float = 0.0, pitch_scale: float = 1.0):
	var player_is_local_player: bool = player == PlayerManager.get_local_player()

	if player_is_local_player:
		SFX.play_sfx(sfx_path, volume_db, pitch_scale)


func play_sfx_random_pitch(sfx_path: String, volume_db: float = 0.0, pitch_scale_min: float = 0.95, pitch_scale_max: float = 1.05):
	var random_pitch: float = Globals.local_rng.randf_range(pitch_scale_min, pitch_scale_max)
	
	SFX.play_sfx(sfx_path, volume_db, random_pitch)


# NOTE: this f-n is non-positional. Current viewport
# position doesn't affect the sfx.
func play_sfx(sfx_path: String, volume_db: float = 0.0, pitch_scale: float = 1.0):
	if !_can_play(sfx_path):
		return

	var sfx_player: AudioStreamPlayer = _get_sfx_player()
	sfx_player.pitch_scale = pitch_scale
	sfx_player.volume_db = volume_db
	sfx_player.set_stream(_get_sfx(sfx_path))
	sfx_player.play()
	_last_ui_frame = Engine.get_process_frames()
	_on_played(sfx_path)


func sfx_at_unit_random_pitch(sfx_path: String, unit: Unit, pitch_scale_min: float = 0.92, pitch_scale_max: float = 1.08):
#	NOTE: late in a run this is called thousands of times a second
	if !_can_play(sfx_path):
		return

	var random_pitch: float = Globals.local_rng.randf_range(pitch_scale_min, pitch_scale_max)

	SFX.sfx_at_unit(sfx_path, unit, 0.0, random_pitch)


func sfx_at_pos(sfx_path: String, sfx_position: Vector2, volume_db: float = 0.0, pitch_scale: float = 1.0):
	if !_can_play(sfx_path):
		return

	var sfx_player: AudioStreamPlayer2D = _get_2d_sfx_player()
	if sfx_player == null:
		return

	sfx_player.pitch_scale = pitch_scale
	sfx_player.volume_db = volume_db
	sfx_player.set_stream(_get_sfx(sfx_path))
	sfx_player.global_position = sfx_position
	sfx_player.play()
	_on_played(sfx_path)


# NOTE: this f-n is *not* the same thing as SFXAtUnit() in
# JASS.
# This function plays a sound effect.
# SFXAtUnit() from JASS creates a "simple effect" (SFX),
# where "effect" is visual, not sound.
func sfx_at_unit(sfx_path: String, unit: Unit, volume_db: float = 0.0, pitch_scale: float = 1.0):
	if unit == null:
		push_error("null unit passed to SFX.sfx_at_unit()")
		
		return

	var sfx_position: Vector2 = unit.get_visual_position()
	sfx_at_pos(sfx_path, sfx_position, volume_db, pitch_scale)


#########################
###      Private      ###
#########################

func _update_volume():
	var volume: float = Settings.get_setting(Settings.SFX_VOLUME) as float
	var bus: int = AudioServer.get_bus_index(BUS_NAME)
	AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(volume, 0.001)))
#	NOTE: tests are silent, they run while somebody works
	AudioServer.set_bus_mute(bus, volume <= 0 || Globals.is_test_run())


func _can_play(sfx_path: String) -> bool:
	if !Settings.get_bool_setting(Settings.ENABLE_SFX):
		return false

	var sfx_stream: AudioStream = _get_sfx(sfx_path)
	if sfx_stream == null || sfx_stream.get_length() == 0:
		return false

	if !_last_played_map.has(sfx_path):
		return true

	var repeat_ms: int = SfxPaths.REPEAT_MS_MAP.get(sfx_path, SfxPaths.DEFAULT_REPEAT_MS)

	return Time.get_ticks_msec() - _last_played_map[sfx_path] >= repeat_ms


func _on_played(sfx_path: String):
	_last_played_map[sfx_path] = Time.get_ticks_msec()
	played.emit(sfx_path)


func _get_sfx(sfx_path: String) -> AudioStream:
	if _loaded_sfx_map.has(sfx_path):
		return _loaded_sfx_map[sfx_path]

	if !sfx_path.ends_with(".mp3") && !sfx_path.ends_with(".wav") && !sfx_path.ends_with(".ogg"):
		push_error("Sfx must be mp3, wav or ogg:", sfx_path)

		return AudioStreamMP3.new()

	var file_exists: bool = ResourceLoader.exists(sfx_path)

#	NOTE: the game has no sounds for now, our own come later
#	under the paths in SfxPaths. Missing ones play nothing.
	if !file_exists:
		_loaded_sfx_map[sfx_path] = AudioStreamMP3.new()

		return _loaded_sfx_map[sfx_path]

	var stream: AudioStream = load(sfx_path)

#	NOTE: turn off looping in case it was turned on in sfx's
#	.import file.
	if stream is AudioStreamMP3:
		var stream_mp3: AudioStreamMP3 = stream as AudioStreamMP3
		stream_mp3.loop = false
	elif stream is AudioStreamOggVorbis:
		var stream_ogg: AudioStreamOggVorbis = stream as AudioStreamOggVorbis
		stream_ogg.loop = false

	_loaded_sfx_map[sfx_path] = stream

	return stream


# This function either returns a newly created
# AudioStreamPlayer or reuses a previously created one.
func _get_sfx_player() -> AudioStreamPlayer:
	var idle_player: AudioStreamPlayer = null

	for sfx_player in _sfx_player_list:
		if !sfx_player.playing:
			idle_player = sfx_player

			break

	if idle_player != null:
		return idle_player

	var new_player: AudioStreamPlayer = AudioStreamPlayer.new()
	new_player.bus = BUS_NAME
	_sfx_player_list.append(new_player)
	add_child(new_player)

	return new_player


# Same as _get_sfx_player() but for AudioStreamPlayer2D. Null if
# too many are playing.
func _get_2d_sfx_player() -> AudioStreamPlayer2D:
	var idle_player: AudioStreamPlayer2D = null

	for sfx_player in _2d_sfx_player_list:
		if !sfx_player.playing:
			idle_player = sfx_player

			break

	if idle_player != null:
		return idle_player

	if _2d_sfx_player_list.size() >= MAX_2D_PLAYERS:
		return null

	var new_player: AudioStreamPlayer2D = AudioStreamPlayer2D.new()
	new_player.bus = BUS_NAME
	new_player.max_distance = MAX_DISTANCE
	new_player.panning_strength = PANNING
	_2d_sfx_player_list.append(new_player)
	add_child(new_player)

	return new_player

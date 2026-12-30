extends Node

const SETTINGS_PATH : String = "user://audio.cfg"
const BUSES : Array [StringName] = [&"Master",&"Music",&"SFX",&"UI"]

#region volumes

var _volumes : Dictionary[StringName, float] = {}

#endregion

#region music vars
var _music_player_a : AudioStreamPlayer = null
var _music_player_b : AudioStreamPlayer = null
var _active_music_player : AudioStreamPlayer = null
var _current_track : AudioStream = null
var _music_tween : Tween = null

var _duck : float = 1.0
var _held_duck : float = 1.0
var _duck_tween : Tween = null
#endregion

#region SFX vars
const SFX_POOL_SIZE : int = 16
const MIN_REPEAT_MSEC : int = 45

var _sfx_pool : Array [AudioStreamPlayer] = []
var _next_sfx : int = 0
var _last_played : Dictionary[AudioStream, int] = {}
#endregion

func _ready () -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_music_player_a = _make_player(&"Music")
	_music_player_b = _make_player(&"Music")
	_active_music_player = _music_player_a
	
	for i: int in SFX_POOL_SIZE:
		_sfx_pool.append(_make_player(&"SFX"))

	load_volumes()
	
func _make_player (bus : StringName) -> AudioStreamPlayer:
	var player : AudioStreamPlayer = AudioStreamPlayer.new()
	player.bus = bus
	add_child(player)
	return player

#region Volumes
func _apply_volume ( bus : StringName ) -> void:
	var value : float = _volumes[bus]
	if bus == &"Music":
		value *= _duck
	AudioServer.set_bus_volume_linear(AudioServer.get_bus_index(bus), value)

func load_volumes() -> void:
	var config : ConfigFile = ConfigFile.new()
	config.load(SETTINGS_PATH)
	for bus : StringName in BUSES:
		var layout_volume : float = AudioServer.get_bus_volume_linear(AudioServer.get_bus_index(bus))
		var saved_volume : float = config.get_value("volume", bus, layout_volume)
		set_volume(bus, saved_volume)

func save_volumes () -> void:
	var config : ConfigFile = ConfigFile.new()
	for bus : StringName in BUSES:
		config.set_value("volume", bus, _volumes[bus])
	config.save(SETTINGS_PATH)

func set_volume (bus: StringName, value : float ) -> void:
	_volumes[bus] = clampf(value, 0.0,1.0)
	_apply_volume(bus)

#endregion

#region Music
func play_music (stream : AudioStream, fade_time : float = 1.0) -> void:
	if stream == _current_track and _active_music_player.playing:
		return
	_current_track = stream
	
	var old_player : AudioStreamPlayer = _active_music_player
	var new_player : AudioStreamPlayer = _music_player_b if old_player == _music_player_a else _music_player_a
	_active_music_player = new_player
	
	new_player.stream = stream
	new_player.volume_linear = 0.0
	new_player.play()
	
	if _music_tween:
		_music_tween.kill()
	_music_tween = create_tween().set_parallel()
	_music_tween.tween_property(new_player, "volume_linear", 1.0, fade_time)
	_music_tween.tween_property(old_player, "volume_linear", 0.0, fade_time)
	_music_tween.chain().tween_callback(old_player.stop)
	
func stop_music (fade_time : float = 1.0) -> void:
	_current_track = null
	if _music_tween:
		_music_tween.kill()
	_music_tween = create_tween().set_parallel()
	for player : AudioStreamPlayer in [_music_player_a,_music_player_b]:
		_music_tween.tween_property(player,"volume_linear", 0.0, fade_time)
		_music_tween.tween_callback(player.stop).set_delay(fade_time)

func _set_duck(value : float) -> void:
	_duck = value
	_apply_volume(&"Music")

func set_music_ducked ( ducked : bool, amount : float = 0.25, fade_time : float = 0.25) -> void:
	_held_duck = amount if ducked else 1.0
	if _duck_tween:
		_duck_tween.kill()
	_duck_tween = create_tween()
	_duck_tween.tween_method(_set_duck, _duck, _held_duck, fade_time)

func duck_music (amount : float = 0.3, hold_time : float = 0.5) -> void:
	var target : float = minf(amount, _held_duck)
	if _duck_tween:
		_duck_tween.kill()
	_duck_tween = create_tween()
	_duck_tween.tween_method(_set_duck, _duck, target, 0.05)
	_duck_tween.tween_interval(hold_time)
	_duck_tween.tween_method(_set_duck, target, _held_duck, 0.4)

#endregion Music

#region SFX
func play_sfx(stream : AudioStream, pitch_variance : float = 0.08, volume : float = 1.0, bus : StringName = &"SFX") -> void:
	if stream == null:
		return
	
	var now : int = Time.get_ticks_msec()
	var last_time : int = _last_played.get(stream, -MIN_REPEAT_MSEC)
	if now - last_time < MIN_REPEAT_MSEC:
		return
	_last_played[stream] = now
	
	var player : AudioStreamPlayer = _get_sfx_player()
	player.stream = stream
	player.bus = bus
	player.volume_linear = volume
	player.pitch_scale = 1.0 + randf_range(-pitch_variance, pitch_variance)
	player.play()
	
func _get_sfx_player () -> AudioStreamPlayer:
	for player : AudioStreamPlayer in _sfx_pool:
		if !player.playing:
			return player
			
	var reused_player : AudioStreamPlayer = _sfx_pool[_next_sfx]
	_next_sfx = (_next_sfx + 1) % SFX_POOL_SIZE
	return reused_player
#endregion SFX

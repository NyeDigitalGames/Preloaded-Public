extends Control

const DUNGEON_FODDER_FOLKOR_MIX = preload("uid://dovry1er0svl5")
const EYE_OF_THE_DUNGEON_135_BPM = preload("uid://becgm0dm0j1j8")
const UNIVERSFIELD_DRAMATIC_DEATH_COLLAPSE_352720 = preload("uid://6p0gxlerbaa0")
const SOUNDREALITY_EXPLOSION_FX_343683 = preload("uid://b7w72fv268gvc")

#
@onready var death: Button = $VBoxContainer/Death
@onready var music: Button = $VBoxContainer/Music
@onready var music_2: Button = $VBoxContainer/Music2
@onready var duck: Button = $VBoxContainer/Duck
@onready var death_2: Button = $VBoxContainer/Death2
@onready var explode: Button = $VBoxContainer/Explode
#
func _ready() -> void:
	music.pressed.connect(swap_music)
	music_2.pressed.connect(stop_music)
	duck.pressed.connect (duck_music_toggle)
	death.pressed.connect (kill_enemies)
	death_2.pressed.connect (kill_enemies_am)
	explode.pressed.connect (explosion)
#
func stop_music () -> void:
	AudioManager.stop_music()
	
func swap_music() -> void:
	if !AudioManager._active_music_player.playing:
		AudioManager.play_music(DUNGEON_FODDER_FOLKOR_MIX)
	else:
		AudioManager.play_music(EYE_OF_THE_DUNGEON_135_BPM)
#
func kill_enemies() -> void:
	for i in 20:
		$AudioStreamPlayer.play()
		await get_tree().physics_frame

func kill_enemies_am() -> void:
	for i in 20:
		AudioManager.play_sfx(UNIVERSFIELD_DRAMATIC_DEATH_COLLAPSE_352720)
		await get_tree().physics_frame
#
#
func duck_music_toggle() -> void:
	if AudioManager._held_duck < 1.0:
		AudioManager.set_music_ducked(false)
	else:
		AudioManager.set_music_ducked(true)
#
func explosion () -> void:
	AudioManager.duck_music()
	AudioManager.play_sfx(SOUNDREALITY_EXPLOSION_FX_343683)

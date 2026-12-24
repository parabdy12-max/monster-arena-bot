extends Node
class_name AudioDirector

const SAMPLE_RATE := 22050
var music_player: AudioStreamPlayer
var sfx_players: Array[AudioStreamPlayer] = []
var sfx_cursor := 0
var music_enabled := true
var sfx_enabled := true
var music_volume := -15.0
var sfx_volume := -8.0
var beat_phase := 0.0

func _ready() -> void:
	music_player = AudioStreamPlayer.new()
	music_player.name = "Procedural_Ambience"
	music_player.volume_db = music_volume
	add_child(music_player)
	for i in range(6):
		var player := AudioStreamPlayer.new()
		player.name = "SFX_%d" % i
		player.volume_db = sfx_volume
		add_child(player)
		sfx_players.append(player)
	_set_music()

func _set_music() -> void:
	music_player.stream = _make_ambient_loop()
	if music_enabled:
		music_player.play()

func _make_ambient_loop() -> AudioStreamWAV:
	var seconds := 7.0
	var frames := int(SAMPLE_RATE * seconds)
	var data := PackedByteArray()
	data.resize(frames * 2)
	for i in range(frames):
		var t := float(i) / float(SAMPLE_RATE)
		var slow := sin(TAU * 0.071 * t)
		var drone := sin(TAU * 55.0 * t) * 0.16
		var fifth := sin(TAU * 82.4 * t + slow * 0.4) * 0.08
		var shimmer := sin(TAU * (220.0 + 13.0 * slow) * t) * 0.025
		var sub := sin(TAU * 27.5 * t) * 0.12
		var pulse := 0.72 + 0.28 * sin(TAU * 0.5 * t)
		var sample := clampf((drone + fifth + shimmer + sub) * pulse, -0.75, 0.75)
		data.encode_s16(i * 2, int(sample * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = frames
	wav.data = data
	return wav

func play_tone(frequency: float, duration: float = 0.12, amplitude: float = 0.18, sweep: float = 0.0, wave: int = 0) -> void:
	if not sfx_enabled or sfx_players.is_empty():
		return
	var frames := maxi(256, int(SAMPLE_RATE * duration))
	var data := PackedByteArray()
	data.resize(frames * 2)
	for i in range(frames):
		var t := float(i) / float(SAMPLE_RATE)
		var progress := float(i) / float(frames)
		var f := maxf(25.0, frequency + sweep * progress)
		var envelope := pow(maxf(0.0, 1.0 - progress), 1.65)
		var phase := TAU * f * t
		var sample := sin(phase)
		if wave == 1:
			sample = signf(sin(phase)) * 0.45 + sin(phase * 2.0) * 0.55
		elif wave == 2:
			sample = sin(phase) * sin(phase * 0.43)
		sample *= envelope * amplitude
		data.encode_s16(i * 2, int(clampf(sample, -0.95, 0.95) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = data
	var player := sfx_players[sfx_cursor]
	sfx_cursor = (sfx_cursor + 1) % sfx_players.size()
	player.stream = wav
	player.volume_db = sfx_volume
	player.play()

func play_shot() -> void:
	play_tone(570.0, 0.105, 0.16, 640.0, 1)

func play_hit() -> void:
	play_tone(160.0, 0.18, 0.21, -90.0, 2)

func play_dash() -> void:
	play_tone(260.0, 0.24, 0.24, 860.0, 2)

func play_pickup() -> void:
	play_tone(780.0, 0.2, 0.18, 460.0, 0)

func play_power(color_index: int) -> void:
	var base: float = [110.0, 75.0, 145.0, 320.0, 220.0, 180.0][clampi(color_index, 0, 5)]
	play_tone(base, 0.65, 0.28, base * 2.4, 2)

func play_boss() -> void:
	play_tone(42.0, 1.0, 0.35, -25.0, 1)
	play_tone(84.0, 0.8, 0.18, -38.0, 2)

func play_wave_clear() -> void:
	play_tone(620.0, 0.35, 0.2, 540.0, 0)

func toggle_music() -> void:
	music_enabled = not music_enabled
	if music_enabled:
		if music_player.stream == null:
			_set_music()
		elif not music_player.playing:
			music_player.play()
	else:
		music_player.stop()

func apply_saved_settings(music_value: bool, sfx_value: bool) -> void:
	music_enabled = music_value
	sfx_enabled = sfx_value
	if music_player and not music_enabled:
		music_player.stop()

func set_paused(paused: bool) -> void:
	if music_player:
		music_player.stream_paused = paused
	for player in sfx_players:
		player.stream_paused = paused

func toggle_sfx() -> void:
	sfx_enabled = not sfx_enabled

func set_music_volume(value: float) -> void:
	music_volume = linear_to_db(clampf(value, 0.0, 1.0))
	music_player.volume_db = music_volume

func set_sfx_volume(value: float) -> void:
	sfx_volume = linear_to_db(clampf(value, 0.0, 1.0))
	for player in sfx_players:
		player.volume_db = sfx_volume

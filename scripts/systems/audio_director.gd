extends Node

const SAMPLE_RATE := 22050.0
var _player: AudioStreamPlayer
var _playback: AudioStreamGeneratorPlayback
var _music_clock := 0.0
var _muted := false
var _sfx_phase := 0.0
var _sfx_time := 0.0
var _sfx_duration := 0.0
var _sfx_frequency := 440.0
var _sfx_sweep := 0.0
var _sfx_volume := 0.0

func _ready() -> void:
	var generator := AudioStreamGenerator.new()
	generator.mix_rate = SAMPLE_RATE
	generator.buffer_length = 0.35
	_player = AudioStreamPlayer.new()
	_player.stream = generator
	_player.volume_db = -9.0
	add_child(_player)
	_player.play()
	_playback = _player.get_stream_playback() as AudioStreamGeneratorPlayback

func set_muted(value: bool) -> void:
	_muted = value
	_player.volume_db = -80.0 if _muted else -9.0

func is_muted() -> bool:
	return _muted

func play_sfx(kind: String) -> void:
	if _muted:
		return
	match kind:
		"fire":
			_sfx_frequency = 760.0
			_sfx_sweep = -360.0
			_sfx_duration = 0.075
			_sfx_volume = 0.13
		"hit":
			_sfx_frequency = 240.0
			_sfx_sweep = -95.0
			_sfx_duration = 0.10
			_sfx_volume = 0.12
		"death":
			_sfx_frequency = 180.0
			_sfx_sweep = -125.0
			_sfx_duration = 0.24
			_sfx_volume = 0.17
		"boss":
			_sfx_frequency = 110.0
			_sfx_sweep = 260.0
			_sfx_duration = 0.48
			_sfx_volume = 0.20
		"warning":
			_sfx_frequency = 520.0
			_sfx_sweep = 180.0
			_sfx_duration = 0.22
			_sfx_volume = 0.14
		"impact":
			_sfx_frequency = 92.0
			_sfx_sweep = -40.0
			_sfx_duration = 0.34
			_sfx_volume = 0.22
		"wave":
			_sfx_frequency = 330.0
			_sfx_sweep = 420.0
			_sfx_duration = 0.30
			_sfx_volume = 0.14
		_:
			return
	_sfx_phase = 0.0
	_sfx_time = _sfx_duration

func _process(_delta: float) -> void:
	if _playback == null:
		return
	var available := _playback.get_frames_available()
	if available <= 0:
		return
	var frames := PackedVector2Array()
	frames.resize(available)
	var notes := [110.0, 130.81, 164.81, 146.83, 196.0, 164.81]
	for i in range(available):
		var t := _music_clock
		var beat := fposmod(t, 2.4)
		var note_index := int(floor(beat / 0.4)) % notes.size()
		var note := float(notes[note_index])
		var pad := sin(t * TAU * note) * 0.018
		pad += sin(t * TAU * note * 1.5) * 0.006
		pad += sin(t * TAU * 55.0) * 0.012
		var pulse := exp(-fposmod(t, 0.6) * 12.0)
		pad += sin(t * TAU * 82.41) * pulse * 0.009
		var sample := pad
		if _sfx_time > 0.0:
			var elapsed := _sfx_duration - _sfx_time
			var envelope := clampf(_sfx_time / maxf(0.001, _sfx_duration * 0.22), 0.0, 1.0)
			var frequency := maxf(35.0, _sfx_frequency + _sfx_sweep * elapsed)
			sample += sin(_sfx_phase) * _sfx_volume * envelope
			_sfx_phase += TAU * frequency / SAMPLE_RATE
			_sfx_time = maxf(0.0, _sfx_time - 1.0 / SAMPLE_RATE)
		frames[i] = Vector2(sample, sample)
		_music_clock += 1.0 / SAMPLE_RATE
	_playback.push_buffer(frames)

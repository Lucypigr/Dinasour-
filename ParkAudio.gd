extends Node
## Original synthesized ambient loop: wind, distant chirps and a water-like rustle.
var player:=AudioStreamPlayer.new()
var enabled:=false
func _ready():
	add_child(player)
	player.volume_db=-19
func generate() -> AudioStreamWAV:
	var rate:=22050
	var frames:=rate*8
	var data:=PackedByteArray()
	data.resize(frames*2)
	var rng:=RandomNumberGenerator.new()
	rng.seed=42390
	var wind:=0.0
	for i in frames:
		var t:=float(i)/rate
		wind=lerpf(wind,rng.randf_range(-1,1),.035)
		var v:=wind*.28+sin(t*TAU*.5)*.014
		for start in [1.1,1.55,4.8,5.2,6.6]:
			var local:=t-float(start)
			if local>0 and local<.19:
				var envelope:=sin(local/.19*PI)
				v+=sin(TAU*(1700*local+900*local*local))*envelope*.105
		var fade:=minf(1,minf(t*8,(8-t)*8))
		data.encode_s16(i*2,roundi(clampf(v*fade,-1,1)*32767))
	var stream:=AudioStreamWAV.new()
	stream.format=AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate=rate
	stream.stereo=false
	stream.data=data
	stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
	stream.loop_end=frames
	return stream
func toggle() -> bool:
	enabled=not enabled
	if enabled:
		if player.stream==null: player.stream=generate()
		player.play()
	else: player.stop()
	return enabled

var event_player:=AudioStreamPlayer.new()
func notify_event():
	if not enabled:return
	if event_player.get_parent()==null:
		add_child(event_player)
		event_player.volume_db=-22
		var data:=PackedByteArray();data.resize(22050)
		for i in 11025:
			var t:=i/22050.0
			var note:float=523.25 if t<.22 else 659.25
			var envelope:float=sin(PI*fmod(t,.25)/.25)
			data.encode_s16(i*2,roundi(sin(TAU*note*t)*envelope*4800))
		var stream:=AudioStreamWAV.new();stream.format=AudioStreamWAV.FORMAT_16_BITS;stream.mix_rate=22050;stream.data=data
		event_player.stream=stream
	event_player.play()
func _exit_tree():
	if event_player.get_parent()==null:event_player.free()

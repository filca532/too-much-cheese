extends Node

const D = preload("res://data/world.gd")
const CUES = {
	"pickup":[370,590,.095], "full":[440,330,.24], "tool":[330,880,.4],
	"skill":[520,780,.24], "finish":[294,587,.48], "gift":[659,988,.33],
	"zone":[392,784,.65], "gold":[784,1175,.42], "cut":[740,220,.13], "grate":[215,95,.21]
}
var cache := {}
var voices: Array[AudioStreamPlayer3D] = []
var channel := 0
var effects := 1.0
var air := AudioStreamPlayer.new()

func _ready() -> void:
	for i in 8:
		var voice := AudioStreamPlayer3D.new()
		add_child(voice)
		voice.top_level = true
		voice.unit_size = 2
		voices.append(voice)
	for key in CUES:
		var c: Array = CUES[key]
		cache[key] = Tones.note(c[0],c[1],c[2])
	for kind in D.KINDS:
		for blade in [true,false]:
			var key: String = kind+str(blade)
			cache[key] = []
			for i in 3:
				cache[key].append(texture_sample(D.KINDS[kind],blade,i))
	add_child(air)
	var wind := Tones.note(90,80,4)
	var bytes := wind.data
	var low := 0.0
	for i in bytes.size()/2:
		low = lerpf(low,randf_range(-1,1),.065)
		bytes.encode_s16(i*2,int(9000*low*(.7+.3*sin(TAU*i/88200.0))))
	wind.data = bytes
	wind.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wind.loop_end = bytes.size()/2
	air.stream = wind
	if DisplayServer.get_name() != "headless":
		air.play()

func texture_sample(k: Dictionary, blade: bool, variant: int) -> AudioStreamWAV:
	var hz: float = (510 if blade else 220)*k.pitch*(.92+.08*variant)
	var sample := Tones.note(hz,hz*.34,.13+.02*variant)
	var bytes := sample.data
	var noise := 0.0
	var frames := bytes.size()/2
	for i in frames:
		var t := float(i)/frames
		noise = lerpf(noise,randf_range(-1,1),.1+.63*k.crunch)
		var grain := pow(maxf(0,sin(t*(32+variant*7))),4)
		var env := minf(1,t*70)*(1-t)*(1-t)
		var rasp: float = (1.1 if blade else .5)+grain*k.crunch
		bytes.encode_s16(i*2,int(bytes.decode_s16(i*2)*.52+noise*9200*env*rasp))
	sample.data = bytes
	return sample

func cue(key: String) -> void:
	play_at(cache[key],get_parent().global_position,.63)

func strike(tool: HarvestTool, kind: String, point: Vector3, amount: int) -> void:
	var bank: Array = cache[kind+str(tool.shaving)]
	play_at(tool.sound if tool.sound else bank.pick_random(),point,minf(1.25,.55+sqrt(amount)*.085))

func play_at(stream: AudioStream, point: Vector3, gain: float) -> void:
	if effects <= 0:
		return
	var voice := voices[channel]
	channel = (channel+1)%voices.size()
	voice.global_position = point
	voice.stream = stream
	voice.volume_db = linear_to_db(effects*gain)+randf_range(-1.5,0)
	voice.pitch_scale = randf_range(.94,1.06)
	voice.play()

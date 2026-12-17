extends Node

const D = preload("res://data/world.gd")
const Profile = preload("res://data/sale_profile.gd")
var voices: Array[AudioStreamPlayer] = []
var bank := {}
var rng := RandomNumberGenerator.new()
var profile: Profile
var channel := 0
var beat := -1
var beats := 0
var ended := false
var gain := 0.0

func setup(config: Profile) -> void:
	profile = config
	for i in 6:
		var voice := AudioStreamPlayer.new()
		add_child(voice)
		voices.append(voice)
	bank.wood = Tones.note(290,126,.115)
	bank.bruto = Tones.note(192,96,.093)
	bank.cortado = Tones.note(376,155,.076)
	bank.rallado = Tones.note(125,84,.14)
	bank.coin = Tones.note(659,658,.145)
	bank.bell = Tones.note(523,523,.24)
	bank.bass = Tones.note(262,260,.18)
	# A short C–E–G pickup over the final chord.
	var flourish := Tones.note(1046,1046,.31)
	var samples := flourish.data
	for i in int(samples.size()/2.0):
		var value := 0.0
		for j in 3:
			var time := float(i)/flourish.mix_rate-.052*j
			if time > 0:
				value += 8200*sin(TAU*[1046,1318,1568][j]*time)*exp(-23*time)*minf(1,time*450)
		samples.encode_s16(i*2,int(value))
	flourish.data = samples
	bank.record = flourish
	for key in ["bruto","cortado","rallado","wood","coin","bell"]:
		var sound: AudioStreamWAV = bank[key]
		var bytes := sound.data
		var noise := 0.0
		for i in int(bytes.size()/2.0):
			var t := float(i)/sound.mix_rate
			var value := float(bytes.decode_s16(i*2))
			if key == "coin" or key == "bell":
				var hz := 659 if key == "coin" else 523
				value += 3600*sin(TAU*hz*2.71*t)*exp(-45*t)
			else:
				noise = lerpf(noise,rng.randf_range(-1,1),.43)
				if key == "rallado":
					value = value*.12+noise*13500*(.6+.4*sin(185*t))*exp(-24*t)
				else:
					value += noise*7200*exp(-82*t)
			bytes.encode_s16(i*2,int(value))
		sound.data = bytes

func play(key: String, pitch: float, volume: float) -> void:
	if gain <= 0:
		return
	var voice := voices[channel]
	channel = (channel+1)%voices.size()
	voice.stream = bank[key]
	voice.volume_db = linear_to_db(gain*volume*rng.randf_range(.85,1))
	voice.pitch_scale = pitch*(1+rng.randf_range(-profile.pitch_variation,profile.pitch_variation))
	voice.play()

func begin(duration: float, effects: float) -> void:
	gain = effects*profile.volume
	beats = clampi(roundi(duration*profile.beats_per_second*.55),1,9)
	beat = -1
	ended = false
	play("wood",1,.72)

func advance(t: float, items: Array, level: int, record: bool) -> void:
	var next := floori((t-.27)*beats/.55)
	if next > beat and next < beats:
		beat = next
		var item: Dictionary = items[beat%items.size()]
		var pitch: float = D.KINDS.get(str(item.kind),{"pitch":1.0}).pitch
		play(str(item.stage) if bank.has(str(item.stage)) else "cortado",pitch,.55)
		var step: int = [0,2,3,5,7,10,12,14,15][beat] if level >= 2 else beat%2*2
		play("coin",pow(2,step/12.0),.32+.035*level)
	if t >= .84 and not ended:
		ended = true
		play("bass",1,.5+.08*level)
		play("bell",1 if level < 2 else 1.5,.4+.07*level)
		if level >= 3:
			play("bell",2,.38)
		if record:
			play("record",1,.58)

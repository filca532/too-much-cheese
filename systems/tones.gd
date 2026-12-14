class_name Tones
extends RefCounted

static func note(hz: float, end_hz: float, duration: float) -> AudioStreamWAV:
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = 22050
	var frames := int(duration * stream.mix_rate)
	var data := PackedByteArray()
	data.resize(frames * 2)
	var phase := 0.0
	for i in frames:
		var t := float(i) / frames
		phase += TAU * lerpf(hz, end_hz, t) / stream.mix_rate
		var envelope := minf(1.0, t * 26.0) * (1.0-t) * (1.0-t)
		data.encode_s16(i*2, int(9000 * envelope * (sin(phase) + 0.22*sin(phase*2))))
	stream.data = data
	return stream

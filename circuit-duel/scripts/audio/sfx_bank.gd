class_name SfxBank
extends RefCounted
## 程序化合成音效（無音檔、無授權問題）。build() 回傳 {名稱: AudioStreamWAV}。
## 每個音效 = 頻率掃描 (sweep) / 雜訊 / 包絡 (envelope) 的組合，最後正規化到 -1 dBFS 左右。

const RATE := 22050

static var _rng := RandomNumberGenerator.new()


static func build() -> Dictionary:
	_rng.seed = 1234  # 固定種子：每次啟動聲音一致
	return {
		"zap": _zap(0.14, 1400.0, 250.0, 18.0),
		"zap_heavy": _zap_heavy(),
		"hit": _hit(0.16, 160.0, 45.0, 25.0),
		"hit_heavy": _hit(0.38, 130.0, 32.0, 9.0),
		"block": _block(),
		"crackle": _crackle(),
		"jump": _jump(),
		"land": _land(),
		"hum": _hum(),
		"dazzle": _dazzle(),
		"ko": _ko(),
		"beep": _tone(0.12, 880.0),
		"go": _go(),
		"click": _click(),
	}


# ---------- 合成工具 ----------

## 線性掃頻的相位：∫ 2π f(t) dt，f 從 f0 線性到 f1。
static func _phase(t: float, d: float, f0: float, f1: float) -> float:
	return TAU * (f0 * t + (f1 - f0) * t * t / (2.0 * d))


static func _sq(ph: float) -> float:
	return 1.0 if sin(ph) >= 0.0 else -1.0


static func _attack(t: float, a: float = 0.003) -> float:
	return minf(1.0, t / a)


static func _to_wav(buf: PackedFloat32Array, peak: float = 0.89) -> AudioStreamWAV:
	var m := 0.0001
	for v in buf:
		m = maxf(m, absf(v))
	var g := peak / m
	var data := PackedByteArray()
	data.resize(buf.size() * 2)
	for i in buf.size():
		# 輕微軟削波讓聲音更「厚」
		var v := tanh(buf[i] * g * 1.2) / tanh(1.2)
		data.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = data
	return w


static func _buf(d: float) -> PackedFloat32Array:
	var b := PackedFloat32Array()
	b.resize(int(d * RATE))
	return b


# ---------- 音色 ----------

## 開火：方波下掃 + 雜訊尾巴。
static func _zap(d: float, f0: float, f1: float, decay: float) -> AudioStreamWAV:
	var b := _buf(d)
	for i in b.size():
		var t := float(i) / RATE
		var env := _attack(t) * exp(-t * decay)
		var ph := _phase(t, d, f0, f1)
		b[i] = env * (0.55 * _sq(ph) + 0.3 * sin(ph * 2.0) + 0.25 * _rng.randf_range(-1, 1) * exp(-t * 40.0))
	return _to_wav(b)


## 重砲（Capacitor 或高傷害）：低頻掃 + 低通雜訊。
static func _zap_heavy() -> AudioStreamWAV:
	var d := 0.34
	var b := _buf(d)
	var lp := 0.0
	for i in b.size():
		var t := float(i) / RATE
		var env := _attack(t, 0.005) * exp(-t * 7.0)
		var ph := _phase(t, d, 520.0, 60.0)
		lp += 0.15 * (_rng.randf_range(-1, 1) - lp)
		b[i] = env * (0.6 * _sq(ph) + 0.5 * sin(ph * 0.5) + 0.6 * lp)
	return _to_wav(b)


## 命中：低頻「咚」+ 短促雜訊「啪」。
static func _hit(d: float, f0: float, f1: float, decay: float) -> AudioStreamWAV:
	var b := _buf(d)
	for i in b.size():
		var t := float(i) / RATE
		var thump := sin(_phase(t, d, f0, f1)) * exp(-t * decay)
		var snap := _rng.randf_range(-1, 1) * exp(-t * 60.0)
		b[i] = _attack(t, 0.001) * (0.9 * thump + 0.7 * snap)
	return _to_wav(b)


## 防禦格擋：金屬「叮」（非諧波泛音）。
static func _block() -> AudioStreamWAV:
	var d := 0.28
	var b := _buf(d)
	for i in b.size():
		var t := float(i) / RATE
		b[i] = _attack(t, 0.001) * (0.5 * sin(TAU * 1760.0 * t) * exp(-t * 18.0)
			+ 0.35 * sin(TAU * 2637.0 * t) * exp(-t * 26.0)
			+ 0.2 * sin(TAU * 4186.0 * t) * exp(-t * 40.0)
			+ 0.5 * _rng.randf_range(-1, 1) * exp(-t * 120.0))
	return _to_wav(b, 0.7)


## 過載電弧：隨機脈衝的劈啪聲 + 60 Hz 交流嗡聲。
static func _crackle() -> AudioStreamWAV:
	var d := 0.4
	var b := _buf(d)
	var c := 0.0
	for i in b.size():
		var t := float(i) / RATE
		if _rng.randf() < 0.05 * (1.0 - t / d):
			c = _rng.randf_range(0.5, 1.0)
		c *= 0.9
		b[i] = c * _rng.randf_range(-1, 1) + 0.25 * _sq(TAU * 60.0 * t) * (1.0 - t / d)
	return _to_wav(b)


static func _jump() -> AudioStreamWAV:
	var d := 0.1
	var b := _buf(d)
	for i in b.size():
		var t := float(i) / RATE
		b[i] = _attack(t) * (1.0 - t / d) * sin(_phase(t, d, 300.0, 720.0))
	return _to_wav(b, 0.5)


static func _land() -> AudioStreamWAV:
	var d := 0.09
	var b := _buf(d)
	var lp := 0.0
	for i in b.size():
		var t := float(i) / RATE
		lp += 0.08 * (_rng.randf_range(-1, 1) - lp)
		b[i] = (lp * 3.0 + 0.5 * sin(TAU * 70.0 * t)) * exp(-t * 45.0)
	return _to_wav(b, 0.55)


## 反電動勢持續傷害：120 Hz 鋸齒嗡（變壓器聲）。
static func _hum() -> AudioStreamWAV:
	var d := 0.2
	var b := _buf(d)
	for i in b.size():
		var t := float(i) / RATE
		var saw := 2.0 * fmod(120.0 * t, 1.0) - 1.0
		b[i] = _attack(t, 0.01) * (1.0 - t / d) * (0.7 * saw + 0.3 * sin(TAU * 240.0 * t))
	return _to_wav(b, 0.6)


## LED 炫目：高頻閃爍和弦 + 顫音。
static func _dazzle() -> AudioStreamWAV:
	var d := 0.35
	var b := _buf(d)
	for i in b.size():
		var t := float(i) / RATE
		var trem := 0.6 + 0.4 * sin(TAU * 22.0 * t)
		b[i] = _attack(t, 0.01) * exp(-t * 7.0) * trem * (sin(TAU * 2093.0 * t) + sin(TAU * 2637.0 * t) + sin(TAU * 3136.0 * t)) / 3.0
	return _to_wav(b, 0.55)


## K.O.：長下掃 + 低頻爆炸。
static func _ko() -> AudioStreamWAV:
	var d := 0.95
	var b := _buf(d)
	var lp := 0.0
	for i in b.size():
		var t := float(i) / RATE
		lp += 0.06 * (_rng.randf_range(-1, 1) - lp)
		b[i] = 0.35 * _sq(_phase(t, d, 700.0, 50.0)) * (1.0 - t / d) \
			+ 0.9 * sin(TAU * 55.0 * t) * exp(-t * 4.0) \
			+ 1.6 * lp * exp(-t * 5.0)
	return _to_wav(b)


static func _tone(d: float, f: float) -> AudioStreamWAV:
	var b := _buf(d)
	for i in b.size():
		var t := float(i) / RATE
		b[i] = _attack(t, 0.005) * (1.0 - t / d) * (0.7 * sin(TAU * f * t) + 0.3 * _sq(TAU * f * t))
	return _to_wav(b, 0.5)


static func _go() -> AudioStreamWAV:
	var d := 0.45
	var b := _buf(d)
	for i in b.size():
		var t := float(i) / RATE
		var env := _attack(t, 0.005) * exp(-t * 4.0)
		b[i] = env * (0.5 * sin(TAU * 1318.5 * t) + 0.3 * sin(TAU * 659.3 * t) + 0.3 * _sq(TAU * 329.6 * t))
	return _to_wav(b, 0.6)


static func _click() -> AudioStreamWAV:
	var d := 0.04
	var b := _buf(d)
	for i in b.size():
		var t := float(i) / RATE
		b[i] = (0.5 * _rng.randf_range(-1, 1) * exp(-t * 300.0) + 0.6 * sin(TAU * 1900.0 * t) * exp(-t * 120.0))
	return _to_wav(b, 0.35)

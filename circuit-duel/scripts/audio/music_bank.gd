class_name MusicBank
extends RefCounted
## 程序化背景音樂：小型音序器把「歌曲資料」合成成可無縫循環的單聲道 PCM。
## 執行期不算（GDScript 逐樣本合成太慢，網頁版會卡開機）；
## 由 tools/render_music.gd 離線輸出到 assets/music/*.wav，匯入時壓成 QOA。
##
## 歌曲格式：
##   bpm、bars（小節數）、chords（每小節 [根音 MIDI, 三度半音數]，不足則循環）
##   bass  : [[step, 相對根音半音, 長度 steps], ...]（每小節重複；一小節 16 steps）
##   drums : kick/snare/hat 各一條 16 字元的 "x." 字串，可另給 fill（最後一小節用）
##   lead  : {from: 從第幾小節開始, bars: [[[step, midi, len], ...], ...]}（不足則循環）
##   arp / pad / bell：和弦伴奏開關與音量

const RATE := 22050
const SONGS := {
	# 選單：D 小調、慢、Lo-fi 氛圍
	"menu": {
		"bpm": 96, "bars": 8, "gain": 0.8,
		"chords": [[50, 3], [46, 4], [43, 3], [45, 4]],   # Dm Bb Gm A
		"bass": [[0, 0, 6], [6, 12, 2], [8, 0, 4], [12, 7, 4]], "bass_vol": 0.5, "bass_kind": "soft",
		"drums": {"kick": "x.......x.....x.", "snare": "................", "hat": "..x...x...x...x.",
			"kick_vol": 0.55, "hat_vol": 0.12},
		"pad": 0.16,
		"bell": {"vol": 0.22, "pattern": [0, 2, 1, 2, 3, 2, 1, -1], "every": 2},
	},
	# 一般對戰：A 小調 140 BPM；前 8 小節律動，後 8 小節加主旋律
	"battle": {
		"bpm": 140, "bars": 16, "gain": 0.9,
		"chords": [[45, 3], [41, 4], [48, 4], [43, 4], [45, 3], [41, 4], [43, 4], [40, 4]],  # Am F C G Am F G E
		"bass": [[0, 0, 2], [2, 0, 1], [3, 12, 1], [5, 0, 1], [6, 12, 2], [8, 0, 2], [10, 0, 1], [11, 12, 1], [13, 7, 1], [14, 12, 2]],
		"bass_vol": 0.55, "bass_kind": "saw",
		"drums": {"kick": "x.....x...x.....", "snare": "....x.......x...", "hat": "x.x.x.x.x.x.x.x.",
			"fill": "....x.......x.xx", "kick_vol": 0.9, "snare_vol": 0.5, "hat_vol": 0.16},
		"arp": 0.13,
		"lead": {"from": 8, "vol": 0.3, "bars": [
			[[0, 69, 2], [2, 72, 2], [4, 76, 3], [7, 74, 1], [8, 72, 2], [10, 71, 2], [12, 69, 4]],
			[[0, 69, 2], [2, 72, 2], [4, 77, 4], [8, 76, 2], [10, 72, 2], [12, 69, 4]],
			[[0, 67, 2], [2, 72, 2], [4, 76, 2], [6, 79, 4], [10, 76, 2], [12, 74, 4]],
			[[0, 74, 4], [4, 71, 2], [6, 67, 2], [8, 71, 2], [10, 74, 2], [12, 79, 4]],
			[[0, 69, 2], [2, 72, 2], [4, 76, 3], [7, 81, 3], [10, 79, 2], [12, 76, 4]],
			[[0, 77, 4], [4, 76, 2], [6, 72, 2], [8, 69, 4], [12, 72, 2], [14, 74, 2]],
			[[0, 74, 2], [2, 71, 2], [4, 67, 2], [6, 71, 2], [8, 74, 3], [11, 77, 1], [12, 76, 2], [14, 74, 2]],
			[[0, 76, 6], [6, 68, 2], [8, 71, 4], [12, 76, 2], [14, 68, 2]],
		]},
	},
	# Boss：E 弗里吉安 150 BPM、破音貝斯、16 分音符 hi-hat
	"boss": {
		"bpm": 150, "bars": 16, "gain": 0.9,
		"chords": [[40, 3], [40, 3], [41, 4], [40, 3], [40, 3], [40, 3], [38, 4], [41, 4]],  # Em Em F Em Em Em D F
		"bass": [[0, 0, 1], [1, 0, 1], [3, 0, 1], [4, 0, 1], [6, 0, 1], [8, 0, 1], [9, 0, 1], [11, 0, 1], [12, 1, 1], [14, 0, 2]],
		"bass_vol": 0.6, "bass_kind": "dist",
		"drums": {"kick": "x.x...x.x.x...x.", "snare": "....x.......x...", "hat": "xxxxxxxxxxxxxxxx",
			"fill": "....x...x.xxxxxx", "kick_vol": 1.0, "snare_vol": 0.55, "hat_vol": 0.09},
		"lead": {"from": 4, "vol": 0.26, "bars": [
			[[0, 76, 4], [4, 77, 2], [6, 76, 2], [8, 71, 4], [12, 72, 2], [14, 71, 2]],
			[[0, 76, 3], [3, 79, 3], [6, 77, 2], [8, 76, 6], [14, 74, 2]],
			[[0, 77, 4], [4, 76, 2], [6, 74, 2], [8, 72, 4], [12, 74, 2], [14, 76, 2]],
			[[0, 71, 8], [8, 76, 2], [10, 77, 2], [12, 79, 2], [14, 83, 2]],
		]},
	},
}

static var _rng := RandomNumberGenerator.new()


static func names() -> Array:
	return SONGS.keys()


static func render(song_name: String) -> PackedFloat32Array:
	_rng.seed = 4321
	var s: Dictionary = SONGS[song_name]
	var step := 60.0 / float(s.bpm) / 4.0          # 16 分音符秒數
	var bar_steps := 16
	var total := int(round(step * bar_steps * s.bars * RATE))
	var buf := PackedFloat32Array()
	buf.resize(total)
	var chords: Array = s.chords
	for bar in int(s.bars):
		var ch: Array = chords[bar % chords.size()]
		var root: int = ch[0]
		var tones := [0, int(ch[1]), 7, 12]
		var t0 := bar * bar_steps
		# 貝斯
		for n in s.bass:
			_note(buf, (t0 + n[0]) * step, n[2] * step, root + int(n[1]), "bass_" + s.bass_kind, s.bass_vol)
		# 鼓
		var d: Dictionary = s.drums
		var last := bar == int(s.bars) - 1
		for i in bar_steps:
			var tt := (t0 + i) * step
			if d.kick[i] == "x":
				_drum(buf, tt, "kick", d.get("kick_vol", 0.8))
			var sn: String = d.fill if last and d.has("fill") else d.snare
			if sn[i] == "x":
				_drum(buf, tt, "snare", d.get("snare_vol", 0.5) * (0.75 if last and d.snare[i] != "x" else 1.0))
			if d.hat[i] == "x":
				_drum(buf, tt, "hat", d.get("hat_vol", 0.15) * (1.0 if i % 4 == 0 else 0.7))
		# 琶音（16 分音符，上行下行）
		if s.has("arp"):
			var order := [0, 1, 2, 3, 2, 1, 2, 3]
			for i in bar_steps:
				_note(buf, (t0 + i) * step, step * 0.9, root + 24 + tones[order[i % 8]], "arp", s.arp)
		# 長音和弦
		if s.has("pad"):
			for k in 3:
				_note(buf, t0 * step, bar_steps * step, root + 12 + tones[k], "pad", s.pad)
		# 鐘聲分解和弦（8 分音符，每隔幾小節一次）
		if s.has("bell") and bar % int(s.bell.every) == 0:
			var pat: Array = s.bell.pattern
			for i in pat.size():
				if pat[i] >= 0:
					_note(buf, (t0 + i * 2) * step, step * 6, root + 36 + tones[pat[i]], "bell", s.bell.vol)
		# 主旋律
		if s.has("lead") and bar >= int(s.lead.from):
			var lb: Array = s.lead.bars
			for n in lb[(bar - int(s.lead.from)) % lb.size()]:
				_note(buf, (t0 + n[0]) * step, n[2] * step, int(n[1]), "lead", s.lead.vol)
	# 正規化 + 軟削波
	var m := 0.0001
	for v in buf:
		m = maxf(m, absf(v))
	var g := 0.85 * float(s.gain) / m
	for i in buf.size():
		buf[i] = tanh(buf[i] * g * 1.1) / tanh(1.1)
	return buf


static func to_wav(buf: PackedFloat32Array) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(buf.size() * 2)
	for i in buf.size():
		data.encode_s16(i * 2, int(clampf(buf[i], -1.0, 1.0) * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = data
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_begin = 0
	w.loop_end = buf.size()
	return w


static func _midi(m: float) -> float:
	return 440.0 * pow(2.0, (m - 69.0) / 12.0)


## 把一個音加進 buf；超出結尾的部分繞回開頭 → 循環接縫不會斷音。
static func _note(buf: PackedFloat32Array, start: float, dur: float, midi: int, kind: String, vol: float) -> void:
	var n := buf.size()
	var f := _midi(midi)
	var release := 0.03
	if kind == "bell":
		release = 0.0
	elif kind == "pad":
		release = 0.25
	var length := int((dur + release) * RATE)
	var s0 := int(start * RATE)
	var lp := 0.0
	var ph := 0.0
	var ph2 := 0.0
	for i in length:
		var t := float(i) / RATE
		# 包絡：attack → (decay) → release
		var env := 1.0
		match kind:
			"pad":
				env = minf(1.0, t / 0.25)
			"bell":
				env = minf(1.0, t / 0.003) * exp(-t * 4.0)
			"arp":
				env = minf(1.0, t / 0.003) * exp(-t * 16.0)
			"lead":
				env = minf(1.0, t / 0.008) * (0.75 + 0.25 * exp(-t * 6.0))
			_:
				env = minf(1.0, t / 0.004) * (0.6 + 0.4 * exp(-t * 8.0))
		if t > dur:
			env *= maxf(0.0, 1.0 - (t - dur) / maxf(release, 0.001))
		var fr := f
		if kind == "lead" and t > 0.12:
			fr *= 1.0 + 0.004 * sin(TAU * 5.5 * t)   # 顫音
		ph = fmod(ph + fr / RATE, 1.0)
		var v := 0.0
		match kind:
			"lead":
				v = (1.0 if ph < 0.25 else -1.0) * 0.6        # 25% 脈衝波
				lp += (v - lp) * 0.35
				v = lp
			"arp":
				v = 1.0 - 4.0 * absf(ph - 0.5)                 # 三角波
			"pad":
				ph2 = fmod(ph2 + fr * 1.006 / RATE, 1.0)        # 微走音的第二振盪器
				v = 0.5 * (1.0 - 4.0 * absf(ph - 0.5)) + 0.5 * (1.0 - 4.0 * absf(ph2 - 0.5))
			"bell":
				v = sin(TAU * ph) + 0.35 * sin(TAU * ph * 2.76) * exp(-t * 9.0)
			"bass_soft":
				v = sin(TAU * ph) + 0.2 * sin(TAU * ph * 2.0)
			"bass_dist":
				v = 2.0 * ph - 1.0
				lp += (v - lp) * 0.25
				v = tanh(lp * 4.0) * 0.7
			_:  # bass_saw
				v = 2.0 * ph - 1.0
				lp += (v - lp) * 0.18                          # 單極低通：去掉刺耳高頻
				v = lp * 1.3
		buf[(s0 + i) % n] += v * env * vol


static func _drum(buf: PackedFloat32Array, start: float, kind: String, vol: float) -> void:
	var n := buf.size()
	var s0 := int(start * RATE)
	var d := 0.18 if kind == "kick" else (0.14 if kind == "snare" else 0.035)
	var prev := 0.0
	var ph := 0.0
	for i in int(d * RATE):
		var t := float(i) / RATE
		var v := 0.0
		match kind:
			"kick":
				var fr := 45.0 + 110.0 * exp(-t * 30.0)       # 下掃頻
				ph += fr / RATE
				v = sin(TAU * ph) * exp(-t * 14.0) + 0.3 * exp(-t * 300.0)
			"snare":
				ph += 190.0 / RATE
				v = 0.45 * sin(TAU * ph) * exp(-t * 30.0) + 0.7 * _rng.randf_range(-1, 1) * exp(-t * 22.0)
			_:
				var w := _rng.randf_range(-1, 1)
				v = (w - prev) * exp(-t * 90.0)                # 一階差分 ≈ 高通
				prev = w
		buf[(s0 + i) % n] += v * vol

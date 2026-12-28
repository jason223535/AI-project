class_name Circuit
extends RefCounted
## 把一組元件（串聯電路）換算成武器數值。純邏輯，不依賴場景，方便測試。
##
## 模型（刻意簡化的直流串聯電路）：
##   V = Σ 電池電壓
##   R = R_INTERNAL + Σ 電阻
##   I = V / R                     （Ohm's law）
##   I > I_max → 過載：開火時反噬自身 (arc flash)
##   有 Fuse → I 被箝位在 I_max，不反噬
##   P = I² · R                    （輸出功率）
##   Damage = P · DAMAGE_PER_W · Π gain （Capacitor 也是乘數）
##   Energy = 1 + ceil(P·gain / 40) + 額外消耗
##   輸出裝置 (EmitterDB)：傷害 × dmg、能量 + energy、冷卻 × cd

const R_INTERNAL := 2.0       # 內阻 (Ω)
const I_MAX_BASE := 6.0       # 基本安全電流 (A)
const MAX_SLOTS := 5
const BUDGET := 10
const DAMAGE_PER_W := 0.25
const BACKFIRE_K := 0.25      # 反噬 = (I - I_max) · V · K


static func analyze(parts: Array, emitter: String = "gun", budget: int = BUDGET) -> Dictionary:
	var em := EmitterDB.get_item(emitter)
	var v := 0.0
	var r := R_INTERNAL
	var i_max := I_MAX_BASE
	var gain := 1.0
	var extra_energy := 0
	var cost := 0
	var tags := {}
	for id in parts:
		var c := ComponentDB.get_item(str(id))
		if c.is_empty():
			continue
		cost += int(c.get("cost", 0))
		v += float(c.get("v", 0.0))
		r += float(c.get("r", 0.0))
		i_max += float(c.get("i_max", 0.0))
		gain *= float(c.get("gain", 1.0))
		extra_energy += int(c.get("energy", 0))
		for t in c.get("tags", []):
			tags[t] = true

	var errors: Array[String] = []
	if v <= 0.0:
		errors.append(I18n.t("No power source"))
	if parts.size() > MAX_SLOTS:
		errors.append(I18n.t("Too many parts (max %d)") % MAX_SLOTS)
	if cost > budget:
		errors.append(I18n.t("Over budget (%d/%d)") % [cost, budget])

	var i := v / r
	var overload := i > i_max
	var i_eff := i
	if tags.has("fuse"):
		i_eff = minf(i, i_max)
	var p := i_eff * i_eff * r
	var damage := roundi(p * DAMAGE_PER_W * gain * float(em.dmg))
	var energy := maxi(1, 1 + ceili(p * gain / 40.0) + extra_energy + int(em.energy))
	var backfire := 0
	if overload and not tags.has("fuse"):
		backfire = roundi((i - i_max) * v * BACKFIRE_K)

	var valid := errors.is_empty()
	return {
		"v": v, "r": r, "i": i, "i_eff": i_eff, "i_max": i_max, "p": p,
		"gain": gain, "damage": damage if valid else 0, "energy": energy,
		"backfire": backfire, "overload": overload and not tags.has("fuse"),
		"clamped": overload and tags.has("fuse"),
		"cost": cost, "tags": tags, "valid": valid, "errors": errors,
		"emitter": emitter if EmitterDB.ITEMS.has(emitter) else "gun", "cd_mult": float(em.cd), "reach": float(em.reach),
	}

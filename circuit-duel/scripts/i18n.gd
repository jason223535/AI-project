class_name I18n
extends RefCounted
## 簡易在地化：程式碼裡寫英文原文，I18n.t("...") 依目前語言回傳譯文。
## 新增語言：在 LANGS 加一項、寫一個對照表，並讓 tools/build_font.py 收字。
## 格式字串照用：I18n.t("Fight: %s") % name。查不到的 key 直接回傳原文。

const LANGS := ["en", "zh_TW"]
const LANG_NAMES := {"en": "English", "zh_TW": "繁體中文"}

static var lang := "en"

const ZH_TW := {
	# --- 主選單 ---
	"Wire your own weapons. Mind the current.": "用電子元件自組武器，小心電流。",
	"ALL CLEARED - replay any time": "全部通關！隨時可以重打",
	"Fight: %s": "挑戰：%s",
	"Local 2P Versus": "同機雙人對戰",
	"Workshop": "工坊",
	"Stage Select": "選擇關卡",
	"Sound: On": "音效：開",
	"Sound: Off": "音效：關",
	"Language: %s": "語言：%s",
	"Quit": "離開",
	# --- 關卡 ---
	"Stage %d": "第 %d 關",
	"BOSS": "頭目",
	"STAGE SELECT": "選擇關卡",
	"Back": "返回",
	"CLEARED": "已通關",
	"LOCKED": "未解鎖",
	"All components unlocked.": "所有元件皆已解鎖。",
	"Clear stages to unlock: ": "通關以解鎖：",
	"%s (stage %d)": "%s（第 %d 關）",
	"PCB Lab": "PCB 實驗室",
	"Substation": "變電所",
	"Data Center": "資料中心",
	"Unlocked: ": "解鎖：",
	# --- 工坊 ---
	"WORKSHOP": "工坊",
	"Reset": "重設",
	"Save": "儲存",
	"Clear stage %d": "通關第 %d 關解鎖",
	"Locked. ": "未解鎖。",
	"Weapon %d": "武器 %d",
	"Weapon name": "武器名稱",
	"Series circuit  ·  tap a component to remove it": "串聯電路  ·  點元件可移除",
	"All %d slots are full. Tap a slot to remove a part.": "%d 個槽位已滿，點電路上的元件可移除。",
	"Not enough build points (%d / %d).": "建構點數不足（%d / %d）。",
	"'%s' has no power source – add a battery before saving.": "「%s」沒有電源，請先加入電池再儲存。",
	"Build points: %d / %d     Slots: %d / %d": "建構點數：%d / %d     槽位：%d / %d",
	"CIRCUIT": "電路",
	"COMBAT": "戰鬥",
	"(incl. %.0f Ω internal)": "（含內阻 %.0f Ω）",
	"limit %.0f A": "上限 %.0f A",
	"Damage": "傷害",
	"Energy": "能量",
	"OVERLOAD! Backfire %d HP per shot": "過載！每發反噬 %d HP",
	"Fuse clamps I at %.0f A": "保險絲將電流限制在 %.0f A",
	"Capacitor: x1.6, +1.6 s cooldown": "電容：傷害 x1.6，冷卻 +1.6 秒",
	"Inductor: back-EMF 20% x2 (ignores guard)": "電感：反電動勢 20% x2（無視防禦）",
	"Diode: pierces guard": "二極體：穿透防禦",
	"LED: enemy shots scatter for 2 s": "LED：對手 2 秒內射擊散射",
	"No power source": "沒有電源",
	"Too many parts (max %d)": "元件過多（上限 %d）",
	"Over budget (%d/%d)": "超出點數（%d/%d）",
	"%dpt": "%d點",
	"remove x": "移除 x",
	"NO POWER SOURCE": "沒有電源",
	"OVERLOAD": "過載",
	"OUTPUT": "輸出",
	"OUTPUT  %d dmg": "輸出  %d 傷害",
	# --- 元件 ---
	"AA Cell": "AA 電池",
	"9V Battery": "9V 電池",
	"Li-ion Pack": "鋰電池組",
	"Resistor 2Ω": "電阻 2Ω",
	"Resistor 5Ω": "電阻 5Ω",
	"Capacitor": "電容",
	"Inductor": "電感",
	"Diode": "二極體",
	"LED": "LED",
	"Transistor": "電晶體",
	"Heatsink": "散熱片",
	"Fuse": "保險絲",
	"BURST": "爆發",
	"BACK-EMF": "反電動勢",
	"PIERCE": "穿透",
	"DAZZLE": "炫目",
	"CLAMP": "限流",
	"Cheap, safe 3V source.": "便宜又安全的 3V 電源。",
	"Standard 9V source. Two in series = 18V.": "標準 9V 電源，兩顆串聯 = 18V。",
	"High voltage pack. Will overload without current limiting.": "高壓電池組，沒有限流就會過載。",
	"Limits current. Lower damage, lower energy, no overload.": "限制電流：傷害與能量降低，不會過載。",
	"Heavy current limiting.": "大幅限制電流。",
	"x1.6 damage, but +1.6 s cooldown after firing.": "傷害 x1.6，但射擊後冷卻 +1.6 秒。",
	"Hit leaves back-EMF: 20% of damage twice more (ignores guard).": "命中後留下反電動勢：再造成 2 次 20% 傷害（無視防禦）。",
	"One-way conduction: pierces the enemy's guard.": "單向導通：穿透對手的防禦。",
	"Flash: the enemy's shots scatter for 2 s.": "閃光：對手 2 秒內射擊會散射。",
	"Amplifier: x1.5 damage, +2 energy per shot.": "放大器：傷害 x1.5，每發多耗 2 能量。",
	"Raises the safe current limit by 4A.": "安全電流上限 +4A。",
	"Clamps current at the safe limit: no backfire, but damage is capped.": "把電流限制在安全上限：不會反噬，但傷害有上限。",
	# --- 輸出裝置 ---
	"Arc Gun": "電弧槍",
	"Shock Baton": "電擊棒",
	"Tesla Coil": "特斯拉線圈",
	"Cap Mine": "電容地雷",
	"RANGED": "遠程",
	"MELEE": "近戰",
	"AREA": "範圍",
	"TRAP": "陷阱",
	"Fires an arc bolt across the arena. More current = faster bolt.": "發射電弧彈，電流越大飛得越快。",
	"Melee swing: x1.5 damage, cheaper and faster, but short reach.": "近戰揮擊：傷害 x1.5、耗能較低、冷卻較短，但距離很短。",
	"Discharges in every direction around you, even through platforms.": "向周圍全方向放電，可穿過平台。",
	"Lobs a ground mine that blasts when the enemy steps near it. Jump over to dodge. Max 2.": "拋出地面地雷，對手踩近就爆炸，可以跳過去閃避。最多 2 顆。",
	# --- 測試 ---
	"Test: unlock all": "測試：全部解鎖",
	"ON": "開",
	"OFF": "關",
	"Test mode: everything unlocked. Your real progress is kept (cleared %d / %d).": "測試模式：全部解鎖。真正的進度不受影響（已通關 %d / %d）。",
	# --- 對戰 ---
	"READY": "準備",
	"FIGHT!": "開戰！",
	"TIME!": "時間到！",
	"DRAW": "平手",
	"%s WINS": "%s 獲勝",
	"Next battle": "下一關",
	"Rematch": "再戰",
	"Menu": "選單",
	"JUMP": "跳",
	"GUARD": "防禦",
	"%d dmg": "%d 傷害",
	"need %d en": "需 %d 能量",
	" (guard)": "（防禦）",
	"ARC FLASH -%d": "電弧閃絡 -%d",
	"back-EMF -%d": "反電動勢 -%d",
	"Move A/D or Arrows · Jump W / Up / Space (double jump) · Drop S / Down · Fire J, K · Guard L · Esc menu":
		"移動 A/D 或方向鍵 · 跳 W / 上 / 空白鍵（可二段跳）· 下平台 S / 下 · 射擊 J、K · 防禦 L · Esc 選單",
	"P1: A D W S + J K L     P2: Arrows + , . /  (or Numpad 1 2 3)     Gamepads supported":
		"P1：A D W S + J K L     P2：方向鍵 + , . /（或數字鍵 1 2 3）     支援手把",
}


static func t(s: String) -> String:
	if lang == "zh_TW":
		return ZH_TW.get(s, s)
	return s


## 依系統語系決定預設語言（第一次啟動、沒有存檔時）。
static func detect() -> String:
	return "zh_TW" if OS.get_locale().begins_with("zh") else "en"


static func next_lang() -> String:
	return LANGS[(LANGS.find(lang) + 1) % LANGS.size()]

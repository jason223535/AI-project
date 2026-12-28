class_name I18n
extends RefCounted
## 簡易在地化：程式碼裡寫英文原文，I18n.t("...") 依目前語言回傳譯文。
## 新增語言：在 LANGS 加一項、寫一個對照表，並讓 tools/build_font.py 收字。
## 格式字串照用：I18n.t("Fight: %s") % name。查不到的 key 直接回傳原文。

const LANGS := ["en", "zh_TW"]
const LANG_NAMES := {"en": "English", "zh_TW": "繁體中文"}

static var lang := "en"

const ZH_TW := {
	# --- 遠征（Roguelite 原型）---
	"Circuit Run (new)": "電路遠征（新模式）",
	"Continue run - room %d/%d": "繼續遠征：房間 %d/%d",
	"best %d/%d": "最佳 %d/%d",
	"Room %d/%d": "房間 %d/%d",
	"Scrap Patrol": "廢料巡邏隊",
	"Assembly Line": "組裝線",
	"Overrun": "大量湧入",
	"Elite": "菁英",
	"ROOM CLEAR!": "房間清空！",
	"RUN CLEAR!": "遠征成功！",
	"RUN OVER": "遠征結束",
	"Reached room %d/%d": "抵達房間 %d/%d",
	"New run": "再來一輪",
	"Enemies left: %d": "剩餘敵人：%d",
	"Upgrades: ": "這一輪拿到：",
	"Room %d/%d cleared - pick one upgrade": "房間 %d/%d 完成，選一個獎勵",
	"Pick a starting upgrade": "出發前，先選一個起始獎勵",
	"HP %d / %d": "生命 %d / %d",
	"Abandon run": "放棄這一輪",
	"COMPONENT": "元件",
	"OUTPUT DEVICE": "輸出裝置",
	"REPAIR": "維修",
	"MODULE": "強化模組",
	"Field Repair": "現場維修",
	"Repair": "維修",
	"Restore 40% of max HP.": "回復 40% 最大生命。",
	"Take": "拿取",
	"Already fitted": "已經是這種裝置",
	"No free slot": "沒有空位了",
	"Damage %d → %d   Energy %d → %d": "傷害 %d → %d　耗能 %d → %d",
	"Damage %d · Energy %d": "傷害 %d · 耗能 %d",
	"⚠ Overload: %d self-damage per shot": "⚠ 過載：每次開火自傷 %d",
	"Overload fixed": "過載解除",
	"⚠ Needs more energy than you can hold": "⚠ 耗能超過能量上限，無法發射",
	"Bigger Battery Pack": "大容量電池包",
	"+40 max HP and repair 40.": "最大生命 +40，並回復 40。",
	"Fast Charger": "快速充電器",
	"Energy recharges 35% faster.": "能量回復速度 +35%。",
	"Overclocked Gauntlets": "超頻拳套",
	"Combo hits deal 30% more damage.": "連段傷害 +30%。",
	"Capacitor Bank": "電容組",
	"Super gauge fills 40% faster.": "必殺量表累積速度 +40%。",
	# --- 主選單 ---
	"Wire your own weapons. Mind the current.": "用電子元件自組武器，小心電流。",
	"ALL CLEARED - replay any time": "全部通關！隨時可以重打",
	"Fight: %s": "挑戰：%s",
	"Local 2P Versus": "同機雙人對戰",
	"Workshop": "工坊",
	"Stage Select": "選擇關卡",
	"Sound: On": "音效：開",
	"Sound: Music + SFX": "聲音：音樂＋音效",
	"Sound: SFX only": "聲音：只有音效",
	"Sound: Off": "聲音：全關",
	"Graphics: High": "畫質：高",
	"View: 2.5D (beta)": "場景：2.5D（測試）",
	"View: 2D": "場景：2D",
	"Graphics: Low (smoother)": "畫質：低（較順）",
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
	"Move A/D or Arrows · Jump W / Up / Space (double jump) · Drop S / Down · Combo U (S+U launch) · Fire J, K · Guard L · Dash Shift / O · Super I · Esc menu":
		"移動 A/D 或方向鍵 · 跳 W / 上 / 空白（二段跳）· 下平台 S · 連段 U（S+U 挑飛）· 射擊 J、K · 防禦 L · 衝刺 Shift / O · 必殺 I · Esc 選單",
	"P1: A D W S + J K L, Combo U, Dash Shift, Super I     P2: Arrows + , . /, Combo M, Dash ', Super ;  (or Numpad 0-5)     Gamepads supported":
		"P1：A D W S + J K L，連段 U，衝刺 Shift，必殺 I     P2：方向鍵 + , . /，連段 M，衝刺 '，必殺 ;（或數字鍵 0-5）     支援手把",
	"SUPER": "必殺",
	"HIT": "攻擊",
	"Get close and tap U to land 4 hits": "靠近對手連按 U，打中 4 下",
	"Get close and tap HIT to land 4 hits": "靠近對手連按「攻擊」，打中 4 下",
	"Launch: hold S and press U, then W to chase and U to hit in the air": "挑飛：按住 S 再按 U，接著 W 跳起、U 空中追打",
	"Launch: hold v and tap HIT, then JUMP and HIT in the air": "挑飛：按住 v 再按「攻擊」，接著「跳」起來空中追打",
	"[b]Combo[/b]  tap U up close (4 hits, the last one knocks down). Down + U launches: jump after them and keep hitting!":
		"[b]連段[/b]  貼身連按 U（4 段，最後一段擊倒）。下 + U 挑飛對手，跳起來繼續追打！",
	"Melee hits [b]refill energy[/b]: open with a combo, then cancel into a weapon (J / K). Whiffed swings leave you open, and guarding pushes the attacker away.":
		"近戰命中會[b]回復能量[/b]：先用連段開場，再按 J / K 用武器取消接招。揮空會露出破綻，防禦可以把對手彈開。",
	"Press [b]Shift[/b] (or O) to [b]dash[/b]. The start of a dash is invincible: dash through an attack for a [b]DODGE![/b] that also fills your SUPER gauge.":
		"按 [b]Shift[/b]（或 O）[b]衝刺[/b]。衝刺一開始是無敵的：抓準時機衝過攻擊就是[b]閃避！[/b]，還會補必殺量表。",
	"DASH": "衝刺",
	"DODGE!": "閃避！",
	"FINAL SHOWDOWN!": "決勝時刻！",
	"SUPER READY": "必殺就緒！",
	"%d HITS": "%d 連擊",
	"Land hits back to back for a [b]combo[/b] (+5% damage per hit). Dealing and taking damage fills the gold [b]SUPER[/b] gauge: when full, press [b]I[/b] for a screen-wide OVERDRIVE beam. Guarding barely helps against it: jump over it!":
		"連續命中會打出[b]連段[/b]（每段 +5% 傷害）。打人和被打都會累積金色的[b]必殺[/b]量表，滿了按 [b]I[/b] 放出橫跨全場的 OVERDRIVE 光束。防禦幾乎擋不住：要跳過去！",
	# ---- 新手教學 / 訓練場 / 工坊建議 ----
	"How to Play": "新手教學",
	"New here? How to Play": "第一次玩？先看新手教學",
	"Prev": "上一頁",
	"Next": "下一頁",
	"Training Ground": "訓練場",
	"Training Bot": "Training Bot",
	"Practice Zapper": "Practice Zapper",
	"TRAINING": "訓練項目",
	"Nice!": "很好！",
	"Training complete!": "訓練完成！",
	"Start Stage 1": "開始第 1 關",
	"Move left and right: A / D or Arrow keys": "左右移動：A / D 或方向鍵",
	"Move left and right: < >": "左右移動：< >",
	"Jump: W / Up / Space": "跳躍：W / 上 / 空白鍵",
	"Jump: JUMP": "跳躍：按「跳」",
	"Double jump: press jump again in mid-air": "二段跳：在空中再按一次跳",
	"Double jump: press JUMP again in mid-air": "二段跳：在空中再按一次「跳」",
	"Stand on a platform, then press S / Down to drop through": "站上平台，按 S / 下 穿過平台落下",
	"Stand on a platform, then press v to drop through": "站上平台，按 v 穿過平台落下",
	"Fire weapon 1: J": "發射武器 1：J",
	"Fire weapon 1: W1": "發射武器 1：W1",
	"Fire weapon 2: K": "發射武器 2：K",
	"Fire weapon 2: W2": "發射武器 2：W2",
	"Stand on the floor and hold L to guard the bot's shot": "站在地面，按住 L 擋下假人的電弧",
	"Stand on the floor and hold GUARD to block the bot's shot": "站在地面，按住「防禦」擋下假人的電弧",
	"Now knock out the Training Bot!": "最後：把 Training Bot 打倒！",
	"1. The idea": "1. 遊戲概念",
	"Every weapon is a small [b]circuit[/b]: batteries push electricity through parts, and the output device turns it into an attack.":
		"每把武器都是一個小[b]電路[/b]：電池把電「推」過元件，最後由輸出裝置變成攻擊。",
	"A stronger circuit hits harder. A circuit that is [color=#ff6b6b]too strong burns YOU[/color].":
		"電路越強，打得越痛；但[color=#ff6b6b]太強的電路會燒到自己[/color]。",
	"You build two weapons in the Workshop, then fight with them in real time.":
		"在工坊組好兩把武器，再帶進即時對戰。",
	"2. Electricity is like water in a pipe": "2. 把電想成水管裡的水",
	"[color=#7bd389][b]Voltage V[/b][/color] = water pressure. Batteries add pressure: 9V + 9V = 18V.":
		"[color=#7bd389][b]電壓 V[/b][/color] ＝ 水壓。電池提供壓力，串越多壓力越大：9V + 9V = 18V。",
	"[color=#c9b79c][b]Resistance R[/b][/color] = a narrow pipe. Resistors slow the flow. Every circuit already has 2 Ω inside.":
		"[color=#c9b79c][b]電阻 R[/b][/color] ＝ 變細的水管。電阻讓水流變小；每個電路本身就有 2 Ω 內阻。",
	"[color=#7dfcff][b]Current I[/b][/color] = how much flows:  [b]I = V ÷ R[/b]. More pressure or a wider pipe = more flow.":
		"[color=#7dfcff][b]電流 I[/b][/color] ＝ 流過的水量：[b]I = V ÷ R[/b]。壓力越大、水管越粗，水量越多。",
	"[color=#ffd23f][b]Damage[/b][/color] grows with current x current: double the current = about 4x the damage.":
		"[color=#ffd23f][b]傷害[/b][/color]跟「電流 × 電流」成正比：電流變 2 倍，傷害約變 4 倍。",
	"Voltage = pressure": "電壓 ＝ 水壓",
	"Resistor = narrow pipe": "電阻 ＝ 細水管",
	"Current = flow": "電流 ＝ 水量",
	"3. Strong vs. overload": "3. 夠強 vs. 過載",
	"Each circuit has a [b]current limit (6 A)[/b]. Go over it and every shot [color=#ff6b6b]backfires and hurts you[/color].":
		"每個電路有[b]電流上限（6 A）[/b]。超過就是過載，每發都會[color=#ff6b6b]反噬、扣自己的血[/color]。",
	"Fixes: a [b]resistor[/b] (less current, less damage), a [b]heatsink[/b] (raises the limit) or a [b]fuse[/b] (caps the current).":
		"解法：加[b]電阻[/b]（電流變小、傷害也變小）、加[b]散熱片[/b]（提高上限）或加[b]保險絲[/b]（把電流卡在上限）。",
	"OVERLOAD: -%d HP to you per shot": "過載：每發扣自己 %d HP",
	"Safe": "安全",
	"4. Special parts": "4. 特殊元件",
	"New parts unlock as you clear stages.": "過關會解鎖新元件。",
	"5. Output devices: how the weapon hits": "5. 輸出裝置：武器怎麼打",
	"unlocks after stage %d": "第 %d 關後解鎖",
	"Pick one output device per weapon in the Workshop. The same circuit hits differently with each.":
		"在工坊替每把武器選一種輸出裝置。同一個電路，換裝置打法就不同。",
	"6. Controls": "6. 操作",
	"[b]Move[/b]  A / D or Arrow keys        [b]Jump[/b]  W / Up / Space (press again in mid-air to double jump)":
		"[b]移動[/b]  A / D 或方向鍵        [b]跳躍[/b]  W / 上 / 空白鍵（空中再按一次＝二段跳）",
	"[b]Drop through a platform[/b]  S / Down        [b]Fire[/b]  J = weapon 1,  K = weapon 2":
		"[b]穿過平台落下[/b]  S / 下        [b]攻擊[/b]  J = 武器 1，K = 武器 2",
	"[b]Guard[/b]  hold L: takes 60% less damage, but drains energy and slows you down":
		"[b]防禦[/b]  按住 L：傷害減少 60%，但會持續耗能量、移動變慢",
	"Gamepads work too. On phones, use the on-screen buttons.": "也支援手把；手機上用螢幕按鈕。",
	"Every shot costs [color=#7dfcff]energy[/color] (blue bar). It refills by itself over time.":
		"每次攻擊都要消耗[color=#7dfcff]能量[/color]（藍色條），能量會隨時間自動回復。",
	"7. Tips": "7. 小技巧",
	"The Workshop tells you in plain words when a circuit overloads and how to fix it.":
		"工坊會用白話告訴你電路有沒有過載、該怎麼改。",
	"Watch the enemy's wind-up: a baton or coil flashes just before it hits. Guard or step away.":
		"注意對手的前搖：電擊棒和線圈出手前會先蓄力，看到就防禦或退開。",
	"A [b]diode[/b] pierces guard, so don't just hold guard against it.":
		"[b]二極體[/b]武器能貫穿防禦，別只靠擋。",
	"Mines can be jumped over. Arc pillars flicker before they fire: get out of the way.":
		"地雷可以跳過去；高壓電弧柱放電前會閃爍，記得躲開。",
	"Win a stage to unlock new parts and output devices.": "贏下關卡可以解鎖新元件與輸出裝置。",
	"Ready? Try everything in the [b]Training Ground[/b].": "準備好了？到[b]訓練場[/b]實際練一次。",
	"Tip:": "建議：",
	"JUMP!": "跳！",
	"JUMP or change level!": "跳起來或換一層平台！",
	"MOVE between the pillars!": "走到柱子之間！",
	"Bosses have a signature move marked with [b]![/b]. They stand still while charging: dodge it, then hit back.":
		"Boss 有專屬大招，出招前頭上會出現 [b]![/b]。蓄力時 Boss 站著不動：先閃開，再趁機反擊。",
	"No battery = no push = no current. Add a battery first.": "沒有電池＝沒有推力＝沒有電流。先放一顆電池。",
	"Too many parts or points. Remove something (tap a part in the circuit).": "元件或點數超過上限。點電路圖上的元件把它拿掉。",
	"Too much current: every shot burns you. Add a resistor (less current), a heatsink (higher limit) or a fuse (caps it).":
		"電流太大：每發都會燒到自己。加電阻（降電流）、散熱片（提高上限）或保險絲（卡住電流）。",
	"The fuse keeps you safe, but voltage above the limit is wasted. Fewer batteries may cost less.":
		"保險絲保護了你，但超過上限的電壓都浪費了；少放一顆電池可以省點數。",
	"Lots of headroom. Add a battery or remove a resistor for more current = much more damage.":
		"離上限還很遠。加電池或拿掉電阻，電流變大＝傷害大很多。",
	"Close to the limit without overloading. Strong and safe!": "接近上限但沒有過載，又強又安全！",
	"Safe. A little more current would still fit under the limit.": "安全。還可以再多一點電流而不過載。",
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

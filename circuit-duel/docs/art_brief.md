# Circuit Duel 美術規格（試做一關）

## 已決定
- 風格：日系動漫賽璐璐（使用者選定的「A」）。乾淨深色描邊、兩階陰影、高飽和，角色與背景明暗對比強。
- 只參考動作遊戲的玩法，角色與畫面一律原創，不模仿任何現有遊戲。
- 動畫方式：SpriteCook 由設定圖直接產生逐格動畫（已用 Volt 揮刀驗證，角色一致性良好）。
- 素材必須無浮水印、可商用。OpenArt 免費方案的圖有浮水印，只能當風格參考。
- 花費點數前先列張數與估價，取得使用者同意。

## 角色
| 角色 | 外型 |
|---|---|
| Volt（主角） | 少年工程師，凌亂短藍綠髮，白 + 藍綠機械外套，深灰工作褲，背發光電池，大型機械護手，青色電能刃 |
| Coil Knight（對手，第 2 關） | 少女，橘色長辮，黑 + 橘線圈護甲，銅線圈護肩與護腕，黑色機械靴 |

對手設計取自風格圖 A，尚未由使用者確認對應到哪一關。

## 每個角色的姿勢（一律面向右、去背 PNG、腳底對齊同一基準線）
idle、run x2、jump、fall、dash、guard、hurt、airborne（被打飛）、down（倒地）、
g1、g2、g3、g4、up（挑飛）、a1、a2、a3、shoot、super、win

## 場景（PCB Lab）
背景遠景（電容、電阻、窗光，模糊）、地板（綠色電路板 + 銅線）、平台（微晶片造型）、頭像 x2、血條外框

## 遊戲內尺寸與接點
- 畫面 1280x720；受擊框 36x84，原點在腳底中央；目前角色顯示高度約 110 px，鏡頭最多放大 1.4 倍。
- 角色繪圖：`scripts/arena/fighter.gd` 的 `_draw()`、`scripts/arena/fighter_art.gd`
- 近戰招式表：`scripts/arena/melee.gd`（招式 id 與上面姿勢同名）
- 場景：`scripts/arena/arena_layouts.gd`、`scripts/arena/stage3d.gd`

## 順序
1. Volt 設定圖一張 → 使用者確認
2. Volt 的 idle、run、g1–g4 接進遊戲 → 使用者試玩
3. 補齊其餘姿勢、對手、場景與介面

## 製作紀錄（SpriteCook）
原圖在 `art_src/volt/`（`.gdignore`，不會打包進遊戲）。
- `design.png`：gpt-image-2.5-sunburst、medium、1K、透明背景，8 點。asset `70146df0-aabc-4fe2-b31a-8965e285afcb`
- `anim_base.png`：設定圖縮小加留白（避免揮刀出框），之後所有動畫都從這張產生。asset `7e12525e-d356-441b-b783-86163b11f7f3`
- `slash_16x640.png`：frame-engine-v1.1、16 格、每格 640x640，20 點。可用格：3、5、6、7、8、12–15；揮刀中段（6→7）缺過渡，由程式刀光補上。
- `idle_12x640.png`：待機 12 格，20 點，全部可用。asset `3be39472-5f29-4595-8d2a-dca0f4601173`
- `run_24x640.png`：跑步 24 格，20 點，取第 9–21 格為一個循環。光刃破裂，由 `tools/build_sprites.py` 抹掉（設定：跑步時光刃收起）。asset `13859c9e-9f37-414c-87c9-d6420cce43ac`

經驗：快速動作的動畫**不要讓角色拿著發光武器**，去背會讓光刃破裂；之後的跑步/跳躍應該用沒有光刃的底圖來產生。

遊戲內對應（`scripts/arena/sprite_art.gd`）：待機、跑步、揮刀用專屬動畫；跳躍、下落、衝刺借用跑步格；受擊、擊飛、倒地、持槍借用揮刀格，尚待補專屬圖。
重建圖集：`python3 tools/build_sprites.py`，再 `godot --headless --path . --import`。檢查：`tests/sprite_shots.tscn`。

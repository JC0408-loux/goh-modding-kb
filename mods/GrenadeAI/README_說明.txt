GrenadeAI v0.1 — 步兵更常丟手榴彈、丟得更聰明
=================================================
適用遊戲版本：1.067（build.ps1 會檢查每個修改點，遊戲更新後若檔案變動會直接報錯而不會做出壞檔）。
與 SquadAI 互不衝突，可以同時啟用（修改的是完全不同的檔案）。

【安裝】
1. 把 mod\GrenadeAI 整個資料夾複製到 遊戲\mods\
2. 遊戲選項 → Mods 啟用 GrenadeAI → 重啟遊戲。
3. 出問題：刪掉資料夾，或用 -no_mods 啟動。

【改了什麼】（每個修改點在檔案裡都有 "; GrenadeAI" 註解，旁邊寫原值）

1. set/target/ammo.set  ── 丟不丟的「判斷核心」
   引擎對每一類目標有一張「武器優先順序表」，從上往下找第一個「在射程內」的武器就用它。
   原版：目標在掩體 (human in_cover) 時手榴彈排第二（所以原本只對掩體後的敵人丟）；
         目標在空曠地 (human) 或草叢 (human in_bush) 時手榴彈排在步槍之後，而步槍永遠在射程內
         → 原版 AI 幾乎不對空曠地的敵人丟手榴彈。
   現在：三類目標都把破片手榴彈排到最前面。敵人只要進到投擲範圍（約 22~25 m）就先丟雷再開槍。
   （沒改菸霧彈：引擎的這張表沒有菸霧彈條目，AI 原生不會自己丟菸霧，那是 SquadAI 腳本在做的事。）

2. set/difficulty/*.dl  ── 兩顆之間的間隔（頻率）
   grenade_timeout 是「丟完一顆到下一顆」的倍率。原版玩家 0.50。
   現在：玩家與友軍 0.25（快一倍）；敵軍維持原版（easy 難度敵人仍是 1.5，較少丟）。
   多人 multiplayer.dl 沒有分陣營，整體 0.50 → 0.35。

3. set/stuff/grenade/  ── 投擲距離 +3 m
   破片手榴彈 20.7→23.7 m、觸發型 19.7→22.7 m、M24/RGD-33 24.7→27.7 m。
   範圍大一點 = 更多敵人落在「可以丟」的判定內。反坦克手榴彈、菸霧彈沒動。

4. set/stuff/thrower.hand  ── 自傷防護（判斷）
   加上 {minRange 6}：不對 6 m 內的敵人丟（F1 手榴彈 4 m 內是全傷害）。
   原版沒有這個下限，AI 會對 3 m 的敵人丟雷把自己炸傷。
   ※ 這個鍵在同引擎的 thrower_v 裡有用到所以語法一定合法，但對 AI 選擇的實際效果需要你實測。
     如果發現玩家手動丟近距離丟不出去、或有怪現象，用 build.ps1 -NoMinRange 重建。

5. properties/human.ext  ── AI 大腦常數（判斷）
   bomb/detect_grenades 5→8 m   士兵更早發現落在旁邊的手榴彈（趴下/躲/丟回去）
   bomb/detect_explosives 7→9 m
   weapon/change_time 5→3 s     AI 換武器（步槍↔手榴彈）的鎖定時間縮短，丟完更快回去開槍
   ※ 這份影響「所有人類」包含敵軍。要只留給自己人就用 -NoBrain。

【建議測試方式】
- 開一場 Conquest，派一班步兵守在掩體，等敵人靠近到 20 m 左右，看是否比原版明顯更早、更頻繁丟雷。
- 注意有沒有：自己人被自己的雷炸到；手榴彈一下全丟光；玩家手動丟雷丟不出去。
- 任何錯誤對話框請截圖。

【可調參數】（都在 src\build.ps1 開頭的 param 區）
  -PlayerGrenadeTimeout 0.25   -MpGrenadeTimeout 0.35   -RangeBonus 3
  -MinRange 6   -DetectGrenades 8   -DetectExplosives 9   -WeaponChangeTime 3
  -NoMinRange / -NoRange / -NoBrain  關掉整組修改
重建：在 PowerShell 執行  src\build.ps1  （會先刪掉舊的 mod\GrenadeAI 再產生新的）

【引擎事實（已從 exe 字串與原始檔確認）】
- ammo.set 支援的旗標只有：enable_for_ai / enable_for_user / enable_for_human_user / check_grenade /
  ready_for_shot / charging。沒有「機率」或「距離」旗標，頻率只能靠排序 + grenade_timeout + 射程。
- check_grenade = 「只對掩體內目標丟且不自傷」，對空曠地目標會變成永遠不丟，所以沒用在 human 類。
- 人類大腦可調常數只有：bomb/detect_explosives、bomb/detect_grenades、bomb/danger_zone、
  fight/distance、weapon/change_time，加上 Properties 的 advance_ratio / retreat_ratio。
- 引擎內建 eAvoidGrenade::ThrowGrenadeBack：士兵發現手榴彈時可能把它丟回去，detect_grenades 越大越早觸發。
- Lua BotApi 沒有任何丟手榴彈指令；任務腳本能用 inventory take + actor_fire 強制丟（SquadAI 的菸霧就是這樣）。

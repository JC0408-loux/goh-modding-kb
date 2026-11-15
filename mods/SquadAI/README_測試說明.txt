SquadAI v0.3 測試說明
====================

【有兩個版本，一次只能啟用一個】
  mod\SquadAI_debug  先測這個：畫面上會跳出 "AIMOD ..." 訊息，用來看哪一步沒動。
  mod\SquadAI        正式版：沒有訊息。

【安裝】
1. 刪除 遊戲\mods\ 裡舊的 SquadAI
2. 複製 SquadAI_debug (或 SquadAI) 整個資料夾到 遊戲\mods\
3. 遊戲選項只啟用其中一個，重啟。
出問題：刪掉資料夾，或用 -no_mods 啟動。

【開關】場上任一玩家士兵背包有望遠鏡 (指揮官) = AI 開。

【v0.3 新增】
- 遇到砲擊 (旗幟 900 公尺內有爆炸)：附近士兵就近找掩體、趴下 9 秒，再站起來。
- 玩家直接操控的士兵 (ignore_captured_by_user 1) 不會被 AI 命令。
- 除錯版訊息：
    "cycle start"                 AI 迴圈有在跑
    "flag N NEEDS CAPTURE / held by us"   旗幟判斷 (若全部都是 held by us，代表旗幟歸屬判斷有問題)
    "rank R soldiers sent to flag N"      有士兵被分配去某旗幟
    "rank R soldiers holding a flag..."   有士兵在旗幟區域掩體
    "AI MODE ON"                  望遠鏡開關有偵測到
    "shelling near flag N"        砲擊反應觸發
  任何一種都沒出現，或地圖載入失敗，都請回報，這就是最重要的線索。

【log】Documents\my games\gates of hell\log\game.log 存在但是 0 位元組，遊戲沒有寫入，沒辦法用。

【已知限制】
- 引擎不能讓腳本知道「士兵正在執行玩家下的移動命令」，所以每輪 AI 命令仍可能蓋掉你的命令。
- "message" 指令和 "explosion" 訊號名稱都是依手冊推測的。

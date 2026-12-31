scoreboard players add @s mpost_beat 1
execute if score @s mpost_beat matches 16777216.. run scoreboard players set @s mpost_beat 0
scoreboard players operation #r mpost_beat = @s mpost_beat
scoreboard players operation #g mpost_beat = @s mpost_beat
scoreboard players operation #b mpost_beat = @s mpost_beat
scoreboard players operation #b mpost_beat %= #mod mpost_beat
scoreboard players operation #g mpost_beat /= #mod mpost_beat
scoreboard players operation #r mpost_beat /= #mod mpost_beat
scoreboard players operation #r mpost_beat /= #mod mpost_beat
scoreboard players operation #g mpost_beat %= #mod mpost_beat
execute store result storage mpost:heartbeat index int 1 run scoreboard players get #r mpost_beat
function mpost:heartbeat/r with storage mpost:heartbeat
execute store result storage mpost:heartbeat index int 1 run scoreboard players get #g mpost_beat
function mpost:heartbeat/g with storage mpost:heartbeat
execute store result storage mpost:heartbeat index int 1 run scoreboard players get #b mpost_beat
function mpost:heartbeat/b with storage mpost:heartbeat
function mpost:heartbeat/render with storage mpost:heartbeat

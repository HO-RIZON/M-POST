# Run as the test player. Registration order determines the current PIDs.
function mpost:stop
posteffect remove @s mpost:halt
posteffect remove @s minecraft:end_of_frame
scoreboard objectives add mpost_session dummy
scoreboard players add @s mpost_session 1
execute if score @s mpost_session matches 2.. run scoreboard players set @s mpost_session 0
execute if score @s mpost_session matches 0 run posteffect add @s mpost:begin
execute if score @s mpost_session matches 1 run posteffect add @s mpost:begin_alt
posteffect add @s mpost:sender
posteffect add @s mpost:receiver
posteffect add @s mpost:status
posteffect add @s mpost:seal
posteffect add @s minecraft:end_of_frame

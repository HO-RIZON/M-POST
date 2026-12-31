function mpost_vitals:teardown
posteffect remove @s mpost:halt
posteffect remove @s minecraft:end_of_frame
scoreboard players add @s mpost_session 1
execute if score @s mpost_session matches 2.. run scoreboard players set @s mpost_session 0
execute if score @s mpost_session matches 0 run posteffect add @s mpost:begin
execute if score @s mpost_session matches 1 run posteffect add @s mpost:begin_alt
posteffect add @s mpost:corner_cmd_sender_slot_0
posteffect add @s mpost:receiver
posteffect add @s mpost:seal
posteffect add @s minecraft:end_of_frame
tag @s add mv_active
scoreboard players set @s mv_seq 0
scoreboard players set @s mv_delay 4
function mpost_vitals:sample

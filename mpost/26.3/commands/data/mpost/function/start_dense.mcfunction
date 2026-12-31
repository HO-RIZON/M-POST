# Run as the test player. Registration order determines the current PIDs.
function mpost:stop
posteffect remove @s mpost:halt
posteffect remove @s minecraft:end_of_frame
scoreboard objectives add mpost_session dummy
scoreboard players add @s mpost_session 1
execute if score @s mpost_session matches 2.. run scoreboard players set @s mpost_session 0
execute if score @s mpost_session matches 0 run posteffect add @s mpost:begin
execute if score @s mpost_session matches 1 run posteffect add @s mpost:begin_alt
posteffect add @s mpost:control
posteffect add @s mpost:dense_sender
posteffect add @s mpost:dense_sender_b
posteffect add @s mpost:receiver
posteffect add @s mpost:status
posteffect add @s mpost:seal
posteffect add @s minecraft:end_of_frame
execute anchored eyes positioned ^0.53 ^ ^7 run summon minecraft:text_display ~ ~ ~ {Tags:["mpost_fixture","mpost_dense"],billboard:"center",brightness:{block:15,sky:15},shadow:1b,see_through:1b,background:-15663104,line_width:1000}
function mpost:display/aux
execute anchored eyes positioned ^-0.53 ^ ^7 run tp @e[type=minecraft:text_display,tag=mpost_fixture,tag=mpost_data_b,limit=1] ~ ~ ~
function mpost:display/dense
function mpost:display/dense_b

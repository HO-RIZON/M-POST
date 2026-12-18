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
posteffect add @s mpost:cmd_sender
posteffect add @s mpost:cmd_sender_b
posteffect add @s mpost:receiver
posteffect add @s mpost:status
posteffect add @s mpost:seal
posteffect add @s minecraft:end_of_frame
execute anchored eyes positioned ^0.16 ^ ^2.5 run summon minecraft:text_display ~ ~ ~ {Tags:["mpost_fixture","mpost_data"],billboard:"center",brightness:{block:15,sky:15},shadow:1b,see_through:1b}
function mpost:display/aux
function mpost:display/first
function mpost:display/first_b

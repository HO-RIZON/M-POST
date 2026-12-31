tag @s add mpost_display_test
scoreboard objectives add mpost_demand dummy
scoreboard objectives add mpost_applied dummy
scoreboard players set @s mpost_demand 1
scoreboard players set @s mpost_applied 1
execute anchored eyes positioned ^ ^0.29 ^2.5 run summon minecraft:text_display ~ ~ ~ {Tags:["mpost_fixture","mpost_control"],billboard:"center",brightness:{block:15,sky:15},shadow:1b,see_through:1b,background:-15663104,text:{text:""}}
execute anchored eyes positioned ^-0.16 ^ ^2.5 run summon minecraft:text_display ~ ~ ~ {Tags:["mpost_fixture","mpost_data_b"],billboard:"center",brightness:{block:15,sky:15},shadow:1b,see_through:1b,background:-15663104,line_width:1000,text:{text:""}}
function mpost:display/control_open

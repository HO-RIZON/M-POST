# Input: number of registers needed in channel 17, held by this test player.
# A request above the two reserved registers leaves current entities untouched.
execute if score @s mpost_demand matches 3.. run tellraw @s {text:"M-POST: channel 17 has two reserved registers",color:"yellow"}
execute if score @s mpost_demand matches 2 run function mpost:display/overflow
execute if score @s mpost_demand matches 0..1 run kill @e[type=minecraft:text_display,tag=mpost_fixture,tag=mpost_extra]
scoreboard players operation @s mpost_applied = @s mpost_demand

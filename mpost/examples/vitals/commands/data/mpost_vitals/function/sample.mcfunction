execute if score @s mv_seq matches 65535 run return run function mpost_vitals:restart
scoreboard players set @s mv_delay 4
scoreboard players add @s mv_seq 1
# Game values are mapped to unsigned 16-bit hundredths and an unsigned food byte.
scoreboard players set #health mv_data 0
scoreboard players set #max mv_data 1
scoreboard players set #food mv_data 20
execute store result score #health mv_data run data get entity @s Health 100
execute store result score #max mv_data run attribute @s minecraft:max_health get 100
execute store result score #food mv_data run data get entity @s foodLevel
execute if score #health mv_data matches ..-1 run scoreboard players set #health mv_data 0
execute if score #health mv_data matches 65536.. run scoreboard players set #health mv_data 65535
execute if score #max mv_data matches ..0 run scoreboard players set #max mv_data 1
execute if score #max mv_data matches 65536.. run scoreboard players set #max mv_data 65535
execute if score #food mv_data matches ..-1 run scoreboard players set #food mv_data 0
execute if score #food mv_data matches 21.. run scoreboard players set #food mv_data 20
function mpost_vitals:encode/packet
execute unless entity @e[type=minecraft:text_display,tag=mpost_corner_0] run function mpost:corner/slot_0
function mpost_vitals:encode/display with storage mpost_vitals:wire fields

execute unless entity @e[type=minecraft:text_display,tag=mpost_corner_0] run function mpost_vitals:sample
execute anchored eyes positioned ^ ^ ^3 run teleport @e[type=minecraft:text_display,tag=mpost_corner_0,limit=1] ~ ~ ~
scoreboard players remove @s mv_delay 1
execute if score @s mv_delay matches ..0 if score @s mv_seq matches 65535 run return run function mpost_vitals:restart
execute if score @s mv_delay matches ..0 run function mpost_vitals:sample

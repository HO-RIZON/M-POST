# One additional register is reserved in the fixture channel.
execute unless entity @e[type=minecraft:text_display,tag=mpost_fixture,tag=mpost_extra] anchored eyes positioned ^0.16 ^ ^2.5 run summon minecraft:text_display ~ ~ ~ {Tags:["mpost_fixture","mpost_extra"],billboard:"center",brightness:{block:15,sky:15},shadow:1b,see_through:1b,background:-15663103}

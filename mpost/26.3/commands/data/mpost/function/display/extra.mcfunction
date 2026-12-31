scoreboard players set @s mpost_demand 2
function mpost:display/reserve
data merge entity @e[type=minecraft:text_display,tag=mpost_fixture,tag=mpost_data,limit=1] {text:{text:""},background:0}
data merge entity @e[type=minecraft:text_display,tag=mpost_fixture,tag=mpost_extra,limit=1] {background:-15663103,text:{"text":"","extra":[{"text":"","font":"mpost:dot","color":"#fb13ad","shadow_color":-10927107},{"text":"","font":"mpost:dot","color":"#25ef77","shadow_color":-15530729},{"text":"","font":"mpost:dot","color":"#01ff00","shadow_color":-8355842},{"text":"","font":"mpost:dot","color":"#000003","shadow_color":-15530729},{"text":"","font":"mpost:dot","color":"#0a50af","shadow_color":-15530729}]}}

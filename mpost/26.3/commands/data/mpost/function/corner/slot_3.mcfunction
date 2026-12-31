execute unless entity @e[type=minecraft:text_display,tag=mpost_corner_3] anchored eyes positioned ^ ^ ^3 run summon minecraft:text_display ~ ~ ~ {Tags:["mpost_fixture","mpost_corner_3"],billboard:"center",background:0,brightness:{block:15,sky:15},shadow:1b,see_through:1b,line_width:1000}
data modify storage mpost:fixture corner set value {text:"",font:"mpost:corner",extra:[]}
data modify storage mpost:fixture corner.extra append value {"text":"","color":"#fb13ad","shadow_color":-2141633539}
data modify storage mpost:fixture corner.extra append value {"text":"","color":"#25ef77","shadow_color":-2146237161}
data modify storage mpost:fixture corner.extra append value {"text":"","color":"#1a7cfc","shadow_color":-2131000572}
data modify storage mpost:fixture corner.extra append value {"text":"","color":"#000001","shadow_color":-2146237161}
data modify storage mpost:fixture corner.extra append value {"text":"","color":"#ed292a","shadow_color":-2146237161}
data modify storage mpost:fixture corner.extra append value {"text":"","color":"#110001","shadow_color":-2146237161}
data modify entity @e[type=minecraft:text_display,tag=mpost_corner_3,limit=1] text set from storage mpost:fixture corner
data remove storage mpost:fixture corner

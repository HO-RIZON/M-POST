execute unless entity @e[type=minecraft:text_display,tag=mpost_corner_6] anchored eyes positioned ^ ^ ^3 run summon minecraft:text_display ~ ~ ~ {Tags:["mpost_fixture","mpost_corner_6"],billboard:"center",background:0,brightness:{block:15,sky:15},shadow:1b,see_through:1b,line_width:1000}
data modify storage mpost:fixture corner set value {text:"",font:"mpost:corner",extra:[]}
data modify storage mpost:fixture corner.extra append value {"text":"","color":"#fb13ad","shadow_color":-2141633539}
data modify storage mpost:fixture corner.extra append value {"text":"","color":"#25ef77","shadow_color":-2146237161}
data modify storage mpost:fixture corner.extra append value {"text":"","color":"#1d79f9","shadow_color":-2131196409}
data modify storage mpost:fixture corner.extra append value {"text":"","color":"#000001","shadow_color":-2146237161}
data modify storage mpost:fixture corner.extra append value {"text":"","color":"#ec2f2d","shadow_color":-2146237161}
data modify storage mpost:fixture corner.extra append value {"text":"","color":"#120000","shadow_color":-2146237161}
data modify entity @e[type=minecraft:text_display,tag=mpost_corner_6,limit=1] text set from storage mpost:fixture corner
data remove storage mpost:fixture corner

execute unless entity @e[type=minecraft:text_display,tag=mpost_corner_11] anchored eyes positioned ^ ^ ^3 run summon minecraft:text_display ~ ~ ~ {Tags:["mpost_fixture","mpost_corner_11"],billboard:"center",background:0,brightness:{block:15,sky:15},shadow:1b,see_through:1b,line_width:1000}
data modify storage mpost:fixture corner set value {text:"",font:"mpost:corner",extra:[]}
data modify storage mpost:fixture corner.extra append value {"text":"","color":"#ef5b1d","shadow_color":-2142687779}
data modify storage mpost:fixture corner.extra append value {"text":"","color":"#9dd33d","shadow_color":-2146237161}
data modify storage mpost:fixture corner.extra append value {"text":"","color":"#4d5003","shadow_color":-2143071231}
data modify storage mpost:fixture corner.extra append value {"text":"","color":"#000001","shadow_color":-2146237161}
data modify storage mpost:fixture corner.extra append value {"text":"","color":"#6e006d","shadow_color":-2146237161}
data modify storage mpost:fixture corner.extra append value {"text":"","color":"#120001","shadow_color":-2146237161}
data modify entity @e[type=minecraft:text_display,tag=mpost_corner_11,limit=1] text set from storage mpost:fixture corner
data remove storage mpost:fixture corner

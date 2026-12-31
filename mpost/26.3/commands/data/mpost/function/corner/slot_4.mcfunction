execute unless entity @e[type=minecraft:text_display,tag=mpost_corner_4] anchored eyes positioned ^ ^ ^3 run summon minecraft:text_display ~ ~ ~ {Tags:["mpost_fixture","mpost_corner_4"],billboard:"center",background:0,brightness:{block:15,sky:15},shadow:1b,see_through:1b,line_width:1000}
data modify storage mpost:fixture corner set value {text:"",font:"mpost:corner",extra:[]}
data modify storage mpost:fixture corner.extra append value {"text":"","color":"#e94797","shadow_color":-2134414027}
data modify storage mpost:fixture corner.extra append value {"text":"","color":"#1fc1f9","shadow_color":-2146237161}
data modify storage mpost:fixture corner.extra append value {"text":"","color":"#1b7bfb","shadow_color":-2131065851}
data modify storage mpost:fixture corner.extra append value {"text":"","color":"#000001","shadow_color":-2146237161}
data modify storage mpost:fixture corner.extra append value {"text":"","color":"#eb2f2c","shadow_color":-2146237161}
data modify storage mpost:fixture corner.extra append value {"text":"","color":"#110001","shadow_color":-2146237161}
data modify entity @e[type=minecraft:text_display,tag=mpost_corner_4,limit=1] text set from storage mpost:fixture corner
data remove storage mpost:fixture corner

"""Install a finite 40-tick Display stimulus into an isolated QA data pack only."""
from pathlib import Path
import json

def install(pack):
    functions = pack / "data/mpost_qa/function"
    functions.mkdir(parents=True, exist_ok=True)
    tags = pack / "data/minecraft/tags/function"
    tags.mkdir(parents=True, exist_ok=True)
    (tags / "tick.json").write_text('{"values":["mpost_qa:tick"]}\n')
    prepare = ["scoreboard objectives add mpost_burst dummy",
               "data modify storage mpost_qa:stimulus values set value []"]
    for seq in range(2, 42):
        text, shade, ident = bytes((0,127,255)),bytes((254,128,1)),bytes((17,0,0))
        counter = seq.to_bytes(3,"big")
        check = bytes(a^shade[(i+1)%3]^counter[i]^ident[i]^k
                      for i,(a,k) in enumerate(zip(text,(101,81,45))))
        inks = [bytes((251,19,173)),bytes((37,239,119)),text,counter,check]
        shadows = [bytes((89,67,253)),bytes((19,5,23)),shade,bytes((19,5,23)),bytes((19,5,23))]
        glyphs = [{"text":"\ue000","color":"#"+fg.hex(),
                   "shadow_color":int.from_bytes(b"\xff"+sh,"big",signed=True)}
                  for fg,sh in zip(inks,shadows)]
        component = {"text":"","font":"mpost:dot","extra":glyphs}
        prepare.append("data modify storage mpost_qa:stimulus values append value "+
                       json.dumps(component,ensure_ascii=False,separators=(",",":")))
    prepare.append("scoreboard players set @s mpost_burst 0")
    (functions / "burst.mcfunction").write_text("\n".join(prepare)+"\n")
    (functions / "tick.mcfunction").write_text(
        "execute as @a[tag=mpost_qa_fixed] at @s run tp @s 0.5 219 0.5 0 0\n"
        "execute as @a[scores={mpost_burst=0..39}] run function mpost_qa:advance\n")
    (functions / "advance.mcfunction").write_text(
        "execute store result storage mpost_qa:stimulus index int 1 run scoreboard players get @s mpost_burst\n"
        "function mpost_qa:send with storage mpost_qa:stimulus\n"
        "scoreboard players add @s mpost_burst 1\n")
    (functions / "send.mcfunction").write_text(
        "$data modify entity @e[type=minecraft:text_display,tag=mpost_fixture,tag=mpost_data,limit=1] "
        "text set from storage mpost_qa:stimulus values[$(index)]\n")

"""Create the original 512-dot test atlas and a reproducible 3 KiB CMD packet."""
import json
from pathlib import Path
import struct
import zlib

ROOT=Path(__file__).resolve().parent
CELL=40
COLUMNS=16
MARKERS=[(251,19,173),(37,239,119),(89,67,253)]
HEADER=[(0,0),(32,0),(0,32),(8,0),(12,0)]

def fixture(index):
    return bytes((index & 255, (index*13+127)&255, (index*41+1)&255,
                  (255-index)&255, (index*5+128)&255, (index*17+254)&255))

def checksum(data):
    value=2166136261
    for byte in data:
        value=((value^byte)*16777619)&0xffffffff
    return value

def chunk(kind,data):
    return struct.pack(">I",len(data))+kind+data+struct.pack(">I",zlib.crc32(kind+data)&0xffffffff)

def build():
    points=[(4+2*(i%16),4+i//16) for i in range(512)]+HEADER
    rows=(len(points)+COLUMNS-1)//COLUMNS
    width,height=COLUMNS*CELL,rows*CELL
    # White with transparent background. Minecraft derives advances from the last opaque pixel.
    bitmap=bytearray(width*height*4)
    for i,(x,y) in enumerate(points):
        pos=((i//COLUMNS*CELL+y)*width+i%COLUMNS*CELL+x)*4
        bitmap[pos:pos+4]=b"\xff"*4
    pixels=b"".join(b"\0"+bitmap[y*width*4:(y+1)*width*4] for y in range(height))
    root=ROOT/"runtime/assets/mpost"
    (root/"textures/font/dense.png").write_bytes(b"\x89PNG\r\n\x1a\n"+
        chunk(b"IHDR",struct.pack(">IIBBBBB",width,height,8,6,0,0,0))+
        chunk(b"IDAT",zlib.compress(pixels,9))+chunk(b"IEND",b""))
    glyph=lambda i:chr(0xe000+i)
    reverse=lambda x:chr(0xe300+x)
    grid=["".join(glyph(i) if i<len(points) else "\0" for i in range(row*COLUMNS,(row+1)*COLUMNS))
          for row in range(rows)]
    advances={reverse(x):-(x+2) for x,y in points}
    advances[chr(0xe340)]=40
    font={"providers":[{"type":"space","advances":advances},
                       {"type":"bitmap","file":"mpost:font/dense.png","height":CELL,"ascent":20,"chars":grid}]}
    (root/"font/dense.json").write_text(json.dumps(font,indent=2)+"\n")
    for second_lane in (False,True):
        mask=0x5a if second_lane else 0
        payload=bytes(value^mask for i in range(512) for value in fixture(i))
        crc=checksum(payload).to_bytes(4,"little")
        colors=[(payload[i:i+3],payload[i+3:i+6]) for i in range(0,len(payload),6)]
        colors += [(bytes(mark),bytes((19,5,23))) for mark in ([(233,71,151),(31,193,249),(199,109,53)] if second_lane else MARKERS)]
        colors += [(bytes((0,0,1)),bytes((19,5,23))),(crc[:3],bytes((crc[3],81,45)))]
        parts=[]
        for i,(ink,shadow) in enumerate(colors):
            parts.append({"text":glyph(i)+reverse(points[i][0]),"color":"#"+ink.hex(),
                          "shadow_color":int.from_bytes(b"\xff"+shadow,"big",signed=True)})
        parts.append({"text":chr(0xe340)})
        component={"text":"","font":"mpost:dense","extra":parts}
        commands=ROOT/"commands/data/mpost/function"
        # Build the component in storage so every command stays comfortably below chat limits.
        lines=['data modify storage mpost:fixture dense set value {text:"",font:"mpost:dense",extra:[]}']
        for part in component["extra"]:
            lines.append("data modify storage mpost:fixture dense.extra append value "+
                         json.dumps(part,ensure_ascii=False,separators=(",",":")))
        tag="mpost_data_b" if second_lane else "mpost_dense"
        lines += ["data modify entity @e[type=minecraft:text_display,tag=mpost_fixture,tag="+tag+",limit=1] text set from storage mpost:fixture dense",
                  "data remove storage mpost:fixture dense"]
        (commands/("display/dense_b.mcfunction" if second_lane else "display/dense.mcfunction")).write_text("\n".join(lines)+"\n")

if __name__=="__main__":
    build()

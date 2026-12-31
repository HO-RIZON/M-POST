"""Generate addressed bitmap glyphs and the two-channel vanilla ingress fixtures."""
import json
import struct
import zlib

from build_dense import ROOT, checksum, chunk, fixture

COUNT = 524
SLOTS = 13
BASE = 0xe000
REWIND = chr(0xf8ff)
KEYS = (
    ((251,19,173), (37,239,119), (89,67,253)),
    ((233,71,151), (31,193,249), (199,109,53)),
    ((239,91,29), (157,211,61), (73,45,221)),
)
FILL = (19, 5, 23)


def make_atlas():
    root = ROOT / "runtime/assets/mpost"
    columns = 32
    rows = (COUNT * SLOTS + columns - 1) // columns
    width, height = 5 * columns, 5 * rows
    rgba = bytearray(width * height * 4)
    chars = []
    for row in range(rows):
        line = []
        for col in range(columns):
            n = row * columns + col
            if n >= COUNT * SLOTS:
                line.append("\0")
                continue
            line.append(chr(BASE + n))
            slot, index = divmod(n, COUNT)
            stamps = [(2, 2, (255,255,255)), (1, 2, (72,85,82)),
                      (3, 2, (slot, index // 256, index % 256))]
            for direction in range(4):
                stamps.append((4*(direction%2), 4*(direction//2), (199,61,200+direction)))
            for x,y,rgb in stamps:
                offset = 4 * ((5 * row + y) * width + 5 * col + x)
                rgba[offset:offset+4] = bytes((*rgb, 255))
        chars.append("".join(line))
    data = b"".join(b"\0" + rgba[y*width*4:(y+1)*width*4] for y in range(height))
    png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", width,height,8,6,0,0,0))
    (root / "textures/font/corner.png").write_bytes(png + chunk(b"IDAT", zlib.compress(data,9)) + chunk(b"IEND",b""))
    providers = [{"type":"space","advances":{REWIND:-6}},
                 {"type":"bitmap","file":"mpost:font/corner.png","height":5,"ascent":4,"chars":chars}]
    (root / "font/corner.json").write_text(json.dumps({"providers":providers}, indent=2) + "\n")


def fields(slot, dense, serial=1, mask_override=None):
    role = slot % 3
    bank = slot // 3
    ident = (17 + bank // 2, 0, bank % 2)
    seq = (0, serial // 256, serial % 256)
    a,b,c = KEYS[role]
    if dense and role < 2:
        mask = slot * 17
        payload = bytes(v ^ mask for i in range(512) for v in fixture(i))
        crc = checksum(payload).to_bytes(4, "little")
        values = [(payload[i:i+3],payload[i+3:i+6]) for i in range(0,len(payload),6)]
        values.extend([(a,FILL),(b,FILL),(c,FILL),(seq,FILL),(crc[:3],(crc[3],81,45)),(ident,FILL)])
        return enumerate(values)
    ink = (77,80,3 if mask_override is None else mask_override) if role == 2 else (22+slot+serial,127-slot,255-slot)
    shadow = (67,84,1) if role == 2 else (254-slot,128+slot,1+slot)
    check = tuple(ink[i]^shadow[(i+1)%3]^seq[i]^ident[i]^k for i,k in enumerate((101,81,45)))
    return enumerate([(a,c),(b,FILL),(ink,shadow),(seq,FILL),(check,FILL),(ident,FILL)], start=518)


def write_sender(directory, slot, dense, serial=1, mask_override=None, name=None):
    name = name or ("dense_" if dense else "slot_") + str(slot)
    tag = "mpost_corner_" + str(slot)
    lines = [f'execute unless entity @e[type=minecraft:text_display,tag={tag}] anchored eyes positioned ^ ^ ^3 run summon minecraft:text_display ~ ~ ~ '
             f'{{Tags:["mpost_fixture","{tag}"],billboard:"center",background:0,'
             'brightness:{block:15,sky:15},shadow:1b,see_through:1b,line_width:1000}',
             'data modify storage mpost:fixture corner set value {text:"",font:"mpost:corner",extra:[]}']
    for ordinal, (front, shadow) in fields(slot,dense,serial,mask_override):
        part = {"text":chr(BASE+slot*COUNT+ordinal)+REWIND,"color":"#"+bytes(front).hex(),
                "shadow_color":int.from_bytes(bytes((128,*shadow)), "big", signed=True)}
        lines.append("data modify storage mpost:fixture corner.extra append value " +
                     json.dumps(part,ensure_ascii=False,separators=(",",":")))
    lines.extend([f'data modify entity @e[type=minecraft:text_display,tag={tag},limit=1] text set from storage mpost:fixture corner',
                  'data remove storage mpost:fixture corner'])
    (directory / (name+".mcfunction")).write_text("\n".join(lines)+"\n")


def build():
    make_atlas()
    commands = ROOT / "commands/data/mpost/function"
    directory = commands / "corner"
    directory.mkdir(exist_ok=True)
    for slot in range(SLOTS - 1):
        write_sender(directory, slot, False)
        if slot % 3 != 2:
            write_sender(directory, slot, True)

    # Reuse the session setup from the original display fixture.
    start = (commands / "start_display.mcfunction").read_text()
    start = start[:start.index("execute anchored eyes")]
    for dense in (False, True):
        kind = "dense_sender" if dense else "cmd_sender"
        init = start.replace("mpost:control\n","mpost:corner_control\n").replace("mpost:cmd_sender","mpost:corner_"+kind)
        for slot in (0,1,2,6,7,8):
            use_dense = dense and slot % 3 < 2
            init += f"function mpost:corner/{'dense_' if use_dense else 'slot_'}{slot}\n"
        filename = "start_corner_dense" if dense else "start_corner"
        (commands / (filename+".mcfunction")).write_text(init)

    additional = []
    for slot in (3,4,5,9,10,11):
        additional.append(f"function mpost:corner/slot_{slot}")
    (directory/"show_registers.mcfunction").write_text("\n".join(additional)+"\n")


    controls = ["corner_control"] + [f"corner_control_{bank}" for bank in range(1,4)]
    stop = [f"posteffect remove @s mpost:{name}" for name in controls[1:]]
    stop.append("posteffect remove @s mpost:multichannel_status")
    for dense in (False, True):
        kind = "dense" if dense else "short"
        senders = []
        main = []
        extra = []
        for slot in range(12):
            is_control = slot % 3 == 2
            name = ("dense_" if dense and not is_control else "slot_") + str(slot)
            destination = extra if (slot // 3) % 2 else main
            destination.append(f"function mpost:corner/{name}")
            if not is_control:
                sender = f"corner_{'dense_sender' if dense else 'cmd_sender'}_slot_{slot}"
                senders.append(sender)
                stop.append(f"posteffect remove @s mpost:{sender}")
        prefix = start[:start.index("posteffect add @s mpost:control")]
        pipeline = controls + senders + ["receiver","multichannel_status","seal","minecraft:end_of_frame"]
        lines = prefix + "".join(f"posteffect add @s {name if ':' in name else 'mpost:'+name}\n" for name in pipeline)
        lines += "\n".join(main) + "\nfunction mpost:heartbeat/start\n"
        (commands/f"start_multichannel_{kind}.mcfunction").write_text(lines)
        (directory/f"expand_{kind}.mcfunction").write_text("\n".join(extra)+"\n")
    (directory/"remove_effects.mcfunction").write_text("\n".join(stop)+"\n")
    extra_slots = (3,4,5,9,10,11)
    (directory/"shrink.mcfunction").write_text("".join(
        f"kill @e[type=minecraft:text_display,tag=mpost_fixture,tag=mpost_corner_{slot}]\n" for slot in extra_slots))
    write_sender(directory, 0, False, serial=2, name="state_next")
    write_sender(directory, 0, False, serial=3, name="state_latest")
    write_sender(directory, 7, False, serial=2, name="state_next_18b")
    write_sender(directory, 8, False, serial=2, mask_override=1, name="pause_18b")
    write_sender(directory, 8, False, serial=3, mask_override=3, name="resume_18b")

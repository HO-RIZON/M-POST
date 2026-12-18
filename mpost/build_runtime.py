"""Build the vanilla M-POST candidate from the checked-in shaders and commands."""

from build_dense import build as build_dense

from build_corner import build as build_corner

import argparse
import json
from pathlib import Path
from zipfile import ZIP_DEFLATED, ZipFile

ROOT = Path(__file__).resolve().parent
MAIN = "minecraft:main"
PEERS = 9
WIDTH = 1 + PEERS * 16 + 4 + PEERS
HEIGHT = 1 + 2 * PEERS * 4

def uniform(block, name, values):
    return {block: [{"name": name, "type": "vec4", "value": values}]}

def draw(shader, out, inputs, uniforms=None):
    step = {"vertex_shader": "minecraft:core/screenquad",
            "fragment_shader": shader, "inputs": [
                {"sampler_name": name, "target": target} for name, target in inputs.items()],
            "output": out}
    if uniforms:
        step["uniforms"] = uniforms
    return step

def copy(source, dest):
    return draw("minecraft:post/blit", dest, {"In": source},
                uniform("BlitConfig", "ColorModulate", [1.0]*4))

def target(width, height, persistent=False):
    size = {"width": width, "height": height}
    if persistent:
        size["persistent"] = True
    return size

def effect(name, targets, passes):
    namespace, path = name.split(":")
    dest = ROOT / f"runtime/assets/{namespace}/post_effect/{path}.json"
    dest.parent.mkdir(parents=True, exist_ok=True)
    dest.write_text(json.dumps({"targets": targets, "passes": passes}, indent=2) + "\n")

def build(timeout):
    targets = {"clock":target(1,1), "last":target(2,1,True), "new_time":target(2,1),
               "gate":target(1,1), "new_arm":target(1,1), "roster": target(PEERS,2,True), "new_roster": target(PEERS,2), "armed": target(1,1,True), "saved": target(WIDTH,HEIGHT,True), "capture": target(WIDTH,HEIGHT),
               "records": target(5,PEERS,True), "first": target(5,PEERS), "second": target(5,PEERS),
               "bitmap": target(64,128), "ram": target(256,1024,True),
               "next_ram": target(256,1024), "screen": {}}
    passes = [draw("mpost:post/clock","clock",{}),
              draw("mpost:post/gate","gate",{"Scene":MAIN,"Clock":"clock","Last":"last","Roster":"roster","Records":"records"}),
              draw("mpost:post/snapshot", "capture", {"Scene": MAIN, "Saved":"saved"}),
              copy("capture","saved")]
    for sender in range(PEERS):
        dest = "first" if sender % 2 == 0 else "second"
        source = "records" if sender == 0 else ("second" if dest == "first" else "first")
        passes.append(draw("mpost:post/bitmap","bitmap",{"Records":source}))
        passes.append(draw("mpost:post/decide",dest,
                           {"Scene":MAIN,"Records":source,"Bitmap":"bitmap","Roster":"roster","Gate":"gate"},
                           uniform("Policy","Settings",[float(sender),float(timeout),0.0,0.0])))
    passes.extend([draw("mpost:post/expire","records",{"Gate":"gate","Records":"first"},
                        uniform("Policy","Settings",[0.0,float(timeout),0.0,0.0])),
                   draw("mpost:post/store","next_ram",{"Scene":MAIN,"Records":"records","Ram":"ram","Gate":"gate"}),
                   copy("next_ram","ram"),
                   draw("mpost:post/roster","new_roster",{"Scene":MAIN,"Previous":"roster","Gate":"gate"}),
                   copy("new_roster","roster"),
                   draw("mpost:post/exchange","screen",{"Scene":MAIN,"Saved":"saved",
                                                        "Records":"records","Ram":"ram","Armed":"armed","Roster":"roster","Gate":"gate"}),
                   draw("mpost:post/arm","new_arm",{"Armed":"armed","Gate":"gate"}),
                   copy("new_arm","armed"),
                   draw("mpost:post/time_commit","new_time",{"Gate":"gate","Clock":"clock","Last":"last"}),
                   copy("new_time","last"), copy("screen",MAIN)])
    effect("minecraft:end_of_frame",targets,passes)
    for index, name in enumerate(("sender","receiver","status","seal","begin","begin_alt","halt")):
        shader = "participant" if index<2 else name
        config = uniform("Endpoint","Config",[float(index),float(index),0.0,0.0]) if index<2 else None
        if name in ("seal","halt"):
            shader = "seal"
            config = uniform("Closing","Mode",[float(name=="halt"),0.0,0.0,0.0])
        if name.startswith("begin"):
            shader = "begin"
            config = uniform("Session","Profile",[float(index-3),0.0,0.0,0.0])
        targets = {"screen": {}}
        passes = []
        inputs = {"Scene": MAIN}
        if name == "receiver":
            targets.update(inbox=target(256,PEERS*257+1,True), consumed=target(256,PEERS*257+1))
            passes.extend([draw("mpost:post/consume","consumed",{"Scene":MAIN,"Previous":"inbox"}),
                           copy("consumed","inbox")])
            inputs["Receipt"]="inbox"
        if name == "sender":
            inputs["Receipt"]=MAIN
        passes.extend([draw("mpost:post/"+shader,"screen",inputs,config),copy("screen",MAIN)])
        effect("mpost:"+name, targets, passes)
    build_dense()
    build_corner()

    effect("mpost:heartbeat",
           {"state":target(2,1,True),"next":target(2,1),"screen":{}},
           [draw("mpost:post/heartbeat","next",{"Scene":MAIN,"Previous":"state"}),
            copy("next","state"),
            draw("mpost:post/heartbeat_status","screen",{"Scene":MAIN,"State":"state"}),
            copy("screen",MAIN)])
    legacy = [(False,3,"",0), (False,4,"_b",7), (True,3,"",0), (True,4,"_b",7)]
    expanded = [(True,5+i,f"_slot_{slot}",slot) for i,slot in enumerate((0,1,3,4,6,7,9,10))]
    for corner, lane, suffix, slot in legacy + expanded:
        codec = uniform("Lane", "Codec", [float(lane), 0.0, 0.0, 0.0])
        for dense in (False, True):
            targets = {"tiles": target(48, 16), "anchors": target(3, 1),
                       "decoded": target(4, 1), "packet": target(7, 1, True),
                       "next_packet": target(7, 1), "screen": {}}
            passes = [draw("mpost:post/locate", "tiles", {"Scene": MAIN}, codec),
                      draw("mpost:post/anchors", "anchors", {"Tiles": "tiles"})]
            sampling = uniform("Lane", "Codec", [float(lane), float(slot+1 if corner else 0), float(dense), 0.0])
            if corner:
                del targets["tiles"]
                passes = [draw("mpost:post/corner_anchors", "anchors", {"Scene": MAIN}, sampling)]
            scene = {"Scene": MAIN, "Anchors": "anchors"}
            if dense:
                targets.update(samples=target(32, 32), words=target(768, 1, True),
                               next_words=target(768, 1))
                passes.append(draw("mpost:post/grid", "samples", scene, sampling))
                passes.append(draw("mpost:post/grid_header", "decoded", {**scene, "Samples":"samples"}, sampling))
            else:
                passes.append(draw("mpost:post/decode", "decoded", scene, sampling))
            passes.append(draw("mpost:post/latch", "next_packet",
                               {"Scene": MAIN, "Input": "decoded", "Previous": "packet"}, sampling))
            if dense:
                passes.extend([draw("mpost:post/grid_store", "next_words",
                                    {"OldMeta":"packet", "NewMeta":"next_packet", "Decoded":"decoded",
                                     "Samples":"samples", "Previous":"words"}), copy("next_words","words")])
            transfer = uniform("Transfer", "Layout", [768.0 if dense else 2.0, float(lane), 0.0, 0.0])
            passes.extend([copy("next_packet", "packet"),
                           draw("mpost:post/cmd_sender", "screen",
                                {"Scene":MAIN, "Packet":"packet", "Words":"words" if dense else "packet"},
                                transfer), copy("screen", MAIN)])
            name = "dense_sender" if dense else "cmd_sender"
            effect("mpost:" + ("corner_" if corner else "") + name + suffix, targets, passes)


    build_control("control", None)
    build_control("corner_control", 0)
    for bank in range(1,4):
        build_control(f"corner_control_{bank}", bank)
    effect("mpost:multichannel_status", {"screen": {}},
           [draw("mpost:post/multichannel_status","screen",{"Scene":MAIN}),copy("screen",MAIN)])

def build_control(name, bank):
    sampling = uniform("Lane","Codec",[5.0,0.0 if bank is None else float(bank*3+3),0.0,0.0])
    targets = {"anchors":target(3,1),"decoded":target(4,1),"control":target(2,1,True),
               "updated":target(2,1),"screen":{}}
    if bank is not None:
        anchors = [draw("mpost:post/corner_anchors","anchors",{"Scene":MAIN},sampling)]
    else:
        targets["tiles"] = target(48,16)
        anchors = [draw("mpost:post/locate","tiles",{"Scene":MAIN},sampling),
                   draw("mpost:post/anchors","anchors",{"Tiles":"tiles"})]
    route = uniform("ControlRoute","Route",[float(bank or 0),0.0,0.0,0.0])
    control = uniform("ControlRoute","Route",[-1.0 if bank is None else float(bank),0.0,0.0,0.0])
    effect("mpost:"+name,
           targets, anchors + [draw("mpost:post/decode","decoded",{"Scene":MAIN,"Anchors":"anchors"},sampling),
            draw("mpost:post/control","updated",{"Scene":MAIN,"Input":"decoded","Previous":"control"},control),
            copy("updated","control"),
            draw("mpost:post/control_bus","screen",{"Scene":MAIN,"Control":"control"},route), copy("screen",MAIN)])

def archive(directory, name):
    with ZipFile(ROOT / name, "w", compression=ZIP_DEFLATED) as output:
        for notice in ("LICENSE", "NOTICE", "THIRD_PARTY.md"):
            output.write(ROOT / notice, notice)
        for path in sorted(directory.rglob("*")):
            if path.is_file() and not path.name.startswith("."):
                output.write(path, path.relative_to(directory))

if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--timeout", type=int, default=120, help="candidate profile timeout in sealed frames")
    args = parser.parse_args()
    if not 1 <= args.timeout <= 65535:
        parser.error("timeout must be between 1 and 65535")
    build(args.timeout)
    print("Build the local resource pack with local_runtime.py and your client JAR.")
    archive(ROOT / "commands", "M-POST-Commands-26.3.zip")

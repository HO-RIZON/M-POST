"""Run the shipped M-POST post chains against real RGBA8 targets on macOS."""
import argparse
import json
from pathlib import Path
from zipfile import ZipFile

import check_eof_gpu as gpu

ROOT = Path(__file__).resolve().parents[3]
gpu.ASSETS = ROOT / "mpost/26.4/runtime/assets"
OPEN = bytes((77,80,1,161))
SEALED = bytes((77,80,1,162))
EOF = "minecraft:end_of_frame"
PEERS = 9
BUS_WIDTH = 158

def word(*values):
    return bytes(values)

def pair(n):
    return n.to_bytes(2,"little")

def request(op, bank, dest, flag, serial, index, body=bytes(4)):
    a = word(op,bank,dest,flag)
    b = pair(serial)+pair(index)
    tag = bytes(a[i]^b[(i+1)%4]^body[(i+2)%4]^v for i,v in enumerate((137,19,83,217)))
    return a+b+body+tag

class Fixture:
    def __init__(self, gl, jar, width=200, height=170):
        self.gl=gl
        self.graph=gpu.RenderChains(gl,jar,width,height)
        self.frame_number=0
        self.set_clock()
        self.original=gpu.scene(*self.graph.size,91)

    def call(self,name):
        self.graph.execute(name if ":" in name else "mpost:"+name)

    def set_clock(self):
        # Vanilla Globals UBO, GameTime follows the second vec3 at byte offset 28.
        vectors=[[0.0]*4,[0.0,0.0,0.0,self.frame_number/24000],[0.0]*4]
        self.graph.engine_uniforms["mpost:post/clock"]={"Globals":[
            {"type":"vec4","value":vec} for vec in vectors]}
    def start(self):
        self.frame_number+=1
        self.set_clock()
        self.gl.upload(self.graph.main,self.original)
        self.call(EOF)
        self.call("begin")

    def frame(self, requests=(), keys=(1,2,0)):
        self.start()
        shown=self.graph.color()
        assert shown[:4]==OPEN
        raw=bytearray(shown)
        for pid,key in enumerate(keys):
            start=(1+16*pid+9)*4
            raw[start:start+4]=word(key,1,0,0) if key else bytes(4)
        for entry in requests:
            pid,req=entry[:2]
            if len(entry)==3:
                block=entry[2]
                for j in range(len(block)//4):
                    pixel=(1+pid*4+j//32)*self.graph.size[0]+j%32
                    raw[4*pixel:4*pixel+4]=block[j*4:j*4+4]
            start=(1+16*pid+5)*4
            raw[start:start+16]=req
        self.gl.upload(self.graph.main,bytes(raw))
        self.call("seal")
        self.call(EOF)
        actual=self.graph.color()
        gate=self.gl.read(self.graph.chains[EOF][1]["gate"])
        if gate[2] or any(self.record(i)[0][0]==4 for i in range(PEERS)):
            self.warning_drawn = actual[(8*self.graph.size[0]+BUS_WIDTH+6)*4:][:4]==word(255,175,36,255)
            assert self.warning_drawn
        else:
            assert actual==self.original
        return shown

    def record(self,pid):
        targets=self.graph.chains[EOF][1]
        raw=self.gl.read(targets["records"])
        return [raw[pos:pos+4] for pos in range(pid*20,pid*20+20,4)]

    def ram(self,bank,addr):
        raw=self.gl.read(self.graph.chains[EOF][1]["ram"])
        offset=(bank*65536+addr)*4
        return raw[offset:offset+4]

def run(gl, jar):
    f=Fixture(gl,jar)
    f.gl.upload(f.graph.main,f.original)
    f.call(EOF)
    assert f.graph.color()==f.original
    for _ in range(5):
        f.start()
        for name in ("sender","receiver","status","seal",EOF): f.call(name)
    assert f.record(0)[0][0]==3 and f.ram(0,0)==word(0,127,128,255)
    w,h=f.graph.size
    pixel=4*((h//2)*w+w//10)
    assert f.graph.color()[pixel:pixel+4]==word(26,217,194,255)
    print("PASS: packaged sender -> 64-bit Desk -> register -> recipient -> ACK -> free")

    # Reorder participants without changing their resources. Empty order-change
    # frame forms a generation barrier before any new request gets accepted.
    for i in range(6):
        f.start()
        for stage in ("receiver","sender","seal",EOF): f.call(stage)
        if i==0: assert f.record(0)[0]==bytes(4) and f.record(1)[0]==bytes(4)
    assert f.record(1)[0][0]==3 and f.record(0)[0]==bytes(4)
    before=f.graph.color(),f.record(1)
    f.call(EOF)
    f.call(EOF)
    assert (f.graph.color(),f.record(1))==before
    print("PASS: duplicate EOF after restore preserves scene and records")
    print("PASS: reordered registration changes PID, retires previous generation")
    f=Fixture(gl,jar)
    f.frame()
    # Opposing requests contend for the last pixel of an actual 65,536-pixel bank.
    f.frame([(0,request(1,0,1,1,1,65534)),(1,request(1,0,0,0,1,0))])
    assert f.record(0)[2]==pair(0)+pair(65534)
    assert f.record(1)[2]==pair(65535)+pair(0)
    payload=word(254,0,127,128)
    f.frame([(1,request(2,0,0,0,1,0,payload))])
    assert f.ram(0,65535)==payload
    for _ in range(3): f.frame()
    assert f.record(1)[0][0]==2
    shown=f.frame([(0,request(3,1,0,0,1,0))])
    assert shown[21*4:22*4]==payload and f.record(1)[0][0]==3
    f.frame([(1,request(1,0,0,0,2,1))])
    assert f.record(1)[0][0]==6 and f.record(0)[2]==pair(0)+pair(65534)
    f.frame([(1,request(1,3,0,0,3,65535))])
    assert f.record(1)[2]==pair(0)+pair(65535)
    f.frame([(0,request(3,1,0,0,1,0))])
    assert f.record(1)[0][0]==1
    print("PASS: first fit, address 65535, full-length 65536, collision, exhaustion and channel isolation")

    f.frame([(0,request(4,0,0,0,1,0)),(1,request(5,0,0,0,3,0))])
    assert f.record(0)[0][0]==5 and f.record(1)[0][0]==5
    corrupt=bytearray(request(1,0,1,0,2,1)); corrupt[15]^=1
    f.frame([(0,corrupt)])
    assert f.record(0)[0][0]==5
    f.frame([(0,request(1,0,1,0,2,1))])
    assert f.record(0)[2][:2]==bytes(2)
    f.frame([(0,request(2,0,0,0,2,1,payload))])
    assert f.record(0)[0][0]==1 and f.record(0)[3]==bytes(4)
    f.frame([(0,request(2,0,0,0,2,0,word(1,2,3,4)))])
    assert f.record(0)[0][0]==1
    f.frame([(0,request(2,0,0,0,2,1,payload))])
    assert f.record(0)[0][0]==2
    f.frame([(1,request(3,0,0,0,1,0))])
    assert f.record(0)[3][2:]==pair(0)
    f.frame([(1,request(3,0,0,0,2,0))])
    f.frame([(1,request(3,0,0,0,2,0))])
    assert f.record(0)[3][2:]==pair(1)
    shown=f.frame([(1,request(3,0,0,0,2,1))])
    assert shown[20:24]==payload and f.record(0)[0][0]==3
    print("PASS: incomplete/wrong-order writes, late and duplicate ACK, exact multiword consumption, FREE/EXIT")

    # Use the chain's configured boundary. Install an age just below it to avoid
    # tying test duration to a developer's chosen timeout.
    f.frame([(0,request(1,0,1,0,3,0)),(1,request(1,2,0,1,4,0))])
    targets=f.graph.chains[EOF][1]
    steps=f.graph.chains[EOF][0]
    settings=next(s for s in steps if s["fragment_shader"]=="mpost:post/expire")
    timeout=int(settings["uniforms"]["Policy"][0]["value"][1])
    records=bytearray(gl.read(targets["records"]))
    records[6:8]=pair(timeout-1)
    gl.upload(targets["records"],bytes(records))
    f.frame()
    assert f.record(0)[0][0]==1
    f.frame()
    assert f.record(0)[0][0]==4 and f.record(1)[0][0]==1
    f.frame([(1,request(2,0,0,0,4,0,payload))])
    f.frame([(0,request(3,1,0,0,4,0))])
    assert f.record(1)[0][0]==7
    f.frame([(0,request(1,2,1,0,4,0))])
    assert f.record(0)[2][:2]==pair(1)
    f.frame([(1,request(4,0,0,0,4,0))])
    assert f.record(1)[0][0]==5
    print("PASS: timeout boundary, warning status, permanent allocation after ACK, owner FREE, scene restore")

    f=Fixture(gl,jar)
    f.frame()
    f.frame([(0,request(1,0,1,0,1,128))])
    block=bytes((i*59+17)&255 for i in range(128*4))
    checksum=2166136261
    for byte in block: checksum=((checksum^byte)*16777619)&0xffffffff
    req=request(2,0,0,127,1,0,checksum.to_bytes(4,"little"))
    f.frame([(0,req,bytes([block[0]^1])+block[1:])])
    assert f.record(0)[3]==bytes(4) and f.ram(0,0)==bytes(4)
    f.frame([(0,req,block)])
    assert f.record(0)[0][0]==1 and f.record(0)[3][:2]==pair(128)
    assert gl.read(f.graph.chains[EOF][1]["ram"])[:512]==block
    tail=word(0,255,7,128)
    f.frame([(0,request(2,0,0,0,1,128,tail))])
    assert f.record(0)[0][0]==2 and f.ram(0,128)==tail
    f.frame([(1,request(3,0,0,127,1,0))])
    f.frame([(1,request(3,0,0,127,1,0))])
    assert f.record(0)[3][2:]==pair(128)
    f.frame([(1,request(3,0,0,0,1,128))])
    assert f.record(0)[0][0]==3
    print("PASS: corrupted 512-byte window, atomic publication, 129-word tail, duplicate block ACK")

    f=Fixture(gl,jar)
    f.frame()
    f.frame([(0,request(1,1,1,1,1,0))])
    f.frame([(0,request(2,0,0,0,1,0,payload))])
    protected=f.record(0)[:4]
    f.frame(keys=(2,3,0))
    assert f.record(0)[:4]==protected and f.ram(1,0)==payload
    f.frame(keys=(2,1,0))
    assert f.record(1)[0]==word(2,1,0,1) and f.ram(1,0)==payload
    f.frame(keys=(0,1,0))
    assert f.record(1)[0]==word(7,1,255,1)
    f.start()
    f.call("halt")
    f.call(EOF)
    assert f.graph.color()==f.original and f.ram(1,0)==bytes(4)
    assert not any(gl.read(f.graph.chains[EOF][1]["records"]))
    print("PASS: permanent owner loss blocks replacement, reorder retains range, receiver exit and system stop")
    small=gpu.RenderChains(gl,jar,48,7)
    small.engine_uniforms=f.graph.engine_uniforms
    original=gpu.scene(48,7,3)
    gl.upload(small.main,original)
    for step in (EOF,"mpost:begin","mpost:sender","mpost:receiver","mpost:seal",EOF):
        small.execute(step)
    assert small.color()==original
    print("PASS: framebuffer smaller than bus leaves all color bytes untouched")

def display_frame(width, height, seq, register=0, damaged=False):
    # Raster fixture isolates the decoder from actual game lighting and glyph rasterization.
    bg=(17,0,register)
    text=(0,127,255) if seq==1 else (255,1,128)
    shade=(254,128,1) if seq==1 else (0,254,127)
    sequence=(0,seq//256,seq%256)
    check=tuple(text[i]^shade[(i+1)%3]^sequence[i]^bg[i]^(101,81,45)[i] for i in range(3))
    if damaged: check=(check[0]^1,*check[1:])
    out=bytearray(bytes((*bg,255))*width*height)
    def dot(x,y,rgb):
        for v in range(y,y+3):
            for u in range(x,x+3):
                a=(v*width+u)*4
                out[a:a+4]=bytes((*rgb,255))
    for index,(ink,shadow) in enumerate(zip([(251,19,173),(37,239,119),text,sequence,check],
                                             [(89,67,253),(19,5,23),shade,(19,5,23),(19,5,23)])):
        x,y=width//2-14+index*6,height//2
        dot(x+3,y-3,shadow)
        dot(x,y,ink)
    return bytes(out)

def check_display(gl,jar):
    f=Fixture(gl,jar,240,150)
    def tick(pixels):
        f.original=pixels
        f.start()
        for effect in ("cmd_sender","receiver","seal",EOF): f.call(effect)
        assert f.graph.color()==pixels
    initial=display_frame(*f.graph.size,1)
    for _ in range(8): tick(initial)
    assert f.record(0)[0][0]==3 and f.record(0)[1][:2]==pair(1)
    mailbox=f.graph.chains["mpost:receiver"][1]["inbox"]
    assert gl.read(mailbox)[:8]==word(0,127,255,255,254,128,1,255)
    for _ in range(3): tick(display_frame(*f.graph.size,2,damaged=True))
    assert f.record(0)[1][:2]==pair(1)
    second=display_frame(*f.graph.size,3,1)
    tick(second)
    for _ in range(8): tick(bytes(len(second)))
    assert f.record(0)[0]==word(3,1,1,0) and f.record(0)[1][:2]==pair(3)
    assert gl.read(mailbox)[:8]==word(255,1,128,255,0,254,127,255)
    tick(initial)
    assert f.record(0)[1][:2]==pair(3)
    print("PASS: RGB + shadow payload, ID, checksum, duplicates, sampled gap, display removal after latch")

def check_heartbeat(gl, jar):
    width, height = 200, 245
    graph = gpu.RenderChains(gl,jar,width,height)
    raw = bytearray(width*height*4)
    pixel = 4*((height-3)*width+124)

    def frame(value):
        raw[pixel:pixel+4] = value.to_bytes(3,"big")+b"\xff"
        gl.upload(graph.main,bytes(raw))
        graph.execute("mpost:heartbeat")
        return gl.read(graph.chains["mpost:heartbeat"][1]["state"])[4:]

    assert frame(0xfffffe)[1] == 0
    assert frame(0xffffff)[1] == 0
    assert frame(1) == bytes((0,255,2,255))
    assert frame(0x446688)[1] == 0
    for _ in range(60):
        state = frame(0x446688)
    assert state[0] >= 60 and state[1] == 0
    assert frame(0x44668a)[1] == 0
    assert frame(0x44668f) == bytes((0,255,2,255))
    print("PASS: heartbeat wrap, skipped ticks, background discontinuity, timeout, reacquisition")

if __name__=="__main__":
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("client_jar",type=Path)
    args=parser.parse_args()
    with ZipFile(args.client_jar) as jar:
        assert json.loads(jar.read("version.json"))["id"]=="26.4.1"
        gl=gpu.OffscreenGL()
        run(gl,jar)
        check_display(gl,jar)
        check_heartbeat(gl,jar)

"""Check the example fragment shaders on macOS OpenGL without starting Minecraft."""
import argparse
import json
from pathlib import Path
from shutil import copytree
import sys
from tempfile import TemporaryDirectory
from zipfile import ZipFile

from build_vitals import MPOST, build

sys.path.insert(0, str(MPOST.parent.parent / "tests/mpost/26.4"))
import check_eof_gpu as gpu


EOF = "minecraft:end_of_frame"
SESSION = 1


def rgba_hash(payload):
    value = 2166136261
    for channel in payload:
        value = ((value ^ channel) * 16777619) & 0xffffffff
    return value.to_bytes(4, "little")


def packet(pixels, width, mode, food, bad_hash, session, sequence):
    """Inject the short read window from EOF into Main before the real receiver."""
    sender, receiver = 0, 1
    source, dest = 1 + 16 * sender, 1 + 16 * receiver
    front = bytes((1, 244, 7, 255))  # 5 HP, max health high byte 7.
    shadow = bytes((208, food, 84 + mode, 255))  # Max HP is 20.00.
    header = bytes((77, 80, 1, 161))

    def cell(x, y, value):
        index = 4 * (y * width + x)
        pixels[index:index + 4] = value

    cell(0, 0, header)
    for offset in range(1, 158):
        cell(offset, 0, bytes(4))
    cell(source, 0, bytes((2, 0, receiver, 0)))
    cell(source + 1, 0, sequence.to_bytes(2, "little") + bytes(2))
    cell(source + 2, 0, bytes((0, 0, 1, 0)))
    cell(source + 9, 0, bytes((5, session, 0, 0)))
    cell(source + 10, 0, bytes((5, session, 0, 0)))
    cell(source + 11, 0, bytes((session, 0, 0, 0)))
    cell(source + 13, 0, bytes(4) if bad_hash else rgba_hash(front + shadow))
    cell(dest + 10, 0, bytes((2, session, 0, 0)))
    cell(0, 1 + 9 * 4, front)
    cell(1, 1 + 9 * 4, shadow)


def visible_frame(width, height):
    # A nonflat image makes a subpixel warp measurable near the restored corner.
    return bytes(value for y in range(height) for x in range(width)
                 for value in ((x * 11) % 256, (y * 7) % 256, ((x + y) * 5) % 256, 255))


class Scene:
    def __init__(self, gl, jar):
        self.graph = gpu.RenderChains(gl, jar, 320, 240)
        self.width, self.height = self.graph.size
        self.original = visible_frame(*self.graph.size)
        self.sequence = 0

    def frame(self, time, mode=3, food=0, bad_hash=False, session=SESSION, halt=False, idle=False):
        self.graph.engine_uniforms["mpost:post/clock"] = {"Globals": [
            {"name": "Sample", "type": "vec4", "value": [0.0] * 4},
            {"name": "Sample", "type": "vec4", "value": [0.0, 0.0, 0.0, time]},
        ]}
        self.graph.gl.upload(self.graph.main, self.original)
        self.graph.execute(EOF)
        if idle:
            return self.graph.color()
        scene = bytearray(self.graph.color())
        self.sequence += 1
        packet(scene, self.width, mode, food, bad_hash, session, self.sequence)
        self.graph.gl.upload(self.graph.main, bytes(scene))
        self.graph.execute("mpost:receiver")
        self.graph.execute("mpost:halt" if halt else "mpost:seal")
        self.graph.execute(EOF)
        return self.graph.color()

    def pixel(self, frame, x=40, y=32):
        pos = 4 * (y * self.width + x)
        return frame[pos:pos + 4]


def check(jar_path):
    with TemporaryDirectory() as directory, ZipFile(jar_path) as jar:
        version = json.loads(jar.read("version.json"))["id"]
        if version != "26.4.1":
            raise ValueError(f"Unexpected client version: {version}; expected 26.4.1")
        work = Path(directory)
        _, health, hunger = build(work)
        gl = gpu.OffscreenGL()
        for name, paths in (("health", (health,)), ("hunger", (hunger,)), ("both", (health, hunger))):
            gpu.ASSETS = work / name / "assets"
            copytree(MPOST / "runtime/assets", gpu.ASSETS)
            for path in paths:
                with ZipFile(path) as pack:
                    for member in pack.namelist():
                        if member.startswith("assets/"):
                            pack.extract(member, gpu.ASSETS.parent)
            scene = Scene(gl, jar)
            baseline = scene.pixel(scene.original)
            first = scene.frame(0.001, mode=3)
            assert scene.pixel(first) != baseline, f"{name} left the restored corner unchanged"
            assert scene.pixel(first, 0, 0) != bytes((77, 80, 1, 162)), "Mailbox survived final EOF"
            next_frame = scene.frame(0.0016, mode=3)
            if name != "health":
                assert scene.pixel(first) != scene.pixel(next_frame), "Hunger effect did not animate"
            if name != "hunger":
                assert scene.pixel(first)[0] > baseline[0], "Health effect did not increase red"
            if name == "hunger":
                assert scene.pixel(scene.frame(0.002, food=20)) == baseline, "Full hunger changed the scene"
            previous = scene.frame(0.0027)
            assert scene.pixel(scene.frame(0.0027, bad_hash=True)) == scene.pixel(previous)
            assert scene.pixel(scene.frame(0.003, bad_hash=True, session=2)) == baseline
            assert scene.pixel(scene.frame(0.0037, mode=0, session=2)) == baseline
            assert scene.pixel(scene.frame(0.004, halt=True)) == baseline
            assert scene.pixel(scene.frame(0.005, idle=True)) == baseline


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("jar", type=Path)
    check(parser.parse_args().jar)
    print("Validated full-frame effect composition, time, fallback shaders, and restored mailbox.")

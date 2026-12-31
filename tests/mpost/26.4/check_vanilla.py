"""Run the ZIPs in a fresh macOS vanilla 26.4 world and read Minecraft's own screenshots."""
import argparse
import json
import os
from pathlib import Path
import platform
import re
import shutil
import subprocess
import tempfile

from PIL import Image

from make_burst_fixture import install
from check_corner_pixels import verify_pixels

HERE = Path(__file__).resolve().parent
PROJECT = HERE.parents[2] / "mpost/26.4"
COMMANDS = "M-POST-Commands-26.4.zip"
RUNTIME = "M-POST-Runtime-Candidate-26.4.zip"


def libraries(metadata, roots):
    jars = []
    for library in metadata["libraries"]:
        allowed = "rules" not in library
        for rule in library.get("rules", []):
            system = rule.get("os", {})
            if (not rule.get("features") and system.get("name", "osx") == "osx"
                    and re.fullmatch(system.get("arch", ".*"), platform.machine())
                    and re.search(system.get("version", ".*"), platform.mac_ver()[0])):
                allowed = rule["action"] == "allow"
        artifact = library.get("downloads", {}).get("artifact")
        if allowed and artifact:
            candidates = [root / artifact["path"] for root in roots]
            match = next((path for path in candidates if path.is_file()), None)
            if match is None:
                raise FileNotFoundError(artifact["path"])
            jars.append(match)
    return jars


def read_panel(image, secondary=False):
    width, height = image.size
    shift = 0.11 if secondary else 0
    def bits(count, y):
        result = 0
        for bit in range(count):
            x = int(width * (0.06 + 0.14 * (bit + 0.5) / count))
            px = image.getpixel((x, int(height * (y + shift))))
            assert max(px) < 55 or min(px) > 150, ("invalid bit", x, px)
            result |= int(min(px) > 150) << bit
        return result
    red, green, blue = image.getpixel((width // 10, int(height * (0.5 + shift))))
    serial_bank = bits(18, 0.55)
    counters = bits(32, 0.486)
    return {"checksum_ok": red < 60 and green > 150 and blue > 140,
            "serial": serial_bank & 65535, "bank": serial_bank >> 16,
            "missing": counters & 65535, "repeated": counters >> 16}


def verify_multichannel(directory):
    def frame(name):
        with Image.open(directory / (name + ".png")) as raw:
            return raw.convert("RGB")

    cases = {
        "multi-base": [1,1,0,0,1,1,0,0],
        "multi-short": [1]*8,
        "multi-control": [2,1,1,1,1,1,1,1],
        "multi-resume": [2,1,1,1,1,2,1,1],
        "multi-latest": [3,1,1,1,1,2,1,1],
        "multi-dense": [1]*8,
    }
    for name, expected in cases.items():
        img = frame(name)
        for lane, serial in enumerate(expected):
            y = 5 + 10 * lane
            bits = sum(int(min(img.getpixel((146+4*bit,y))) > 200) << bit for bit in range(18))
            status = img.getpixel((139,y))
            assert bits == (serial | ((lane//2)<<16) if serial else 0), (name,lane,bits)
            if serial:
                red,green,blue = status
                assert red < 60 and green > 150 and blue > 140, (name,lane,status)
            else:
                assert status == (64,64,64), (name,lane,status)
    marker = (124,2)
    assert frame("multi-esc").getpixel(marker) == frame("multi-esc-hold").getpixel(marker)
    assert frame("multi-esc").getpixel(marker) != frame("multi-latest").getpixel(marker)
    inflight = frame("multi-dense-inflight")
    done = frame("multi-dense")
    for y in (42,122):
        assert inflight.getpixel((2,y)) == (251,19,173)
        assert done.getpixel((2,y)) != (251,19,173)
    print("PASS: 8 independent lanes, per-bank control, ESC resume, and dense delivery across entity removal")


def verify(directory):
    for name, active in (("heartbeat-live", True), ("heartbeat-stopped", False), ("heartbeat-resumed", True)):
        with Image.open(directory / (name + ".png")) as raw:
            red, green, blue = raw.convert("RGB").getpixel((126, 7))
            assert (green > red) == active, (name, red, green, blue)
    verify_pixels(directory)
    verify_multichannel(directory)
    results = {}
    cases = {"corner": [(1, 0), (1, 2)], "corner-dense": [(1, 0), (1, 2)], "corner-registers": [(1, 0), (1, 2)], "gpu": [(1, 0)], "display": [(1, 0), (1, 0)],
             "pause-b": [(2, 0), (1, 0)], "next": [(2, 0), (2, 0)],
             "extra": [(3, 1), (2, 0)], "burst-30": [(41, 0), (1, 0)],
             "burst-10": [(41, 0), (1, 0)], "dense-current": [(1, 0), (1, 0)]}
    for name, expected in cases.items():
        with Image.open(directory / (name + ".png")) as raw:
            image = raw.convert("RGB")
        panels = []
        for lane, (serial, bank) in enumerate(expected):
            status = read_panel(image, bool(lane))
            assert (status["checksum_ok"], status["serial"], status["bank"]) == (True, serial, bank), (
                name, lane, status)
            panels.append(status)
        results[name] = panels
    with Image.open(directory / "stop.png") as raw:
        rgb = raw.convert("RGB").getpixel((raw.width // 10, raw.height // 2))
        assert not (rgb[0] < 60 and rgb[1] > 150 and rgb[2] > 140), "monitor still visible"
    print(json.dumps(results, indent=2))
    return results


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("template_world", type=Path, help="26.4 test save with world generation settings")
    parser.add_argument("--minecraft", type=Path, default=Path.home() / "Library/Application Support/minecraft")
    parser.add_argument("--extra-libraries", type=Path, action="append", default=[])
    args = parser.parse_args()
    mc = args.minecraft.resolve()
    version = mc / "versions/26.4.1"
    metadata = json.loads((version / "26.4.1.json").read_text())
    jars = libraries(metadata, [mc / "libraries", *args.extra_libraries])
    java = next((mc / "runtime" / metadata["javaVersion"]["component"]).glob("**/Contents/Home/bin/java"))
    directory = Path(tempfile.mkdtemp(prefix="hurb-mpost-qa-"))
    print(f"QA output: {directory}", flush=True)
    game = directory / "game"
    world = game / "saves/RuntimeSmoke"
    pack = world / "datapacks/mpost_qa"
    pack.mkdir(parents=True)
    shutil.copyfile(PROJECT / "commands/pack.mcmeta", pack / "pack.mcmeta")
    install(pack)
    shutil.copyfile(PROJECT / COMMANDS, world / "datapacks" / COMMANDS)
    (game / "resourcepacks").mkdir()
    shutil.copyfile(PROJECT / RUNTIME, game / "resourcepacks/MPOST.zip")
    (game / "options.txt").write_text(
        'resourcePacks:["vanilla","file/MPOST.zip"]\nrenderDistance:2\nsimulationDistance:5\n'
        'soundCategory_master:0.0\nmaxFps:30\nenableVsync:false\nfullscreen:false\npauseOnLostFocus:false\nlang:en_us\n')
    cp = os.pathsep.join(map(str, [directory, *jars, version / "26.4.1.jar"]))
    subprocess.run([java.with_name("javac"), "-cp", cp, "-d", directory, HERE / "MPostClientTest.java"],
                   cwd=game, check=True)
    subprocess.run([java, f"-Dmpost.test.dir={directory}", "-cp", cp, "MPostClientTest", "--prepare", args.template_world.resolve(), world],
                   cwd=game, check=True)
    with (directory / "client.log").open("w") as log:
        subprocess.run([java, "-XstartOnFirstThread", "-Xms256m", "-Xmx1400m",
                        "--enable-native-access=ALL-UNNAMED", "--add-exports",
                        "java.base/jdk.internal.misc=ALL-UNNAMED", f"-Dmpost.test.dir={directory}",
                        f"-Dorg.lwjgl.system.SharedLibraryExtractPath={directory / 'natives'}",
                        "-cp", cp, "MPostClientTest", "--username", "RuntimeSmoke",
                        "--uuid", "702de052d7154434b87c576272252cc7", "--accessToken", "0",
                        "--version", "26.4.1", "--gameDir", game, "--assetsDir", mc / "assets",
                        "--assetIndex", metadata["assetIndex"]["id"], "--width", "960", "--height", "540",
                        "--quickPlaySingleplayer", "RuntimeSmoke", "--disableMultiplayer", "--disableChat"],
                       cwd=game, env={**os.environ, "ALSOFT_DRIVERS": "null"}, stdout=log, stderr=subprocess.STDOUT, timeout=420, check=True)
    verify(directory)


if __name__ == "__main__":
    main()

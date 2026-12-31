"""Check the scoreboard encoder, package roots, and post-effect wiring offline."""
import json
import re
import tempfile
import unittest
from pathlib import Path
from zipfile import ZipFile

from build_vitals import HERE, MAIN, MPOST, build, command_files

FUNCTIONS = HERE / "commands/data/mpost_vitals/function"


def expand(line, macros):
    if not line.startswith("$"):
        return line
    return re.sub(r"\$\((\w+)\)", lambda m: str(macros[m[1]]), line[1:])


class Encoder:
    """Execute only the command subset used by the checked-in packet encoder."""

    def __init__(self, health, maximum, food, sequence, mode):
        self.scores = {
            "#health": health, "#max": maximum, "#food": food, "@s": sequence,
            "#sixteen": 16, "#byte": 256, "#opaque_shadow": -(1 << 31),
        }
        self.mode = mode
        self.storage = {}
        for line in (FUNCTIONS / "load.mcfunction").read_text().splitlines():
            if line.startswith("data modify storage"):
                _, _, _, _, key, _, _, value = line.split(maxsplit=7)
                self.storage[key] = json.loads(value)

    def get(self, path):
        base, _, index = path.partition("[")
        if index:
            return self.storage[base][int(index[:-1])]
        return self.storage[base]

    def run(self, name, macros=None):
        for raw in (FUNCTIONS / f"encode/{name}.mcfunction").read_text().splitlines():
            if not raw or raw.startswith("#"):
                continue
            line = expand(raw, macros or {})
            parts = line.split()
            match parts:
                case ["scoreboard", "players", "set", dest, "mv_data", value]:
                    self.scores[dest] = int(value)
                case ["scoreboard", "players", "add", dest, "mv_data", value]:
                    self.scores[dest] += int(value)
                case ["scoreboard", "players", "operation", dest, "mv_data", op, src, objective]:
                    right = self.mode if src == "@s" and objective == "mv_mode" else self.scores[src]
                    left = self.scores.get(dest, 0)
                    self.scores[dest] = {
                        "=": lambda: right,
                        "+=": lambda: left + right,
                        "*=": lambda: left * right,
                        "/=": lambda: left // right,
                        "%=": lambda: left % right,
                    }[op]()
                case ["execute", "store", "result", "storage", "mpost_vitals:wire", key, "int",
                      "1", "run", "scoreboard", "players", "get", src, "mv_data"]:
                    self.storage[key] = self.scores[src]
                case ["execute", "store", "result", "score", dest, "mv_data", "run",
                      "data", "get", "storage", "mpost_vitals:wire", path]:
                    self.scores[dest] = self.get(path)
                case ["data", "modify", "storage", "mpost_vitals:wire", key, "set", "value", value]:
                    self.storage[key] = json.loads(value)
                case ["data", "modify", "storage", "mpost_vitals:wire", key, "set", "from", "storage",
                      "mpost_vitals:wire", path]:
                    self.storage[key] = self.get(path)
                case ["function", fn]:
                    self.run(fn.rsplit("/", 1)[1])
                case ["function", fn, "with", "storage", "mpost_vitals:wire", compound]:
                    prefix = compound + "."
                    self.run(fn.rsplit("/", 1)[1], {k.removeprefix(prefix): v
                                                    for k, v in self.storage.items()
                                                    if k.startswith(prefix)})
                case _:
                    raise ValueError(f"Unsupported command: {line}")

    def packet(self):
        self.run("packet")
        fields = {k.removeprefix("fields."): v for k, v in self.storage.items() if k.startswith("fields.")}
        line = expand((FUNCTIONS / "encode/display.mcfunction").read_text().strip(), fields)
        return json.loads(line.split("text set value ", 1)[1])["extra"]


class VitalsTests(unittest.TestCase):
    def test_encoded_payload_matches_short_decoder(self):
        fixture_line = (MPOST / "commands/data/mpost/function/corner/slot_0.mcfunction").read_text()
        fixture = [json.loads(s.split("append value ", 1)[1])
                   for s in fixture_line.splitlines() if "append value" in s]
        for health, maximum, food, sequence, mode in (
            (0, 1, 0, 1, 1), (100, 2000, 12, 257, 2), (1505, 4000, 20, 256, 3),
            (1999, 2000, 1, 65535, 3), (65535, 65535, 20, 255, 2),
        ):
            with self.subTest(health=health, maximum=maximum, food=food, sequence=sequence):
                packet = Encoder(health, maximum, food, sequence, mode).packet()
                self.assertEqual(packet[:2], fixture[:2])
                self.assertEqual(packet[5], fixture[5])
                self.assertEqual([part["text"] for part in packet], [part["text"] for part in fixture])
                ink = bytes.fromhex(packet[2]["color"][1:])
                shadow = packet[2]["shadow_color"].to_bytes(4, "big", signed=True)
                serial = bytes.fromhex(packet[3]["color"][1:])
                checksum = bytes.fromhex(packet[4]["color"][1:])
                self.assertEqual(ink, health.to_bytes(2, "big") + bytes((maximum >> 8,)))
                self.assertEqual(shadow, bytes((128, maximum & 255, food, 84 + mode)))
                self.assertEqual(serial, sequence.to_bytes(3, "big"))
                self.assertEqual(checksum, bytes(a ^ b ^ c ^ d ^ e for a, b, c, d, e in
                                 zip(ink, bytes((shadow[2], shadow[3], shadow[1])),
                                     serial, (17, 0, 0), (101, 81, 45))))

    def test_restart_orders_ingress_receiver_and_independent_effects(self):
        functions = command_files()
        path = "data/mpost_vitals/function/restart.mcfunction"
        registered = re.findall(r"posteffect add @s ([\w:]+)", functions[path].decode())
        self.assertEqual(registered, [
            "mpost:begin", "mpost:begin_alt", "mpost:corner_cmd_sender_slot_0",
            "mpost:receiver", "mpost:seal", "minecraft:end_of_frame",
        ])
        slot = MPOST / "runtime/assets/mpost/post_effect/corner_cmd_sender_slot_0.json"
        send = next(p for p in json.loads(slot.read_text())["passes"]
                    if p["fragment_shader"] == "mpost:post/cmd_sender")
        self.assertEqual(send["uniforms"]["Transfer"][0]["value"][:2], [2.0, 5.0])

    def test_pack_roots_and_independent_pass_targets(self):
        with tempfile.TemporaryDirectory() as directory:
            commands, health, hunger = build(Path(directory))
            for path in (commands, health, hunger):
                with ZipFile(path) as archive:
                    self.assertIsNone(archive.testzip())
                    self.assertTrue({"LICENSE", "NOTICE", "pack.mcmeta"} <= set(archive.namelist()))
                    for name in archive.namelist():
                        self.assertFalse(any(part.startswith(".") for part in Path(name).parts))
            original = json.loads((MPOST / "runtime/assets/minecraft/post_effect/end_of_frame.json").read_text())
            eof = "assets/minecraft/post_effect/end_of_frame.json"
            shared_receiver = "assets/mpost_vitals/shaders/post/receive.fsh"
            with ZipFile(health) as h, ZipFile(hunger) as f:
                self.assertEqual(h.read(eof), f.read(eof))
                self.assertEqual(h.read(shared_receiver), f.read(shared_receiver))
            for path, namespace in ((health, "mpost_health"), (hunger, "mpost_hunger")):
                with ZipFile(path) as archive:
                    self.assertEqual({name for name in archive.namelist() if name.startswith("assets/")}, {
                        eof, shared_receiver, f"assets/{namespace}/shaders/post/effect.fsh",
                    })
                    graph = json.loads(archive.read(eof))
                    self.assertTrue(graph["targets"]["vitals_cache"]["persistent"])
                    self.assertEqual(graph["passes"][2:-2], original["passes"])
                    self.assertEqual([p["output"] for p in graph["passes"][-3:]], [MAIN, "vitals_screen", MAIN])
                    for step in graph["passes"]:
                        self.assertNotIn(step["output"], {i["target"] for i in step["inputs"]})
                        shader = step["fragment_shader"]
                        if shader.startswith(namespace + ":"):
                            source = archive.read(f"assets/{namespace}/shaders/{shader.split(':', 1)[1]}.fsh")
                            for binding in step["inputs"]:
                                self.assertIn((binding["sampler_name"] + "Sampler").encode(), source)
                            self.assertNotIn(b"APPLY_VITALS", source)
                    self.assertTrue((MPOST / f"runtime/assets/{namespace}/shaders/post/effect.fsh").is_file())


if __name__ == "__main__":
    unittest.main()

"""Build the example commands and two independent Java 26.4 resource packs."""
import argparse
import json
from pathlib import Path
from zipfile import ZIP_DEFLATED, ZipFile, ZipInfo

HERE = Path(__file__).resolve().parent
MPOST = HERE.parent.parent
MAIN = "minecraft:main"
LICENSE_FILES = ("LICENSE", "NOTICE", "THIRD_PARTY.md")
EFFECTS = {"health": 1, "hunger": 2}


def json_bytes(value):
    return (json.dumps(value, ensure_ascii=False, indent=2) + "\n").encode("utf-8")


def pack_meta(base, description):
    metadata = json.loads((MPOST / base / "pack.mcmeta").read_text())
    metadata["pack"]["description"] = description
    return json_bytes(metadata)


def draw(shader, output, **inputs):
    return {
        "vertex_shader": "minecraft:core/screentriangle",
        "fragment_shader": shader,
        "inputs": [{"sampler_name": name, "target": target} for name, target in inputs.items()],
        "output": output,
    }


def blit(source, target):
    step = draw("minecraft:post/blit", target, In=source)
    step["uniforms"] = {
        "BlitConfig": [{"name": "ColorModulate", "type": "vec4", "value": [1.0] * 4}]
    }
    return step


def example_eof():
    runtime = MPOST / "runtime/assets/minecraft/post_effect/end_of_frame.json"
    spec = json.loads(runtime.read_text())
    spec["targets"].update(
        vitals_cache={"width": 2, "height": 1, "persistent": True},
        vitals_next={"width": 2, "height": 1},
        vitals_screen={},
    )
    # Capture the sealed mailbox while it is still readable. The original sequence
    # then restores Main and commits M-POST state before either visual effect runs.
    spec["passes"][:0] = [
        draw("mpost_vitals:post/receive", "vitals_next", Scene=MAIN, Previous="vitals_cache"),
        blit("vitals_next", "vitals_cache"),
    ]
    spec["passes"].extend([
        draw("mpost_hunger:post/effect", "vitals_screen", Scene=MAIN, Vitals="vitals_cache", Clock="clock"),
        draw("mpost_health:post/effect", MAIN, Scene="vitals_screen", Vitals="vitals_cache"),
    ])
    return spec


def resource_files(kind):
    shader_root = HERE / "shaders"
    extra_uniforms = "uniform sampler2D ClockSampler;" if kind == "hunger" else ""
    fragment = (shader_root / "effect.fsh").read_text()
    fragment = fragment.replace("EXTRA_UNIFORMS", extra_uniforms)
    fragment = fragment.replace("EFFECT_MASK", f"{EFFECTS[kind]}u")
    fragment = fragment.replace("APPLY_VITALS", (shader_root / f"{kind}.glsl").read_text().rstrip())
    return {
        "pack.mcmeta": pack_meta("runtime", f"M-POST vitals example | {kind.title()}"),
        "assets/minecraft/post_effect/end_of_frame.json": json_bytes(example_eof()),
        "assets/mpost_vitals/shaders/post/receive.fsh": (shader_root / "receive.fsh").read_bytes(),
        f"assets/mpost_{kind}/shaders/post/effect.fsh": fragment.encode("utf-8"),
    }


def command_files():
    source = HERE / "commands"
    return {
        "pack.mcmeta": pack_meta("commands", "M-POST vitals example | Commands"),
        **{path.relative_to(source).as_posix(): path.read_bytes()
           for path in (source / "data").rglob("*") if path.suffix in (".json", ".mcfunction")},
    }


def write_zip(path, files):
    files = {**files, **{name: (MPOST / name).read_bytes() for name in LICENSE_FILES}}
    with ZipFile(path, "w") as archive:
        for name, content in sorted(files.items()):
            entry = ZipInfo(name)
            entry.compress_type = ZIP_DEFLATED
            entry.external_attr = 0o644 << 16
            archive.writestr(entry, content)


def build(output_directory):
    output_directory.mkdir(parents=True, exist_ok=True)
    components = {"Commands": command_files()}
    components.update({kind.title(): resource_files(kind) for kind in EFFECTS})
    paths = []
    for name, files in components.items():
        path = output_directory / f"M-POST-Vitals-{name}-26.4.zip"
        write_zip(path, files)
        paths.append(path)
    return paths


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output", type=Path, default=HERE / "dist")
    for path in build(parser.parse_args().output):
        print(path)


if __name__ == "__main__":
    main()

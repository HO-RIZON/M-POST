"""Assemble the private runtime from an installed Java 26.3 client."""
import argparse
import hashlib
from pathlib import Path
from tempfile import TemporaryDirectory
from zipfile import ZipFile, ZIP_DEFLATED

ROOT = Path(__file__).resolve().parent
ENTRY = "assets/minecraft/shaders/core/text.vsh"
DIGEST = "c5aab3569c07200a3d24c40f6ed2a5716b6694acd015b81e763398b7ff3ddc1f"


def assemble(client, output):
    with ZipFile(client) as jar:
        original = jar.read(ENTRY)
    if hashlib.sha256(original).hexdigest() != DIGEST:
        raise ValueError("Unsupported shader revision. Select the original Java 26.3 client.")
    lines = original.decode().splitlines(keepends=True)
    hook = (ROOT / "corner_hook.glsl").read_text() + "\n"
    call = "#if defined(IS_SEE_THROUGH) && !defined(IS_GUI)\n    routeCorner();\n#endif\n"
    shader = "".join(lines[:27]) + hook + "".join(lines[27:-1]) + call + lines[-1]
    output = Path(output)
    output.parent.mkdir(parents=True, exist_ok=True)
    with TemporaryDirectory(dir=output.parent) as directory:
        temp = Path(directory) / "runtime.zip"
        with ZipFile(temp, "w", compression=ZIP_DEFLATED) as pack:
            for name in ("LICENSE", "NOTICE", "THIRD_PARTY.md"):
                pack.write(ROOT / name, name)
            for path in sorted((ROOT / "runtime").rglob("*")):
                rel = path.relative_to(ROOT / "runtime")
                if path.is_file() and not any(part.startswith(".") for part in rel.parts) and rel.as_posix() != ENTRY:
                    pack.write(path, rel)
            pack.writestr(ENTRY, shader)
        temp.replace(output)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("client", type=Path)
    args = parser.parse_args()
    destination = ROOT / "M-POST-Runtime-Candidate-26.3.zip"
    assemble(args.client, destination)
    print(destination)

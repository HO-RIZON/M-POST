"""Exercise arbitrary shader payloads and a corrupted sender checksum on macOS."""
import sys
from pathlib import Path
from shutil import copytree
from tempfile import TemporaryDirectory
from zipfile import ZipFile

from check_runtime_gpu import EOF, Fixture, gpu


def check(gl, jar, corrupt):
    with TemporaryDirectory() as folder:
        original = gpu.ASSETS
        gpu.ASSETS = copytree(original, Path(folder) / "assets")
        try:
            shader = gpu.ASSETS / "mpost/shaders/post/participant.fsh"
            source = shader.read_text().replace("0, 127, 128, 255", "17, 34, 51, 68")
            if corrupt:
                source = source.replace("body=TEST_WORD;", "body=TEST_WORD ^ uvec4(1u);")
            shader.write_text(source)
            fixture = Fixture(gl, jar)
            for _ in range(6):
                fixture.start()
                for effect in ("sender", "receiver", "seal", EOF):
                    fixture.call(effect)
            inbox = fixture.graph.chains["mpost:receiver"][1]["inbox"]
            data = gl.read(inbox)[:4]
            if corrupt:
                assert fixture.record(0)[0][0] == 2 and data == bytes(4)
            else:
                assert fixture.record(0)[0][0] == 3 and data == bytes((17, 34, 51, 68))
        finally:
            gpu.ASSETS = original


if __name__ == "__main__":
    with ZipFile(sys.argv[1]) as client:
        context = gpu.OffscreenGL()
        check(context, client, False)
        check(context, client, True)
        print("PASS arbitrary payload and invalid checksum")

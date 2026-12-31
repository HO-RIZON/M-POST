"""Check the allocator probe's individual GPU pass results on macOS."""

import argparse
from pathlib import Path
from zipfile import ZipFile
import json

import check_eof_gpu as gpu

gpu.ASSETS = Path(__file__).resolve().parents[3] / "mpost/26.4/allocator_probe/assets"


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("client_jar", type=Path)
    args = parser.parse_args()
    with ZipFile(args.client_jar) as jar:
        assert json.loads(jar.read("version.json"))["id"] == "26.4.1"
        gl = gpu.OffscreenGL()
        graph = gpu.RenderChains(gl, jar, 153, 105)
        original = gpu.scene(*graph.size, 25)
        gl.upload(graph.main, original)
        graph.execute("mpost_allocator:first_fit")
        _, targets = graph.chains["mpost_allocator:first_fit"]
        expected = [
            bytes((1, 14, 0, 128)) + bytes(16),
            bytes((15, 14, 0, 128, 1, 3, 1, 213)) + bytes(12),
            bytes((255, 15, 0, 128, 1, 3, 1, 213, 4, 5, 1, 213)) + bytes(8),
            bytes((255, 255, 255, 143, 1, 3, 1, 213, 4, 5, 1, 213, 12, 16, 1, 213)) + bytes(4),
            bytes((255, 255, 255, 143, 1, 3, 1, 213, 4, 5, 1, 213, 12, 16, 1, 213, 0, 5, 0, 213)),
        ]
        for index, result in enumerate(expected):
            assert gl.read(targets[f"state{index}"]) == result, f"state{index} differs"
        output = graph.color()
        width, height = graph.size
        for y in range(height):
            for x in range(width):
                pos = (y * width + x) * 4
                inside = 0.06 <= (x + 0.5) / width < 0.20 and 0.44 <= (y + 0.5) / height < 0.52
                expected_pixel = bytes((26, 217, 194, 255)) if inside else original[pos:pos + 4]
                assert output[pos:pos + 4] == expected_pixel, f"unexpected pixel {(x, y)}"
        graph.execute("mpost_allocator:first_fit")
        assert gl.read(targets["state4"]) == expected[4]
        print("PASS: fragmented first fit, ordered requests, exhaustion, failed allocation preserves bitmap")
        print("PASS: diagnostic panel and repeated execution")


if __name__ == "__main__":
    main()

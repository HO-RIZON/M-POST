"""Run the 26.4 probe post chains in macOS OpenGL and compare raw RGBA8 pixels."""

import argparse
import ctypes as c
import json
from pathlib import Path
import re
from zipfile import ZipFile


ASSETS = Path(__file__).resolve().parents[3] / "mpost/26.4/resourcepack/assets"
MAIN = "minecraft:main"
EOF = "minecraft:end_of_frame"
PUBLISH = "mpost_probe:publish"
CONSUME = "mpost_probe:consume"
INSPECT = "mpost_probe:inspect"
CELL = 24
ORIGIN = (32, 32)
SIGNATURE = bytes((37, 171, 93, 241))
PUBLISHED = bytes((211, 71, 149, 43))
CONSUMED = bytes((211, 71, 149, 109))
WORDS = bytes((0, 1, 127, 128, 254, 255, 85, 170))


class OffscreenGL:
    def __init__(self):
        self.api = c.CDLL("/System/Library/Frameworks/OpenGL.framework/OpenGL")
        self.context = c.c_void_p()
        fmt = c.c_void_p()
        count = c.c_int()
        attributes = (c.c_int * 3)(99, 0x4100, 0)  # core OpenGL 4.1
        choose = self.bind("CGLChoosePixelFormat", c.c_int, c.POINTER(c.c_int),
                           c.POINTER(c.c_void_p), c.POINTER(c.c_int))
        create = self.bind("CGLCreateContext", c.c_int, c.c_void_p,
                           c.c_void_p, c.POINTER(c.c_void_p))
        make_current = self.bind("CGLSetCurrentContext", c.c_int, c.c_void_p)
        result = choose(attributes, c.byref(fmt), c.byref(count))
        if result:
            raise RuntimeError(f"CGLChoosePixelFormat failed ({result})")
        try:
            result = create(fmt, None, c.byref(self.context))
        finally:
            self.bind("CGLDestroyPixelFormat", c.c_int, c.c_void_p)(fmt)
        if result or make_current(self.context):
            raise RuntimeError(f"Could not activate the OpenGL context ({result})")

        self.api.glGetString.restype = c.c_char_p
        print("GPU:", self.api.glGetString(0x1F01).decode(), self.api.glGetString(0x1F02).decode())
        self.fbo = self.generate("glGenFramebuffers")
        self.api.glBindFramebuffer(0x8D40, self.fbo)
        self.api.glBindVertexArray(self.generate("glGenVertexArrays"))
        self.api.glDisable(0x0BD0)  # dither
        self.api.glDisable(0x8DB9)  # framebuffer sRGB
        self.api.glDisable(0x0BE2)  # blend

    def bind(self, name, result, *arguments):
        function = getattr(self.api, name)
        function.restype = result
        function.argtypes = arguments
        return function

    def generate(self, function):
        obj = c.c_uint()
        getattr(self.api, function)(1, c.byref(obj))
        return obj.value

    def texture(self, width, height, pixels=None):
        name = self.generate("glGenTextures")
        self.api.glBindTexture(0x0DE1, name)
        for key in (0x2800, 0x2801):
            self.api.glTexParameteri(0x0DE1, key, 0x2600)  # nearest
        target = (name, width, height)
        self.upload(target, pixels if pixels is not None else bytes(width * height * 4))
        return target

    def upload(self, target, pixels):
        name, width, height = target
        assert len(pixels) == width * height * 4
        self.api.glBindTexture(0x0DE1, name)
        self.api.glTexImage2D(0x0DE1, 0, 0x8058, width, height, 0, 0x1908, 0x1401, pixels)

    def attach(self, target):
        name, width, height = target
        self.api.glFramebufferTexture2D(0x8D40, 0x8CE0, 0x0DE1, name, 0)
        assert self.api.glCheckFramebufferStatus(0x8D40) == 0x8CD5
        self.api.glViewport(0, 0, width, height)

    def read(self, target):
        self.attach(target)
        _, width, height = target
        buffer = c.create_string_buffer(width * height * 4)
        self.api.glReadPixels(0, 0, width, height, 0x1908, 0x1401, buffer)
        assert self.api.glGetError() == 0
        return buffer.raw

    def compile(self, kind, source, resource):
        shader = self.api.glCreateShader(kind)
        source = c.c_char_p(source.encode())
        self.api.glShaderSource(shader, 1, c.byref(source), None)
        self.api.glCompileShader(shader)
        status = c.c_int()
        self.api.glGetShaderiv(shader, 0x8B81, c.byref(status))
        if not status.value:
            log = c.create_string_buffer(8192)
            self.api.glGetShaderInfoLog(shader, len(log), None, log)
            raise RuntimeError(f"{resource}: {log.value.decode()}")
        return shader

    def program(self, vertex, fragment):
        gl = self.api
        program = gl.glCreateProgram()
        gl.glAttachShader(program, self.compile(0x8B31, *vertex))
        gl.glAttachShader(program, self.compile(0x8B30, *fragment))
        gl.glLinkProgram(program)
        status = c.c_int()
        gl.glGetProgramiv(program, 0x8B82, c.byref(status))
        if not status.value:
            log = c.create_string_buffer(8192)
            gl.glGetProgramInfoLog(program, len(log), None, log)
            raise RuntimeError(f"{fragment[1]}: {log.value.decode()}")
        return program

    def draw(self, program, output, inputs, uniforms):
        gl = self.api
        self.attach(output)
        gl.glUseProgram(program)
        for index, (sampler, target) in enumerate(inputs):
            assert target[0] != output[0], "Sampler aliases the draw target"
            gl.glActiveTexture(0x84C0 + index)
            gl.glBindTexture(0x0DE1, target[0])
            location = gl.glGetUniformLocation(program, sampler.encode())
            assert location >= 0, f"Missing sampler {sampler}"
            gl.glUniform1i(location, index)

        buffers = []
        for binding, (block, entries) in enumerate(uniforms.items()):
            assert all(entry["type"] == "vec4" for entry in entries)
            floats = [value for entry in entries for value in entry["value"]]
            values = (c.c_float * len(floats))(*floats)
            name = self.generate("glGenBuffers")
            buffers.append(name)
            gl.glBindBuffer(0x8A11, name)
            gl.glBufferData(0x8A11, c.c_ssize_t(c.sizeof(values)), values, 0x88E4)
            block_index = gl.glGetUniformBlockIndex(program, block.encode())
            assert block_index not in (-1, 0xFFFFFFFF), f"Missing uniform block {block}"
            gl.glUniformBlockBinding(program, block_index, binding)
            gl.glBindBufferBase(0x8A11, binding, name)

        gl.glDrawArrays(0x0004, 0, 3)
        assert gl.glGetError() == 0
        for name in buffers:
            gl.glDeleteBuffers(1, c.byref(c.c_uint(name)))


class RenderChains:
    def __init__(self, gl, jar, width, height):
        self.gl = gl
        self.jar = jar
        self.size = (width, height)
        self.main = gl.texture(width, height)
        self.chains = {}
        self.programs = {}
        self.engine_uniforms = {}
        self.textures = {}

    def read_shader(self, resource, extension):
        namespace, name = resource.split(":")
        path = f"assets/{namespace}/shaders/{name}.{extension}"
        if namespace == "minecraft":
            source = self.jar.read(path).decode()
        else:
            source = (ASSETS.parent / path).read_text(encoding="utf-8")

        def expand(match):
            namespace, name = match[1].split(":")
            if namespace == "minecraft":
                content = self.jar.read(f"assets/minecraft/shaders/include/{name}").decode()
            else:
                content = (ASSETS / namespace / "shaders/include" / name).read_text(encoding="utf-8")
            return re.sub(r"^#include <([^>]+)>$", expand, content, flags=re.MULTILINE)

        source = re.sub(r"^#include <([^>]+)>$", expand, source, flags=re.MULTILINE)
        # The game maps this RenderPearl/SPIR-V builtin to gl_VertexID on OpenGL.
        return source.replace("gl_VertexIndex", "gl_VertexID"), resource

    def execute(self, resource):
        if resource not in self.chains:
            namespace, name = resource.split(":")
            chain = json.loads((ASSETS / namespace / "post_effect" / (name + ".json")).read_text())
            # A chain owns its internal targets. The persistent history survives calls.
            targets = {MAIN: self.main}
            for name, target in chain["targets"].items():
                targets[name] = self.gl.texture(target.get("width", self.size[0]),
                                                target.get("height", self.size[1]))
            self.chains[resource] = chain["passes"], targets
        passes, targets = self.chains[resource]
        for step in passes:
            shaders = (step["vertex_shader"], step["fragment_shader"])
            if shaders not in self.programs:
                self.programs[shaders] = self.gl.program(self.read_shader(shaders[0], "vsh"),
                                                         self.read_shader(shaders[1], "fsh"))
            inputs = [(source["sampler_name"] + "Sampler", self.input_texture(source, targets))
                      for source in step["inputs"]]
            self.gl.draw(self.programs[shaders], targets[step["output"]], inputs,
                         {**step.get("uniforms", {}), **self.engine_uniforms.get(shaders[1], {})})

    def input_texture(self, source, targets):
        if "target" in source:
            return targets[source["target"]]
        resource = source["location"]
        if resource not in self.textures:
            from PIL import Image

            namespace, path = resource.split(":")
            with Image.open(ASSETS / namespace / "textures/effect" / (path + ".png")) as image:
                assert image.size == (source["width"], source["height"])
                texture = self.gl.texture(*image.size)
                self.gl.upload(texture, image.convert("RGBA").tobytes())
            self.textures[resource] = texture
        return self.textures[resource]

    def color(self):
        return self.gl.read(self.main)

    def receipt(self):
        _, targets = self.chains[EOF]
        history = targets["history"]
        _, width, _ = history
        start = (width * CELL + 1) * 4
        return self.gl.read(history)[start:start + 12]


def scene(width, height, salt):
    return bytes((index * 103 + salt) % 256 for index in range(width * height * 4))


def carrier_frame(original, width, packet):
    output = bytearray(original)
    row = b"".join(packet[i:i + 4] * CELL for i in range(0, 16, 4))
    for y in range(ORIGIN[1], ORIGIN[1] + CELL):
        start = (y * width + ORIGIN[0]) * 4
        output[start:start + len(row)] = row
    return bytes(output)


def bus_pixels(frame, width):
    rows = []
    for y in range(ORIGIN[1], ORIGIN[1] + CELL):
        start = (y * width + ORIGIN[0]) * 4
        rows.append(frame[start:start + 4 * CELL * 4])
    return b"".join(rows)


def check(gl, jar):
    graph = RenderChains(gl, jar, 153, 105)
    first = scene(*graph.size, 31)
    gl.upload(graph.main, first)
    graph.execute(EOF)
    assert graph.color() == first, "Automatic EOF must pass through the entire frame"
    assert graph.receipt() == bytes(12)

    graph.execute(PUBLISH)
    published = graph.color()
    assert published == carrier_frame(first, graph.size[0], SIGNATURE + PUBLISHED + WORDS), (
        "TX must show exactly four blocks and preserve everything around them"
    )
    graph.execute(CONSUME)
    graph.execute(CONSUME)
    assert graph.color() == carrier_frame(first, graph.size[0], SIGNATURE + CONSUMED + WORDS), (
        "RX ACK must preserve all eight bytes"
    )
    graph.execute(EOF)
    assert graph.color() == first, "Restore must reproduce every RGBA byte"
    assert graph.receipt() == CONSUMED + WORDS
    graph.execute(EOF)
    assert graph.color() == first and graph.receipt() == CONSUMED + WORDS
    print("PASS: GPU publish, consume, duplicate consume, restore, and repeated EOF")

    second = scene(*graph.size, 17)
    gl.upload(graph.main, second)
    graph.execute(EOF)
    graph.execute(CONSUME)
    assert graph.color() == second, "RX before TX must leave the frame alone"
    graph.execute(PUBLISH)
    graph.execute(EOF)
    assert graph.color() == second and graph.receipt() == PUBLISHED + WORDS
    third = scene(*graph.size, 223)
    gl.upload(graph.main, third)
    graph.execute(EOF)
    assert graph.color() == third and graph.receipt() == PUBLISHED + WORDS
    graph.execute(PUBLISH)
    corrupt = bytearray(graph.color())
    sample_x = ORIGIN[0] + 3 * CELL + CELL // 2
    sample_y = ORIGIN[1] + CELL // 2
    corrupt[(sample_y * graph.size[0] + sample_x) * 4 + 3] ^= 1
    gl.upload(graph.main, bytes(corrupt))
    graph.execute(CONSUME)
    assert graph.color() == bytes(corrupt), "RX acknowledged a corrupt word"
    graph.execute(EOF)
    assert graph.color() == third and graph.receipt() == PUBLISHED + WORDS
    print("PASS: unacknowledged receipt survives the next frame and a corrupt packet")

    graph.execute(PUBLISH)
    graph.execute(CONSUME)
    before_inspect = graph.color()
    graph.execute(INSPECT)
    inspected = graph.color()
    assert inspected != before_inspect, "Opt-in diagnostic did not draw"
    assert bus_pixels(inspected, graph.size[0]) == bus_pixels(before_inspect, graph.size[0])
    graph.execute(EOF)
    assert bus_pixels(graph.color(), graph.size[0]) == bus_pixels(third, graph.size[0])
    assert graph.receipt() == CONSUMED + WORDS
    print("PASS: diagnostic draws outside the bus while EOF restores the 96 × 24 rectangle")

    for width, height in ((127, 56), (128, 55)):
        small = RenderChains(gl, jar, width, height)
        original = scene(*small.size, 7)
        gl.upload(small.main, original)
        for resource in (EOF, PUBLISH, CONSUME, EOF):
            small.execute(resource)
        assert small.color() == original and small.receipt() == bytes(12)
    print("PASS: screens too small for the rectangle leave color and receipt untouched")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("client_jar", type=Path, help="installed vanilla Minecraft Java 26.4 client JAR")
    args = parser.parse_args()
    with ZipFile(args.client_jar) as jar:
        version = json.loads(jar.read("version.json"))
        assert version["id"] == "26.4.1", f"Unexpected client version: {version['id']}"
        check(OffscreenGL(), jar)


if __name__ == "__main__":
    main()

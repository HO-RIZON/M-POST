"""Check the actual framebuffer dots, including all dense RGB and shadow bytes."""
from PIL import Image

MARKS = [
    [(251,19,173), (37,239,119), (89,67,253)],
    [(233,71,151), (31,193,249), (199,109,53)],
    [(239,91,29), (157,211,61), (73,45,221)],
]

def verify_pixels(directory):
    sizes = []
    for case in ("corner", "corner-registers", "corner-dense"):
        with Image.open(directory / (case + ".png")) as raw:
            frame = raw.convert("RGB")
        occupied = set()
        sizes.append(frame.size)
        slots = range(12) if case == "corner-registers" else (0,1,2,6,7,8)
        for slot in slots:
            bank, role = divmod(slot, 3)
            def check(x, y, expected):
                pos = (2 + 40 * role + x, 2 + 40 * bank + y)
                assert pos not in occupied, (case, slot, pos, "collision")
                occupied.add(pos)
                actual = frame.getpixel(pos)
                assert actual == expected, (case, slot, pos, actual, expected)
            a, b, c = MARKS[role]
            ident = (17 + bank // 2, 0, bank % 2)
            check(0,0,a)
            if case == "corner-dense" and role < 2:
                check(32,0,b)
                check(0,32,c)
                check(2,16,ident)
                for i in range(512):
                    x, y = 4 + 2 * (i % 16), 4 + i // 16
                    values = tuple((v & 255) ^ (17 * slot) for v in (
                        i, 13*i+127, 41*i+1, 255-i, 5*i+128, 17*i+254))
                    check(x,y,values[:3])
                    check(x+1,y+1,values[3:])
            else:
                check(1,1,c)
                check(4,0,b)
                check(2,0,ident)
                check(8,0,(77,80,3) if role == 2 else (23+slot,127-slot,255-slot))
                check(9,1,(67,84,1) if role == 2 else (254-slot,128+slot,1+slot))
    assert sizes[0] != sizes[1], ("window resize", sizes)
    print("Corner framebuffer sizes:", sizes)

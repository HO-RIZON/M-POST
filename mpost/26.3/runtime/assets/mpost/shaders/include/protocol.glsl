// Experimental profile. All offsets are RGBA8 pixels in row zero of Main.
const int PEERS = 9;
const int STRIDE = 16;
const int CONTROL_BASE = 1 + PEERS * STRIDE;
const int RECEIPT_BASE = CONTROL_BASE + 4;
const int WIDTH = RECEIPT_BASE + PEERS;
bool cmdSource(uint key) { return key >= 3u && key <= 12u; }
const int WINDOW_WORDS=128;
const int WINDOW_ROWS=4;
const int HEIGHT=1+2*PEERS*WINDOW_ROWS;
const uvec4 OPEN = uvec4(77, 80, 1, 161);
const uvec4 SEALED = uvec4(77, 80, 1, 162);
const uvec4 HALT = uvec4(77, 80, 1, 163);
const int ALLOC = 1, PUT = 2, ACK = 3, FREE = 4, EXIT = 5;
const int WRITING = 1, READY = 2, DONE = 3, EXPIRED = 4, CLOSED = 5;
const int REJECT = 6;
// Slot: descriptor, identity, extent, progress, current word, request[2], body, commit.
uvec4 at(sampler2D s, ivec2 xy) { return uvec4(round(texelFetch(s, xy, 0) * 255.0)); }
uvec4 row(sampler2D s, int x) { return at(s, ivec2(x, 0)); }
vec4 color(uvec4 b) { return vec4(b) / 255.0; }
int pair16(uvec2 b) { return int(b.x + 256u*b.y); }
uvec2 bytes16(int n) { return uvec2(n & 255, (n >> 8) & 255); }
bool fits(sampler2D s) { return all(greaterThanEqual(textureSize(s,0),ivec2(WIDTH,HEIGHT))); }
int slot(int pid) { return 1 + pid * STRIDE; }
bool live(uint state) { return state == uint(WRITING) || state == uint(READY) || state == 7u; }
uvec4 stamp(uvec4 a, uvec4 b, uvec4 body) {
    return (a ^ b.yzwx ^ body.zwxy ^ uvec4(137, 19, 83, 217));
}
ivec2 ramXY(int bank, int address) {
    return ivec2(address & 255, (address >> 8) + bank * 256);
}

uint asUint(uvec4 b) { return b.r | (b.g<<8u) | (b.b<<16u) | (b.a<<24u); }
uvec4 asBytes(uint n) { return uvec4(n,n>>8u,n>>16u,n>>24u) & 255u; }
uint hashWord(uint hash,uvec4 bytes) {
    for (int i=0;i<4;++i) hash=(hash^bytes[i])*16777619u;
    return hash;
}

ivec2 windowPixel(int pid,bool rx,int index) {
    int group=pid+(rx ? PEERS : 0);
    return ivec2(index%32,1+group*WINDOW_ROWS+index/32);
}
uint windowHash(sampler2D s,int pid,bool rx,int count,uint initial) {
    uint hash=initial;
    for (int i=0;i<count;++i) hash=hashWord(hash,at(s,windowPixel(pid,rx,i)));
    return hash;
}

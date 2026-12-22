# Deterministic, opaque 1024 RGB icon; no external dependencies.
import struct,zlib,pathlib
N=1024
def inside(x,y,x1,y1,x2,y2,r=28):
    if not (x1<=x<x2 and y1<=y<y2): return False
    dx=x-max(x1+r,min(x,x2-r));dy=y-max(y1+r,min(y,y2-r))
    return dx*dx+dy*dy<=r*r
def pixel(x,y):
    bg=(243,239,230)
    if inside(x,y,181,147,843,873,96): bg=(49,43,38)
    for i in range(3):
        yy=235+i*187
        if inside(x,y,259,yy,765,yy+140,34): bg=(250,247,239) if i!=1 else (194,148,105)
        if inside(x,y,303,yy+43,420,yy+62,9): bg=(76,58,46)
        if inside(x,y,303,yy+85,688,yy+101,8): bg=(125,103,84)
    return bg
raw=b"".join(b"\0"+bytes(c for x in range(N) for c in pixel(x,y)) for y in range(N))
def chunk(name,data): return struct.pack(">I",len(data))+name+data+struct.pack(">I",zlib.crc32(name+data)&0xffffffff)
png=b"\x89PNG\r\n\x1a\n"+chunk(b'IHDR',struct.pack(">IIBBBBB",N,N,8,2,0,0,0))+chunk(b'IDAT',zlib.compress(raw,9))+chunk(b'IEND',b'')
pathlib.Path("ios/PlotBoxApp/Assets.xcassets/AppIcon.appiconset/AppIcon.png").write_bytes(png)

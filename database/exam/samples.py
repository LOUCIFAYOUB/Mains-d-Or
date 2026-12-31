"""Generate original geometric textile-pattern placeholder PNGs, no external assets."""
from pathlib import Path
import struct,zlib
def png(i):
 def block(tag,data):
  return struct.pack('>I',len(data))+tag+data+struct.pack('>I',zlib.crc32(tag+data))
 palettes=['164e63','9a3412','486044','66384d','204859','934632','35493b']
 colors=[bytes.fromhex(c) for c in (palettes[i%7],'f6e6c6','d8a14f','fff9ed')]
 size=32+4*(i%4)
 def pixel(x,y):
  a,b=abs(x%size-size//2),abs(y%size-size//2)
  r=a+b
  if r<4:return colors[2]
  if abs(r-size//3)<2:return colors[1]
  if max(a,b)<size//4:return colors[0]
  if r>size*0.77:return colors[3]
  return colors[2 if min(a,b)<1 else 0]
 raw=b''.join(b'\x00'+b''.join(pixel(x,y) for x in range(480)) for y in range(320))
 return b'\x89PNG\r\n\x1a\n'+block(b'IHDR',struct.pack('>IIBBBBB',480,320,8,2,0,0,0))+block(b'IDAT',zlib.compress(raw))+block(b'IEND',b'')
if __name__=='__main__':
 for i in range(7):
  (Path(__file__).parent/f'placeholder-{i+1}.png').write_bytes(png(i))

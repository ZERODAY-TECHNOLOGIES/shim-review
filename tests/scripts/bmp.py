import struct,sys
w,h=64,64
px=struct.pack('<I',0x00336699)*(w*h)
# BITMAPV4-like header (108 bytes) with R,G,B,A masks, compression 3 (BI_BITFIELDS)
dib=struct.pack('<IiiHHIIiiII',108,w,h,1,32,3,len(px),2835,2835,0,0)+struct.pack('<IIII',0xFF0000,0xFF00,0xFF,0xFF000000)
dib+=b'\0'*(108-len(dib))
open(sys.argv[1],'wb').write(struct.pack('<2sIHHI',b'BM',14+108+len(px),0,0,14+108)+dib+px)

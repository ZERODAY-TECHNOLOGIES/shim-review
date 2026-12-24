# tcglog.py FILE OUT|-: finds (or takes) a crypto agile TCG log, prints the PCR 7 events and the replayed sha256 PCR 7
import sys,struct,hashlib
d=open(sys.argv[1],'rb').read(); out=sys.argv[2]
def parse(b):
    # first event: TCG_PCR_EVENT (SHA1) with the Spec ID header
    pcr,typ=struct.unpack_from('<II',b,0); sz=struct.unpack_from('<I',b,28)[0]
    if pcr!=0 or typ!=3 or b[32:47]!=b'Spec ID Event03' or sz>4096: return None
    h=b[32:32+sz]; n=struct.unpack_from('<I',h,24)[0]; algs={}
    for i in range(n): a,l=struct.unpack_from('<HH',h,28+4*i); algs[a]=l
    p=32+sz; ev=[]
    while p+12<=len(b):
        pcr,typ,cnt=struct.unpack_from('<III',b,p)
        if pcr>23 or typ==0 and cnt==0 or cnt==0 or cnt>8: break
        q=p+12; dg={}
        ok=True
        for _ in range(cnt):
            a=struct.unpack_from('<H',b,q)[0]
            if a not in algs: ok=False; break
            dg[a]=b[q+2:q+2+algs[a]]; q+=2+algs[a]
        if not ok: break
        l=struct.unpack_from('<I',b,q)[0]
        if l>1<<20: break
        ev.append((pcr,typ,dg.get(11),b[q+4:q+4+l])); p=q+4+l
    return ev,p
best=None; i=0
while True:
    i=d.find(b'Spec ID Event03\0',i)
    if i<0: break
    if i>=32:
        try: r=parse(d[i-32:i-32+(1<<20)])
        except Exception: r=None
        if r and (best is None or len(r[0])>len(best[0])): best=(r[0],r[1],i-32)
    i+=16
if not best: print('no TCG log found'); sys.exit(1)
ev,l,o=best
if out!='-': open(out,'wb').write(d[o:o+l])
T={0x80000001:'EV_EFI_VARIABLE_DRIVER_CONFIG',0x800000e0:'EV_EFI_VARIABLE_AUTHORITY',4:'EV_SEPARATOR',5:'EV_ACTION',0x80000007:'EV_EFI_ACTION'}
def cn(x):
    from cryptography import x509
    s=x.find(b'\x30\x82')
    while s>=0:
        n=struct.unpack('>H',x[s+2:s+4])[0]+4
        try: return x509.load_der_x509_certificate(x[s:s+n]).subject.rfc4514_string()
        except Exception: s=x.find(b'\x30\x82',s+1)
    return ''
v=b'\0'*32; print(f'{len(ev)} events, PCR 7:')
for pcr,typ,dg,data in ev:
    if pcr!=7: continue
    v=hashlib.sha256(v+dg).digest(); t=''
    if typ in(0x80000001,0x800000e0) and len(data)>32:
        nl,vl=struct.unpack_from('<QQ',data,16); name=data[32:32+2*nl].decode('utf-16-le','replace'); val=data[32+2*nl:32+2*nl+vl]
        t=f'{name} ({vl} bytes) {cn(val)}'
        if name=='SbatLevel': t+=repr(val)
    print(f'  {T.get(typ,hex(typ)):30} {dg.hex()[:16]}  {t}')
print('PCR 7 sha256 replayed:',v.hex())

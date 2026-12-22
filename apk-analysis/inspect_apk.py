import pathlib, zipfile, struct, os, xml.etree.ElementTree as ET
p=pathlib.Path('apk-analysis'); z=zipfile.ZipFile(os.path.expanduser('~/Downloads/app (1).apk'))
for name in ['AndroidManifest.xml','classes.dex','classes2.dex','lib/arm64-v8a/libapp.so']:
 b=z.read(name); (p/pathlib.Path(name).name).write_bytes(b)
for name in ['classes.dex','classes2.dex']:
 b=(p/name).read_bytes(); count, off=struct.unpack_from('<II',b,56); strings=[]
 for i in range(count):
  pos=struct.unpack_from('<I',b,off+4*i)[0]
  while b[pos]&128: pos+=1
  pos+=1; end=b.index(0,pos); strings.append(b[pos:end].decode('utf8','replace'))
 (p/(name+'.strings.txt')).write_text('\n'.join(strings),encoding='utf8')
 print(name,'strings',count)
b=(p/'AndroidManifest.xml').read_bytes(); u16=lambda i:struct.unpack_from('<H',b,i)[0]; u32=lambda i:struct.unpack_from('<I',b,i)[0]
s=[]; stack=[]; root=None; idx=u16(2)
def readlen(o,utf8):
 if utf8:
  v=b[o]; return (((v&127)<<8)|b[o+1],o+2) if v&128 else (v,o+1)
 v=u16(o); return (((v&32767)<<16)|u16(o+2),o+4) if v&32768 else (v,o+2)
def st(i): return s[i] if i!=0xffffffff and i<len(s) else ''
while idx+8<=len(b):
 typ,head,size=struct.unpack_from('<HHI',b,idx)
 if size<8: break
 if typ==1:
  count,_,flags,start,_=struct.unpack_from('<IIIII',b,idx+8); utf8=bool(flags&256)
  for j in range(count):
   o=idx+start+u32(idx+head+4*j); ln,o=readlen(o,utf8)
   if utf8: ln,o=readlen(o,True)
   s.append(b[o:o+ln*(1 if utf8 else 2)].decode('utf8' if utf8 else 'utf-16le','replace'))
 elif typ==0x102:
  ns,nm=struct.unpack_from('<II',b,idx+16); astart,asz,acount=struct.unpack_from('<HHH',b,idx+24); node=ET.Element(st(nm))
  for j in range(acount):
   o=idx+16+astart+j*asz; ans,an,raw=struct.unpack_from('<III',b,o); dtype=b[o+15]; val=u32(o+16)
   key=('{'+st(ans)+'}' if st(ans) else '')+st(an)
   value=st(raw) if raw!=0xffffffff else st(val) if dtype==3 else ('true' if val else 'false') if dtype==18 else '@0x%08x'%val if dtype==1 else str(val)
   node.set(key,value)
  if stack: stack[-1].append(node)
  else: root=node
  stack.append(node)
 elif typ==0x103: stack.pop()
 idx+=size
ET.register_namespace('android','http://schemas.android.com/apk/res/android'); ET.indent(root); ET.ElementTree(root).write(p/'manifest-decoded.xml',encoding='utf-8',xml_declaration=True)
print(ET.tostring(root,encoding='unicode')[:13000])

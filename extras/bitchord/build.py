from archive import *
import hashlib,os
css=next(v for k,v in files.items() if k.startswith('renderer/') and k.endswith('.css'))
content=read(css)+b'\n'+pathlib.Path('theme.css').read_bytes()+b'\n'+pathlib.Path('disc.css').read_bytes()
payload=bytearray(data[start:])
def append(css,content):
    css.update(offset=str(len(payload)),size=len(content))
    meta=css['integrity']
    digest=lambda b:hashlib.sha256(b).hexdigest()
    bs=meta['blockSize']
    meta.update(hash=digest(content),blocks=[digest(content[i:i+bs]) for i in range(0,len(content),bs)])
    payload.extend(content)
append(css,content)
from disc import inject
entry,=[v for k,v in files.items() if k.startswith("renderer/assets/index-") and k.endswith(".js")]
try:
    append(entry,inject(read(entry).decode()))
except ValueError as err:
    print(err, "Using original player")
h=json.dumps(header,separators=(',',':'),ensure_ascii=False).encode()
n=(len(h)+3)//4*4
out=struct.pack('<IIII',4,n+8,n+4,len(h))+h.ljust(n,b'\0')+payload
p=pathlib.Path('resources/app.asar.tmp')
p.write_bytes(out)
p.replace('resources/app.asar')

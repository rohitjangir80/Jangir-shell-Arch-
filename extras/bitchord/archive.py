import json,struct,pathlib
data=pathlib.Path('/opt/BitChord/resources/app.asar').read_bytes()
start=8+struct.unpack_from('<I',data,4)[0]
header=json.loads(data[16:16+struct.unpack_from('<I',data,12)[0]])
def walk(obj,p=''):
 for k,v in obj['files'].items():
  if 'files' in v:yield from walk(v,p+k+'/')
  else:yield p+k,v
files=dict(walk(header))
def read(v):
 i=start+int(v['offset'])
 return data[i:i+v['size']]
if __name__=='__main__':
 for k,v in files.items():
  if 'node_modules' not in k and (k.endswith('.css') or v['size']>500000):print(k,v['size'])

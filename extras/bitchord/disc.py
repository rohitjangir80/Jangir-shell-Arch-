import subprocess
def inject(s):
 def patch(old,new):
  nonlocal s
  if s.count(old)!=1: raise ValueError("Unsupported player layout")
  s=s.replace(old,new)
 patch('"data-panel-open":e!==null,children:', '"data-disc":i&&n==="closed"&&(!e||e==="lyrics")? "on":void 0,"data-panel-open":e!==null,children:')
 patch('"data-pill-artwork":!0,','"data-spin":t==="playing"&&!o?"yes":"no","data-video-art":o?"yes":"no","data-pill-artwork":!0,')
 patch('qt(e.artworkUrl,34)','qt(e.artworkUrl,640)')
 patch('(0,z.jsx)(Sh,{scrubber:i})]','''(0,z.jsx)(Sh,{scrubber:i}),
 (0,z.jsxs)("button",{className:"bc-sleeve",type:"button",onClick:()=>r(true),"aria-label":"Open full screen player",children:[
 (0,z.jsx)("span",{className:"bc-caption",children:u?.title||u?.name||"Now Playing"}),
 e.artworkUrl?(0,z.jsx)("img",{src:qt(e.artworkUrl,640),alt:"",referrerPolicy:"no-referrer"}):(0,z.jsx)("span",{className:"bc-empty",children:"♫"}),
 (0,z.jsx)("strong",{children:c}),(0,z.jsx)("small",{children:l})]})]''')
 patch("tabIndex:e?0:-1,onPointerDown:()=>{o||f(!0)}","tabIndex:e||document.querySelector('[data-disc=on] [data-video-art=no]')&&matchMedia('(min-width:1180px) and (min-height:680px)').matches?0:-1,onPointerDown:()=>{o||f(!0)}")
 # Keep the panel and player in the same stacking context.
 patch(',(0,z.jsx)(ug,{})]}),(0,z.jsx)($h,{})', ']}),(0,z.jsx)(ug,{}),(0,z.jsx)($h,{})')
 subprocess.run(['node','--input-type=module','--check'],input=s.encode(),check=True)
 return s.encode()

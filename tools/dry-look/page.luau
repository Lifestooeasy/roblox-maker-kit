-- page.luau: boxes (layout.luau) -> one HTML file that draws them. No server, no other files: open it in any browser.
--   page(title, device, frames, pictures, fps) -> text. One frame: a picture. More: it plays them over and over.
local serde = require("@lune/serde")

local DRAW = [==[
const D=window.DATA,dev=D.device,stage=document.getElementById('s');
const rgba=(c,a)=>`rgba(${c[0]},${c[1]},${c[2]},${a})`;
const fonts={FredokaOne:"'Fredoka One','Fredoka',ui-rounded",BuilderSans:"'Builder Sans',system-ui",GothamSSm:"Montserrat,system-ui"};
function box(x,y,w,h,parent){const e=document.createElement('div');Object.assign(e.style,{position:'absolute',left:x+'px',top:y+'px',width:w+'px',height:h+'px'});(parent||stage).appendChild(e);return e}
function mixed(g,bg,a){if(!g)return rgba(bg,a);
  const times=[...new Set([...g.colours.map(c=>c[0]),...g.alphas.map(c=>c[0])])].sort((p,q)=>p-q);
  const at=(list,t,f)=>{let i=0;while(i<list.length-2&&list[i+1][0]<t)i++;const p=list[i],q=list[Math.min(i+1,list.length-1)];return f(p[1],q[1],q[0]>p[0]?(t-p[0])/(q[0]-p[0]):0)};
  const stops=times.map(t=>{const c=at(g.colours,t,(p,q,k)=>p.map((v,i)=>v+(q[i]-v)*k)),al=at(g.alphas,t,(p,q,k)=>p+(q-p)*k);
    return rgba(c.map((v,i)=>Math.round(v*bg[i]/255)),a*al)+' '+t*100+'%'});
  return `linear-gradient(${g.turn+90}deg,${stops.join(',')})`}
function draw(items){stage.textContent='';
  for(const it of items){
    const holder=box(0,0,dev.w,dev.h),c=it.clip;holder.style.clipPath=`inset(${c.y}px ${dev.w-c.x-c.w}px ${dev.h-c.y-c.h}px ${c.x}px)`;holder.style.pointerEvents='none';
    const e=box(it.x,it.y,it.w,it.h,holder);e.title=it.path;e.style.borderRadius=it.radius+'px';e.style.pointerEvents='auto';
    if(it.bg.alpha>0)e.style.background=mixed(it.gradient,it.bg.color,it.bg.alpha);
    if(it.stroke)e.style.boxShadow=`0 0 0 ${it.stroke.width}px ${rgba(it.stroke.color,it.stroke.alpha)}`;
    if(it.image){const src=D.pictures[it.image.id];
      if(src){e.style.backgroundImage=`url("${src}")`;e.style.backgroundSize=it.image.fit==='Fit'?'contain':'100% 100%';e.style.backgroundRepeat='no-repeat';e.style.backgroundPosition='center';e.style.opacity=it.image.alpha}
      else placeholder(e,it.name)}
    if(it.viewport)placeholder(e,it.name+' (3D)');
    const t=it.text;if(!t)continue;
    t.lines.forEach((line,i)=>{
      const l=box(t.box.x,t.box.y+i*t.line,t.box.w,t.line,holder);
      Object.assign(l.style,{whiteSpace:'nowrap',display:'flex',justifyContent:t.x==='Left'?'flex-start':t.x==='Right'?'flex-end':'center',alignItems:'center',font:`${t.weight} ${t.size}px ${fonts[t.family]||'Montserrat,system-ui'}`,color:rgba(t.color,t.alpha)});
      const span=document.createElement('span');span.textContent=line;l.appendChild(span);
      if(t.stroke){span.style.webkitTextStroke=`${t.stroke.width*2}px ${rgba(t.stroke.color,t.stroke.alpha)}`;span.style.paintOrder='stroke fill'}
      // never wider than the layout reckoned with, whatever font this computer has
      const real=span.getBoundingClientRect().width/scale;if(real>t.box.w+.5)span.style.transform=`scaleX(${t.box.w/real})`;
    })
  }
  if(dev.bar){for(const x of [dev.safe.left+10,dev.safe.left+62]){const b=box(x,dev.safe.top+7,44,44);b.style.borderRadius='22px';b.style.background='rgba(20,20,24,.65)';b.title="Roblox's own button"}}
}
function placeholder(e,name){e.style.backgroundImage='repeating-linear-gradient(45deg,rgba(255,255,255,.25) 0 6px,rgba(0,0,0,.18) 6px 12px)';e.style.outline='1px dashed #fff';const s=document.createElement('span');s.textContent=name;s.style.cssText='font:10px system-ui;color:#fff;text-shadow:0 0 2px #000';e.appendChild(s)}
let scale=1;
const q=new URLSearchParams(location.search);
function fit(){scale=q.has('shot')?1:Math.min(1,(innerWidth-20)/dev.w,(innerHeight-20)/dev.h);stage.style.transform=`scale(${scale})`}
fit();
let n=q.has('frame')?+q.get('frame'):0;draw(D.frames[n]);
if(D.frames.length>1&&!q.has('frame'))setInterval(()=>{n=(n+1)%D.frames.length;draw(D.frames[n])},1000/D.fps);
]==]

local function safeJson(value: any): string
	return (string.gsub(serde.encode("json", value), "</", "<\\/"))
end

return function(title: string, device: any, frames: { any }, pictures: any, fps: number?): string
	local data = { device = device, frames = frames, pictures = pictures or {}, fps = fps or 12 }
	local head = `<!doctype html><meta charset="utf-8"><title>{title}</title><style>*\{margin:0;padding:0;box-sizing:border-box}body\{background:#15151a}`
		.. `#s\{position:relative;width:{device.w}px;height:{device.h}px;overflow:hidden;transform-origin:0 0;background:linear-gradient(#6fa8dc 0 55%,#5c8a4a 55%)}</style>`
	return head .. `<div id="s"></div><script>window.DATA={safeJson(data)};</script><script>{DRAW}</script>`
end

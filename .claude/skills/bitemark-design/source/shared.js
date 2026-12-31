// Ordered dithering: the one illustration technique of the system.
const BAYER=[0,8,2,10,12,4,14,6,3,11,1,9,15,7,13,5].map(v=>(v+.5)/16);
const css=n=>getComputedStyle(document.documentElement).getPropertyValue(n).trim();
const rgb=h=>[1,3,5].map(i=>parseInt(h.slice(i,i+2),16));
function dither(canvas,cell,shade){
  const box=canvas.getBoundingClientRect(),w=Math.max(1,Math.round(box.width/cell)),h=Math.max(1,Math.round(box.height/cell));
  canvas.width=w;canvas.height=h;
  const ctx=canvas.getContext('2d'),img=ctx.createImageData(w,h);
  const dark=document.documentElement.dataset.theme==='dark';
  const paper=rgb(css(dark?'--p-paper':'--p-ink')),red=rgb(css('--accent')),hot=rgb(css('--p-hot'));
  for(let y=0;y<h;y++)for(let x=0;x<w;x++){
    const s=shade(x,y,w,h);if(!s)continue;
    let [lum,tone]=s;if(!dark&&tone!=='red')lum=1-lum;
    const t=BAYER[(y%4)*4+x%4],i=(y*w+x)*4;
    let c=null;
    if(tone==='red'){c=lum-.62>t*.5?hot:lum>t*.8?red:null;if(!c&&!dark)c=[90,16,25]}
    else if(lum>t)c=paper;
    if(c){img.data[i]=c[0];img.data[i+1]=c[1];img.data[i+2]=c[2];img.data[i+3]=255}
  }
  ctx.putImageData(img,0,0);
}
const hash=(x,y)=>{const s=Math.sin(x*127.1+y*311.7)*43758.5453;return s-Math.floor(s)};
const step=(a,b,v)=>{v=Math.min(1,Math.max(0,(v-a)/(b-a)));return v*v*(3-2*v)};
// Height of a capture with a bite out of its corner: a slab with a title bar groove and three window dots.
const TEETH=[92,111,130,149,168,184].map(a=>[.96+.68*Math.cos(a*Math.PI/180),-.94+.68*Math.sin(a*Math.PI/180),.175]).concat([[.96,-.94,.68]]);
function capHeight(u,v){
  let d=Math.min(.93-Math.abs(u+.012*v),.93-Math.abs(v-.025*u));
  for(const [x,y,r] of TEETH)d=Math.min(d,Math.hypot(u-x,v-y)-r);
  if(d<0)return null;
  let z=.3*step(0,.13,d);
  z-=.06*(step(-.6,-.575,v)-step(-.545,-.52,v))*step(.1,.16,d);
  for(const x of [-.7,-.54,-.38])z-=.09*(1-step(.03,.06,Math.hypot(u-x,v+.74)));
  return z;
}
function cap(cx,cy,R,stars){
  return (x,y,w,h)=>{
    const u=(x-w*cx)/(h*R),v=(y-h*cy)/(h*R),z=capHeight(u,v);
    if(z===null){
      if(stars&&hash(x,y)>1-stars)return [.35+hash(y,x)*.6,hash(x+7,y)>.8?'red':'paper'];
      return null;
    }
    const e=.022,zx=capHeight(u+e,v),zy=capHeight(u,v+e);
    const nx=-((zx??0)-z)/e,ny=-((zy??0)-z)/e,l=Math.hypot(nx,ny,1);
    const d=(nx*-.55+ny*-.6+.62)/l,spec=Math.pow(Math.max(0,d),10);
    return [Math.min(1,Math.max(.04,d*.62-.04-(u+v)*.13+spec*.5)),'red'];
  };
}
// Pixelation is a mosaic of flat greys, never dithered: it must read as removed data.
function mosaic(canvas,cell){const b=canvas.getBoundingClientRect(),w=Math.round(b.width/cell),h=Math.round(b.height/cell);canvas.width=w;canvas.height=h;const x=canvas.getContext('2d'),g=['--surface3','--border-visible','--text4','--text3','--text2'].map(css);for(let j=0;j<h;j++)for(let i=0;i<w;i++){x.fillStyle=g[Math.floor(hash(i*3+1,j*5+2)*5)];x.fillRect(i,j,1,1)}}
const drawings=[];
function pixelate(sel,cell){const c=document.querySelector(sel);if(c)drawings.push(()=>mosaic(c,cell))}
function draw(sel,cell,shade){const c=document.querySelector(sel);if(c)drawings.push(()=>dither(c,cell,shade))}
function repaint(){drawings.forEach(f=>f())}
function setMode(m){document.documentElement.dataset.theme=m;document.querySelectorAll('.mode-btn').forEach(b=>b.classList.toggle('active',b.dataset.mode===m));repaint()}
document.querySelectorAll('.mode-btn').forEach(b=>b.addEventListener('click',()=>setMode(b.dataset.mode)));
document.querySelectorAll('a').forEach(a=>{if(!a.dataset.view)a.addEventListener('click',e=>e.preventDefault())});
addEventListener('resize',repaint);
addEventListener('load',()=>setMode(new URLSearchParams(location.search).get('mode')||document.documentElement.dataset.theme));

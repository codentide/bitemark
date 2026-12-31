import re,sys,yaml,pathlib
S=pathlib.Path(__file__).resolve().parent; O=S.parent
M=yaml.safe_load((O/'design-model.yaml').read_text()); P=M['primitives']['colors']; T=M['tokens']
def res(v):
    m=re.fullmatch(r'\{(\w+)\.(\w+)\}',v)
    if not m: return v
    d={str(k):x for k,x in P[m[1]].items()}; return d[m[2]]
def mode(n): return ''.join(f'--{k.replace("_","-")}:{res(v)};' for k,v in T['colors'][n].items())
ty=T['typography']
import urllib.parse
import random
def uri(w,h,d,extra=''):
    svg=f"<svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 {w} {h}' preserveAspectRatio='none'><path fill-rule='evenodd' d='{d}'/>{extra}</svg>"
    return 'url("data:image/svg+xml,'+urllib.parse.quote(svg)+'")'
f=lambda v:f'{v:.1f}'.rstrip('0').rstrip('.')
def slits(seed,w,h,n):
    # Hairline scratches through a big headline, lower right only.
    r=random.Random(seed); d=f'M0 0H{w}V{h}H0z'
    for _ in range(n):
        x=r.uniform(w*.02,w*.45); y=r.uniform(h*.74,h*.93); l=r.uniform(w*.2,w*.5); k=r.uniform(.8,2.2)
        d+=f'M{f(x)} {f(y)}L{f(x+l*.4)} {f(y-l*.012-k*.5)}L{f(x+l)} {f(y-l*.04)}L{f(x+l*.5)} {f(y-l*.016+k*.5)}z'
    return uri(w,h,d)
MASKS='--slits:'+slits(5,300,216,6)+';'
def font(t): return f"{t['weight']} {t['size']}/{t['line_height']} var(--font)"
root=':root{--font:"JetBrains Mono",ui-monospace,Menlo,monospace;'+''.join(f'--{k.replace("_","-")}:{font(ty[k])};' for k in ['display','heading','subheading','body','body_sm','caption','label'])
root+=''.join(f'--radius-{k}:{v}px;' for k,v in T['radii'].items())+''.join(f'--space-{k}:{v}px;' for k,v in T['spacing'].items())
root+=f"--tracking-display:{ty['display']['letter_spacing']};--fast:{T['motion']['duration_fast']};--normal:{T['motion']['duration_normal']};--ease:{T['motion']['easing']};{MASKS}--p-paper:{P['neutral'][200]};--p-ink:{P['neutral'][950]};--p-hot:{P['brand'][300]}}}"
VARS=root+f'\n[data-theme="dark"]{{{mode("dark")}--grain:.025;--shadow-window:{T['elevation']['window']}}}\n[data-theme="light"]{{{mode("light")}--grain:.05;--shadow-window:{T['elevation']['window_light']}}}\n'
FILTER=''
import math
MARK='<svg class="mark" viewBox="0 0 100 100" aria-hidden="true"><path fill="currentColor" fill-rule="evenodd" d="M52.0 97.5L95.5 96.0L97.0 5.0L46.0 3.0L3.0 6.0L4.5 95.0zM84.0 84.0L16.0 85.0L17.0 46.0L24.6 45.9L33.0 74.0L41.5 45.6L58.4 45.4L67.0 74.0L75.7 45.1L83.0 45.0z"/></svg>'
BAR='<div class="floating-bar"><button class="mode-btn" data-mode="light">Light</button><button class="mode-btn active" data-mode="dark">Dark</button></div>'
def prune(cssText,html):
    used=set(c for a in re.findall(r'class="([^"]*)"',html) for c in a.split())
    out=[]
    for sel,body in re.findall(r'([^{}]+)\{([^{}]*)\}',cssText):
        keep=[s for s in sel.strip().split(',') if all(c in used for c in re.findall(r'\.([A-Za-z][\w-]*)',s))]
        if keep: out.append(','.join(keep)+'{'+body+'}')
    return '\n'.join(out)
def arrow(m):
    # Seven points: tail, neck, barb, tip, barb, neck, tail. Same order as arrow_outline in core/document.blood.
    x1,y1,x2,y2,w=map(float,m[1].split(',')); dx,dy=x2-x1,y2-y1; L=math.hypot(dx,dy); W=w*min(1,L/(5*w)); ux,uy=dx/L,dy/L
    at=lambda d,o:f'{x1+ux*d-uy*o*W:.1f},{y1+uy*d+ux*o*W:.1f}'
    neck,barb=L-2.18*W,L-2.6*W
    return ' '.join([at(0,.24),at(neck,.24),at(barb,1),f'{x2:g},{y2:g}',at(barb,-1),at(neck,-.24),at(0,-.24)])
shared=(S/'shared.css').read_text(); js=(S/'shared.js').read_text(); K=T['iconography']['fallback_kit']['cdn']
for name in ['preview','component-library','landing-page','app-screen']:
    f=S/(name+'.html')
    if not f.exists(): continue
    src=f.read_text(); title,style,body,script=[x.strip() for x in re.split(r'^@@\w+\n',src,flags=re.M)[1:]]
    if name=='component-library':
        import lib; body=body.replace('@FOUND@',lib.foundations(M,res))
    body=re.sub(r'@ARROW ([\d.,-]+)@',arrow,body); body=FILTER+body.replace('@MARK@',MARK)+BAR
    html=f'''<!DOCTYPE html>
<html lang="en" data-theme="dark">
<head>
<meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>{title}</title>
<link rel="preconnect" href="https://fonts.googleapis.com"><link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=JetBrains+Mono:wght@400;500;700;800&display=swap">
<link rel="stylesheet" href="{K}">
<style>
{VARS}{prune(shared,body)}
{style}
</style>
</head>
<body>
{body}
<script>
{js}
{script}
</script>
</body>
</html>
'''
    (O/(name+'.html')).write_text(html); print(name,len(html))

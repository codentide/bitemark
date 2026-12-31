def table(h,rows): return '<table><tr>'+''.join(f'<th>{x}</th>' for x in h)+'</tr>'+''.join('<tr>'+''.join(f'<td>{c}</td>' for c in r)+'</tr>' for r in rows)+'</table>'
def grp(i,t,d,c,tb=''): return f'<div class="g" id="{i}"><h3>{t}</h3><p class="t2">{d}</p><div class="cv">{c}</div>{tb}</div>'
def foundations(M,res):
    P=M['primitives']['colors'];T=M['tokens'];o=''
    ramps=''.join(f'<p class="cap t3">{n}</p><div class="ramp">'+''.join(f'<i style="background:{v}" title="{k} {v}"></i>' for k,v in d.items())+'</div>' for n,d in P.items() if n!='white')
    dk,lt=T['colors']['dark'],T['colors']['light']
    o+=grp('color','Color','one red with two jobs: accent marks a state, accent-action is anything you can click or read.',f'<div class="full">{ramps}</div>',table(['Token','Dark','Light'],[[f'--{k.replace("_","-")}',f'<i class="dot" style="background:{res(dk[k])}"></i>{res(dk[k])}',f'<i class="dot" style="background:{res(lt[k])}"></i>{res(lt[k])}'] for k in dk]))
    ty=[(k,v) for k,v in T['typography'].items() if isinstance(v,dict)]
    o+=grp('type','Typography','one family. hierarchy comes from case, weight and grey, not from size.','<div class="full">'+''.join(f'<p class="ty" style="font:{v["weight"]} {v["size"]}/1.3 var(--font);letter-spacing:{v["letter_spacing"]}">'+('POINT HERE' if k=='display' else 'EXPORT OPTIONS' if k=='heading' else 'the arrow goes on top')+'</p>' for k,v in ty)+'</div>',table(['Token','Size','Weight','Line height'],[[f'--{k.replace("_","-")}',v['size'],v['weight'],v['line_height']] for k,v in ty]))
    o+=grp('radius','Radii','nothing is round except nodes on a line.',''.join(f'<div class="cell"><div class="bx" style="border-radius:{v}px"></div><span class="lb">{k}</span></div>' for k,v in T['radii'].items()),table(['Token','Value'],[[f'--radius-{k}',f'{v}px'] for k,v in T['radii'].items()]))
    o+=grp('space','Spacing','sections are 64 to 96 apart. inside a section everything sits on 8.','<div class="full">'+''.join(f'<p class="cap sb"><span>{k}</span><i style="width:{v}px"></i></p>' for k,v in T['spacing'].items())+'</div>')
    o+=grp('elev','Elevation','flat. only windows and dialogs cast a shadow.','<div class="cell"><div class="panel">panel</div><span class="lb">none</span></div><div class="cell"><div class="window" style="padding:24px 48px">window</div><span class="lb">--shadow-window</span></div>')
    o+=grp('icons','Icons','Phosphor Bold. always next to a word, except in small tool buttons.',''.join(f'<i class="ph-bold ph-{n} ic"></i>' for n in 'arrow-up-right rectangle text-t crop checkerboard arrow-u-up-left copy download-simple frame-corners crosshair-simple x check'.split()))
    return o

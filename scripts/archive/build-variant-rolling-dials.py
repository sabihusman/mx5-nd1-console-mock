"""ARCHIVED: this variant was accepted (drum, dragged left or right) and applied to dist/dashboard.html; the script no longer runs against the current source.

Build the "rolling dials" design variant from the current dashboard.

dist/dashboard.html (revision 34) is never modified. This script applies a list
of source patches plus a CSS block and writes dist/variant-roll.html.
dist/compare.html flips between the variant and the accepted revisions.

Variant changes (proposal, not accepted design). Dragging a dial in a Driving
slot switches it to the next dial in that slot. The rim and glass stay fixed, the
dial follows the finger, and on release it settles on the nearest face (a quick
flick carries to the next). A full switch takes 900 ms on
cubic-bezier(.65,0,.25,1) with no bounce. Needles and numbers keep updating.

  Chosen: drum, dragged left or right. The drum is a sprung, damped mass, so it lags the
  finger slightly, keeps its speed when released and settles without a bounce, and it sinks
  back a little mid-turn.

  ?fx=  chooses the transition:
    sphere  (default) each face is cut into 14 bands that bend round a ball as it
            turns, so the face curves away over the edge instead of tilting as a
            flat card. Flat again at rest.
    drum    the first mock-up: flat faces on the sides of a four-sided drum.
    flip    the dial turns over like a coin; the next dial is on its back.
    iris    the next dial opens from the centre like a camera aperture.
    sweep   the next dial is wiped in round the face, like a needle sweeping.
  ?roll= chooses the drag direction: x (default) up or down, y left or right.
"""
from pathlib import Path

root = Path(__file__).resolve().parents[1]
src = (root / 'dist/dashboard.html').read_text(encoding='utf-8')


def patch(text, old, new, count=1):
    found = text.count(old)
    if found != count:
        raise ValueError(f'expected {count} match(es), found {found}: {old[:70]!r}')
    return text.replace(old, new)


out = src

roll = r'''/* dial-roll:start */
// Angle of the turn, in degrees, for a drag of `along` pixels across a dial `size` pixels wide.
// A drag of one dial width is a full switch (90). axis 'x' is a vertical drag, 'y' a sideways one.
function dialRollAngle(along,size,axis){const a=Math.max(-90,Math.min(90,along/size*90));return axis==='x'?-a:a}
// Where a released switch should go: on to the next face (90 or -90) or back to the face it left (0).
// It carries on past halfway, or on a flick of at least 0.45 px/ms in the direction of travel.
function dialRollSettle(angle,velocity,axis){
 const flick=axis==='x'?-velocity:velocity,side=Math.sign(angle);
 if(!side)return 0;
 return Math.abs(angle)>=45||flick*side>=.45?side*90:0;
}
// How strongly the faces bend round the ball, in degrees of half-angle, for progress p (-1..1).
// Zero at rest and on arrival, so a settled dial is flat; fullest in the middle of the turn.
function dialRollBend(p,max=84){const k=Math.sin(Math.PI*Math.min(1,Math.abs(p)));return Math.max(.6,max*Math.pow(Math.max(0,k),.6))}
// y for x on a CSS cubic-bezier(x1,y1,x2,y2) curve.
function dialRollEase(x,x1,y1,x2,y2){
 if(x<=0)return 0;if(x>=1)return 1;let lo=0,hi=1,t=x;
 for(let i=0;i<24;i++){t=(lo+hi)/2;const bx=3*(1-t)*(1-t)*t*x1+3*(1-t)*t*t*x2+t*t*t;if(bx<x)lo=t;else hi=t}
 return 3*(1-t)*(1-t)*t*y1+3*(1-t)*t*t*y2+t*t*t;
}
/* dial-roll:end */
const ROLL_QUERY=new URLSearchParams(location.search);
const ROLL_AXIS=ROLL_QUERY.get('roll')==='x'?'x':'y',ROLL_FX=['sphere','drum','flip','iris','sweep'].includes(ROLL_QUERY.get('fx'))?ROLL_QUERY.get('fx'):'drum',ROLL_BANDS=14;
const rollTurn=a=>`rotate${ROLL_AXIS.toUpperCase()}(${a.toFixed(2)}deg)`;
let dialRoll=null;
function rollPaint(r,a){
 r.angle=a;const p=a/90,m=Math.abs(p),R=r.radius;
 if(ROLL_FX==='drum')r.stage.style.transform=`translateZ(${(-R*(1+.12*Math.sin(Math.PI*Math.min(1,m)))).toFixed(2)}px) ${rollTurn(a)}`;
 else if(ROLL_FX==='flip')r.stage.style.transform=rollTurn(a*2);
 else if(ROLL_FX==='iris'){r.newFace.style.clipPath=`circle(${(m*72).toFixed(2)}% at 50% 50%)`;r.oldFace.style.transform=`scale(${(1-.08*m).toFixed(4)})`;r.oldFace.style.opacity=(1-.55*m).toFixed(3)}
 else if(ROLL_FX==='sweep'){const deg=(m*360).toFixed(1),img=p>=0?`conic-gradient(from 180deg,#000 ${deg}deg,#0000 0)`:`conic-gradient(from 180deg,#0000 ${(360-m*360).toFixed(1)}deg,#000 0)`;r.newFace.style.webkitMaskImage=img;r.newFace.style.maskImage=img}
 else{ // sphere: every band sits on a ball of radius Rc at its own angle
  const bend=dialRollBend(p),rad=Math.PI/180,Rc=R/Math.sin(bend*rad),stretch=bend*rad/Math.sin(bend*rad),side=Math.sign(p)||1;
  for(const f of r.faces){const base=p*2*bend-(f.incoming?side*2*bend:0);
   for(const b of f.bands){const t=base+(ROLL_AXIS==='x'?-1:1)*b.offset/R*bend,c=Math.cos(t*rad),narrow=(.22+.78*Math.max(0,c)).toFixed(4);
    b.el.style.transform=`translateZ(${-Rc.toFixed(2)}px) ${rollTurn(t)} translateZ(${Rc.toFixed(2)}px) `+(ROLL_AXIS==='x'?`scale(${narrow},${stretch.toFixed(4)})`:`scale(${stretch.toFixed(4)},${narrow})`);
    b.dim.style.opacity=Math.min(.85,(1-Math.max(0,c))*1.15).toFixed(3)}}
 }
 const lit=ROLL_FX==='iris'||ROLL_FX==='sweep'?0:Math.sin(Math.min(1,m)*Math.PI),shift=(ROLL_AXIS==='x'?-p:p)*R*1.5;
 r.sheen.style.transform=ROLL_AXIS==='x'?`translateY(${shift.toFixed(1)}px)`:`translateX(${shift.toFixed(1)}px)`;r.sheen.style.opacity=lit.toFixed(3);r.shade.style.opacity=lit.toFixed(3);
}
// Start a switch in one slot. The layout changes straight away so the incoming dial is the real one,
// drawn in place with its own styling; the outgoing face is carried over and shown beside it.
function rollBegin(slot,direction){
 const oldInst=document.querySelector(`.driving-layout>.instrument[data-slot="${slot}"]`),oldLens=oldInst?.querySelector('.lens'),oldSvg=oldLens?.querySelector(':scope>svg');
 if(!oldSvg)return null;
 const next=cycleDrivingGauge(drivingSlots,drivingDecks,slot,direction);if(next[slot]===drivingSlots[slot])return null;
 const oldBg=getComputedStyle(oldLens).background,prev={...drivingSlots};
 drivingSlots=next;render();
 const lens=document.querySelector(`.driving-layout>.instrument[data-slot="${slot}"] .lens`),newSvg=lens.querySelector(':scope>svg'),newBg=getComputedStyle(lens).background;
 const radius=lens.clientWidth/2,size=radius*2,turn=direction>0?(ROLL_AXIS==='x'?-90:90):(ROLL_AXIS==='x'?90:-90);
 const stage=document.createElement('div');stage.className='roll-stage roll-'+ROLL_FX;
 const r={slot,direction,prev,lens,stage,newSvg,radius,size,angle:0,faces:[]};
 if(ROLL_FX==='sphere'){
  const bands=(svg,bg,incoming)=>{const list=[],h=size/ROLL_BANDS;
   for(let i=0;i<ROLL_BANDS;i++){const el=document.createElement('div'),copy=svg.cloneNode(true),dim=document.createElement('i');el.className='roll-band';
    el.style.cssText=ROLL_AXIS==='x'?`left:0;width:${size}px;top:${(radius-h/2-.4).toFixed(2)}px;height:${(h+.8).toFixed(2)}px`:`top:0;height:${size}px;left:${(radius-h/2-.4).toFixed(2)}px;width:${(h+.8).toFixed(2)}px`;
    el.style.background=bg;el.style.backgroundRepeat='no-repeat';el.style.backgroundSize=`${size}px ${size}px`;el.style.backgroundPosition=ROLL_AXIS==='x'?`0 ${(-i*h).toFixed(2)}px`:`${(-i*h).toFixed(2)}px 0`;
    copy.style.cssText=`position:absolute;width:${size}px;height:${size}px;`+(ROLL_AXIS==='x'?`left:0;top:${(-i*h).toFixed(2)}px`:`top:0;left:${(-i*h).toFixed(2)}px`);
    el.append(copy,dim);stage.append(el);list.push({el,dim,offset:(i+.5)*h-radius})}
   r.faces.push({incoming,bands:list})};
  bands(oldSvg,oldBg,false);bands(newSvg,newBg,true);newSvg.remove();
 }else{
  const face=(svg,bg)=>{const f=document.createElement('div');f.className='roll-face';f.style.background=bg;f.append(svg);stage.append(f);return f};
  r.oldFace=face(oldSvg,oldBg);r.newFace=face(newSvg,newBg);
  if(ROLL_FX==='drum'){r.oldFace.style.transform=`translateZ(${radius}px)`;r.newFace.style.transform=`${rollTurn(turn)} translateZ(${radius}px)`}
  if(ROLL_FX==='flip')r.newFace.style.transform=rollTurn(180);
 }
 r.shade=document.createElement('div');r.shade.className='roll-shade';
 r.sheen=document.createElement('div');r.sheen.className='roll-sheen roll-sheen-'+ROLL_AXIS;
 lens.prepend(stage,r.shade,r.sheen);lens.classList.add('is-rolling');lens.style.perspective=(radius*(ROLL_FX==='sphere'?7:4.4))+'px';
 rollPaint(r,0);return r;
}
function rollEnd(r,keep){
 if(r.done)return;r.done=true;cancelAnimationFrame(r.frame);clearTimeout(r.timer);if(dialRoll===r)dialRoll=null;
 if(keep){r.lens.prepend(r.newSvg);r.stage.remove();r.shade.remove();r.sheen.remove();r.lens.classList.remove('is-rolling');r.lens.style.perspective='';saveDrivingLayout();
  const inst=r.lens.closest('.instrument');$('toast').textContent=(inst?.dataset.gauge||'dial').replace(/\b\w/g,c=>c.toUpperCase())+' selected';}
 else{drivingSlots=r.prev;render()}
}
// The drum has weight. It is a sprung, damped mass that chases a target angle: the finger while
// dragging, then the face it is settling on. Because it carries its own speed, letting go continues
// the motion smoothly instead of restarting it, and it comes to rest without bouncing.
function rollTick(r,now){
 if(r.done)return;const dt=Math.min(.05,Math.max(0,(now-r.last)/1000));r.last=now;
 const w=r.settling?9:22,n=Math.max(1,Math.ceil(dt/.004)),h=dt/n;let a=r.angle,v=r.vel;
 for(let i=0;i<n;i++){v+=(w*w*(r.target-a)-2*w*v)*h;a+=v*h}
 r.vel=v;rollPaint(r,Math.max(-90,Math.min(90,a)));
 if(r.settling&&Math.abs(r.target-a)<.2&&Math.abs(v)<3){rollPaint(r,r.target);rollEnd(r,r.target!==0);return}
 r.frame=requestAnimationFrame(t=>rollTick(r,t));
}
function rollFinish(r,to){
 r.settling=true;r.target=to;
 if(reduced){rollPaint(r,to);rollEnd(r,to!==0);return}
 r.timer=setTimeout(()=>{if(!r.done){rollPaint(r,to);rollEnd(r,to!==0)}},2600);
}
// Follow the finger. `along` is how far it has moved on the drag axis since the drag began.
function rollDrag(g,along){
 if(dialRoll?.settling)return;
 const direction=along<0?1:-1;
 if(dialRoll&&(dialRoll.slot!==g.slot||dialRoll.direction!==direction)){rollEnd(dialRoll,false);dialRoll=null}
 if(!dialRoll){dialRoll=rollBegin(g.slot,direction);if(!dialRoll)return;const r=dialRoll;r.vel=0;r.target=0;r.last=performance.now();r.frame=requestAnimationFrame(t=>rollTick(r,t))}
 dialRoll.target=dialRollAngle(along,dialRoll.size,ROLL_AXIS);
 cancelAnimationFrame(dialRoll.frame);rollTick(dialRoll,performance.now());
}
function rollRelease(g,along,velocity){
 const r=dialRoll;if(!r||r.settling)return;
 rollFinish(r,dialRollSettle(r.target,velocity,ROLL_AXIS));
}
function rollAbort(){const r=dialRoll;if(r&&!r.settling)rollEnd(r,false)}
'''
out = patch(out, "function commitDrivingLayout(", roll + "function commitDrivingLayout(")

# ---------------------------------------------------------------- gestures: drag on the chosen axis
out = patch(out,
    "  if(Math.abs(dy)>12&&Math.abs(dy)>Math.abs(dx)*1.25){clearGaugeMove();if(gaugeGesture)gaugeGesture.cancelled=true;return}\n"
    "  if(Math.abs(dx)>=12&&Math.abs(dx)>Math.abs(dy)*1.25){g.swiping=true;cancelDashboardSwipe();if(gaugeGesture)gaugeGesture.cancelled=true;moveSurface.setPointerCapture?.(g.id)}",
    "  const along=ROLL_AXIS==='x'?dy:dx,across=ROLL_AXIS==='x'?dx:dy;\n"
    "  if(Math.abs(across)>12&&Math.abs(across)>Math.abs(along)*1.25){clearGaugeMove();if(gaugeGesture)gaugeGesture.cancelled=true;return}\n"
    "  if(Math.abs(along)>=12&&Math.abs(along)>Math.abs(across)*1.25){g.swiping=true;cancelDashboardSwipe();if(gaugeGesture)gaugeGesture.cancelled=true;moveSurface.setPointerCapture?.(g.id)}")
out = patch(out,
    " if(g.active||g.swiping){e.preventDefault();e.stopImmediatePropagation();if(g.active)moveGaugeTarget(e.clientX,e.clientY)}",
    " if(g.active||g.swiping){e.preventDefault();e.stopImmediatePropagation();if(g.active)moveGaugeTarget(e.clientX,e.clientY);"
    "if(g.swiping){const along=ROLL_AXIS==='x'?dy:dx,now=performance.now();if(g.lastT)g.velocity=(along-g.lastAlong)/Math.max(1,now-g.lastT);g.lastAlong=along;g.lastT=now;rollDrag(g,along)}}")
out = patch(out,
    " if(g.swiping){if(direction)commitDrivingLayout(cycleDrivingGauge(drivingSlots,drivingDecks,g.slot,direction));return}",
    " if(g.swiping){const along=ROLL_AXIS==='x'?e.clientY-g.y:e.clientX-g.x;"
    "if(reduced){const d=Math.abs(along)>=24?(along<0?1:-1):0;if(d)commitDrivingLayout(cycleDrivingGauge(drivingSlots,drivingDecks,g.slot,d))}else rollRelease(g,along,performance.now()-(g.lastT||0)<90?g.velocity||0:0);return}")
out = patch(out,
    "moveSurface.addEventListener('pointercancel',()=>clearGaugeMove(),true);",
    "moveSurface.addEventListener('pointercancel',()=>{rollAbort();clearGaugeMove()},true);")

css = '''
/* dial-roll-variant:start */
/* The lens is the fixed window; the faces move behind it. */
.lens.is-rolling{overflow:hidden;border-radius:50%;perspective-origin:50% 50%;background:#050708!important}
.roll-stage{position:absolute;inset:0;z-index:1;transform-style:preserve-3d;will-change:transform}
.roll-face{position:absolute;inset:0;border-radius:50%;overflow:hidden;backface-visibility:hidden;-webkit-backface-visibility:hidden}
.roll-face>svg{display:block;position:relative;width:100%;height:100%;overflow:visible}
.roll-band{position:absolute;overflow:hidden;backface-visibility:hidden;-webkit-backface-visibility:hidden;will-change:transform}
.roll-band>svg{display:block;overflow:visible}
.roll-band>i{position:absolute;inset:0;background:#000;opacity:0;pointer-events:none}
/* Curved shading: the face darkens towards the rim while it turns, as a ball does. */
.roll-shade{position:absolute;inset:0;z-index:2;border-radius:50%;pointer-events:none;opacity:0;background:radial-gradient(circle at 50% 50%,#0000 40%,#0006 72%,#000d 100%)}
/* A soft band of light that crosses the face while it turns. */
.roll-sheen{position:absolute;z-index:2;pointer-events:none;opacity:0;will-change:transform,opacity}
.roll-sheen-x{inset:-25% 0;background:linear-gradient(180deg,#0000 34%,rgba(var(--light-color),.10) 45%,rgba(var(--light-color),.26) 50%,rgba(var(--light-color),.10) 55%,#0000 66%)}
.roll-sheen-y{inset:0 -25%;background:linear-gradient(90deg,#0000 34%,rgba(var(--light-color),.10) 45%,rgba(var(--light-color),.26) 50%,rgba(var(--light-color),.10) 55%,#0000 66%)}
/* dial-roll-variant:end */
'''
out = patch(out, '/* window-dots-cutouts:end */', '/* window-dots-cutouts:end */' + css)
out = out.replace('</title>', ' · Rolling dials variant</title>', 1)

(root / 'dist/variant-roll.html').write_text(out, encoding='utf-8', newline=chr(10))
print('Built dist/variant-roll.html')

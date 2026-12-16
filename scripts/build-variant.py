"""Build the "rolling dials" design variant from the current dashboard.

dist/dashboard.html (revision 34) is never modified. This script applies a list
of source patches plus a CSS block and writes dist/variant-roll.html.
dist/compare.html flips between the variant and the accepted revisions.

Variant changes (proposal, not accepted design), following the user's
"Rolling dial spec":
  Switching a dial in a Driving slot
    Today   a sideways swipe on a dial swaps it for the next one in that slot
            with no motion.
    Variant the faces sit on the sides of a drum inside the fixed rim and glass.
            Dragging the dial turns the drum, so the old face rolls away over
            one edge while the next rolls in from the other, and mid-roll both
            show, curved away from each other. The dial follows the finger; on
            release it settles on the nearest face, and a quick flick carries
            to the next. A full roll takes 900 ms on cubic-bezier(.65,0,.25,1)
            with no bounce.
    Axis    ?roll=x (default) rolls over the top or bottom with a vertical drag,
            as the spec asks. ?roll=y rolls sideways with a horizontal drag,
            which matches today's sideways swipe.
    Depth   fixed curved shading over the dial during the roll, and a soft band
            of light that crosses the face as it turns.
    Live    needles and numbers on both faces keep updating during the roll.
    Reduced motion switches instantly with no roll.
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

# ---------------------------------------------------------------- the roll
roll = r'''/* dial-roll:start */
// Angle of the drum, in degrees, for a drag of `along` pixels across a dial `size` pixels wide.
// A drag of one dial width is a quarter turn. axis 'x' is a vertical drag, 'y' a sideways one.
function dialRollAngle(along,size,axis){const a=Math.max(-90,Math.min(90,along/size*90));return axis==='x'?-a:a}
// Where a released roll should go: on to the next face (90 or -90) or back to the face it left (0).
// It carries on past halfway, or on a flick of at least 0.45 px/ms in the direction of travel.
function dialRollSettle(angle,velocity,axis){
 const flick=axis==='x'?-velocity:velocity,side=Math.sign(angle);
 if(!side)return 0;
 return Math.abs(angle)>=45||flick*side>=.45?side*90:0;
}
/* dial-roll:end */
const ROLL_AXIS=new URLSearchParams(location.search).get('roll')==='y'?'y':'x';
let dialRoll=null;
const rollTransform=(r,a)=>`translateZ(${-r.radius}px) rotate${ROLL_AXIS.toUpperCase()}(${a.toFixed(2)}deg)`;
function rollPaint(r,a){
 r.angle=a;r.drum.style.transform=rollTransform(r,a);
 const p=a/90,shift=(ROLL_AXIS==='x'?-p:p)*r.radius*1.5;
 r.sheen.style.transform=ROLL_AXIS==='x'?`translateY(${shift.toFixed(1)}px)`:`translateX(${shift.toFixed(1)}px)`;
 r.sheen.style.opacity=Math.sin(Math.min(1,Math.abs(p))*Math.PI).toFixed(3);
}
// Start a roll in one slot. The layout is switched straight away so the incoming dial is the real one,
// drawn in place with its own styling; the outgoing face is carried over and placed on the drum beside it.
function rollBegin(slot,direction){
 const oldInst=document.querySelector(`.driving-layout>.instrument[data-slot="${slot}"]`),oldLens=oldInst?.querySelector('.lens'),oldSvg=oldLens?.querySelector(':scope>svg');
 if(!oldSvg)return null;
 const next=cycleDrivingGauge(drivingSlots,drivingDecks,slot,direction);if(next[slot]===drivingSlots[slot])return null;
 const oldBg=getComputedStyle(oldLens).background,prev={...drivingSlots};
 drivingSlots=next;render();
 const lens=document.querySelector(`.driving-layout>.instrument[data-slot="${slot}"] .lens`),newSvg=lens.querySelector(':scope>svg'),newBg=getComputedStyle(lens).background;
 const radius=lens.clientWidth/2,turn=direction>0?(ROLL_AXIS==='x'?-90:90):(ROLL_AXIS==='x'?90:-90);
 const drum=document.createElement('div');drum.className='roll-drum';
 const face=(svg,bg,a)=>{const f=document.createElement('div');f.className='roll-face';f.style.background=bg;f.style.transform=`rotate${ROLL_AXIS.toUpperCase()}(${a}deg) translateZ(${radius}px)`;f.append(svg);drum.append(f);return f};
 face(oldSvg,oldBg,0);face(newSvg,newBg,turn);
 const shade=document.createElement('div');shade.className='roll-shade';
 const sheen=document.createElement('div');sheen.className='roll-sheen roll-sheen-'+ROLL_AXIS;
 lens.prepend(drum,shade,sheen);lens.classList.add('is-rolling');lens.style.perspective=(radius*4.4)+'px';
 const r={slot,direction,prev,lens,drum,shade,sheen,newSvg,radius,size:radius*2,angle:0,target:-turn};rollPaint(r,0);return r;
}
function rollEnd(r,keep){
 if(dialRoll===r)dialRoll=null;
 if(keep){r.lens.prepend(r.newSvg);r.drum.remove();r.shade.remove();r.sheen.remove();r.lens.classList.remove('is-rolling');r.lens.style.perspective='';saveDrivingLayout();
  const inst=r.lens.closest('.instrument');$('toast').textContent=(inst?.dataset.gauge||'dial').replace(/\b\w/g,c=>c.toUpperCase())+' selected';}
 else{drivingSlots=r.prev;render()}
}
// Turn the rest of the way to `to` (0 puts the old face back). A whole turn takes 900 ms.
function rollFinish(r,to,easing='cubic-bezier(.65,0,.25,1)'){
 const ms=Math.max(160,900*Math.abs(to-r.angle)/90),from=r.angle;r.settling=true;
 if(reduced||!r.drum.animate){rollPaint(r,to);rollEnd(r,to!==0);return}
 const a=r.drum.animate([{transform:rollTransform(r,from)},{transform:rollTransform(r,to)}],{duration:ms,easing,fill:'forwards'});
 r.sheen.animate([{opacity:r.sheen.style.opacity,transform:r.sheen.style.transform},{opacity:0,transform:r.sheen.style.transform}],{duration:ms,easing:'ease-in',fill:'forwards'});
 r.anim=a;a.finished.then(()=>rollEnd(r,to!==0)).catch(()=>{});
}
// Follow the finger. `along` is how far it has moved on the roll axis since the drag began.
function rollDrag(g,along){
 if(dialRoll?.settling){dialRoll.anim?.finish();return}
 const direction=along<0?1:-1;
 if(dialRoll&&(dialRoll.slot!==g.slot||dialRoll.direction!==direction)){rollEnd(dialRoll,false);dialRoll=null}
 if(!dialRoll){dialRoll=rollBegin(g.slot,direction);if(!dialRoll)return}
 rollPaint(dialRoll,dialRollAngle(along,dialRoll.size,ROLL_AXIS));
}
function rollRelease(g,along,velocity){
 const r=dialRoll;if(!r||r.settling)return;
 const to=dialRollSettle(r.angle,velocity,ROLL_AXIS);rollFinish(r,to,Math.abs(r.angle)<1?'cubic-bezier(.65,0,.25,1)':'cubic-bezier(.3,.7,.25,1)');
}
function rollAbort(){const r=dialRoll;if(r&&!r.settling)rollEnd(r,false)}
'''
out = patch(out, "function commitDrivingLayout(", roll + "function commitDrivingLayout(")

# ---------------------------------------------------------------- gestures: drag on the roll axis
out = patch(out,
    "  if(Math.abs(dy)>12&&Math.abs(dy)>Math.abs(dx)*1.25){clearGaugeMove();if(gaugeGesture)gaugeGesture.cancelled=true;return}\n"
    "  if(Math.abs(dx)>=12&&Math.abs(dx)>Math.abs(dy)*1.25){g.swiping=true;cancelDashboardSwipe();if(gaugeGesture)gaugeGesture.cancelled=true;moveSurface.setPointerCapture?.(g.id)}",
    "  const along=ROLL_AXIS==='x'?dy:dx,across=ROLL_AXIS==='x'?dx:dy;\n"
    "  if(Math.abs(across)>12&&Math.abs(across)>Math.abs(along)*1.25){clearGaugeMove();if(gaugeGesture)gaugeGesture.cancelled=true;return}\n"
    "  if(Math.abs(along)>=12&&Math.abs(along)>Math.abs(across)*1.25){g.swiping=true;g.origin=along;cancelDashboardSwipe();if(gaugeGesture)gaugeGesture.cancelled=true;moveSurface.setPointerCapture?.(g.id)}")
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
/* The lens is the fixed window; the drum behind it carries one face per side. */
.lens.is-rolling{overflow:hidden;border-radius:50%;perspective-origin:50% 50%}
.roll-drum{position:absolute;inset:0;z-index:1;transform-style:preserve-3d;will-change:transform}
.roll-face{position:absolute;inset:0;border-radius:50%;overflow:hidden;backface-visibility:hidden;-webkit-backface-visibility:hidden}
.roll-face>svg{display:block;position:relative;width:100%;height:100%;overflow:visible}
/* Fixed curved shading: the face darkens towards the rim, as a ball does. */
.roll-shade{position:absolute;inset:0;z-index:2;border-radius:50%;pointer-events:none;background:radial-gradient(circle at 50% 50%,#0000 46%,#0005 76%,#000c 100%)}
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

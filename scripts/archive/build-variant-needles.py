"""ARCHIVED: this variant was accepted and applied to dist/dashboard.html; the script no longer runs against the current source.

Build the "mechanical needles" design variant from the current dashboard.

dist/dashboard.html (revision 33) is never modified. This script applies a list
of source patches and writes dist/variant-needles.html. dist/compare.html flips
between the variant and the accepted revisions.

Variant changes (proposal, not accepted design):
  Road speed, engine speed and engine load needles
    Today   each needle is set straight to its reading about 22 times a second,
            so it moves in small steps and jumps when the reading jumps.
    Variant each needle is a sprung, damped mass that chases its reading on
            every screen frame. It sweeps quickly to a new value, runs slightly
            past it and settles. The tachometer is the quickest and liveliest,
            the speedometer the heaviest. Needles rise from rest when the page
            loads. With the reduced-motion setting on they move as they do today.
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

motion = r'''/* needle-motion:start */
// A needle modelled as a sprung, damped mass chasing its target angle. rate is how hard it is pulled
// towards the reading (higher is quicker); damping below 1 lets it run a little past and settle.
// rest is where the needle sits before the first reading. Stepped in 4 ms slices to stay stable.
const NEEDLE_FEEL={'tach-hand':{rate:30,damping:.7,rest:-136},'speed-hand':{rate:14,damping:.88,rest:-132},'load-hand':{rate:20,damping:.76,rest:-136}};
function needleStep(state,target,dt,feel){
 let {angle,velocity}=state;if(![angle,velocity,target,dt].every(Number.isFinite)||dt<=0)return state;
 const n=Math.max(1,Math.ceil(dt/.004)),h=dt/n;
 for(let i=0;i<n;i++){velocity+=(feel.rate*feel.rate*(target-angle)-2*feel.damping*feel.rate*velocity)*h;angle+=velocity*h}
 if(Math.abs(target-angle)<.01&&Math.abs(velocity)<.05)return {angle:target,velocity:0};
 return {angle,velocity}}
/* needle-motion:end */
const needleTargets={},needleStates={},needleReduced=matchMedia('(prefers-reduced-motion:reduce)');
function angle(id,a){if(NEEDLE_FEEL[id]&&Number.isFinite(a)&&!needleReduced.matches){needleTargets[id]=a;return}setAttr(id,'transform',`rotate(${a} 150 150)`)}
function stepNeedles(dt){
 for(const id in needleTargets){const feel=NEEDLE_FEEL[id],state=needleStates[id]=needleStep(needleStates[id]||{angle:feel.rest,velocity:0},needleTargets[id],dt,feel),value=`rotate(${state.angle.toFixed(2)} 150 150)`;
  for(const el of signalElements(id)){el.setAttribute('transform',value);if(gaugeDetailSource&&el.id)$('gauge-detail-face').querySelector(`[data-live-id="${el.id}"]`)?.setAttribute('transform',value)}}
}
'''
out = patch(out, "function angle(id,a){setAttr(id,'transform',`rotate(${a} 150 150)`)}", '\n' + motion)
out = patch(out, "updateSunLight(now);paintLight(dt);if(now-lastPaint>45)", "updateSunLight(now);paintLight(dt);stepNeedles(dt);if(now-lastPaint>45)")
out = out.replace('</title>', ' · Needles variant</title>', 1)

(root / 'dist/variant-needles.html').write_text(out, encoding='utf-8', newline=chr(10))
print('Built dist/variant-needles.html')

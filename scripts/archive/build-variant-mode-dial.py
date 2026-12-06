"""ARCHIVED: this variant was accepted and applied to dist/dashboard.html; the script no longer runs against the current source.

Build the "mode dial" design variant from the current dashboard.

dist/dashboard.html (revision 33) is never modified. This script applies a list
of source patches plus a CSS block and writes dist/variant-mode-dial.html.
dist/compare.html flips between the variant and the accepted revisions.

Variant changes (proposal, not accepted design):
  Drive School mode dial
    Look    a larger knob in a recessed well with a metal rim, a knurled skirt,
            a raised two-facet pointer that casts a shadow, lighting that stays
            put while the knob turns, and three detent marks on the well.
    Motion  the knob loads up against the detent, snaps to the next stop,
            overshoots and settles. A move of two stops clicks through the
            middle one. The label and detent mark light when the knob lands.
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

# ---------------------------------------------------------------- knob artwork
start = out.index('<svg viewBox="0 0 60 60" aria-hidden="true"><defs><radialGradient id="mode-knob-paint"')
end = out.index('</svg></button></div>`}', start)

knob = r'''<svg viewBox="0 0 60 60" aria-hidden="true"><defs><linearGradient id="mk-bezel" x1=".15" y1="0" x2=".85" y2="1"><stop stop-color="#9aa6a1"/><stop offset=".35" stop-color="#2b3535"/><stop offset=".7" stop-color="#101819"/><stop offset="1" stop-color="#5f6e69"/></linearGradient><radialGradient id="mk-well" cx=".5" cy=".45" r=".55"><stop offset=".7" stop-color="#070b0c"/><stop offset="1" stop-color="#1c2526"/></radialGradient><radialGradient id="mk-light" cx=".36" cy=".24" r=".8"><stop stop-color="#fff" stop-opacity=".4"/><stop offset=".45" stop-color="#fff" stop-opacity="0"/><stop offset=".62" stop-color="#000" stop-opacity="0"/><stop offset="1" stop-color="#000" stop-opacity=".5"/></radialGradient><linearGradient id="mk-edge" x1=".2" y1=".1" x2=".8" y2=".9"><stop stop-color="#ffb5a6"/><stop offset=".5" stop-color="#b3463b" stop-opacity=".3"/><stop offset="1" stop-color="#2a0c0b"/></linearGradient><filter id="mk-drop" x="-30%" y="-30%" width="160%" height="175%"><feDropShadow dx="0" dy="2.4" stdDeviation="1.7" flood-color="#000" flood-opacity=".75"/></filter><filter id="mk-cast" x="-40%" y="-40%" width="180%" height="190%"><feDropShadow dx=".8" dy="1.4" stdDeviation=".8" flood-color="#000" flood-opacity=".6"/></filter></defs><circle class="mode-well" cx="30" cy="30" r="28.6" fill="url(#mk-well)" stroke="url(#mk-bezel)" stroke-width="1.6"/><path class="mode-tick ${mode==='eco'?'on':''}" data-tick="eco" d="M30 3.2V6.2" transform="rotate(-55 30 30)"/><path class="mode-tick ${mode==='city'?'on':''}" data-tick="city" d="M30 3.2V6.2"/><path class="mode-tick ${mode==='perf'?'on':''}" data-tick="perf" d="M30 3.2V6.2" transform="rotate(55 30 30)"/><g filter="url(#mk-drop)"><g class="mode-rotor" style="transform:rotate(${angle}deg)"><circle cx="30" cy="30" r="21.6" fill="#4a1614"/><circle cx="30" cy="30" r="20.3" fill="none" stroke="#1d0807" stroke-width="2.6" stroke-dasharray="1 1.126"/><circle cx="30" cy="30" r="17.6" fill="#a9362e"/></g></g><g filter="url(#mk-cast)"><g class="mode-rotor" style="transform:rotate(${angle}deg)"><path d="M30 34.5L24.2 33.2L27.4 11.6Q28.2 9 30 9Z" fill="#d86a5c"/><path d="M30 34.5L35.8 33.2L32.6 11.6Q31.8 9 30 9Z" fill="#8c2a25"/><path d="M30 12.2V19" stroke="#f6e9df" stroke-width="1.7" stroke-linecap="round"/></g></g><circle cx="30" cy="30" r="21.6" fill="url(#mk-light)"/><circle cx="30" cy="30" r="17.6" fill="none" stroke="url(#mk-edge)" stroke-width=".7"/>'''
out = out[:start] + knob + out[end:]

# ---------------------------------------------------------------- knob motion
motion = r'''/* mode-knob-motion:start */
// A detented turn: load up against the spring, snap over the cam, overshoot, settle.
// A move of more than one stop clicks through each stop on the way.
function modeKnobTurn(from,to,stop=55){
 const dir=Math.sign(to-from),stops=Math.max(1,Math.round(Math.abs(to-from)/stop)),segs=[];let at=from;
 for(let i=1;i<=stops;i++){const next=at+dir*stop,last=i===stops;
  segs.push({angle:at+dir*9,ms:i===1?130:80,easing:'cubic-bezier(.2,.7,.4,1)'});
  segs.push({angle:next+dir*(last?7:4),ms:last?70:60,easing:'cubic-bezier(.6,0,1,.7)',land:true});
  if(last)segs.push({angle:next-dir*3,ms:75,easing:'ease-in-out'},{angle:next+dir*1.2,ms:65,easing:'ease-in-out'},{angle:next,ms:60,easing:'ease-out'});
  else segs.push({angle:next,ms:45,easing:'ease-out'});
  at=next}
 const total=segs.reduce((n,s)=>n+s.ms,0),frames=[{offset:0,angle:from,easing:segs[0].easing}],lands=[];let t=0;
 segs.forEach((s,i)=>{t+=s.ms;if(s.land)lands.push(t);frames.push({offset:i===segs.length-1?1:Number((t/total).toFixed(4)),angle:s.angle,easing:segs[i+1]?.easing||'linear'})});
 return {total,lands,frames}
}
/* mode-knob-motion:end */
function turnModeKnob(previous,current){
 const angles={eco:-55,city:0,perf:55},rotary=document.querySelector('.mode-rotary');
 if(!rotary||matchMedia('(prefers-reduced-motion:reduce)').matches)return;
 const turn=modeKnobTurn(angles[previous],angles[current]);
 rotary.style.setProperty('--mode-land',turn.lands.at(-1)+'ms');rotary.classList.add('mode-turning');
 rotary.querySelectorAll('.mode-rotor').forEach(el=>el.animate(turn.frames.map(f=>({offset:f.offset,transform:`rotate(${f.angle}deg)`,easing:f.easing})),{duration:turn.total}));
 turn.lands.forEach(ms=>setTimeout(()=>{try{navigator.vibrate?.(10)}catch{}},ms));
 setTimeout(()=>rotary.classList.remove('mode-turning'),turn.total+250);
}
function selectDriveMode(next){'''
out = patch(out, 'function selectDriveMode(next){', motion)
out = patch(out,
    "||next===mode)return;mode=next;modeEvents=0;",
    "||next===mode)return;const previous=mode;mode=next;modeEvents=0;")
out = patch(out,
    "compute();render();toast({eco:'Eco",
    "compute();render();turnModeKnob(previous,mode);toast({eco:'Eco")

# ---------------------------------------------------------------- styles
css = '''
/* mode-dial-variant:start */
.mode-rotary{--mode-dim:#858e87}
.mode-rotary .mode-knob{width:68px;height:68px;top:35px}
.mode-rotary .mode-eco{left:27%;top:16px}.mode-rotary .mode-perf{left:73%;top:16px}
.mode-knob svg{overflow:visible}
.mode-rotor{transform-origin:30px 30px}
.mode-tick{fill:none;color:#5d6663;stroke:currentColor;stroke-width:1.5;stroke-linecap:round}
.mode-tick.on[data-tick="eco"]{color:#60b788}.mode-tick.on[data-tick="city"]{color:#fee678}.mode-tick.on[data-tick="perf"]{color:#e78a7e}
.mode-tick.on{filter:drop-shadow(0 0 1.4px currentColor)}
.mode-knob:active .mode-rotor{filter:brightness(.92)}
/* While the knob turns nothing is lit; the label and its mark light when it lands. */
.mode-rotary.mode-turning .mode-label.selected{animation:mode-label-on 140ms var(--mode-land,0ms) backwards}
.mode-rotary.mode-turning .mode-tick.on{animation:mode-tick-on 320ms var(--mode-land,0ms) backwards}
@keyframes mode-label-on{from{color:var(--mode-dim);text-shadow:none}}
@keyframes mode-tick-on{0%{color:#5d6663;filter:none}30%{color:#fff}}
@media(orientation:landscape) and (max-height:600px){.mode-rotary .mode-knob{width:62px;height:62px;top:25px}.mode-rotary .mode-label{min-width:54px;padding:0 4px}.mode-rotary .mode-city{top:-7px}.mode-rotary .mode-eco,.mode-rotary .mode-perf{top:7px}.mode-rotary .mode-eco{left:27%}.mode-rotary .mode-perf{left:73%}}
html[data-theme="light"] .mode-rotary{--mode-dim:#606562}
/* mode-dial-variant:end */
'''
out = patch(out, '/* windows-revision-33:end */', '/* windows-revision-33:end */' + css)
out = out.replace('</title>', ' · Mode dial variant</title>', 1)

(root / 'dist/variant-mode-dial.html').write_text(out, encoding='utf-8', newline=chr(10))
print('Built dist/variant-mode-dial.html')

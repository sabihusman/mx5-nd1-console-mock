"""Build the "shift lights" design variant from the current dashboard.

dist/dashboard.html (revision 34) is never modified. This script applies a list
of source patches plus a CSS block and writes dist/variant-lights.html.
dist/compare.html flips between the variant and the accepted revisions.

Variant changes (proposal, not accepted design):
  Shift cue on the tachometer
    Today   a ring of 18 bars wraps the outside of the dial and fills with revs,
            which repeats what the needle already shows.
    Variant the ring goes. A straight row of nine round holes sits above the
            dial, drawn as cut-outs in the dash with a lamp set back behind each:
            a bevelled edge, a shadow under the upper lip, a hot centre, light on
            the lower wall of the hole and a soft glow spilling onto the dash.
            The lamps fill from both ends towards the middle in amber over the
            last fifth of the revs below the mode's shift window, all turn green
            inside the window, and all turn red once it is passed. They stay dark
            whenever the existing cue rules say a shift cue does not apply.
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

lights = r'''/* shift-lights:start */
// One state per lamp: off, amber, green (inside the shift window) or red (past it).
// Lamps fill from both ends towards the middle over the last fifth of the revs below the window.
function shiftLightStates(rpm,band,eligible,cue,late,count=9){
 const states=Array(count).fill('off');if(!band||!eligible||!Number.isFinite(rpm))return states;
 if(cue)return states.fill('green');if(late)return states.fill('red');if(rpm>band[1])return states.fill('amber');
 const start=band[0]*.8,pairs=Math.floor(count/2),lit=Math.max(0,Math.min(pairs,Math.ceil((rpm-start)/(band[0]-start)*pairs)));
 for(let i=0;i<lit;i++)states[i]=states[count-1-i]='amber';
 return states}
/* shift-lights:end */
const SHIFT_LAMPS={amber:['#fffbe2','#ffe77c','#c99a1e'],green:['#efffF6','#74e3a2','#2b8f5c'],red:['#ffece8','#ff6f60','#b02a22']};
function shiftLightRow(){
 let defs='<linearGradient id="sl-rim" x1="0" y1="0" x2="0" y2="1"><stop stop-color="#000"/><stop offset=".5" stop-color="#141a1a"/><stop offset="1" stop-color="#8a9591"/></linearGradient>'+
  '<linearGradient id="sl-shade" x1="0" y1="0" x2="0" y2="1"><stop stop-color="#000" stop-opacity=".85"/><stop offset=".5" stop-color="#000" stop-opacity="0"/></linearGradient>'+
  '<radialGradient id="sl-off" cx=".5" cy=".6" r=".6"><stop stop-color="#1c2626"/><stop offset="1" stop-color="#090d0e"/></radialGradient>';
 for(const [name,[hot,mid,deep]] of Object.entries(SHIFT_LAMPS))defs+=`<radialGradient id="sl-lit-${name}" cx=".5" cy=".6" r=".62"><stop stop-color="${hot}"/><stop offset=".5" stop-color="${mid}"/><stop offset="1" stop-color="${deep}"/></radialGradient>`+
  `<radialGradient id="sl-bloom-${name}"><stop offset=".3" stop-color="${mid}" stop-opacity=".5"/><stop offset=".55" stop-color="${mid}" stop-opacity=".16"/><stop offset="1" stop-color="${mid}" stop-opacity="0"/></radialGradient>`+
  `<linearGradient id="sl-wall-${name}" x1="0" y1="0" x2="0" y2="1"><stop offset=".35" stop-color="${mid}" stop-opacity="0"/><stop offset="1" stop-color="${hot}" stop-opacity=".95"/></linearGradient>`;
 // Gradients are referenced from attributes, never from CSS: slot ids are namespaced and only attribute references follow them.
 const names=Object.keys(SHIFT_LAMPS);let s='';for(let i=0;i<9;i++){const x=62+i*22,y=-12.5;
  s+=`<g id="shift-light-${i}" class="shift-light" data-state="off">`+names.map(n=>`<circle class="sl-on sl-${n}" cx="${x}" cy="${y}" r="16" fill="url(#sl-bloom-${n})"/>`).join('')+
   `<circle cx="${x}" cy="${y}" r="6.6" fill="#020405"/><circle cx="${x}" cy="${y+.8}" r="5.5" fill="url(#sl-off)"/>`+names.map(n=>`<circle class="sl-on sl-${n}" cx="${x}" cy="${y+.8}" r="5.5" fill="url(#sl-lit-${n})"/>`).join('')+
   `<circle cx="${x}" cy="${y}" r="6.6" fill="url(#sl-shade)"/>`+names.map(n=>`<circle class="sl-on sl-${n}" cx="${x}" cy="${y}" r="6.1" fill="none" stroke="url(#sl-wall-${n})" stroke-width="1"/>`).join('')+
   `<circle cx="${x}" cy="${y}" r="7.1" fill="none" stroke="url(#sl-rim)" stroke-width="1.1"/></g>`}
 return `<svg id="rpm-shift-ring" class="shift-ring shift-lights" viewBox="0 0 300 300" aria-hidden="true"><defs>${defs}</defs>${s}</svg>`}
function updateShiftLights(state,rpm){const s=shiftLightStates(rpm,shiftCueBand(mode),!['context-only','unavailable'].includes(state.status),state.cue,state.late);for(let i=0;i<9;i++)setAttr('shift-light-'+i,'data-state',s[i])}
function shiftRing(){return shiftLightRow()}
function shiftRingOld(){let tracks='',bars='';'''
out = patch(out, "function shiftRing(){let tracks='',bars='';", lights)
out = patch(out, "ringCueActive=state.cue;for(const el of rings){", "ringCueActive=state.cue;updateShiftLights(state,r.rpm);for(const el of rings){")

css = '''
/* shift-lights-variant:start */
.shift-light .sl-on{display:none}
.shift-light[data-state="amber"] .sl-amber,.shift-light[data-state="green"] .sl-green,.shift-light[data-state="red"] .sl-red{display:inline}
/* shift-lights-variant:end */
'''
out = patch(out, '/* central-numbers-revision-34:end */', '/* central-numbers-revision-34:end */' + css)
out = out.replace('</title>', ' · Shift lights variant</title>', 1)

(root / 'dist/variant-lights.html').write_text(out, encoding='utf-8', newline=chr(10))
print('Built dist/variant-lights.html')

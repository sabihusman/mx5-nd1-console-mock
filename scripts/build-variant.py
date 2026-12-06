"""Build the "number window" design variant from the current dashboard.

dist/dashboard.html (revision 34) is never modified. This script applies a list
of source patches plus a CSS block and writes dist/variant-window.html.
dist/compare.html flips between the variant and the accepted revisions.

Variant changes (proposal, not accepted design):
  Road speed and engine speed dials
    Window  the centred number sits in a rounded window cut into the dial face:
            a dark recess with a shadow under its upper edge and a light lower lip.
            The window has one fixed width: just wide enough for the widest number
            the dial can show (three digits of speed, four of RPM) plus a small
            margin. It is measured from the font in use, so it fits on any device.
    Pivot   the open ring hub becomes a physical pivot, in one of four styles
            chosen with ?pivot= :
              black     a domed black cap over the needle root (the default)
              machined  a brushed metal hub with a groove and a centre screw,
                        the needle's boss showing as a ring round it
              counter   a slim needle with a boss ring, a counterweight tail and
                        a polished spindle
              cap       the first mock-up: needle collar with a small metal cap
            In every style the cap, hub and their shadow stay still while the
            needle turns, so the lighting does not spin.
    Number  ?bright=10 or 20 makes the two numbers 10 or 20 percent brighter in
            the Dark theme. They are already fully opaque, so brightness is the
            only way to make them stronger.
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

# ---------------------------------------------------------------- pivot
start = out.index("if(open)return `<g id=\"${id}\" class=\"needle\">")
end = out.index("`;return `<g id=\"${id}\" class=\"needle\">", start) + 2
out = out[:start] + "if(open)return pivotNeedle(id,color,len,width,tail);" + out[end:]

helpers = r'''// A rounded window cut into the dial face: dark recess, shadow under the upper edge, light lower lip.
function luceWindow(key,x,y,w,h,r){return `<defs><linearGradient id="${key}-lip" x1="0" y1="0" x2="0" y2="1"><stop stop-color="#000"/><stop offset=".5" stop-color="#11171a"/><stop offset="1" stop-color="#7d8884"/></linearGradient><linearGradient id="${key}-shade" x1="0" y1="0" x2="0" y2="1"><stop stop-color="#000" stop-opacity=".85"/><stop offset=".32" stop-color="#000" stop-opacity="0"/></linearGradient></defs><rect id="${key}-a" class="luce-window" x="${x}" y="${y}" width="${w}" height="${h}" rx="${r}" fill="#040607"/><rect id="${key}-b" class="luce-window-shade" x="${x}" y="${y}" width="${w}" height="${h}" rx="${r}" fill="url(#${key}-shade)"/><rect id="${key}-c" x="${x}" y="${y}" width="${w}" height="${h}" rx="${r}" fill="none" stroke="url(#${key}-lip)" stroke-width="1.3"/>`}
// One fixed width per window: wide enough for the widest number the dial can show (digits) plus a
// margin each side. The digits are fixed-width, so one measurement of the font in use is enough.
const luceWidths={};
function fitLuceWindow(key,textId,value,digits,margin=9){
 let width=luceWidths[textId];
 if(!width){const el=signalElements(textId)[0],n=String(value).length,measured=el&&el.getComputedTextLength?el.getComputedTextLength():0;if(!(measured>0)||!n)return;width=luceWidths[textId]=Math.round((measured/n*digits+margin*2)*10)/10}
 for(const part of ['a','b','c']){setAttr(key+'-'+part,'x',(150-width/2).toFixed(1));setAttr(key+'-'+part,'width',width)}
}
// The needle's pivot. Only the blade turns; caps, hubs and their shadow are drawn outside the turning
// group so highlights stay where the light is.
const PIVOT_STYLE=(()=>{const p=new URLSearchParams(location.search).get('pivot');return ['black','machined','counter','cap'].includes(p)?p:'black'})();
function pivotNeedle(id,color,len,width,tail){
 const w=width,
  // Blade with a shoulder at the root; optional boss ring (collar radius) and counterweight paddle on the tail.
  blade=(t,collar,paddle)=>(paddle?`M${150-w*.9} 150 L147.8 ${150+t-7} Q145 ${150+t-5} 145.8 ${150+t} Q150 ${150+t+3.4} 154.2 ${150+t} Q155 ${150+t-5} 152.2 ${150+t-7} L${150+w*.9} 150Z `:'')+
   `M${150-w*.65} ${150+(paddle?0:t)} L144.6 150 L${150-w} 127 L149 ${150-len} Q150 ${148-len} 151 ${150-len} L${150+w} 127 L155.4 150 L${150+w*.65} ${150+(paddle?0:t)}Z`+(collar?` M150 ${150-collar}a${collar} ${collar} 0 1 0 .01 0Z`:''),
  turning=d=>`<g id="${id}" class="needle"><path id="${id}-blade" d="${d}" fill="${color}"/></g>`,
  drop=r=>`<circle cx="151" cy="152.2" r="${r}" fill="url(#${id}-drop)"/>`,
  defs=`<defs><radialGradient id="${id}-drop"><stop offset=".5" stop-color="#000" stop-opacity=".65"/><stop offset="1" stop-color="#000" stop-opacity="0"/></radialGradient>`+
   `<radialGradient id="${id}-metal" cx=".36" cy=".3" r=".75"><stop stop-color="#f4f6f2"/><stop offset=".45" stop-color="#a3aca8"/><stop offset="1" stop-color="#333b39"/></radialGradient>`+
   `<radialGradient id="${id}-black" cx=".36" cy=".28" r=".8"><stop stop-color="#59615e"/><stop offset=".4" stop-color="#1c2120"/><stop offset="1" stop-color="#040505"/></radialGradient>`+
   `<linearGradient id="${id}-rim" x1=".15" y1="0" x2=".85" y2="1"><stop stop-color="#eef0ec"/><stop offset=".5" stop-color="#6d7672"/><stop offset="1" stop-color="#1b201f"/></linearGradient></defs>`;
 if(PIVOT_STYLE==='black')return defs+drop(14.5)+turning(blade(Math.max(tail,15),0,false))+
  `<circle class="pivot-cap" cx="150" cy="150" r="10.6" fill="url(#${id}-black)" stroke="#000" stroke-width=".7"/><path d="M143.3 146.4A7.6 7.6 0 0 1 153.2 143.1" fill="none" stroke="#fff" stroke-opacity=".3" stroke-width="1.1" stroke-linecap="round"/><circle cx="150" cy="150" r="1.5" fill="#050606"/>`;
 if(PIVOT_STYLE==='machined')return defs+drop(15)+turning(blade(Math.max(tail,16),11.7,false))+
  `<circle class="pivot-cap" cx="150" cy="150" r="10" fill="url(#${id}-metal)" stroke="url(#${id}-rim)" stroke-width="1.2"/><circle cx="150" cy="150" r="6.5" fill="none" stroke="#262c2a" stroke-width=".7"/><circle cx="150" cy="150" r="5.9" fill="none" stroke="#fff" stroke-opacity=".4" stroke-width=".4"/><circle cx="150" cy="150" r="3.1" fill="#2a302e" stroke="#0b0d0d" stroke-width=".5"/><path d="M147.7 150H152.3" stroke="#050606" stroke-width="1.1" stroke-linecap="round" transform="rotate(-28 150 150)"/>`;
 if(PIVOT_STYLE==='counter')return defs+`<circle class="pivot-seat" cx="150" cy="150" r="8.8" fill="#0a0d0d" stroke="#39423f" stroke-width=".7"/>`+turning(blade(24,6.4,true))+
  `<circle class="pivot-cap" cx="150" cy="150" r="3.1" fill="url(#${id}-metal)" stroke="#0a0d0d" stroke-width=".5"/>`;
 return defs+`<circle class="pivot-seat" cx="150" cy="150" r="10.5" fill="#090c0c" stroke="#39423f" stroke-width=".8"/>`+turning(blade(tail,7.8,false))+
  `<circle class="pivot-cap" cx="150" cy="150" r="5" fill="url(#${id}-metal)" stroke="#0a0d0d" stroke-width=".7"/>`;
}
function needle('''
out = patch(out, "function needle(", helpers)

# ---------------------------------------------------------------- windows
out = patch(out,
    "+text(150,173,'3,600',64,C.ink,'id=\"tach-number\" class=\"luce-number\" style=\"font-weight:300\"')",
    "+luceWindow('tach-window',77,118,146,64,12)+text(150,173,'3,600',64,C.ink,'id=\"tach-number\" class=\"luce-number\" style=\"font-weight:300\"')")
out = patch(out,
    "text(150,179.9,'46',83.2,C.ink,'id=\"speed-number\" class=\"luce-number\" style=\"font-weight:300\"')",
    "luceWindow('speed-window',78,110,144,80,14)+text(150,179.9,'46',83.2,C.ink,'id=\"speed-number\" class=\"luce-number\" style=\"font-weight:300\"')")
out = patch(out, "setText('speed-number',sv);", "setText('speed-number',sv);fitLuceWindow('speed-window','speed-number',sv,3);")
out = patch(out, "setText('tach-number',Math.round(r.rpm/10)*10);", "setText('tach-number',Math.round(r.rpm/10)*10);fitLuceWindow('tach-window','tach-number',Math.round(r.rpm/10)*10,4);")

# ---------------------------------------------------------------- brightness option
out = patch(out,
    "const pages=['drive','engine','session','dynamics','school'];",
    "const pages=['drive','engine','session','dynamics','school'];\n{const b=new URLSearchParams(location.search).get('bright');if(b==='10'||b==='20')document.documentElement.dataset.numbright=b}")

css = '''
/* number-window-variant:start */
html[data-numbright="10"]:not([data-theme="light"]) .luce-number{fill:#dedede!important}
html[data-numbright="20"]:not([data-theme="light"]) .luce-number{fill:#f2f2f2!important}
html[data-theme="light"] .luce-window{fill:#eceee6}
html[data-theme="light"] .luce-window-shade{opacity:.25}
html[data-theme="light"] .pivot-seat{fill:#cfd3cb;stroke:#8a918b}
/* number-window-variant:end */
'''
out = patch(out, '/* main-three-alignment:end */', '/* main-three-alignment:end */' + css)
out = out.replace('</title>', ' · Number window variant</title>', 1)

(root / 'dist/variant-window.html').write_text(out, encoding='utf-8', newline=chr(10))
print('Built dist/variant-window.html')

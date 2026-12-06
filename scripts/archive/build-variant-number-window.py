"""ARCHIVED: this variant was accepted (numbers at their existing brightness) and applied to dist/dashboard.html; the script no longer runs against the current source.

Build the "number window" design variant from the current dashboard.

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
    Pivot   the open ring hub becomes a glossy black dome over the needle's root.
            Its gloss is one broad reflection of the sky across the side facing the
            light, with a small hard glint inside it. The reflection swings round
            the dome as the sun moves relative to the car, and dims and changes
            colour with the light. It stays still while the needle turns.
            The reflection is at the chosen strength, 30 percent brighter than
            first drawn.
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
// The needle's pivot: a glossy black dome over the needle's root. Only the blade turns; the dome, its
// shadow and its reflections are drawn outside the turning group. The gloss is one broad reflection of
// the sky across the side of the dome that faces the light, with a small hard glint inside it.
// The reflection swings round the dome as the sun moves relative to the
// car, dims with the light and takes its colour. Everything is clipped to the dome.
function pivotNeedle(id,color,len,width,tail){
 const w=width,t=Math.max(tail,15),
  blade=`M${150-w*.65} ${150+t} L144.6 150 L${150-w} 127 L149 ${150-len} Q150 ${148-len} 151 ${150-len} L${150+w} 127 L155.4 150 L${150+w*.65} ${150+t}Z`,
  defs=`<defs><radialGradient id="${id}-drop"><stop offset=".5" stop-color="#000" stop-opacity=".65"/><stop offset="1" stop-color="#000" stop-opacity="0"/></radialGradient>`+
   `<radialGradient id="${id}-dome" cx=".5" cy=".44" r=".56"><stop stop-color="#1d2221"/><stop offset=".65" stop-color="#090b0b"/><stop offset="1" stop-color="#000"/></radialGradient>`+
   `<linearGradient id="${id}-sheen" x1="0" y1="0" x2="0" y2="1"><stop class="gloss-stop" stop-opacity=".936"/><stop class="gloss-stop" offset=".55" stop-opacity=".26"/><stop class="gloss-stop" offset="1" stop-opacity=".026"/></linearGradient>`+
   `<radialGradient id="${id}-glint"><stop stop-color="#fff"/><stop offset=".38" stop-color="#fff" stop-opacity=".9"/><stop class="gloss-stop" offset=".6" stop-opacity=".35"/><stop class="gloss-stop" offset="1" stop-opacity="0"/></radialGradient>`+
   `<clipPath id="${id}-clip"><circle cx="150" cy="150" r="10.3"/></clipPath></defs>`;
 return defs+`<circle cx="151" cy="152.2" r="14.5" fill="url(#${id}-drop)"/><g id="${id}" class="needle"><path id="${id}-blade" d="${blade}" fill="${color}"/></g>`+
  `<circle class="pivot-cap" cx="150" cy="150" r="10.6" fill="url(#${id}-dome)" stroke="#000" stroke-width=".7"/>`+
  `<g clip-path="url(#${id}-clip)"><g class="pivot-gloss pivot-sheen"><ellipse cx="150" cy="144.5" rx="7.9" ry="4.7" fill="url(#${id}-sheen)"/></g><g class="pivot-gloss pivot-glint"><circle cx="150" cy="143.3" r="2.5" fill="url(#${id}-glint)"/></g></g>`;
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

# the glass reflections already know where the light is; share it with the pivot dome as plain numbers
out = patch(out, "root.style.setProperty('--light-y',(26+l.y*21).toFixed(3)+'%');", "root.style.setProperty('--light-y',(26+l.y*21).toFixed(3)+'%');root.style.setProperty('--gloss-turn',(Math.atan2(l.x,.55-l.y)*51.6).toFixed(2)+'deg');")

# ---------------------------------------------------------------- brightness option
out = patch(out,
    "const pages=['drive','engine','session','dynamics','school'];",
    "const pages=['drive','engine','session','dynamics','school'];\n{const b=new URLSearchParams(location.search).get('bright');if(b==='10'||b==='20')document.documentElement.dataset.numbright=b}")

css = '''
/* number-window-variant:start */
html[data-numbright="10"]:not([data-theme="light"]) .luce-number{fill:#dedede!important}
html[data-numbright="20"]:not([data-theme="light"]) .luce-number{fill:#f2f2f2!important}
.gloss-stop{stop-color:rgb(var(--light-color,255,245,224))}
.gloss-fill{fill:rgb(var(--light-color,255,245,224))}
.pivot-gloss{transform-origin:150px 150px;transform:rotate(var(--gloss-turn,-28deg))}
.pivot-sheen{opacity:calc(.3 + var(--light-opacity,.8)*.7)}
.pivot-glint{opacity:calc((.3 + var(--light-opacity,.8)*.7)*1.3)}
html[data-theme="light"] .luce-window{fill:#eceee6}
html[data-theme="light"] .luce-window-shade{opacity:.25}
html[data-theme="light"] .pivot-seat{fill:#cfd3cb;stroke:#8a918b}
/* number-window-variant:end */
'''
out = patch(out, '/* main-three-alignment:end */', '/* main-three-alignment:end */' + css)
out = out.replace('</title>', ' · Number window variant</title>', 1)

(root / 'dist/variant-window.html').write_text(out, encoding='utf-8', newline=chr(10))
print('Built dist/variant-window.html')

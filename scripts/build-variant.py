"""Build the "number window" design variant from the current dashboard.

dist/dashboard.html (revision 34) is never modified. This script applies a list
of source patches plus a CSS block and writes dist/variant-window.html.
dist/compare.html flips between the variant and the accepted revisions.

Variant changes (proposal, not accepted design):
  Road speed and engine speed dials
    Window  the centred number sits in a rounded window cut into the dial face:
            a dark recess with a shadow under its upper edge and a light lower lip.
            The window is only as wide as the number showing, plus a small margin,
            so it narrows and widens as the number gains or loses a digit.
    Pivot   the open ring hub becomes a physical pivot that comes up through the
            window: a dark seat on the glass, the needle's root widening into a
            collar that clamps round the spindle, and a metal cap on top. The
            seat and cap stay still while the needle turns.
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
end = out.index("`;return `<g id=\"${id}\" class=\"needle\">", start)
pivot = ("if(open)return `<defs><radialGradient id=\"${id}-cap\" cx=\".36\" cy=\".3\" r=\".75\"><stop stop-color=\"#f4f6f2\"/><stop offset=\".45\" stop-color=\"#a3aca8\"/><stop offset=\"1\" stop-color=\"#333b39\"/></radialGradient></defs>"
         "<circle class=\"pivot-seat\" cx=\"150\" cy=\"150\" r=\"10.5\" fill=\"#090c0c\" stroke=\"#39423f\" stroke-width=\".8\"/>"
         "<g id=\"${id}\" class=\"needle\"><path id=\"${id}-blade\" d=\"M${150-width*.65} ${150+tail} L144.6 150 L${150-width} 127 L149 ${150-len} Q150 ${148-len} 151 ${150-len} L${150+width} 127 L155.4 150 L${150+width*.65} ${150+tail}Z M150 142.2a7.8 7.8 0 1 0 .01 0Z\" fill=\"${color}\"/></g>"
         "<circle class=\"pivot-cap\" cx=\"150\" cy=\"150\" r=\"5\" fill=\"url(#${id}-cap)\" stroke=\"#0a0d0d\" stroke-width=\".7\"/>")
out = out[:start] + pivot + out[end:]

# ---------------------------------------------------------------- windows
window = r'''// A rounded window cut into the dial face: dark recess, shadow under the upper edge, light lower lip.
function luceWindow(key,x,y,w,h,r){return `<defs><linearGradient id="${key}-lip" x1="0" y1="0" x2="0" y2="1"><stop stop-color="#000"/><stop offset=".5" stop-color="#11171a"/><stop offset="1" stop-color="#7d8884"/></linearGradient><linearGradient id="${key}-shade" x1="0" y1="0" x2="0" y2="1"><stop stop-color="#000" stop-opacity=".85"/><stop offset=".32" stop-color="#000" stop-opacity="0"/></linearGradient></defs><rect id="${key}-a" class="luce-window" x="${x}" y="${y}" width="${w}" height="${h}" rx="${r}" fill="#040607"/><rect id="${key}-b" class="luce-window-shade" x="${x}" y="${y}" width="${w}" height="${h}" rx="${r}" fill="url(#${key}-shade)"/><rect id="${key}-c" x="${x}" y="${y}" width="${w}" height="${h}" rx="${r}" fill="none" stroke="url(#${key}-lip)" stroke-width="1.3"/>`}
// The window is only as wide as the number in it: the measured text plus a margin each side,
// centred on the dial. Measured once per digit count, since the digits are fixed-width.
const luceWidths={};
function fitLuceWindow(key,textId,value,margin=9){
 const text=String(value),cacheKey=textId+':'+text.length;let width=luceWidths[cacheKey];
 if(!width){const el=signalElements(textId)[0],measured=el&&el.getComputedTextLength?el.getComputedTextLength():0;if(!(measured>0))return;width=luceWidths[cacheKey]=Math.round((measured+margin*2)*10)/10}
 for(const part of ['a','b','c']){setAttr(key+'-'+part,'x',(150-width/2).toFixed(1));setAttr(key+'-'+part,'width',width)}
}
function needle('''
out = patch(out, "function needle(", window)
out = patch(out,
    "+text(150,173,'3,600',64,C.ink,'id=\"tach-number\" class=\"luce-number\" style=\"font-weight:300\"')",
    "+luceWindow('tach-window',72,118,156,64,12)+text(150,173,'3,600',64,C.ink,'id=\"tach-number\" class=\"luce-number\" style=\"font-weight:300\"')")
out = patch(out,
    "text(150,179.9,'46',83.2,C.ink,'id=\"speed-number\" class=\"luce-number\" style=\"font-weight:300\"')",
    "luceWindow('speed-window',70,110,160,80,14)+text(150,179.9,'46',83.2,C.ink,'id=\"speed-number\" class=\"luce-number\" style=\"font-weight:300\"')")

out = patch(out, "setText('speed-number',sv);", "setText('speed-number',sv);fitLuceWindow('speed-window','speed-number',sv);")
out = patch(out, "setText('tach-number',Math.round(r.rpm/10)*10);", "setText('tach-number',Math.round(r.rpm/10)*10);fitLuceWindow('tach-window','tach-number',Math.round(r.rpm/10)*10);")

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

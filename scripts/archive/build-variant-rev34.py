"""ARCHIVED: applied once to turn revision 33 into revision 34; it no longer runs against the current source.

Revision 34: central numbers on the road speed and engine speed dials.

  Number  the reading is centred on the dial and drawn behind the needle. Road
          speed is 83.2 units tall (was 64), engine speed 64 (was 39). These are
          the "20% smaller" sizes from the central numbers variant.
  Needle  the solid hub becomes an open ring with a small pin, so the digits
          under the pivot stay readable.
  Tach    the gear box moves down slightly to clear the number.
  Font    everything on these two dials uses the "Rounded" stack: SF Rounded
          where the device has it, otherwise the system font. Nothing is
          downloaded or embedded.

Run from the repository root. The outgoing design must first be copied to
dist/dashboard-rev33.html.
"""
from pathlib import Path

root = Path('.').resolve()
src = (root / 'dist/dashboard.html').read_text(encoding='utf-8')


def patch(text, old, new, count=1):
    found = text.count(old)
    if found != count:
        raise ValueError(f'expected {count} match(es), found {found}: {old[:70]!r}')
    return text.replace(old, new)


out = src
out = patch(out, '<meta name="design-revision" content="windows-v33">', '<meta name="design-revision" content="central-v34">')

# needle hub
out = patch(out,
    "function needle(id,color=C.orange,len=116,width=3,tail=18){return `<g id=\"${id}\" class=\"needle\">",
    "function needle(id,color=C.orange,len=116,width=3,tail=18,open=false){if(open)return `<g id=\"${id}\" class=\"needle\"><path id=\"${id}-blade\" d=\"M${150-width*.65} ${150+tail} L${150-width} 140 L149 ${150-len} Q150 ${148-len} 151 ${150-len} L${150+width} 140 L${150+width*.65} ${150+tail}Z\" fill=\"${color}\"/><circle class=\"needle-ring\" cx=\"150\" cy=\"150\" r=\"7\" fill=\"none\" stroke=\"#aab3ab\" stroke-width=\"1.5\"/><circle class=\"needle-pin\" cx=\"150\" cy=\"150\" r=\"2.6\" fill=\"#191d1b\" stroke=\"#aab3ab\" stroke-width=\".8\"/></g>`;return `<g id=\"${id}\" class=\"needle\">")

# engine speed
start = out.index("+text(150,84,'RPM',13,C.yellow,'letter-spacing=\"2.4\"')")
end_marker = "+text(150,186,'3,600',39,C.ink,'id=\"tach-number\"')"
end = out.index(end_marker, start) + len(end_marker)
tach = ("+text(150,82,'RPM',13,C.yellow,'letter-spacing=\"2.4\"')+text(150,97,'× 1000',10,C.muted,'letter-spacing=\"1.5\"')"
        "+text(150,173,'3,600',64,C.ink,'id=\"tach-number\" class=\"luce-number\" style=\"font-weight:300\"')"
        "+`<rect x=\"127\" y=\"195\" width=\"46\" height=\"42\" rx=\"3\" fill=\"#121711\" stroke=\"#8d8e65\" stroke-width=\".8\"/>`"
        "+text(150,229,'3',36,C.yellow,'id=\"tach-gear\"')+text(150,257,'GEAR',11,C.muted,'id=\"tach-gear-caption\" letter-spacing=\"1.4\"')"
        "+`<path id=\"tach-target\" d=\"M146 24L154 24L150 34Z\" fill=\"#e5dcb5\" opacity=\"0\"/>`+needle('tach-hand',C.yellow,116,2.4,1,true)+'</g>'")
out = out[:start] + tach + out[end:]
out = patch(out, "return gauge('Engine speed',path(137,-136,136,'#202723',1)", "return gauge('Engine speed','<g class=\"luce-face\">'+path(137,-136,136,'#202723',1)")

# road speed
out = patch(out,
    "text(150,206,'46',64,C.ink,'id=\"speed-number\" style=\"font-weight:300\"')+text(150,227,unit,15,C.muted,'letter-spacing=\"1\"')",
    "text(150,179.9,'46',83.2,C.ink,'id=\"speed-number\" class=\"luce-number\" style=\"font-weight:300\"')+text(150,203.9,unit,15,C.muted,'letter-spacing=\"1\"')")
out = patch(out, "needle('speed-hand',C.orange,124,3.3,12);return gauge('Road speed',s,", "needle('speed-hand',C.orange,124,3.3,12,true);return gauge('Road speed','<g class=\"luce-face\">'+s+'</g>',")

css = '''
/* central-numbers-revision-34:start */
/* Road speed and engine speed: a large centred reading behind the needle, in the Rounded stack. */
.luce-face text{font-family:ui-rounded,"SF Pro Rounded","Nunito","Varela Round","Arial Rounded MT Bold",system-ui,sans-serif}
.luce-number{font-variant-numeric:tabular-nums lining-nums;font-feature-settings:"tnum","lnum";letter-spacing:-1px;font-weight:300!important}
html[data-theme="light"] .needle-ring,html[data-theme="light"] .needle-pin{stroke:#4d554c}
html[data-theme="light"] .needle-pin{fill:#f3f1e8}
/* central-numbers-revision-34:end */
'''
out = patch(out, '/* mode-dial:end */', '/* mode-dial:end */' + css)

(root / 'dist/dashboard.html').write_text(out, encoding='utf-8', newline=chr(10))
print('Patched dist/dashboard.html to revision 34')

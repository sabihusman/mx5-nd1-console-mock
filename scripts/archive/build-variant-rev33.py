"""Build the "Windows" design variant from the current dashboard.

dist/dashboard.html (revision 32) is never modified. This script applies a list
of source patches plus a CSS override block and writes dist/variant-windows.html.
dist/compare.html flips between the variant and the accepted revisions.

Variant changes (proposal, not accepted design):
  Engine        coolant moves to the large centre position; engine load becomes a
                dark-faced side dial with orange markings.
  Session       fuel and electrical dials are filled with larger readings; the
                electrical dial keeps its stacked-cell battery icon, enlarged; the
                boxed odometer becomes a plain large number.
  Dynamics      supporting readings move into the standard footer strip; the
                "DEMO DATA" tag and the scattered backpanel readouts go.
  Drive School  the shift list becomes three recessed plates with larger type;
                the headline sentence goes.
  Speed dial    the empty ring around the number goes.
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

# ---------------------------------------------------------------- Engine
# Coolant takes the centre; load sits on the left with a dark face.
out = patch(out,
    "html=`<div class=\"gauge-row\">${coolant()}${loadGauge()}${intake()}</div>`",
    "html=`<div class=\"gauge-row\">${loadGauge()}${coolant()}${intake()}</div>`")
out = patch(out,
    "return gauge('Coolant temperature',s,'flank','01 / coolant · rim marker')}",
    "return gauge('Coolant temperature',s,'center-instrument','01 / coolant · rim marker')}")
out = patch(out,
    "function loadGauge(){let s=scale({max:100,step:2,major:20,r:129,labelR:109,font:21,color:C.dark})+text(150,76,'ENGINE',16,C.dark,'letter-spacing=\"1.5\"')+text(150,95,'LOAD',16,C.dark,'letter-spacing=\"1.5\"')+text(150,202,'42',42,C.dark,'id=\"load-number\"')+text(150,222,'PERCENT',14,C.dark,'letter-spacing=\"1\"');",
    "function loadGauge(){let s=scale({max:100,step:2,major:20,r:129,labelR:109,font:21,color:C.orange})+text(150,97,'ENGINE',19,C.ink,'letter-spacing=\"1.5\"')+text(150,118,'LOAD',19,C.ink,'letter-spacing=\"1.5\"')+text(150,206,'42',52,C.ink,'id=\"load-number\"')+text(150,226,'PERCENT',16,C.muted,'letter-spacing=\"1\"');")
out = patch(out,
    "s+=needle('load-hand',C.red,116,3,15)+text(150,280,'MAF 18.2 g/s',14,C.dark,'id=\"maf\"');return gauge('Engine load',s,'colored center-instrument','02 / engine load · amber face')}",
    "s+=needle('load-hand','#e55518',116,3,15)+text(150,281,'MAF 18.2 g/s',17,C.ink,'id=\"maf\"');return gauge('Engine load',s,'flank','02 / engine load')}")

# ---------------------------------------------------------------- Session
# Fuel: larger reading.
out = patch(out,
    "text(150,151,'68',48,C.green,'id=\"fuel-number\"')+text(150,175,'PERCENT',12,C.muted,'letter-spacing=\"1.5\"')+text(150,214,'~210 mi',19,C.ink,'id=\"fuel-range\"')+text(150,236,'EST. RANGE',11,C.muted,'letter-spacing=\"1.5\"')",
    "text(150,160,'68',72,C.green,'id=\"fuel-number\"')+text(150,184,'PERCENT',13,C.muted,'letter-spacing=\"1.5\"')+text(150,223,'~210 mi',25,C.ink,'id=\"fuel-range\"')+text(150,244,'EST. RANGE',12,C.muted,'letter-spacing=\"1.5\"')")
out = patch(out, "function fuelGauge(){let s=text(150,58,'FUEL',14,C.green,'letter-spacing=\"2\"')", "function fuelGauge(){let s=text(150,88,'FUEL',14,C.green,'letter-spacing=\"2\"')")
# Electrical: the stacked-cell battery icon, enlarged to fill the left of the dial, with a large reading beside it.
out = patch(out,
    "function battery(){let s=text(150,52,'ELECTRICAL',13,C.ink,'letter-spacing=\"2\"')+`<rect x=\"77\" y=\"88\" width=\"52\" height=\"135\" rx=\"5\" fill=\"#0f1822\" stroke=\"#45627b\" stroke-width=\"1\"/><rect x=\"95\" y=\"81\" width=\"16\" height=\"7\" rx=\"2\" fill=\"#45627b\"/>`;\n"
    "for(let i=0;i<9;i++)s+=`<rect id=\"battery-cell-${i}\" x=\"84\" y=\"${204-i*13}\" width=\"38\" height=\"9\" rx=\"1\" fill=\"${C.ink}\" opacity=\".2\"/>`;s+=text(204,153,'14.2',34,C.ink,'id=\"battery-number\"')+text(204,175,'VOLTS',12,C.muted,'letter-spacing=\"1.2\"')+text(150,252,'CHARGING',12,C.green,'id=\"battery-status\" letter-spacing=\"2\"')+text(150,271,'12 V SYSTEM',10,C.muted,'letter-spacing=\"1\"');",
    "function battery(){let s=text(207,104,'ELECTRICAL',13,C.ink,'letter-spacing=\"1.6\"')+`<rect x=\"56\" y=\"56\" width=\"74\" height=\"190\" rx=\"7\" fill=\"#0f1822\" stroke=\"#45627b\" stroke-width=\"1.4\"/><rect x=\"80\" y=\"45\" width=\"26\" height=\"11\" rx=\"3\" fill=\"#45627b\"/>`;\n"
    "for(let i=0;i<9;i++)s+=`<rect id=\"battery-cell-${i}\" x=\"65\" y=\"${(223-i*19.2).toFixed(1)}\" width=\"56\" height=\"14\" rx=\"1.5\" fill=\"${C.ink}\" opacity=\".2\"/>`;s+=text(207,160,'14.2',50,C.ink,'id=\"battery-number\"')+text(207,183,'VOLTS',13,C.muted,'letter-spacing=\"1.5\"')+text(207,216,'CHARGING',14,C.green,'id=\"battery-status\" letter-spacing=\"1.2\"')+text(207,235,'12 V SYSTEM',11,C.muted,'letter-spacing=\"1\"');")
# Trip: plain large distance instead of boxed odometer digits.
out = patch(out,
    "s+=`<rect x=\"50\" y=\"63\" width=\"200\" height=\"60\" rx=\"3\" fill=\"#0b100b\" stroke=\"#6b7861\" stroke-width=\".7\"/>`;\n"
    "for(let i=0;i<5;i++)s+=`<rect x=\"${55+i*38}\" y=\"67\" width=\"35\" height=\"52\" rx=\"1\" fill=\"#22291f\"/><line x1=\"${56+i*38}\" x2=\"${88+i*38}\" y1=\"93\" y2=\"93\" stroke=\"#000\" opacity=\".6\"/>`;s+=text(150,108,'018.4',40,C.ink,'id=\"trip-distance\" letter-spacing=\"9\"')+text(150,144,'MILES',12,C.muted,'letter-spacing=\"2\" id=\"trip-unit\"')",
    "s+=text(150,116,'18.4',66,C.ink,'id=\"trip-distance\"')+text(150,141,'MILES',13,C.muted,'letter-spacing=\"2\" id=\"trip-unit\"')")
out = patch(out, ".toFixed(1).padStart(5,'0'));setText('trip-unit'", ".toFixed(1));setText('trip-unit'")

# ---------------------------------------------------------------- Dynamics
# Supporting readings join the standard footer strip.
out = patch(out,
    "let strip=page==='dynamics'?'':page==='drive'?",
    "let strip=page==='dynamics'?`<div class=\"strip-item\"><span>O2 DOWN</span><strong id=\"strip-o2\">0.65 V</strong></div><i class=\"strip-divider\"></i>"
    "<div class=\"strip-item\"><span>MAP</span><strong id=\"strip-map\">42 kPa</strong></div><i class=\"strip-divider\"></i>"
    "<div class=\"strip-item\"><span>BARO</span><strong id=\"strip-baro\">100 kPa</strong></div><i class=\"strip-divider\"></i>"
    "<div class=\"strip-item\"><span>LAMBDA</span><strong id=\"strip-lambda\">1.00</strong></div><i class=\"strip-divider\"></i>"
    "<div class=\"strip-item\"><span>EST OIL</span><strong id=\"strip-oil\">98 °C</strong></div>`:page==='drive'?")
out = patch(out,
    "setText('oil-value',d.oilEstimateC===null?'—':fmt(d.oilEstimateC)+'°C');",
    "setText('oil-value',d.oilEstimateC===null?'—':fmt(d.oilEstimateC)+'°C');"
    "setText('strip-o2',d.o2Volts===null?'—':fmt(d.o2Volts,2)+' V');setText('strip-map',d.mapKpa===null?'—':fmt(d.mapKpa)+' kPa');setText('strip-baro',d.baroKpa===null?'—':fmt(d.baroKpa)+' kPa');"
    "setText('strip-lambda',d.lambda===null?'—':fmt(d.lambda,2));setText('strip-oil',d.oilEstimateC===null?'—':fmt(d.oilEstimateC)+' °C');")

# ---------------------------------------------------------------- Drive School
out = patch(out,
    "`<tr><td>${l.from} → ${l.to}</td><td class=\"delta\" style=\"color:${Math.abs(l.delta)>100?'#c29d74':'#8cab82'}\">${l.delta>0?'+':'−'}${Math.abs(l.delta)} <span style=\"font-size:8px;opacity:.65\">RPM</span></td><td style=\"font-size:10px;color:#718469\">${Math.abs(l.delta)<=100?'Matched':l.delta<0?'Short blip':'Over blip'}</td><td class=\"event-score\">${l.score}<small style=\"font-size:8px;color:#67765c\"> / 100</small></td></tr>`",
    "`<tr><td class=\"ev-shift\">${l.from} → ${l.to}</td><td class=\"delta\" style=\"color:${Math.abs(l.delta)>100?'#e3a868':'#7fc79c'}\">${l.delta>0?'+':'−'}${Math.abs(l.delta)} <span>RPM</span></td><td class=\"ev-kind\">${Math.abs(l.delta)<=100?'Matched':l.delta<0?'Short blip':'Over blip'}</td><td class=\"event-score\">${l.score}</td></tr>`")

# ---------------------------------------------------------------- Speed dial
out = patch(out, "s+=`<circle cx=\"150\" cy=\"171\" r=\"67\" fill=\"none\" stroke=\"#424940\" stroke-width=\".6\"/>`+text(150,206,", "s+=text(150,206,")

# ---------------------------------------------------------------- CSS overrides
css = '''
/* windows-variant:start */
/* Dynamics: standard footer strip over the bottom of the stage; scattered readouts and the tag go */
body[data-page="dynamics"] .readout-strip{display:flex;position:relative;z-index:2;height:35px;min-height:35px;flex:0 0 35px;margin-top:-35px;padding:0;gap:16px}
body[data-page="dynamics"] .strip-item{gap:7px}
.dynamics-main .backpanel-signal,.dynamics-main .panel-oil,.dynamics-heading{display:none!important}
body[data-page="dynamics"] .warn-banner{left:50%;transform:translateX(-50%);padding:6px 18px 7px;gap:14px;font-size:15px}
body[data-page="dynamics"] .warn-banner span{font-size:20px}
/* Drive School: the shift list as three recessed plates */
body[data-page="school"] .school-content h2{display:none}
.events{border-collapse:separate;border-spacing:0 6px;width:100%}
.events thead th{font-size:10px;letter-spacing:1.4px;color:#9aa39b;border:0;padding:0 12px 0;font-weight:400}
.events tbody td{background:#0d1112;border:0;border-top:1px solid #000;border-bottom:1px solid #ffffff17;padding:8px 12px;font-size:16px;color:#e6eadf;font-variant-numeric:tabular-nums}
.events tbody td:first-child{border-radius:9px 0 0 9px}
.events tbody td:last-child{border-radius:0 9px 9px 0;text-align:right}
.events .delta{font-size:15px}
.events .delta span{font-size:10px;opacity:.7;letter-spacing:.5px}
.events .ev-kind{font-size:12px;color:#a9b1aa;letter-spacing:.3px}
.events .event-score{font-size:20px;color:#fee678}
.school-tip{font-size:12px;line-height:1.45;margin-top:4px}
html[data-theme="light"] .events tbody td{background:#e9ebe3;border-top-color:#a2aaa4;border-bottom-color:#ffffff;color:#18181a}
html[data-theme="light"] .events .ev-kind{color:#525b54}
html[data-theme="light"] .events thead th{color:#525b54}
/* windows-variant:end */
'''
out = patch(out, '/* materials-revision-32:end */', '/* materials-revision-32:end */' + css)
out = out.replace('</title>', ' · Windows variant</title>', 1)

(root / 'dist/variant-windows.html').write_text(out, encoding='utf-8', newline=chr(10))
print('Built dist/variant-windows.html')

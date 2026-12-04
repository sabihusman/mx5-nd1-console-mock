"""Build the "Readable" design variant from the accepted dashboard.

The accepted design in dist/dashboard.html is never modified. This script
applies a fixed list of source patches plus a CSS override block and writes:

  dist/variant-readable.html   the variant dashboard
  dist/compare.html            a viewer that flips between current and variant

Variant changes (proposal, not accepted design):
  1. Larger text: one-number Trip mini dial, bigger speed/tach/G/School labels,
     bigger footer readouts.
  2. Glass: reflection opacity midway between the accepted design and the
     first variant, easing down slightly while moving.
  3. Shift ring: red only on the last three (redline) bars; "past the shift
     window" becomes dim amber.
  4. Warnings: coolant-high and low-voltage states with a banner, console edge
     tint, mini-dial takeover and a highlighted source dial.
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

# ---------------------------------------------------------------- 1. readability
# Trip mini dial: one large number when small; the full four-statistic face
# stays for the enlarged view and for medium/large slots.
out = patch(out,
    "return gauge('Trip summary',face,'mini-dial mini-trip');",
    "const compact=`<g class=\"trip-compact\">`+text(150,88,'TRIP',36,C.muted,'id=\"mini-trip-cap\" letter-spacing=\"1.5\"')"
    "+text(150,196,'18.4',104,C.ink,'id=\"mini-trip-big\"')+text(150,246,'mi',36,C.muted,'id=\"mini-trip-big-unit\"')+`</g>`;\n"
    " return gauge('Trip summary',`<g class=\"trip-detail\">${face}</g>`+compact,'mini-dial mini-trip');")
out = patch(out,
    " setText('driving-rev-score',score===null?'—':score);",
    " const tripWarning=activeWarning(readings),bigDistance=values.distance!=='—'&&parseFloat(values.distance)>=100?String(Math.round(parseFloat(values.distance))):values.distance;\n"
    " setText('mini-trip-big',tripWarning?tripWarning.value:bigDistance);setText('mini-trip-big-unit',tripWarning?tripWarning.unit:values.distanceUnit);setText('mini-trip-cap',tripWarning?tripWarning.short:'TRIP');\n"
    " document.querySelectorAll('.instrument[data-gauge=\"trip summary\"]').forEach(el=>el.classList.toggle('warn',!!tripWarning));\n"
    " setText('driving-rev-score',score===null?'—':score);")

# Speed dial: larger number, unit and fuel label; odometer leaves the dial.
out = patch(out,
    "text(150,203,'46',52,C.ink,'id=\"speed-number\" style=\"font-weight:300\"')+text(150,222,unit,10,C.muted,'letter-spacing=\"1\"')",
    "text(150,206,'46',64,C.ink,'id=\"speed-number\" style=\"font-weight:300\"')+text(150,227,unit,15,C.muted,'letter-spacing=\"1\"')")
out = patch(out,
    "text(62,261,'E',8,C.muted)+text(238,261,'F',8,C.muted)+text(150,238,'68% · FUEL',8,C.green,'letter-spacing=\"1\" id=\"fuel-label\"')+text(150,258,'018426',9,C.muted,'letter-spacing=\"2\" id=\"odometer\"')",
    "text(60,263,'E',13,C.muted)+text(240,263,'F',13,C.muted)+text(150,251,'68% · FUEL',15,C.green,'letter-spacing=\".6\" id=\"fuel-label\"')+text(150,258,'018426',9,C.muted,'display=\"none\" id=\"odometer\"')")

# Tachometer captions.
out = patch(out,
    "text(150,85,'RPM',10,C.yellow,'letter-spacing=\"2.4\"')+text(150,100,'× 1000',7,C.muted,'letter-spacing=\"1.5\"')",
    "text(150,84,'RPM',13,C.yellow,'letter-spacing=\"2.4\"')+text(150,100,'× 1000',10,C.muted,'letter-spacing=\"1.5\"')")
out = patch(out,
    "text(150,255,'GEAR',7,C.muted,'id=\"tach-gear-caption\" letter-spacing=\"1.4\"')",
    "text(150,257,'GEAR',11,C.muted,'id=\"tach-gear-caption\" letter-spacing=\"1.4\"')")

# G-force captions, axis numbers and combined-G number.
out = patch(out, "toFixed(1).replace('0.','.'),10,C.yellow)", "toFixed(1).replace('0.','.'),13,C.yellow)")
out = patch(out, "toFixed(1).replace('0.','.'),10,C.muted)", "toFixed(1).replace('0.','.'),13,C.muted)")
out = patch(out,
    "text(92,83,'G',compact?24:11,C.muted)+text(92,97,'FORCE',compact?18:8,C.muted,'letter-spacing=\"1\"')+text(150,272,'.16 G',compact?48:23,C.ink,'id=\"g-number\"')",
    "text(92,81,'G',compact?24:15,C.muted)+text(92,97,'FORCE',compact?18:12,C.muted,'letter-spacing=\"1\"')+text(150,272,'.16 G',compact?48:31,C.ink,'id=\"g-number\"')")

# Drive School dial captions and sub-dials.
out = patch(out,
    "text(150,72,'DRIVE SCHOOL',10,C.dark,'letter-spacing=\"1.5\"')+text(150,93,'CITY',8,C.dark,'id=\"score-mode\" letter-spacing=\"2\"')+text(150,146,'93',39,C.dark,'id=\"score-number\"')+text(150,177,'MODE SCORE',7,C.dark,'letter-spacing=\"1.6\"')",
    "text(150,72,'DRIVE SCHOOL',13,C.dark,'letter-spacing=\"1.5\"')+text(150,94,'CITY',11,C.dark,'id=\"score-mode\" letter-spacing=\"2\"')+text(150,146,'93',42,C.dark,'id=\"score-number\"')+text(150,178,'MODE SCORE',10,C.dark,'letter-spacing=\"1.6\"')")
out = patch(out,
    "`<circle cx=\"104\" cy=\"214\" r=\"24\" fill=\"#23261c\"/><circle cx=\"196\" cy=\"214\" r=\"24\" fill=\"#23261c\"/>`+text(104,208,'REV MATCH',5,'#c8c5a4','letter-spacing=\".4\"')+text(104,228,'95',18,C.yellow,'id=\"rev-score\"')+text(196,208,'SHIFTS',5,'#c8c5a4','letter-spacing=\".5\"')+text(196,228,'8',18,C.yellow,'id=\"shift-number\"')",
    "`<circle cx=\"106\" cy=\"213\" r=\"27\" fill=\"#23261c\"/><circle cx=\"194\" cy=\"213\" r=\"27\" fill=\"#23261c\"/>`+text(106,204,'REV MATCH',7.5,'#e4e1c4','letter-spacing=\".2\"')+text(106,229,'95',22,C.yellow,'id=\"rev-score\"')+text(194,204,'SHIFTS',7.5,'#e4e1c4','letter-spacing=\".5\"')+text(194,229,'8',22,C.yellow,'id=\"shift-number\"')")

# Session window: supporting labels up to roughly 10 px or more on screen.
for old, new in [
    ("text(150,56,'FUEL',10,C.green,", "text(150,58,'FUEL',14,C.green,"),
    ("text(150,173,'PERCENT',8,C.muted,", "text(150,175,'PERCENT',12,C.muted,"),
    ("text(150,215,'~210 mi',16,C.ink,", "text(150,214,'~210 mi',19,C.ink,"),
    ("text(150,237,'EST. RANGE',7,C.muted,", "text(150,236,'EST. RANGE',11,C.muted,"),
    ("text(150,41,'THIS SESSION',10,C.muted,", "text(150,43,'THIS SESSION',13,C.muted,"),
    ("text(150,142,'MILES',8,C.muted,", "text(150,144,'MILES',12,C.muted,"),
    ("text(98,178,'AVG. SPEED',7,C.green,", "text(98,180,'AVG. SPEED',11,C.green,"),
    ("text(204,178,'AVG. MPG',7,C.green,", "text(204,180,'AVG. MPG',11,C.green,"),
    ("text(150,50,'ELECTRICAL',10,C.ink,", "text(150,52,'ELECTRICAL',13,C.ink,"),
    ("text(204,173,'VOLTS',8,C.muted,", "text(204,175,'VOLTS',12,C.muted,"),
    ("text(150,270,'12 V SYSTEM',7,C.muted,", "text(150,271,'12 V SYSTEM',10,C.muted,"),
]:
    out = patch(out, old, new)

# ---------------------------------------------------------------- 3. shift ring
out = patch(out,
    "tracks+=`<path class=\"ring-track\" d=\"${d}\"/>`;",
    "tracks+=`<path class=\"ring-track${i>=15?' redline':''}\" d=\"${d}\"/>`;")
out = patch(out,
    "setAttr('shift-ring-seg-'+i,'stroke',state.cue?C.clutch:state.late?'#e7584f':C.yellow);",
    "setAttr('shift-ring-seg-'+i,'stroke',i>=15?'#e7584f':state.cue?C.clutch:state.late?'#c08a3e':C.yellow);")
out = patch(out, '<option value="past">Past window · red</option>', '<option value="past">Past window · amber</option>')

# ---------------------------------------------------------------- 4. warnings
out = patch(out,
    "const requestedPage=(new URLSearchParams(location.search).get('page')",
    "let warnSample=new URLSearchParams(location.search).get('warn');if(!['coolant','voltage'].includes(warnSample))warnSample='none';\n"
    "const requestedPage=(new URLSearchParams(location.search).get('page')")
out = patch(out,
    "function timeFormat(s,full=false){",
    "// Variant: one attention state for readings that need action. Thresholds are placeholders.\n"
    "function activeWarning(r){\n"
    " if(Number.isFinite(r.cool)&&r.cool>108)return {key:'coolant',label:'COOLANT HIGH',short:'COOLANT',value:String(Math.round(r.cool)),unit:'°C',gauge:'coolant temperature'};\n"
    " if(Number.isFinite(r.batt)&&r.batt<12.2)return {key:'voltage',label:'LOW VOLTAGE',short:'VOLTS',value:r.batt.toFixed(1),unit:'V',gauge:'battery voltage'};\n"
    " return null;\n"
    "}\n"
    "function updateWarning(){\n"
    " const w=activeWarning(readings);document.body.classList.toggle('has-warning',!!w);\n"
    " if(w)document.body.dataset.warning=w.key;else delete document.body.dataset.warning;\n"
    " $('warn-banner').hidden=!w;if(w){$('warn-label').textContent=w.label;$('warn-value').textContent=w.value+' '+w.unit}\n"
    " document.querySelectorAll('.instrument[data-gauge]').forEach(el=>el.classList.toggle('alert',!!w&&el.dataset.gauge===w.gauge));\n"
    " setText('battery-status',readings.batt<12.2?'LOW VOLTAGE':'CHARGING');setAttr('battery-status','style','fill:'+(readings.batt<12.2?'#e7584f':C.green));\n"
    "}\n"
    "function timeFormat(s,full=false){")
out = patch(out,
    "text(150,252,'CHARGING',9,C.green,'letter-spacing=\"2\"')",
    "text(150,252,'CHARGING',12,C.green,'id=\"battery-status\" letter-spacing=\"2\"')")
out = patch(out,
    "function updateGauges(){if(ringPreview==='rising')readings=ringSampleReadings(readings);const r=readings,",
    "function updateGauges(){if(ringPreview==='rising')readings=ringSampleReadings(readings);"
    "if(warnSample==='coolant')readings.cool=112+Math.sin(t*.4);if(warnSample==='voltage')readings.batt=11.6+Math.sin(t*.5)*.05;const r=readings,")
out = patch(out,
    "updateDynamics();updateDrivingAux();updateShiftRing();updatePowerGauge();syncGaugeDetail();\n}",
    "updateWarning();document.body.classList.toggle('is-moving',r.speed>3);updateDynamics();updateDrivingAux();updateShiftRing();updatePowerGauge();syncGaugeDetail();\n}")
out = patch(out,
    '<div class="dynamics-review"><label for="shift-ring-sample">',
    '<div class="dynamics-review"><label for="warning-sample">Warning sample <select id="warning-sample"><option value="none">No warning</option>'
    '<option value="coolant">Coolant high</option><option value="voltage">Low voltage</option></select></label></div>'
    '<div class="dynamics-review"><label for="shift-ring-sample">')
out = patch(out,
    "if(window.frameElement?.dataset.transitionPreview==='true'){running=false;t=14;}compute();render();",
    "$('warning-sample').value=warnSample;$('warning-sample').onchange=e=>{warnSample=e.target.value;compute();updateGauges()};\n"
    "if(window.frameElement?.dataset.transitionPreview==='true'){running=false;t=14;}compute();render();")
out = patch(out,
    '<div class="toast" id="toast"',
    '<div class="warn-banner" id="warn-banner" role="alert" hidden><b id="warn-label"></b><span id="warn-value"></span></div>\n<div class="toast" id="toast"')

# ---------------------------------------------------------------- CSS overrides
css = '''
/* readable-variant:start */
/* 1 · readability */
.instrument.mini-dial .trip-detail{display:none}
.instrument:not(.mini-dial) .trip-compact,.detail-face .trip-compact{display:none}
.strip-item span{font-size:11px;color:#a9b1aa;letter-spacing:1.1px}
.strip-item strong{font-size:17px;color:#e6eadf}
.strip-item strong small{font-size:11px;color:#a9b1aa}
.readout-strip{gap:26px}
html[data-theme="light"] .strip-item span,html[data-theme="light"] .strip-item strong small{color:#454d47}
/* 2 · glass midway between the accepted design (.72) and the first variant (.34), easing down slightly while moving */
.glass-sweep{opacity:calc(var(--light-opacity)*.53);transition:opacity 1.2s ease}
.lens:before{opacity:.75;transition:opacity 1.2s ease}
.mini-rev .glass-sweep{opacity:calc(var(--light-opacity)*.24)}
.mini-trip .glass-sweep{opacity:calc(var(--light-opacity)*.38)}
body.is-moving .glass-sweep{opacity:calc(var(--light-opacity)*.42)}
body.is-moving .lens:before{opacity:.6}
body.is-moving .mini-rev .glass-sweep{opacity:calc(var(--light-opacity)*.18)}
body.is-moving .mini-trip .glass-sweep{opacity:calc(var(--light-opacity)*.28)}
html[data-theme="light"] .glass-sweep{opacity:calc(var(--light-opacity)*.17)}
/* 3 · red is reserved for the redline bars */
.shift-ring .ring-track.redline{stroke:#b7282485}
.shift-ring.is-late .ring-bars{filter:none}
/* 4 · warnings */
.warn-banner{position:fixed;left:50%;bottom:calc(var(--preview-safe-bottom,21px) + 1px);transform:translateX(-50%);z-index:10;display:flex;align-items:baseline;gap:14px;padding:6px 18px 7px;border-radius:8px;background:#b72824;color:#fff;font:600 15px system-ui,sans-serif;letter-spacing:1.3px;box-shadow:0 4px 18px #0009;pointer-events:none;white-space:nowrap}
.warn-banner[hidden]{display:none}
.warn-banner span{font-size:20px;font-weight:500;letter-spacing:0;font-variant-numeric:tabular-nums}
body.has-warning .readout-strip{visibility:hidden}
body[data-page="dynamics"] .warn-banner{left:108px;transform:none;padding:5px 13px 6px;gap:10px;font-size:13px}
body[data-page="dynamics"] .warn-banner span{font-size:18px}
body[data-warning="coolant"] [data-gauge="coolant temperature"] text[id$="coolant-status"]{fill:#ff8d84!important}
body.has-warning:after{content:"";position:fixed;inset:0;z-index:20;pointer-events:none;box-shadow:inset 0 0 0 3px #e7584f,inset 0 0 38px #e7584f59;animation:warn-edge 1.1s ease-in-out 3}
@keyframes warn-edge{50%{opacity:.25}}
@media(prefers-reduced-motion:reduce){body.has-warning:after{animation:none}}
.mini-trip.warn .lens{background:#b72824!important}
.mini-trip.warn .lens>svg text{fill:#fff!important}
.alert .bezel{box-shadow:0 0 0 3px #e7584f,0 0 22px #e7584f66,0 15px 30px #0008}
/* readable-variant:end */
'''
out = patch(out, '/* optional-light-theme:end */', '/* optional-light-theme:end */' + css)
out = out.replace('</title>', ' · Readable variant</title>', 1)

(root / 'dist/variant-readable.html').write_text(out, encoding='utf-8', newline=chr(10))
print('Built dist/variant-readable.html')

compare = '''<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><meta name="theme-color" content="#151819"><title>MX-5 · Current vs Readable variant</title><style>
*{box-sizing:border-box}html,body{margin:0;width:100%;height:100%;overflow:hidden;background:#151819;color:#d3d7d4;font:13px system-ui,sans-serif}body{display:flex;flex-direction:column;align-items:center}
.toolbar{flex:none;width:100%;padding:12px 12px 6px;display:flex;flex-wrap:wrap;gap:8px 18px;justify-content:center;align-items:center}
.group{display:flex;gap:6px;align-items:center}.group>span{font-size:11px;letter-spacing:1px;color:#95a198;margin-right:2px}
button{border:1px solid #626d68;border-radius:20px;min-height:36px;padding:0 14px;background:#252e2a;color:#d3d7d4;font:13px system-ui,sans-serif;cursor:pointer}
button[aria-pressed="true"]{background:#fee678;color:#131713;border-color:#fee678}button:focus-visible{outline:2px solid #fff;outline-offset:2px}button:disabled{opacity:.4;cursor:default}
.workspace{flex:1;min-height:0;width:100%;display:flex;align-items:center;justify-content:center;overflow:hidden}
#phone{position:relative;width:874px;height:402px;flex:none;transform:scale(var(--scale,1));transform-origin:center;border-radius:24px;box-shadow:0 0 0 2px #48524d,0 14px 45px #0005;background:#252829}
iframe{position:absolute;inset:0;width:874px;height:402px;border:0;border-radius:inherit}iframe[hidden]{display:none}
.hint{flex:none;margin:0 10px 10px;font-size:11px;color:#95a198;text-align:center}
@media(max-height:520px){.toolbar{padding:4px 8px 2px;gap:4px 12px}button{min-height:30px;padding:0 10px;font-size:12px}.hint{display:none}#phone{border-radius:12px}}
</style></head><body>
<div class="toolbar">
 <div class="group" role="group" aria-label="Design"><span>DESIGN</span><button data-design="current" aria-pressed="false">Current</button><button data-design="variant" aria-pressed="true">Readable variant</button></div>
 <div class="group" role="group" aria-label="Window"><span>WINDOW</span><button data-page="drive" aria-pressed="true">Driving</button><button data-page="engine" aria-pressed="false">Engine</button><button data-page="session" aria-pressed="false">Session</button><button data-page="dynamics" aria-pressed="false">Dynamics</button><button data-page="school" aria-pressed="false">School</button></div>
 <div class="group" role="group" aria-label="Warning sample"><span>WARNING</span><button data-warn="none" aria-pressed="true">None</button><button data-warn="coolant" aria-pressed="false">Coolant</button><button data-warn="voltage" aria-pressed="false">Voltage</button></div>
</div>
<div class="workspace" id="workspace"><div id="phone"><iframe id="frame-current" title="Current accepted dashboard" allow="accelerometer; gyroscope" hidden></iframe><iframe id="frame-variant" title="Readable variant dashboard" allow="accelerometer; gyroscope"></iframe></div></div>
<p class="hint" id="hint"></p>
<script>
const state={design:'variant',page:'drive',warn:'none'};
const frames={current:document.getElementById('frame-current'),variant:document.getElementById('frame-variant')};
function load(){
 frames.current.src='dashboard.html?page='+state.page;
 frames.variant.src='variant-readable.html?page='+state.page+(state.warn==='none'?'':'&warn='+state.warn);
}
function sync(){
 frames.current.hidden=state.design!=='current';frames.variant.hidden=state.design!=='variant';
 for(const b of document.querySelectorAll('button'))for(const key of ['design','page','warn'])if(b.dataset[key]!==undefined)b.setAttribute('aria-pressed',b.dataset[key]===state[key]);
 for(const b of document.querySelectorAll('[data-warn]'))b.disabled=state.design!=='variant';
 document.getElementById('hint').textContent=state.design==='variant'?'Readable variant · proposal for review · warning samples exist only in the variant':'Current accepted design · unchanged';
}
document.querySelector('.toolbar').addEventListener('click',e=>{
 const b=e.target.closest('button');if(!b||b.disabled)return;
 if(b.dataset.design){state.design=b.dataset.design;sync();return}
 if(b.dataset.page)state.page=b.dataset.page;if(b.dataset.warn)state.warn=b.dataset.warn;
 load();sync();
});
function fit(){const r=document.getElementById('workspace').getBoundingClientRect();document.documentElement.style.setProperty('--scale',Math.min(1,(r.width-8)/874,(r.height-8)/402));}
new ResizeObserver(fit).observe(document.getElementById('workspace'));fit();load();sync();
</script></body></html>'''
(root / 'dist/compare.html').write_text(compare, encoding='utf-8', newline=chr(10))
print('Built dist/compare.html')

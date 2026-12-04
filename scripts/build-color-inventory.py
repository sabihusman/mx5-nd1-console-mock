"""Inventory the actual prototype tokens, materials and observed browser CSS colors."""
from pathlib import Path
import re,json,ast,html
r=Path(__file__).resolve().parents[1]
s=(r/'dist/dashboard.html').read_text()
light=(r/'assets/themes/light.css').read_text()
dark=re.sub(r'/\* optional-light-theme:start \*/.*?/\* optional-light-theme:end \*/','',s,flags=re.S)
dark=re.sub(r'<script id="theme-bootstrap">.*?</script>','',dark,flags=re.S)
dark=re.sub(r'/\* theme-controller:start \*/.*?/\* theme-controller:end \*/','',dark,flags=re.S)
palette=ast.literal_eval(re.search(r'const C=(\{[^;]+\});',s)[1])
roles=[
 ['Console','#252829','#D8D8D3'],['Normal dial face, center / edge','#111617 / #030607','#FAF9F3 / #F3F1E8'],['Primary numbers','#CACACA','#18181A'],['Secondary text','#999999','#606562'],
 ['RPM scale','#FEE678','#18181A'],['RPM needle, clutch released','#FEE678','#91062A'],['RPM needle / dash, clutch pressed','#60B788','#286044'],['Speed needle / G-force marker','#FC9F51','#FC9F51'],['Fuel / trip green','#449469','#286044'],['Redline','#B72824','#B72824'],
 ['Rev-match and Drive School faces','#FEE678','#FEE678'],['Text on yellow faces','#080808','#080808'],['Shift ring, rising','#FEE678','#FEE678'],['Shift ring, shift window','#60B788','#60B788'],['Shift ring, late / HP channel','#E7584F','#E7584F'],['Torque channel','#FEE678','#FEE678'],
 ['Power dial face, center / edge','#111617 / #030607','#111A1B'],['Intake column','#60B788','#60B788'],['Intake text','#60B788','#286044'],['Cold temperature blue','#2C4999','#2C4999'],['Brake accent','#E78A7E','#B86257'],['Brake label','#E78A7E','#A1423C'],['Pressure / yaw accent','#95C9DD','#39768B'],['Air/fuel lavender','#B4A5DF','#695286'],['O2 label','#FC9F51','#9B4B15'],['Trip MPG label','#FEE678','#9B6416'],['Active page / dial dot','#FEE678','#9B6416'],['Oil label','#FEE678','#805411'],['Gear badge fill','#121711','#F5EDCF'],['Shift-ring empty track','#6A74716B','#464C49']]
nav=[['Driving','#E78A7E'],['Engine','#FEE678'],['Session','#FC9F51'],['Dynamics','#95C9DD'],['Drive School','#60B788']]
reflections=[['Daylight','#FFF5E0'],['Golden hour','#FFBD71'],['Night tint','#BED4FF'],['Initial fallback tint','#FFF5DC']]
catalog={}
def norm(v):
 v=v.upper();h=v[1:]
 if len(h) in (3,4):h=''.join(x*2 for x in h)
 return '#'+h
def add(v,group,where=''):
 v=norm(v);d=catalog.setdefault(v,{'hex':v,'groups':set(),'locations':set()});d['groups'].add(group)
 if where and len(d['locations'])<6:d['locations'].add(where)
def literals(txt,group):
 for n,line in enumerate(txt.splitlines(),1):
  for v in re.findall(r'#[0-9a-fA-F]{8}\b|#[0-9a-fA-F]{6}\b|#[0-9a-fA-F]{4}\b|#[0-9a-fA-F]{3}\b',line):add(v,group,'line '+str(n))
literals(dark,'Shared / dark source')
literals(light,'Light stylesheet literals')
for p in (r/'assets/mode-icons').glob('*.svg'):literals(p.read_text(),'Navigation SVGs')
observed_path=r/'docs/computed-color-audit.json'
observed=json.loads(observed_path.read_text()) if observed_path.exists() else {}
for theme,pages in observed.items():
 for page,expressions in pages.items():
  for expr in expressions:
   for parts in re.findall(r'rgba?\(([^()]*)\)',expr):
    vals=[float(x.strip()) for x in parts.split(',')]
    if len(vals) not in (3,4):continue
    code='#'+''.join(f'{max(0,min(255,round(x))):02X}' for x in vals[:3])
    if len(vals)==4 and vals[3]<1:code+=f'{round(vals[3]*255):02X}'
    add(code,theme.title()+' observed',page)
for _,v in reflections:add(v,'Reflection tint')
rows=[]
for k in sorted(catalog):
 d=catalog[k];d['groups']=sorted(d['groups']);d['locations']=sorted(d['locations']);d['rgb']=[int(k[i:i+2],16) for i in (1,3,5)];d['alpha']=round(int(k[7:9],16)/255,4) if len(k)==9 else 1;rows.append(d)
data={'title':'MX-5 live mockup color inventory','revision':30,'dark_default':True,'palette':palette,'role_comparison':roles,'navigation_accents':nav,'reflection_tints':reflections,'colors':rows,'scope':'Explicit prototype color values and observed browser CSS colors. Source catalog includes retained alternative rules. Raster artwork, gradient interpolation and alpha blending produce additional pixel shades.'}
(r/'docs/color-inventory.json').write_text(json.dumps(data,indent=2)+'\n')
def chips(c):return ''.join('<span class="chip" style="background:'+h+'"></span><code>'+h+'</code>' for h in c.split(' / '))
role_table=''.join('<tr><td>'+html.escape(name)+'</td><td>'+chips(d)+'</td><td>'+chips(l)+'</td></tr>' for name,d,l in roles)
def items(items):return ''.join('<div class="mini">'+chips(c)+'<span>'+html.escape(n)+'</span></div>' for n,c in items)
page='''<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>MX-5 · Color Inventory</title><style>
*{box-sizing:border-box}body{margin:0;background:#151a1b;color:#e5e8e4;font:15px/1.5 system-ui,sans-serif}.wrap{max-width:1140px;margin:auto;padding:36px 24px 70px}h1{font-size:34px;font-weight:450;margin:4px 0 10px}h2{font-weight:500;font-size:22px;margin:36px 0 12px}p{color:#aeb9b2;max-width:900px}a{color:#fee678}.eyebrow{color:#fee678;font-size:11px;letter-spacing:2px}table{border-collapse:collapse;width:100%;font-size:14px}th,td{text-align:left;padding:11px 12px;border-bottom:1px solid #5b6b6155}th{color:#aeb9b2;font-weight:500}code{font:13px ui-monospace,monospace;display:inline-block;vertical-align:middle;margin-right:8px}.chip{width:21px;height:21px;border-radius:50%;border:1px solid #808c8288;display:inline-block;vertical-align:middle;margin-right:7px}.mini-grid{display:flex;flex-wrap:wrap;gap:12px}.mini{padding:14px;background:#222b28;border:1px solid #65736655;border-radius:8px;display:flex;align-items:center;gap:4px}.mini span:last-child{margin-left:5px;font-size:13px}input,select,button{font:inherit;color:#e5e8e4;background:#222b28;border:1px solid #657366;border-radius:6px;padding:10px 13px}button{cursor:pointer}.filters{display:flex;gap:10px;flex-wrap:wrap;margin:20px 0}input{flex:1;min-width:170px}.catalog{display:grid;grid-template-columns:repeat(auto-fit,minmax(190px,1fr));gap:12px}.card{background:#222b28;border:1px solid #65736655;border-radius:8px;overflow:hidden}.sample{height:70px;background:repeating-conic-gradient(#c6cbc6 0% 25%,#eef0eb 0% 50%) 50%/16px 16px}.paint{height:100%;width:100%}.card-body{padding:12px}.card-body code{font-size:16px;display:block}.card-body p{font-size:12px;margin:5px 0}.card-body button{padding:4px 9px;font-size:12px}.material{background:#222b28;border:1px solid #65736655;border-radius:8px;padding:14px;margin-top:12px;overflow:auto}.material code{white-space:pre-wrap;overflow-wrap:anywhere}.count{color:#fee678;font-size:13px}.scroll{overflow-x:auto}@media(max-width:600px){.wrap{padding:24px 14px}h1{font-size:27px}table{font-size:12px}td,th{padding:9px 6px}code{font-size:11px}.chip{width:15px;height:15px}}
</style></head><body><main class="wrap"><div class="eyebrow">MX-5 INSTRUMENT STUDY · REVISION 30</div><h1>Dashboard color inventory</h1><p>The actual mockup palette, including the optional ivory light theme. Dark remains the default. Values below come from the implementation; the separate Luce image-sampled palette is a reference, not this app's complete token list.</p><p><a href="https://mx5-luce-instrument-study.ratedhouse3.chatgpt.site">Open dashboard</a> · <button id="download">Download inventory JSON</button></p><h2>Color roles by theme</h2><div class="scroll"><table><thead><tr><th>Role</th><th>Dark</th><th>Light</th></tr></thead><tbody>ROLE_TABLE</tbody></table></div><h2>Destination accents · both themes</h2><div class="mini-grid">NAV_ITEMS</div><h2>Reflection tints</h2><div class="mini-grid">LIGHT_ITEMS</div><p>Glass uses the selected tint at several alpha levels and a phone-motion angle. The light theme reduces reflection opacity without changing the dark treatment. Night illumination fades the reflection.</p><h2>Material recipes</h2><div id="recipes"></div><h2>Complete value catalog</h2><p>Solid colors and alpha values from the source, plus computed CSS colors observed across all five windows and Settings in both themes. Retained source rules are labeled separately from observed colors. The red car PNG and gradient blending create additional pixel shades.</p><div class="filters"><input id="search" placeholder="Search HEX, RGB or category" aria-label="Search colors"><select id="group" aria-label="Filter color category"><option value="">All categories</option></select></div><div class="count" id="count"></div><div class="catalog" id="catalog"></div></main><script id="data" type="application/json">DATA_JSON</script><script>
const d=JSON.parse(document.getElementById('data').textContent),groups=[...new Set(d.colors.flatMap(c=>c.groups))].sort();for(const g of groups){const o=document.createElement('option');o.value=g;o.textContent=g;document.getElementById('group').append(o)}
function render(){const q=document.getElementById('search').value.toLowerCase(),g=document.getElementById('group').value;const rows=d.colors.filter(c=>(!g||c.groups.includes(g))&&JSON.stringify(c).toLowerCase().includes(q));document.getElementById('count').textContent=rows.length+' of '+d.colors.length+' unique encoded values';document.getElementById('catalog').innerHTML=rows.map(c=>'<article class="card"><div class="sample"><div class="paint" style="background:'+c.hex+'"></div></div><div class="card-body"><code>'+c.hex+'</code><p>RGB '+c.rgb.join(', ')+(c.alpha<1?' · alpha '+c.alpha:'')+'</p><p>'+c.groups.join(' · ')+'</p><button data-copy="'+c.hex+'">Copy HEX</button></div></article>').join('')};document.getElementById('search').oninput=render;document.getElementById('group').onchange=render;document.getElementById('catalog').onclick=e=>{if(e.target.dataset.copy)navigator.clipboard?.writeText(e.target.dataset.copy)};document.getElementById('download').onclick=()=>{const a=document.createElement('a'),u=URL.createObjectURL(new Blob([JSON.stringify(d,null,2)],{type:'application/json'}));a.href=u;a.download='MX5_Dark_And_Light_Colors.json';a.click();setTimeout(()=>URL.revokeObjectURL(u),1000)};for(const [name,css] of d.materials){const box=document.createElement('div');box.className='material';const b=document.createElement('b');b.textContent=name;const p=document.createElement('p'),c=document.createElement('code');c.textContent=css;p.append(c);box.append(b,p);document.getElementById('recipes').append(box)}render();
</script></body></html>'''
data['materials']=[
 ['Dark dial face','radial-gradient(ellipse at 42% 32%, #111617, #030607 82%)'],
 ['Dark bezel','conic-gradient(from var(--rim-angle), #151A1C, #656E6E 14%, #2D3436 29%, #101619 49%, #78807F 65%, #313A3D 80%, #151A1C)'],
 ['Dark navigation face','radial-gradient(ellipse at 45% 20%, #25312E, #0B1213 78%)'],
 ['Light dial face','radial-gradient(ellipse at 42% 32%, #FAF9F3, #F3F1E8 82%)'],
 ['Light bezel','conic-gradient(from var(--rim-angle), #969D9A, #F3F5EF 14%, #A0A7A4 29%, #5D6765 49%, #EEF0EA 65%, #929C98 80%, #B2BAB5)'],
 ['Light navigation face','radial-gradient(ellipse at 45% 20%, #FAFBF4, #E3E7DF 78%)'],
 ['Dark console texture','base #252829; repeating white alpha .004 / black alpha .006'],
 ['Light console texture','base #D8D8D3; repeating #FFFFFF06 / #00000002'],
 ['Dark glass sweep','tint rgba(var(--light-color), .6); opacity calc(var(--light-opacity) * .72); blur 1.6px'],
 ['Light glass sweep','same tint; opacity calc(var(--light-opacity) * .22); blur 5px']]
(r/'docs/color-inventory.json').write_text(json.dumps(data,indent=2)+'\n')
page=page.replace('ROLE_TABLE',role_table).replace('NAV_ITEMS',items(nav)).replace('LIGHT_ITEMS',items(reflections)).replace('DATA_JSON',json.dumps(data,separators=(',',':')).replace('</','<\\/'))
(r/'dist/color-inventory.html').write_text(page)
print('Built inventory:',len(rows),'unique encoded colors across source and observed CSS.')

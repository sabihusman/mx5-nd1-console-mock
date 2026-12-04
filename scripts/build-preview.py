from pathlib import Path
import base64

root = Path(__file__).resolve().parents[1]
# Keep the approved vehicle artwork inline so srcdoc and downloaded demos work offline.
dashboard_path = root/'dist/dashboard.html'
dashboard = dashboard_path.read_text(encoding='utf-8')
import re
light_css=(root/'assets/themes/light.css').read_text(encoding='utf-8')
theme_script=(root/'scripts/theme-controller.js').read_text(encoding='utf-8')
dashboard=re.sub(r'/\* optional-light-theme:start \*/.*?/\* optional-light-theme:end \*/',lambda _: '/* optional-light-theme:start */\n'+light_css+'/* optional-light-theme:end */',dashboard,flags=re.S)
dashboard=re.sub(r'/\* theme-controller:start \*/.*?/\* theme-controller:end \*/',lambda _: '/* theme-controller:start */\n'+theme_script+'\n/* theme-controller:end */',dashboard,flags=re.S)
vehicle = base64.b64encode((root/'assets/vehicles/nd1-red-overhead.png').read_bytes()).decode()
dashboard, count = re.subn(r'^const ND1_RED_CAR_IMAGE = .*?;$', lambda _: 'const ND1_RED_CAR_IMAGE = "data:image/png;base64,'+vehicle+'";', dashboard, count=1, flags=re.M)
if count != 1:
    raise ValueError('Missing ND1 image embedding marker')
dashboard_path.write_text(dashboard, encoding='utf-8', newline=chr(10))
payload = base64.b64encode((root/'dist/dashboard.html').read_bytes()).decode()
shell = '''<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1,viewport-fit=cover"><meta name="theme-color" content="#151819"><title>MX-5 · Landscape Phone Mockup</title><style>
*{box-sizing:border-box}html,body{margin:0;width:100%;height:100%;overflow:hidden;background:#151819;color:#c8cdca;font:12px system-ui,sans-serif}body{display:flex;align-items:center;justify-content:center}#phone{position:relative;width:874px;height:402px;flex:none;transform:scale(var(--scale,1));transform-origin:center;border:0;background:#252829;box-shadow:0 0 0 2px #444c4e,0 20px 70px #0007;border-radius:24px}iframe{display:block;width:874px;height:402px;border:0;border-radius:inherit}.format-note{position:fixed;top:24px;left:16px;right:16px;text-align:center;letter-spacing:1.1px;color:#aeb7b5;font-size:11px}.rotate-note{display:none} @media(max-height:500px){#phone{border-radius:0;box-shadow:none}.format-note{display:none}}@media(orientation:portrait){.rotate-note{display:block;margin-top:8px;letter-spacing:0;color:#84918e}}
</style></head><body><div class="format-note">LANDSCAPE PHONE PREVIEW · 874 × 402<span class="rotate-note">Rotate your phone for a larger preview.</span></div><div id="phone"><iframe id="dashboard-frame" title="MX-5 landscape dashboard" allow="accelerometer; gyroscope; geolocation"></iframe></div><script>
const frame=document.getElementById('dashboard-frame');
const query=new URLSearchParams(location.search);
frame.dataset.page=query.get('page')||'drive';
frame.dataset.layout=query.get('layout')||'';
frame.dataset.transition=query.get('transition')||'balloon';
frame.dataset.transitionPreview=['balloon','glide'].includes(query.get('transition'))?'true':'false';
frame.srcdoc=new TextDecoder().decode(Uint8Array.from(atob('__PAYLOAD__'),c=>c.charCodeAt(0)));
function fit(){document.documentElement.style.setProperty('--scale',Math.min(1,innerWidth/874,innerHeight/402));}
addEventListener('resize',fit);fit();
</script></body></html>'''
(root/'dist/index.html').write_text(shell.replace('__PAYLOAD__',payload), encoding='utf-8', newline=chr(10))
print('Built standalone fixed landscape preview.')

# Keep the comparison self-contained and synchronized with the same inner UI.
if (root/'scripts/build-transition-review.py').exists():
    import runpy
    runpy.run_path(str(root/'scripts/build-transition-review.py'))

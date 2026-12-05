"""Build the "Materials" design variant from the current dashboard.

dist/dashboard.html (revision 31) is never modified. This script applies a short
list of source patches plus a CSS override block and writes
dist/variant-materials.html. dist/compare.html flips between the variant, the
current design and revision 30.

Variant changes (proposal, not accepted design):
  1. Console material: brushed grain, a satin sheen and a vignette on the
     faceplate, contact shadows under every dial, an engraved footer groove.
  2. Sun compass built like the corner buttons: graphite rim, recessed face,
     lower accent.
  3. Sun compass shown on all five windows; the Dynamics heading text gives way.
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

# ---------------------------------------------------------------- 2. compass built like the corner buttons
out = patch(out,
    '<div class="sun-compass" id="sun-compass" aria-hidden="true"><svg viewBox="-25 -25 50 50"><circle r="21" class="sc-ring"/><circle r="10.5" class="sc-mid"/>'
    '<g id="sun-north"><path d="M24.5 0h-4M0 24.5v-4M-24.5 0h4" class="sc-t"/><path d="M0 -24.5v6.5" class="sc-n"/><text y="-11.2" class="sc-nt">N</text></g>'
    '<path d="M0 -7L4.6 6.5L0 3.8L-4.6 6.5Z" class="sc-car"/><circle id="sun-dot" r="3.6" class="sc-sun"/></svg></div>',
    '<div class="sun-compass" id="sun-compass" aria-hidden="true"><span class="window-mode"><span class="window-mode-inner"><svg viewBox="-25 -25 50 50"><circle r="10.5" class="sc-mid"/>'
    '<g id="sun-north"><path d="M21.5 0h-4M0 21.5v-4M-21.5 0h4" class="sc-t"/><path d="M0 -21.5v5" class="sc-n"/><text y="-9.6" class="sc-nt">N</text></g>'
    '<path d="M0 -7L4.6 6.5L0 3.8L-4.6 6.5Z" class="sc-car"/><circle id="sun-dot" r="3.4" class="sc-sun"/></svg></span></span></div>')
# Keep the sun dot inside the recessed face, clear of the lower accent.
out = patch(out, "const r=19*(1-Math.max(SUN.el,0)/90);", "const r=16.5*(1-Math.max(SUN.el,0)/90);")

# ---------------------------------------------------------------- CSS overrides
css = '''
/* materials-variant:start */
/* 1 · the faceplate reads as brushed, satin aluminium */
html:not([data-theme="light"]) body{background:#1d2021}
html:not([data-theme="light"]) .app{background-color:#25282a;background-image:
 radial-gradient(ellipse 78% 92% at 50% 44%,transparent 52%,rgba(0,0,0,.34) 100%),
 linear-gradient(180deg,rgba(255,255,255,.055) 0%,rgba(255,255,255,.012) 22%,rgba(255,255,255,0) 45%,rgba(0,0,0,.10) 78%,rgba(0,0,0,.20) 100%),
 linear-gradient(90deg,rgba(255,255,255,0) 0%,rgba(255,255,255,.028) 30%,rgba(255,255,255,.04) 48%,rgba(255,255,255,.02) 66%,rgba(255,255,255,0) 100%),
 repeating-linear-gradient(0deg,rgba(255,255,255,.022) 0,rgba(255,255,255,.022) .5px,rgba(0,0,0,.03) .5px,rgba(0,0,0,.03) 1.3px,rgba(255,255,255,.008) 1.3px,rgba(255,255,255,.008) 2.9px)}
html[data-theme="light"] .app{background-image:
 radial-gradient(ellipse 78% 92% at 50% 44%,transparent 55%,rgba(60,66,62,.16) 100%),
 linear-gradient(180deg,rgba(255,255,255,.30) 0%,rgba(255,255,255,0) 40%,rgba(0,0,0,.05) 100%),
 repeating-linear-gradient(0deg,#ffffff0a 0,#ffffff0a .5px,#00000005 .5px,#00000005 1.3px)}
/* contact shadows seat each dial in the faceplate */
html:not([data-theme="light"]) .instrument:not(.alert):not(.layout-drop-target)>.bezel{box-shadow:0 0 0 2px #151b1c,0 1px 2px #c7d2ce25,inset 0 1px 1px #d2dbd545,inset 0 -2px 2px #06090a,0 14px 22px -8px rgba(0,0,0,.75),0 4px 7px rgba(0,0,0,.45)}
html[data-theme="light"] .instrument:not(.alert):not(.layout-drop-target)>.bezel{box-shadow:0 0 0 2px #727c77,0 2px 5px #00000030,inset 0 1px 1px #ffffffb3,inset 0 -2px 2px #656f69,0 12px 18px -8px rgba(40,46,42,.45)}
/* the footer rule becomes an engraved groove */
html:not([data-theme="light"]) .readout-strip{border-top:1px solid #0b0d0e;box-shadow:inset 0 1px 0 rgba(255,255,255,.07)}
/* 2 · compass shares the corner buttons' rim, recess and lower accent */
.sun-compass{filter:none;--mode-accent:#fc9f51}
html[data-theme="light"] .sc-car{fill:#242b26}
html[data-theme="light"] .sc-t{stroke:#5c655f}
html[data-theme="light"] .sc-mid{stroke:#5c655f66}
/* 3 · compass on every window; the Dynamics heading text gives way to it */
body:not([data-page="none"]) .sun-compass:not([hidden]){display:block}
body[data-page="dynamics"] .dynamics-heading>span:first-child{visibility:hidden}
/* materials-variant:end */
'''
out = patch(out, '/* readable-revision-31:end */', '/* readable-revision-31:end */' + css)
out = out.replace('</title>', ' · Materials variant</title>', 1)

(root / 'dist/variant-materials.html').write_text(out, encoding='utf-8', newline=chr(10))
print('Built dist/variant-materials.html')

"""ARCHIVED: this variant was accepted and applied to dist/dashboard.html; the script no longer runs against the current source.

Build the "smoother enlarge" design variant from the current dashboard.

dist/dashboard.html (revision 34) is never modified. This script applies a list
of source patches plus a CSS block and writes dist/variant-enlarge.html.
dist/compare.html flips between the variant and the accepted revisions.

Variant changes (proposal, not accepted design). The enlarged dial ends up in the
same place at the same size; only how it gets there changes.
  Motion   opening follows one continuous spring curve (about 1% past full size,
           then settled) in place of two eased segments with a 3.5% overshoot
           that stops and reverses. Closing follows a spring with no bounce.
  Shadow   the soft shadow under the enlarged dial fades in as it lifts and out
           as it returns. It is drawn as a separate layer, not as a filter on the
           moving dial, so the dial itself no longer has to be re-filtered on
           every frame while its needle and numbers keep updating.
  Backdrop the slight dimming of the dashboard fades in and out.
  Work     copying the dial into the enlarged view, and keeping it in step with
           the live dial, now only writes values that actually changed.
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

# ---------------------------------------------------------------- spring curve (pure, testable)
spring = r'''// Position 0..1 of a sprung mass t seconds after release, for damping ratio z and natural frequency w.
function detailSpring(t,z,w){
 if(!(t>0))return 0;
 if(z>=1)return 1-(1+w*t)*Math.exp(-w*t);
 const wd=w*Math.sqrt(1-z*z);return 1-Math.exp(-z*w*t)*(Math.cos(wd*t)+z*w/wd*Math.sin(wd*t));
}
// Keyframes that carry the enlarged dial between the small dial (source) and its enlarged place (target)
// along one spring curve. Opening runs source to target; closing runs target to source.
function detailSpringFrames(source,target,seconds,z,w,closing=false,steps=36){
 const dx=source.x-target.x,dy=source.y-target.y,s=source.size/target.size,frames=[];
 for(let i=0;i<=steps;i++){
  const p=i===steps?1:detailSpring(seconds*i/steps,z,w),k=closing?p:1-p;
  frames.push({offset:i/steps,transform:`translate(${(dx*k).toFixed(2)}px,${(dy*k).toFixed(2)}px) scale(${(1+(s-1)*k).toFixed(4)})`});
 }
 return frames;
}
/* detail-motion:end */'''
out = patch(out, '/* detail-motion:end */', spring)

# ---------------------------------------------------------------- opening
out = patch(out,
    " const duration=detailTransition==='balloon'?560:460;\n if(!reduced&&face.animate)detailAnimation=face.animate(detailOpeningFrames(from,target,detailTransition),{duration,easing:'linear',fill:'both'});",
    " const duration=560;\n if(!reduced&&face.animate){face.classList.add('is-opening');dlg.classList.remove('is-closing');detailAnimation=face.animate(detailSpringFrames(from,target,duration/1000,.82,15),{duration,easing:'linear',fill:'both'})}")

# ---------------------------------------------------------------- closing
out = patch(out,
    "  detailAnimation=face.animate([{transform:current},{transform:detailFlight(source,target)}],{duration:320,easing:'cubic-bezier(.4,0,.3,1)',fill:'both'});",
    "  const settled=current==='none'||/^matrix\\(1, 0, 0, 1, 0, 0\\)$/.test(current);face.classList.remove('is-opening');face.classList.add('is-closing');dlg.classList.add('is-closing');\n"
    "  detailAnimation=settled?face.animate(detailSpringFrames(source,target,.34,1,26,true),{duration:340,easing:'linear',fill:'both'}):face.animate([{transform:current},{transform:detailFlight(source,target)}],{duration:320,easing:'cubic-bezier(.4,0,.3,1)',fill:'both'});")
out = patch(out,
    " const dlg=$('gauge-detail');if(dlg.open)dlg.close();const face=$('gauge-detail-face');face.replaceChildren();face.style.cssText='';",
    " const dlg=$('gauge-detail');if(dlg.open)dlg.close();dlg.classList.remove('is-closing');const face=$('gauge-detail-face');face.classList.remove('is-opening','is-closing');face.replaceChildren();face.style.cssText='';")

# ---------------------------------------------------------------- write only what changed
out = patch(out,
    "for(const a of [...el.attributes])if(a.name!=='id'&&a.name!=='data-live-id')el.setAttribute(a.name,detailAttr(a.name,a.value))}",
    "for(const a of [...el.attributes])if(a.name!=='id'&&a.name!=='data-live-id'){const v=detailAttr(a.name,a.value);if(v!==a.value)el.setAttribute(a.name,v)}}")
out = patch(out,
    "for(const a of [...source.attributes])if(a.name!=='id')el.setAttribute(a.name,detailAttr(a.name,a.value));if(!source.children.length)el.textContent=source.textContent}",
    "for(const a of [...source.attributes])if(a.name!=='id'){const v=detailAttr(a.name,a.value);if(el.getAttribute(a.name)!==v)el.setAttribute(a.name,v)}if(!source.children.length&&el.textContent!==source.textContent)el.textContent=source.textContent}")

css = '''
/* smoother-enlarge-variant:start */
/* The shadow is its own layer under the enlarged dial, so it can fade without the dial being re-filtered. */
.gauge-detail:not([data-transition="classic"]) .detail-face{filter:none;border-radius:50%}
.gauge-detail:not([data-transition="classic"]) .detail-face::before{content:"";position:absolute;inset:1.5%;border-radius:50%;box-shadow:0 11px 20px 1px #0008;z-index:-1;pointer-events:none}
.detail-face.is-opening::before{animation:detail-shadow-in .45s ease-out both}
.detail-face.is-closing::before{animation:detail-shadow-out .3s ease-in both}
.gauge-detail[open]::backdrop{animation:detail-dim-in .3s ease-out both}
.gauge-detail.is-closing::backdrop{animation:detail-dim-out .3s ease-in both}
@keyframes detail-shadow-in{from{opacity:0}}
@keyframes detail-shadow-out{to{opacity:0}}
@keyframes detail-dim-in{from{opacity:0}}
@keyframes detail-dim-out{to{opacity:0}}
@media(prefers-reduced-motion:reduce){.detail-face::before,.gauge-detail::backdrop{animation:none!important}}
/* smoother-enlarge-variant:end */
'''
out = patch(out, '/* number-window:end */', '/* number-window:end */' + css)
out = out.replace('</title>', ' · Smoother enlarge variant</title>', 1)

(root / 'dist/variant-enlarge.html').write_text(out, encoding='utf-8', newline=chr(10))
print('Built dist/variant-enlarge.html')

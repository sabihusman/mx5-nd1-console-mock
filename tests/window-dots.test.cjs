const {test}=require('node:test');
const assert=require('node:assert/strict');
const fs=require('node:fs');
const html=fs.readFileSync(new URL('../dist/dashboard.html','file://'+__filename),'utf8');
const light=fs.readFileSync(new URL('../assets/themes/light.css','file://'+__filename),'utf8');
const block=html.split('/* window-dots-cutouts:start */')[1].split('/* window-dots-cutouts:end */')[0];
const rule=(css,selector)=>{const at=css.indexOf(selector+'{');assert.ok(at>=0,`missing rule ${selector}`);return css.slice(at+selector.length+1,css.indexOf('}',at))};

test('an unlit window dot is a recessed hole: dark, with a shadow under its upper lip',()=>{
 const unlit=rule(block,'.window-dots span');
 assert.match(unlit,/width:8px;height:8px/);
 assert.match(unlit,/box-shadow:inset 0 /,'the lip shadow is an inset shadow from the top');
});

test('the dot for the window in view is lit in one flat colour with no shadow across it',()=>{
 const lit=rule(block,'.window-dots span[aria-current="page"]');
 assert.match(lit,/background:#ffe77c;/);
 assert.ok(!lit.includes('gradient'),'no brighter centre');
 assert.ok(!lit.includes('inset'),'no shadow across the light');
});

test('the Light theme has its own hole and lit colours, and the build has inlined them',()=>{
 const unlit=rule(light,'html[data-theme="light"] .window-dots span'),lit=rule(light,'html[data-theme="light"] .window-dots span[aria-current="page"]');
 assert.match(unlit,/inset/);assert.ok(!lit.includes('inset'));
 assert.ok(html.includes('html[data-theme="light"] .window-dots span{'+unlit+'}'));
 assert.ok(html.includes('html[data-theme="light"] .window-dots span[aria-current="page"]{'+lit+'}'));
});

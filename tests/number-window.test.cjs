const {test}=require('node:test');
const assert=require('node:assert/strict');
const fs=require('node:fs');
const html=fs.readFileSync(new URL('../dist/dashboard.html','file://'+__filename),'utf8');

test('speed and RPM numbers each sit in a window sized for their widest reading',()=>{
 assert.ok(html.includes("luceWindow('speed-window',"));
 assert.ok(html.includes("luceWindow('tach-window',"));
 assert.ok(html.includes("fitLuceWindow('speed-window','speed-number',sv,3)"),'speed window is sized for three digits');
 assert.ok(html.includes("fitLuceWindow('tach-window','tach-number',Math.round(r.rpm/10)*10,4)"),'RPM window is sized for four digits');
});

test('the window width is cached per number, not per digit count, so it never changes mid-drive',()=>{
 const body=html.slice(html.indexOf('function fitLuceWindow('),html.indexOf('function pivotNeedle('));
 assert.ok(body.includes('luceWidths[textId]'));
 assert.ok(body.includes('measured/n*digits'));
});

test('the pivot dome and its reflections are drawn outside the turning needle group',()=>{
 const body=html.slice(html.indexOf('function pivotNeedle('),html.indexOf('function needle('));
 const group=body.slice(body.indexOf('<g id="${id}" class="needle">'),body.indexOf('</g>',body.indexOf('<g id="${id}" class="needle">')));
 assert.ok(group.includes('-blade'));
 for(const part of ['pivot-cap','pivot-sheen','pivot-glint'])assert.ok(body.includes(part)&&!group.includes(part),`${part} must not turn with the needle`);
});

test('the pivot reflection follows the shared light and the old open-ring hub is gone',()=>{
 assert.ok(html.includes("root.style.setProperty('--gloss-turn',"));
 assert.match(html,/\.pivot-gloss\{[^}]*rotate\(var\(--gloss-turn/);
 assert.ok(!html.includes('needle-ring'));
});

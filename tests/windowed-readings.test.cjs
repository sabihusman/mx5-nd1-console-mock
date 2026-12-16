const {test}=require('node:test');
const assert=require('node:assert/strict');
const fs=require('node:fs');
const html=fs.readFileSync(new URL('../dist/dashboard.html','file://'+__filename),'utf8');
const dials=[
 ['engine load','load-window','load-number','%'],
 ['coolant temperature','coolant-window','coolant-number','°C'],
 ['fuel reserve','fuel-window','fuel-number','%'],
 ['brake pressure','brake-window','brake-value','bar'],
];

test('load, coolant, fuel and brake each show their reading in a window with the unit after the digits',()=>{
 for(const [name,key,id,unit] of dials)assert.ok(html.includes(`luceReading('${key}','${id}',`)&&new RegExp(`luceReading\\('${key}','${id}','\\d+','${unit}'`).test(html),`${name} has no windowed reading in ${unit}`);
});

test('the old unit words under the numbers are gone',()=>{
 assert.ok(!html.includes("'PERCENT'"));
 assert.ok(!html.includes("text(150,198,'bar',15,C.muted)"));
 assert.ok(!html.includes("text(150,183,'°C',19,C.ink)"));
});

test('each window is sized once for its widest reading, three digits plus the unit',()=>{
 for(const [name,key,id] of dials)assert.ok(html.includes(`fitLuceWindow('${key}','${id}',`)&&html.includes(`,3,9,'${id}-unit');`),`${name} window is not sized for three digits and its unit`);
});

test('a reading that is not a whole number is never used to size a window',()=>{
 const body=html.slice(html.indexOf('function fitLuceWindow('),html.indexOf('function pivotNeedle('));
 assert.ok(body.includes('if(!/^\\d+$/.test(String(value)))return;'));
});

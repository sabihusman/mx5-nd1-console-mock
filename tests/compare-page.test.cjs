const {test}=require('node:test');
const assert=require('node:assert/strict');
const fs=require('node:fs');
const html=fs.readFileSync(new URL('../dist/compare.html','file://'+__filename),'utf8');
const script=html.split('<script>')[1].split('</script>')[0];

test('the compare page script parses',()=>{
 assert.doesNotThrow(()=>new Function(script));
});

test('every design button has a design entry and a file that exists',()=>{
 const buttons=[...html.matchAll(/data-design="([a-z0-9]+)"/g)].map(m=>m[1]);
 assert.ok(buttons.includes('current'));
 for(const key of buttons){
  const entry=script.match(new RegExp(String.raw`\b${key}:\{file:'([^']+)'`));
  assert.ok(entry,`no design entry for ${key}`);
  assert.ok(fs.existsSync(new URL('../dist/'+entry[1],'file://'+__filename)),`${entry[1]} is missing`);
 }
});

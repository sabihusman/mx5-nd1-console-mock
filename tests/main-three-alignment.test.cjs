const {test}=require('node:test');
const assert=require('node:assert/strict');
const fs=require('node:fs');
const html=fs.readFileSync(new URL('../dist/dashboard.html','file://'+__filename),'utf8');
// Earlier rules for the same selectors are overridden by the fixed phone-space block, so read from there.
const fixed=html.slice(html.indexOf('/* Fixed phone-space coordinates'));
// The declarations of one CSS rule, as a property -> value map.
function rule(selector){
 const at=fixed.indexOf(selector+'{');assert.ok(at>=0,`missing rule ${selector}`);
 const body=fixed.slice(at+selector.length+1,fixed.indexOf('}',at));
 return Object.fromEntries(body.split(';').filter(Boolean).map(d=>{const i=d.indexOf(':');return [d.slice(0,i).trim(),d.slice(i+1).trim()]}));
}

test('Engine and Session rows use the shared three-dial layout',()=>{
 assert.match(html,/<div class="gauge-row main-three">\$\{loadGauge\(\)\}\$\{coolant\(\)\}\$\{intake\(\)\}<\/div>/);
 assert.match(html,/<div class="gauge-row main-three">\$\{fuelGauge\(\)\}\$\{trip\(\)\}\$\{battery\(\)\}<\/div>/);
});

test('the three-dial layout repeats the Driving geometry exactly',()=>{
 const drive=rule('.driving-layout,.focus-mode .driving-layout'),three=rule('.main-three');
 for(const key of ['display','width','height','min-width'])assert.equal(three[key],drive[key],key);
 const dc=rule('.driving-layout>.center-instrument'),tc=rule('.main-three>.center-instrument');
 for(const key of ['width','height','left','top'])assert.equal(tc[key],dc[key],'centre '+key);
 const df=rule('.driving-layout>.flank'),tf=rule('.main-three>.flank');
 for(const key of ['width','height','bottom'])assert.equal(tf[key],df[key],'side '+key);
 assert.equal(rule('.main-three>.flank:first-child').left,rule('.driving-layout>[data-gauge="road speed"]').left);
 assert.equal(rule('.main-three>.flank:last-child').right,rule('.driving-layout>[data-gauge="g force"]').right);
});

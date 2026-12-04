const {test}=require('node:test');
const assert=require('node:assert/strict');
const fs=require('node:fs');
const vm=require('node:vm');
const html=fs.readFileSync(new URL('../dist/dashboard.html','file://'+__filename),'utf8');
const code=html.split('/* trip-summary:start */')[1].split('/* trip-summary:end */')[0];
const {tripSummaryValues,gaugeTapAllowed}=vm.runInNewContext(code+';({tripSummaryValues,gaugeTapAllowed})');
const detailCode=html.split('function detailAttr(name,value){')[1].split('\nfunction closeGaugeDetail')[0];
const detailAttr=vm.runInNewContext('function detailAttr(name,value){'+detailCode+';detailAttr;');
test('trip values show mi/mph and explicitly retain US MPG in mph mode',()=>{
 const v=tripSummaryValues(18.4,72,38,31.2,'mph');
 assert.equal(v.distance,'18.4');assert.equal(v.max,'72');assert.equal(v.average,'38');assert.equal(v.mpg,'31.2');assert.equal(v.distanceUnit,'mi');assert.equal(v.speedUnit,'mph');
});
test('metric mode converts all distance and speed fields together while preserving MPG',()=>{
 const v=tripSummaryValues(18.4,72,38,31.2,'km/h');
 assert.equal(v.distance,'29.6');assert.equal(v.max,'116');assert.equal(v.average,'61');assert.equal(v.mpg,'31.2');assert.equal(v.distanceUnit,'km');assert.equal(v.speedUnit,'km/h');
});
test('real zeros remain readings, while the unavailable state never fabricates them',()=>{
 const v=tripSummaryValues(0,0,0,0,'mph');assert.equal(v.distance,'0.0');assert.equal(v.max,'0');assert.equal(v.mpg,'0.0');
 const u=tripSummaryValues(0,0,0,0,'mph',false);for(const k of ['distance','max','average','mpg'])assert.equal(u[k],'—');
});
test('one invalid trip channel does not hide other valid readings',()=>{
 const v=tripSummaryValues(null,72,NaN,-1,'mph');assert.equal(v.distance,'—');assert.equal(v.max,'72');assert.equal(v.average,'—');assert.equal(v.mpg,'—');
});
test('lens drags and cancelled touches do not become detail taps',()=>{
 assert.equal(gaugeTapAllowed(2,3),true);assert.equal(gaugeTapAllowed(11,0),false);assert.equal(gaugeTapAllowed(7,8),false);assert.equal(gaugeTapAllowed(0,0,true),false);assert.equal(gaugeTapAllowed(NaN,0),false);
});
test('detail SVG references are namespaced without corrupting literal colors',()=>{
 assert.equal(detailAttr('fill','url(#needle-metal)'),'url(#detail-needle-metal)');
 assert.equal(detailAttr('href','#needle'),'#detail-needle');
 assert.equal(detailAttr('fill','#fee678'),'#fee678');
});

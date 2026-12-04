const {test}=require('node:test');
const assert=require('node:assert/strict');
const fs=require('node:fs');
const vm=require('node:vm');
const html=fs.readFileSync(new URL('../dist/dashboard.html','file://'+__filename),'utf8');
const code=html.split('/* detail-motion:start */')[1].split('/* detail-motion:end */')[0];
const {detailPreviewMode,detailPlacement,detailFlight,detailOpeningFrames}=vm.runInNewContext(code+';({detailPreviewMode,detailPlacement,detailFlight,detailOpeningFrames})');
test('selected balloon transition is the default and explicit glide stays available',()=>{
 assert.equal(detailPreviewMode('balloon'),'balloon');assert.equal(detailPreviewMode('glide'),'glide');assert.equal(detailPreviewMode(null),'balloon');assert.equal(detailPreviewMode('unknown'),'balloon');
});
test('balloon placement stays near its source while keeping the full dial inside safe margins',()=>{
 for(const source of [{x:264.85,y:96.77,size:72},{x:158,y:210,size:190},{x:716,y:210,size:190}]){
  const p=detailPlacement(source,300,874,402,'balloon');assert.ok(p.left>=69);assert.ok(p.left+p.size<=805);assert.ok(p.top>=32);assert.ok(p.top+p.size<=351);
 }
 const p=detailPlacement({x:264.85,y:96.77,size:72},300,874,402,'balloon');assert.equal(p.x,264.85);
});
test('center glide uses the same centered destination from either side of the dashboard',()=>{
 const a=detailPlacement({x:150,y:200,size:190},300,874,402,'glide'),b=detailPlacement({x:720,y:200,size:190},300,874,402,'glide');
 assert.equal(a.x,437);assert.equal(a.x,b.x);assert.equal(a.y,b.y);assert.equal(a.size,300);
});
test('first animation pose matches the original center and circular diameter',()=>{
 const source={x:250,y:100,size:72},target={x:437,y:190,size:300};
 assert.equal(detailFlight(source,target),'translate(-187px,-90px) scale(0.24)');
 for(const mode of ['balloon','glide'])assert.equal(detailOpeningFrames(source,target,mode)[0].transform,detailFlight(source,target));
});
test('balloon has one gentle settle while glide has no overshoot',()=>{
 const s={x:250,y:100,size:72},t={x:437,y:190,size:300},a=detailOpeningFrames(s,t,'balloon'),b=detailOpeningFrames(s,t,'glide');
 assert.equal(a.length,3);assert.match(a[1].transform,/scale\(1\.035\)/);assert.match(a[2].transform,/scale\(1\)/);assert.equal(b.length,2);assert.match(b[1].transform,/scale\(1\)/);
});

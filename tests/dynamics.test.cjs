const {test}=require('node:test');
const assert=require('node:assert/strict');
const fs=require('node:fs');
const vm=require('node:vm');
const html=fs.readFileSync(new URL('../dist/dashboard.html','file://'+__filename),'utf8');
const source=html.split('/* dynamics-signals:start */')[1].split('/* dynamics-signals:end */')[0];
const {dynamicsSample,dynamicsView}=vm.runInNewContext(source+'\n({dynamicsSample,dynamicsView});');
const sample={brakeBar:0,steering:0,yaw:0,wheels:[0,0,0,0],mapKpa:31,baroKpa:100,lambda:1,o2Volts:.68,oilEstimateC:98,o2History:[.6,.7]};

test('valid zero readings remain readings, while null and nonfinite signals are unknown',()=>{
  const zero=dynamicsView(sample);
  assert.equal(zero.brakeBar,0);assert.equal(zero.steering,0);assert.equal(zero.wheels[0],0);
  const missing=dynamicsView({...sample,brakeBar:null,steering:NaN,mapKpa:Infinity,wheels:[null,NaN,undefined,0]});
  assert.equal(missing.brakeBar,null);assert.equal(missing.steering,null);assert.equal(missing.mapKpa,null);
  assert.deepEqual(Array.from(missing.wheels),[null,null,null,0]);
});
test('unavailable mode clears every new reading and its oxygen trace',()=>{
  const d=dynamicsView(sample,'mph','missing');
  for(const key of ['brakeBar','steering','yaw','mapKpa','baroKpa','lambda','o2Volts','oilEstimateC'])assert.equal(d[key],null,key);
  assert.ok(d.wheels.every(v=>v===null));assert.equal(d.o2History.length,0);
});
test('oil unavailable does not remove independent pressure or mixture readings',()=>{
  const d=dynamicsView(sample,'mph','oil-missing');
  assert.equal(d.oilEstimateC,null);assert.equal(d.lambda,1);assert.equal(d.baroKpa,100);assert.equal(d.brakeBar,0);
});
test('MPH to KM/H converts all four wheel channels without changing pressure, lambda or yaw units',()=>{
  const input={...sample,wheels:[42.1,41.7,42,41.6]};const d=dynamicsView(input,'km/h');
  input.wheels.forEach((v,i)=>assert.ok(Math.abs(d.wheels[i]-v*1.609344)<1e-9));
  assert.equal(d.mapKpa,31);assert.equal(d.lambda,1);assert.equal(d.yaw,0);
});
test('synthetic stopped scenario has zero wheel speed and yaw; sample channels stay finite across the loop',()=>{
  const stopped=dynamicsSample({speed:0,brake:0,thr:0},12);
  assert.ok(stopped.wheels.every(v=>v===0));assert.equal(stopped.yaw,0);
  for(let t=0;t<78;t+=.2){const d=dynamicsSample({speed:40,brake:35,thr:20},t);for(const k of ['brakeBar','steering','yaw','mapKpa','baroKpa','lambda','o2Volts','oilEstimateC'])assert.ok(Number.isFinite(d[k]),k);assert.ok(d.o2History.every(v=>v>=0&&v<=1));}
});

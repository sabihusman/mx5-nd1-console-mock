const {test}=require('node:test');
const assert=require('node:assert/strict');
const fs=require('node:fs');
const vm=require('node:vm');
const html=fs.readFileSync(new URL('../dist/dashboard.html','file://'+__filename),'utf8');
const section=name=>html.split(`/* ${name}:start */`)[1].split(`/* ${name}:end */`)[0];
const {shiftCueBand:band,shiftLightStates:lights}=vm.runInNewContext(section('shift-ring')+section('shift-lights')+';({shiftCueBand,shiftLightStates})');
const modes=['eco','city','perf'];
const row=(rpm,mode,o={})=>Array.from(lights(rpm,band(mode),o.eligible??true,o.cue??false,o.late??false,o.count??9)).join(',');
const all=(state,n=9)=>Array(n).fill(state).join(',');

test('every lamp is dark when a shift cue does not apply or the reading is unusable',()=>{
 for(const mode of modes){const [lo]=band(mode);
  assert.equal(row(lo-50,mode,{eligible:false}),all('off'));
  assert.equal(row(lo+100,mode,{eligible:false,cue:true}),all('off'));
  assert.equal(row(NaN,mode),all('off'));
 }
 assert.equal(Array.from(lights(3000,null,true,false,false)).join(','),all('off'));
});

test('all lamps are green in the window, red when late and amber just past the window',()=>{
 for(const mode of modes){const [lo,hi]=band(mode);
  assert.equal(row((lo+hi)/2,mode,{cue:true}),all('green'));
  assert.equal(row(hi+400,mode,{late:true}),all('red'));
  assert.equal(row(hi+100,mode),all('amber'));
 }
});

test('lamps fill in amber from both ends towards the middle over the last fifth below the window',()=>{
 for(const mode of modes){const [lo]=band(mode),start=lo*.8,step=(lo-start)/4;
  assert.equal(row(start-1,mode),all('off'));
  assert.equal(row(start+step*.5,mode),'amber,off,off,off,off,off,off,off,amber');
  assert.equal(row(start+step*1.5,mode),'amber,amber,off,off,off,off,off,amber,amber');
  assert.equal(row(start+step*2.5,mode),'amber,amber,amber,off,off,off,amber,amber,amber');
  assert.equal(row(lo-1,mode),'amber,amber,amber,amber,off,amber,amber,amber,amber');
 }
});

test('the pattern is always symmetric and never lights more as revs fall',()=>{
 for(const mode of modes){const [lo]=band(mode);let last=0;
  for(let rpm=lo*.7;rpm<lo;rpm+=10){const s=Array.from(lights(rpm,band(mode),true,false,false)),lit=s.filter(x=>x==='amber').length;
   assert.deepEqual(s,[...s].reverse());assert.ok(lit>=last);assert.ok(lit<=8);last=lit}
 }
});

test('the dashboard draws nine lamps and no longer draws the ring bars',()=>{
 assert.match(html,/const LIGHT_OPTS=\{count:9,k:1\.25,gap:12\};/);
 assert.ok(!html.includes('shift-ring-seg-'));
});

test('the lights are part of the Driving dash, not part of the tachometer',()=>{
 assert.match(html,/function drivingLayout\(\)\{return `<div class="gauge-row driving-layout">\$\{shiftLightRow\(\)\}/);
 const tach=html.slice(html.indexOf('function tach(){'),html.indexOf('function speed(){'));
 assert.ok(!tach.includes('shiftLightRow')&&!tach.includes('shiftRing'),'the tachometer must not draw the lights');
 assert.match(html,/\.dash-shift-lights\{[^}]*pointer-events:none/);
});

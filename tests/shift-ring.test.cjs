const {test}=require('node:test');
const assert=require('node:assert/strict');
const fs=require('node:fs');
const vm=require('node:vm');
const html=fs.readFileSync(new URL('../dist/dashboard.html','file://'+__filename),'utf8');
const code=html.split('/* shift-ring:start */')[1].split('/* shift-ring:end */')[0];
const {shiftCueBand:band,shiftRingState:state,shiftSampleRpm:sample}=vm.runInNewContext(code+';({shiftCueBand,shiftRingState,shiftSampleRpm})');
const eligible={gear:3,clutch:false,pending:false,neutral:false,speed:40,throttle:35,brake:0};
test('each mode has an exact 500 RPM window derived from ND1 gearing and Mazda shift speeds',()=>{
 for(const [mode,expected] of [['eco',[2000,2500]],['city',[2450,2950]],['perf',[6300,6800]]]){const b=Array.from(band(mode));assert.deepEqual(b,expected);assert.equal(b[1]-b[0],500)}assert.equal(band('unknown'),null);
});
test('green is confined to the full 500 RPM window including its endpoints',()=>{
 for(const mode of ['eco','city','perf']){const [lo,hi]=band(mode);for(const rpm of [lo,(lo+hi)/2,hi])assert.equal(state(rpm,mode,eligible).color,'green');assert.equal(state(lo-1,mode,eligible).color,'yellow');assert.equal(state(hi+1,mode,eligible).color,'yellow')}
});
test('red begins only after the 250 RPM grace above the green window',()=>{
 for(const mode of ['eco','city','perf']){const [,hi]=band(mode);for(const rpm of [hi+1,hi+249,hi+250])assert.equal(state(rpm,mode,eligible).color,'yellow');const s=state(hi+251,mode,eligible);assert.equal(s.color,'red');assert.equal(s.status,'late')}
});
test('RPM fill uses the entire 8000 RPM scale rather than saturating at a shift threshold',()=>{
 assert.equal(state(4000,'eco',eligible).progress,9);assert.equal(state(6000,'eco',eligible).progress,13.5);assert.equal(state(8000,'city',eligible).progress,18);assert.equal(state(0,'city',eligible).progress,0);
 for(let rpm=0;rpm<=8000;rpm+=25){const a=state(rpm,'eco',eligible),b=state(rpm,'city',eligible),c=state(rpm,'perf',eligible);assert.equal(a.progress,b.progress);assert.equal(b.progress,c.progress);assert.ok(a.progress>=0&&a.progress<=18)}
});
test('fractional growth continues within each bar without integer jumps',()=>{
 const a=state(4500,'city',eligible),b=state(4550,'city',eligible);assert.ok(b.progress>a.progress);assert.equal(a.count,b.count);assert.equal(a.progress,10.125);assert.ok(Math.abs(b.progress-10.2375)<1e-10);
});
test('clutch, unknown gear, neutral and sixth suppress both green and red while retaining RPM context',()=>{
 for(const patch of [{clutch:true},{pending:true},{neutral:true},{gear:0},{gear:6},{gear:null}])for(const rpm of [3000,4500]){const s=state(rpm,'city',{...eligible,...patch});assert.equal(s.color,'yellow');assert.equal(s.cue,false);assert.equal(s.late,false);assert.ok(s.progress>0)}
});
test('stopped, braking and coasting do not create shift or late alerts',()=>{
 for(const patch of [{speed:0},{speed:null},{throttle:0},{throttle:NaN},{brake:20},{brake:null}]){const s=state(4500,'city',{...eligible,...patch});assert.equal(s.cue,false);assert.equal(s.late,false)}
});
test('invalid RPM or unknown preference clears the bar fill and both alerts',()=>{
 for(const rpm of [null,undefined,'3000',NaN,Infinity,-1,10000]){const s=state(rpm,'city',eligible);assert.equal(s.progress,0);assert.equal(s.count,0);assert.equal(s.color,'unavailable');assert.equal(s.cue,false);assert.equal(s.late,false)}assert.equal(state(4000,'unknown',eligible).status,'unavailable');
});
test('animated review sweep changes with elapsed time and repeats without freezing playback',()=>{
 assert.equal(sample('city','rising',0),800);assert.equal(sample('city','rising',3),2400);assert.equal(sample('city','rising',6),4000);assert.equal(sample('city','rising',9),5600);assert.equal(sample('city','rising',12),800);
});
test('review fixtures put each selected mode in its own green and red ranges',()=>{
 for(const mode of ['eco','city','perf']){assert.equal(state(sample(mode,'shift'),mode,eligible).color,'green');assert.equal(state(sample(mode,'past'),mode,eligible).color,'red')}
});

const {test}=require('node:test');
const assert=require('node:assert/strict');
const fs=require('node:fs');
const vm=require('node:vm');
const html=fs.readFileSync(new URL('../dist/dashboard.html','file://'+__filename),'utf8');
const section=name=>html.split(`/* ${name}:start */`)[1].split(`/* ${name}:end */`)[0];
const {DEMO_RUNS:runs,DEMO_GEAR_TOP:gearTop,demoSpeedAt:speedAt,demoShiftPoints:points,demoGearPlan:plan,demoGearAt:gearAt,shiftCueBand:band,modeKnobTurn:turn}=
 vm.runInNewContext(section('shift-ring')+section('demo-runs')+section('mode-knob-motion')+';({DEMO_RUNS,DEMO_GEAR_TOP,demoSpeedAt,demoShiftPoints,demoGearPlan,demoGearAt,shiftCueBand,modeKnobTurn})');
const modes=['eco','city','perf'],STEP=.05;
const rpm=(speed,gear)=>speed/gearTop[gear]*6800;
// Every gear change in a run: the time, the gears, and the revs just before and just after.
function shifts(mode){
 const p=plan(runs[mode],band(mode)),out=[];
 for(let i=1;i<p.length;i++)if(p[i]!==p[i-1]&&p[i]&&p[i-1]){const speed=speedAt(runs[mode],i*STEP);out.push({i,time:i*STEP,from:p[i-1],to:p[i],before:rpm(speed,p[i-1]),after:rpm(speed,p[i])})}
 return {p,out};
}

test('there is one 78-second run per mode, starting and ending at rest',()=>{
 assert.deepEqual(Object.keys(runs),modes);
 for(const mode of modes){const run=runs[mode];
  assert.deepEqual(Array.from(run[0]),[0,0]);assert.deepEqual(Array.from(run.at(-1)),[78,0]);
  for(let i=1;i<run.length;i++)assert.ok(run[i][0]>run[i-1][0],`${mode} times must increase`);
  assert.equal(speedAt(run,0),0);assert.equal(speedAt(run,78),0);assert.equal(speedAt(run,90),0);
  for(let t=0;t<=78;t+=.25)assert.ok(speedAt(run,t)>=0&&speedAt(run,t)<=gearTop[6]);
 }
});

test('each run upshifts inside its own shift window and lands below it',()=>{
 for(const mode of modes){const [lo,hi]=band(mode),ups=shifts(mode).out.filter(s=>s.to>s.from);
  assert.ok(ups.length>=4,`${mode} should show several upshifts`);
  for(const s of ups){
   assert.equal(s.to,s.from+1);
   assert.ok(s.before>=lo&&s.before<=hi,`${mode} ${s.from}->${s.to} at ${Math.round(s.before)} rpm is outside ${lo}-${hi}`);
   if(s.to<6)assert.ok(s.after<lo,`${mode} ${s.from}->${s.to} lands at ${Math.round(s.after)} rpm, inside the window`);
  }
 }
});

test('the revs sit in the window for at least half a second before every upshift',()=>{
 for(const mode of modes){const [lo]=band(mode),{p,out}=shifts(mode);
  for(const s of out.filter(s=>s.to>s.from)){let n=0;for(let i=s.i-1;i>0&&p[i]===s.from&&rpm(speedAt(runs[mode],i*STEP),s.from)>=lo;i--)n++;
   assert.ok(n*STEP>=.5,`${mode} ${s.from}->${s.to} is in the window for only ${(n*STEP).toFixed(2)} s`)}
 }
});

test('downshifts never land in the window or past the 6,800 rpm limit',()=>{
 for(const mode of modes){const [lo]=band(mode),downs=shifts(mode).out.filter(s=>s.to<s.from);
  assert.ok(downs.length>=3);
  for(const s of downs){assert.equal(s.to,s.from-1);assert.ok(s.after<lo,`${mode} ${s.from}->${s.to} lands at ${Math.round(s.after)} rpm`);assert.ok(s.after<6800)}
 }
});

test('the runs differ the way the modes do',()=>{
 const top=mode=>Math.max(...runs[mode].map(p=>p[1])),highest=mode=>Math.max(...plan(runs[mode],band(mode)));
 assert.ok(top('perf')>top('city')&&top('perf')>top('eco'));
 assert.equal(highest('eco'),6);assert.equal(highest('city'),5);assert.equal(highest('perf'),4);
 assert.ok(points(band('perf')).up>points(band('city')).up&&points(band('city')).up>points(band('eco')).up);
});

test('the car is out of gear only while stopped, and a lookup outside the run is clamped',()=>{
 for(const mode of modes){const p=plan(runs[mode],band(mode));
  p.forEach((gear,i)=>assert.equal(gear===0,speedAt(runs[mode],i*STEP)<1));
  assert.equal(gearAt(p,-5),p[0]);assert.equal(gearAt(p,500),p.at(-1));assert.equal(gearAt(p,20),p[400]);
 }
});

test('the mode dial turn loads up, snaps past the stop, overshoots and settles on it',()=>{
 const one=turn(0,55);
 assert.equal(one.lands.length,1);assert.equal(one.frames[0].angle,0);assert.equal(one.frames.at(-1).angle,55);
 assert.equal(one.frames[0].offset,0);assert.equal(one.frames.at(-1).offset,1);
 for(let i=1;i<one.frames.length;i++)assert.ok(one.frames[i].offset>one.frames[i-1].offset);
 assert.ok(one.frames[1].angle>0&&one.frames[1].angle<15,'a short creep before the snap');
 assert.ok(Math.max(...one.frames.map(f=>f.angle))>55,'overshoots the stop');
 assert.ok(one.frames.some(f=>f.angle<55&&f.offset>one.lands[0]/one.total),'rocks back past the stop');
 assert.ok(one.total>=300&&one.total<=500);
 const back=turn(55,0);assert.equal(back.frames.at(-1).angle,0);assert.ok(Math.min(...back.frames.map(f=>f.angle))<0);
});

test('a turn of two stops clicks through the middle stop',()=>{
 const two=turn(55,-55);
 assert.equal(two.lands.length,2);assert.equal(two.frames.at(-1).angle,-55);
 assert.ok(two.frames.some(f=>f.angle===0),'rests on the middle stop');
 assert.ok(two.total>turn(0,55).total&&two.total<=700);
});

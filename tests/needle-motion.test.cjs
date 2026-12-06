const {test}=require('node:test');
const assert=require('node:assert/strict');
const fs=require('node:fs');
const vm=require('node:vm');
const html=fs.readFileSync(new URL('../dist/dashboard.html','file://'+__filename),'utf8');
const code=html.split('/* needle-motion:start */')[1].split('/* needle-motion:end */')[0];
const {NEEDLE_FEEL:feel,needleStep:step}=vm.runInNewContext(code+';({NEEDLE_FEEL,needleStep})');
const ids=['tach-hand','speed-hand','load-hand'];
// Follow a jump from 0 to 100 at the given frame rate and report how the needle got there.
function jump(id,fps=60,seconds=2){
 let s={angle:0,velocity:0},peak=0,reach=null,settled=0;
 for(let i=1;i<=seconds*fps;i++){s=step(s,100,1/fps,feel[id]);peak=Math.max(peak,s.angle);if(reach===null&&s.angle>=90)reach=i/fps;if(Math.abs(s.angle-100)>1)settled=(i+1)/fps}
 return {end:s,peak,reach,settled};
}

test('road speed, engine speed and engine load each have a feel and a rest position',()=>{
 assert.deepEqual(Object.keys(feel),ids);
 for(const id of ids){assert.ok(feel[id].rate>0);assert.ok(feel[id].damping>0&&feel[id].damping<1);assert.ok(Number.isFinite(feel[id].rest))}
});

test('every needle sweeps quickly to a new reading and comes to rest exactly on it',()=>{
 for(const id of ids){const r=jump(id);
  assert.ok(r.reach<=.3,`${id} takes ${r.reach}s to reach 90%`);assert.ok(r.settled<=.45,`${id} settles after ${r.settled}s`);
  assert.equal(r.end.angle,100);assert.equal(r.end.velocity,0);
 }
});

test('needles run a little past the reading, never wildly',()=>{
 for(const id of ids){const over=jump(id).peak-100;assert.ok(over>0&&over<6,`${id} overshoots by ${over.toFixed(2)}`)}
});

test('the tachometer is the quickest needle and the speedometer the heaviest',()=>{
 const tach=jump('tach-hand'),load=jump('load-hand'),speed=jump('speed-hand');
 assert.ok(tach.reach<load.reach&&load.reach<speed.reach);
 assert.ok(tach.peak>speed.peak);
});

test('the motion is the same at 30, 60 and 120 frames a second, and stable on a slow frame',()=>{
 for(const id of ids){const a=jump(id,30),b=jump(id,60),c=jump(id,120);
  assert.ok(Math.abs(a.peak-b.peak)<.6&&Math.abs(b.peak-c.peak)<.6,`${id} peak differs with frame rate`);
  let s={angle:0,velocity:0};for(let i=0;i<40;i++){s=step(s,100,.06,feel[id]);assert.ok(Math.abs(s.angle)<120)}
  assert.equal(s.angle,100);
 }
});

test('a needle on its reading stays put, and bad input leaves it where it was',()=>{
 const still={angle:42,velocity:0};
 assert.deepEqual({...step(still,42,1/60,feel['tach-hand'])},still);
 for(const [target,dt] of [[NaN,1/60],[50,0],[50,-1],[50,NaN],[Infinity,1/60]])assert.equal(step(still,target,dt,feel['tach-hand']),still);
});

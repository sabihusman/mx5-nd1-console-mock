const {test}=require('node:test');
const assert=require('node:assert/strict');
const fs=require('node:fs');
const vm=require('node:vm');
const html=fs.readFileSync(new URL('../dist/dashboard.html','file://'+__filename),'utf8');
const code=html.split('/* detail-motion:start */')[1].split('/* detail-motion:end */')[0];
const {detailSpring:spring,detailSpringFrames:frames,detailFlight:flight}=vm.runInNewContext(code+';({detailSpring,detailSpringFrames,detailFlight})');
// The values the dashboard uses: opening is slightly under-damped, closing is critically damped.
const OPEN={seconds:.56,z:.82,w:15},CLOSE={seconds:.34,z:1,w:26};
const source={x:250,y:100,size:72},target={x:437,y:190,size:300};
// Pull the three numbers out of a "translate(x,y) scale(s)" keyframe.
const parts=t=>t.match(/-?\d+(\.\d+)?/g).map(Number);

test('the spring starts at rest on 0 and ends on 1',()=>{
 for(const c of [OPEN,CLOSE]){assert.equal(spring(0,c.z,c.w),0);assert.equal(spring(-1,c.z,c.w),0);assert.ok(Math.abs(spring(c.seconds,c.z,c.w)-1)<.002)}
});

test('opening runs a little past full size and comes back; closing never overshoots',()=>{
 let peak=0;for(let t=0;t<=OPEN.seconds;t+=.001)peak=Math.max(peak,spring(t,OPEN.z,OPEN.w));
 assert.ok(peak>1.005&&peak<1.02,`opening peaks at ${peak}`);
 let last=0;for(let t=0;t<=CLOSE.seconds;t+=.001){const p=spring(t,CLOSE.z,CLOSE.w);assert.ok(p>=last&&p<=1);last=p}
});

test('the motion is one continuous curve with no sudden jump between keyframes',()=>{
 const f=Array.from(frames(source,target,OPEN.seconds,OPEN.z,OPEN.w));
 assert.equal(f.length,37);assert.equal(f[0].offset,0);assert.equal(f.at(-1).offset,1);
 let biggest=0;for(let i=1;i<f.length;i++){assert.ok(f[i].offset>f[i-1].offset);biggest=Math.max(biggest,Math.abs(parts(f[i].transform)[2]-parts(f[i-1].transform)[2]))}
 assert.ok(biggest<.16,`largest scale step is ${biggest}`);
 const end=parts(f.at(-1).transform),before=parts(f.at(-2).transform);
 assert.ok(Math.abs(end[2]-before[2])<.005,'no snap on the last frame');
});

test('opening starts exactly on the small dial and ends exactly in place',()=>{
 const f=Array.from(frames(source,target,OPEN.seconds,OPEN.z,OPEN.w));
 assert.deepEqual(parts(f[0].transform),parts(flight(source,target)));
 assert.deepEqual(parts(f.at(-1).transform),[0,0,1]);
});

test('closing is the same journey in reverse',()=>{
 const f=Array.from(frames(source,target,CLOSE.seconds,CLOSE.z,CLOSE.w,true));
 assert.deepEqual(parts(f[0].transform),[0,0,1]);
 assert.deepEqual(parts(f.at(-1).transform),parts(flight(source,target)));
});

test('the dashboard uses the spring, a separate shadow layer, and writes only what changed',()=>{
 assert.ok(html.includes('detailSpringFrames(from,target,duration/1000,.82,15)'));
 assert.ok(html.includes('detailSpringFrames(source,target,.34,1,26,true)'));
 assert.match(html,/\.detail-face\{filter:none;border-radius:50%\}/);
 assert.match(html,/\.detail-face::before\{[^}]*box-shadow/);
 assert.ok(html.includes('if(v!==a.value)el.setAttribute(a.name,v)'));
 assert.ok(html.includes('if(el.getAttribute(a.name)!==v)el.setAttribute(a.name,v)'));
});

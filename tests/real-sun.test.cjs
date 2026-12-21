const {test}=require('node:test');
const assert=require('node:assert/strict');
const fs=require('node:fs');
const vm=require('node:vm');
const html=fs.readFileSync(new URL('../dist/dashboard.html','file://'+__filename),'utf8');
const cut=n=>html.split('/* '+n+':start */')[1].split('/* '+n+':end */')[0];
const sunOnScreen=vm.runInNewContext(cut('real-sun')+'\nsunOnScreen;');
const sunPosition=vm.runInNewContext(html.match(/function sunPosition[\s\S]*?\n}/)[0]+'\nsunPosition;');
const near=(a,b,e=1e-6)=>assert.ok(Math.abs(a-b)<=e,`${a} is not ${b}`);
// Upright phone, viewer looking north: right is east, glass faces south.
const north={right:[1,0,0],up:[0,0,1],out:[0,-1,0]};

test('the sun behind the viewer shines straight onto the glass',()=>{
  const s=sunOnScreen(180,0,north);near(s.facing,1);near(s.right,0);near(s.up,0);near(s.heading,0);
});
test('the sun ahead of the viewer is behind the phone',()=>near(sunOnScreen(0,20,north).facing,0));
test('east and west land on the right and left of a north-facing screen',()=>{
  near(sunOnScreen(90,0,north).right,1);near(sunOnScreen(270,0,north).right,-1);
});
test('turning the phone moves a fixed sun across the glass',()=>{
  const east={right:[0,-1,0],up:[0,0,1],out:[-1,0,0]};
  const s=sunOnScreen(180,0,east);near(s.heading,90);near(s.right,1);
});
test('heading holds as the phone goes from upright to flat',()=>{
  for(const lean of [0,20,45,70,90]){const a=lean*Math.PI/180;
    near(sunOnScreen(180,30,{right:[1,0,0],up:[0,Math.sin(a),Math.cos(a)],out:[0,-Math.cos(a),Math.sin(a)]}).heading%360,0)}
});
test('solar position matches known events',()=>{
  // Local solar noon at 40N on the December solstice: due south, 90 - 40 - 23.44 degrees high.
  let best={el:-90};for(let m=0;m<1440;m++){const p=sunPosition(new Date(Date.UTC(2026,11,21,0,m)),40,-95);if(p.el>best.el)best=p}
  near(best.el,26.56,.1);near(best.az,180,.5);
  // March equinox: the sun is overhead at the equator and rises due east.
  let rise;for(let m=300;m<420;m++){const p=sunPosition(new Date(Date.UTC(2026,2,20,0,m)),0,0);if(p.el>0){rise=p;break}}
  near(rise.az,90,.6);
});
test('the website keeps its simulated route when no phone data is supplied',()=>{
  assert.match(html,/SUN\.heading=seen\?seen\.heading:routeHeading\(t\)/);
  assert.match(html,/live:!!window\.mx5Sun/);
});

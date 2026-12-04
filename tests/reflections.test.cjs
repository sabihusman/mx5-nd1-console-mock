const {test}=require('node:test');
const assert=require('node:assert/strict');
const fs=require('node:fs');
const vm=require('node:vm');
const html=fs.readFileSync(new URL('../dist/dashboard.html','file://'+__filename),'utf8');
const source=html.split('/* reflection-motion:start */')[1].split('/* reflection-motion:end */')[0];
const Motion=vm.runInNewContext(source+'\nReflectionMotion;');

function advance(m,seconds,hz=60){for(let i=0;i<Math.round(seconds*hz);i++)m.step(1/hz);return m.state}

test('sensor tremor is attenuated while the phone holds still',()=>{
  const m=new Motion();let raw=[],filtered=[];
  for(let i=0;i<600;i++){
    const t=i/60,jitter=.6*Math.sin(t*2*Math.PI*11);
    m.setTarget(-34+jitter,.25+jitter/60,-.25,t);m.step(1/60);
    if(i>120){raw.push(jitter);filtered.push(m.state.angle+34)}
  }
  const rms=a=>Math.sqrt(a.reduce((s,x)=>s+x*x,0)/a.length);
  assert.ok(rms(filtered)<rms(raw)*.15,`jitter remaining: ${rms(filtered)/rms(raw)}`);
});

test('a slow turn glides continuously with less than 1.5 degrees of lag',()=>{
  const m=new Motion();let previous=m.state.angle;
  for(let i=0;i<600;i++){
    const t=i/60,target=-34+t*5;
    m.setTarget(target,.25,-.25,t);m.step(1/60);
    assert.ok(m.state.angle>=previous-1e-9,'motion reversed during a steady turn');
    assert.ok(target-m.state.angle<1.5,'slow-turn lag exceeded the readable range');
    previous=m.state.angle;
  }
});

test('an abrupt turn catches up within 200 ms without overshooting',()=>{
  const m=new Motion();m.setTarget(25,.6,-.15,0);
  let previous=-34;
  for(let i=0;i<12;i++){
    m.step(1/60);
    assert.ok(m.state.angle>=previous&&m.state.angle<=25);
    previous=m.state.angle;
  }
  assert.ok(25-m.state.angle<2,'large-turn recovery took too long');
});

test('extreme angles remain bounded and fade before moving off the lens',()=>{
  const m=new Motion();m.setTarget(190,3,-3,0);advance(m,1);
  assert.ok(m.state.angle<=36&&m.state.angle>=-104);
  assert.ok(m.state.x<=.9&&m.state.y>=-.75);
  assert.ok(m.state.fade<.001);
  m.setTarget(-34,.25,-.25,2);advance(m,1);
  assert.ok(m.state.fade>.998,'reflection did not recover after returning to view');
});

test('the visibility envelope fades gradually rather than switching off',()=>{
  const m=new Motion(),levels=[];
  for(const x of [.7,.9,1.05,1.2,1.4]){
    m.setTarget(-34,x,0,x);advance(m,2);levels.push(m.state.fade);
  }
  assert.ok(levels[0]>.99&&levels[4]<.001);
  for(let i=1;i<levels.length;i++)assert.ok(levels[i]<levels[i-1]);
});

test('motion response is consistent at 30, 60 and 120 Hz',()=>{
  const states=[30,60,120].map(hz=>{
    const m=new Motion();m.setTarget(-20,.4,-.2,0);advance(m,.5,hz);return m.state.angle;
  });
  assert.ok(Math.max(...states)-Math.min(...states)<.25);
});

test('night lighting fades smoothly and invalid sensor readings are ignored',()=>{
  const m=new Motion();m.setPower(0);m.step(1/60);
  assert.ok(m.state.power>0&&m.state.power<.45);
  advance(m,1);assert.ok(m.state.power<.0002);
  const previous={...m.target};m.setTarget(NaN,0,0,1);
  assert.deepEqual({...m.target},previous);
});

test('orientation wrap uses the short route across the angle boundary',()=>{
  assert.equal(Motion.delta(-179,179),2);
  assert.equal(Motion.delta(179,-179),-2);
});

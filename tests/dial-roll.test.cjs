const {test}=require('node:test');
const assert=require('node:assert/strict');
const fs=require('node:fs');
const vm=require('node:vm');
const html=fs.readFileSync(new URL('../dist/dashboard.html','file://'+__filename),'utf8');
const code=html.split('/* dial-roll:start */')[1].split('/* dial-roll:end */')[0];
const {dialRollAngle:angle,dialRollSettle:settle,dialRollEase:ease}=vm.runInNewContext(code+';({dialRollAngle,dialRollSettle,dialRollEase})');

test('dragging one dial width is a full switch, and the turn never goes further',()=>{
 assert.equal(angle(0,200,'y'),0);assert.equal(angle(-100,200,'y'),-45);assert.equal(angle(-200,200,'y'),-90);
 assert.equal(angle(-900,200,'y'),-90);assert.equal(angle(900,200,'y'),90);
 assert.equal(angle(-100,200,'x'),45,'a vertical drag turns the other way round');
});

test('a released dial settles on the nearest face',()=>{
 assert.equal(settle(-44,0,'y'),0);assert.equal(settle(-45,0,'y'),-90);assert.equal(settle(60,0,'y'),90);assert.equal(settle(0,0,'y'),0);
});

test('a quick flick in the direction of travel carries to the next face; one against it does not',()=>{
 assert.equal(settle(-10,-.5,'y'),-90);assert.equal(settle(10,.5,'y'),90);
 assert.equal(settle(-10,.5,'y'),0);assert.equal(settle(-10,-.2,'y'),0);
});

test('the easing helper runs from 0 to 1 and matches a known CSS curve',()=>{
 assert.equal(ease(0,.65,0,.25,1),0);assert.equal(ease(1,.65,0,.25,1),1);
 let last=0;for(let x=0;x<=1;x+=.05){const y=ease(x,.65,0,.25,1);assert.ok(y>=last-1e-9);last=y}
 assert.ok(Math.abs(ease(.5,0,0,1,1)-.5)<1e-4,'a straight line stays straight');
});

test('the dashboard turns dials as a drum dragged left or right, and never while reduced motion is on',()=>{
 assert.ok(html.includes("ROLL_QUERY.get('roll')==='x'?'x':'y'"),'sideways is the default drag');
 assert.ok(html.includes("ROLL_QUERY.get('fx'):'drum'"),'drum is the default transition');
 assert.ok(html.includes('if(reduced){rollPaint(r,to);rollEnd(r,to!==0);return}'));
 assert.ok(html.includes("moveSurface.addEventListener('pointercancel',()=>{rollAbort();clearGaugeMove()},true);"),'a cancelled drag puts the old dial back');
});

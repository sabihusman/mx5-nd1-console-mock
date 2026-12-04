const {test}=require('node:test');
const assert=require('node:assert/strict');
const fs=require('node:fs');
const vm=require('node:vm');
const source=fs.readFileSync(new URL('../dist/dashboard.html','file://'+__filename),'utf8');
const code=source.split('/* dashboard-swipe:start */')[1].split('/* dashboard-swipe:end */')[0];
const {dashboardSwipeDirection:direction,dashboardSwipeAllowed:allowed}=vm.runInNewContext(code+';({dashboardSwipeDirection,dashboardSwipeAllowed})');
test('deliberate swipes advance one page in either direction',()=>{
 assert.equal(direction(-60,8,400),1);assert.equal(direction(60,-8,400),-1);assert.equal(direction(-400,4,900),1);
});
test('fast short flicks work but tremor and slow short drags do not',()=>{
 assert.equal(direction(-28,3,90),1);assert.equal(direction(28,0,90),-1);assert.equal(direction(-28,3,350),0);assert.equal(direction(-9,0,10),0);
});
test('vertical movement and ambiguous diagonal movement never change pages',()=>{
 assert.equal(direction(-60,90,120),0);assert.equal(direction(50,45,120),0);assert.equal(direction(0,100,100),0);
});
test('cancelled or invalid samples never navigate',()=>{
 assert.equal(direction(-80,0,100,true),0);for(const n of [NaN,Infinity])assert.equal(direction(n,0,100),0);assert.equal(direction(-80,0,-1),0);
});
test('dial swipes own the gesture while bare-console swipes navigate windows',()=>{
 assert.equal(allowed('touch',true,false,true,false),false);assert.equal(allowed('mouse',true,false,true,false),false);assert.equal(allowed('mouse',false,false,true,false),true);
});
test('rotary controls, drawer/dialog state and additional fingers keep gesture ownership',()=>{
 assert.equal(allowed('touch',false,true,true,false),false);assert.equal(allowed('touch',true,false,true,true),false);assert.equal(allowed('touch',true,false,false,false),false);
});

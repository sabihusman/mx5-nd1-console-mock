const {test}=require('node:test');
const assert=require('node:assert/strict');
const fs=require('node:fs');
const vm=require('node:vm');
const source=fs.readFileSync(new URL('../dist/dashboard.html','file://'+__filename),'utf8');
function fixture({control=false,blocked=false,captureFromChild=true,onGauge=false,page='drive'}={}){
 const events={};let captured=false,now=0;const pages=[];
 const gauge={closest:s=>s==='.instrument'?(onGauge?gauge:null):control?{}:null};
 const surface={addEventListener:(type,fn)=>{events[type]=fn},hasPointerCapture:()=>captured,
  setPointerCapture(id){captured=true;if(captureFromChild)events.lostpointercapture({pointerId:id,target:gauge})},
  releasePointerCapture(){captured=false}};
 const ctx={page,document:{querySelector:()=>surface},performance:{now:()=>now},$:(id)=>id==='gauge-detail'?{open:blocked}:{hidden:true},shiftPage:n=>pages.push(n),gaugeGesture:{cancelled:false}};
 const helpers=source.split('/* dashboard-swipe:start */')[1].split('/* dashboard-swipe:end */')[0];
 const wiring=source.split('let dashboardGesture=null,suppressSwipeClickUntil=0;')[1].split('function stopPhoneMotion()')[0];
 vm.createContext(ctx);vm.runInContext(helpers+';let dashboardGesture=null,suppressSwipeClickUntil=0;'+wiring,ctx);
 function send(type,x=200,y=100,extra={}){now+=60;events[type]({pointerId:7,isPrimary:true,pointerType:'touch',button:0,target:gauge,clientX:x,clientY:y,cancelable:true,preventDefault(){},stopImmediatePropagation(){},...extra})}
 return {ctx,send,pages,surface,gauge,events,clearCapture(){captured=false}};
}
test('touch capture transfer from a console child preserves a horizontal page swipe',()=>{
 const f=fixture();f.send('pointerdown');f.send('pointermove',180);f.send('pointerup',100);assert.deepEqual(f.pages,[1]);
});
test('right swipe transfers implicit capture and moves exactly one window',()=>{
 const f=fixture();f.send('pointerdown');f.send('pointermove',220);f.send('pointermove',260);f.send('pointerup',300);f.send('pointerup',300);assert.deepEqual(f.pages,[-1]);
});
test('actual loss of dashboard capture cancels the gesture',()=>{
 const f=fixture();f.send('pointerdown');f.send('pointermove',180);f.clearCapture();f.events.lostpointercapture({pointerId:7,target:f.surface});f.send('pointerup',100);assert.deepEqual(f.pages,[]);
});
test('vertical scroll and pointer cancellation never change windows',()=>{
 for(const how of ['vertical','cancel']){const f=fixture();f.send('pointerdown');if(how==='vertical')f.send('pointermove',198,140);else{f.send('pointermove',180);f.send('pointercancel')}f.send('pointerup',100);assert.deepEqual(f.pages,[])}
});
test('a completed finger swipe consumes its click and the next deliberate tap is accepted',()=>{
 const f=fixture();f.send('pointerdown');f.send('pointermove',180);f.send('pointerup',100);let prevented=false;
 f.send('click',100,100,{detail:1,preventDefault(){prevented=true}});assert.equal(prevented,true);
 f.send('pointerdown',100);f.send('pointerup',100);prevented=false;f.send('click',100,100,{detail:1,preventDefault(){prevented=true}});assert.equal(prevented,false);assert.deepEqual(f.pages,[1]);
});
test('interactive controls, open dialogs and multi-touch retain gesture ownership',()=>{
 for(const opt of [{control:true},{blocked:true}]){const f=fixture(opt);f.send('pointerdown');f.send('pointermove',180);f.send('pointerup',100);assert.deepEqual(f.pages,[])}
 const f=fixture();f.send('pointerdown');f.send('pointerdown',200,100,{isPrimary:false,pointerId:8});f.send('pointermove',180);f.send('pointerup',100);assert.deepEqual(f.pages,[]);
});

test('main-page dial swipes do not leak into window navigation; other windows retain full-surface swipes',()=>{for(const page of ['drive','engine']){const f=fixture({onGauge:true,page});f.send('pointerdown');f.send('pointermove',180);f.send('pointerup',100);assert.deepEqual(f.pages,page==='drive'?[]:[1])}});

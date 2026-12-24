// Runs the web dashboard's own script against a stand-in page, frame by frame, and records its
// readings and on-screen text. The Swift tests replay the same steps and must get the same answers.
//   node ios/Tools/make-fixtures.cjs           rewrite the fixture after the web logic changes
//   node ios/Tools/make-fixtures.cjs --check   fail if the fixture no longer matches the web app
const fs=require('node:fs'),path=require('node:path'),vm=require('node:vm');
const root=path.join(__dirname,'../..'),out=path.join(__dirname,'../Tests/Fixtures/web-logic.json');
const html=fs.readFileSync(path.join(root,'dist/dashboard.html'),'utf8');
const script=html.match(/<script>\n(\(\(\)=>\{\n'use strict';[\s\S]*?\n\}\)\(\);)\n<\/script>/)[1];

// Answers any page call harmlessly. Nothing here reaches a network or a real browser.
function anything(){
 const own=new Map();
 return new Proxy(function(){},{
  get(_,k){
   if(own.has(k))return own.get(k);
   if(k===Symbol.toPrimitive)return hint=>hint==='number'?0:'';
   if(k===Symbol.iterator)return function*(){};
   if(k==='then')return undefined;
   if(k==='length')return 0;
   if(['forEach'].includes(k))return ()=>{};
   if(['map','filter'].includes(k))return ()=>[];
   if(k==='find')return ()=>undefined;
   const v=anything();own.set(k,v);return v},
  set(_,k,v){own.set(k,v);return true},
  apply(){return anything()},construct(){return anything()}});
}
function openDashboard(mode){
 let nextFrame=null;const texts={};
 const page=anything();page.querySelectorAll=()=>[];page.hidden=false;
 const byId=new Map(),given={'layout-slot':'mini-right'};
 page.getElementById=id=>{if(!byId.has(id)){const e=anything();if(given[id])e.value=given[id];byId.set(id,e)}return byId.get(id)};
 const store={'mx5-study-mode':mode};
 const world={document:page,navigator:anything(),location:{search:'?sun=off'},URLSearchParams,console,
  localStorage:{getItem:k=>store[k]??null,setItem:(k,v)=>{store[k]=String(v)}},
  matchMedia:()=>({matches:false,addEventListener(){}}),performance:{now:()=>world.clock},clock:1000,
  requestAnimationFrame:f=>{nextFrame=f;return 1},cancelAnimationFrame(){},setTimeout:()=>0,clearTimeout(){},setInterval:()=>0,clearInterval(){},
  addEventListener(){},removeEventListener(){},screen:{},innerWidth:874,innerHeight:402,isSecureContext:false,getComputedStyle:()=>anything(),CSS:{escape:s=>s},texts};
 world.window=world;world.globalThis=world;
 const hook=`
setText=(id,v)=>{texts[id]=String(v)};
globalThis.web={
 state:()=>({t,elapsed,dist,peak,peakAt:[...peakAt],tripMaxSpeed,mode,unit,blips,modeEvents,readings:{...readings},logs:logs.map(l=>({...l}))}),
 texts(){const real=page;for(const p of ['drive','engine','session','dynamics','school']){page=p;updateGauges()}page=real;return {...texts}},
 shift:()=>shiftRingState(readings.rpm,mode,{gear:readings.gear,clutch:readings.clutch,pending:mockGearLabel()==='—',neutral:readings.neutralConfirmed,speed:readings.speed,throttle:readings.thr,brake:readings.brake}),
 warn:(cool,batt)=>activeWarning({cool,batt}),
 setUnit(u){unit=u},blip:triggerBlip,select:selectDriveMode,
 shiftCueBand,shiftRingState,shiftLightStates,demoSpeedAt,demoGearPlan,DEMO_RUNS,DEMO_GEAR_TOP,demoPowerReadings,
 needleStep,NEEDLE_FEEL,validDrivingLayout,validDrivingDecks,swapDrivingSlots,swapDrivingDecks,placeDrivingGauge,cycleDrivingGauge,
 dialSwipeDirection,gaugeHoldIntent,gaugeTapAllowed,timeFormat,dashboardSwipeDirection,dialRollAngle,dialRollSettle,sunPosition,sunOnScreen,ReflectionMotion,
 routeAt(m,x){const was=mode;mode=m;const v=routeHeading(x);mode=was;return v},
 sunRun(at,place,holds){sunDate=()=>new Date(at);setSunMode(true);window.mx5Sun={location:place,axes:null};const path=[];let now=1000;performance.now=()=>now;
  for(const [axes,frames] of holds){window.mx5Sun.axes=axes;for(let i=0;i<frames;i++){now+=16;t=(t+.016)%78;updateSunLight(now);const s=reflectionMotion.step(.016);if(i%8===7)path.push([t,SUN.heading,SUN.rel,SUN.el,s.angle,s.x,s.y,s.fade,s.power])}}return path},
 detailPlacement,detailSpring,
 rollPath(steps){const el=()=>({style:{}}),r={radius:100,angle:0,vel:0,target:0,last:0,stage:el(),sheen:el(),shade:el()},path=[];let now=0;
  for(const [target,settling,ms] of steps){r.target=target;r.settling=settling;now+=ms;rollTick(r,now);path.push([r.angle,r.vel])}return path}};
`;
 vm.runInNewContext(script.replace(/\n\}\)\(\);$/,()=>hook+'\n})();'),world);
 return {web:world.web,step(ms=16){world.clock+=ms;const f=nextFrame;f(world.clock)}};
}
const lampCode={off:'o',amber:'a',green:'g',red:'r'};
function drive(name,mode,frames,every,actions){
 const {web,step}=openDashboard(mode);step(0);const samples=[];
 for(let i=1;i<=frames;i++){
  const a=actions[i];if(a?.blip)web.blip();if(a?.unit)web.setUnit(a.unit);if(a?.mode)web.select(a.mode);
  step();
  if(i%every===0){const s=web.state(),shift=web.shift();
   samples.push({frame:i,...s,logs:s.logs.map(l=>[l.stamp,l.from,l.to,l.target,l.actual,l.delta,l.score]),shift:shift.status,
    lights:web.shiftLightStates(s.readings.rpm,web.shiftCueBand(s.mode),!['context-only','unavailable'].includes(shift.status),shift.cue,shift.late).map(x=>lampCode[x]).join(''),texts:web.texts()})}
 }
 return {name,mode,actions,samples};
}
const {web}=openDashboard('city');
const missing=v=>v===undefined?null:v;
const table=(names,f,rows)=>({names,rows:rows.map(args=>({args,result:missing(f(...args))}))});
const layouts=[null,{left:'power',center:'nonsense'},{left:'rpm',center:'speed',right:'wheels','mini-left':'battery','mini-right':'power'}];
const feels=Object.entries(web.NEEDLE_FEEL).map(([id,feel])=>{let s={angle:feel.rest,velocity:0};const path=[];
 for(let i=0;i<90;i++){s=web.needleStep(s,i<45?40:-60,i%7?.016:.05,feel);path.push([s.angle,s.velocity])}return {id,...feel,path}});
const rollSteps=[...Array.from({length:20},(_,i)=>[-3*(i+1),false,i%5?16:33]),...Array.from({length:30},()=>[-90,true,16])];
// A phone held facing a compass heading, leaning back from upright and rolled sideways: the screen's axes as [east, north, up].
const held=(heading,lean,roll=0)=>{const r=Math.PI/180,h=heading*r,l=lean*r,o=roll*r,ahead=[Math.sin(h),Math.cos(h),0],side=[Math.cos(h),-Math.sin(h),0];
 const up=ahead.map((v,i)=>v*Math.sin(l)+(i===2?Math.cos(l):0)),out=ahead.map((v,i)=>-v*Math.cos(l)+(i===2?Math.sin(l):0));
 return {right:side.map((v,i)=>v*Math.cos(o)-up[i]*Math.sin(o)),up:up.map((v,i)=>v*Math.cos(o)+side[i]*Math.sin(o)),out}};
const holds=[[held(0,20),40],[held(170,20),40],[held(178,24,3),40],[held(260,60),60],[held(265,85,-12),40]];
const skies=[['summer afternoon',Date.UTC(2026,5,21,20,20),{lat:40,lon:-95},holds],['winter dusk',Date.UTC(2026,11,24,22,45),{lat:41.5,lon:-93.5},holds],
 ['night',Date.UTC(2026,11,25,5,0),{lat:41.5,lon:-93.5},holds],['south of the equator',Date.UTC(2026,0,10,2,0),{lat:-33.9,lon:151.2},holds],['no compass',Date.UTC(2026,3,2,15,0),{lat:51.5,lon:-.1},[[null,400]]]];
const fixture={
 note:'Generated by ios/Tools/make-fixtures.cjs from dist/dashboard.html. Do not edit.',
 drives:[
  drive('eco','eco',5400,50,{400:{blip:true},2600:{unit:'km/h'}}),
  drive('city','city',5400,50,{60:{blip:true},300:{blip:true},900:{blip:true},1500:{blip:true},3000:{unit:'km/h'}}),
  drive('perf','perf',5400,50,{200:{blip:true},700:{blip:true},2000:{mode:'eco'},3200:{mode:'city'},4100:{blip:true}})],
 gearPlans:Object.fromEntries(['eco','city','perf'].map(m=>[m,web.demoGearPlan(web.DEMO_RUNS[m],web.shiftCueBand(m)).join('')])),
 speeds:Object.fromEntries(['eco','city','perf'].map(m=>[m,Array.from({length:161},(_,i)=>web.demoSpeedAt(web.DEMO_RUNS[m],i/2))])),
 power:table(['rpm','throttle'],(r,t)=>web.demoPowerReadings(r,t),[[0,0],[850,0],[2500,40],[4600,100],[6000,100],[6800,55],[8000,100],[8001,50],[-1,50],[3000,101]]),
 warnings:table(['coolant','volts'],web.warn,[[91,14.2],[108,12.2],[108.1,14],[112,11.6],[90,12.1]]),
 needles:feels,
 layouts:layouts.map(l=>{const v=web.validDrivingLayout(l),d=web.validDrivingDecks({left:['speed','speed','bogus','fuel'],right:'x'},v);return {input:l,layout:v,decks:d,
  swapped:web.swapDrivingSlots(v,'left','mini-right'),swappedDecks:web.swapDrivingDecks(d,'left','mini-right'),placed:web.placeDrivingGauge(v,'right','coolant'),
  next:web.cycleDrivingGauge(v,d,'left',1),previous:web.cycleDrivingGauge(v,d,'left',-1)}}),
 gestures:{swipe:table(['dx','dy'],web.dialSwipeDirection,[[-24,0],[24,0],[23,0],[-60,50],[60,40]]),hold:table(['dx','dy','ms'],web.gaugeHoldIntent,[[0,0,400],[0,0,399],[8,0,500],[6,6,500]]),tap:table(['dx','dy'],web.gaugeTapAllowed,[[0,0],[10,0],[8,8]]),
  window:table(['dx','dy','ms'],web.dashboardSwipeDirection,[[-40,0,900],[39,0,900],[30,0,100],[30,0,121],[-24,0,60],[23,0,20],[60,50,300],[-60,40,300]])},
 roll:{angle:table(['along','size'],(a,s)=>web.dialRollAngle(a,s,'y'),[[50,200],[-120,200],[300,200]]),rest:table(['angle','velocity'],(a,v)=>web.dialRollSettle(a,v,'y'),[[44,0],[45,0],[-46,0],[10,.45],[10,-.6],[-10,-.5],[0,1]]),
  path:web.rollPath(rollSteps)},
 rollSteps,
 sun:{positions:table(['ms','lat','lon'],(a,b,c)=>{const p=web.sunPosition(new Date(a),b,c);return [p.az,p.el]},[[Date.UTC(2026,11,21,18,20),40,-95],[Date.UTC(2026,2,20,6,8),0,0],[Date.UTC(2027,6,1,3,30),-33.9,151.2],[Date.UTC(2026,11,24,23,0),41.5,-93.5],[Date.UTC(2030,8,9,12),64,-21]]),
  routes:Object.fromEntries(['eco','city','perf'].map(m=>[m,Array.from({length:40},(_,i)=>web.routeAt(m,i*2))])),
  runs:skies.map(([name,ms,place,h])=>({name,ms,...place,holds:h,path:openDashboard('city').web.sunRun(ms,place,h)}))},
 detail:{place:table(['x','y'],(x,y)=>{const p=web.detailPlacement({x,y},300,874,402,'balloon');return [p.x,p.y]},[[159,212],[437,175],[715,212],[254,61]]),spring:table(['t','z','w'],web.detailSpring,[[0,.82,15],[.05,.82,15],[.2,.82,15],[.4,.82,15],[.1,1,26],[.34,1,26]])},
 clocks:table(['seconds','full'],web.timeFormat,[[0,false],[75.9,false],[1722,true],[36125,true]])
};
const text=JSON.stringify(fixture)+'\n';
if(process.argv.includes('--check')){
 if(!fs.existsSync(out)||fs.readFileSync(out,'utf8')!==text){console.error('The web logic changed. Run: node ios/Tools/make-fixtures.cjs, then update ios/App/Core to match.');process.exit(1)}
 console.log('Fixture matches the web app.');
}else{fs.writeFileSync(out,text);console.log('Wrote '+path.relative(root,out)+' ('+Math.round(text.length/1024)+' KB)')}

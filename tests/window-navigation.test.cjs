const {test}=require('node:test'),assert=require('node:assert/strict'),fs=require('node:fs'),vm=require('node:vm');
const s=fs.readFileSync(new URL('../dist/dashboard.html','file://'+__filename),'utf8');
const code=s.split('/* window-navigation-model:start */')[1].split('/* window-navigation-model:end */')[0];
const {WINDOW_ORDER,windowNeighbors}=vm.runInNewContext(code+';({WINDOW_ORDER,windowNeighbors})');
test('each window links to its cyclic neighbors and the two directions undo one another',()=>{for(let i=0;i<5;i++){const p=WINDOW_ORDER[i],n=windowNeighbors(p);assert.equal(n.previous,WINDOW_ORDER[(i+4)%5]);assert.equal(n.next,WINDOW_ORDER[(i+1)%5]);assert.equal(windowNeighbors(n.next).previous,p);assert.equal(windowNeighbors(n.previous).next,p)}});
test('invalid page state falls back to Driving neighbors rather than a broken destination',()=>{for(const p of [null,undefined,'unknown','']){const n=windowNeighbors(p);assert.equal(n.previous,'school');assert.equal(n.next,'engine')}});

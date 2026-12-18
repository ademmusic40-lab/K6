// Run with node tests/test_ui.js. DOM and FiveM NUI transport are mocked.
const assert=require('node:assert/strict'),fs=require('node:fs'),vm=require('node:vm');
const nodes=new Map(), listeners={};
function node(id){if(!nodes.has(id))nodes.set(id,{style:{},hidden:false,value:'',disabled:false,addEventListener(){}});return nodes.get(id);}
const context={document:{getElementById:node,addEventListener(){}},window:{addEventListener:(n,f)=>listeners[n]=f},fetch:async()=>({json:async()=>({ok:true})}),GetParentResourceName:()=> 'ub_vehicles',performance:{now:()=>0},setInterval:()=>1,clearInterval(){}};
vm.createContext(context);vm.runInContext(fs.readFileSync('html/app.js','utf8'),context);
listeners.message({data:{action:'open',quote:{mode:'vehicle',kind:'diesel',label:'Dizel',unit:'L',price:130,current:23.2,capacity:80,stock:8360.3,max:56.8,rate:2,station:'Little Seoul'}}});
assert.equal(node('total').textContent,'$13');assert.equal(node('time').textContent,'5 s');
node('quantity').value='56.8';vm.runInContext('calculate()',context);assert.equal(node('total').textContent,'$74');assert.equal(node('start').disabled,false);
node('quantity').value='57';vm.runInContext('calculate()',context);assert.equal(node('start').disabled,true);
listeners.message({data:{action:'progress',data:{amount:13,units:10,kind:'diesel',seconds:5},unit:'L'}});
assert.equal(node('progress').hidden,false);assert.equal(node('bill').textContent,'$13');
listeners.message({data:{action:'cancelling'}});assert.equal(node('cancel').disabled,true);
listeners.message({data:{action:'hide'}});assert.equal(node('panel').hidden,true);
listeners.message({data:{action:'hud',visible:true,percent:12,kind:'electric'}});assert.equal(node('hudbar').className,'low');assert.equal(node('hudlabel').textContent,'BATERIJA');
console.log('E5.2 mocked NUI tests passed');

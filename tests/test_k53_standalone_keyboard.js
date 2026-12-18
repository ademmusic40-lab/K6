const fs=require('fs'),vm=require('vm'),assert=require('assert');
let handler,active;const document={addEventListener:(n,f)=>handler=f,querySelectorAll:()=>nodes,get activeElement(){return active}};
const make=(visible,disabled=false)=>({disabled,matches:()=>false,closest:()=>visible?null:{},getClientRects:()=>visible?[1]:[],focus(){active=this;},scrollIntoView(){}});
const nodes=[make(true),make(false),make(true,true),make(true)];
const sandbox={document,getComputedStyle:()=>({visibility:'visible'})};
vm.runInNewContext(fs.readFileSync('resources/ub_vehicles/html/keyboard.js','utf8'),sandbox);
const key=k=>handler({key:k,preventDefault(){}});
key('ArrowDown');assert.strictEqual(active,nodes[0]);key('ArrowDown');assert.strictEqual(active,nodes[3]);key('ArrowDown');assert.strictEqual(active,nodes[0]);key('End');assert.strictEqual(active,nodes[3]);
active={matches:()=>true};const field=active;key('ArrowUp');assert.strictEqual(active,field);
for(const r of ['ub_autoskola','ub_banking','ub_properties','ub_vehicles']){
 const base='resources/'+r+'/html/';assert.equal(fs.readFileSync(base+'keyboard.js','utf8'),fs.readFileSync('resources/ub_vehicles/html/keyboard.js','utf8'));assert(fs.readFileSync(base+'index.html','utf8').includes('src="keyboard.js"'));
}
console.log('K5.3 standalone keyboard: skips hidden/disabled, wraps, preserves native inputs; all four screens linked.');

const assert=require('assert'),fs=require('fs'),vm=require('vm');
class Node{
 constructor(){this.children=[];this.listeners={};this.hidden=true;this.textContent='';this.value='';}
 append(...x){this.children.push(...x);}
 replaceChildren(...x){this.children=x;}
 addEventListener(n,f){this.listeners[n]=f;}
 querySelector(){return this.children[0]||null;}
 focus(){}
 reportValidity(){return true;}
 click(){if(!this.disabled)this.listeners.click?.();}
}
const nodes={},win={},calls=[];
const sandbox={document:{getElementById(id){return nodes[id]??=new Node},createElement(){return new Node}},window:{addEventListener(n,f){win[n]=f}},requestAnimationFrame:f=>f(),GetParentResourceName:()=> 'ub_core',fetch:(url,opts)=>{calls.push(JSON.parse(opts.body));return Promise.resolve({});}};
vm.runInNewContext(fs.readFileSync('resources/ub_core/html/app.js','utf8'),sandbox);
const open=(id,data)=>win.message({data:{action:'ubDialogOpen',id,data}});
const shut=id=>win.message({data:{action:'ubDialogClose',id}});
open('a',{kind:'context',title:'Profil',rows:[{title:'Info',disabled:true},{title:'Uredi'}],back:true});
assert(!nodes.dialog.hidden);assert(nodes.body.children[0].disabled);nodes.body.children[0].click();assert.equal(calls.length,0);nodes.body.children[1].click();assert.equal(calls.at(-1).index,2);
nodes.body.children[1].click();assert.equal(calls.length,1);shut('wrong');assert(!nodes.dialog.hidden);shut('a');assert(nodes.dialog.hidden);
open('b',{kind:'alert',title:'Ponuda',content:'**$100**',cancel:true});assert.equal(nodes.body.children[0].textContent,'$100');nodes.actions.children[1].click();assert.equal(calls.at(-1).action,'confirm');shut('b');
open('c',{kind:'input',title:'Uredi',fields:[{type:'number',label:'Iznos',min:1,max:100,required:true},{type:'select',label:'Kategorija',options:[{value:'x',label:'X'}]}]});
let num=nodes.body.children[0].children[0],select=nodes.body.children[1].children[0];num.value='12';select.value='1';nodes.form.listeners.submit({preventDefault(){}});assert.deepEqual(calls.at(-1).values,['12','1']);shut('c');
open('d',{kind:'context',title:'Prazno',rows:{}});win.keydown({key:'Escape'});assert.equal(calls.at(-1).action,'cancel');shut('d');
console.log('F8 common NUI mock: readonly context, stale close, no double submit, alert, form, empty list, Escape');
open('keys',{kind:'context',title:'Rever',rows:[{title:'A'},{title:'Disabled',disabled:true},{title:'C'},{title:'D'}],back:true});
const key=k=>win.keydown({key:k,preventDefault(){}});
key('ArrowDown');key('Enter');assert.equal(calls.at(-1).index,3);const count=calls.length;key('Enter');assert.equal(calls.length,count);shut('keys');
open('wrap',{kind:'context',rows:[{title:'A'},{title:'B'}]});key('ArrowUp');key('Enter');assert.equal(calls.at(-1).index,2);shut('wrap');
open('back',{kind:'context',back:true,rows:[{title:'A'}]});key('Backspace');assert.equal(calls.at(-1).action,'back');shut('back');
open('confirm',{kind:'alert',cancel:true,content:'Confirm?'});key('Enter');assert.equal(calls.at(-1).action,'cancel');shut('confirm');
open('inputkeys',{kind:'input',fields:[{type:'number',label:'Price'}]});const before=calls.length;key('ArrowUp');key('Enter');assert.equal(calls.length,before);shut('inputkeys');
console.log('K5.3 shared keyboard: skips disabled, wraps, selection, cancels safely, preserves inputs');

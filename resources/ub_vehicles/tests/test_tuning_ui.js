// Mock DOM/NUI transport; no GTA rendering or native calls.
const assert=require('node:assert/strict'),fs=require('node:fs'),vm=require('node:vm');
const nodes={},listeners={},calls=[];
function element(tag='div'){return {tag,children:[],hidden:false,disabled:false,value:'',checked:false,textContent:'',append(...v){this.children.push(...v)},replaceChildren(...v){this.children=v},setAttribute(){}}}
const dom={getElementById:id=>nodes[id]??(nodes[id]=element()),createElement:element};
let failPreview=false;
const ctx={document:dom,window:{addEventListener:(n,f)=>listeners[n]=f},GetParentResourceName:()=> 'ub_vehicles',fetch:async(url,args)=>{
 const name=url.split('/').at(-1),data=JSON.parse(args.body);calls.push({name,data});
 const r=name==='tuningPreview'?{ok:!failPreview,message:'Unsupported'}:name==='tuningQuote'?{ok:true,quote:{token:'server-quote',items:[{label:'Motor',option:'Nivo 2',price:900}],amount:900,duration:15,serviceKm:107,fuelMultiplier:1.1}}:{ok:true};
 return {json:async()=>r};
}};
vm.createContext(ctx);vm.runInContext(fs.readFileSync('html/tuning.js','utf8'),ctx);
(async()=>{
 listeners.message({data:{action:'tuningOpen',info:{model:'asea',plate:'UB1',shop:'Burton',current:{}},categories:[{key:'engine',group:'Mehanika',label:'Motor',options:[{value:0,label:'Stock',price:50},{value:2,label:'Nivo 2',price:900}]}]}});
 assert.equal(nodes.tuning.hidden,false);assert.equal(nodes['tune-quote'].disabled,true);
 let select=nodes['tune-parts'].children[0].children[1];select.value='2';await select.onchange();
 assert.equal(nodes['tune-estimate'].textContent,'$900');assert.equal(calls[0].name,'tuningPreview');assert.equal(nodes['tune-quote'].disabled,false);
 await nodes['tune-quote'].onclick();assert.equal(nodes['tune-confirm'].hidden,false);
 const pay=nodes['tune-confirm'].children.find(e=>e.textContent==='Potvrdi ugradnju i naplatu');await pay.onclick();
 assert.equal(calls.at(-1).name,'tuningStart');assert.equal(calls.at(-1).data.token,'server-quote');
 listeners.message({data:{action:'tuningHide'}});assert.equal(nodes.tuning.hidden,true);
 console.log('E8 mocked NUI preview/quote/confirm passed');
})().catch(e=>{console.error(e);process.exitCode=1});

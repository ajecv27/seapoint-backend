'use strict';
// Exercise the actual player render function with observable Leaflet layers.
// No synthetic weather is returned by the production application.
const assert=require('node:assert/strict');
const fs=require('node:fs');
const vm=require('node:vm');
const page=fs.readFileSync(require.resolve('../radar_view.py'),'utf8');
const render=page.slice(page.indexOf('function render(){'),page.indexOf('function updateNowMarker(){'));
const sameSource=page.match(/const sameForecastSource=.*;/)[0];
const now=Date.now()/1000;
function scenario(change={},options={}){
 const a={kind:'forecast',provider:'arome-antilles',model_run:now-3600,time:now+3600,bounds:[[10,-68],[23,-55]]};
 const b={...a,time:a.time+(options.gap||3600),...change};
 const stack=[];
 function layer(){const value={options:{opacity:0},setOpacity(n){this.options.opacity=n;},getElement(){return this;}};return value;}
 const first=layer(),second=layer(),elements=new Map();let motionCalls=0;
 const context={Date,Math,Set,JSON,Number,playing:false,motionBuffered:false,active:[a,b],radarFrames:[],predictionFrames:[a,b],position:0,
  loaded:new Map([[a,first],[b,second]]),visibleLayers:new Set(),forecastMeta:{bounds:a.bounds},lastDetail:'',forecastState:'ready',motionWanted:null,
  key:f=>f,provider:f=>f.provider||'noaa-gfs',validForecastFrame:()=>true,format:String,observationEnd:()=>-Infinity,
  $:id=>{if(!elements.has(id))elements.set(id,{});return elements.get(id);},
  prefetchFollowingMotion(){},hideRainMotion(){},setMapStatus(value){context.status=value;},legend(){},
  renderMotionPair(){motionCalls++;return !!options.gpu;},
  map:{getBounds:()=>({})},L:{latLngBounds:()=>({intersects:()=>true}),DomUtil:{toFront(element){stack.push(element);}}}};
 vm.createContext(context);vm.runInContext(sameSource+'\n'+render,context);
 function sample(t){context.position=a.time+(b.time-a.time)*t;const accepted=context.render();return {accepted,opacity:[first.options.opacity,second.options.opacity],status:context.status};}
 return {sample,get motionCalls(){return motionCalls;},stack,second};
}
for(const change of [
 {provider:'noaa-gfs'}, {model_run:now-7200},
 {global_tiles:{model_run:now-7200}}, {bounds:[[10,-68],[22.9,-55]]}
]){
 const s=scenario(change,{gpu:true}),left=s.sample(.49),right=s.sample(.51);
 // Both real images remain visible around halfway, without a hard replacement.
 assert(left.opacity.every(n=>n>0&&n<.78),left);
 assert(right.opacity.every(n=>n>0&&n<.78),right);
 assert(Math.max(...left.opacity.map((n,i)=>Math.abs(n-right.opacity[i])))<.04);
 assert.equal(s.motionCalls,0,'Unrelated models must not be assigned inferred cell movement');
 assert.equal(s.stack.at(-1),s.second,'The later image must be on top even if it loaded first');
 assert.deepEqual(s.sample(0).opacity,[.78,0]);
 assert.deepEqual(s.sample(1).opacity,[0,.78]);
}
const gpu=scenario({}, {gpu:true});gpu.sample(.5);assert.equal(gpu.motionCalls,1);
const fallback=scenario();assert(fallback.sample(.5).opacity.every(n=>n>0));
const gap=scenario({provider:'noaa-gfs'},{gap:7200});
assert.equal(gap.sample(.5).status,'GAP');assert.equal(gap.motionCalls,0);
console.log('Forecast model handoffs blend real frames, preserve endpoints, and keep gaps unavailable');

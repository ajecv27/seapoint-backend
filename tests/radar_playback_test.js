'use strict';
const assert=require('node:assert/strict'),fs=require('node:fs'),vm=require('node:vm');
const source=fs.readFileSync(process.env.SEAPOINT_PLAYER_SOURCE||require.resolve('../radar_view.py'),'utf8');
const tick=source.slice(source.indexOf('function tick(ms){'),source.indexOf('}requestAnimationFrame(tick);')+1);
function player(buffer=false){
 const forecast={time:3600};const state={playing:true,active:[{},forecast],lastTick:1000,
  holdUntil:0,holdAction:'',radarFrames:[{time:-600},{time:0}],predictionFrames:[forecast,{time:7200}],
  position:-1,timelineStart:-600,timelineEnd:7200,motionBuffered:buffer,motionWanted:buffer?{a:forecast}:null,
  Math,observationEnd:()=>0,requestAnimationFrame(){},format:String,$:()=>({}),render:()=>!buffer};
 vm.createContext(state);vm.runInContext(tick,state);return state;
}
const p=player();p.tick(1016);
assert.equal(p.position,3600,'History should enter the first real forecast without freezing');
assert.equal(p.holdUntil,0,'History/forecast handoff must not impose a playback pause');
p.tick(1032);assert(p.position>3600,'Forecast must keep advancing on the next animation frame');
const waiting=player(true);waiting.tick(1016);
assert(waiting.position<=0||waiting.position>=3600,'Buffering must never place the clock inside an unsupported source gap');
waiting.motionBuffered=false;waiting.motionWanted=null;waiting.render=()=>true;waiting.tick(1032);
assert(waiting.position>=3600,'The real forecast resumes after preparation');
const gap=player();gap.predictionFrames=[];gap.timelineEnd=0;gap.tick(1016);
assert.equal(gap.position,0,'Missing forecasts cannot be fabricated');
console.log('History hands off immediately to real forecast time; buffering preserves source gaps');

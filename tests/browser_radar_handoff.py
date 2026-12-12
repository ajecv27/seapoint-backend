"""Mobile-browser history/forecast handoff with explicit test-only rain frames.

Checks early forecast motion preparation, absence of the old 2.5-second hold,
and advancement on the next animation frame without entering a source gap.
"""
import json,os,re,sys,time
from pathlib import Path
from playwright.sync_api import sync_playwright
from browser_motion import PNG,external_asset,fixture_png,fixture_server,scrub,png_image
ROOT=Path(__file__).resolve().parents[1];sys.path.insert(0,str(ROOT))
from radar_view import radar_page
OUT=Path(os.environ.get('SEAPOINT_BOUNDARY_OUTPUT',ROOT/'test-output/boundary'));OUT.mkdir(parents=True,exist_ok=True)


def main():
    now=time.time();first=int(now//3600*3600)
    future=[{'time':first+i*3600,'url':f'/handover/{i}.png'}for i in range(50)]
    images={i:fixture_png(i,640)for i in range(50)}
    with fixture_server()as base,sync_playwright()as p:
        browser=p.chromium.launch(executable_path=os.environ.get('CHROMIUM_PATH','/usr/bin/chromium'),headless=True,args=['--no-sandbox','--enable-unsafe-swiftshader','--use-gl=angle','--use-angle=swiftshader'])
        page=browser.new_page(viewport={'width':390,'height':844},device_scale_factor=1)
        errors=[];page.on('pageerror',lambda error:errors.append(str(error)))
        page.route(re.compile(r'https://.*'),external_asset)
        for name,entry in json.loads((ROOT/'static_site/vendor.json').read_text()).items():
            local=Path(os.environ.get('SEAPOINT_STATIC_SITE',ROOT/'_site'))/'vendor'/name
            if name.endswith(('.js','.css')) and local.exists():
                def local_asset(path):
                    return lambda route:route.fulfill(body=path.read_bytes(),content_type='text/css'if path.suffix=='.css'else'text/javascript')
                page.route(entry['url'],local_asset(local))
        page.route('**/radar?*',lambda r:r.fulfill(body=radar_page(17.12,-61.8,'Handover'),content_type='text/html'))
        page.route('**/rain-motion.js?*',lambda r:r.fulfill(body=(ROOT/'rain_motion.js').read_bytes(),content_type='text/javascript'))
        page.route('**/radar-frames',lambda r:r.fulfill(json={'host':base,'frames':[{'time':first-1200,'path':'/radar-cors/0'},{'time':first-600,'path':'/radar-cors/1'}]}))
        page.route('**/forecast-frames',lambda r:r.fulfill(json={'status':'ready','source':'NOAA GFS','units':'mm/h','model_run':int((now-6*3600)//21600*21600),'fetched_at':int(now),'bounds':[[10,-68],[23,-55]],'forecast_until':int(now+48*3600),'coverage_complete':True,'frames':future}))
        page.route('**/handover/*.png',lambda r:r.fulfill(body=images[int(r.request.url.rsplit('/',1)[-1][:-4])],content_type='image/png'))
        page.route('**/basemap-style',lambda r:r.fulfill(json={'version':8,'sources':{},'layers':[{'id':'water','type':'background','paint':{'background-color':'#193e5f'}}]}))
        page.route('https://server.arcgisonline.com/**',lambda r:r.fulfill(body=PNG,content_type='image/png'))
        page.goto(base+'/radar?lat=17.12&lon=-61.8',wait_until='commit')
        try:
            page.wait_for_function("typeof predictionFrames!=='undefined'&&predictionFrames.length===50&&rainMotionRenderer!==null",timeout=15000)
        except Exception:
            print(json.dumps({'errors':errors,'state':page.evaluate("({title:document.title,body:document.body.innerText.slice(-250),forecast:typeof predictionFrames!=='undefined'?predictionFrames.length:null,motion:typeof rainMotionRenderer!=='undefined'?rainMotionRenderer?.stats:null})")}),flush=True)
            raise
        page.wait_for_function('radarFrames.length===2',timeout=15000)
        page.evaluate('''() => {window.requestAnimationFrame=()=>0;playing=false;firstPlay=false;position=observationEnd()-1;render();}''')
        page.wait_for_timeout(100)
        page.wait_for_function('!motionPrefetch&&rainMotionRenderer._cache.has(motionPairKey(predictionFrames[0],predictionFrames[1]))',timeout=20000)
        entry=page.evaluate('''() => {playing=true;lastTick=1000;tick(1016);return {position,first:predictionFrames[0].time,holdUntil,status:mapStatus};}''')
        assert entry['position']==entry['first'] and entry['holdUntil']==0,entry
        page.evaluate('tick(1032)')
        page.wait_for_function('!motionJob',timeout=10000)
        page.evaluate('tick(1048)')
        end=page.evaluate('''() => ({position,state:motionStatus,buffering:motionBuffered})''')
        print(json.dumps({'entry':entry,'end':end,'errors':errors}),flush=True)
        assert end['position']>entry['first'] and end['state']=='moving' and not end['buffering'],end
        assert not errors,errors
        outcome={'handoff':entry,'next_frame':end,'forecast_motion_prepared_in_advance':True,'errors':errors}
        (OUT/'verification.json').write_text(json.dumps(outcome,indent=2));print(json.dumps(outcome))
        browser.close()

if __name__=='__main__':main()

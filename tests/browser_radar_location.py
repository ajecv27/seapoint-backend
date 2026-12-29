"""Offline phone-size regression: selected place != GPS, fresh fixes and zoom.
Uses locally cached upstream map libraries; never calls weather providers.
"""
import json, os, sys, time
from pathlib import Path
from playwright.sync_api import sync_playwright
sys.path.insert(0,str(Path(__file__).resolve().parents[1]))
from static_site.export import static_html
from browser_motion import fixture_server, PNG
ROOT=Path(__file__).resolve().parents[1]
VENDOR=Path(os.environ['SEAPOINT_TEST_VENDOR'])


def main():
    with fixture_server() as base, sync_playwright() as p:
        browser=p.chromium.launch(executable_path='/usr/bin/chromium',headless=True,args=['--no-sandbox','--enable-unsafe-swiftshader'])
        context=browser.new_context(viewport={'width':390,'height':844},permissions=['geolocation'],geolocation={'latitude':17.08,'longitude':-61.77,'accuracy':12})
        def route(r):
            url=r.request.url
            if '/vendor/' in url:
                name=url.split('/vendor/')[1].split('?')[0];path=VENDOR/name
                if path.exists():return r.fulfill(body=path.read_bytes(),content_type='text/css' if name.endswith('.css') else 'text/javascript')
            if url.split('?')[0]==base+'/':return r.fulfill(body=static_html(),content_type='text/html')
            if 'basemap-style.json' in url:return r.fulfill(json={'version':8,'sources':{},'layers':[{'id':'water','type':'background','paint':{'background-color':'#193e5f'}}]})
            if '/tile/' in url or '/radar-tile/' in url or url.endswith('.png'):return r.fulfill(body=PNG,content_type='image/png')
            return r.fulfill(status=503,body='Test offline')
        context.route('**/*',route)
        page=context.new_page();errors=[];page.on('pageerror',lambda e:errors.append(str(e)))
        page.add_init_script("window.SeaPointRadar={postMessage:message=>(window.messages ||= []).push(message)}")
        page.goto(base+'/?lat=17.16&lon=-61.835&name=Saved+place')
        page.wait_for_function("typeof requestLocation==='function'")
        assert page.evaluate('gpsMarker===null && selectedMarker.options.fillColor !== "#1498ff"')
        page.evaluate('window.seapointEnableNativeLocation()')
        assert page.evaluate('window.messages.filter(x=>x==="locate").length')==1
        assert page.locator('#recenter').is_disabled()
        fix={'lat':17.08,'lon':-61.77,'accuracy':12,'timestamp':int(time.time()*1000)}
        assert page.evaluate('fix=>window.seapointSetLocation(fix)',fix)
        assert page.evaluate('gpsMarker.getLatLng().lat')==17.08
        assert page.evaluate('map.getZoom()')==16
        page.locator('#recenter').click()
        assert page.evaluate('window.messages.filter(x=>x==="locate").length')==2
        fix.update(lat=17.09,timestamp=int(time.time()*1000))
        page.evaluate('fix=>window.seapointSetLocation(fix)',fix)
        assert page.evaluate('gpsMarker.getLatLng().lat')==17.09
        # Stale fixes cannot move the marker; retry remains available.
        page.locator('#recenter').click();fix['timestamp']-=120000
        assert not page.evaluate('fix=>window.seapointSetLocation(fix)',fix)
        assert page.evaluate('gpsMarker.getLatLng().lat')==17.09
        assert 'fresh location' in page.locator('#location-status').inner_text()
        page.locator('#recenter').click();page.evaluate('window.seapointLocationError("denied")')
        assert 'permission' in page.locator('#location-status').inner_text()
        assert page.locator('#recenter').is_enabled()
        page.locator('#recenter').click();fix.update(accuracy=1500,timestamp=int(time.time()*1000))
        page.evaluate('fix=>window.seapointSetLocation(fix)',fix)
        assert 'Approximate' in page.locator('#location-status').inner_text()
        assert page.evaluate('gpsAccuracy.getRadius()')==1500
        # Real Leaflet layers retain weather when zoomed past the former cap.
        page.evaluate('''async () => {
          await frameLayer({kind:'observed',time:1,url:'/radar-tile/{z}/{x}/{y}.png'});
          await frameLayer({kind:'forecast',time:2,url:'/forecast.png',bounds:[[10,-68],[23,-55]]});
          map.setView([17.09,-61.77],12,{animate:false});
        }''')
        for _ in range(6):
            page.locator('#zoom-in').click();page.wait_for_timeout(300)
        assert page.evaluate('map.getZoom()')==18
        assert page.evaluate('map.getMaxZoom()')==18
        assert not errors,errors
        # Ordinary browser fallback requests a fresh browser fix too.
        web=context.new_page();web.goto(base+'/');web.locator('#recenter').click()
        web.wait_for_function('gpsMarker!==null')
        assert web.evaluate('gpsMarker.getLatLng().lat')==17.08
        context.clear_permissions();denied=context.new_page();denied.goto(base+'/');denied.locator('#recenter').click()
        denied.wait_for_function('!locationPending')
        assert 'permission' in denied.locator('#location-status').inner_text()
        print(json.dumps({'native_bridge':'fresh/repeated/stale/denied/approximate passed','browser_geolocation':'success/denied passed','observed_and_forecast_max_zoom':18,'errors':errors}))
        browser.close()

if __name__=='__main__':main()

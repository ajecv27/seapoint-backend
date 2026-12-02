"""Check real forecast endpoints and worker history using supplied model PNGs.

Set SEAPOINT_REAL_FORECAST_FRAMES to a directory with new-frame-00.png through
new-frame-02.png, rendered from original GRIBs. No fixture reaches production.
"""
import json
import os
from pathlib import Path

from PIL import Image
from playwright.sync_api import sync_playwright
from browser_motion import fixture_server, png_image, premultiplied_difference


def main():
    root = Path(os.environ['SEAPOINT_REAL_FORECAST_FRAMES'])
    images = {f'/forecast-{i}.png': (root / f'new-frame-{i:02d}.png').read_bytes() for i in range(3)}
    with fixture_server(images) as base, sync_playwright() as p:
        browser = p.chromium.launch(executable_path='/usr/bin/chromium', headless=True,
            args=['--no-sandbox', '--enable-unsafe-swiftshader', '--use-gl=angle', '--use-angle=swiftshader'])
        page = browser.new_page(viewport={'width':390,'height':844})
        errors = []
        page.on('pageerror', lambda error: errors.append(str(error)))
        page.goto(base + '/harness')
        page.evaluate('''async () => {
          window.frames = await Promise.all([0,1,2].map(async i => {
            const image = new Image(); image.src = '/forecast-'+i+'.png'; await image.decode();
            const c=document.createElement('canvas');c.width=image.width;c.height=image.height;
            const ctx=c.getContext('2d');ctx.drawImage(image,0,0);return ctx.getImageData(0,0,c.width,c.height);
          }));
          window.motion=SeaPointRainMotion.createRenderer(canvas,{cacheSize:4,workingSize:192,gridSize:48,maxDisplacement:18});
          if(!motion.supported)throw new Error('No WebGL renderer');
          await motion.preparePair(frames[0],frames[1],'AB',{forecast:true,fromId:'A',toId:'B',contextId:'same-region'});
        }''')
        for t, index in [(0,0),(1,1)]:
            result = page.evaluate('(t)=>draw(t)', t)
            reference = Image.open(root/f'new-frame-{index:02d}.png').convert('RGBA')
            difference = premultiplied_difference(png_image(result['png']), reference)
            assert difference[0] <= 1 and difference[1] <= 2, difference
        page.evaluate('motion.render(.5)')
        before = page.evaluate('canvas.toDataURL()')
        assert page.evaluate("motion.prefetchPair(frames[1],frames[2],'BC',{forecast:true,fromId:'B',toId:'C',contextId:'same-region'})")
        assert page.evaluate('canvas.toDataURL()') == before, 'Prefetch replaced the currently displayed rain'
        assert page.evaluate("motion.preparePair(frames[1],frames[2],'BC',{forecast:true,fromId:'B',toId:'C',contextId:'same-region'})")
        stats = page.evaluate('motion.stats')
        assert stats['temporalGuidance'], stats
        assert stats['cacheSize'] <= 4 and stats['worker'], stats
        page.evaluate('motion.render(.5)')
        png_image(page.evaluate('canvas.toDataURL()')).save(root/'new-motion-midpoint.png')
        assert not errors, errors
        result = {'original_endpoints_preserved':True,'same_context_history_used_by_worker':True,
            'prefetch_keeps_current_image':True,'cache_size':stats['cacheSize'],'errors':errors}
        (root/'browser-real-forecast-verification.json').write_text(json.dumps(result,indent=2))
        print(json.dumps(result))
        browser.close()


if __name__ == '__main__':
    main()

"""Browser fixture checks. Install playwright and Chromium; no network or real Agent required."""
import json
import os
from pathlib import Path
from playwright.sync_api import sync_playwright
ROOT = Path(__file__).resolve().parents[1]
html = (ROOT / 'agenttown-v2.html').read_text(encoding='utf-8')
fixture = '''<script>
const __now = new Date().toISOString();
window.__rows = {'codex.json':{version:1,source:'codex',state:'working',updatedAt:__now},'claude.json':{version:1,source:'claude',state:'waiting',updatedAt:__now},'agents.json':{version:1,updatedAt:__now,sources:{orca:{state:'working',stamp:__now},pi:{state:'ready'},omp:{state:'idle'},dsh:{state:'missing'}}}};
const __URL=URL;window.URL=class extends __URL{constructor(u,b){super(u,b==='about:blank'?'https://fixture.invalid/':b)}};
window.fetch=async u=>{let n=u.pathname.split('/').pop(),found=Object.hasOwn(window.__rows,n);return {status:found?200:404,ok:found,json:async()=>window.__rows[n]}};
</script>'''

def bounds(page):
    assert page.evaluate('Array.from(document.querySelectorAll(".station:not([hidden])")).every(n=>{let r=n.getBoundingClientRect();return r.x>=0&&r.right<=innerWidth&&r.y>=0&&r.bottom<=innerHeight})')

def state(page, agent, expected, actor):
    item = page.locator(f'[data-agent="{agent}"]')
    assert item.get_attribute('data-state') == expected
    assert item.get_attribute('data-actor') == actor

with sync_playwright() as pw:
    launch = {'headless': True}
    if os.environ.get('CHROMIUM_EXECUTABLE'):
        launch['executable_path'] = os.environ['CHROMIUM_EXECUTABLE']
    browser = pw.chromium.launch(**launch)
    page = browser.new_page(viewport={'width':3840,'height':1080}); errors=[]
    page.on('pageerror', lambda e: errors.append(str(e)))
    page.set_content(html.replace('<head>', '<head>'+fixture, 1))
    page.wait_for_function('art.naturalWidth>0 && actors.naturalWidth>0 && walkers.naturalWidth>0 && document.querySelector("#active").textContent==="1"')
    assert page.locator('.station').count()==8; assert not page.locator('#asset-error').is_visible(); bounds(page)
    assert page.locator('#recent').inner_text()=='1'; assert page.locator('#waiting').inner_text()=='1'; assert page.locator('#unknown').inner_text()=='3'
    state(page,'codex','working','working');state(page,'claude','waiting','waiting');state(page,'orca','recent','observed');state(page,'hermes','missing','absent');state(page,'omp','quiet','absent');state(page,'pi','running','standby')
    assert page.evaluate('decodeHook({version:1,source:"codex",state:"working",updatedAt:new Date(Date.now()-1000000).toISOString()},"codex",Date.now())')=='stale'
    assert page.evaluate('decodePoll({version:1,updatedAt:new Date(Date.now()-180000).toISOString(),sources:{}},"pi",Date.now())')=='stale'
    assert page.evaluate('decodePoll({version:1,updatedAt:new Date().toISOString(),sources:{pi:{state:"unknown"}}},"pi",Date.now())')=='unknown'
    assert page.evaluate('Array.from(document.querySelectorAll(".station .name")).every(n=>n.scrollWidth<=n.clientWidth)')
    # Recent events cannot assert current session activity or survive a dead mirror.
    assert page.evaluate('decodeHook({version:1,source:"codex",state:"working",updatedAt:new Date(Date.now()-121000).toISOString()},"codex",Date.now())')=='stale'
    assert page.evaluate('decodeHook({version:1,source:"codex",state:"idle",updatedAt:new Date(Date.now()-121000).toISOString()},"codex",Date.now())')=='idle'
    assert page.evaluate('decodePoll({version:1,updatedAt:new Date().toISOString(),sources:[]},"pi",Date.now())')=='unknown'
    page.evaluate('window.__rows["mirror-observations.json"]={version:1,updatedAt:new Date().toISOString(),files:{"codex.json":{state:"missing"},"claude.json":{state:"unknown"},"agents.json":{state:"offline"}}}')
    page.wait_for_function('document.querySelector(\'[data-agent="codex"]\').dataset.state==="missing"')
    state(page,'codex','missing','absent');state(page,'claude','unknown','absent');state(page,'orca','offline','absent')
    page.evaluate('window.__rows["mirror-observations.json"].updatedAt=new Date(Date.now()-121000).toISOString()')
    page.wait_for_function('document.querySelector(\'[data-agent="codex"]\').dataset.state==="stale"')
    state(page,'codex','stale','absent')
    # A 200 response containing null must block both Hook and group-file fallback.
    page.evaluate('window.__rows["mirror-observations.json"]=null')
    page.wait_for_function('document.querySelector("#mode").textContent.includes("镜像不可读")', timeout=6000)
    state(page,'codex','offline','absent');state(page,'orca','offline','absent')
    page.evaluate('delete window.__rows["mirror-observations.json"]')
    page.wait_for_function('document.querySelector(\'[data-agent="codex"]\').dataset.state==="working"')
    # Timestamp provenance and two-line plaque rendering.
    assert page.evaluate('ageText(0,18000)')=='18秒前'
    assert page.evaluate('ageText(null,18000)')==''
    assert page.evaluate('ageText(19000,18000)')=='时间偏差'
    assert page.evaluate('observation({source:"poll",id:"pi"},{version:1,updatedAt:new Date().toISOString(),sources:{pi:{state:"ready"}}},Date.now()).kind')=='检测'
    assert page.evaluate('observation({source:"hook",id:"codex"},{version:1,source:"codex",state:"tool",updatedAt:new Date().toISOString()},Date.now()).kind')=='事件'
    assert page.locator('[data-agent="codex"] .status').inner_text()=='最近任务活动'
    assert page.locator('[data-agent="codex"] .source').inner_text()=='Hook'
    assert page.locator('[data-agent="codex"] .age').inner_text().startswith('事件 ')
    assert page.locator('[data-agent="orca"] .age').inner_text().startswith('文件 ')
    assert page.locator('[data-agent="pi"] .age').inner_text().startswith('检测 ')
    assert page.locator('[data-agent="hermes"] .age').inner_text()=='未收到数据'
    assert page.evaluate('Array.from(document.querySelectorAll(".station")).every(n=>{let a=anchors.find(s=>s.slot===n.dataset.slot);return n.offsetTop+n.offsetHeight<a.screen[1]})')
    # P1/P2: truthful optional details, local time grading and motion boundaries.
    assert page.evaluate('toolDetail("tool","apply_patch")')=='修改文件'
    assert page.evaluate('toolDetail("idle","apply_patch")') is None
    assert page.evaluate('toolDetail("tool","../private")') is None
    assert page.evaluate('cycleLook(0).brightness < cycleLook(12).brightness')
    assert page.evaluate('JSON.stringify(cycleLook(0))===JSON.stringify(cycleLook(24))')
    assert page.evaluate('easeMotion(-1)===0&&easeMotion(.5)===.5&&easeMotion(2)===1')
    assert page.evaluate('standbyPoint(anchors[7],"idle",true).x===1780&&standbyPoint(anchors[7],"idle",false).x!==1780')
    assert page.evaluate('readVisualOptions({ambient:false,dayCycle:false}).ambient===false')
    assert page.evaluate('(()=>{try{validateConfig({version:1,slots:[],ambient:"false"});return false}catch{return true}})()')
    page.evaluate('set(slots[0],{key:"tool",tool:"修改文件",kind:"事件",stamp:Date.now()})')
    assert page.locator('[data-agent="codex"] .status').inner_text()=='调用 · 修改文件'
    page.evaluate('set(slots[0],"working")')
    # The 1920/1920 seam corresponds to x=1086, which is between all anchor labels and actors.
    assert page.evaluate('anchors.every(a=>a.x+110<1086||a.x-110>1086)')
    # Actual canvas frames must change when a known agent is active.
    page.wait_for_timeout(150); a=page.evaluate('g.getImageData(550,195,140,100).data.reduce((n,v,i)=>(n+v*(i%13+1))>>>0,0)');page.wait_for_timeout(300);b=page.evaluate('g.getImageData(550,195,140,100).data.reduce((n,v,i)=>(n+v*(i%13+1))>>>0,0)');assert a!=b
    # Known round ending: independent walking layer transitions to standby.
    page.evaluate('set(slots[0],"idle")');state(page,'codex','idle','standby');assert page.evaluate('transition.has("upper-1")')
    page.evaluate('set(slots[0],"unknown")');state(page,'codex','unknown','absent');assert not page.evaluate('transition.has("upper-1")')
    assert page.evaluate('(()=>{try{validateConfig({version:1,slots:[{slot:"upper-3",id:"codex"}]});return false}catch{return true}})()')
    assert page.evaluate('(()=>{try{validateConfig({version:1,slots:[{slot:"upper-3",id:"../secret"}]});return false}catch{return true}})()')
    # FPS config and deterministic scheduler across common refresh rates.
    assert page.evaluate('animationFps') == 30
    assert page.evaluate('[12,30,60].every(fps=>validateFps({fps})===fps)')
    assert page.evaluate('(()=>{try{validateConfig({version:1,slots:[],fps:25});return false}catch{return true}})()')
    assert page.evaluate('(()=>{try{validateConfig({version:1,slots:[],fps:"60"});return false}catch{return true}})()')
    assert page.evaluate('''()=>{for(const hz of [60,120,144])for(const fps of [2,12,30,60]){nextFrame=null;lastRate=0;let count=0;for(let n=0;n<hz*10;n++)if(frameDue(n*1000/hz,fps))count++;if(Math.abs(count-fps*10)>1){nextFrame=null;return false}}nextFrame=null;lastRate=0;const ok=frameDue(0,30)&&frameDue(100000,30)&&!frameDue(100001,30);nextFrame=null;return ok}''')
    # Reload actual renderer with a configured probe and disabled workbench.
    config={'version':1,'fps':60,'slots':[{'slot':'upper-3','id':'myagent','name':'My Agent','source':'probe'},{'slot':'lower-3','enabled':False}]}
    f2=fixture.replace('</script>',f'window.__rows["agenttown-config.json"]={json.dumps(config)};window.__rows["probe-agents.json"]={{version:1,updatedAt:__now,sources:{{myagent:{{state:"working",stamp:__now}}}}}};</script>')
    page2=browser.new_page(viewport={'width':3840,'height':1080});page2.on('pageerror',lambda e: errors.append(str(e)));page2.set_content(html.replace('<head>','<head>'+f2,1));page2.wait_for_function('document.querySelector(\'[data-agent="myagent"]\')?.dataset.state==="recent"');state(page2,'myagent','recent','observed');assert page2.locator('[data-agent="workbuddy"]').is_hidden();bounds(page2);assert page2.evaluate('animationFps')==60
    # Capture a rich but clearly fixture-only visual, no fake real Agent states.
    page.evaluate('window.__rows["hermes.json"]={version:1,source:"hermes",state:"ready",updatedAt:new Date().toISOString()};window.__rows["workbuddy.json"]={version:1,source:"workbuddy",state:"tool",updatedAt:new Date().toISOString()};window.__rows["agents.json"].sources.dsh={state:"working",stamp:new Date().toISOString()};window.__rows["codex.json"].state="working"')
    page.wait_for_function('document.querySelector(\'[data-agent="workbuddy"]\').dataset.state==="tool"');page.wait_for_timeout(300);page.evaluate('document.getElementById("mode").textContent="浏览器测试夹具 · 非真实 Agent 数据"');
    if os.environ.get('CAPTURE_PREVIEW'): page.screenshot(path=os.environ['CAPTURE_PREVIEW'])
    page.set_viewport_size({'width':1920,'height':1080});page.wait_for_timeout(150);bounds(page)
    assert not errors, errors
    print('PASS: embedded 3 assets; 8 desks; status modes; expiry; animated frames; walking transition; config validation; probe mapping; disabled desk; 3840/1920 bounds; no JS errors')
    browser.close()

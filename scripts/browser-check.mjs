import {spawn} from 'node:child_process';import {writeFile,mkdir} from 'node:fs/promises';import assert from 'node:assert/strict';
const chrome=spawn('/run/media/system/Games/Applications/Chrome/app/opt/google/chrome/chrome',['--headless','--no-sandbox','--disable-gpu','--disable-dev-shm-usage','--remote-debugging-port=9431','--user-data-dir='+process.cwd()+'/.preview-browser','about:blank'],{stdio:'ignore'});
let socket;const sleep=ms=>new Promise(r=>setTimeout(r,ms));
try{
 let target;for(let i=0;i<40;i++){try{target=await(await fetch('http://127.0.0.1:9431/json/new?http://127.0.0.1:4317/',{method:'PUT'})).json();break}catch{await sleep(250)}}assert.ok(target,'Browser started');
 socket=new WebSocket(target.webSocketDebuggerUrl);await new Promise((resolve,reject)=>{socket.addEventListener('open',resolve,{once:true});socket.addEventListener('error',reject,{once:true})});
 let counter=0;const callbacks=new Map(),errors=[];socket.addEventListener('message',event=>{const m=JSON.parse(event.data);if(m.id){const cb=callbacks.get(m.id);callbacks.delete(m.id);if(m.error)cb.reject(Error(m.error.message));else cb.resolve(m.result)}if(m.method==='Runtime.exceptionThrown')errors.push(m.params.exceptionDetails.text)});
 const call=(method,params={})=>new Promise((resolve,reject)=>{const id=++counter;callbacks.set(id,{resolve,reject});socket.send(JSON.stringify({id,method,params}))});
 const evaluate=async(expression)=>{const r=await call('Runtime.evaluate',{expression,awaitPromise:true,returnByValue:true});if(r.exceptionDetails)throw Error(r.exceptionDetails.text);return r.result.value};
 await call('Runtime.enable');await call('Page.enable');await call('Emulation.setDeviceMetricsOverride',{width:1440,height:1100,deviceScaleFactor:1,mobile:false});
 for(let i=0;i<40;i++){if(await evaluate('!!data'))break;await sleep(100)}assert.equal(await evaluate('!!data'),true);
 await evaluate("tab='home';render()");assert.ok((await evaluate('document.body.innerText')).includes('Little daily rituals'));
 if(await evaluate('data.state.food<100')){const old=await evaluate('data.state.bond');await evaluate("send('care',{kind:'feed'})");assert.equal(await evaluate('data.state.bond'),old+1);await sleep(850)}
 await evaluate("send('travel',{world:'meadow'})");await sleep(850);await evaluate("send('move',{dx:1,dy:0})");await sleep(850);
 const discovered=await evaluate("data.state.discoveries.includes('meadow:'+data.state.x+':'+data.state.y)");if(!discovered){await evaluate("send('gather',{})");await sleep(850)}
 assert.equal(await evaluate('data.state.world'),'meadow');assert.equal(await evaluate("data.state.discoveries.includes('meadow:'+data.state.x+':'+data.state.y)"),true);
 await evaluate("tab='wardrobe';render()");assert.ok((await evaluate('document.body.innerText')).includes('Little wardrobe & home shop'));
 await evaluate("tab='journal';render()");assert.ok((await evaluate('document.body.innerText')).includes('ChatGPT dot’s handle'));
 await evaluate("tab='home';render()");await mkdir('screenshots',{recursive:true});let shot=await call('Page.captureScreenshot',{format:'png',captureBeyondViewport:false});await writeFile('screenshots/home-desktop.png',Buffer.from(shot.data,'base64'));
 await call('Emulation.setDeviceMetricsOverride',{width:390,height:900,deviceScaleFactor:1,mobile:true});await evaluate('render()');await sleep(200);assert.equal(await evaluate('document.documentElement.scrollWidth<=innerWidth'),true);shot=await call('Page.captureScreenshot',{format:'png',captureBeyondViewport:false});await writeFile('screenshots/home-mobile.png',Buffer.from(shot.data,'base64'));
 assert.equal(errors.length,0,errors.join('\n'));console.log('Browser checks passed: care save, world travel, gathering, wardrobe, journal, desktop/mobile rendering; no runtime exceptions.');
}finally{socket?.close();chrome.kill('SIGTERM')}

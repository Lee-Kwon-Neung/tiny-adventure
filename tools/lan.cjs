const fs=require('fs')
const path='build/index.html'
const raw=fs.readFileSync(path,'utf8')
const marker='if (missing.length !== 0) {'
if(!raw.includes(marker)||!raw.includes('const GODOT_THREADS_ENABLED = false;'))throw Error('Check the single-thread Godot template')
const local=`// Single-threaded LAN demo uses no login, worklets or sensitive APIs.
 if(location.protocol==='http:' && /^192[.]168[.]\\d+[.]\\d+$/.test(location.hostname) && !GODOT_THREADS_ENABLED){
   const secure=missing.findIndex(x=>x.startsWith('Secure Context -'))
   if(secure>=0) missing.splice(secure,1)
 }
 `
fs.writeFileSync(path,raw.replace(marker,local+marker))
// 녹화 기능이 게임 소리를 함께 담도록, 스피커로 가는 소리를 한 갈래 더 뽑아 둔다(game/recorder.gd).
const tap='<script>\n(function(){const A=window.AudioNode;if(!A||!window.MediaStreamAudioDestinationNode)return;const old=A.prototype.connect;'+
'A.prototype.connect=function(to,...rest){try{if(window.AudioDestinationNode&&to instanceof AudioDestinationNode&&to.context.createMediaStreamDestination){'+
'if(!window.tinyTap||tinyTap.ctx!==to.context)window.tinyTap={ctx:to.context,dest:to.context.createMediaStreamDestination()};old.call(this,tinyTap.dest)}}catch(e){}return old.call(this,to,...rest)}})();\n</script>\n'
const js='build/index.js',src=fs.readFileSync(js,'utf8')
const worklet='GodotAudio.audioPositionWorkletPromise=ctx.audioWorklet.addModule(path)'
if(!src.includes(worklet))throw Error('Unexpected audio driver')
fs.writeFileSync(js,src.replace(worklet,'if(ctx.audioWorklet){'+worklet+'}'))

// Version network requests only. Godot mounts the pack at its original path.
const digest=file=>require('node:crypto').createHash('sha256').update(fs.readFileSync('build/'+file)).digest('hex').slice(0,16)
const versions={'index.pck':digest('index.pck'),'index.wasm':digest('index.wasm')}
const compiled=fs.readFileSync(js,'utf8')
const target='return fetch(file).then(function (response) {'
if(!compiled.includes(target)||!raw.includes('src="index.js"'))throw Error('Godot loader changed. Review resource versioning.')
const replacement='const tinyVersions='+JSON.stringify(versions)+';\n'+
 'const tag=tinyVersions[file];\n'+
 'return fetch(tag ? file+"?v="+tag : file,{cache:"no-cache"}).then(function (response) {'
fs.writeFileSync(js,compiled.replace(target,replacement))
const html=fs.readFileSync(path,'utf8')
const rev=digest('index.js')
const boot='<script>\n'+
 'const tinyBuild="'+rev+'";\n'+
 'window.addEventListener("pageshow",async function(){try{\n'+
 'const res=await fetch(location.pathname,{cache:"no-store"});if(!res.ok)return;\n'+
 'const next=(await res.text()).match(/const tinyBuild="([a-f0-9]{16})"/);\n'+
 'if(next && next[1]!==tinyBuild){const url=new URL(location.href);if(url.searchParams.get("build")!==next[1]){url.searchParams.set("build",next[1]);location.replace(url)}}\n'+
 '}catch{ /* The current build can still run offline. */ }});\n</script>\n'
fs.writeFileSync(path,html.replace('<script src="index.js"></script>',tap+boot+'<script src="index.js?v='+rev+'"></script>'))

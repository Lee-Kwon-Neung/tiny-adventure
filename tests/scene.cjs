const {chromium}=require('playwright');
(async()=>{const b=await chromium.launch({channel:'chrome',args:['--enable-unsafe-swiftshader','--autoplay-policy=no-user-gesture-required']});try{
const mobile=process.argv[2]==='phone'
const p=await b.newPage({viewport:mobile?{width:390,height:844}:{width:1080,height:700},hasTouch:mobile})
p.on('pageerror',e=>console.log('error',e.message));p.on('console',m=>{if(['error','warning'].includes(m.type()))console.log(m.text().slice(0,155))})
const wait=ms=>p.waitForTimeout(ms),snap=async n=>{await wait(650);await p.screenshot({path:process.argv[3]+'/'+process.argv[2]+n+'.png'})}
await p.goto(process.env.TINY_URL||'http://localhost:8080/adventure/',{timeout:30000});await wait(3400);await snap('title')
if(mobile)await p.touchscreen.tap(281,460);else await p.keyboard.press('1')
await snap('walk')
if(mobile){await p.touchscreen.tap(287,765)}else{await p.keyboard.press('e')}
await snap('talk')
}finally{await b.close()}})()

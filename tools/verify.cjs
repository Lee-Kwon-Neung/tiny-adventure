// Tomcat can serve an older resource briefly after an atomic rename.
const fs=require('node:fs'),crypto=require('node:crypto')
const base='http://127.0.0.1:8080/adventure/'
const read=name=>fs.readFileSync('build/'+name)
const tag=name=>crypto.createHash('sha256').update(read(name)).digest('hex').slice(0,16)
async function verify(){
 const rev=tag('index.js')
 const list=['index.html','index.js','index.pck','index.wasm']
 let pending=''
 const end=Date.now()+20000
 for (const file of list){
  pending=file
  const route=file==='index.html'?'':file+'?v='+tag(file)
  const local=read(file)
  while(Date.now()<end){
   try{
    const response=await fetch(base+route,{cache:'no-store',redirect:'error',signal:AbortSignal.timeout(5000)})
    if(response.ok && local.equals(Buffer.from(await response.arrayBuffer()))){pending='';break}
   }catch{}
   await new Promise(r=>setTimeout(r,800))
  }
  if(pending)throw Error('파일 복사 후 실제 웹 응답 확인 실패 — '+pending+' / Tomcat 8080 상태 확인')
 }
 console.log('서버 응답 일치 '+base+'?build='+rev)
}
verify().catch(e=>{console.error(e.message);process.exitCode=1})

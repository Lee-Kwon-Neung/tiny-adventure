'use strict'
const fs=require('node:fs'),path=require('node:path'),{spawnSync}=require('node:child_process')
const root=path.resolve(__dirname,'..'),studio=path.join(require('os').homedir(),'Documents/Codex/DuoStudio')
process.chdir(root)
const live='C:/Program Files/Apache Software Foundation/Tomcat 10.1/webapps/adventure'
const godot=path.join(studio,'Godot/Godot_v4.5.1-stable_win64_console.exe')
const repo='https://github.com/Lee-Kwon-Neung/tiny-adventure.git'
const op=process.argv[2],log=console.log,fail=m=>{throw Error(m)}
process.env.GH_CONFIG_DIR=path.join(studio,'GitHub/profile')
for(const k of Object.keys(process.env))if(/^GIT_|^GH_TOKEN$|^GITHUB_TOKEN$/.test(k))delete process.env[k]
function run(cmd,args,extra={},show=false){
 const r=spawnSync(cmd,args,{encoding:'utf8',env:{...process.env,GIT_TERMINAL_PROMPT:'0',...extra},windowsHide:true,maxBuffer:16e6})
 if(show&&r.stdout)log(r.stdout.slice(-440))
 if(r.status!==0||r.error||cmd===godot&&/^(SCRIPT )?ERROR:/m.test(r.stderr+r.stdout))fail((r.stderr||r.error?.message||r.stdout||'실행 실패').slice(-900))
 return r.stdout.trimEnd()
}
const git=(...a)=>run('git',['-c','core.hooksPath=.git/no-hooks','-c','credential.helper=','-c','http.followRedirects=false',...a])
const status=()=>git('status','--porcelain','--untracked-files=all')
const head=()=>git('rev-parse','HEAD')
// 공개 저장소는 로그인 없이 읽고, 비공개면 이 PC에 저장된 GitHub 로그인을 사용한다.
let auth=null
const remote=(...a)=>run('git',['-c','core.hooksPath=.git/no-hooks','-c','credential.helper=','-c','http.followRedirects=false',...a],auth||{})
function login(){
 if(auth)return
 try{
  vault(true)
  const token=run('gh',['auth','token','--hostname','github.com'])
  auth={GIT_CONFIG_COUNT:'1',GIT_CONFIG_KEY_0:'http.https://github.com/.extraheader',GIT_CONFIG_VALUE_0:'Authorization: Basic '+Buffer.from('x-access-token:'+token).toString('base64')}
 }finally{vault(false)}
}
function remoteTip(){
 const ask=()=>remote('ls-remote','--heads','origin','refs/heads/main').split(/\s/)[0]
 try{return {tip:ask(),open:true}}catch{}
 log('로그인 없이 읽을 수 없어 저장된 GitHub 로그인으로 확인합니다.')
 login()
 return {tip:ask(),open:false}
}
// 다른 AI가 같은 파일을 PC와 GitHub에 각각 넣은 경우. 파일은 건드리지 않고 기록만 앞으로 옮긴다.
function adopt(tip){
 const old=head()
 if(git('merge-base',old,tip)!==old)return false
 const index={GIT_INDEX_FILE:path.resolve('.git/tiny.index')}
 try{
  run('git',['read-tree',tip],index)
  run('git',['add','-A','--','.'],index)
  if(run('git',['write-tree'],index)!==git('rev-parse',tip+'^{tree}'))return false
 }finally{fs.rmSync(index.GIT_INDEX_FILE,{force:true})}
 git('update-ref','refs/heads/main',tip,old)
 git('read-tree',tip)
 return true
}
function rebuild(){
 try{build()}catch(e){fail(e.message+'\n소스는 이미 바뀌었지만 빌드 또는 Tomcat 확인에 실패했습니다. Tomcat 실행 상태를 확인하고 apply.bat를 다시 실행하세요. 이전 게임으로 돌아가려면 rollback.bat를 실행하세요.')}
}
function ask(s){
 log(s)
 let b=Buffer.alloc(1),v=''
 while(fs.readSync(0,b,0,1,null)&&b[0]!==10)v+=b.toString()
 return v.trim()
}
// push --yes: 소유자가 맡긴 AI가 입력 없이 올릴 때 쓴다. 파일 검사는 그대로 거친다.
const auto=op==='push'&&process.argv[3]==='--yes'
function confirm(s){if(auto)return log(s+'  자동 진행');if(ask(s+'  YES 입력')!=='YES')fail('취소했습니다.')}
function audit(n,b){
 if(!/^(?:\.gitignore|\.gitattributes|[A-Z_]+\.md|(?:check|push|pull|rollback|apply)\.bat|tests\/route\.gd|(?:tools|tests)\/[\w-]+\.cjs|tools\/(?:art|cast|scene|music|sfx)\.py|game\/(?:[\w-]+\/)*[\w.-]+\.(?:gd|uid|tscn|tres|godot|cfg|import|png|svg|wav|ogg|ttf|txt))$/.test(n)||n.includes('..')||n.includes('/.'))fail('허용 경로 확인 '+n)
 if(b.length>25*1024*1024)fail('대형 파일 검토 '+n)
 if(/gh[pousr]_[A-Za-z0-9]{24,}|github_pat_[\w]{20,}|-----BEGIN [A-Z ]*PRIVATE KEY|[A-Z]:[\\/]Users[\\/]|(?:password|secret|api_key|access_token)\s*[:=]\s*['"][^'"]+['"]|jdbc:\w+:\/\//i.test(b.toString()))fail('민감정보 검토 '+n)
}
const paths=()=>git('ls-files','-z','--cached','--others','--exclude-standard').split('\0').filter(Boolean)
function inspect(){
 for(const n of paths())if(fs.existsSync(n)){
  if(!fs.lstatSync(n).isFile()||fs.realpathSync(n)!==path.resolve(n))fail('파일 링크 확인 '+n)
  audit(n,fs.readFileSync(n))
 }
 log(status()||'작업 폴더 깨끗함')
 log('업로드 제외: build, .godot, 로컬 설정, 로그 제외. 개인 정보 및 이미지 직접 확인 필요.')
}
function history(rev){
 const seen=new Set()
 for(const h of git('rev-list',rev).split('\n').filter(Boolean)){
  for(const item of git('ls-tree','-rz',h).split('\0').filter(Boolean)){
   const [info,n]=item.split('\t'),[mode,type,id]=info.split(' ')
   if(!/^100(644|755)$/.test(mode)||type!=='blob')fail('특수 파일 차단')
   audit(n,Buffer.alloc(0))
   if(!seen.has(id)){
    if(+git('cat-file','-s',id)>25*1024*1024)fail('대형 파일 '+n)
    if(!/\.(ttf|wav|png|ogg)$/.test(n))audit(n,Buffer.from(git('cat-file','blob',id)))
    seen.add(id)
   }
  }
 }
}
function build(){
 fs.mkdirSync('build',{recursive:true})
 const out=path.resolve('build/index.html')
 const gd=(...args)=>run(godot,['--headless','--log-file',path.resolve('build/engine.log'),'--path',path.resolve('game'),...args],{},true)
 gd('--import')
 gd('--quit-after','3')
 gd('--export-release','Web',out)
 run(process.execPath,['tools/lan.cjs'])
 const files=['index.js','index.audio.position.worklet.js','index.audio.worklet.js','index.pck','index.wasm','index.png','index.html']
 fs.mkdirSync(live,{recursive:true})
 const backup=path.resolve('.git','deploy-backups',String(Date.now()))
 fs.mkdirSync(backup,{recursive:true})
 const done=[]
 try{
  for(const n of files){
   const f=path.join(live,n),src='build/'+n,old=path.join(backup,n)
   if(fs.existsSync(f))fs.copyFileSync(f,old)
   fs.copyFileSync(src,f+'.tiny.tmp',fs.constants.COPYFILE_EXCL)
   fs.renameSync(f+'.tiny.tmp',f);done.push(n)
  }
 }catch(e){
  for(const n of done.reverse())if(fs.existsSync(path.join(backup,n)))fs.copyFileSync(path.join(backup,n),path.join(live,n))
  throw e
 }
 log(run(process.execPath,['tools/verify.cjs']))
 log('Tomcat 반영 완료 · '+live)
}
function main(){
 if(git('branch','--show-current')!=='main'||git('remote','get-url','origin')!==repo||git('remote','get-url','--push','--all','origin')!==repo)fail('main 및 origin 확인')
 inspect()
 if(op==='check')return
 if(op==='apply')return build()
 if(git('diff','--cached','--name-only'))fail('스테이지된 파일 확인 필요')
 if(op==='rollback'){
  if(status())fail('로컬 변경 보호 중')
  // game과 tests만 되돌린다. 문서 이력과 동기화 도구는 최신 상태로 남긴다.
  const old=head(),part=h=>['game','tests'].map(d=>git('rev-parse',h+':'+d)).join()
  const now=part(old),list=[]
  for(const row of git('log','--format=%H%x09%cd%x09%s','--date=format:%m-%d %H:%M','-n','60').split('\n')){
   const [h,when,title]=row.split('\t')
   let key;try{key=part(h)}catch{continue}
   if(key!==now&&!list.some(x=>x.key===key))list.push({h,when,title,key})
   if(list.length===9)break
  }
  if(!list.length)fail('되돌릴 이전 게임 버전이 없습니다.')
  list.forEach((x,i)=>log(` ${i+1}. ${x.when}  ${x.h.slice(0,7)}  ${x.title}`))
  const pick=ask('되돌릴 버전 번호 입력 (그냥 Enter는 취소)')
  if(!/^[1-9]$/.test(pick)||!list[pick-1])fail('취소했습니다.')
  const to=list[pick-1].h
  log(git('diff','--stat',old,to,'--','game','tests'))
  confirm('위 게임 버전으로 복구 커밋을 만들까요? 문서와 도구는 유지합니다.')
  if(status()||old!==head())fail('변경 감지')
  const index={GIT_INDEX_FILE:path.resolve('.git/tiny.index')}
  let tree
  try{
   run('git',['read-tree',old],index)
   run('git',['rm','-r','-q','--cached','--','game','tests'],index)
   for(const d of ['game','tests'])run('git',['read-tree','--prefix='+d+'/',to+':'+d],index)
   tree=run('git',['write-tree'],index)
  }finally{fs.rmSync(index.GIT_INDEX_FILE,{force:true})}
  const recovery=git('commit-tree',tree,'-p',old,'-m','Restore game to '+to.slice(0,7))
  git('merge','--ff-only',recovery)
  return rebuild()
 }
 if(!['pull','push'].includes(op))fail('명령 확인')
 const {tip,open}=remoteTip()
 if(tip)remote('fetch','--no-tags','origin','refs/heads/main:refs/remotes/origin/main')
 if(tip&&tip!==head()&&status()&&adopt(tip))return log('파일이 GitHub 최신과 같아 Git 기록만 맞췄습니다. '+tip.slice(0,9))
 if(op==='pull'){
  if(!tip)fail('아직 원격 main이 없습니다.')
  if(tip===head())return log('이미 최신입니다. 로컬 수정은 유지됩니다.')
  if(status())fail('로컬 변경이 있습니다. 덮어쓰지 않습니다.')
  const old=head()
  if(git('merge-base',old,tip)!==old)fail('분기 확인 필요')
  history(old+'..'+tip)
  log(git('log','--oneline',old+'..'+tip),git('diff','--stat',old,tip))
  confirm('도구와 게임 변경을 검토했나요? 반영하고 빌드합니다.')
  if(status()||old!==head())fail('작업 중 변경 감지')
  git('merge','--ff-only',tip)
  return rebuild()
 }
 if(tip&&git('merge-base',tip,head())!==tip)fail('원격이 앞서거나 분기되었습니다. 양쪽 변경을 확인하세요.')
 if(status()){
  const st=status()
  confirm('검토한 파일을 로컬 커밋으로 만들까요?')
  inspect()
  if(st!==status())fail('작업 중 변경 감지')
  git('add','-A','--','.')
  git('commit','-m','Tiny Adventure '+new Date().toISOString().slice(0,16))
 }
 const h=head()
 if(tip===h)return log('이미 최신입니다.')
 const range=tip?tip+'..'+h:h
 history(range)
 log(git('log','--oneline',range))
 log(tip?git('diff','--stat',tip,h):git('ls-tree','--name-only','-r',h))
 confirm(open?'[공개 저장소] 누구나 볼 수 있습니다. 업로드할까요?':'[비공개 저장소] 업로드할까요?')
 if(h!==head()||status())fail('변경 감지')
 login()
 remote('push','origin',h+':refs/heads/main')
 if(!remote('ls-remote','origin','refs/heads/main').startsWith(h))fail('원격 재확인 필요')
 git('branch','--set-upstream-to=origin/main','main')
 log('업로드 확인 '+h.slice(0,9))
}

function vault(open){
 const script=`
 $ErrorActionPreference='Stop'
 Add-Type -AssemblyName System.Security
 $f=Join-Path $env:GH_CONFIG_DIR 'hosts.yml'
 $v=Join-Path $env:GH_CONFIG_DIR 'auth.dpapi'
 if($env:DUO_OPEN -eq '1'){
   if((Test-Path -LiteralPath $v) -and !(Test-Path -LiteralPath $f)){
     $b=[Security.Cryptography.ProtectedData]::Unprotect([IO.File]::ReadAllBytes($v),$null,'CurrentUser')
     [IO.File]::WriteAllBytes($f,$b)
   }
 }elseif(Test-Path -LiteralPath $f){
   $b=[IO.File]::ReadAllBytes($f)
   if(!$b.Length){throw 'empty'}
   $tmp=$v+'.new'
   [IO.File]::WriteAllBytes($tmp,[Security.Cryptography.ProtectedData]::Protect($b,$null,'CurrentUser'))
   $c=[Security.Cryptography.ProtectedData]::Unprotect([IO.File]::ReadAllBytes($tmp),$null,'CurrentUser')
   if([Convert]::ToBase64String($b) -cne [Convert]::ToBase64String($c)){throw 'verify'}
   if(Test-Path -LiteralPath $v){[IO.File]::Replace($tmp,$v,$v+'.bak')}else{[IO.File]::Move($tmp,$v)}
   Remove-Item -LiteralPath $f
 }`
 const r=spawnSync('powershell.exe',['-NoProfile','-NonInteractive','-Command',script],{windowsHide:true,env:{...process.env,DUO_OPEN:open?'1':'0'}})
 if(r.status!==0)fail('GitHub 인증 파일 보호 처리 실패. profile 폴더를 확인하세요.')
}


const lock='.git/tiny.lock'
let locked=false
function acquire(){
 // 창을 그냥 닫아 남은 잠금은 해당 프로세스가 없을 때만 정리한다.
 if(fs.existsSync(lock)){
  let pid=0,alive=false
  try{pid=+fs.readFileSync(lock+'/pid','utf8')}catch{}
  try{if(pid)process.kill(pid,0),alive=true}catch(e){alive=e.code==='EPERM'}
  if(alive)fail('다른 배치 창이 실행 중입니다. 그 창을 먼저 끝내세요.')
  fs.rmSync(lock,{recursive:true})
 }
 fs.mkdirSync(lock);locked=true
 fs.writeFileSync(lock+'/pid',String(process.pid))
}
try{acquire();main()}catch(e){console.error(e.message);process.exitCode=1}finally{if(locked)fs.rmSync(lock,{recursive:true,force:true})}

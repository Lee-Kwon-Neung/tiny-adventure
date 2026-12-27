extends RefCounted
# 영상 녹화. 웹 페이지에서만 된다. 게임 화면을 세로(9:16) 또는 그대로 따로 옮겨 그려 소리와 함께 담고, 멈추면 미리 보고 저장한다.
# 소리는 tools/lan.cjs가 index.html에 넣는 tinyTap에서 가져온다. 녹화 막대와 저장 창은 페이지 위의 HTML이라 영상에 찍히지 않는다.
const LIMIT=90
const JS="""(function(){ if(window.tinyRec) return; const R=window.tinyRec={on:false};
const el=(t,css,txt)=>{const e=document.createElement(t); e.style.cssText=css; if(txt)e.textContent=txt; return e};
const font="font-family:'Apple SD Gothic Neo','Malgun Gothic',sans-serif;font-weight:700;";
const btn=(txt,bg,fg)=>el('button',font+'font-size:17px;color:'+(fg||'#fffaf0')+';background:'+bg+';border:3px solid #382838;border-radius:18px;padding:12px 18px;min-height:50px;cursor:pointer;flex:1 1 120px;word-break:keep-all;text-align:center;text-decoration:none;box-sizing:border-box',txt);
const layer=el('div','position:fixed;inset:0;z-index:40;pointer-events:none;display:none;user-select:none;-webkit-user-select:none');
const shade=[0,1].map(i=>el('div','position:absolute;top:0;bottom:0;'+(i?'right':'left')+':0;background:rgba(25,18,30,.55)'));
const bar=el('button',font+'position:absolute;left:50%;transform:translateX(-50%);bottom:max(18px,env(safe-area-inset-bottom));pointer-events:auto;font-size:17px;color:#fffaf0;background:#b34f4a;border:3px solid #382838;border-radius:26px;padding:11px 20px;min-height:50px;cursor:pointer;white-space:nowrap');
layer.append(shade[0],shade[1],bar);
const sheet=el('div',font+'position:fixed;inset:0;z-index:41;display:none;background:rgba(34,25,44,.78);align-items:center;justify-content:center;padding:14px;box-sizing:border-box');
document.body.append(layer,sheet);
for(const box of [bar,sheet]) for(const n of ['pointerdown','pointerup','mousedown','mouseup','touchstart','touchend','touchmove','click','keydown','wheel']) box.addEventListener(n,e=>e.stopPropagation(),{passive:true});
const canvas=()=>document.querySelector('canvas');
const focus=()=>{const c=canvas(); if(c)c.focus()};
const close=()=>{sheet.style.display='none'; sheet.textContent=''; if(R.url){URL.revokeObjectURL(R.url);R.url=null} if(window.tinyTap&&tinyTap.ctx.state==='suspended')tinyTap.ctx.resume(); R.busy=false; focus()};
const card=()=>{sheet.textContent=''; const c=el('div','background:#fff6dc;border:4px solid #382838;border-radius:22px;padding:16px;max-width:430px;width:100%;max-height:100%;overflow:auto;box-sizing:border-box;color:#382838;text-align:center'); sheet.append(c); sheet.style.display='flex'; return c};
const say=t=>{const c=card(); c.append(el('div','font-size:17px;line-height:1.5;margin:6px 0 14px',t)); const b=btn('알겠어','#6fa9c4'); b.onclick=close; const r=el('div','display:flex'); r.append(b); c.append(r)};
const kinds=['video/mp4;codecs=avc1.4D0028,mp4a.40.2','video/mp4;codecs=avc1.42E01F,mp4a.40.2','video/mp4;codecs=avc1.42E01E,mp4a.40.2','video/mp4;codecs=avc1.4D0028,opus','video/mp4;codecs=avc1.42E01E,opus','video/mp4','video/webm;codecs=vp9,opus','video/webm;codecs=vp8,opus','video/webm'];
R.ask=()=>{ if(R.on)return R.stop(); if(R.busy)return; R.busy=true;
 if(!window.MediaRecorder||!HTMLCanvasElement.prototype.captureStream)return say('이 브라우저는 영상 녹화를 못 해요. 크롬이나 사파리 최신 버전으로 열어 주세요.');
 const c=canvas(); if(c.width<=c.height)return R.start(true);
 const k=card(); k.append(el('div','font-size:20px;margin:4px 0 12px','어떤 모양으로 찍을까?')); const r=el('div','display:flex;gap:8px;flex-wrap:wrap');
 const a=btn('세로 영상 (릴스, 쇼츠)','#b34f4a'), b=btn('화면 그대로','#6fa9c4'), x=btn('안 찍을래','#8a7686'); a.onclick=()=>{sheet.style.display='none';R.start(true)}; b.onclick=()=>{sheet.style.display='none';R.start(false)}; x.onclick=close; for(const q of [a,b,x])q.style.flexBasis='100%'; r.append(a,b,x); k.append(r) };
R.size=()=>{ const c=canvas(), w=c.width, h=c.height; if(!R.tall)return [0,0,w,h]; let cw=Math.min(w,h*9/16), ch=cw*16/9; if(ch>h){ch=h;cw=ch*9/16} return [(w-cw)/2,(h-ch)/2,cw,ch] };
R.guide=()=>{ const c=canvas(), k=c.clientWidth/c.width, s=R.size(); for(const q of shade){q.style.width=Math.max(0,s[0]*k)+'px'} };
R.start=tall=>{ try{ R.tall=tall; const s=R.size(); let H=Math.min(tall?1920:1080,Math.round(s[3])), W=H*s[2]/s[3]; if(tall){H=H>=1500?1920:1280; W=H*9/16} W=Math.round(W/2)*2; H=Math.round(H/2)*2;
 const o=R.out=document.createElement('canvas'); o.width=W; o.height=H; R.pen=o.getContext('2d',{alpha:false}); R.pen.imageSmoothingQuality='high'; R.last=0; R.frames=0;
 const stream=o.captureStream(30); if(window.tinyTap) for(const t of tinyTap.dest.stream.getAudioTracks()) stream.addTrack(t.clone()); R.stream=stream;
 R.kind=kinds.find(k=>MediaRecorder.isTypeSupported(k))||''; const rec=R.rec=new MediaRecorder(stream,Object.assign({videoBitsPerSecond:H>1500?12e6:8e6,audioBitsPerSecond:160000},R.kind?{mimeType:R.kind}:{})); const parts=[];
 rec.ondataavailable=e=>{if(e.data&&e.data.size)parts.push(e.data)}; rec.onstop=()=>{ for(const t of stream.getTracks())t.stop(); R.done(new Blob(parts,{type:(rec.mimeType||R.kind||'video/webm').split(';')[0]})) }; rec.onerror=()=>R.stop();
 rec.start(1000); R.on=true; R.t0=performance.now(); R.guide(); layer.style.display='block'; tick(); focus(); }catch(e){ R.on=false; layer.style.display='none'; say('녹화를 시작하지 못했어요. 페이지를 새로 고친 뒤 다시 눌러 주세요.') } };
const tick=()=>{ if(!R.on)return; const s=Math.floor((performance.now()-R.t0)/1000); bar.textContent='\\u25A0  '+Math.floor(s/60)+':'+String(s%60).padStart(2,'0')+'   그만 찍기'; if(s>=LIMIT_)R.stop() };
setInterval(tick,250);
R.frame=()=>{ if(!R.on)return; const t=performance.now(); if(t-R.last<30)return; R.last=t; const s=R.size(); R.pen.drawImage(canvas(),s[0],s[1],s[2],s[3],0,0,R.out.width,R.out.height); R.frames++ };
bar.onclick=()=>R.stop();
R.stop=()=>{ if(!R.on)return; R.on=false; layer.style.display='none'; try{R.rec.stop()}catch(e){R.busy=false} };
R.done=blob=>{ if(!blob.size||!R.frames)return say('찍힌 것이 없어요. 한 번 더 해 볼까?'); if(window.tinyTap&&tinyTap.ctx.state==='running')tinyTap.ctx.suspend();
 const mp4=blob.type.includes('mp4'), d=new Date(), p=n=>String(n).padStart(2,'0'), name='타이니어드벤쳐_'+d.getFullYear()+p(d.getMonth()+1)+p(d.getDate())+'_'+p(d.getHours())+p(d.getMinutes())+p(d.getSeconds())+(mp4?'.mp4':'.webm'); R.name=name; R.blob=blob;
 const c=card(), v=el('video','width:100%;max-height:56vh;background:#191316;border:3px solid #382838;border-radius:14px;box-sizing:border-box'); R.url=URL.createObjectURL(blob); v.src=R.url; v.controls=true; v.loop=true; v.playsInline=true; v.muted=true; v.autoplay=true;
 c.append(el('div','font-size:20px;margin:0 0 10px','다 찍었다!'),v); if(!mp4)c.append(el('div','font-size:13px;line-height:1.4;margin-top:8px','이 브라우저는 webm으로 저장돼요. 인스타에 올리려면 크롬이나 사파리 최신 버전에서 찍어 주세요.'));
 const r=el('div','display:flex;gap:8px;flex-wrap:wrap;margin-top:12px'), a=btn('저장','#b34f4a'), x=btn('닫기','#8a7686'); a.onclick=()=>{ const l=document.createElement('a'); l.href=R.url; l.download=name; document.body.append(l); l.click(); l.remove(); a.textContent='저장했어' }; x.onclick=close; r.append(a);
 try{ const f=new File([blob],name,{type:blob.type}); if(navigator.canShare&&navigator.canShare({files:[f]})){ const s=btn('공유','#6fa9c4'); s.onclick=()=>navigator.share({files:[f]}).catch(()=>{}); r.append(s) } }catch(e){}
 r.append(x); c.append(r) };
document.addEventListener('visibilitychange',()=>{if(document.hidden)R.stop()}); addEventListener('resize',()=>{if(R.on)R.guide()}); })()"""
var game
var web=OS.has_feature("web")
var on=false
var js=null

func setup(g):
	game=g
	if not web: return
	JavaScriptBridge.eval(JS.replace("LIMIT_",str(LIMIT)),true)
	js=JavaScriptBridge.get_interface("tinyRec")
	RenderingServer.frame_post_draw.connect(frame)

func toggle():
	if js==null:
		game.notice("녹화는 웹에서 열었을 때만 돼요")
		return
	js.ask()

func update():
	if js==null: return
	if js.on and not on: game.quiet=6.
	on=js.on

# 다 그린 바로 그때 옮겨 그려야 화면이 비지 않는다.
func frame():
	if on: js.frame()

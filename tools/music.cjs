// BGM/종소리 생성: 44100Hz 스테레오 WAV를 만들고, 게임에는 OGG Vorbis로 변환해 넣는다.
// 변환: ffmpeg -i game/walk.wav -c:a libvorbis -q:a 6 game/walk.ogg (bell도 동일)
// 예전 22050Hz 모노 + QOA 압축은 고음이 뭉개져서 바꿈 (0.3.2).
const fs=require('fs'), sr=44100,beat=.42,n=Math.round(64*beat*sr);
let L=new Float32Array(n),R=new Float32Array(n);
function play(note,at,gain,decay,pan=0){
 const gl=gain*Math.sqrt((1-pan)/2)*Math.SQRT2,gr=gain*Math.sqrt((1+pan)/2)*Math.SQRT2;
 for(let j=0;j<sr*2.4;j++){
 const t=j/sr,f=2*Math.PI*440*2**((note-69)/12)*t;
 const v=Math.min(t*80,1)*Math.exp(-decay*t)*(Math.sin(f)+.3*Math.sin(2.003*f)+.1*Math.sin(3.01*f));
 const i=(j+Math.round(at*beat*sr))%n; L[i]+=gl*v; R[i]+=gr*v;
 }}
let chords=[[48,55,59,64],[45,52,55,60],[41,48,52,57],[43,50,53,59],[40,47,55,59],[45,52,57,60],[38,45,53,60],[43,50,55,59]]
let tune=[[76,79,83,81],[79,76,72,71],[69,72,76,79],[74,71,69,67],[71,74,79,83],[84,81,76,72],[74,77,81,79],[74,71,72,74]]
chords.forEach((c,i)=>{for(let j=0;j<8;j++)play(c[[0,2,1,3,0,2,1,3][j]],8*i+j,.09,2.8,j%2?.45:-.45);tune[i].forEach((v,k)=>play(v,8*i+[0,1.5,3,5.5][k],.115,2.6))})
function writeWav(path,frames){
 let peak=0; for(let i=0;i<frames;i++)peak=Math.max(peak,Math.abs(L[i]),Math.abs(R[i]));
 const scale=.5/peak,b=Buffer.alloc(frames*4+44);
 b.write('RIFF');b.writeUInt32LE(b.length-8,4);b.write('WAVEfmt ',8);b.writeUInt32LE(16,16);b.writeUInt16LE(1,20);b.writeUInt16LE(2,22);b.writeUInt32LE(sr,24);b.writeUInt32LE(sr*4,28);b.writeUInt16LE(4,32);b.writeUInt16LE(16,34);b.write('data',36);b.writeUInt32LE(frames*4,40);
 for(let i=0;i<frames;i++){b.writeInt16LE(Math.round(L[i]*scale*32767),44+i*4);b.writeInt16LE(Math.round(R[i]*scale*32767),46+i*4)}
 fs.writeFileSync(path,b); console.log(path,'peak',peak.toFixed(3));
}
writeWav('game/walk.wav',n)
L.fill(0);R.fill(0);[76,79,83].forEach((v,i)=>play(v,i*.44,.17,4,i*.3-.3))
writeWav('game/bell.wav',Math.round(sr*2.5))

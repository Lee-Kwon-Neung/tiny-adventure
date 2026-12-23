const fs=require('fs'), sr=22050,beat=.42,n=Math.round(64*beat*sr),d=new Float32Array(n),b=Buffer.alloc(n*2+44);
function play(note,at,gain,decay){
 for(let j=0;j<sr*2.4;j++){
 const t=j/sr,f=2*Math.PI*440*2**((note-69)/12)*t;
 d[(j+Math.round(at*beat*sr))%n]+=gain*Math.min(t*80,1)*Math.exp(-decay*t)*(Math.sin(f)+.25*Math.sin(2.003*f)+.08*Math.sin(3.01*f))
 }}
let chords=[[48,55,59,64],[45,52,55,60],[41,48,52,57],[43,50,53,59],[40,47,55,59],[45,52,57,60],[38,45,53,60],[43,50,55,59]]
let tune=[[76,79,83,81],[79,76,72,71],[69,72,76,79],[74,71,69,67],[71,74,79,83],[84,81,76,72],[74,77,81,79],[74,71,72,74]]
chords.forEach((c,i)=>{for(let j=0;j<8;j++)play(c[[0,2,1,3,0,2,1,3][j]],8*i+j,.119,3.4);tune[i].forEach((v,k)=>play(v,8*i+[0,1.5,3,5.5][k],.115,2.6))})
b.write('RIFF');b.writeUInt32LE(b.length-8,4);b.write('WAVEfmt ',8);b.writeUInt32LE(16,16);b.writeUInt16LE(1,20);b.writeUInt16LE(1,22);b.writeUInt32LE(sr,24);b.writeUInt32LE(sr*2,28);b.writeUInt16LE(2,32);b.writeUInt16LE(16,34);b.write('data',36);b.writeUInt32LE(n*2,40);for(let i=0;i<n;i++)b.writeInt16LE(Math.round(d[i]*28000),44+i*2);fs.writeFileSync('game/walk.wav',b)
d.fill(0);[76,79,83].forEach((v,i)=>play(v,i*.44,.17,4))
const bell=b.subarray(0,sr*5+44);bell.writeUInt32LE(bell.length-8,4);bell.writeUInt32LE(bell.length-44,40)
for(let i=0;i<sr*2.5;i++)bell.writeInt16LE(Math.round(d[i]*27000),44+i*2)
fs.writeFileSync('game/bell.wav',bell)

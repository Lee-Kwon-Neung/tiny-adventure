// BGM/종소리 생성: 밝고 귀여운 칩튠 (0.3.3에서 완전히 새로 작곡).
// C장조 I-V-vi-IV 진행, 네모파 멜로디 + 삼각파 베이스 + 아르페지오 + 노이즈 퍼커션.
// 44100Hz 스테레오 WAV를 만들고, 게임에는 OGG Vorbis로 변환해 넣는다.
// 변환: ffmpeg -i game/walk.wav -c:a libvorbis -q:a 6 game/walk.ogg (bell도 동일, 변환 후 WAV 삭제)
const fs = require('fs'), sr = 44100;
const beat = 0.36;              // 4분음표 길이(초). 8분음표 = beat/2
const bars = 16, totalBeats = bars * 4;
const n = Math.round(totalBeats * beat * sr);
let L = new Float32Array(n), R = new Float32Array(n);
const freq = note => 440 * 2 ** ((note - 69) / 12);

function add(atBeat, durBeat, gain, pan, wave) {
  const start = Math.round(atBeat * beat * sr);
  const len = Math.round(durBeat * beat * sr);
  const gl = gain * Math.sqrt((1 - pan) / 2) * Math.SQRT2;
  const gr = gain * Math.sqrt((1 + pan) / 2) * Math.SQRT2;
  for (let j = 0; j < len; j++) {
    const t = j / sr, p = j / len;
    const env = Math.min(t * 300, 1) * (1 - p) ** 1.4;   // 짧은 어택, 부드러운 감쇠
    const v = env * wave(t);
    const i = (start + j) % n;
    L[i] += gl * v; R[i] += gr * v;
  }
}
// 네모파(듀티 25%) + 사인 기본음 살짝 섞어 귀 아프지 않게
const square = note => t => {
  const ph = (freq(note) * t) % 1;
  return (ph < 0.25 ? 0.55 : -0.18) + 0.35 * Math.sin(2 * Math.PI * freq(note) * t);
};
const tri = note => t => {
  const ph = (freq(note) * t) % 1;
  return (ph < 0.5 ? ph * 4 - 1 : 3 - ph * 4) * 0.9;
};
let seed = 12345;
const noise = () => { seed = (seed * 1103515245 + 12345) & 0x7fffffff; return seed / 0x40000000 - 1; };
const hat = t => noise() * Math.exp(-t * 260);
const snare = t => noise() * Math.exp(-t * 60) * 0.7;
const kick = t => Math.sin(2 * Math.PI * (120 - 70 * Math.min(t * 18, 1)) * t) * Math.exp(-t * 16);

// 코드: C G Am F / C G F G (밝은 장조 진행)
const chords = [
  [48, 52, 55], [43, 47, 50], [45, 48, 52], [41, 45, 48],
  [48, 52, 55], [43, 47, 50], [41, 45, 48], [43, 47, 50],
];
// 멜로디: 마디당 8분음표 8개, 펜타토닉 위주 귀여운 선율 (0 = 쉼표)
const melody = [
  [76, 79, 84, 79, 81, 79, 76, 74],
  [74, 79, 83, 79, 81, 83, 86, 83],
  [76, 81, 84, 81, 83, 81, 79, 76],
  [77, 81, 84, 81, 79, 81, 77, 76],
  [76, 79, 84, 88, 86, 84, 81, 79],
  [74, 79, 83, 86, 84, 83, 81, 83],
  [81, 84, 89, 88, 86, 84, 81, 77],
  [79, 83, 86, 83, 81, 79, 76, 0],
];
for (let rep = 0; rep < 2; rep++) {
  for (let bar = 0; bar < 8; bar++) {
    const b0 = (rep * 8 + bar) * 4;
    const ch = chords[bar];
    // 멜로디 (두 번째 반복은 한 옥타브 위 아르페지오로 살짝 변화, 멜로디는 그대로)
    melody[bar].forEach((note, k) => {
      if (note) add(b0 + k * 0.5, 0.46, 0.16, 0, square(note));
    });
    // 베이스: 삼각파, 근음-근음-5도-근음 통통 튀는 패턴
    const root = ch[0] - 12;
    [0, 0, 7, 0, 0, 0, 7, 12].forEach((iv, k) =>
      add(b0 + k * 0.5, 0.44, 0.20, 0, tri(root + iv)));
    // 아르페지오: 16분음표로 코드톤 오르내리기, 좌우 패닝
    const arpNotes = [ch[0] + 12, ch[1] + 12, ch[2] + 12, ch[1] + 12];
    for (let k = 0; k < 16; k++) {
      const note = arpNotes[k % 4] + (rep && k % 8 >= 4 ? 12 : 0);
      add(b0 + k * 0.25, 0.22, 0.045, k % 2 ? 0.5 : -0.5, square(note));
    }
    // 퍼커션: 킥 1·3박, 스네어 2·4박, 하이햇 엇박
    add(b0, 0.3, 0.30, 0, kick);
    add(b0 + 2, 0.3, 0.30, 0, kick);
    add(b0 + 1, 0.25, 0.10, 0, snare);
    add(b0 + 3, 0.25, 0.10, 0, snare);
    for (let k = 0; k < 8; k++) add(b0 + k * 0.5 + 0.25, 0.08, 0.035, 0.2, hat);
  }
}

function writeWav(path, frames) {
  let peak = 0;
  for (let i = 0; i < frames; i++) peak = Math.max(peak, Math.abs(L[i]), Math.abs(R[i]));
  const scale = 0.45 / peak, b = Buffer.alloc(frames * 4 + 44);
  b.write('RIFF'); b.writeUInt32LE(b.length - 8, 4); b.write('WAVEfmt ', 8);
  b.writeUInt32LE(16, 16); b.writeUInt16LE(1, 20); b.writeUInt16LE(2, 22);
  b.writeUInt32LE(sr, 24); b.writeUInt32LE(sr * 4, 28); b.writeUInt16LE(4, 32);
  b.writeUInt16LE(16, 34); b.write('data', 36); b.writeUInt32LE(frames * 4, 40);
  for (let i = 0; i < frames; i++) {
    b.writeInt16LE(Math.round(L[i] * scale * 32767), 44 + i * 4);
    b.writeInt16LE(Math.round(R[i] * scale * 32767), 46 + i * 4);
  }
  fs.writeFileSync(path, b); console.log(path, 'peak', peak.toFixed(3));
}
writeWav('game/walk.wav', n);
// 종소리: 귀여운 칩튠 아르페지오 C-E-G-C'
L.fill(0); R.fill(0);
[72, 76, 79, 84].forEach((note, i) => add(i * 0.42, 1.6, 0.20, i * 0.25 - 0.35, square(note)));
writeWav('game/bell.wav', Math.round(sr * 2.2));

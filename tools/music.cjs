// BGM/종소리 생성: 따뜻한 일상 애니메이션풍 생활 BGM (0.3.4에서 새로 작곡).
// 저작권 곡을 베끼지 않은 오리지널 곡. 부드러운 피아노 멜로디, 나일론 기타풍
// 아르페지오, 따뜻한 현악 패드, 둥근 베이스와 아주 가벼운 셰이커/브러시 리듬.
// 칩튠 네모파는 사용하지 않는다. 44100Hz 스테레오 WAV를 만들고 게임에는
// OGG Vorbis로 변환해 넣는다.
// 변환: ffmpeg -i game/walk.wav -c:a libvorbis -q:a 5 game/walk.ogg
//       ffmpeg -i game/bell.wav -c:a libvorbis -q:a 5 game/bell.ogg
// 변환 후 중간 WAV는 삭제한다.
const fs = require('fs'), sr = 44100;
const beat = 60 / 96;
const bars = 16, totalBeats = bars * 4;
const n = Math.round(totalBeats * beat * sr);
let L = new Float32Array(n), R = new Float32Array(n);
const freq = note => 440 * 2 ** ((note - 69) / 12);
const TAU = Math.PI * 2;

function add(atBeat, durBeat, gain, pan, wave) {
  const start = Math.round(atBeat * beat * sr);
  const len = Math.round(durBeat * beat * sr);
  const gl = gain * Math.cos((pan + 1) * Math.PI / 4);
  const gr = gain * Math.sin((pan + 1) * Math.PI / 4);
  for (let j = 0; j < len; j++) {
    const t = j / sr;
    const v = wave(t, len / sr);
    const i = ((start + j) % n + n) % n;
    L[i] += gl * v; R[i] += gr * v;
  }
}

const piano = note => (t, dur) => {
  const f = freq(note);
  const attack = Math.min(t / 0.006, 1);
  const release = Math.min(Math.max((dur - t) / 0.08, 0), 1);
  let v = 0;
  const partials = [[1, 1, 1.55], [2, 0.42, 2.5], [3, 0.18, 3.8], [4, 0.07, 5.2], [5, 0.025, 7]];
  for (const [mult, amp, decay] of partials) {
    v += amp * Math.sin(TAU * f * mult * (1 + 0.00035 * mult * mult) * t) * Math.exp(-t * decay);
  }
  return attack * release * v * 0.72;
};

const guitar = note => (t, dur) => {
  const f = freq(note);
  const attack = Math.min(t / 0.012, 1);
  const release = Math.min(Math.max((dur - t) / 0.06, 0), 1);
  const body =
    Math.sin(TAU * f * t) * Math.exp(-t * 2.15) +
    0.38 * Math.sin(TAU * f * 2 * t + 0.25) * Math.exp(-t * 3.4) +
    0.13 * Math.sin(TAU * f * 3 * t + 0.6) * Math.exp(-t * 5.2);
  return attack * release * body * 0.68;
};

const pad = note => (t, dur) => {
  const f = freq(note);
  const attack = Math.min(t / 0.55, 1);
  const release = Math.min(Math.max((dur - t) / 0.65, 0), 1);
  const env = Math.sin(attack * Math.PI / 2) * Math.sin(release * Math.PI / 2);
  const slow = 1 + 0.06 * Math.sin(TAU * 0.11 * t + note);
  let v = 0;
  for (const cents of [-5, 0, 5]) {
    const ff = f * 2 ** (cents / 1200);
    v += Math.sin(TAU * ff * t) + 0.22 * Math.sin(TAU * ff * 2 * t) + 0.07 * Math.sin(TAU * ff * 3 * t);
  }
  return env * slow * v / 3.8;
};

const flute = note => (t, dur) => {
  const f = freq(note);
  const attack = Math.min(t / 0.09, 1);
  const release = Math.min(Math.max((dur - t) / 0.12, 0), 1);
  const vibrato = 1 + 0.0035 * Math.min(Math.max((t - 0.18) / 0.35, 0), 1) * Math.sin(TAU * 4.6 * t);
  return attack * release * (Math.sin(TAU * f * vibrato * t) + 0.08 * Math.sin(TAU * f * 2 * t)) * 0.62;
};

const bass = note => (t, dur) => {
  const f = freq(note);
  const attack = Math.min(t / 0.018, 1);
  const release = Math.min(Math.max((dur - t) / 0.1, 0), 1);
  return attack * release * (
    Math.sin(TAU * f * t) * Math.exp(-t * 1.25) +
    0.24 * Math.sin(TAU * f * 2 * t) * Math.exp(-t * 2.4)
  ) * 0.78;
};

let seed = 20261224;
const noise = () => {
  seed = (seed * 1103515245 + 12345) & 0x7fffffff;
  return seed / 0x40000000 - 1;
};
const shaker = () => {
  let lp = 0;
  return (t, dur) => {
    lp += 0.22 * (noise() - lp);
    const env = Math.sin(Math.PI * Math.min(t / dur, 1)) ** 1.5;
    return lp * env * 0.55;
  };
};
const brush = () => {
  let lp = 0;
  return (t, dur) => {
    lp += 0.1 * (noise() - lp);
    const env = Math.sin(Math.PI * Math.min(t / dur, 1)) ** 1.2;
    return lp * env * 0.42;
  };
};
const softKick = (t, dur) => {
  const f = 82 - 28 * Math.min(t * 9, 1);
  return Math.sin(TAU * f * t) * Math.exp(-t * 10) * Math.min(Math.max((dur - t) / 0.05, 0), 1);
};

// Cmaj7 - Fmaj7 - C/E - G6 - Fmaj7 - C/E - Dm7 - G7sus4
const progression = [
  { bass: 48, guitar: [55, 59, 64, 67], pad: [60, 64, 71] },
  { bass: 41, guitar: [53, 57, 60, 64], pad: [57, 60, 64] },
  { bass: 52, guitar: [55, 60, 64, 67], pad: [60, 64, 67] },
  { bass: 43, guitar: [59, 62, 64, 67], pad: [59, 62, 64] },
  { bass: 41, guitar: [53, 57, 60, 64], pad: [57, 60, 69] },
  { bass: 52, guitar: [55, 60, 64, 67], pad: [60, 64, 71] },
  { bass: 50, guitar: [57, 60, 65, 69], pad: [60, 65, 69] },
  { bass: 43, guitar: [60, 62, 65, 67], pad: [60, 62, 65] },
];

const melody = [
  [[0, 1, 64], [1, 0.5, 67], [1.5, 1, 69], [2.5, 0.5, 67], [3, 1, 64]],
  [[0, 1, 65], [1, 0.5, 69], [1.5, 1, 72], [2.5, 0.5, 69], [3, 1, 65]],
  [[0, 1.5, 64], [1.5, 0.5, 67], [2, 1, 72], [3, 1, 71]],
  [[0, 1, 69], [1, 0.5, 67], [1.5, 0.5, 64], [2, 2, 62]],
  [[0, 1, 65], [1, 0.5, 69], [1.5, 1.5, 72], [3, 1, 69]],
  [[0, 1, 71], [1, 0.5, 72], [1.5, 0.5, 69], [2, 1, 67], [3, 1, 64]],
  [[0, 1.5, 65], [1.5, 0.5, 69], [2, 1, 67], [3, 0.5, 65], [3.5, 0.5, 64]],
  [[0, 2, 62], [2, 1, 64], [3, 1, 67]],
  [[0, 1, 64], [1, 0.5, 67], [1.5, 1, 69], [2.5, 0.5, 67], [3, 1, 64]],
  [[0, 1, 65], [1, 0.5, 69], [1.5, 1, 72], [2.5, 0.5, 69], [3, 1, 65]],
  [[0, 1.5, 64], [1.5, 0.5, 67], [2, 1, 72], [3, 1, 71]],
  [[0, 1, 69], [1, 0.5, 67], [1.5, 0.5, 64], [2, 2, 62]],
  [[0, 1, 65], [1, 0.5, 69], [1.5, 1.5, 72], [3, 1, 69]],
  [[0, 1.5, 72], [1.5, 0.5, 71], [2, 1, 69], [3, 1, 67]],
  [[0, 1, 69], [1, 0.5, 67], [1.5, 0.5, 65], [2, 1, 64], [3, 1, 62]],
  [[0, 3, 64], [3.5, 0.5, 67]],
];

for (let bar = 0; bar < bars; bar++) {
  const b0 = bar * 4;
  const chord = progression[bar % progression.length];
  chord.pad.forEach((note, i) => {
    add(b0, 4.35, 0.052, [-0.42, 0, 0.42][i], pad(note));
  });
  const pattern = [0, 1, 2, 3, 2, 1, 2, 3];
  pattern.forEach((idx, k) => {
    add(b0 + k * 0.5, 1.25, k % 2 ? 0.052 : 0.064, k % 2 ? 0.22 : -0.22, guitar(chord.guitar[idx]));
  });
  chord.guitar.slice(1).forEach((note, i) => {
    add(b0, 2.4, 0.026, [-0.18, 0, 0.18][i], piano(note));
    add(b0 + 2.5, 1.35, 0.018, [0.18, 0, -0.18][i], piano(note));
  });
  for (const [at, dur, note] of melody[bar]) {
    add(b0 + at, dur + 0.55, 0.145, -0.04, piano(note));
    add(b0 + at, dur + 0.25, 0.032, 0.08, flute(note));
  }
  add(b0, 1.9, 0.115, 0, bass(chord.bass));
  add(b0 + 2, 1.55, 0.088, 0, bass(chord.bass + 7));
  add(b0 + 3.5, 0.5, 0.038, 0, bass(chord.bass + 12));
  for (let k = 0; k < 8; k++) {
    add(b0 + k * 0.5, 0.34, k % 2 ? 0.017 : 0.010, 0.28, shaker());
  }
  add(b0 + 1, 0.72, 0.020, -0.24, brush());
  add(b0 + 3, 0.72, 0.020, -0.24, brush());
  add(b0, 0.42, 0.045, 0, softKick);
  add(b0 + 2, 0.42, 0.036, 0, softKick);
}

function addRoom(frames) {
  const dryL = L.slice(0, frames), dryR = R.slice(0, frames);
  const taps = [[0.19, 0.10], [0.31, 0.065], [0.47, 0.04]];
  for (let i = 0; i < frames; i++) {
    for (const [delay, gain] of taps) {
      const j = ((i - Math.round(delay * sr)) % frames + frames) % frames;
      L[i] += dryR[j] * gain;
      R[i] += dryL[j] * gain;
    }
  }
}

function writeWav(path, frames, room = false, targetPeak = 0.45) {
  if (room) addRoom(frames);
  let peak = 0, sumSq = 0;
  for (let i = 0; i < frames; i++) {
    peak = Math.max(peak, Math.abs(L[i]), Math.abs(R[i]));
    sumSq += L[i] * L[i] + R[i] * R[i];
  }
  const rms = Math.sqrt(sumSq / (frames * 2));
  const scale = targetPeak / peak;
  const b = Buffer.alloc(frames * 4 + 44);
  b.write('RIFF'); b.writeUInt32LE(b.length - 8, 4); b.write('WAVEfmt ', 8);
  b.writeUInt32LE(16, 16); b.writeUInt16LE(1, 20); b.writeUInt16LE(2, 22);
  b.writeUInt32LE(sr, 24); b.writeUInt32LE(sr * 4, 28); b.writeUInt16LE(4, 32);
  b.writeUInt16LE(16, 34); b.write('data', 36); b.writeUInt32LE(frames * 4, 40);
  for (let i = 0; i < frames; i++) {
    b.writeInt16LE(Math.round(Math.max(-1, Math.min(1, L[i] * scale)) * 32767), 44 + i * 4);
    b.writeInt16LE(Math.round(Math.max(-1, Math.min(1, R[i] * scale)) * 32767), 46 + i * 4);
  }
  fs.writeFileSync(path, b);
  console.log(path, 'peak', peak.toFixed(3), 'rmsDb', (20 * Math.log10(rms * scale)).toFixed(1));
}
writeWav('game/walk.wav', n, true, 0.28); // 패드가 촘촘해 기존 곡과 평균 음량을 맞춤

L.fill(0); R.fill(0);
const chime = note => (t, dur) => {
  const f = freq(note);
  const attack = Math.min(t / 0.008, 1);
  const release = Math.min(Math.max((dur - t) / 0.18, 0), 1);
  return attack * release * (
    Math.sin(TAU * f * t) * Math.exp(-t * 1.65) +
    0.28 * Math.sin(TAU * f * 2 * t) * Math.exp(-t * 2.7) +
    0.08 * Math.sin(TAU * f * 3 * t) * Math.exp(-t * 4.2)
  ) * 0.68;
};
[72, 76, 79, 84].forEach((note, i) => {
  add(i * 0.34, 2.5, 0.105, i * 0.22 - 0.33, piano(note));
  add(i * 0.34, 2.5, 0.075, i * 0.22 - 0.33, chime(note));
});
writeWav('game/bell.wav', Math.round(sr * 2.6), false, 0.34);

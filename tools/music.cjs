// BGM/종소리 생성: 밝은 마을 BGM (메이플스토리 마을 곡 같은 느낌만 참고한 오리지널 곡).
// 저작권 곡의 멜로디는 베끼지 않았다. G장조, 132BPM, 24마디(약 43.6초) 루프.
// 구성: A(1~8마디 후렴 훅) - A'(9~16마디 변주) - B(17~24마디 고음 후렴+턴어라운드).
// 진행: G-C-Em-D / G-C-Am-D | G-C-Em-D / Em-C-Am-D | C-D-G-Em / C-Am-D-D(->루프 G)
// 악기: 피아노 멜로디 + 현악 패드 + 피아노 8분 아르페지오 + 글로켄슈필(벨) 포인트
//       + 둥근 베이스(루트-5도 바운스) + 가벼운 킥/스네어/하이햇/셰이커.
//
// 끊겨 들림 방지:
// - 멜로디/아르페지오/베이스는 음 길이보다 길게 렌더해 다음 음과 겹치는 레가토.
//   피아노 감쇠도 느리게 잡아 음 사이 빈틈이 생기지 않는다.
// - 현악 패드는 마디보다 길게 이어 다음 마디와 크로스페이드된다.
// - 모든 음은 루프 경계를 넘어가면 처음으로 감싸서(wrap) 더해지고, 리버브도
//   두 바퀴 돌려 마지막 마디의 잔향이 첫 마디로 이어지게 했다.
// - 마지막 마디는 D(V) 턴어라운드 런으로 끝나 첫 마디 G(I)로 자연스럽게 해결된다.
// 44100Hz 스테레오 WAV를 만들고 게임에는 OGG Vorbis로 변환해 넣는다.
// 변환: ffmpeg -i game/walk.wav -c:a libvorbis -q:a 5 game/walk.ogg
//       ffmpeg -i game/bell.wav -c:a libvorbis -q:a 5 game/bell.ogg
// 변환 후 중간 WAV는 삭제한다.
const fs = require('fs'), sr = 44100;
const BPM = 132;
const beat = 60 / BPM;
const bars = 24, totalBeats = bars * 4;
const n = Math.round(totalBeats * beat * sr);
let L = new Float32Array(n), R = new Float32Array(n);
const freq = note => 440 * 2 ** ((note - 69) / 12);
const TAU = Math.PI * 2;

// atBeat부터 durBeat만큼 렌더해 더한다. 루프 끝을 넘으면 처음으로 감싼다.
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

// 부드러운 어택/릴리즈 엔벨로프 (뚝 끊기는 클릭 방지)
const env = (t, dur, attackSec, releaseSec) => {
  const a = Math.min(t / attackSec, 1);
  const r = Math.min(Math.max((dur - t) / releaseSec, 0), 1);
  return Math.sin(a * Math.PI / 2) * Math.sin(r * Math.PI / 2);
};

// 피아노: 기본음 감쇠를 느리게(서스테인 페달 느낌) 잡아 음이 다음 음까지 울린다.
const piano = note => (t, dur) => {
  const f = freq(note);
  let v = 0;
  const partials = [[1, 1, 0.85], [2, 0.45, 1.7], [3, 0.2, 2.8], [4, 0.09, 4.2], [5, 0.04, 6], [6, 0.018, 8]];
  for (const [mult, amp, decay] of partials) {
    v += amp * Math.sin(TAU * f * mult * (1 + 0.0003 * mult * mult) * t) * Math.exp(-t * decay);
  }
  return env(t, dur, 0.005, 0.14) * v * 0.6;
};

// 현악 패드: 디튠된 톱니파(배음열) 3겹, 느린 어택과 긴 릴리즈로 마디를 이어준다.
const strings = note => (t, dur) => {
  const f = freq(note);
  const vib = 1 + 0.0022 * Math.min(t / 0.6, 1) * Math.sin(TAU * 4.8 * t + note);
  let v = 0;
  for (const cents of [-6, 0, 6]) {
    const ff = f * vib * 2 ** (cents / 1200);
    for (let k = 1; k <= 7; k++) {
      v += Math.sin(TAU * ff * k * t + k * 0.7) / (k * k * 0.55 + k * 0.45);
    }
  }
  const swell = 0.92 + 0.08 * Math.sin(TAU * 0.23 * t + note * 1.7);
  return env(t, dur, 0.32, 0.5) * swell * v / 3.4;
};

// 글로켄슈필: 밝은 벨 포인트. 비조화 배음 + 긴 감쇠.
const glock = note => (t, dur) => {
  const f = freq(note);
  const v =
    Math.sin(TAU * f * t) * Math.exp(-t * 1.5) +
    0.32 * Math.sin(TAU * f * 3.92 * t) * Math.exp(-t * 3.4) +
    0.1 * Math.sin(TAU * f * 5.4 * t) * Math.exp(-t * 5.5);
  return env(t, dur, 0.003, 0.16) * v * 0.72;
};

const bass = note => (t, dur) => {
  const f = freq(note);
  return env(t, dur, 0.012, 0.1) * (
    Math.sin(TAU * f * t) * (0.55 + 0.45 * Math.exp(-t * 2.2)) +
    0.3 * Math.sin(TAU * f * 2 * t) * Math.exp(-t * 1.6) +
    0.12 * Math.sin(TAU * f * 3 * t) * Math.exp(-t * 2.6)
  ) * 0.8;
};

let seed = 20261224;
const noise = () => {
  seed = (seed * 1103515245 + 12345) & 0x7fffffff;
  return seed / 0x40000000 - 1;
};
const kick = (t, dur) => {
  const f = 108 - 52 * Math.min(t * 11, 1);
  return env(t, dur, 0.003, 0.05) * Math.sin(TAU * f * t) * Math.exp(-t * 8.5);
};
const snare = () => {
  let lp = 0, hp = 0;
  return (t, dur) => {
    const w = noise();
    lp += 0.32 * (w - lp);
    hp += 0.06 * (lp - hp);
    const body = Math.sin(TAU * 196 * t) * Math.exp(-t * 26) * 0.5;
    return env(t, dur, 0.002, 0.04) * ((lp - hp) * Math.exp(-t * 17) * 0.9 + body);
  };
};
const hat = open => () => {
  let lp = 0;
  return (t, dur) => {
    const w = noise();
    lp += 0.14 * (w - lp);
    return env(t, dur, 0.002, 0.03) * (w - lp) * Math.exp(-t * (open ? 11 : 52)) * 0.55;
  };
};
const shaker = () => {
  let lp = 0;
  return (t, dur) => {
    lp += 0.2 * (noise() - lp);
    return Math.sin(Math.PI * Math.min(t / dur, 1)) ** 1.4 * lp * 0.5;
  };
};

// 코드 정의: pad(현악 보이싱), arp(피아노 아르페지오), bassWalk(4분음표 루트-5도 바운스)
const CHORDS = {
  G:  { pad: [62, 67, 71], arp: [62, 67, 71, 74], bassWalk: [43, 50, 55, 50] },
  C:  { pad: [60, 64, 67], arp: [60, 64, 67, 72], bassWalk: [48, 43, 55, 43] },
  Em: { pad: [59, 64, 67], arp: [59, 64, 67, 71], bassWalk: [40, 47, 52, 47] },
  D:  { pad: [62, 66, 69], arp: [62, 66, 69, 74], bassWalk: [38, 45, 50, 45] },
  Am: { pad: [60, 64, 69], arp: [60, 64, 69, 72], bassWalk: [45, 52, 57, 52] },
};
const progression = [
  'G', 'C', 'Em', 'D', 'G', 'C', 'Am', 'D',      // A: 후렴 훅
  'G', 'C', 'Em', 'D', 'Em', 'C', 'Am', 'D',     // A': 훅 반복 + 변주
  'C', 'D', 'G', 'Em', 'C', 'Am', 'D', 'D',      // B: 고음 후렴, 마지막 D 턴어라운드 -> G로 루프
];

// 멜로디 [마디 안 박자, 길이(박), MIDI]. 쉼표 없이 이어지는 훅 중심 선율.
const melody = [
  [[0, .5, 71], [.5, .5, 74], [1, 1, 79], [2, .5, 78], [2.5, .5, 76], [3, 1, 74]],
  [[0, .5, 76], [.5, .5, 79], [1, 1, 76], [2, .5, 72], [2.5, .5, 74], [3, 1, 76]],
  [[0, .5, 79], [.5, .5, 76], [1, 1, 71], [2, .5, 74], [2.5, .5, 76], [3, 1, 79]],
  [[0, 1.5, 78], [1.5, .5, 76], [2, .5, 74], [2.5, .5, 72], [3, 1, 71]],
  [[0, .5, 71], [.5, .5, 74], [1, 1, 79], [2, .5, 81], [2.5, .5, 79], [3, .5, 78], [3.5, .5, 76]],
  [[0, 1, 76], [1, .5, 79], [1.5, .5, 81], [2, 1, 79], [3, .5, 76], [3.5, .5, 74]],
  [[0, .5, 72], [.5, .5, 76], [1, 1, 81], [2, .5, 79], [2.5, .5, 76], [3, .5, 74], [3.5, .5, 71]],
  [[0, 1, 74], [1, .5, 78], [1.5, .5, 81], [2, 1, 79], [3, .5, 78], [3.5, .5, 74]],
  [[0, .5, 71], [.5, .5, 74], [1, 1, 79], [2, .5, 78], [2.5, .5, 76], [3, 1, 74]],
  [[0, .5, 76], [.5, .5, 79], [1, 1, 76], [2, .5, 72], [2.5, .5, 74], [3, 1, 76]],
  [[0, 1, 83], [1, .5, 81], [1.5, .5, 79], [2, 1, 76], [3, 1, 79]],
  [[0, 1.5, 81], [1.5, .5, 79], [2, 1, 78], [3, 1, 76]],
  [[0, .5, 76], [.5, .5, 79], [1, 1.5, 83], [2.5, .5, 81], [3, 1, 79]],
  [[0, 1, 81], [1, .5, 79], [1.5, .5, 76], [2, 1, 79], [3, 1, 76]],
  [[0, .5, 81], [.5, .5, 79], [1, .5, 76], [1.5, .5, 72], [2, .5, 74], [2.5, .5, 76], [3, .5, 78], [3.5, .5, 81]],
  [[0, 2, 81], [2, .5, 78], [2.5, .5, 79], [3, 1, 81]],
  [[0, 1, 79], [1, 1, 76], [2, .5, 79], [2.5, .5, 81], [3, 1, 79]],
  [[0, 1, 78], [1, 1, 81], [2, 1, 86], [3, 1, 83]],
  [[0, 1.5, 83], [1.5, .5, 81], [2, 1, 79], [3, .5, 78], [3.5, .5, 76]],
  [[0, 2, 76], [2, .5, 79], [2.5, .5, 83], [3, 1, 81]],
  [[0, 1, 79], [1, .5, 81], [1.5, .5, 79], [2, 1, 76], [3, 1, 74]],
  [[0, 1, 76], [1, 1, 72], [2, .5, 74], [2.5, .5, 76], [3, 1, 79]],
  [[0, 1, 78], [1, .5, 76], [1.5, .5, 74], [2, 1, 78], [3, 1, 81]],
  // 턴어라운드: 8분음표 하행 런 A-G-F#-E-D-C-B-A -> 첫 마디 B로 이어짐
  [[0, .5, 81], [.5, .5, 79], [1, .5, 78], [1.5, .5, 76], [2, .5, 74], [2.5, .5, 72], [3, .5, 71], [3.5, .5, 69]],
];

for (let bar = 0; bar < bars; bar++) {
  const b0 = bar * 4;
  const chord = CHORDS[progression[bar]];
  const section = bar < 8 ? 0 : bar < 16 ? 1 : 2; // A / A' / B

  // 현악 패드: 마디보다 0.8박 길게 렌더해 다음 마디와 겹친다
  chord.pad.forEach((note, i) => {
    add(b0, 4.8, 0.05, [-0.45, 0, 0.45][i], strings(note));
  });
  // 피아노 아르페지오: 8분음표 연속, 각 음이 1.6박 울려 빈틈 없음
  const pattern = [0, 1, 2, 3, 2, 3, 2, 1];
  pattern.forEach((idx, k) => {
    add(b0 + k * 0.5, 1.6, k % 2 ? 0.042 : 0.052, k % 2 ? 0.3 : -0.3, piano(chord.arp[idx]));
  });
  // 멜로디: 음 길이 + 1박 레가토 오버랩. 글로켄슈필은 섹션마다 점점 또렷하게.
  for (const [at, dur, note] of melody[bar]) {
    add(b0 + at, dur + 1.0, 0.165, -0.05, piano(note));
    const glockGain = section === 0 ? (at % 2 === 0 ? 0.034 : 0) : section === 1 ? 0.026 : 0.038;
    if (glockGain > 0) add(b0 + at, dur + 1.6, glockGain, 0.18, glock(note + 12));
  }
  // 베이스: 4분음표 바운스, 다음 음과 살짝 겹치는 레가토
  chord.bassWalk.forEach((note, k) => {
    add(b0 + k, 1.22, k % 2 ? 0.105 : 0.13, 0, bass(note));
  });
  // 가벼운 리듬: 킥 0/2박, 스네어 1/3박, 하이햇 8분음표 연속
  add(b0, 0.8, 0.17, 0, kick);
  add(b0 + 2, 0.8, 0.15, 0, kick);
  if (section === 2) add(b0 + 3.5, 0.5, 0.1, 0, kick);
  if (bar === bars - 1) { add(b0 + 3, 0.5, 0.12, 0, kick); } // 루프 직전 추진
  add(b0 + 1, 0.55, 0.075, -0.08, snare());
  add(b0 + 3, 0.55, 0.075, 0.08, snare());
  for (let k = 0; k < 8; k++) {
    const open = section === 2 && k === 7;
    add(b0 + k * 0.5, open ? 0.9 : 0.28, k % 2 ? 0.03 : 0.02, 0.32, hat(open)());
  }
  if (section >= 1) {
    for (let k = 0; k < 16; k++) {
      add(b0 + k * 0.25, 0.24, k % 2 ? 0.013 : 0.008, -0.34, shaker());
    }
  }
}

// Schroeder 리버브 (Freeverb식 콤+올패스). walk는 두 바퀴 돌려 잔향이 루프를 감싼다.
function makeReverb(spread) {
  const combDelays = [1557, 1617, 1491, 1422, 1277, 1356, 1188, 1116];
  const allpassDelays = [556, 441, 341, 225];
  const combs = combDelays.map(d => ({ buf: new Float32Array(d + spread), idx: 0, lp: 0 }));
  const allpasses = allpassDelays.map(d => ({ buf: new Float32Array(d + spread), idx: 0 }));
  return x => {
    let y = 0;
    for (const c of combs) {
      const out = c.buf[c.idx];
      c.lp += 0.24 * (out - c.lp); // 댐핑: 잔향 고역을 부드럽게
      c.buf[c.idx] = x + c.lp * 0.8;
      c.idx = (c.idx + 1) % c.buf.length;
      y += out;
    }
    y /= combs.length;
    for (const a of allpasses) {
      const bufOut = a.buf[a.idx];
      const out = -y + bufOut;
      a.buf[a.idx] = y + bufOut * 0.5;
      a.idx = (a.idx + 1) % a.buf.length;
      y = out;
    }
    return y;
  };
}

function applyReverb(frames, wetGain, wrap) {
  const dryL = L.slice(0, frames), dryR = R.slice(0, frames);
  const revL = makeReverb(0), revR = makeReverb(23);
  const passes = wrap ? 2 : 1;
  for (let pass = 0; pass < passes; pass++) {
    for (let i = 0; i < frames; i++) {
      const wetL = revL(dryL[i] * 0.5 + dryR[i] * 0.22);
      const wetR = revR(dryR[i] * 0.5 + dryL[i] * 0.22);
      if (pass === passes - 1) {
        L[i] = dryL[i] + wetL * wetGain;
        R[i] = dryR[i] + wetR * wetGain;
      }
    }
  }
}

// 평균(RMS) 음량을 기존 곡과 맞추는 정규화. 피크가 넘으면 피크 기준으로 낮춘다.
function writeWav(path, frames, { reverb = 0, wrap = false, targetRmsDb = -24.4, fadeOutSec = 0 } = {}) {
  if (reverb > 0) applyReverb(frames, reverb, wrap);
  if (fadeOutSec > 0) {
    const fade = Math.round(fadeOutSec * sr);
    for (let i = 0; i < fade; i++) {
      const g = Math.sin((1 - i / fade) * Math.PI / 2);
      L[frames - fade + i] *= g; R[frames - fade + i] *= g;
    }
  }
  let peak = 0, sumSq = 0;
  for (let i = 0; i < frames; i++) {
    peak = Math.max(peak, Math.abs(L[i]), Math.abs(R[i]));
    sumSq += L[i] * L[i] + R[i] * R[i];
  }
  const rms = Math.sqrt(sumSq / (frames * 2));
  let scale = 10 ** (targetRmsDb / 20) / rms;
  if (peak * scale > 0.92) scale = 0.92 / peak;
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
  console.log(path, (frames / sr).toFixed(2) + 's',
    'rmsDb', (20 * Math.log10(rms * scale)).toFixed(1),
    'peakDb', (20 * Math.log10(peak * scale)).toFixed(1));
}
writeWav('game/walk.wav', n, { reverb: 0.34, wrap: true, targetRmsDb: -24.4 });

// 종소리: G장조 피아노+글로켄슈필 아르페지오 (D5-G5-B5-D6), 현악 패드 살짝.
L.fill(0); R.fill(0);
[62, 67, 71].forEach((note, i) => add(0, 5.2, 0.032, [-0.4, 0, 0.4][i], strings(note)));
[74, 79, 83, 86].forEach((note, i) => {
  add(i * 0.47, 4.6, 0.13, i * 0.2 - 0.3, piano(note));
  add(i * 0.47, 4.6, 0.085, i * 0.2 - 0.3, glock(note + 12));
});
writeWav('game/bell.wav', Math.round(sr * 2.6), { reverb: 0.22, targetRmsDb: -24.1, fadeOutSec: 0.35 });

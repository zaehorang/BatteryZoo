// app/Motion.swift를 옮긴 것. 동물의 모양과 자세, 시간은 앱과 같다. 앱의 그림을 바꾸면 여기도 고친다.
// 72x72 좌표에 사방 4씩 여백을 두어 80x80 캔버스로 그린다. 뚫린 곳은 투명해서 페이지 배경이 비친다.
const Zoo = (() => {
  const FLAME = '#FF7A1A';
  // [밝은 바탕에서의 색, 어두운 바탕에서의 색]
  const COLORS = {
    tiger: ['#8f4e0b', '#e0cdbb'],
    dragon: ['#1c6a43', '#bfd5ca'],
    rabbit: ['#96406a', '#e2cad5'],
    dog: ['#6e3f20', '#d6c9c1'],
    turtle: ['#17685f', '#bed5d2'],
    cat: ['#434a66', '#caccd4'],
    fox: ['#a33c14', '#e5c8bd'],
    panda: ['#20262d', '#c1c2c4'],
    frog: ['#3c741c', '#c8d8bf'],
    owl: ['#4a3c94', '#ccc8e1'],
    pig: ['#b03e60', '#e9c9d2'],
  };
  // 얼굴 안쪽 색. 바탕색과 같다.
  const FACE = ['#ffffff', '#101a2b'];
  const DURATION = { turningOn: 2.8, awake: 8, turningOff: 4.2 };

  // 시간 함수
  const clamp = v => Math.min(1, Math.max(0, v));
  const segment = (t, a, b) => clamp((t - a) / (b - a));
  const smooth = x => x * x * (3 - 2 * x);
  const ease = (t, a, b) => smooth(segment(t, a, b));
  const bump = (t, a, b) => Math.sin(Math.PI * segment(t, a, b));
  const hold = (t, a, b, c, d) => ease(t, a, b) * (1 - ease(t, c, d));
  const mix = (a, b, k) => a + (b - a) * k;
  const spring = x => x <= 0 ? 0 : x >= 1 ? 1 : 1 - Math.exp(-6 * x) * Math.cos(10 * x);

  // 자세
  function pose(id, motion, seconds, energy = 1) {
    const p = {
      fill: 1, lid: 0, flame: 1, flicker: 0, phase: 0, mouth: 0, breath: 0, leftEar: 1, rightEar: 1, out: 1, leg: 1,
      y: 0, rotation: 0, spin: 0, small: 1, look: 0, wink: 0, twitch: 0, croak: 0, snort: 0, scaleX: 1, scaleY: 1,
    };
    let t = Math.max(0, seconds);
    if (motion !== 'awake') t = Math.min(t, DURATION[motion]);
    p.phase = Math.floor(t * 12) / 12 * 6;
    if (motion === 'turningOn') turnOn(p, id, t);
    else if (motion === 'turningOff') turnOff(p, t);
    else {
      t %= DURATION.awake;
      idle(p, id, t);
      if (energy < 1) tire(p, Math.max(0, energy), t);
    }
    return p;
  }

  function turnOn(p, id, t) {
    p.fill = ease(t, .5, .8);
    p.lid = 1 - segment(t, .78, .86);
    const u = segment(t, .78, 1.7);
    p.flame = u <= 0 ? 0 : clamp(u * 9) * (1 + .42 * Math.exp(-3.5 * u) * Math.cos(8 * u));
    p.scaleY = 1 - .13 * bump(t, .2, .6) + .09 * bump(t, .55, 1);
    p.scaleX = 1 + .07 * bump(t, .2, .6) - .05 * bump(t, .55, 1);
    p.y = -2 * bump(t, .6, 1.05);
    p.leftEar = spring(segment(t, .55, 1.3));
    p.rightEar = spring(segment(t, .68, 1.45));
    p.out = spring(segment(t, .55, 1.35));
    p.leg = ease(t, .4, .8);
    p.flicker = t > .8 ? 1 - ease(t, 2.2, 2.7) : 0;
    switch (id) {
      case 'turtle': p.out = ease(t, .55, .95); break;
      case 'tiger': p.mouth = hold(t, 1.05, 1.25, 1.85, 2.15); break;
      case 'dragon': p.breath = hold(t, 1.05, 1.3, 2.15, 2.5); break;
      case 'cat': {
        const stretch = hold(t, 1, 1.3, 1.6, 1.9);
        p.scaleY += .1 * stretch;
        p.scaleX -= .07 * stretch;
        p.twitch = .3 * bump(t, 1.9, 2.1);
        break;
      }
      case 'fox':
        p.look = 6.5 * (hold(t, 1.1, 1.25, 1.5, 1.65) - hold(t, 1.6, 1.75, 2.1, 2.3));
        p.lid = Math.max(p.lid, .3 * hold(t, 1.05, 1.15, 2.1, 2.3));
        break;
      case 'dog': {
        const shake = hold(t, 1, 1.15, 1.7, 1.95);
        p.rotation = .1 * shake * Math.sin(t * 24);
        p.small = 1 - .08 * shake;
        p.leftEar += .9 * shake * (.6 + Math.sin(t * 24 - 1));
        p.rightEar += .9 * shake * (.6 - Math.sin(t * 24 - 1));
        break;
      }
      case 'panda':
        p.spin = ease(t, .95, 1.9) * 2 * Math.PI;
        p.small = 1 - .12 * bump(t, .9, 1.95);
        break;
      case 'frog':
        for (const [start, height] of [[.95, 15], [1.65, 8]]) {
          const landing = bump(t, start + .48, start + .7);
          p.y -= height * bump(t, start, start + .5);
          p.scaleY -= .16 * landing;
          p.scaleX += .1 * landing;
        }
        p.small = 1 - .14 * hold(t, .8, .95, 2.1, 2.3);
        break;
      case 'owl':
        p.spin = 1.5 * (hold(t, 1, 1.2, 1.45, 1.65) - hold(t, 1.6, 1.8, 2.05, 2.3));
        p.small = 1 - .12 * hold(t, .95, 1.15, 2.1, 2.3);
        break;
      case 'pig':
        p.snort = bump(t, .95, 1.2) + hold(t, 1.25, 1.35, 1.9, 2.1);
        p.breath = hold(t, 1.25, 1.4, 1.9, 2.15);
        break;
    }
  }

  function idle(p, id, t) {
    p.flicker = Math.max(hold(t, 0, .3, 1.7, 2.1), hold(t, 5.4, 5.7, 7.4, 7.8));
    p.lid = Math.max(bump(t, 2.6, 2.82), bump(t, 2.95, 3.17));
    if (p.lid < .05) p.lid = 0;
    switch (id) {
      case 'tiger': p.mouth = .55 * hold(t, 4, 4.2, 4.7, 4.95); break;
      case 'dragon': p.breath = .5 * hold(t, 4, 4.2, 4.8, 5.1); break;
      case 'rabbit':
        p.rightEar = 1 - .32 * bump(t, 4, 4.25) - .32 * bump(t, 4.35, 4.6);
        p.leftEar = 1 - .3 * bump(t, 4.7, 4.95);
        break;
      case 'turtle': p.out = 1 - .6 * hold(t, 4, 4.25, 4.7, 5); break;
      case 'cat':
        p.wink = hold(t, 4, 4.1, 4.45, 4.6);
        p.twitch = .3 * (bump(t, 4.7, 4.85) + bump(t, 4.9, 5.05));
        break;
      case 'fox':
        p.look = 6.5 * (hold(t, 3.8, 4, 4.4, 4.6) - hold(t, 4.5, 4.7, 5, 5.2));
        p.lid = Math.max(p.lid, .3 * hold(t, 3.8, 3.95, 5, 5.2));
        break;
      case 'dog': {
        const tilt = hold(t, 3.9, 4.15, 4.8, 5.1);
        p.rotation = .17 * tilt;
        p.small = 1 - .06 * tilt;
        p.rightEar += .9 * tilt + .5 * bump(t, 5.2, 5.5);
        p.leftEar -= .6 * tilt - .5 * bump(t, 5.2, 5.5);
        break;
      }
      case 'panda':
        p.rotation = .2 * Math.sin((t - 3.9) * Math.PI * 1.4) * hold(t, 3.9, 4.1, 5, 5.3);
        p.small = 1 - .1 * hold(t, 3.8, 4, 5, 5.3);
        break;
      case 'frog': p.croak = bump(t, 3.9, 4.4) + bump(t, 4.5, 5); break;
      case 'owl':
        p.spin = 1.1 * hold(t, 3.9, 4.15, 4.8, 5.1);
        p.small = 1 - .1 * hold(t, 3.8, 4.1, 4.8, 5.1);
        break;
      case 'pig':
        p.snort = bump(t, 3.9, 4.1) + bump(t, 4.2, 4.4);
        p.breath = .6 * hold(t, 4.2, 4.35, 4.6, 4.8);
        break;
    }
  }

  function tire(p, energy, t) {
    const lost = 1 - energy, lively = clamp((energy - .45) / .25);
    for (const part of ['mouth', 'breath', 'look', 'wink', 'twitch', 'croak', 'snort', 'spin', 'rotation']) p[part] *= lively;
    for (const part of ['small', 'leftEar', 'rightEar', 'out']) p[part] = mix(1, p[part], lively);
    const cycle = 8 / 3, n = (t % cycle) / cycle;
    const nod = clamp((.72 - energy) / .6) * (n < .72 ? smooth(n / .72) : 1 - segment(n, .72, .82));
    p.flame = mix(.6, 1, energy);
    p.lid = Math.max(p.lid * lively, .5 * lost, nod * 1.02);
    if (p.lid < .04) p.lid = 0;
    p.flicker *= .3 + .7 * energy;
    p.y += 5 * nod;
    p.rotation += .13 * nod;
    p.scaleY -= .05 * nod;
    p.leftEar -= .45 * lost + .3 * nod;
    p.rightEar -= .3 * lost + .35 * nod;
    p.out -= .35 * lost + .45 * nod;
  }

  function turnOff(p, t) {
    p.lid = segment(t, .15, .35);
    p.flame = 1 - .8 * segment(t, .1, .35);
    p.mouth = hold(t, .5, .95, 1.4, 1.75);
    p.rotation = -.05 * p.mouth;
    p.fill = 1 - ease(t, 1.8, 2.4);
    p.leftEar = 1 - ease(t, 1.75, 2.3);
    p.rightEar = 1 - ease(t, 1.95, 2.5);
    p.out = 1 - ease(t, 1.5, 2.1);
    p.leg = 1 - ease(t, 1.7, 2.5);
    p.scaleY = (1 + .06 * p.mouth) * (1 - .05 * bump(t, 2.2, 2.7) + .035 * bump(t, 2.8, 4.1));
  }

  // 경로
  const parsed = {};
  const svg = d => parsed[d] ??= new Path2D(d);
  const curves = (x, y, n) => {
    const p = new Path2D();
    p.moveTo(x, y);
    for (let i = 0; i < n.length; i += 6) p.bezierCurveTo(...n.slice(i, i + 6));
    p.closePath();
    return p;
  };
  // 오른쪽 절반(위 가운데 → 아래 가운데)을 받아 왼쪽까지 닫는다.
  const symmetric = (x, y, right) => {
    const starts = [[x, y], ...right.map(c => [c[4], c[5]])];
    const left = right.map((c, i) => [72 - c[2], c[3], 72 - c[0], c[1], 72 - starts[i][0], starts[i][1]]).reverse();
    return curves(x, y, [...right, ...left].flat());
  };
  const line2 = (x1, y1, x2, y2) => { const p = new Path2D(); p.moveTo(x1, y1); p.lineTo(x2, y2); return p; };
  const arc = (x1, y1, cx, cy, x2, y2) => { const p = new Path2D(); p.moveTo(x1, y1); p.quadraticCurveTo(cx, cy, x2, y2); return p; };
  const oval = (x, y, rx, ry) => { const p = new Path2D(); p.ellipse(x, y, Math.max(0, rx), Math.max(0, ry), 0, 0, 2 * Math.PI); return p; };

  const OUTLINE = {
    tiger: symmetric(36, 13, [
      [41, 13, 46, 14, 49, 16], [51, 8, 61, 6, 65, 13], [68, 19, 66, 25, 62, 28], [64, 33, 65, 38, 65, 42],
      [66, 45, 68, 47, 70, 49], [67, 51, 65, 52, 63, 52], [59, 61, 48, 66, 36, 66]]),
    dragon: symmetric(36, 22, [
      [41, 22, 44, 21, 46, 17], [47, 11, 51, 6, 57, 2], [55, 9, 56, 15, 58, 19], [62, 21, 66, 19, 70, 15],
      [69, 24, 66, 29, 62, 32], [65, 34, 68, 34, 71, 33], [69, 40, 64, 45, 57, 47], [57, 54, 55, 60, 50, 64],
      [46, 68, 41, 69, 36, 69]]),
    rabbitHead: symmetric(36, 30, [[42, 29, 50, 30, 55, 33], [62, 38, 65, 44, 65, 51], [65, 63, 50, 69, 36, 69]]),
    rabbitEar: svg('M-7 2C-8 -14 -3 -30 4 -30C12 -30 11 -12 6 4Z'),
    shell: svg('M1 47C1 28 9 15 22.5 15C36 15 44 27 44 47Z'),
    turtleHead: svg('M55 14C65 14 71 20 72 28C74 30 75 33 74 36C72 41 65 42 57 42C48 42 42 36 42 28C42 20 47 14 55 14Z'),
    cat: symmetric(36, 17, [
      [41, 17, 45, 18, 48, 19], [53, 13, 58, 8, 62, 6], [66, 5, 67, 20, 66, 31], [70, 50, 58, 65, 36, 65]]),
    fox: symmetric(36, 20, [
      [40, 20, 43, 20, 46, 21], [52, 13, 58, 6, 65, 4], [69, 6, 68, 22, 65, 32], [66, 39, 69, 43, 71, 47], [60, 50, 46, 68, 36, 68]]),
    frog: symmetric(36, 21, [
      [38, 21, 39, 21, 40, 21], [40, 10, 45, 4, 53, 4], [62, 4, 68, 10, 68, 19], [68, 23, 67, 26, 65, 28],
      [69, 32, 70, 37, 70, 43], [70, 57, 55, 66, 36, 66]]),
    dog: symmetric(36, 12, [[49, 12, 57, 19, 59, 30], [60, 39, 60, 46, 57, 52], [53, 63, 46, 69, 36, 69]]),
    dogEar: svg('M49 14C57 8 65 13 68 24C71 35 73 46 69 50C64 54 60 48 60.5 39C61 29 57 21 49 14Z'),
    dogBlaze: symmetric(36, 17, [
      [37.6, 17, 38.3, 18, 38.3, 20], [38.3, 30, 38.3, 36, 41, 42], [47, 44, 51, 48, 51, 53.5], [51, 60.5, 44, 64.5, 36, 64.5]]),
    owl: symmetric(36, 17, [[45, 17, 54, 13, 62, 5], [67, 14, 67, 26, 67, 38], [67, 57, 54, 67, 36, 67]]),
    pig: symmetric(36, 15, [
      [41, 15, 45, 15, 48, 17], [54, 11, 61, 9, 67, 10], [68, 18, 66, 25, 62, 31], [64, 35, 65, 39, 65, 43], [65, 58, 52, 67, 36, 67]]),
    panda: oval(36, 40, 29, 26),
    nose: svg('M31 49L41 49L36 54Z'),
  };

  // 한 겹(꺼짐=선, 켜짐=면)에 그리는 도구
  function pen(c, on, ink, p) {
    const paint = (path, fills, width, color) => {
      if (fills) { c.fillStyle = color; c.fill(path); }
      if (width > 0) { c.strokeStyle = color; c.lineWidth = width; c.stroke(path); }
    };
    const cut = (path, fills, width) => {
      c.globalCompositeOperation = 'destination-out';
      paint(path, fills, width, '#000');
      c.globalCompositeOperation = 'source-over';
    };
    const isolated = body => { c.save(); body(); c.restore(); };
    const fill = (path, width = 0) => paint(path, true, width, ink);
    const line = (path, width) => paint(path, false, width, ink);
    const cutFill = (path, width = 0) => cut(path, true, width);
    const cutLine = (path, width) => cut(path, false, width);
    const rim = 1 - segment(p.fill, .6, 1);
    const body = (path, width = 5) => on ? fill(path, width * rim) : line(path, width);
    const mark = (path, width) => on ? cutLine(path, width) : line(path, width);
    const dot = (path, width = 2.5) => on ? cutFill(path, width) : fill(path, width);
    const both = draw => { draw(false); isolated(() => { c.translate(72, 0); c.scale(-1, 1); draw(true); }); };
    const shifted = (x, y, draw) => isolated(() => { c.translate(x, y); draw(); });

    function eye(center, y, k, mirrored = false, half = 7) {
      const x = center + (mirrored ? -p.look : p.look), lid = Math.max(p.lid, mirrored ? p.wink : 0);
      if (!on || lid > .8 || p.flame < .15) return mark(arc(x - half, y - 1, x, y + 6, x + half, y - 1), 4.8);
      const q = p.phase + (mirrored ? 5 : 0);
      const a = Math.sin(q * 2.1) * p.flicker, b = Math.sin(q * 3.3 + 1) * p.flicker, e = Math.sin(q * 2.7 + 2) * p.flicker;
      const flame = curves(0, 8, [
        -6, 8, -9, 4, -9, 0, -9, -5, -5 + a, -7, -6 + a * 2.6, -14 - b * 4, -1, -12, 2, -8, 2, -4,
        4, -5, 5, -7, 5 + e * 1.8, -9 - e * 3.4, 8, -6, 9, -3, 9, 0, 9, 5, 5, 8, 0, 8]);
      isolated(() => {
        const top = lid > 0 ? y - 17 * k + 25 * k * lid : y - 34;
        c.beginPath(); c.rect(x - 20, top, 40, 70); c.clip();
        c.translate(x, y + 8 * k); c.scale(k * p.flame, k * p.flame); c.translate(0, -8);
        cutFill(flame, 6 / Math.max(.7, p.flame));
        paint(flame, true, 0, FLAME);
      });
    }

    function jet(x, y, rotation, k) {
      const w = Math.sin(p.phase * 2.3) * 2, v = Math.sin(p.phase * 3.1 + 1) * 2.4;
      const fire = curves(-4, 0, [
        -8, 5, -15, 9, -15, 17, -15, 22, -13, 25, -14 + w, 29 + v, -9, 28, -7, 26, -6, 23, -4, 28, -2, 31, 1 + v * .6, 32 - Math.abs(w),
        3, 30, 5, 27, 6, 23, 8, 26, 10, 27, 14 + w, 28 - v, 13, 24, 15, 21, 15, 16, 15, 9, 8, 5, 4, 0]);
      isolated(() => {
        c.translate(x, y); c.rotate(rotation); c.scale(k, k);
        cutFill(fire, 5);
        paint(fire, true, 0, FLAME);
      });
    }

    const mouth = (y, rx, ry) => {
      if (p.mouth > .04) dot(oval(36, y + ry * p.mouth * .4, rx * (.55 + .45 * p.mouth), ry * p.mouth), 1);
    };
    return { c, on, p, isolated, fill, line, cutFill, cutLine, rim, body, mark, dot, both, shifted, eye, jet, mouth };
  }

  const DRAW = {
    tiger({ on, p, body, both, mark, cutLine, eye, shifted, dot, mouth }) {
      body(OUTLINE.tiger);
      both(() => mark(svg('M25.5 17L28 23'), 4.6));
      mark(svg('M36 15L36 25'), 4.6);
      if (on) both(() => cutLine(svg('M13 52L19 52'), 4.5));
      both(m => eye(22.5, 40, .86, m));
      shifted(0, (on ? 1.5 : 0) - 4 * p.mouth, () => dot(OUTLINE.nose));
      mouth(56, 8.5, 6.5);
    },
    dragon({ c, on, p, isolated, body, both, cutLine, eye, dot, mouth, jet }) {
      const scale = 1 - .2 * p.breath;
      isolated(() => {
        c.translate(36, 0); c.scale(scale, scale); c.translate(-36, 0);
        body(OUTLINE.dragon);
        if (on) cutLine(svg('M36 27L36 35'), 4.5);
        both(m => eye(23, 39.5, .9, m));
        both(() => dot(oval(28.5, 56 - 3 * p.mouth, 3, 2.4), 0));
        mouth(62, 6, 4);
      });
      if (p.breath > .03) jet(36, 64 * scale, 0, .8 * p.breath);
    },
    rabbit({ c, on, p, isolated, fill, both, cutFill, cutLine, rim, eye, shifted, dot, mouth }) {
      const inEar = (m, draw) => {
        const e = m ? p.rightEar : p.leftEar;
        isolated(() => { c.translate(49, 33); c.rotate(mix(.58, 0, e)); c.scale(mix(.95, 1, clamp(e)), mix(.9, 1, e)); draw(); });
      };
      const parts = draw => { draw(OUTLINE.rabbitHead); both(m => inEar(m, () => draw(OUTLINE.rabbitEar))); };
      if (on) {
        parts(path => fill(path, 9.6 * rim));
        both(m => inEar(m, () => cutLine(svg('M1.5 -21L-.5 -9'), 4.5)));
      } else {
        parts(path => fill(path, 9.6));
        parts(path => cutFill(path));
      }
      both(m => eye(22.5, 47.5, .82, m));
      shifted(0, 8 - 3 * p.mouth, () => dot(OUTLINE.nose));
      mouth(62.5, 5, 4);
    },
    turtle({ c, on, p, isolated, fill, line, body, cutFill, cutLine, mark, eye, shifted }) {
      const hidden = 1 - p.out, folded = 1 - p.leg;
      shifted(0, 11 * folded, () => {
        const x = 56 + hidden, y = 28 + 14.5 * hidden;
        if (on) line(arc(42, 51, 55, 51, x + 1, y + 6), 13);
        isolated(() => {
          c.translate(x, y); c.scale(1 - .08 * hidden, 1 - .08 * hidden); c.translate(-56, -28);
          body(OUTLINE.turtleHead, 5.5);
          eye(57 + 2.5 * hidden, 28 + hidden, .82, false, 5.5);
        });
        cutFill(OUTLINE.shell, on ? 9 : 14);
        cutLine(line2(2, 54, 43, 54), 15);
        if (folded < 1) {
          line(line2(10, 57 - 4 * folded, 9, 63 - 10 * folded), 10);
          line(line2(35, 57 - 4 * folded, 36, 63 - 10 * folded), 10);
        }
        if (on) fill(OUTLINE.shell); else line(svg('M1 53C1 28 9 15 22.5 15C36 15 44 28 44 53'), 5);
        line(line2(0, 54, 45, 54), 6);
        mark(svg('M17 25L28 25L33 34L28 43L17 43L12 34Z'), 4);
        mark(svg('M12 34L4 34M33 34L41 34'), 4);
      });
    },
    cat({ c, on, p, isolated, body, both, mark, eye, shifted, dot, mouth }) {
      body(OUTLINE.cat);
      both(() => isolated(() => {
        c.translate(14, 54); c.rotate(p.twitch); c.translate(-14, -54);
        mark(svg(on ? 'M7 50.5L15 51.5' : 'M10 47.5L17 48.5'), 4.2);
        mark(svg(on ? 'M11 62L21 58.5' : 'M14 58L21 56'), 4.2);
      }));
      both(m => eye(22.5, 38, .95, m));
      shifted(p.look, (on ? 2 : -1) - 3 * p.mouth, () => dot(OUTLINE.nose));
      mouth(57, 6.5, 5);
    },
    fox({ on, p, body, both, cutLine, eye, shifted, dot, mouth }) {
      body(OUTLINE.fox);
      if (on) both(() => cutLine(svg('M12 13L15 21'), 4.5));
      both(m => eye(22.5, 38.5, .92, m));
      shifted(p.look * .6, -3 * p.mouth, () => dot(svg(on ? 'M30 54.5L42 54.5L36 61Z' : 'M30.5 53L41.5 53L36 59.5Z')));
      mouth(62, 3.5, 3);
    },
    dog({ c, on, p, isolated, body, fill, line, cutFill, both, eye, shifted }) {
      body(OUTLINE.dog);
      if (on) cutFill(OUTLINE.dogBlaze);
      both(m => eye(on ? 22.5 : 24, 37, .7, m, 5.5));
      shifted(0, -2 * p.mouth, () => {
        fill(oval(36, 48, 6, 4));
        if (p.mouth < .15) line(svg('M36 50L36 56M28.5 56Q32.5 61 36 56.5Q39.5 61 43.5 56'), 3.6);
      });
      if (p.mouth > .04) fill(oval(36, 57 + 2.4 * p.mouth, 3.5 + 3 * p.mouth, 5 * p.mouth));
      both(m => isolated(() => {
        c.translate(53, 17); c.rotate(-.1 * (m ? p.rightEar : p.leftEar)); c.translate(-53, -17);
        if (on) cutFill(OUTLINE.dogEar, 8);
        fill(OUTLINE.dogEar);
      }));
    },
    panda({ on, p, fill, both, cutFill, cutLine, line, body, eye, shifted, dot, mouth }) {
      both(() => fill(oval(13.5, 16, 10, 10)));
      cutFill(OUTLINE.panda, on ? 0 : 3);
      body(OUTLINE.panda);
      const shut = p.lid > .8 || p.flame < .15;
      both(m => {
        if (on) {
          cutFill(oval(22, 39, 11.5, mix(13, 9.5, clamp(p.lid / .8))));
          if (shut) line(svg('M16 38Q22 44 28 38'), 4.4); else eye(22, 39.5, .92, m);
        } else {
          fill(oval(22.5, 39, 11, 9.5));
          cutLine(svg('M16.5 38Q22.5 44 28.5 38'), 4.4);
        }
      });
      shifted(0, (on ? 5 : 3) - 3 * p.mouth, () => dot(OUTLINE.nose));
      mouth(59, 5, 3.5);
    },
    frog({ on, p, body, fill, both, eye, mark, mouth }) {
      body(OUTLINE.frog);
      if (p.croak > .05) fill(oval(36, 63, 17 * p.croak, 8.5 * p.croak));
      both(m => eye(19, on ? 22 : 21.5, .85, m, 5.5));
      if (p.mouth < .12) mark(svg('M17.5 48Q36 62 54.5 48'), 5); else mouth(49, 15, 8);
    },
    owl({ on, body, both, cutLine, line, eye, dot, mouth }) {
      body(OUTLINE.owl);
      if (on) both(() => cutLine(svg('M22 57.5L25 59.5'), 4.4));
      else both(() => line(svg('M36 32Q29 24 17 23'), 4.5));
      both(m => eye(21, on ? 38 : 40, .95, m));
      dot(svg(on ? 'M30 47.5L42 47.5L36 59Z' : 'M30.5 46L41.5 46L36 57Z'));
      mouth(60, 4, 3.5);
    },
    pig({ c, on, p, isolated, body, both, eye, cutFill, line, fill, jet }) {
      const y = on ? 53 : 49;
      body(OUTLINE.pig);
      both(m => eye(21, 35, .88, m));
      isolated(() => {
        c.translate(36 + p.look * 1.5, y); c.scale(1 + .14 * p.snort, 1 - .1 * p.snort); c.translate(-36, -y);
        if (on) cutFill(oval(36, y, 12.5, 8.5)); else line(oval(36, y, 12.5, 8.5), 4.4);
        both(() => fill(oval(31.3, y, 2.4, 3.1)));
      });
      if (p.breath > .05) both(() => jet(26, 58, .75, .45 * p.breath));
    },
  };

  // 얼굴 안쪽에 까는 실루엣. DRAW에서 몸을 그리는 자리와 같다.
  const BACK = {
    rabbit({ c, p, isolated, fill, both }) {
      fill(OUTLINE.rabbitHead);
      both(m => isolated(() => {
        const e = m ? p.rightEar : p.leftEar;
        c.translate(49, 33); c.rotate(mix(.58, 0, e)); c.scale(mix(.95, 1, clamp(e)), mix(.9, 1, e));
        fill(OUTLINE.rabbitEar);
      }));
    },
    turtle({ c, on, p, isolated, fill, shifted }) {
      const hidden = 1 - p.out;
      shifted(0, 11 * (1 - p.leg), () => {
        isolated(() => {
          c.translate(56 + hidden, 28 + 14.5 * hidden); c.scale(1 - .08 * hidden, 1 - .08 * hidden); c.translate(-56, -28);
          fill(OUTLINE.turtleHead);
        });
        fill(on ? OUTLINE.shell : svg('M1 53C1 28 9 15 22.5 15C36 15 44 28 44 53Z'));
      });
    },
    dragon({ c, p, fill }) { const k = 1 - .2 * p.breath; c.translate(36, 0); c.scale(k, k); c.translate(-36, 0); fill(OUTLINE.dragon); },
  };

  /// 캔버스 하나에 한 장을 그린다. face를 주면 뚫린 얼굴 안쪽을 그 색으로 채운다.
  function paint(canvas, id, p, ink, face) {
    const c = canvas.getContext('2d'), side = canvas.width;
    c.setTransform(1, 0, 0, 1, 0, 0);
    c.clearRect(0, 0, side, side);
    c.lineCap = c.lineJoin = 'round';
    // 켜짐 겹(면)이 아래에서 위로 차오른다. 경계는 픽셀에 맞춘다.
    const edge = Math.round(side * (1 - p.fill));
    const layer = (on, y, height) => {
      if (height <= 0) return;
      c.save();
      c.beginPath(); c.rect(0, y, side, height); c.clip();
      c.scale(side / 80, side / 80);
      c.translate(40, 72 + p.y); c.rotate(p.rotation); c.scale(p.scaleX, p.scaleY); c.translate(-36, -68);
      const scale = mix(.93, 1, p.fill) * p.small;
      c.translate(36, 40); c.rotate(p.spin); c.scale(scale, scale); c.translate(-36, -40);
      DRAW[id](pen(c, on, ink, p));
      if (face) {
        c.globalCompositeOperation = 'destination-over';
        const back = pen(c, on, face, p);
        if (BACK[id]) BACK[id](back); else back.fill(OUTLINE[id]);
      }
      c.restore();
    };
    layer(false, 0, edge);
    layer(true, edge, side - edge);
  }

  /// 불꽃이 제각각 이글거리는 해. 60x60 좌표, 4초마다 되풀이된다.
  function sun(canvas, seconds) {
    const c = canvas.getContext('2d'), k = canvas.width / 60;
    c.setTransform(k, 0, 0, k, 0, 0);
    c.clearRect(0, 0, 60, 60);
    const flames = (base, reach, shift, color) => {
      const count = 9, step = 2 * Math.PI / count, turn = seconds % 4 / 4 * 2 * Math.PI;
      const at = (angle, r) => [30 + Math.cos(angle) * r, 30 + Math.sin(angle) * r];
      c.beginPath(); c.moveTo(...at(-step / 2, base));
      for (let i = 0; i < count; i++) {
        const angle = i * step, phase = i * 2.4 + shift;
        const flicker = .68 + .2 * Math.sin(turn * 3 + phase) + .12 * Math.sin(turn * 7 + phase * 1.7);
        c.quadraticCurveTo(...at(angle - step * .3, base + reach * .55), ...at(angle + step * (.3 + .28 * Math.sin(turn * 2 + phase)), base + reach * flicker));
        c.quadraticCurveTo(...at(angle + step * .38, base + reach * .2), ...at(angle + step / 2, base));
      }
      c.closePath(); c.fillStyle = color; c.fill();
    };
    flames(15, 13.5, 0, FLAME);
    flames(13.5, 9, 1.3, '#FFB52E');
    c.beginPath(); c.arc(30, 30, 12.5, 0, 7); c.fillStyle = '#FFE27A'; c.fill();
  }

  return { COLORS, FACE, DURATION, pose, paint, sun };
})();

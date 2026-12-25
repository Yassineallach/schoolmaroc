import * as THREE from 'three';
import { initPhysics } from './physics.js';
import { Engine } from './engine.js';
import { FX } from './fx.js';
import { Audio } from './audio.js';
import { Save, xpForLevel } from './save.js';
import { FollowCam } from './camera.js';
import { Input } from './input.js';
import { Contestant } from './contestant.js';
import { BeanModel } from './bean.js';
import { makePersona } from './ai.js';
import { randomLook, randomNames, COLOR_ITEMS, PATTERNS, HATS, ACCESSORIES, EYES } from './cosmetics.js';
import { Round, FIXED_DT } from './round.js';
import { planShow, courseById } from './courses/index.js';
import { COURSE, mat, stripeTex } from './materials.js';

const isTouch = () => matchMedia('(pointer: coarse)').matches || 'ontouchstart' in window;

export class Game {
  constructor(ui) {
    this.ui = ui;
    this.state = 'boot';
    this.paused = false;
    this.timeScale = 1;
    this.acc = 0;
    this.surfaces = new Map();
    this.hitters = new Map();
    this.charByCollider = new Map();
    this.contestants = [];
    this.round = null;
    this.show = null;
    this.spec = null;
    this.autoplay = new URLSearchParams(location.search).has('autoplay');
    this.fpsSamples = [];
    this.fpsT = 0;
    this.hudT = 0;
    this.time = 0;
  }

  async init(progress) {
    progress(0.1, 'Loading physics…');
    await initPhysics();
    progress(0.35, 'Painting the sky…');
    this.save = new Save();
    const s = this.save.settings;
    this.quality = s.quality === 'auto' ? (isTouch() ? 'medium' : 'high') : s.quality;
    this.engine = new Engine(document.getElementById('view'), this.quality);
    this.fx = new FX(this.engine.scene);
    this.audio = new Audio();
    this.audio.setVolumes(s.music, s.sfx);
    this.cam = new FollowCam(this.engine.camera);
    this.cam.sensitivity = s.sensitivity;
    this.cam.autoAlign = s.autoCam;
    this.input = new Input(document.getElementById('hud'), this.cam);
    if (!isTouch()) document.body.classList.add('desktop');
    progress(0.6, 'Inflating contestants…');
    this.player = new Contestant(this, { id: 0, name: this.save.data.name || 'You', isPlayer: true, look: this.save.look });
    this.buildStage();
    progress(0.85, 'Warming up…');
    await document.fonts?.ready;
    // Warm up shaders so the first round does not hitch.
    this.engine.renderer.compile(this.engine.scene, this.engine.camera);
    progress(1, 'Ready!');
    this.last = performance.now();
    requestAnimationFrame((t) => this.loop(t));
  }

  // ---------- menu stage ----------

  buildStage() {
    const g = new THREE.Group();
    const floor = new THREE.Mesh(new THREE.CylinderGeometry(16, 16, 1, 48), mat('#ffffff', { map: stripeTex('#ffd9ec', '#ffffff', 12, true), rough: 0.5 }));
    floor.position.y = -0.5;
    floor.receiveShadow = true;
    g.add(floor);
    const rim = new THREE.Mesh(new THREE.TorusGeometry(16, 0.5, 10, 64).rotateX(Math.PI / 2), mat(COURSE.edge));
    g.add(rim);
    const podium = new THREE.Mesh(new THREE.CylinderGeometry(1.6, 1.8, 0.7, 32), mat('#ffffff', { map: stripeTex(COURSE.yellow, '#ffffff', 6), rough: 0.4 }));
    podium.position.y = 0.35;
    podium.receiveShadow = true;
    g.add(podium);
    const ring = new THREE.Mesh(new THREE.TorusGeometry(1.7, 0.12, 8, 40).rotateX(Math.PI / 2), mat(COURSE.edge));
    ring.position.y = 0.7;
    g.add(ring);
    this.stage = g;
    this.stageBots = [];
    const looks = Array.from({ length: 7 }, () => randomLook());
    looks.forEach((look, i) => {
      const m = new BeanModel(look);
      const a = -0.4 + (i / 6) * (Math.PI + 0.8) + Math.PI;
      const r = 4.2 + (i % 2) * 1.6;
      m.root.position.set(Math.cos(a) * r, 0.85, Math.sin(a) * r - 1.5);
      m.root.rotation.y = Math.atan2(-m.root.position.x, -m.root.position.z + 3);
      m.hop = Math.random() * 6;
      m.dance = i % 3;
      g.add(m.root);
      this.stageBots.push(m);
    });
    this.engine.scene.add(g);
    g.add(this.player.model.root);
    this.player.model.root.position.set(0, 1.55, 0);
    this.player.model.root.rotation.set(0, 0, 0);
    this.stageYaw = 0;
    this.stageMode = 'menu';
  }

  showStage(on) {
    this.stage.visible = on;
    if (on) {
      this.stage.add(this.player.model.root);
      this.player.model.root.position.set(0, 1.55, 0);
      this.player.model.root.quaternion.identity();
      this.player.model.blob.visible = false;
      this.engine.setSeaLevel(-14);
      this.engine.followSun(new THREE.Vector3(0, 0, 0));
    }
  }

  updateStage(dt) {
    const t = this.time;
    const pm = this.player.model;
    pm.root.rotation.y = this.stageMode === 'custom' ? this.stageYaw : Math.sin(t * 0.6) * 0.35;
    pm.update(dt, { speed: 0, grounded: true, state: 'normal', vy: 0, celebrate: this.stageMode === 'menu' && Math.sin(t * 0.5) > 0.7 });
    for (const m of this.stageBots) {
      m.hop += dt;
      const ph = m.hop;
      if (m.dance === 0) {
        const h = Math.max(0, Math.sin(ph * 4)) * 0.6;
        m.root.position.y = 0.85 + h;
        m.update(dt, { speed: 0, grounded: h < 0.05, state: 'normal', vy: 0, celebrate: false });
      } else if (m.dance === 1) {
        m.update(dt, { speed: 0, grounded: true, state: 'normal', vy: 0, celebrate: true });
      } else {
        m.root.rotation.y += dt * 1.2;
        m.update(dt, { speed: 4, grounded: true, state: 'normal', vy: 0 });
      }
    }
    const cam = this.engine.camera;
    if (this.stageMode === 'custom') {
      const portrait = innerWidth < innerHeight;
      const tx = portrait ? 0 : -1.25;
      cam.position.lerp(new THREE.Vector3(tx, portrait ? 2.6 : 2.2, portrait ? 5.6 : 5.0), Math.min(1, dt * 4));
      cam.lookAt(tx, portrait ? 2.2 : 1.5, 0);
    } else {
      const a = Math.sin(t * 0.15) * 0.3;
      cam.position.lerp(new THREE.Vector3(Math.sin(a) * 10, 3.6, Math.cos(a) * 10), Math.min(1, dt * 2));
      cam.lookAt(0, 1.6, 0);
    }
    if (Math.random() < dt * 0.4 && this.stageMode === 'menu') this.fx.confetti({ x: (Math.random() - 0.5) * 8, y: 4, z: -3 }, 18, 3);
  }

  // ---------- flow ----------

  toMenu() {
    this.endRound();
    this.show = null;
    this.state = 'menu';
    this.stageMode = 'menu';
    this.timeScale = 1;
    this.showStage(true);
    document.body.classList.remove('ingame');
    this.audio.playMusic('menu');
    this.ui.showMenu();
  }

  endRound() {
    if (this.round) {
      this.round.dispose();
      this.round = null;
    }
    this.fx.clear();
    this.spec = null;
    this.paused = false;
  }

  makeBots(n) {
    for (const c of this.contestants) if (!c.isPlayer) c.model.dispose();
    const names = randomNames(n);
    const diff = this.save.settings.difficulty;
    const bots = [];
    for (let i = 0; i < n; i++) {
      const c = new Contestant(this, { id: i + 1, name: names[i], look: randomLook() });
      c.persona = makePersona(diff);
      bots.push(c);
    }
    return bots;
  }

  startShow(kind, practiceId = null) {
    this.audio.unlock();
    this.player.name = this.save.data.name || 'You';
    this.player.model.setLook(this.save.look);
    this.player.look = this.save.look;
    this.player.persona = makePersona('hard');
    const bots = this.makeBots(31);
    this.contestants = [this.player, ...bots];
    let plan;
    if (practiceId) {
      const def = courseById(practiceId);
      const target = def.type === 'final' ? 1 : def.type === 'survival' ? 16 : 20;
      plan = [{ def, target, isFinal: def.type === 'final' }];
    } else plan = planShow(kind, this.save.settings.qualifyMode || 'normal');
    this.show = { kind, practice: !!practiceId, practiceId, plan, idx: 0, alive: [...this.contestants], qualifiedRounds: 0, won: false, reachedFinal: false, out: false };
    this.nextRound();
  }

  nextRound() {
    const show = this.show;
    const r = show.plan[show.idx];
    this.endRound();
    this.showStage(false);
    document.body.classList.add('ingame');
    this.state = 'intro';
    const participants = show.alive;
    const round = new Round(this, r.def, participants, r.target, { isFinal: r.isFinal, index: show.idx, total: show.plan.length });
    this.round = round;
    round.build();
    if (r.isFinal) show.reachedFinal = true;
    this.input.reset();
    const pp = this.player.pos;
    this.engine.followSun(new THREE.Vector3(pp.x, pp.y, pp.z));
    this.cam.startFlyover(round.course.flyover, 4.6);
    this.cam.shakeAmt = 0;
    this.audio.playMusic(r.isFinal ? 'final' : r.def.type === 'survival' ? 'survival' : 'race');
    this.audio.play('whoosh');
    this.ui.showIntro(round, show);
    this.introT = 4.8;
    this.lastCount = null;
  }

  beginPlay() {
    this.state = 'round';
    this.cam.mode = 'follow';
    const p = this.player.pos;
    this.cam.snap(p, 0);
    this.round.start();
    this.ui.showHud(this.round);
    this.input.enabled = true;
  }

  onGo() {
    this.ui.bigMsg('GO!', 'gold', 900);
    this.audio.play('go');
  }

  onPlayerQualified(round) {
    if (round.mode === 'race') {
      this.ui.bigMsg(round.isFinal ? 'WINNER!' : 'QUALIFIED!', 'good', 1800);
      this.audio.play('qualify');
      this.fx.confetti(this.player.pos, 50, 4);
      this.player.celebrate = true;
      if (!round.isFinal) setTimeout(() => this.round === round && round.phase === 'play' && this.ui.toast('Tap › to watch the others'), 2200);
      this.ui.setSpectate(true, true);
    }
  }

  onPlayerEliminated(round, c, atEnd = false) {
    this.player.sad = true;
    if (!atEnd) {
      this.audio.play('eliminated');
      this.ui.bigMsg('ELIMINATED', 'bad', 1500);
      setTimeout(() => {
        if (this.round === round && round.phase === 'play') this.ui.showEliminated();
      }, 1700);
    }
  }

  onRoundOver(round) {
    this.ui.bigMsg('ROUND OVER!', '', 2200);
    this.audio.play('beep');
    this.input.enabled = false;
    this.ui.hideEliminated();
  }

  onRoundEnd(round) {
    const show = this.show;
    if (!show) return;
    const playerQ = this.player.status === 'qualified';
    if (round.isFinal && playerQ) {
      this.startVictory();
      return;
    }
    if (playerQ) show.qualifiedRounds++;
    else show.out = true;
    this.state = 'results';
    this.audio.playMusic('results');
    this.ui.showResults(round, show, playerQ);
  }

  resultsContinue() {
    const show = this.show;
    const round = this.round;
    if (!show) return this.toMenu();
    if (show.practice) {
      this.toRewards();
      return;
    }
    if (show.out || round.isFinal) {
      this.toRewards();
      return;
    }
    show.alive = [...round.qualified];
    show.idx++;
    for (const c of show.alive) {
      c.celebrate = false;
      c.sad = false;
    }
    this.player.celebrate = false;
    this.nextRound();
  }

  startVictory() {
    this.show.won = true;
    this.state = 'victory';
    this.audio.stopMusic();
    this.audio.play('victory');
    setTimeout(() => this.state === 'victory' && this.audio.playMusic('results'), 3200);
    this.cam.mode = 'orbit';
    this.cam.dist = 6.5;
    this.cam.pitch = 0.25;
    this.player.celebrate = true;
    this.victoryT = 0;
    this.ui.showVictory();
  }

  toRewards() {
    const show = this.show;
    const p = this.save.progress;
    const lines = [];
    let xp = 0;
    let unlocked = [];
    if (show && !show.practice) {
      lines.push(['Show played', 40]);
      if (show.qualifiedRounds) lines.push([`Rounds qualified ×${show.qualifiedRounds}`, show.qualifiedRounds * 60]);
      if (show.reachedFinal) lines.push(['Reached the final', 100]);
      if (show.won) lines.push(['Show winner!', 500]);
      xp = lines.reduce((a, l) => a + l[1], 0);
      const before = { level: p.level, wins: p.wins };
      p.shows++;
      p.roundsQualified += show.qualifiedRounds;
      if (show.won) p.wins++;
      const levels = this.save.addXp(xp);
      unlocked = this.newUnlocks(before, { level: p.level, wins: p.wins });
      if (levels.length || unlocked.length) this.audio.play('unlock');
    } else {
      lines.push(['Practice run', 0]);
    }
    this.save.write();
    this.state = 'rewards';
    this.ui.showRewards({ lines, xp, level: p.level, xpNow: p.xp, xpNeed: xpForLevel(p.level), unlocked, won: show?.won, practice: show?.practice });
  }

  newUnlocks(before, after) {
    const out = [];
    const all = [...COLOR_ITEMS, ...PATTERNS, ...HATS, ...ACCESSORIES, ...EYES];
    for (const it of all) {
      const u = it.unlock;
      if (!u) continue;
      const was = (!u.level || before.level >= u.level) && (!u.wins || before.wins >= u.wins);
      const now = (!u.level || after.level >= u.level) && (!u.wins || after.wins >= u.wins);
      if (!was && now) out.push(it.name);
    }
    return out;
  }

  playAgain() {
    const show = this.show;
    if (show?.practice) this.startShow('practice', show.practiceId);
    else this.startShow(show?.kind || 'classic');
  }

  // ---------- pause / spectate ----------

  pause() {
    if (this.state !== 'round' && this.state !== 'intro') return;
    this.paused = true;
    this.input.reset();
    this.ui.showPause(true);
  }

  resume() {
    this.paused = false;
    this.last = performance.now();
    this.ui.showPause(false);
  }

  quitShow() {
    this.resume();
    this.toMenu();
  }

  isWatching(c) {
    return this.camTarget() === c;
  }

  camTarget() {
    if (this.spec && this.spec.body) return this.spec;
    return this.player;
  }

  specCycle(dir) {
    const list = this.round?.contestants.filter((c) => c.body && !c.hidden && c.status !== 'eliminated') || [];
    if (!list.length) return;
    let i = list.indexOf(this.spec || this.player);
    i = (i + dir + list.length) % list.length;
    this.spec = list[i] === this.player ? null : list[i];
    this.ui.setSpecName((this.spec || this.player).name);
  }

  spectateOn() {
    this.ui.hideEliminated();
    this.ui.setSpectate(true);
    this.specCycle(1);
  }

  toggleFast() {
    this.timeScale = this.timeScale > 1 ? 1 : 3;
    this.ui.setFast(this.timeScale > 1);
  }

  leaveShow() {
    if (!this.show) return this.toMenu();
    this.show.out = this.player.status !== 'qualified' || true;
    if (this.player.status === 'qualified' && this.round && this.round.phase !== 'over') {
      // Qualified players skip ahead: finish the round instantly.
      this.round.end();
      return;
    }
    this.ui.hideEliminated();
    this.toRewards();
  }

  shake(a) {
    this.cam.shakeAmt = Math.max(this.cam.shakeAmt, a);
  }

  applySettings() {
    const s = this.save.settings;
    this.audio.setVolumes(s.music, s.sfx);
    this.cam.sensitivity = s.sensitivity;
    this.cam.autoAlign = s.autoCam;
    const q = s.quality === 'auto' ? this.quality : s.quality;
    if (q !== this.engine.quality) {
      this.quality = q;
      this.engine.setQuality(q);
    }
    document.documentElement.style.setProperty('--ctrl', s.controlSize);
    document.getElementById('hud').classList.toggle('lefty', !!s.leftHanded);
    document.getElementById('fps').style.display = s.showFps ? 'block' : 'none';
    this.player.name = this.save.data.name || 'You';
  }

  // ---------- main loop ----------

  loop(now) {
    requestAnimationFrame((t) => this.loop(t));
    let dt = (now - this.last) / 1000;
    this.last = now;
    if (dt > 0.1) dt = 0.1;
    if (dt <= 0) return;
    this.time += dt;
    this.trackFps(dt);

    const round = this.round;
    const active = round && (this.state === 'intro' || this.state === 'round' || this.state === 'victory' || this.state === 'results');
    if (active && !this.paused) {
      if (this.state === 'intro') {
        this.introT -= dt;
        if (this.introT <= 0) this.beginPlay();
      }
      // player input
      const pl = this.player;
      if (this.state === 'round' && this.input.enabled && !this.autoplay) {
        const m = this.input.sample();
        pl.input.x = m.x;
        pl.input.z = m.z;
        if (this.input.jump) {
          pl.input.jump = true;
          this.input.jump = false;
        }
        if (this.input.dive) {
          pl.input.dive = true;
          this.input.dive = false;
        }
        pl.input.grab = this.input.grab;
      } else if (!this.autoplay) {
        pl.input.x = pl.input.z = 0;
        pl.input.grab = false;
      }
      if (this.state !== 'results') {
        this.acc += dt * this.timeScale;
        let steps = 0;
        const maxSteps = this.timeScale > 1 ? 8 : 4;
        while (this.acc >= FIXED_DT && steps < maxSteps) {
          round.fixedStep(FIXED_DT);
          this.acc -= FIXED_DT;
          steps++;
        }
        if (steps >= maxSteps) this.acc = 0;
      }
      for (const c of round.contestants) c.render(dt);

      // countdown
      if (this.state === 'round' && round.phase === 'countdown') {
        const n = Math.ceil(round.countdown);
        if (n !== this.lastCount && n > 0 && n <= 3) {
          this.lastCount = n;
          this.ui.bigMsg(String(n), '', 800);
          this.audio.play('beep');
        }
      }

      // camera
      if (this.cam.mode === 'fly') this.cam.update(dt, this.player.pos);
      else {
        const tg = this.state === 'victory' ? this.player : this.camTarget();
        const p = tg.body ? tg.pos : tg.model.root.position;
        const v = tg.body ? tg.vel : { x: 0, z: 0 };
        this.cam.update(dt, p, false, Math.hypot(v.x, v.z) > 2 && tg.status === 'active');
        this.engine.followSun(this.cam.smoothTarget);
      }
      this.audio.setListener(this.camTarget().body ? this.camTarget().pos : this.engine.camera.position);

      if (this.state === 'victory') {
        this.victoryT += dt;
        if (this.victoryT > 0.6) {
          this.victoryT = 0;
          const p = this.player.pos;
          this.fx.confetti({ x: p.x, y: p.y + 3, z: p.z }, 30, 5);
        }
      }

      this.hudT -= dt;
      if (this.hudT <= 0 && this.state === 'round') {
        this.hudT = 0.2;
        this.ui.updateHud(round);
      }
    } else if (!round || this.state === 'menu' || this.state === 'boot' || this.state === 'rewards') {
      this.updateStage(dt);
    }

    this.fx.update(dt);
    this.engine.tick(dt, this.time);
    this.engine.render();
  }

  trackFps(dt) {
    this.fpsSamples.push(dt);
    this.fpsT += dt;
    if (this.fpsT >= 1) {
      const avg = this.fpsSamples.reduce((a, b) => a + b, 0) / this.fpsSamples.length;
      const fps = Math.round(1 / avg);
      this.fpsSamples.length = 0;
      this.fpsT = 0;
      this.ui.setFps(fps);
      // Auto quality: step down when a round runs slowly for several seconds.
      if (this.save.settings.quality === 'auto' && this.state === 'round' && !this.paused) {
        this.slowSecs = fps < 40 ? (this.slowSecs || 0) + 1 : 0;
        if (this.slowSecs >= 4 && this.quality !== 'low') {
          this.quality = this.quality === 'high' ? 'medium' : 'low';
          this.engine.setQuality(this.quality);
          this.slowSecs = 0;
          this.ui.toast('Graphics lowered for smoother play');
        }
      }
    }
  }
}

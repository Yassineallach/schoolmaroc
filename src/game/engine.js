import * as THREE from 'three';
import { RoomEnvironment } from 'three/addons/environments/RoomEnvironment.js';
import { mergeGeometries } from 'three/addons/utils/BufferGeometryUtils.js';

export const QUALITY = {
  low: { pixelRatio: 1, shadows: false, shadowSize: 0, antialias: false },
  medium: { pixelRatio: 1.5, shadows: true, shadowSize: 1024, antialias: false },
  high: { pixelRatio: 2, shadows: true, shadowSize: 2048, antialias: true },
};

export class Engine {
  constructor(container, quality = 'medium') {
    this.container = container;
    this.quality = quality;
    const q = QUALITY[quality];
    this.renderer = new THREE.WebGLRenderer({ antialias: q.antialias, powerPreference: 'high-performance' });
    this.renderer.outputColorSpace = THREE.SRGBColorSpace;
    this.renderer.toneMapping = THREE.ACESFilmicToneMapping;
    this.renderer.toneMappingExposure = 1.08;
    this.renderer.shadowMap.type = THREE.PCFSoftShadowMap;
    container.appendChild(this.renderer.domElement);

    this.scene = new THREE.Scene();
    const pmrem = new THREE.PMREMGenerator(this.renderer);
    this.scene.environment = pmrem.fromScene(new RoomEnvironment(), 0.04).texture;
    this.scene.environmentIntensity = 0.55;
    pmrem.dispose();

    this.camera = new THREE.PerspectiveCamera(62, 1, 0.1, 700);

    this.hemi = new THREE.HemisphereLight('#cfefff', '#ffc6e2', 1.5);
    this.scene.add(this.hemi);
    this.sun = new THREE.DirectionalLight('#fff1dc', 2.3);
    this.sun.position.set(30, 60, 20);
    const sc = this.sun.shadow.camera;
    sc.left = -32;
    sc.right = 32;
    sc.top = 32;
    sc.bottom = -32;
    sc.near = 1;
    sc.far = 160;
    this.sun.shadow.bias = -0.0008;
    this.sun.shadow.normalBias = 0.03;
    this.scene.add(this.sun, this.sun.target);
    this.sunOffset = new THREE.Vector3(30, 60, 20);

    this.scene.fog = new THREE.Fog('#ffd9f0', 140, 520);
    this.buildSky();
    this.buildBackdrop();
    this.buildSea();

    this.setQuality(quality);
    this.resize();
    window.addEventListener('resize', () => this.resize());
    window.addEventListener('orientationchange', () => setTimeout(() => this.resize(), 200));
  }

  setQuality(quality) {
    this.quality = quality;
    const q = QUALITY[quality];
    this.renderer.setPixelRatio(Math.min(window.devicePixelRatio || 1, q.pixelRatio));
    this.renderer.shadowMap.enabled = q.shadows;
    this.sun.castShadow = q.shadows;
    if (q.shadows) {
      this.sun.shadow.mapSize.set(q.shadowSize, q.shadowSize);
      if (this.sun.shadow.map) {
        this.sun.shadow.map.dispose();
        this.sun.shadow.map = null;
      }
    }
    this.scene.traverse((o) => {
      if (o.material) o.material.needsUpdate = true;
    });
    this.resize();
  }

  resize() {
    const w = this.container.clientWidth || window.innerWidth;
    const h = this.container.clientHeight || window.innerHeight;
    this.renderer.setSize(w, h);
    this.camera.aspect = w / h;
    // Portrait screens need a wider vertical view to keep the course readable.
    this.camera.fov = w < h ? 78 : 62;
    this.camera.updateProjectionMatrix();
  }

  followSun(target) {
    this.sun.position.copy(target).add(this.sunOffset);
    this.sun.target.position.copy(target);
  }

  buildSky() {
    const geo = new THREE.SphereGeometry(600, 32, 16);
    const mat = new THREE.ShaderMaterial({
      side: THREE.BackSide,
      depthWrite: false,
      fog: false,
      uniforms: {
        top: { value: new THREE.Color('#3fb4ff') },
        mid: { value: new THREE.Color('#9fdcff') },
        bottom: { value: new THREE.Color('#ffd4ef') },
      },
      vertexShader: `varying vec3 vP; void main(){ vP = normalize(position); gl_Position = projectionMatrix * modelViewMatrix * vec4(position,1.0); }`,
      fragmentShader: `uniform vec3 top; uniform vec3 mid; uniform vec3 bottom; varying vec3 vP;
        void main(){ float h = vP.y; vec3 c = h > 0.0 ? mix(mid, top, smoothstep(0.0, 0.55, h)) : mix(mid, bottom, smoothstep(0.0, 0.25, -h));
        c = mix(bottom, c, smoothstep(-0.05, 0.12, h) * 0.6 + 0.4);
        gl_FragColor = vec4(c, 1.0); }`,
    });
    this.sky = new THREE.Mesh(geo, mat);
    this.sky.renderOrder = -10;
    this.scene.add(this.sky);
  }

  buildBackdrop() {
    // Puffy clouds and floating candy islands give the arena a sense of place without heavy draw cost.
    const group = new THREE.Group();
    const parts = [];
    for (let i = 0; i < 7; i++) {
      const s = new THREE.SphereGeometry(1, 12, 10);
      s.scale(1 + Math.random() * 0.6, 0.7 + Math.random() * 0.4, 1);
      s.translate((i - 3) * 1.1, Math.random() * 0.4, Math.random() * 0.6);
      parts.push(s);
    }
    const cloudGeo = mergeGeometries(parts);
    const cloudMat = new THREE.MeshStandardMaterial({ color: '#ffffff', roughness: 1, emissive: '#ffe6f6', emissiveIntensity: 0.45 });
    const clouds = new THREE.InstancedMesh(cloudGeo, cloudMat, 26);
    const m = new THREE.Matrix4();
    const q = new THREE.Quaternion();
    for (let i = 0; i < 26; i++) {
      const a = (i / 26) * Math.PI * 2 + Math.random() * 0.2;
      const r = 230 + Math.random() * 120;
      const s = 8 + Math.random() * 10;
      q.setFromAxisAngle(new THREE.Vector3(0, 1, 0), Math.random() * Math.PI);
      m.compose(new THREE.Vector3(Math.cos(a) * r, -20 + Math.random() * 90, Math.sin(a) * r - 80), q, new THREE.Vector3(s, s, s));
      clouds.setMatrixAt(i, m);
    }
    group.add(clouds);

    const deco = [
      new THREE.TorusGeometry(1, 0.42, 12, 24),
      new THREE.IcosahedronGeometry(1, 1),
      new THREE.CylinderGeometry(0.9, 0.9, 0.6, 20),
      new THREE.OctahedronGeometry(1, 0),
      new THREE.CapsuleGeometry(0.6, 1, 6, 12),
    ];
    const cols = ['#ff6fae', '#ffd23f', '#4cc9f0', '#8b5cf6', '#3ccf7a', '#ff8c42'];
    this.floaters = [];
    for (let i = 0; i < 22; i++) {
      const geo = deco[i % deco.length];
      const mesh = new THREE.Mesh(geo, new THREE.MeshStandardMaterial({ color: cols[i % cols.length], roughness: 0.35, flatShading: i % deco.length === 3 }));
      const a = (i / 22) * Math.PI * 2;
      const r = 150 + Math.random() * 90;
      mesh.position.set(Math.cos(a) * r, -10 + Math.random() * 70, Math.sin(a) * r - 80);
      mesh.scale.setScalar(5 + Math.random() * 9);
      mesh.rotation.set(Math.random() * 3, Math.random() * 3, 0);
      mesh.userData.spin = (Math.random() - 0.5) * 0.3;
      mesh.userData.baseY = mesh.position.y;
      group.add(mesh);
      this.floaters.push(mesh);
    }
    this.backdrop = group;
    this.scene.add(group);
  }

  buildSea() {
    const geo = new THREE.PlaneGeometry(1400, 1400, 1, 1);
    geo.rotateX(-Math.PI / 2);
    this.seaMat = new THREE.ShaderMaterial({
      fog: true,
      uniforms: {
        time: { value: 0 },
        a: { value: new THREE.Color('#ff7ac0') },
        b: { value: new THREE.Color('#c46bff') },
        ...THREE.UniformsLib.fog,
      },
      vertexShader: `varying vec2 vUv; varying vec3 vW;
        #include <fog_pars_vertex>
        void main(){ vec4 w = modelMatrix * vec4(position,1.0); vW = w.xyz; vec4 mvPosition = viewMatrix * w; gl_Position = projectionMatrix * mvPosition;
        #include <fog_vertex>
        }`,
      fragmentShader: `uniform float time; uniform vec3 a; uniform vec3 b; varying vec3 vW;
        #include <fog_pars_fragment>
        void main(){ float w = sin(vW.x*0.08 + time*0.9) * cos(vW.z*0.07 - time*0.7) + sin((vW.x+vW.z)*0.03 + time*0.4);
        float bands = smoothstep(0.35, 0.45, fract(w*0.5 + 0.5));
        vec3 c = mix(a, b, 0.5 + 0.5*sin(vW.z*0.01 + time*0.2));
        c = mix(c, vec3(1.0,0.85,0.95), bands*0.35);
        gl_FragColor = vec4(c, 1.0);
        #include <fog_fragment>
        }`,
    });
    this.sea = new THREE.Mesh(geo, this.seaMat);
    this.sea.position.y = -14;
    this.scene.add(this.sea);
  }

  setSeaLevel(y) {
    this.sea.position.y = y;
  }

  tick(dt, t) {
    this.seaMat.uniforms.time.value = t;
    for (const f of this.floaters) {
      f.rotation.y += f.userData.spin * dt;
      f.position.y = f.userData.baseY + Math.sin(t * 0.3 + f.position.x) * 2;
    }
    this.sky.position.copy(this.camera.position);
  }

  render() {
    this.renderer.render(this.scene, this.camera);
  }
}

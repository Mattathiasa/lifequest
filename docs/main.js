/* ── LifeQuest landing — Three.js canvas + GSAP animations ───────────────── */

// ── Three.js particle scene ──────────────────────────────────────────────────

class ThreeScene {
  constructor() {
    this.canvas = document.getElementById('bg-canvas');
    if (!this.canvas || typeof THREE === 'undefined') return;

    this.isMobile = window.innerWidth < 768;
    this.reducedMotion = window.matchMedia(
      '(prefers-reduced-motion: reduce)'
    ).matches;

    this._setup();
    this._initParticles();
    if (!this.isMobile) this._initLines();
    this._onResize = this._onResize.bind(this);
    this._animate = this._animate.bind(this);
    window.addEventListener('resize', this._onResize);

    if (this.reducedMotion) {
      this.renderer.render(this.scene, this.camera);
    } else {
      this._raf = requestAnimationFrame(this._animate);
    }
  }

  _setup() {
    const w = window.innerWidth;
    const h = window.innerHeight;

    this.renderer = new THREE.WebGLRenderer({
      canvas: this.canvas,
      alpha: true,
      antialias: true,
      powerPreference: 'low-power',
    });
    this.renderer.setSize(w, h);
    this.renderer.setPixelRatio(Math.min(window.devicePixelRatio, 2));

    this.scene = new THREE.Scene();

    // Orthographic camera — coordinates map 1:1 to screen pixels
    this.camera = new THREE.OrthographicCamera(
      -w / 2, w / 2, h / 2, -h / 2, 0.1, 100
    );
    this.camera.position.z = 10;
  }

  _initParticles() {
    const count = this.isMobile ? 30 : 80;
    this.particleCount = count;
    const w = window.innerWidth;
    const h = window.innerHeight;

    const positions = new Float32Array(count * 3);
    const colors    = new Float32Array(count * 3);
    const sizes     = new Float32Array(count);

    const accent = new THREE.Color('#C7F022');
    const slate  = new THREE.Color('#7789AB');

    this.pData = [];
    for (let i = 0; i < count; i++) {
      const isLarge = Math.random() < 0.25;
      const x = (Math.random() - 0.5) * w;
      const y = (Math.random() - 0.5) * h;
      positions[i * 3]     = x;
      positions[i * 3 + 1] = y;
      positions[i * 3 + 2] = 0;

      const c = isLarge ? accent : slate;
      colors[i * 3]     = c.r;
      colors[i * 3 + 1] = c.g;
      colors[i * 3 + 2] = c.b;

      sizes[i] = isLarge ? 4 + Math.random() * 4 : 1.5 + Math.random() * 2;

      this.pData.push({
        x, y,
        vx: (Math.random() - 0.5) * 0.18,
        vy: 0.25 + Math.random() * 0.45,
        phase: Math.random() * Math.PI * 2,
        isLarge,
      });
    }

    const geo = new THREE.BufferGeometry();
    geo.setAttribute('position', new THREE.BufferAttribute(positions, 3));
    geo.setAttribute('color',    new THREE.BufferAttribute(colors,    3));
    geo.setAttribute('size',     new THREE.BufferAttribute(sizes,     1));

    const mat = new THREE.PointsMaterial({
      size: 5,
      vertexColors: true,
      transparent: true,
      opacity: 0.65,
      sizeAttenuation: false,
    });

    this.points = new THREE.Points(geo, mat);
    this.scene.add(this.points);
  }

  _initLines() {
    const maxSegs = this.particleCount * this.particleCount;
    this._linePos  = new Float32Array(maxSegs * 6);
    this._lineCol  = new Float32Array(maxSegs * 6);

    const geo = new THREE.BufferGeometry();
    geo.setAttribute('position', new THREE.BufferAttribute(this._linePos, 3));
    geo.setAttribute('color',    new THREE.BufferAttribute(this._lineCol, 3));
    this._lineGeo = geo;

    const mat = new THREE.LineBasicMaterial({
      vertexColors: true,
      transparent: true,
      opacity: 1,
      blending: THREE.AdditiveBlending,
    });

    this.lines = new THREE.LineSegments(geo, mat);
    this.scene.add(this.lines);
  }

  _updateLines() {
    const maxDist = 160;
    const pd = this.pData;
    // Accent colour components (pre-normalised)
    const ar = 199 / 255, ag = 240 / 255, ab = 34 / 255;
    let idx = 0;

    for (let i = 0; i < pd.length; i++) {
      for (let j = i + 1; j < pd.length; j++) {
        const dx = pd[i].x - pd[j].x;
        const dy = pd[i].y - pd[j].y;
        const d  = Math.sqrt(dx * dx + dy * dy);
        if (d >= maxDist) continue;

        const a = (1 - d / maxDist) * 0.18;
        const b = idx * 6;
        this._linePos[b]   = pd[i].x; this._linePos[b+1] = pd[i].y; this._linePos[b+2] = 0;
        this._linePos[b+3] = pd[j].x; this._linePos[b+4] = pd[j].y; this._linePos[b+5] = 0;
        this._lineCol[b]   = ar * a;  this._lineCol[b+1] = ag * a;  this._lineCol[b+2] = ab * a;
        this._lineCol[b+3] = ar * a;  this._lineCol[b+4] = ag * a;  this._lineCol[b+5] = ab * a;
        idx++;
      }
    }

    this._lineGeo.setDrawRange(0, idx * 2);
    this._lineGeo.attributes.position.needsUpdate = true;
    this._lineGeo.attributes.color.needsUpdate    = true;
  }

  _animate(ts) {
    this._raf = requestAnimationFrame(this._animate);
    const t  = ts * 0.001;
    const w  = window.innerWidth;
    const h  = window.innerHeight;
    const pa = this.points.geometry.attributes.position.array;

    for (let i = 0; i < this.particleCount; i++) {
      const p = this.pData[i];
      p.x += p.vx;
      p.y += p.vy + Math.sin(t + p.phase) * 0.12;

      // Wrap vertically (drift upward)
      if (p.y >  h / 2 + 12) { p.y = -h / 2 - 12; p.x = (Math.random() - 0.5) * w; }
      // Wrap horizontally
      if (p.x >  w / 2 + 12) p.x = -w / 2 - 12;
      if (p.x < -w / 2 - 12) p.x =  w / 2 + 12;

      pa[i * 3]     = p.x;
      pa[i * 3 + 1] = p.y;
    }

    this.points.geometry.attributes.position.needsUpdate = true;
    if (!this.isMobile) this._updateLines();
    this.renderer.render(this.scene, this.camera);
  }

  _onResize() {
    const w = window.innerWidth;
    const h = window.innerHeight;
    this.camera.left   = -w / 2;
    this.camera.right  =  w / 2;
    this.camera.top    =  h / 2;
    this.camera.bottom = -h / 2;
    this.camera.updateProjectionMatrix();
    this.renderer.setSize(w, h);
    this.renderer.setPixelRatio(Math.min(window.devicePixelRatio, 2));
    this.isMobile = w < 768;
  }

  destroy() {
    cancelAnimationFrame(this._raf);
    window.removeEventListener('resize', this._onResize);
    this.renderer.dispose();
  }
}

// ── GSAP animations ──────────────────────────────────────────────────────────

function initAnimations() {
  if (typeof gsap === 'undefined') return;

  gsap.registerPlugin(ScrollTrigger);

  const reduced = window.matchMedia('(prefers-reduced-motion: reduce)').matches;
  if (reduced) return; // CSS fallback handles visibility

  // ── Load timeline ──────────────────────────────────────────────────────────
  const tl = gsap.timeline({ defaults: { ease: 'power3.out' } });

  tl.to('#nav', { autoAlpha: 1, y: 0, duration: 0.5 }, 0)
    .to('.hero-eyebrow', { autoAlpha: 1, y: 0, duration: 0.6 }, 0.25)
    .to('.hero-title .word', {
      autoAlpha: 1,
      y: 0,
      stagger: 0.07,
      duration: 0.7,
    }, 0.35)
    .to('.hero-sub', { autoAlpha: 1, y: 0, duration: 0.7 }, 0.65)
    .to('.phone-wrap', { autoAlpha: 1, y: 0, duration: 1.0 }, 0.45)
    .to('#waitlist-form', { autoAlpha: 1, y: 0, duration: 0.6 }, 1.1);

  // Set initial from-states for load timeline
  gsap.set('#nav',             { y: -24 });
  gsap.set('.hero-eyebrow',    { y: 10 });
  gsap.set('.hero-title .word',{ y: 50 });
  gsap.set('.hero-sub',        { y: 16 });
  gsap.set('.phone-wrap',      { y: 80 });
  gsap.set('#waitlist-form',   { y: 20 });

  // ── Phone parallax on hero scroll ──────────────────────────────────────────
  gsap.to('.phone-wrap', {
    y: -50,
    ease: 'none',
    scrollTrigger: {
      trigger: '.hero',
      start: 'top top',
      end: 'bottom top',
      scrub: true,
    },
  });

  // ── Feature cards ──────────────────────────────────────────────────────────
  gsap.fromTo('.feature-card',
    { autoAlpha: 0, y: 40 },
    {
      autoAlpha: 1,
      y: 0,
      stagger: 0.09,
      duration: 0.65,
      ease: 'power3.out',
      scrollTrigger: {
        trigger: '.features',
        start: 'top 78%',
      },
    }
  );

  // ── Steps ──────────────────────────────────────────────────────────────────
  gsap.fromTo('.step',
    { autoAlpha: 0, x: -28 },
    {
      autoAlpha: 1,
      x: 0,
      stagger: 0.16,
      duration: 0.65,
      ease: 'power3.out',
      scrollTrigger: {
        trigger: '.how-it-works',
        start: 'top 78%',
      },
    }
  );

  // ── Stats counters ─────────────────────────────────────────────────────────
  document.querySelectorAll('.stat-number[data-target]').forEach((el) => {
    const target = parseInt(el.dataset.target, 10);
    const obj = { val: 0 };
    ScrollTrigger.create({
      trigger: '.stats',
      start: 'top 82%',
      once: true,
      onEnter: () => {
        gsap.to(obj, {
          val: target,
          duration: 1.6,
          ease: 'power2.out',
          onUpdate() {
            el.textContent = Math.round(obj.val);
          },
        });
      },
    });
  });

  // ── CTA section ────────────────────────────────────────────────────────────
  gsap.set('.cta', { scale: 0.97 });
  gsap.to('.cta', {
    autoAlpha: 1,
    scale: 1,
    duration: 0.7,
    ease: 'power3.out',
    scrollTrigger: {
      trigger: '.cta',
      start: 'top 82%',
    },
  });
}

// ── Waitlist form logic ───────────────────────────────────────────────────────

const FORM_ENDPOINT = ''; // e.g. 'https://formspree.io/f/YOUR_ID'

function handleForm(formId) {
  const form = document.getElementById(formId);
  if (!form) return;

  form.addEventListener('submit', async (e) => {
    e.preventDefault();
    const input = form.querySelector('input[type="email"]');
    const btn   = form.querySelector('button');
    const email = input.value.trim();
    if (!email) return;

    const original = btn.textContent;

    if (FORM_ENDPOINT) {
      btn.textContent = 'Joining…';
      btn.disabled = true;
      try {
        const res = await fetch(FORM_ENDPOINT, {
          method: 'POST',
          headers: { 'Content-Type': 'application/json' },
          body: JSON.stringify({ email }),
        });
        btn.textContent = res.ok ? 'You\'re in ✦' : 'Try again';
        if (res.ok) input.value = '';
      } catch {
        btn.textContent = 'Try again';
      }
      setTimeout(() => {
        btn.textContent = original;
        btn.disabled = false;
      }, 3200);
    } else {
      window.location.href =
        'mailto:mattathiasabraham@gmail.com?subject=LifeQuest%20Waitlist&body=' +
        encodeURIComponent('Waitlist signup: ' + email);
      btn.textContent = 'Email opened ✦';
      setTimeout(() => { btn.textContent = original; }, 3200);
    }
  });
}

// ── Boot ──────────────────────────────────────────────────────────────────────

document.addEventListener('DOMContentLoaded', () => {
  new ThreeScene();
  initAnimations();
  handleForm('waitlist-form');
  handleForm('cta-form');
});

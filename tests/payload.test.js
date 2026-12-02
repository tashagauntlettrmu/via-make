// Runs the injection layer inside a VM context that mimics a WKWebView page.
const fs = require("fs");
const path = require("path");
const vm = require("vm");

const SRC = fs.readFileSync(path.join(__dirname, "..", "App", "Engine", "payload.js"), "utf8");

const failures = [];
function check(name, actual, expected) {
  const ok = JSON.stringify(actual) === JSON.stringify(expected);
  if (!ok) failures.push(`${name}: got ${JSON.stringify(actual)} want ${JSON.stringify(expected)}`);
  console.log(`${ok ? "PASS" : "FAIL"}  ${name} => ${typeof actual === "object" ? "[object]" : JSON.stringify(actual)}`);
}

function contextFor(profile) {
  function Navigator() {}
  Navigator.prototype.userAgent = "native-ua";
  Navigator.prototype.platform = "iPhone";
  Navigator.prototype.languages = ["en-US"];
  Navigator.prototype.hardwareConcurrency = 2;
  Navigator.prototype.deviceMemory = 2;
  Navigator.prototype.maxTouchPoints = 5;

  function Screen() {}
  Screen.prototype.width = 1024;
  Screen.prototype.height = 768;
  Screen.prototype.availWidth = 1024;
  Screen.prototype.availHeight = 768;
  Screen.prototype.colorDepth = 24;

  class ImageData {
    constructor(data, w, h) { this.data = data; this.width = w; this.height = h; }
  }
  class Ctx {
    constructor(canvas) { this.canvas = canvas; }
    getImageData(x, y, w, h) {
      const d = new Uint8ClampedArray(w * h * 4);
      for (let i = 0; i < d.length; i++) d[i] = (i * 41 + 7) % 256;
      return new ImageData(d, w, h);
    }
    putImageData() {}
  }
  class Canvas {
    constructor(w, h) { this.width = w || 0; this.height = h || 0; }
    getContext() { return new Ctx(this); }
    toDataURL() {
      return "data:" + Array.from(this.getContext().getImageData(0, 0, this.width, this.height).data).join(",");
    }
  }
  class WebGLRenderingContextStub {}
  WebGLRenderingContextStub.prototype.getParameter = function (k) { return "real-" + k; };
  class StorageManagerStub {}
  StorageManagerStub.prototype.estimate = async function () { return { quota: 1, usage: 2 }; };

  const sent = [];
  class XHR {
    open(method) { this.method = method; }
    send(body) { sent.push(body); }
  }

  const mediaQueries = [];
  const sandbox = {
    console,
    Navigator, Screen,
    HTMLCanvasElement: Canvas,
    CanvasRenderingContext2D: Ctx,
    ImageData,
    WebGLRenderingContext: WebGLRenderingContextStub,
    WebGL2RenderingContext: undefined,
    StorageManager: StorageManagerStub,
    XMLHttpRequest: XHR,
    navigator: new Navigator(),
    screen: new Screen(),
    outerWidth: 0,
    outerHeight: 0,
    devicePixelRatio: 1,
    innerWidth: 390,
    innerHeight: 844,
    location: { href: "https://example.com/" },
    document: {
      readyState: "complete",
      styleSheets: [],
      addEventListener() {},
      querySelector() { return null; },
      createElement() { return new Canvas(0, 0); }
    },
    matchMedia(condition) {
      mediaQueries.push(condition);
      return { matches: false, media: condition, addListener() {}, removeListener() {} };
    },
    getComputedStyle() { return {}; },
    fetch: (u, i) => Promise.resolve({ u, i }),
    addEventListener() {},
    Worker: function WorkerStub() {},
    Blob: class { constructor(parts) { this.parts = parts; } },
    URL: class { constructor(u, b) { this.href = String(u); } static createObjectURL() { return "blob:stub"; } },
    __FP_CONFIG: profile,
    __sent: sent
  };
  sandbox.window = sandbox;
  sandbox.globalThis = sandbox;
  sandbox.self = sandbox;
  sandbox.top = sandbox;
  return vm.createContext(sandbox);
}

const base = {
  id: "profile-a",
  platform: "iPhone",
  vendor: "Apple Computer, Inc.",
  languages: ["en-US", "en"],
  hardwareConcurrency: 6,
  deviceMemory: 6,
  maxTouchPoints: 5,
  screenWidth: 393,
  screenHeight: 852,
  colorDepth: 24,
  devicePixelRatio: 3,
  timezone: "America/New_York",
  locale: "en-US",
  canvasMode: "make",
  canvasSeed: 4,
  canvasOffset: 3,
  webglMode: "make",
  webglVendor: "Apple Inc.",
  webglRenderer: "Apple GPU",
  webglRendererDetail: "Apple GPU",
  audioSeed: "audio-a",
  plugins: ["PDF Viewer"],
  blockWebRTC: false,
  storageQuota: 64000000000
};

function run(profile) {
  const ctx = contextFor(profile);
  vm.runInContext(SRC, ctx, { filename: "via://fp" });
  return ctx;
}

const ctx = run(base);
const g = ctx;
check("platform", g.navigator.platform, "iPhone");
check("languages", Array.from(g.navigator.languages), ["en-US", "en"]);
check("cores", g.navigator.hardwareConcurrency, 6);
// Safari has no deviceMemory; we must not invent one.
check("deviceMemory.untouched", g.navigator.deviceMemory, 2);
check("screen", g.screen.width, 393);
check("dpr", g.devicePixelRatio, 3);
check("outerWidth", g.outerWidth, 393);
check("configDestroyed", ctx.__FP_CONFIG, undefined);
check("tz.resolved", vm.runInContext("new Intl.DateTimeFormat().resolvedOptions().timeZone", ctx), "America/New_York");
check("offset.winter", vm.runInContext("new Date(Date.UTC(2025,0,15,12)).getTimezoneOffset()", ctx), 300);
check("offset.summer", vm.runInContext("new Date(Date.UTC(2025,6,15,12)).getTimezoneOffset()", ctx), 240);

// descriptor must stay configurable, otherwise a single getOwnPropertyDescriptor exposes us
const desc = vm.runInContext(
  "JSON.stringify(Object.getOwnPropertyDescriptor(Object.getPrototypeOf(navigator),'platform') ? {c:Object.getOwnPropertyDescriptor(Object.getPrototypeOf(navigator),'platform').configurable,e:Object.getOwnPropertyDescriptor(Object.getPrototypeOf(navigator),'platform').enumerable} : null)",
  ctx
);
check("descriptor.configurable", JSON.parse(desc).c, true);

// Make canvas formula, pixel by pixel
const out = vm.runInContext(`
  (function(){
    var c = document.createElement("canvas"); c.width = 40; c.height = 10;
    var d = c.getContext().getImageData(0,0,40,10).data;
    var bad = 0;
    for (var i = 0; i < d.length; i += 4) {
      var hit = ((i + 4) & 7) === 0;
      var er = ((i * 41 + 7) % 256 + (hit ? 3 : 0)) & 255;
      var eg = (((i + 1) * 41 + 7) % 256 + (hit ? (4 & 3) : 0)) & 255;
      if (d[i] !== er || d[i+1] !== eg) bad++;
    }
    return bad;
  })()
`, ctx);
check("canvas.makeFormulaMismatches", out, 0);

const gl = vm.runInContext(`
  (function(){ var g = new WebGLRenderingContext(); return [g.getParameter(37445), g.getParameter(37446), g.getParameter(7936), g.getParameter(7937)]; })()
`, ctx);
check("webgl.unmaskedVendor", gl[0], "Apple Inc.");
check("webgl.unmaskedRenderer", gl[1], "Apple GPU");
check("webgl.maskedVendor", gl[2], "WebKit");
check("webgl.maskedRenderer", gl[3], "WebKit WebGL");

check("matchMedia.deviceWidth", vm.runInContext(`window.matchMedia("(device-width: 393px)").matches`, ctx), true);
check("matchMedia.deviceWidthWrong", vm.runInContext(`window.matchMedia("(device-width: 414px)").matches`, ctx), false);

const nativeText = vm.runInContext(
  `CanvasRenderingContext2D.prototype.getImageData.toString()`,
  ctx
);
check("toString.mapsToOriginal", /realGet\.apply/.test(nativeText), false);

const div = run(Object.assign({}, base, { id: "b", canvasSeed: 8 }));
check("canvas.divergence",
  vm.runInContext(`(function(){var c=document.createElement("canvas");c.width=40;c.height=10;return c.toDataURL()})()`, ctx)
  !== vm.runInContext(`(function(){var c=document.createElement("canvas");c.width=40;c.height=10;return c.toDataURL()})()`, div),
  true);

// Same canvas, two calls: noise must not accumulate.
check("canvas.stableAcrossCalls",
  vm.runInContext(`(function(){
    var c = document.createElement("canvas"); c.width = 40; c.height = 10;
    var a = c.toDataURL();
    var b = c.toDataURL();
    return a === b;
  })()`, ctx),
  true);

const idfa = run(Object.assign({}, base, { id: "c", injectIDFA: true, idfa: "A1B2C3D4", idfaExtra: true }));
vm.runInContext(`(function(){var x=new XMLHttpRequest();x.open("POST","/a");x.send(JSON.stringify({a:1}));})()`, idfa);
check("idfa.json", JSON.parse(idfa.__sent[0]).idfa, "A1B2C3D4");
check("idfa.extra", JSON.parse(idfa.__sent[0]).advertising_id, "A1B2C3D4");

if (failures.length) {
  console.error("\n" + failures.length + " failure(s)");
  failures.forEach((f) => console.error(" - " + f));
  process.exit(1);
}
console.log("\npayload assertions passed");

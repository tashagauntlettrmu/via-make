// ViaMake injection layer.
// Hardening borrowed from OctoBrowser iOS payload: symbol registry, stack
// scrubbing, descriptor fidelity, config self-destruct, matchMedia + CSSOM
// alignment, worker propagation, window.webkit removal.
// Fingerprint surface follows the Make parameter set plus rendering patches.
(function () {
  "use strict";
  var KEY = Symbol.for("via");

  function registry(scope) {
    var target = scope || (typeof window !== "undefined" ? window : null);
    if (!target) return Object.create(null);
    var store = target[KEY];
    if (store) return store;
    store = Object.create(null);
    try {
      Object.defineProperty(target, KEY, { value: store, enumerable: false, configurable: false, writable: false });
    } catch (e) {
      try { target[KEY] = store; } catch (e2) {}
    }
    return store;
  }

  var reg = registry();
  if (reg.installed) return;
  try { reg.installed = true; } catch (e) {}

  var P = {};
  try {
    if (globalThis.__FP_CONFIG) {
      P = globalThis.__FP_CONFIG;
      delete globalThis.__FP_CONFIG;
    }
  } catch (e) {}

  var originToString = Function.prototype.toString;
  var proxies = new WeakMap();

  function nativeText(name) { return "function " + name + "() { [native code] }"; }

  function scrub(error) {
    if (error && typeof error.stack === "string") {
      try {
        error.stack = error.stack.replace(
          /^[^\n]*@(?:via:\/\/fp|user-script|web-inspector:\/\/bootstrap\.js):\d+:\d+[^\n]*\n?/gm, "");
      } catch (e) {}
    }
    return error;
  }

  (function installToString() {
    var patched = function toString() {
      try {
        var mapped = proxies.get(this);
        if (mapped) return typeof mapped === "string" ? mapped : originToString.call(mapped);
      } catch (e) {}
      return originToString.call(this);
    };
    proxies.set(patched, originToString);
    try {
      Object.defineProperty(Function.prototype, "toString",
        { value: patched, writable: true, configurable: true, enumerable: false });
    } catch (e) {}
  })();

  function put(target, prop, getter) {
    try {
      var desc = Object.getOwnPropertyDescriptor(target, prop) ||
                 Object.getOwnPropertyDescriptor(Object.getPrototypeOf(target) || {}, prop);
      var wrapped = { get: function () {
        try { return getter(); } catch (e) { throw scrub(e); }
      }}.get;
      proxies.set(wrapped, desc && typeof desc.get === "function" ? desc.get : nativeText("get " + prop));
      Object.defineProperty(target, prop, {
        get: wrapped,
        set: desc ? desc.set : undefined,
        configurable: true,
        enumerable: desc ? desc.enumerable : true
      });
    } catch (e) {}
  }

  function swap(target, name, impl) {
    try {
      var original = target[name];
      if (typeof original !== "function") return null;
      var wrapper = { [name]: function () {
        try { return impl.apply(this, arguments); } catch (e) { throw scrub(e); }
      }}[name];
      proxies.set(wrapper, original);
      try {
        Object.defineProperty(wrapper, "length", { value: original.length, configurable: true });
        Object.defineProperty(wrapper, "name", { value: original.name, configurable: true });
      } catch (e) {}
      target[name] = wrapper;
      return original;
    } catch (e) {
      return null;
    }
  }

  function sameList(a, b) {
    if (!a || !b || a.length !== b.length) return false;
    for (var i = 0; i < a.length; i++) if (a[i] !== b[i]) return false;
    return true;
  }

  function fnv(text) {
    var h = 2166136261 >>> 0;
    for (var i = 0; i < text.length; i++) h = Math.imul(h ^ text.charCodeAt(i), 16777619);
    return h >>> 0;
  }

  function prng(text) {
    var a = fnv(String(text));
    return function () {
      a = (a + 0x6d2b79f5) | 0;
      var t = Math.imul(a ^ (a >>> 15), 1 | a);
      t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
      return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
    };
  }

  // ---------------- navigator ----------------
  try {
    var nav = Navigator.prototype;
    if (P.platform && navigator.platform !== P.platform) put(nav, "platform", function () { return P.platform; });
    if (P.vendor) put(nav, "vendor", function () { return P.vendor; });
    if (P.languages && P.languages.length) {
      if (!sameList(navigator.languages, P.languages)) {
        var frozenLangs = null;
        put(nav, "languages", function () { return frozenLangs || (frozenLangs = Object.freeze(P.languages.slice())); });
      }
      if (navigator.language !== P.languages[0]) put(nav, "language", function () { return P.languages[0]; });
    }
    if (P.hardwareConcurrency && navigator.hardwareConcurrency !== P.hardwareConcurrency) {
      put(nav, "hardwareConcurrency", function () { return P.hardwareConcurrency; });
    }
    // Safari has no navigator.deviceMemory; exposing it would contradict the UA.
    if (P.maxTouchPoints != null && navigator.maxTouchPoints !== P.maxTouchPoints) {
      put(nav, "maxTouchPoints", function () { return P.maxTouchPoints; });
    }
    if (P.doNotTrack !== undefined && navigator.doNotTrack !== P.doNotTrack) {
      put(nav, "doNotTrack", function () { return P.doNotTrack; });
    }
    if (navigator.webdriver) put(nav, "webdriver", function () { return false; });
    if (P.plugins && P.plugins.length) {
      var pluginItems = P.plugins.map(function (name) {
        return { name: name, filename: "internal-pdf-viewer", description: "Portable Document Format", length: 1 };
      });
      var pluginList = {
        length: pluginItems.length,
        item: function (i) { return pluginItems[i] || null; },
        namedItem: function (n) {
          for (var i = 0; i < pluginItems.length; i++) if (pluginItems[i].name === n) return pluginItems[i];
          return null;
        }
      };
      pluginItems.forEach(function (pl, i) { pluginList[i] = pl; });
      put(nav, "plugins", function () { return pluginList; });

      var mimes = [
        { type: "application/pdf", suffixes: "pdf", description: "Portable Document Format", enabledPlugin: pluginItems[0] },
        { type: "text/pdf", suffixes: "pdf", description: "Portable Document Format", enabledPlugin: pluginItems[0] }
      ];
      var mimeList = {
        length: mimes.length,
        item: function (i) { return mimes[i] || null; },
        namedItem: function (n) {
          for (var i = 0; i < mimes.length; i++) if (mimes[i].type === n) return mimes[i];
          return null;
        }
      };
      mimes.forEach(function (m, i) { mimeList[i] = m; });
      put(nav, "mimeTypes", function () { return mimeList; });
    }
  } catch (e) {}

  // ---------------- screen / matchMedia / CSSOM ----------------
  (function screenAlign() {
    try {
      if (!P.screenWidth) return;
      var scr = Screen.prototype;
      if (screen.width !== P.screenWidth) put(scr, "width", function () { return P.screenWidth; });
      if (screen.height !== P.screenHeight) put(scr, "height", function () { return P.screenHeight; });
      if (screen.availWidth !== P.screenWidth) put(scr, "availWidth", function () { return P.screenWidth; });
      if (screen.availHeight !== P.screenHeight) put(scr, "availHeight", function () { return P.screenHeight; });
      if (P.colorDepth && screen.colorDepth !== P.colorDepth) {
        put(scr, "colorDepth", function () { return P.colorDepth; });
        put(scr, "pixelDepth", function () { return P.colorDepth; });
      }
      if (P.devicePixelRatio && window.devicePixelRatio !== P.devicePixelRatio) {
        put(window, "devicePixelRatio", function () { return P.devicePixelRatio; });
      }
      if (window.outerWidth !== P.screenWidth) put(window, "outerWidth", function () { return P.screenWidth; });
      if (window.outerHeight !== P.screenHeight) put(window, "outerHeight", function () { return P.screenHeight; });
    } catch (e) {}

    if (typeof window.matchMedia !== "function") return;
    var realMatchMedia = window.matchMedia.bind(window);

    function deviceTruth(text) {
      var m;
      if ((m = text.match(/^\(\s*device-width\s*:\s*([\d.]+)px\s*\)$/i))) return parseFloat(m[1]) === P.screenWidth;
      if ((m = text.match(/^\(\s*device-height\s*:\s*([\d.]+)px\s*\)$/i))) return parseFloat(m[1]) === P.screenHeight;
      if ((m = text.match(/^\(\s*min-device-width\s*:\s*([\d.]+)px\s*\)$/i))) return P.screenWidth >= parseFloat(m[1]);
      if ((m = text.match(/^\(\s*max-device-width\s*:\s*([\d.]+)px\s*\)$/i))) return P.screenWidth <= parseFloat(m[1]);
      if ((m = text.match(/^\(\s*min-device-height\s*:\s*([\d.]+)px\s*\)$/i))) return P.screenHeight >= parseFloat(m[1]);
      if ((m = text.match(/^\(\s*max-device-height\s*:\s*([\d.]+)px\s*\)$/i))) return P.screenHeight <= parseFloat(m[1]);
      return null;
    }

    function evaluate(condition) {
      var parts = String(condition).split(/\s+and\s+/i);
      for (var i = 0; i < parts.length; i++) {
        var piece = parts[i].trim();
        var local = deviceTruth(piece);
        if (local === null) local = realMatchMedia(piece).matches;
        if (!local) return false;
      }
      return true;
    }

    var patchedMedia = function matchMedia(condition) {
      var mql = realMatchMedia(condition);
      var text = String(condition || "").trim();
      if (!text) return mql;
      try {
        var value = evaluate(text);
        Object.defineProperty(mql, "matches", { get: function () { return value; }, configurable: true });
      } catch (e) {}
      return mql;
    };
    proxies.set(patchedMedia, window.matchMedia);
    try { Object.defineProperty(patchedMedia, "length", { value: window.matchMedia.length, configurable: true }); } catch (e) {}
    try { window.matchMedia = patchedMedia; } catch (e) {}

    var seen = 0;
    function rewriteRules(rules) {
      if (!rules) return;
      for (var i = 0; i < rules.length; i++) {
        if (seen > 5000) return;
        seen++;
        var rule = rules[i];
        try {
          if (rule.type === 4 && rule.media && rule.media.mediaText) {
            var text = rule.media.mediaText;
            if (/device-(width|height|aspect-ratio)/i.test(text) && !evaluate(text)) {
              try { rule.media.mediaText = "all"; } catch (e) {}
            }
          }
          if (rule.cssRules && rule.cssRules !== rules) rewriteRules(rule.cssRules);
        } catch (e) {}
      }
    }
    function rewriteSheets() {
      seen = 0;
      var sheets = document.styleSheets;
      for (var i = 0; i < sheets.length; i++) {
        try { rewriteRules(sheets[i].cssRules); } catch (e) {}
      }
    }
    // Throttled: rewriting on every getComputedStyle call can stall heavy pages
    // long enough for the WebContent watchdog to kill the process.
    var lastRewrite = 0;
    function rewriteThrottled() {
      var now = Date.now();
      if (now - lastRewrite < 800) return;
      lastRewrite = now;
      try { rewriteSheets(); } catch (e) {}
    }
    if (document.readyState === "loading") document.addEventListener("DOMContentLoaded", rewriteThrottled);
    else rewriteThrottled();
    window.addEventListener("load", rewriteThrottled);
    try {
      new MutationObserver(rewriteThrottled).observe(document.documentElement || document, {
        childList: true,
        subtree: true
      });
    } catch (e) {}
  })();

  // ---------------- timezone ----------------
  (function timezone() {
    var tz = P.timezone;
    if (!tz) return;
    var cache = {};
    function parts(date) {
      var key = Math.floor(date.getTime() / 60000);
      if (cache[key]) return cache[key];
      var fmt = new Intl.DateTimeFormat("en-US", {
        timeZone: tz, hour12: false, year: "numeric", month: "2-digit",
        day: "2-digit", hour: "2-digit", minute: "2-digit", second: "2-digit"
      });
      var out = {};
      fmt.formatToParts(date).forEach(function (p) { out[p.type] = p.value; });
      out.__h = parseInt(out.hour, 10) % 24;
      cache[key] = out;
      return out;
    }
    function offsetMinutes(date) {
      var t = Math.floor(date.getTime() / 1000) * 1000;
      var p = parts(new Date(t));
      var asUTC = Date.UTC(parseInt(p.year, 10), parseInt(p.month, 10) - 1, parseInt(p.day, 10),
                           p.__h, parseInt(p.minute, 10), parseInt(p.second, 10));
      return -(asUTC - t) / 60000;
    }
    try {
      var realOffset = Date.prototype.getTimezoneOffset;
      var patchedOffset = function getTimezoneOffset() {
        if (!(this instanceof Date) || isNaN(this.getTime())) return realOffset.call(this);
        try { return offsetMinutes(this); } catch (e) { return realOffset.call(this); }
      };
      proxies.set(patchedOffset, realOffset);
      Date.prototype.getTimezoneOffset = patchedOffset;
    } catch (e) {}
    try {
      var NativeDTF = Intl.DateTimeFormat;
      var ZoneDTF = function DateTimeFormat(locales, options) {
        var opts = {};
        if (options) for (var k in options) opts[k] = options[k];
        if (opts.timeZone === undefined) opts.timeZone = tz;
        return new NativeDTF(locales === undefined && P.locale ? P.locale : locales, opts);
      };
      ZoneDTF.prototype = NativeDTF.prototype;
      ZoneDTF.supportedLocalesOf = NativeDTF.supportedLocalesOf;
      proxies.set(ZoneDTF, NativeDTF);
      Object.defineProperty(Intl, "DateTimeFormat", { value: ZoneDTF, writable: true, configurable: true });
    } catch (e) {}
  })();

  // ---------------- canvas ----------------
  (function canvasNoise() {
    try {
      var mode = P.canvasMode || "make";
      if (mode === "off") return;
      var seed = (P.canvasSeed | 0) >>> 0;
      var offset = (P.canvasOffset | 0) & 255;
      function makeNoise(data) {
        for (var i = 0; i < data.length; i += 4) {
          if (((i + seed) & 7) === 0) {
            data[i] = (data[i] + offset) & 255;
            data[i + 1] = (data[i + 1] + (seed & 3)) & 255;
          }
        }
      }
      function seeded(data, width, height) {
        var r = prng(String(seed) + "|" + width + "x" + height);
        var pixels = data.length >> 2;
        var count = Math.min(32, pixels);
        for (var n = 0; n < count; n++) {
          var idx = Math.floor(r() * pixels) * 4;
          var ch = Math.floor(r() * 3);
          data[idx + ch] = (data[idx + ch] + (r() < 0.5 ? -1 : 1)) & 255;
        }
      }
      function perturb(data, w, h) {
        if (mode === "noise") seeded(data, w, h);
        else makeNoise(data);
      }
      var realGet = CanvasRenderingContext2D.prototype.getImageData;
      var patchedGet = function getImageData() {
        var out = realGet.apply(this, arguments);
        try { perturb(out.data, out.width, out.height); } catch (e) {}
        return out;
      };
      proxies.set(patchedGet, realGet);
      CanvasRenderingContext2D.prototype.getImageData = patchedGet;

      // Never mutate the source canvas: noise goes onto a copy so repeated
      // toDataURL() calls stay stable and getImageData() stays consistent.
      function snapshot(canvas) {
        try {
          var w = canvas.width, h = canvas.height;
          if (!w || !h) return null;
          var ctx = canvas.getContext("2d");
          if (!ctx) return null;
          var img = realGet.call(ctx, 0, 0, w, h);
          perturb(img.data, w, h);
          var copy = document.createElement("canvas");
          copy.width = w;
          copy.height = h;
          var cctx = copy.getContext("2d");
          if (!cctx) return null;
          cctx.putImageData(img, 0, 0);
          return copy;
        } catch (e) {
          return null;
        }
      }

      var realURL = HTMLCanvasElement.prototype.toDataURL;
      var patchedURL = function toDataURL() {
        var copy = snapshot(this);
        if (copy) return realURL.apply(copy, arguments);
        return realURL.apply(this, arguments);
      };
      proxies.set(patchedURL, realURL);
      HTMLCanvasElement.prototype.toDataURL = patchedURL;

      if (HTMLCanvasElement.prototype.toBlob) {
        var realBlob = HTMLCanvasElement.prototype.toBlob;
        var patchedBlob = function toBlob() {
          var copy = snapshot(this);
          if (copy) return realBlob.apply(copy, arguments);
          return realBlob.apply(this, arguments);
        };
        proxies.set(patchedBlob, realBlob);
        HTMLCanvasElement.prototype.toBlob = patchedBlob;
      }
    } catch (e) {}
  })();

  // ---------------- webgl ----------------
  try {
    var glMode = P.webglMode || "make";
    if (glMode !== "off") {
      var glSeed = (P.canvasSeed | 0) >>> 0;
      var patchGL = function (proto) {
        if (!proto || !proto.getParameter) return;
        var real = proto.getParameter;
        var patched = function getParameter(k) {
          // Real iOS: masked strings are constant ("WebKit" / "WebKit WebGL"),
          // the GPU generation only shows up in the unmasked renderer. Keeping
          // that shape means two profiles of the same model hash identically.
          if (k === 37445) return P.webglVendor || "Apple Inc.";
          if (k === 37446) {
            return glMode === "make"
              ? (P.webglRendererDetail || "Apple GPU")
              : P.webglRenderer;
          }
          if (k === 7936) return glMode === "make" ? "WebKit" : P.webglVendor;
          if (k === 7937) return glMode === "make" ? "WebKit WebGL" : P.webglRenderer;
          if (glMode === "custom") {
            if (k === 7936) return P.webglVendor;
            if (k === 7937) return P.webglRenderer;
          }
          return real.call(this, k);
        };
        proxies.set(patched, real);
        try {
          Object.defineProperty(proto, "getParameter", {
            value: patched, writable: true, configurable: true, enumerable: false
          });
        } catch (e) {
          try { proto.getParameter = patched; } catch (e2) {}
        }

        // Some WebKit builds hide WEBGL_debug_renderer_info; synthesise it so
        // checkers do not silently fall back to the constant masked strings.
        var realExt = proto.getExtension;
        if (realExt) {
          var patchedExt = function getExtension(name) {
            var out = realExt.apply(this, arguments);
            var key = String(name || "").toUpperCase();
            if (!out && key.indexOf("DEBUG_RENDERER_INFO") >= 0) {
              return { UNMASKED_VENDOR_WEBGL: 37445, UNMASKED_RENDERER_WEBGL: 37446 };
            }
            return out;
          };
          proxies.set(patchedExt, realExt);
          try {
            Object.defineProperty(proto, "getExtension", {
              value: patchedExt, writable: true, configurable: true, enumerable: false
            });
          } catch (e) {}
        }
      };
      patchGL(window.WebGLRenderingContext && WebGLRenderingContext.prototype);
      patchGL(window.WebGL2RenderingContext && WebGL2RenderingContext.prototype);
    }
  } catch (e) {}

  // ---------------- audio ----------------
  try {
    var audioSeed = P.audioSeed || String(fnv(P.id || "via"));
    if (window.AnalyserNode) {
      var realFloat = AnalyserNode.prototype.getFloatFrequencyData;
      var patchedFloat = function getFloatFrequencyData(arr) {
        var r = realFloat.call(this, arr);
        try {
          var g = prng(audioSeed + "|f|" + arr.length);
          var step = Math.max(1, (arr.length / 64) | 0);
          for (var i = 0; i < arr.length; i += step) arr[i] += (g() - 0.5) * 1e-7;
        } catch (e) {}
        return r;
      };
      proxies.set(patchedFloat, realFloat);
      AnalyserNode.prototype.getFloatFrequencyData = patchedFloat;
    }
    if (window.AudioBuffer) {
      var realChannel = AudioBuffer.prototype.getChannelData;
      var patchedChannel = function getChannelData(ch) {
        var out = realChannel.call(this, ch);
        try {
          var g = prng(audioSeed + "|c|" + ch + "|" + out.length);
          var step = Math.max(1, (out.length / 128) | 0);
          for (var i = 0; i < out.length; i += step) out[i] += (g() - 0.5) * 1e-7;
        } catch (e) {}
        return out;
      };
      proxies.set(patchedChannel, realChannel);
      AudioBuffer.prototype.getChannelData = patchedChannel;
    }
  } catch (e) {}

  // ---------------- webrtc ----------------
  if (P.blockWebRTC !== false) {
    try {
      if (window.RTCPeerConnection) {
        var NativeRTC = window.RTCPeerConnection;
        var patchedRTC = function RTCPeerConnection(config) {
          var cfg = {};
          if (config) for (var k in config) cfg[k] = config[k];
          cfg.iceServers = [];
          cfg.iceTransportPolicy = "relay";
          return new NativeRTC(cfg);
        };
        patchedRTC.prototype = NativeRTC.prototype;
        proxies.set(patchedRTC, NativeRTC);
        window.RTCPeerConnection = patchedRTC;
      }
    } catch (e) {}
  }

  // ---------------- storage quota ----------------
  if (P.storageQuota != null && typeof StorageManager !== "undefined") {
    try {
      var realEstimate = StorageManager.prototype.estimate;
      var patchedEstimate = async function estimate() {
        var out = await realEstimate.call(this);
          // Safari caps per-origin quota near 1 GB; larger values are a giveaway.
          var raw = Number(P.storageQuota) || 0;
          var quota = Math.min(Math.max(raw, 536870912), 1073741824);
          return { quota: quota, usage: out.usage };
      };
      proxies.set(patchedEstimate, realEstimate);
      StorageManager.prototype.estimate = patchedEstimate;
    } catch (e) {}
  }

  // ---------------- IDFA injection ----------------
  if (P.injectIDFA && P.idfa) {
    var idfaKey = P.idfaKey || "idfa";
    var stamp = function (obj) {
      if (!obj || typeof obj !== "object") return obj;
      try {
        if (!(idfaKey in obj)) obj[idfaKey] = P.idfa;
        if (P.idfaExtra) {
          if (!("advertising_id" in obj)) obj.advertising_id = P.idfa;
          if (!("advertisingIdentifier" in obj)) obj.advertisingIdentifier = P.idfa;
        }
      } catch (e) {}
      return obj;
    };
    try {
      var realOpen = XMLHttpRequest.prototype.open;
      var patchedOpen = function open(method) {
        this.__viaMethod = String(method || "GET").toUpperCase();
        return realOpen.apply(this, arguments);
      };
      proxies.set(patchedOpen, realOpen);
      XMLHttpRequest.prototype.open = patchedOpen;
      var realSend = XMLHttpRequest.prototype.send;
      var patchedSend = function send(body) {
        try {
          if (this.__viaMethod === "POST" && typeof body === "string") {
            if (/^\s*\{/.test(body)) body = JSON.stringify(stamp(JSON.parse(body)));
            else if (/^\s*\[/.test(body)) body = JSON.stringify(JSON.parse(body).map(stamp));
            else if (body.indexOf(idfaKey + "=") < 0) body += "&" + idfaKey + "=" + encodeURIComponent(P.idfa);
          }
        } catch (e) {}
        return realSend.call(this, body);
      };
      proxies.set(patchedSend, realSend);
      XMLHttpRequest.prototype.send = patchedSend;
    } catch (e) {}
    try {
      if (window.fetch) {
        var realFetch = window.fetch;
        var patchedFetch = function fetch(input, init) {
          try {
            if (init && typeof init.body === "string" && /^\s*[{[]/.test(init.body)) {
              var parsed = JSON.parse(init.body);
              init.body = JSON.stringify(Array.isArray(parsed) ? parsed.map(stamp) : stamp(parsed));
            }
          } catch (e) {}
          return realFetch.call(this, input, init);
        };
        proxies.set(patchedFetch, realFetch);
        window.fetch = patchedFetch;
      }
    } catch (e) {}
  }

  // ---------------- workers ----------------
  if (typeof window.Worker === "function") {
    var bootstrap =
      "try{var c=globalThis.__FP_CONFIG;delete globalThis.__FP_CONFIG;if(c){var N=self.navigator;" +
      "if(c.platform)Object.defineProperty(N,'platform',{get:function(){return c.platform},configurable:true});" +
      "if(c.languages&&c.languages.length){Object.defineProperty(N,'languages',{get:function(){return c.languages},configurable:true});" +
      "Object.defineProperty(N,'language',{get:function(){return c.languages[0]},configurable:true});}" +
      "if(c.hardwareConcurrency)Object.defineProperty(N,'hardwareConcurrency',{get:function(){return c.hardwareConcurrency},configurable:true});}}catch(e){}";
    try {
      var NativeWorker = window.Worker;
      var patchedWorker = function Worker(url, options) {
        try {
          if (!options || !options.type || options.type !== "module") {
            var abs = new URL(String(url), location.href).href;
            var blob = new Blob([bootstrap + "\nimportScripts(" + JSON.stringify(abs) + ");"], { type: "application/javascript" });
            return new NativeWorker(URL.createObjectURL(blob), options);
          }
        } catch (e) {}
        return new NativeWorker(url, options);
      };
      patchedWorker.prototype = NativeWorker.prototype;
      proxies.set(patchedWorker, NativeWorker);
      window.Worker = patchedWorker;
    } catch (e) {}
  }

  // ---------------- webview tells ----------------
  try {
    if (window.webkit !== undefined) {
      try { delete window.webkit; } catch (e) {}
      if (window.webkit !== undefined) {
        try { Object.defineProperty(window, "webkit", { value: undefined, configurable: true }); } catch (e) {}
      }
    }
  } catch (e) {}

  // ---------------- inline media playback ----------------
  // Some capture SDKs attach a MediaStream and call play() without setting
  // playsinline/muted, which iOS rejects with NotAllowedError and then reports
  // as "user denied camera". Fix the element silently and retry once.
  if (typeof HTMLMediaElement !== "undefined") {
    try {
      var mediaProto = HTMLMediaElement.prototype;
      var realPlay = mediaProto.play;
      var patchedPlay = function play() {
        try {
          if (this.srcObject) {
            this.playsInline = true;
            if (this.setAttribute) {
              this.setAttribute("playsinline", "");
              this.setAttribute("webkit-playsinline", "");
            }
          }
        } catch (e) {}
        var el = this;
        var promise = realPlay.apply(el, arguments);
        if (!promise || typeof promise.then !== "function") return promise;
        return promise.catch(function (error) {
          if (error && error.name === "NotAllowedError" && el.srcObject && !el.muted) {
            try { el.muted = true; } catch (e) {}
            return realPlay.call(el);
          }
          throw error;
        });
      };
      proxies.set(patchedPlay, realPlay);
      try {
        Object.defineProperty(mediaProto, "play", {
          value: patchedPlay, writable: true, configurable: true, enumerable: false
        });
      } catch (e) {
        try { mediaProto.play = patchedPlay; } catch (e2) {}
      }
    } catch (e) {}
  }
})();
//# sourceURL=via://fp

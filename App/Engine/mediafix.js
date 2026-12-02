// Standalone inline-media fix. Injected as its own WKUserScript so it survives
// even if the main fingerprint payload aborts on a hostile page.
(function () {
  "use strict";
  try {
    if (window.__viaMediaFix) return;
    Object.defineProperty(window, "__viaMediaFix", {
      value: 1, enumerable: false, configurable: false
    });

    var proto = HTMLMediaElement.prototype;

    function markInline(el) {
      try {
        el.playsInline = true;
        if (el.setAttribute) {
          el.setAttribute("playsinline", "");
          el.setAttribute("webkit-playsinline", "");
        }
      } catch (e) {}
    }

    // 1) Set playsinline the moment a MediaStream is attached, before any play().
    var srcDesc = Object.getOwnPropertyDescriptor(proto, "srcObject");
    if (srcDesc && typeof srcDesc.set === "function") {
      try {
        Object.defineProperty(proto, "srcObject", {
          get: srcDesc.get,
          set: function (value) {
            if (value) markInline(this);
            return srcDesc.set.call(this, value);
          },
          configurable: true,
          enumerable: srcDesc.enumerable
        });
      } catch (e) {}
    }

    // 2) Fix the element right before play(), and retry muted once if iOS still
    //    treats it as autoplay-blocked.
    var realPlay = proto.play;
    var patchedPlay = function play() {
      var el = this;
      try {
        if (el.srcObject) markInline(el);
      } catch (e) {}

      var promise = realPlay.apply(el, arguments);
      if (!promise || typeof promise.then !== "function") return promise;

      return promise.catch(function (error) {
        if (error && error.name === "NotAllowedError" && el.srcObject) {
          try {
            el.muted = true;
            el.autoplay = true;
          } catch (e) {}
          return realPlay.call(el);
        }
        throw error;
      });
    };

    try {
      Object.defineProperty(proto, "play", {
        value: patchedPlay, writable: true, configurable: true, enumerable: false
      });
    } catch (e) {
      try { proto.play = patchedPlay; } catch (e2) {}
    }
  } catch (e) {}
})();

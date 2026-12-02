// Standalone inline-media fix, injected as its own WKUserScript.
//
// Captured behaviour of IDMetricsCaptureFramework 5.1.1 on iOS:
//   ha()  : pause -> track.stop -> video.srcObject = null
//   ua()  : promise.then(() => video.play())      // no srcObject, no catch
// That play() lands on an element with no stream (and possibly detached),
// which WebKit rejects with NotAllowedError; the SDK reports it as
// "user denied camera". This shim waits for a live, attached stream.
(function () {
  "use strict";
  try {
    if (window.__viaMediaFix) return;
    Object.defineProperty(window, "__viaMediaFix", {
      value: 1, enumerable: false, configurable: false
    });

    var stats = { plays: 0, deferred: 0, mutedRetry: 0, settled: 0 };
    try {
      Object.defineProperty(window, "__viaMediaStats", {
        value: stats, enumerable: false, configurable: false
      });
    } catch (e) {}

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

    // Attach playsinline the moment a MediaStream arrives.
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

    function ready(el) {
      return !!(el.srcObject && el.isConnected);
    }

    // Poll until the element has a live stream and is in the document.
    function whenReady(el, done) {
      var tries = 0;
      var timer = setInterval(function () {
        if (ready(el)) {
          clearInterval(timer);
          markInline(el);
          done(true);
          return;
        }
        if (++tries >= 50) {
          clearInterval(timer);
          done(false);
        }
      }, 100);
    }

    var realPlay = proto.play;
    var patchedPlay = function play() {
      stats.plays++;
      var el = this;

      if (!ready(el)) {
        // The SDK detaches the stream first and replays later. Defer instead of
        // letting WebKit raise NotAllowedError on a source-less element.
        stats.deferred++;
        return new Promise(function (resolve) {
          whenReady(el, function (ok) {
            if (!ok) {
              stats.settled++;
              resolve();          // never surface a spurious rejection
              return;
            }
            realPlay.call(el).then(
              function () { stats.settled++; resolve(); },
              function () { stats.settled++; resolve(); }
            );
          });
        });
      }

      markInline(el);
      var promise = realPlay.apply(el, arguments);
      if (!promise || typeof promise.then !== "function") return promise;

      return promise.catch(function (error) {
        if (error && error.name === "NotAllowedError") {
          stats.mutedRetry++;
          try {
            el.muted = true;
            el.autoplay = true;
          } catch (e) {}
          return realPlay.call(el).catch(function () {});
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

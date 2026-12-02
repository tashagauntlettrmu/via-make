// Intercepts the SDK's IP-geolocation call. IDMetrics reads
// `error.longitude` / `error.latitude` from the *rejection object*, so any
// network failure throws a second TypeError and spams New Relic.
(function () {
  "use strict";
  try {
    if (window.__viaNetShim) return;
    Object.defineProperty(window, "__viaNetShim", {
      value: 1, enumerable: false, configurable: false
    });

    var geo = __VIA_GEO__;
    var realFetch = window.fetch;
    if (typeof realFetch !== "function") return;

    var patched = function fetch(input) {
      var url = "";
      try {
        url = typeof input === "string" ? input : (input && input.url) || "";
      } catch (e) {}

      if (url.indexOf("ipapi.co/json") >= 0) {
        var payload = JSON.stringify({
          ip: "0.0.0.0",
          city: "New York",
          region: "New York",
          country: "US",
          loc: geo.latitude + "," + geo.longitude,
          latitude: geo.latitude,
          longitude: geo.longitude,
          timezone: geo.timezone
        });
        return Promise.resolve(new Response(payload, {
          status: 200,
          headers: { "Content-Type": "application/json" }
        }));
      }

      return realFetch.apply(this, arguments);
    };

    window.fetch = patched;
  } catch (e) {}
})();

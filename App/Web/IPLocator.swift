import Foundation

struct GeoFix {
    let countryCode: String
    let timezone: String
    let latitude: Double
    let longitude: Double
}

/// Resolves the exit IP so timezone / coordinates never contradict the network.
/// Uses ipinfo.io over HTTPS and takes its `timezone` verbatim — that is exactly
/// the value a checker compares against our spoofed Intl timezone.
enum IPLocator {
    static func locate(offsetKm: Int) async -> GeoFix? {
        guard let url = URL(string: "https://ipinfo.io/json") else { return nil }
        var request = URLRequest(url: url)
        request.timeoutInterval = 8
        request.setValue("application/json", forHTTPHeaderField: "Accept")

        guard let (data, _) = try? await URLSession.shared.data(for: request),
              let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return nil
        }

        let country = (object["country"] as? String) ?? ""
        let timezone = (object["timezone"] as? String) ?? ""
        guard !timezone.isEmpty else { return nil }

        var lat = 40.7128
        var lon = -74.0060
        if let loc = object["loc"] as? String {
            let parts = loc.split(separator: ",")
            if parts.count == 2 {
                lat = Double(parts[0]) ?? lat
                lon = Double(parts[1]) ?? lon
            }
        }

        let fix = offset(lat: lat, lon: lon, km: offsetKm)
        return GeoFix(
            countryCode: country,
            timezone: timezone,
            latitude: fix.lat,
            longitude: fix.lon
        )
    }

    /// Random displacement inside the requested radius, so repeated profiles are
    /// not pinned to one exact coordinate.
    private static func offset(lat: Double, lon: Double, km: Int) -> (lat: Double, lon: Double) {
        guard km > 0 else { return (lat, lon) }
        let radius = Double(km) / 111.0
        let angle = Double.random(in: 0...(2 * .pi))
        let distance = sqrt(Double.random(in: 0...1)) * radius
        let dLat = distance * cos(angle)
        let dLon = distance * sin(angle) / max(0.2, cos(lat * .pi / 180))
        return (lat + dLat, lon + dLon)
    }
}

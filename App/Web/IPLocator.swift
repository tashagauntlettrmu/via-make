import Foundation

struct GeoFix {
    let countryCode: String
    let timezone: String
    let latitude: Double
    let longitude: Double
}

/// Resolves the exit IP to a US location so timezone / locale / coordinates do
/// not contradict the network the profile actually uses.
enum IPLocator {
    static func locate(offsetKm: Int) async -> GeoFix? {
        guard let url = URL(string: "http://ip-api.com/json/?fields=status,countryCode,regionName,city,lat,lon") else {
            return nil
        }
        var request = URLRequest(url: url)
        request.timeoutInterval = 8

        guard let (data, _) = try? await URLSession.shared.data(for: request),
              let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              (object["status"] as? String) == "success" else {
            return nil
        }

        let country = (object["countryCode"] as? String) ?? ""
        let region = (object["regionName"] as? String) ?? ""
        let lat = (object["lat"] as? Double) ?? 40.7128
        let lon = (object["lon"] as? Double) ?? -74.0060

        let fix = offset(lat: lat, lon: lon, km: offsetKm)
        return GeoFix(
            countryCode: country,
            timezone: timezone(forRegion: region),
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

    private static func timezone(forRegion region: String) -> String {
        let name = region.lowercased()
        if name.contains("california") || name.contains("washington") || name.contains("oregon") || name.contains("nevada") {
            return "America/Los_Angeles"
        }
        if name.contains("arizona") { return "America/Phoenix" }
        if name.contains("colorado") || name.contains("utah") || name.contains("new mexico") {
            return "America/Denver"
        }
        if name.contains("illinois") || name.contains("texas") || name.contains("ohio") ||
            name.contains("michigan") || name.contains("missouri") || name.contains("minnesota") {
            return "America/Chicago"
        }
        if name.contains("alaska") { return "America/Anchorage" }
        if name.contains("hawaii") { return "Pacific/Honolulu" }
        return "America/New_York"
    }
}

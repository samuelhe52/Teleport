import CoreLocation
import Foundation
import os

/// The data set Apple Maps serves to this Mac.
///
/// It depends on where the Mac is, and decides whether
/// Hong Kong, Macau and Taiwan are drawn in GCJ-02 (China) or WGS-84 (international).
/// Mainland China is GCJ-02 in both; every other country is WGS-84 in both.
enum AppleMapsSource: String, Sendable {
    case china
    case international

    static let detectedKey = "detectedAppleMapsSource"

    static var current: AppleMapsSource {
        switch AppleMapsSourceSetting.current {
        case .automatic: detected
        case .china: .china
        case .international: .international
        }
    }

    /// Whether `current` was detected or chosen in Settings, rather than guessed.
    static var isKnown: Bool {
        AppleMapsSourceSetting.current != .automatic
            || UserDefaults.standard.string(forKey: detectedKey).flatMap(Self.init(rawValue:)) != nil
    }

    /// The last detection result.
    ///
    /// Until one succeeds, guesses from the Mac's region setting.
    private static var detected: AppleMapsSource {
        if let stored = UserDefaults.standard.string(forKey: detectedKey).flatMap(Self.init(rawValue:)) {
            return stored
        }
        return Locale.current.region == .chinaMainland ? .china : .international
    }

    /// Asks Apple Maps which country Taipei 101 is in.
    ///
    /// The China data set answers "CN". Keeps the previous result if the request fails.
    static func detect() async {
        let taipei101 = CLLocation(latitude: 25.0337, longitude: 121.5645)
        do {
            let placemark = try await CLGeocoder().reverseGeocodeLocation(taipei101).first
            guard let countryCode = placemark?.isoCountryCode else {
                return
            }
            let source: AppleMapsSource = countryCode == "CN" ? .china : .international
            UserDefaults.standard.set(source.rawValue, forKey: detectedKey)
            TeleportLog.simulation.info("Detected Apple Maps source: \(source.rawValue, privacy: .public)")
        } catch {
            TeleportLog.simulation.warning(
                "Could not detect the Apple Maps source: \(error.localizedDescription, privacy: .public)"
            )
        }
    }
}

/// The user's choice in Settings.
enum AppleMapsSourceSetting: String, Sendable {
    case automatic
    case china
    case international

    static let defaultsKey = "appleMapsSource"

    static var current: AppleMapsSourceSetting {
        UserDefaults.standard.string(forKey: defaultsKey).flatMap(Self.init(rawValue:)) ?? .automatic
    }
}

enum ChinaMapRegion {
    /// Whether Apple Maps draws this WGS-84 location shifted to GCJ-02 on this Mac.
    static func usesShiftedTiles(
        at coordinate: LocationCoordinate,
        source: @autoclosure () -> AppleMapsSource = .current
    ) -> Bool {
        if isInHongKongMacauOrTaiwan(coordinate) {
            return source() == .china
        }
        return ChinaMapOutlines.mainland.contains(coordinate)
    }

    private static func isInHongKongMacauOrTaiwan(_ coordinate: LocationCoordinate) -> Bool {
        ChinaMapOutlines.hongKong.contains(coordinate)
            || ChinaMapOutlines.macau.contains(coordinate)
            || ChinaMapOutlines.taiwan.contains { $0.contains(coordinate) }
    }
}

/// A closed outline on the map.
struct MapOutline: Sendable {
    private let points: [LocationCoordinate]
    private let latitudes: ClosedRange<Double>
    private let longitudes: ClosedRange<Double>

    /// - Parameter values: Alternating latitudes and longitudes.
    init(_ values: [Double]) {
        points = stride(from: 0, to: values.count, by: 2).map {
            LocationCoordinate(latitude: values[$0], longitude: values[$0 + 1])
        }
        latitudes = points.map(\.latitude).min()!...points.map(\.latitude).max()!
        longitudes = points.map(\.longitude).min()!...points.map(\.longitude).max()!
    }

    init(south: Double, west: Double, north: Double, east: Double) {
        self.init([south, west, south, east, north, east, north, west])
    }

    func contains(_ coordinate: LocationCoordinate) -> Bool {
        guard latitudes.contains(coordinate.latitude), longitudes.contains(coordinate.longitude) else {
            return false
        }

        // Count the edges crossed going east from the coordinate; an odd count means inside.
        var isInside = false
        var previous = points[points.count - 1]
        for point in points {
            if (point.latitude > coordinate.latitude) != (previous.latitude > coordinate.latitude) {
                let fraction = (coordinate.latitude - point.latitude) / (previous.latitude - point.latitude)
                if coordinate.longitude < point.longitude + fraction * (previous.longitude - point.longitude) {
                    isInside.toggle()
                }
            }
            previous = point
        }
        return isInside
    }
}

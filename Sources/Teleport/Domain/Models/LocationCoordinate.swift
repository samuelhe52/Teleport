import Foundation

struct LocationCoordinate: Equatable, Hashable, Codable, Sendable {
    var latitude: Double
    var longitude: Double

    private static let metersPerLatitudeDegree = 111_320.0

    static let applePark = LocationCoordinate(latitude: 37.3346, longitude: -122.0090)

    func isApproximatelyEqual(to other: LocationCoordinate, tolerance: Double = 0.00001) -> Bool {
        abs(latitude - other.latitude) <= tolerance
            && abs(longitude - other.longitude) <= tolerance
    }

    var formatted: String {
        String(format: "%.5f, %.5f", latitude, longitude)
    }

    func offsetBy(northMeters: Double, eastMeters: Double) -> LocationCoordinate {
        let latitudeDelta = northMeters / Self.metersPerLatitudeDegree
        let longitudeScale = max(cos(latitude * .pi / 180.0), 0.01)
        let longitudeDelta = eastMeters / (Self.metersPerLatitudeDegree * longitudeScale)

        return LocationCoordinate(
            latitude: max(-90.0, min(90.0, latitude + latitudeDelta)),
            longitude: normalizedLongitude(longitude + longitudeDelta)
        )
    }

    func interpolated(to other: LocationCoordinate, fraction: Double) -> LocationCoordinate {
        let clampedFraction = min(max(fraction, 0), 1)
        let latitudeValue = latitude + (other.latitude - latitude) * clampedFraction

        var longitudeDelta = other.longitude - longitude
        if longitudeDelta > 180 {
            longitudeDelta -= 360
        } else if longitudeDelta < -180 {
            longitudeDelta += 360
        }

        return LocationCoordinate(
            latitude: latitudeValue,
            longitude: normalizedLongitude(longitude + longitudeDelta * clampedFraction)
        )
    }

    private func normalizedLongitude(_ value: Double) -> Double {
        guard value < -180.0 || value > 180.0 else {
            return value
        }

        var longitude = value

        while longitude < -180.0 {
            longitude += 360.0
        }

        while longitude > 180.0 {
            longitude -= 360.0
        }

        return longitude
    }
}

/// The coordinate system Teleport shows, copies and accepts coordinates in.
///
/// The two differ only where Apple Maps draws shifted tiles.
enum CoordinateFormat: String, CaseIterable, Identifiable, Sendable {
    /// As drawn on the map: GCJ-02 where Apple Maps is shifted.
    case map
    case wgs84

    var id: String { rawValue }

    func coordinate(for simulationCoordinate: LocationCoordinate) -> LocationCoordinate {
        switch self {
        case .map: ChinaCoordinateTransform.displayCoordinate(for: simulationCoordinate)
        case .wgs84: simulationCoordinate
        }
    }
}

enum ChinaCoordinateTransform {
    private static let a = 6378245.0
    private static let ee = 0.00669342162296594323
    private static let pi = Double.pi

    /// The coordinate at which Apple Maps draws a WGS-84 location.
    static func displayCoordinate(for simulationCoordinate: LocationCoordinate) -> LocationCoordinate {
        guard ChinaMapRegion.usesShiftedTiles(at: simulationCoordinate) else {
            return simulationCoordinate
        }

        return wgs84ToGCJ02(simulationCoordinate)
    }

    /// The WGS-84 location of a coordinate picked on Apple Maps.
    ///
    /// The outlines are in WGS-84, so this tests the converted coordinate. Within about 600 m of a
    /// border the shifted and unshifted maps overlap and the pick is ambiguous; it is then read as shifted.
    static func simulationCoordinate(fromDisplayed displayedCoordinate: LocationCoordinate) -> LocationCoordinate {
        let converted = gcj02ToWGS84(displayedCoordinate)
        return ChinaMapRegion.usesShiftedTiles(at: converted) ? converted : displayedCoordinate
    }

    private static func wgs84ToGCJ02(_ coordinate: LocationCoordinate) -> LocationCoordinate {
        let delta = delta(for: coordinate)
        return LocationCoordinate(
            latitude: coordinate.latitude + delta.latitude,
            longitude: coordinate.longitude + delta.longitude
        )
    }

    private static func gcj02ToWGS84(_ coordinate: LocationCoordinate) -> LocationCoordinate {
        // The offset depends on the WGS-84 location, so refine the guess. One pass is up to 3 m off;
        // after three, converting back gives the same map coordinate.
        var result = coordinate
        for _ in 0..<3 {
            let transformed = wgs84ToGCJ02(result)
            result.latitude += coordinate.latitude - transformed.latitude
            result.longitude += coordinate.longitude - transformed.longitude
        }
        return result
    }

    private static func delta(for coordinate: LocationCoordinate) -> LocationCoordinate {
        let latitude = coordinate.latitude
        let longitude = coordinate.longitude

        var latitudeDelta = transformLatitude(longitude - 105.0, latitude - 35.0)
        var longitudeDelta = transformLongitude(longitude - 105.0, latitude - 35.0)
        let radLatitude = latitude / 180.0 * pi
        var magic = sin(radLatitude)
        magic = 1 - ee * magic * magic
        let sqrtMagic = sqrt(magic)

        latitudeDelta = (latitudeDelta * 180.0) / ((a * (1 - ee)) / (magic * sqrtMagic) * pi)
        longitudeDelta = (longitudeDelta * 180.0) / (a / sqrtMagic * cos(radLatitude) * pi)

        return LocationCoordinate(latitude: latitudeDelta, longitude: longitudeDelta)
    }

    private static func transformLatitude(_ x: Double, _ y: Double) -> Double {
        var value = -100.0 + 2.0 * x + 3.0 * y + 0.2 * y * y
        value += 0.1 * x * y + 0.2 * sqrt(abs(x))
        value += (20.0 * sin(6.0 * x * pi) + 20.0 * sin(2.0 * x * pi)) * 2.0 / 3.0
        value += (20.0 * sin(y * pi) + 40.0 * sin(y / 3.0 * pi)) * 2.0 / 3.0
        value += (160.0 * sin(y / 12.0 * pi) + 320.0 * sin(y * pi / 30.0)) * 2.0 / 3.0
        return value
    }

    private static func transformLongitude(_ x: Double, _ y: Double) -> Double {
        var value = 300.0 + x + 2.0 * y + 0.1 * x * x
        value += 0.1 * x * y + 0.1 * sqrt(abs(x))
        value += (20.0 * sin(6.0 * x * pi) + 20.0 * sin(2.0 * x * pi)) * 2.0 / 3.0
        value += (20.0 * sin(x * pi) + 40.0 * sin(x / 3.0 * pi)) * 2.0 / 3.0
        value += (150.0 * sin(x / 12.0 * pi) + 300.0 * sin(x / 30.0 * pi)) * 2.0 / 3.0
        return value
    }
}

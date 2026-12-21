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

/// Whether Teleport converts the GCJ-02 coordinates Apple Maps shows in China to the WGS-84
/// coordinates the device expects. Apple Maps uses GCJ-02 only in China. Chosen in Settings.
enum CoordinateTransformMode: String, CaseIterable, Identifiable, Sendable {
    /// Convert only inside mainland China.
    case automatic
    /// Convert every coordinate.
    case always
    /// Never convert.
    case never

    static let defaultsKey = "coordinateTransformMode"

    var id: String { rawValue }

    static var current: CoordinateTransformMode {
        UserDefaults.standard.string(forKey: defaultsKey).flatMap(Self.init(rawValue:)) ?? .automatic
    }
}

enum ChinaCoordinateTransform {
    private static let a = 6378245.0
    private static let ee = 0.00669342162296594323
    private static let pi = Double.pi

    static func displayCoordinate(for simulationCoordinate: LocationCoordinate) -> LocationCoordinate {
        guard appliesToChinaRegion(simulationCoordinate) else {
            return simulationCoordinate
        }

        return wgs84ToGCJ02(simulationCoordinate)
    }

    static func simulationCoordinate(fromDisplayed displayedCoordinate: LocationCoordinate) -> LocationCoordinate {
        guard appliesToChinaRegion(displayedCoordinate) else {
            return displayedCoordinate
        }

        return gcj02ToWGS84(displayedCoordinate)
    }

    /// A latitude/longitude box: `north`/`south` are latitudes, `west`/`east` longitudes.
    private struct RegionBox: Sendable {
        let north: Double
        let west: Double
        let south: Double
        let east: Double

        func contains(_ coordinate: LocationCoordinate) -> Bool {
            (south...north).contains(coordinate.latitude)
                && (west...east).contains(coordinate.longitude)
        }
    }

    /// A closed outline of (latitude, longitude) points, for borders a box cannot follow.
    private struct RegionPolygon: Sendable {
        let points: [(latitude: Double, longitude: Double)]

        func contains(_ coordinate: LocationCoordinate) -> Bool {
            var inside = false
            var previous = points[points.count - 1]
            for point in points {
                if (point.latitude > coordinate.latitude) != (previous.latitude > coordinate.latitude) {
                    let crossing =
                        (previous.longitude - point.longitude) * (coordinate.latitude - point.latitude)
                        / (previous.latitude - point.latitude) + point.longitude
                    if coordinate.longitude < crossing {
                        inside.toggle()
                    }
                }
                previous = point
            }
            return inside
        }
    }

    /// Hong Kong, following the Shenzhen River and Deep Bay so Shenzhen stays in mainland China.
    /// GCJ-02 is not required there.
    private static let hongKong = RegionPolygon(points: [
        (22.13, 113.82), (22.13, 114.45), (22.56, 114.45), (22.555, 114.23),
        (22.54, 114.15), (22.53, 114.11), (22.515, 114.06), (22.51, 114.00),
        (22.50, 113.95), (22.44, 113.90), (22.40, 113.82),
    ])

    /// Boxes that together approximate mainland China.
    private static let mainlandChinaBoxes: [RegionBox] = [
        RegionBox(north: 49.2204, west: 79.4462, south: 42.8899, east: 96.3300),
        RegionBox(north: 54.1415, west: 109.6872, south: 39.3742, east: 135.0002),
        RegionBox(north: 42.8899, west: 73.1246, south: 29.5297, east: 124.1433),
        RegionBox(north: 29.5297, west: 82.9684, south: 26.7186, east: 97.0352),
        RegionBox(north: 29.5297, west: 97.0253, south: 20.4141, east: 124.3674),
        RegionBox(north: 20.4141, west: 107.9758, south: 17.8715, east: 111.7441),
    ]

    /// Areas inside those boxes where Apple Maps uses WGS-84 and nothing should be converted.
    private static let excludedBoxes: [RegionBox] = [
        // Macau (peninsula, Taipa, Cotai, Coloane); GCJ-02 is not required there
        RegionBox(north: 22.215, west: 113.528, south: 22.105, east: 113.600),
        // Taiwan main island
        RegionBox(north: 25.35, west: 120.00, south: 21.85, east: 122.10),
        // Penghu
        RegionBox(north: 23.80, west: 119.30, south: 23.15, east: 119.75),
        // Kinmen
        RegionBox(north: 24.50, west: 118.21, south: 24.37, east: 118.48),
        // Matsu
        RegionBox(north: 26.40, west: 119.90, south: 25.95, east: 120.52),
        // Northern Vietnam / Laos border areas
        RegionBox(north: 22.2840, west: 101.8652, south: 20.0988, east: 106.6650),
        RegionBox(north: 21.5422, west: 106.4525, south: 20.4878, east: 108.0510),
        // Russia and Mongolia edges
        RegionBox(north: 55.8175, west: 109.0323, south: 50.3257, east: 119.1270),
        RegionBox(north: 55.8175, west: 127.4568, south: 49.5574, east: 137.0227),
        RegionBox(north: 44.8922, west: 131.2662, south: 42.5692, east: 137.0227),
    ]

    static func isInMainlandChina(_ coordinate: LocationCoordinate) -> Bool {
        mainlandChinaBoxes.contains(where: { $0.contains(coordinate) })
            && !excludedBoxes.contains(where: { $0.contains(coordinate) })
            && !hongKong.contains(coordinate)
    }

    private static func appliesToChinaRegion(_ coordinate: LocationCoordinate) -> Bool {
        switch CoordinateTransformMode.current {
        case .automatic:
            return isInMainlandChina(coordinate)
        case .always:
            return true
        case .never:
            return false
        }
    }

    private static func wgs84ToGCJ02(_ coordinate: LocationCoordinate) -> LocationCoordinate {
        let delta = delta(for: coordinate)
        return LocationCoordinate(
            latitude: coordinate.latitude + delta.latitude,
            longitude: coordinate.longitude + delta.longitude
        )
    }

    private static func gcj02ToWGS84(_ coordinate: LocationCoordinate) -> LocationCoordinate {
        let transformed = wgs84ToGCJ02(coordinate)
        return LocationCoordinate(
            latitude: coordinate.latitude * 2 - transformed.latitude,
            longitude: coordinate.longitude * 2 - transformed.longitude
        )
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

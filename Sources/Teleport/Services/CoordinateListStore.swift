import Foundation

/// A saved list whose items have a WGS-84 coordinate.
///
/// Up to v0.4.1 these lists held map coordinates, which mean a different place when Apple Maps switches
/// data sets. `load` converts such a list once and keeps the old copy. Hong Kong, Macau and Taiwan can only
/// be converted once the Apple Maps source is known; until then the old list stays the stored one.
struct CoordinateListStore<Item: Codable> {
    let key: String
    let mapCoordinateKey: String
    let coordinate: WritableKeyPath<Item, LocationCoordinate>
    let defaults: UserDefaults

    func load() throws -> [Item] {
        if let data = defaults.data(forKey: key) {
            return try JSONDecoder().decode([Item].self, from: data)
        }

        guard let data = defaults.data(forKey: mapCoordinateKey) else {
            return []
        }

        let items = try JSONDecoder().decode([Item].self, from: data)
            .map { converted($0, by: ChinaCoordinateTransform.simulationCoordinate(fromDisplayed:)) }
        if AppleMapsSource.isKnown {
            try save(items)
        }
        return items
    }

    func save(_ items: [Item]) throws {
        if AppleMapsSource.isKnown || defaults.data(forKey: key) != nil {
            defaults.set(try JSONEncoder().encode(items), forKey: key)
        } else {
            let mapItems = items.map { converted($0, by: ChinaCoordinateTransform.displayCoordinate(for:)) }
            defaults.set(try JSONEncoder().encode(mapItems), forKey: mapCoordinateKey)
        }
    }

    private func converted(_ item: Item, by transform: (LocationCoordinate) -> LocationCoordinate) -> Item {
        var item = item
        item[keyPath: coordinate] = transform(item[keyPath: coordinate])
        return item
    }
}

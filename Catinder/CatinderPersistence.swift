import Foundation

final class CatinderPersistence {
    private enum Keys {
        static let favorites = "catinder.favorites.v1"
        static let selectedBreed = "catinder.selectedBreed.v1"
    }

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    func loadFavorites() -> [Cat] {
        guard let data = defaults.data(forKey: Keys.favorites) else { return [] }
        return (try? JSONDecoder().decode([Cat].self, from: data)) ?? []
    }

    func saveFavorites(_ favorites: [Cat]) {
        guard let data = try? JSONEncoder().encode(favorites) else { return }
        defaults.set(data, forKey: Keys.favorites)
    }

    func loadBreedID() -> String? {
        guard defaults.object(forKey: Keys.selectedBreed) != nil else { return nil }
        return defaults.string(forKey: Keys.selectedBreed)
    }

    func saveBreedID(_ breedID: String?) {
        if let breedID {
            defaults.set(breedID, forKey: Keys.selectedBreed)
        } else {
            defaults.removeObject(forKey: Keys.selectedBreed)
        }
    }

    func reset() {
        defaults.removeObject(forKey: Keys.favorites)
        defaults.removeObject(forKey: Keys.selectedBreed)
    }
}

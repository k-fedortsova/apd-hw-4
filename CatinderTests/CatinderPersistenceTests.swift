import XCTest
@testable import Catinder

final class CatinderPersistenceTests: XCTestCase {
    @MainActor func testFavoritesAreStoredInInsertionOrderAndCanBeRemoved() throws {
        let suiteName = "CatinderPersistenceTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let persistence = CatinderPersistence(defaults: defaults)
        let milo = Cat(id: "milo", breedID: "tabby", breedName: "Tabby", imageName: "cat.fill")
        let luna = Cat(id: "luna", breedID: "siamese", breedName: "Siamese", imageName: "cat.fill")

        persistence.saveFavorites([milo, luna])
        XCTAssertEqual(persistence.loadFavorites(), [milo, luna])

        persistence.saveFavorites([luna])
        XCTAssertEqual(persistence.loadFavorites(), [luna])
    }

    @MainActor func testBreedSelectionPersistsAndResetClearsState() throws {
        let suiteName = "CatinderPersistenceTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let persistence = CatinderPersistence(defaults: defaults)
        persistence.saveBreedID("tabby")
        XCTAssertEqual(persistence.loadBreedID(), "tabby")

        persistence.reset()
        XCTAssertTrue(persistence.loadFavorites().isEmpty)
        XCTAssertNil(persistence.loadBreedID())
    }
}

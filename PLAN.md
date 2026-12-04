# Plan

## 1. Objective

Deliver an offline-first iOS cat discovery and favorites application that satisfies the published HW4 behavior and accessibility contract.

The application uses UIKit and the supplied `FixtureCatService`. It does not introduce a live API, modify the fixture implementation, or require network connectivity.

The application supports cat discovery, breed filtering, favorites management, persistence across launches, loading and error states, and accessible UI elements.

### Required environment

The required Xcode 26.3 is incompatible with my macOS version (Golden Gate). I used Xcode 27.0 and the iOS 27.0 simulator, updated GitHub Actions accordingly, and successfully passed all tests. This is a deviation from the specified environment, but allowed me to verify the project in a consistent, working setup.

## 2. Architecture and design decisions

- **Presentation:** `CatinderViewController` manages Discovery and Favorites screens, user interactions, rendering, and an explicit loading state (`idle`, `loading`, `loaded`, `failed`).
- **Data source:** The existing `CatService` abstraction is injected into the view controller. `FixtureCatService` is created once per app launch and reused for discovery requests and breed filtering.
- **Cat identity:** Each cat uses its existing `id` as its unique identifier and display name. The UI derives the visible name using `cat.id.capitalized`, while `breedName` is displayed separately.
- **Persistence:** `CatinderPersistence` stores ordered `[Cat]` favorites and the selected breed using `UserDefaults` and `Codable`. A versioned favorites key supports future data migrations.
- **App lifecycle:** `SceneDelegate` creates the service, persistence object, root view controller, navigation controller, and scene-bound window.
- **Concurrency:** Discovery requests run in a `Task`. A retained task prevents overlapping requests. UI state is updated on the main actor. Navigation remains available while a fixture request is pending.
- **Testability:** Service and persistence dependencies are injected rather than accessed through global singletons. The persistence adapter accepts a `UserDefaults` instance, allowing tests to use an isolated suite.
- **UI design:** UIKit system components, dynamic system colors, SF Symbols, and `UIButton.Configuration` are used to provide a consistent interface without deprecated button inset APIs.

## 3. Required behavior and acceptance criteria

### Discovery and request lifecycle

- The application opens on Discovery and immediately requests the first cat.
- Pending requests display `cat.loading`.
- During loading, the cat image, cat name, breed label, Next action, and Favorite action are hidden.
- Navigation controls remain available while loading.
- On success, the application displays the supplied SF Symbol, the individual cat name, and its breed.
- The visible cat name is derived from the cat ID:
  - `milo` → Milo
  - `luna` → Luna
  - `leo` → Leo
- The breed is displayed separately using `breedName`.
- `cat.name` exposes the cat ID as its accessibility value.
- `cat.breed` identifies the breed label.
- `cat.image` identifies the cat image.
- On failure, the application displays `cat.error` and `cat.retry`.
- Retry uses the same service instance and requests another fixture result.
- Next requests another fixture result and replaces the currently displayed cat.
- Only one discovery request may be in flight at a time.

### Favorites and navigation

- Saving a displayed cat adds it to favorites once.
- Duplicate saves do not create duplicate records.
- Favorites persist as full `Cat` values in insertion order.
- The Favorites screen displays the individual cat name and breed separately.
- Each favorite exposes `favorite.<id>` with an accessibility value equal to the cat ID.
- Each favorite row has a `favorite.remove.<id>` action.
- Removing and subsequently saving a cat appends it to the end of the favorites list.
- Empty favorites expose `favorites.empty`.
- `nav.discovery` and `nav.favorites` remain available during loading.
- Returning to Discovery does not automatically trigger another request.

### Persistence and launch scenarios

- Favorites and selected breed survive application termination and relaunch.
- `CATINDER_RESET=1` clears persisted favorites and selected breed before the first screen is displayed.
- `CATINDER_SCENARIO=success`, or an unset scenario, uses a fresh `FixtureCatService(failFirst: false)`.
- `CATINDER_SCENARIO=fail-first` uses a fresh `FixtureCatService(failFirst: true)`.
- `CATINDER_SCENARIO=loading` uses the same fixture service with its provided delay unchanged.
- No scenario makes a network request.

### Optional breed-filtering bonus

- Discovery exposes `breed.all`, `breed.tabby`, and `breed.siamese`.
- `breed.selection` exposes `all`, `tabby`, or `siamese` as its accessibility value.
- The selected filter has a visually distinct button state.
- Selecting a breed requests cats using the corresponding breed ID.
- Next and Retry use the active breed ID.
- All, Tabby, and Siamese filters use the same service instance.
- The fixture maintains an independent sequence per breed.
- The selected filter persists across relaunches.
- Reset restores the All filter.
- Filtering does not modify the favorites collection.

## 4. Implementation milestones

1. **Inspect starter project and grading contract**. Preserve the Xcode project, scheme, synchronized test targets, fixture types, and fixture behavior.

2. **Implement application lifecycle and navigation**. Configure the UIKit application root, scene lifecycle, and persistent navigation controls.

3. **Implement discovery state management**. Add loading, success, failure, retry, Next, and request de-duplication.

4. **Implement favorites**. Add idempotent saving, ordered display, removal, empty state, and persistence.

5. **Implement breed filtering bonus**. Add breed controls, selected-state styling, accessibility values, and persistence.

6. **Improve discovery and favorites presentation**. Display individual cat names derived from IDs, show breed names separately, improve button styling, and use modern UIKit button configurations.

7. **Add verification coverage**. Include isolated persistence tests and UI tests for discovery, Next, recovery, favorites, loading navigation, and breed filtering.

## 5. Verification plan

Run the following commands:

```bash
xcodebuild -resolvePackageDependencies -project Catinder.xcodeproj

xcodebuild build \
  -project Catinder.xcodeproj \
  -scheme Catinder \
  -destination 'platform=iOS Simulator,name=iPhone Air,OS=27.0'

xcodebuild test \
  -project Catinder.xcodeproj \
  -scheme Catinder \
  -destination 'platform=iOS Simulator,name=iPhone Air,OS=27.0' \
  -derivedDataPath /tmp/catinder-derived \
  -parallel-testing-enabled NO
```

Also perform a manual verification pass:

1. Launch with `CATINDER_RESET=1` and `CATINDER_SCENARIO=success`.
2. Confirm the loading indicator appears and the first cat is displayed after loading.
3. Confirm individual names and breeds are displayed separately.
4. With All selected, verify the fixture sequence displays Milo, Luna, and Leo in the expected order.
5. Save a cat, open Favorites, verify its name and breed, remove it, and verify the empty state.
6. Save multiple cats and verify that their order is preserved.
7. Relaunch without reset and confirm that favorites and the selected breed persist.
8. Launch with `CATINDER_SCENARIO=fail-first` and verify that Retry recovers.
9. Launch with `CATINDER_SCENARIO=loading` and verify that navigation remains available while discovery actions are unavailable.
10. Exercise All, Tabby, and Siamese filters and verify that the correct cats are returned.
11. Verify that selecting a filter and relaunching the application preserves the selection.

## 6. Risks and constraints

- Fixture data, fixture delays, and fixture sequences must not be modified to make tests pass.
- The existing `Cat` model does not have a separate `name` property. The display name is derived from `id`; adding a separate property is unnecessary for the current fixture data.
- Do not rename or remove `Catinder.xcodeproj`, the `Catinder` scheme, or the synchronized `CatinderUITests` source directory.
- Reserve `HW4GradingTests.swift` and `HW4GradingTests` for staff tests.
- Do not report tests as passing unless the corresponding Xcode test run has completed successfully.

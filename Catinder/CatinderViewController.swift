
import UIKit

@MainActor
final class CatinderViewController: UIViewController {

    private enum Screen {
        case discovery
        case favorites
    }

    private enum LoadState {
        case idle
        case loading
        case loaded(Cat)
        case failed
    }

    private let service: CatService
    private let persistence: CatinderPersistence

    private var favorites: [Cat]
    private var selectedBreedID: String?
    private var currentScreen: Screen = .discovery
    private var loadState: LoadState = .idle
    private var requestTask: Task<Void, Never>?

    private let navigationRow = UIStackView()
    private let contentStack = UIStackView()
    private let catImageView = UIImageView()
    private let catNameLabel = UILabel()
    private let breedNameLabel = UILabel()
    private let loadingIndicator = UIActivityIndicatorView(style: .large)
    private let errorLabel = UILabel()
    private let retryButton = UIButton(type: .system)
    private let nextButton = UIButton(type: .system)
    private let favoriteButton = UIButton(type: .system)
    private let favoritesStack = UIStackView()
    private let breedSelectionLabel = UILabel()
    private let breedControlsRow = UIStackView()

    private let allBreedsButton = UIButton(type: .system)
    private let tabbyButton = UIButton(type: .system)
    private let siameseButton = UIButton(type: .system)

    init(service: CatService, persistence: CatinderPersistence) {
        self.service = service
        self.persistence = persistence
        self.favorites = persistence.loadFavorites()
        self.selectedBreedID = persistence.loadBreedID()

        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("Use init(service:persistence:) instead.")
    }

    override func viewDidLoad() {
        super.viewDidLoad()

        title = "Catinder"
        view.backgroundColor = .systemBackground

        configureLayout()
        render()
        requestNextCat()
    }

    private func configureLayout() {
        navigationRow.axis = .horizontal
        navigationRow.distribution = .fillEqually
        navigationRow.spacing = 12

        let discoveryButton = makeButton(
            title: "Discover",
            identifier: "nav.discovery",
            action: #selector(showDiscovery)
        )

        let favoritesButton = makeButton(
            title: "Favorites",
            identifier: "nav.favorites",
            action: #selector(showFavorites)
        )

        navigationRow.addArrangedSubview(discoveryButton)
        navigationRow.addArrangedSubview(favoritesButton)

        contentStack.axis = .vertical
        contentStack.alignment = .fill
        contentStack.spacing = 18

        catImageView.contentMode = .scaleAspectFit
        catImageView.tintColor = .secondaryLabel
        catImageView.heightAnchor.constraint(equalToConstant: 230).isActive = true
        catImageView.accessibilityIdentifier = "cat.image"
        catImageView.isAccessibilityElement = true

        catNameLabel.font = .preferredFont(forTextStyle: .title2)
        catNameLabel.textAlignment = .center
        catNameLabel.accessibilityIdentifier = "cat.name"
        catNameLabel.isAccessibilityElement = true

        breedNameLabel.font = .preferredFont(forTextStyle: .subheadline)
        breedNameLabel.textColor = .secondaryLabel
        breedNameLabel.textAlignment = .center
        breedNameLabel.accessibilityIdentifier = "cat.breed"
        breedNameLabel.isAccessibilityElement = true

        loadingIndicator.hidesWhenStopped = true
        loadingIndicator.accessibilityIdentifier = "cat.loading"
        loadingIndicator.accessibilityLabel = "Loading cat"
        loadingIndicator.isAccessibilityElement = true

        errorLabel.text = "We couldn't load a cat. Please try again."
        errorLabel.textAlignment = .center
        errorLabel.numberOfLines = 0
        errorLabel.accessibilityIdentifier = "cat.error"
        errorLabel.isAccessibilityElement = true

        retryButton.setTitle("Try again", for: .normal)
        retryButton.accessibilityIdentifier = "cat.retry"
        retryButton.addTarget(
            self,
            action: #selector(retry),
            for: .touchUpInside
        )

        var nextConfiguration = UIButton.Configuration.gray()
        nextConfiguration.title = "Next cat"
        nextConfiguration.baseForegroundColor = .systemBlue
        nextConfiguration.baseBackgroundColor = .secondarySystemBackground
        nextConfiguration.cornerStyle = .medium
        nextConfiguration.contentInsets = NSDirectionalEdgeInsets(
            top: 14,
            leading: 20,
            bottom: 14,
            trailing: 20
        )
        nextConfiguration.background.strokeColor = .systemBlue
        nextConfiguration.background.strokeWidth = 1

        nextButton.configuration = nextConfiguration
        nextButton.titleLabel?.font = .preferredFont(forTextStyle: .headline)
        nextButton.accessibilityIdentifier = "cat.next"
        nextButton.addTarget(
            self,
            action: #selector(nextCat),
            for: .touchUpInside
        )

        var favoriteConfiguration = UIButton.Configuration.filled()
        favoriteConfiguration.title = "♡  Add to favorites"
        favoriteConfiguration.baseForegroundColor = .white
        favoriteConfiguration.baseBackgroundColor = .systemBlue
        favoriteConfiguration.cornerStyle = .medium
        favoriteConfiguration.contentInsets = NSDirectionalEdgeInsets(
            top: 15,
            leading: 20,
            bottom: 15,
            trailing: 20
        )

        favoriteButton.configuration = favoriteConfiguration
        favoriteButton.titleLabel?.font = .preferredFont(forTextStyle: .headline)
        favoriteButton.accessibilityIdentifier = "cat.favorite"
        favoriteButton.addTarget(
            self,
            action: #selector(addFavorite),
            for: .touchUpInside
        )

        breedSelectionLabel.textAlignment = .center
        breedSelectionLabel.font = .preferredFont(forTextStyle: .subheadline)
        breedSelectionLabel.textColor = .secondaryLabel
        breedSelectionLabel.accessibilityIdentifier = "breed.selection"
        breedSelectionLabel.isAccessibilityElement = true

        breedControlsRow.axis = .horizontal
        breedControlsRow.distribution = .fillEqually
        breedControlsRow.spacing = 8

        configureBreedButton(
            allBreedsButton,
            title: "All",
            identifier: "breed.all",
            action: #selector(selectAllBreeds)
        )

        configureBreedButton(
            tabbyButton,
            title: "Tabby",
            identifier: "breed.tabby",
            action: #selector(selectTabby)
        )

        configureBreedButton(
            siameseButton,
            title: "Siamese",
            identifier: "breed.siamese",
            action: #selector(selectSiamese)
        )

        breedControlsRow.addArrangedSubview(allBreedsButton)
        breedControlsRow.addArrangedSubview(tabbyButton)
        breedControlsRow.addArrangedSubview(siameseButton)

        [
            catImageView,
            catNameLabel,
            breedNameLabel,
            loadingIndicator,
            errorLabel,
            retryButton,
            favoriteButton,
            nextButton,
            breedSelectionLabel,
            breedControlsRow,
            favoritesStack
        ].forEach {
            contentStack.addArrangedSubview($0)
        }

        favoritesStack.axis = .vertical
        favoritesStack.spacing = 12
        favoritesStack.alignment = .fill

        let scrollView = UIScrollView()
        scrollView.alwaysBounceVertical = true
        scrollView.addSubview(contentStack)

        contentStack.translatesAutoresizingMaskIntoConstraints = false

        let root = UIStackView(
            arrangedSubviews: [navigationRow, scrollView]
        )

        root.axis = .vertical
        root.spacing = 22
        root.translatesAutoresizingMaskIntoConstraints = false

        view.addSubview(root)

        NSLayoutConstraint.activate([
            root.topAnchor.constraint(
                equalTo: view.safeAreaLayoutGuide.topAnchor,
                constant: 16
            ),
            root.leadingAnchor.constraint(
                equalTo: view.leadingAnchor,
                constant: 20
            ),
            root.trailingAnchor.constraint(
                equalTo: view.trailingAnchor,
                constant: -20
            ),
            root.bottomAnchor.constraint(
                equalTo: view.safeAreaLayoutGuide.bottomAnchor,
                constant: -16
            ),
            contentStack.topAnchor.constraint(
                equalTo: scrollView.contentLayoutGuide.topAnchor
            ),
            contentStack.leadingAnchor.constraint(
                equalTo: scrollView.contentLayoutGuide.leadingAnchor
            ),
            contentStack.trailingAnchor.constraint(
                equalTo: scrollView.contentLayoutGuide.trailingAnchor
            ),
            contentStack.bottomAnchor.constraint(
                equalTo: scrollView.contentLayoutGuide.bottomAnchor
            ),
            contentStack.widthAnchor.constraint(
                equalTo: scrollView.frameLayoutGuide.widthAnchor
            )
        ])
    }

    private func makeButton(
        title: String,
        identifier: String,
        action: Selector
    ) -> UIButton {
        let button = UIButton(type: .system)

        button.setTitle(title, for: .normal)
        button.titleLabel?.font = .preferredFont(forTextStyle: .headline)
        button.accessibilityIdentifier = identifier
        button.addTarget(self, action: action, for: .touchUpInside)

        return button
    }

    private func configureBreedButton(
        _ button: UIButton,
        title: String,
        identifier: String,
        action: Selector
    ) {
        var configuration = UIButton.Configuration.gray()

        configuration.title = title
        configuration.baseForegroundColor = .label
        configuration.baseBackgroundColor = .secondarySystemBackground
        configuration.cornerStyle = .medium
        configuration.contentInsets = NSDirectionalEdgeInsets(
            top: 10,
            leading: 12,
            bottom: 10,
            trailing: 12
        )

        configuration.background.strokeColor = .separator
        configuration.background.strokeWidth = 1

        button.configuration = configuration
        button.titleLabel?.font = .preferredFont(forTextStyle: .subheadline)
        button.accessibilityIdentifier = identifier
        button.addTarget(self, action: action, for: .touchUpInside)
    }

    private func updateBreedSelectionAppearance() {
        let selectedBreed = selectedBreedID ?? "all"

        let buttons: [(UIButton, String, String)] = [
            (allBreedsButton, "all", "All"),
            (tabbyButton, "tabby", "Tabby"),
            (siameseButton, "siamese", "Siamese")
        ]

        for (button, breedID, title) in buttons {
            let isSelected = selectedBreed == breedID

            var configuration = isSelected
                ? UIButton.Configuration.filled()
                : UIButton.Configuration.gray()

            configuration.title = title
            configuration.baseForegroundColor = isSelected ? .white : .label
            configuration.baseBackgroundColor = isSelected
                ? .systemBlue
                : .secondarySystemBackground

            configuration.cornerStyle = .medium
            configuration.contentInsets = NSDirectionalEdgeInsets(
                top: 10,
                leading: 12,
                bottom: 10,
                trailing: 12
            )

            if !isSelected {
                configuration.background.strokeColor = .separator
                configuration.background.strokeWidth = 1
            }

            button.configuration = configuration
            button.accessibilityValue = isSelected
                ? "Selected"
                : "Not selected"
        }
    }

    private var currentCat: Cat? {
        if case .loaded(let cat) = loadState {
            return cat
        }

        return nil
    }

    private func render() {
        let isDiscovery = currentScreen == .discovery

        let isLoading: Bool

        if case .loading = loadState {
            isLoading = true
        } else {
            isLoading = false
        }

        catImageView.isHidden = true
        catNameLabel.isHidden = true
        breedNameLabel.isHidden = true

        loadingIndicator.stopAnimating()

        errorLabel.isHidden = true
        retryButton.isHidden = true

        navigationRow.isHidden = false

        breedSelectionLabel.isHidden = !isDiscovery
        breedControlsRow.isHidden = !isDiscovery
        favoritesStack.isHidden = isDiscovery

        nextButton.isHidden = !isDiscovery || isLoading
        favoriteButton.isHidden = !isDiscovery || isLoading

        if isDiscovery {
            let selectedBreed = selectedBreedID ?? "all"

            breedSelectionLabel.text =
                "Selected breed: \(selectedBreed.capitalized)"

            breedSelectionLabel.accessibilityValue = selectedBreed

            updateBreedSelectionAppearance()

            switch loadState {
            case .idle:
                break

            case .loading:
                loadingIndicator.startAnimating()
                loadingIndicator.isHidden = false

            case .loaded(let cat):
                let catName = cat.id.capitalized

                catImageView.image = UIImage(systemName: cat.imageName)
                catImageView.isHidden = false
                catImageView.accessibilityLabel =
                    "\(catName), \(cat.breedName) cat"

                catNameLabel.text = catName
                catNameLabel.accessibilityValue = cat.id
                catNameLabel.isHidden = false

                breedNameLabel.text = cat.breedName
                breedNameLabel.isHidden = false

            case .failed:
                errorLabel.isHidden = false
                retryButton.isHidden = false
            }

            renderFavoriteButtonTitle()

            nextButton.isEnabled = !isLoading
            favoriteButton.isEnabled = !isLoading && currentCat != nil
        } else {
            renderFavorites()
        }
    }

    private func renderFavoriteButtonTitle() {
        guard let cat = currentCat else {
            var configuration = favoriteButton.configuration
            configuration?.title = "♡  Add to favorites"
            favoriteButton.configuration = configuration
            return
        }

        let isSaved = favorites.contains {
            $0.id == cat.id
        }

        var configuration = favoriteButton.configuration
        configuration?.title = isSaved
            ? "♥  Added to favorites"
            : "♡  Add to favorites"

        favoriteButton.configuration = configuration
    }

    private func renderFavorites() {
        favoritesStack.arrangedSubviews.forEach { view in
            favoritesStack.removeArrangedSubview(view)
            view.removeFromSuperview()
        }

        if favorites.isEmpty {
            let emptyLabel = UILabel()

            emptyLabel.text = "No favorites yet. Add a cat from Discovery."
            emptyLabel.textAlignment = .center
            emptyLabel.numberOfLines = 0
            emptyLabel.accessibilityIdentifier = "favorites.empty"

            favoritesStack.addArrangedSubview(emptyLabel)

            return
        }

        for cat in favorites {
            let row = UIStackView()

            row.axis = .horizontal
            row.alignment = .center
            row.spacing = 12

            let image = UIImageView(
                image: UIImage(systemName: cat.imageName)
            )

            image.contentMode = .scaleAspectFit
            image.tintColor = .secondaryLabel
            image.widthAnchor.constraint(equalToConstant: 48).isActive = true
            image.heightAnchor.constraint(equalToConstant: 48).isActive = true

            let name = UILabel()
            name.text = cat.id.capitalized
            name.accessibilityIdentifier = "favorite.\(cat.id)"
            name.accessibilityValue = cat.id
            name.isAccessibilityElement = true

            let breed = UILabel()
            breed.text = cat.breedName
            breed.textColor = .secondaryLabel
            breed.font = .preferredFont(forTextStyle: .caption1)

            let details = UIStackView(arrangedSubviews: [name, breed])
            details.axis = .vertical
            details.spacing = 3

            let remove = UIButton(type: .system)
            remove.setTitle("Remove", for: .normal)
            remove.accessibilityIdentifier = "favorite.remove.\(cat.id)"

            remove.addAction(
                UIAction { [weak self] _ in
                    self?.removeFavorite(id: cat.id)
                },
                for: .touchUpInside
            )

            row.addArrangedSubview(image)
            row.addArrangedSubview(details)
            row.addArrangedSubview(UIView())
            row.addArrangedSubview(remove)

            favoritesStack.addArrangedSubview(row)
        }
    }

    private func requestNextCat() {
        guard requestTask == nil else {
            return
        }

        loadState = .loading
        render()

        let breedID = selectedBreedID

        requestTask = Task { [weak self] in
            guard let self else {
                return
            }

            defer {
                self.requestTask = nil
                self.render()
            }

            do {
                let cat = try await self.service.nextCat(
                    breedID: breedID
                )

                guard !Task.isCancelled else {
                    return
                }

                self.loadState = .loaded(cat)
            } catch {
                guard !Task.isCancelled else {
                    return
                }

                self.loadState = .failed
            }
        }
    }

    @objc private func nextCat() {
        requestNextCat()
    }

    @objc private func retry() {
        requestNextCat()
    }

    @objc private func addFavorite() {
        guard
            let cat = currentCat,
            !favorites.contains(where: { $0.id == cat.id })
        else {
            return
        }

        favorites.append(cat)
        persistence.saveFavorites(favorites)

        render()
    }

    private func removeFavorite(id: String) {
        favorites.removeAll {
            $0.id == id
        }

        persistence.saveFavorites(favorites)
        render()
    }

    @objc private func showDiscovery() {
        currentScreen = .discovery
        render()
    }

    @objc private func showFavorites() {
        currentScreen = .favorites
        render()
    }

    @objc private func selectAllBreeds() {
        selectBreed(nil)
    }

    @objc private func selectTabby() {
        selectBreed("tabby")
    }

    @objc private func selectSiamese() {
        selectBreed("siamese")
    }

    private func selectBreed(_ breedID: String?) {
        guard selectedBreedID != breedID else {
            return
        }

        guard requestTask == nil else {
            return
        }

        selectedBreedID = breedID
        persistence.saveBreedID(breedID)

        loadState = .idle

        render()
        requestNextCat()
    }
}

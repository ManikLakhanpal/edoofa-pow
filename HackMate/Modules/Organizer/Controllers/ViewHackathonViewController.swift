//
//  ViewHackathonViewController.swift
//  HackMate
//
//  Created by Ketan Sharma on 11/12/25.
//

import UIKit

class ViewHackathonViewController: UIViewController {

    // MARK: - Properties

    var hackathon: Hackathon?
    private var liquidGlassBackButton: UIButton?

    private let mainScrollView = UIScrollView()
    private let scrollContentView = UIView()
    private let headerContentView = UIView()
    private let bannerImageView = UIImageView()
    private let hackathonNameLabel = UILabel()
    private let taglineLabel = UILabel()
    private let headerMetadataStack = UIStackView()

    private let tabsContainerView = UIView()
    private let tabsStackView = UIStackView()
    private var tabButtons: [UIButton] = []
    private var tabWrappers: [UIView] = []
    private let tabTitles = ["Overview", "Announcements", "Teams", "Submissions"]

    private let underlineView = UIView()
    private var underlineLeadingConstraint: NSLayoutConstraint?
    private var underlineWidthConstraint: NSLayoutConstraint?

    private let tabDividerView = UIView()
    private let contentContainerView = UIView()
    private var contentContainerHeightConstraint: NSLayoutConstraint?

    private var tabContentControllers: [UIViewController] = []
    private var currentTabIndex = 0

    private let dateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "MMM d"
        return f
    }()

    private let fullDateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "MMM d, yyyy"
        return f
    }()

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        setupChildViewControllers()
        setupLiquidGlassBackButton()
        observeTabContentHeight()
        switchToTab(at: 0)
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.navigationBar.isHidden = true
        populateHeader()
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        if isMovingFromParent {
            navigationController?.navigationBar.isHidden = false
        }
    }

    private let minContentHeight: CGFloat = 300

    private func observeTabContentHeight() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleTabContentHeightChange(_:)),
            name: .hackathonTabContentHeightDidChange,
            object: nil
        )
    }

    @objc private func handleTabContentHeightChange(_ notification: Notification) {
        guard let userInfo = notification.userInfo,
              let height = userInfo["height"] as? CGFloat,
              let tabVC = userInfo["viewController"] as? UIViewController else { return }
        guard tabVC.parent === self,
              currentTabIndex < tabContentControllers.count,
              tabContentControllers[currentTabIndex] === tabVC else { return }
        let newHeight = max(minContentHeight, height)
        guard contentContainerHeightConstraint?.constant != newHeight else { return }
        contentContainerHeightConstraint?.constant = newHeight
        view.layoutIfNeeded()
    }

    // MARK: - Setup

    private func setupUI() {
        view.backgroundColor = UIColor(red: 0.063, green: 0.067, blue: 0.114, alpha: 1.0)

        navigationController?.navigationBar.isHidden = true
        navigationController?.interactivePopGestureRecognizer?.isEnabled = true

        setupMainScrollView()
        setupHeaderSection()
        setupTabsSection()
        setupTabDivider()
        setupContentContainer()

        let tabsSectionHeight: CGFloat = 56
        let initialContentHeight: CGFloat = 600
        contentContainerHeightConstraint = contentContainerView.heightAnchor.constraint(equalToConstant: initialContentHeight)

        mainScrollView.translatesAutoresizingMaskIntoConstraints = false
        scrollContentView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(mainScrollView)
        mainScrollView.addSubview(scrollContentView)

        scrollContentView.addSubview(headerContentView)
        scrollContentView.addSubview(tabsContainerView)
        scrollContentView.addSubview(tabDividerView)
        scrollContentView.addSubview(contentContainerView)

        NSLayoutConstraint.activate([
            mainScrollView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            mainScrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            mainScrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            mainScrollView.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor),

            scrollContentView.topAnchor.constraint(equalTo: mainScrollView.contentLayoutGuide.topAnchor),
            scrollContentView.leadingAnchor.constraint(equalTo: mainScrollView.contentLayoutGuide.leadingAnchor),
            scrollContentView.trailingAnchor.constraint(equalTo: mainScrollView.contentLayoutGuide.trailingAnchor),
            scrollContentView.bottomAnchor.constraint(equalTo: mainScrollView.contentLayoutGuide.bottomAnchor),
            scrollContentView.widthAnchor.constraint(equalTo: mainScrollView.frameLayoutGuide.widthAnchor),

            headerContentView.topAnchor.constraint(equalTo: scrollContentView.topAnchor),
            headerContentView.leadingAnchor.constraint(equalTo: scrollContentView.leadingAnchor),
            headerContentView.trailingAnchor.constraint(equalTo: scrollContentView.trailingAnchor),

            tabsContainerView.topAnchor.constraint(equalTo: headerContentView.bottomAnchor, constant: 0),
            tabsContainerView.leadingAnchor.constraint(equalTo: scrollContentView.leadingAnchor),
            tabsContainerView.trailingAnchor.constraint(equalTo: scrollContentView.trailingAnchor),
            tabsContainerView.heightAnchor.constraint(equalToConstant: tabsSectionHeight),

            tabDividerView.topAnchor.constraint(equalTo: tabsContainerView.bottomAnchor),
            tabDividerView.leadingAnchor.constraint(equalTo: scrollContentView.leadingAnchor),
            tabDividerView.trailingAnchor.constraint(equalTo: scrollContentView.trailingAnchor),
            tabDividerView.heightAnchor.constraint(equalToConstant: 1),

            contentContainerView.topAnchor.constraint(equalTo: tabDividerView.bottomAnchor, constant: 0),
            contentContainerView.leadingAnchor.constraint(equalTo: scrollContentView.leadingAnchor),
            contentContainerView.trailingAnchor.constraint(equalTo: scrollContentView.trailingAnchor),
            contentContainerView.bottomAnchor.constraint(equalTo: scrollContentView.bottomAnchor)
        ])
        contentContainerHeightConstraint.map { NSLayoutConstraint.activate([$0]) }
    }

    private func setupMainScrollView() {
        mainScrollView.showsVerticalScrollIndicator = true
        mainScrollView.alwaysBounceVertical = true
    }

    private func setupHeaderSection() {
        headerContentView.translatesAutoresizingMaskIntoConstraints = false

        bannerImageView.translatesAutoresizingMaskIntoConstraints = false
        bannerImageView.contentMode = .scaleAspectFill
        bannerImageView.clipsToBounds = true
        bannerImageView.backgroundColor = UIColor(red: 0.103, green: 0.110, blue: 0.194, alpha: 1.0)

        hackathonNameLabel.font = UIFont.boldSystemFont(ofSize: 28)
        hackathonNameLabel.textColor = .white
        hackathonNameLabel.numberOfLines = 0
        hackathonNameLabel.lineBreakMode = .byWordWrapping

        taglineLabel.font = UIFont.systemFont(ofSize: 16)
        taglineLabel.textColor = UIColor(red: 0.6, green: 0.6, blue: 0.6, alpha: 1.0)
        taglineLabel.numberOfLines = 0
        taglineLabel.lineBreakMode = .byWordWrapping

        headerMetadataStack.axis = .vertical
        headerMetadataStack.spacing = 4
        headerMetadataStack.alignment = .leading

        let heroInfoStack = UIStackView(arrangedSubviews: [hackathonNameLabel, taglineLabel, headerMetadataStack])
        heroInfoStack.axis = .vertical
        heroInfoStack.spacing = 10
        heroInfoStack.alignment = .leading
        heroInfoStack.setCustomSpacing(8, after: taglineLabel)

        let heroStack = UIStackView(arrangedSubviews: [bannerImageView, heroInfoStack])
        heroStack.axis = .vertical
        heroStack.spacing = 12
        heroStack.alignment = .fill

        headerContentView.addSubview(heroStack)

        heroStack.translatesAutoresizingMaskIntoConstraints = false

        NSLayoutConstraint.activate([
            heroStack.topAnchor.constraint(equalTo: headerContentView.topAnchor, constant: 0),
            heroStack.leadingAnchor.constraint(equalTo: headerContentView.leadingAnchor, constant: 16),
            heroStack.trailingAnchor.constraint(equalTo: headerContentView.trailingAnchor, constant: -16),
            heroStack.bottomAnchor.constraint(equalTo: headerContentView.bottomAnchor, constant: -20),

            bannerImageView.heightAnchor.constraint(equalToConstant: 200)
        ])

        populateHeader()
    }

    private func setupTabsSection() {
        tabsContainerView.translatesAutoresizingMaskIntoConstraints = false
        tabsStackView.translatesAutoresizingMaskIntoConstraints = false
        tabsStackView.axis = .horizontal
        tabsStackView.distribution = .fillEqually
        tabsStackView.alignment = .fill
        tabsStackView.spacing = 0

        tabButtons = tabTitles.enumerated().map { index, title in
            let button = UIButton(type: .system)
            button.translatesAutoresizingMaskIntoConstraints = false
            button.setTitle(title, for: .normal)
            button.titleLabel?.font = UIFont.systemFont(ofSize: 13, weight: .medium)
            button.titleLabel?.numberOfLines = 1
            button.titleLabel?.lineBreakMode = .byClipping
            button.titleLabel?.adjustsFontSizeToFitWidth = true
            button.titleLabel?.minimumScaleFactor = 0.85
            button.contentHorizontalAlignment = .center
            button.contentVerticalAlignment = .center
            button.tag = index
            button.addTarget(self, action: #selector(tabButtonTapped(_:)), for: .touchUpInside)
            return button
        }

        tabButtons.forEach { button in
            let wrapper = UIView()
            wrapper.translatesAutoresizingMaskIntoConstraints = false
            tabWrappers.append(wrapper)
            wrapper.addSubview(button)
            NSLayoutConstraint.activate([
                button.topAnchor.constraint(equalTo: wrapper.topAnchor),
                button.leadingAnchor.constraint(equalTo: wrapper.leadingAnchor),
                button.trailingAnchor.constraint(equalTo: wrapper.trailingAnchor),
                button.bottomAnchor.constraint(equalTo: wrapper.bottomAnchor)
            ])
            tabsStackView.addArrangedSubview(wrapper)
        }

        underlineView.translatesAutoresizingMaskIntoConstraints = false
        underlineView.backgroundColor = .white
        tabsContainerView.addSubview(underlineView)

        let leading = underlineView.leadingAnchor.constraint(equalTo: tabsContainerView.leadingAnchor, constant: 0)
        let width = underlineView.widthAnchor.constraint(equalToConstant: 0)
        underlineLeadingConstraint = leading
        underlineWidthConstraint = width

        tabsContainerView.addSubview(tabsStackView)

        NSLayoutConstraint.activate([
            tabsStackView.topAnchor.constraint(equalTo: tabsContainerView.topAnchor),
            tabsStackView.leadingAnchor.constraint(equalTo: tabsContainerView.leadingAnchor),
            tabsStackView.trailingAnchor.constraint(equalTo: tabsContainerView.trailingAnchor),
            tabsStackView.bottomAnchor.constraint(equalTo: tabsContainerView.bottomAnchor),

            underlineView.bottomAnchor.constraint(equalTo: tabsContainerView.bottomAnchor),
            underlineView.heightAnchor.constraint(equalToConstant: 2),
            leading,
            width
        ])
    }

    private func setupTabDivider() {
        tabDividerView.translatesAutoresizingMaskIntoConstraints = false
        tabDividerView.backgroundColor = UIColor.white.withAlphaComponent(0.12)
    }

    private func setupContentContainer() {
        contentContainerView.translatesAutoresizingMaskIntoConstraints = false
        contentContainerView.backgroundColor = .clear
    }

    private func populateHeader() {
        guard let h = hackathon else {
            hackathonNameLabel.text = "Hackathon Name"
            taglineLabel.text = "Tagline"
            return
        }

        bannerImageView.loadHackathonBanner(from: h.bannerImage)
        hackathonNameLabel.text = h.name
        taglineLabel.text = h.tagline
        taglineLabel.isHidden = h.tagline.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty

        headerMetadataStack.arrangedSubviews.forEach { $0.removeFromSuperview() }

        let datesRow = "\(dateFormatter.string(from: h.dates.start)) – \(fullDateFormatter.string(from: h.dates.end))"
        let metaItems: [String] = [
            h.registrationStatus.text,
            datesRow,
            h.type.rawValue
        ]

        let metaLabel = UILabel()
        metaLabel.text = metaItems.joined(separator: " • ")
        metaLabel.font = UIFont.systemFont(ofSize: 13)
        metaLabel.textColor = UIColor(red: 0.6, green: 0.6, blue: 0.6, alpha: 1.0)
        metaLabel.numberOfLines = 0
        metaLabel.lineBreakMode = .byWordWrapping
        headerMetadataStack.addArrangedSubview(metaLabel)

        if let deadline = h.registrationDeadline {
            let deadlineLabel = UILabel()
            deadlineLabel.text = "Registration Deadline: \(fullDateFormatter.string(from: deadline))"
            deadlineLabel.font = UIFont.systemFont(ofSize: 13)
            deadlineLabel.textColor = UIColor(red: 0.6, green: 0.6, blue: 0.6, alpha: 1.0)
            deadlineLabel.numberOfLines = 0
            headerMetadataStack.addArrangedSubview(deadlineLabel)
        }
    }

    private func setupChildViewControllers() {
        guard let hackathon = hackathon else { return }

        let storyboard = UIStoryboard(name: "CreateHackathon", bundle: nil)

        let overviewContentVC = OrganizerHackathonOverviewContentViewController()
        overviewContentVC.hackathon = hackathon

        let announcementsVC = HackathonAnnouncementsViewController(hackathonId: hackathon.id)
        let teamsVC = OrganizerTeamsViewController(hackathonId: hackathon.id)
        let submissionsVC = HackathonSubmissionsViewController(hackathonId: hackathon.id, isOrganizerView: true)

        tabContentControllers = [overviewContentVC, announcementsVC, teamsVC, submissionsVC]
    }

    private func switchToTab(at index: Int) {
        guard index >= 0, index < tabContentControllers.count else { return }

        let newChild = tabContentControllers[index]

        // Temporarily expand container so the newly visible tab can measure its content.
        // The tab will post its height via notification and we'll update to the correct value.
        contentContainerHeightConstraint?.constant = 1200
        view.layoutIfNeeded()

        tabContentControllers.forEach { child in
            if child.parent != nil {
                child.willMove(toParent: nil)
                child.view.removeFromSuperview()
                child.removeFromParent()
            }
        }

        addChild(newChild)
        newChild.view.translatesAutoresizingMaskIntoConstraints = false
        contentContainerView.addSubview(newChild.view)
        newChild.didMove(toParent: self)

        NSLayoutConstraint.activate([
            newChild.view.topAnchor.constraint(equalTo: contentContainerView.topAnchor),
            newChild.view.leadingAnchor.constraint(equalTo: contentContainerView.leadingAnchor),
            newChild.view.trailingAnchor.constraint(equalTo: contentContainerView.trailingAnchor),
            newChild.view.bottomAnchor.constraint(equalTo: contentContainerView.bottomAnchor)
        ])

        currentTabIndex = index
        updateTabSelection(selectedIndex: index, animate: true)
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        guard !tabWrappers.isEmpty else { return }
        updateTabSelection(selectedIndex: currentTabIndex, animate: false)
    }

    @objc private func tabButtonTapped(_ sender: UIButton) {
        let index = sender.tag
        switchToTab(at: index)
    }

    private func updateTabSelection(selectedIndex: Int, animate: Bool = true) {
        let activeColor = UIColor.white
        let inactiveColor = UIColor.white.withAlphaComponent(0.6)

        tabButtons.enumerated().forEach { index, button in
            button.setTitleColor(index == selectedIndex ? activeColor : inactiveColor, for: .normal)
            button.titleLabel?.font = UIFont.systemFont(ofSize: 13, weight: index == selectedIndex ? .semibold : .medium)
            button.alpha = index == selectedIndex ? 1.0 : 0.6
        }

        guard selectedIndex < tabWrappers.count,
              let leadingConstraint = underlineLeadingConstraint,
              let widthConstraint = underlineWidthConstraint else { return }

        tabsContainerView.layoutIfNeeded()
        let selectedWrapper = tabWrappers[selectedIndex]
        let frameInContainer = selectedWrapper.convert(selectedWrapper.bounds, to: tabsContainerView)

        if animate {
            UIView.animate(withDuration: 0.25, delay: 0, options: [.curveEaseInOut]) {
                leadingConstraint.constant = frameInContainer.origin.x
                widthConstraint.constant = frameInContainer.width
                self.tabsContainerView.layoutIfNeeded()
            }
        } else {
            leadingConstraint.constant = frameInContainer.origin.x
            widthConstraint.constant = frameInContainer.width
        }
    }

    // MARK: - Liquid Glass Back Button

    private func setupLiquidGlassBackButton() {
        let backButton = UIButton(type: .custom)
        backButton.translatesAutoresizingMaskIntoConstraints = false

        let blurEffect = UIBlurEffect(style: .systemUltraThinMaterialDark)
        let blurView = UIVisualEffectView(effect: blurEffect)
        blurView.translatesAutoresizingMaskIntoConstraints = false
        blurView.isUserInteractionEnabled = false
        blurView.layer.cornerRadius = 22
        blurView.clipsToBounds = true

        let gradientLayer = CAGradientLayer()
        gradientLayer.colors = [
            UIColor(red: 0.357, green: 0.388, blue: 0.917, alpha: 0.3).cgColor,
            UIColor(red: 0.357, green: 0.388, blue: 0.917, alpha: 0.1).cgColor,
            UIColor.clear.cgColor
        ]
        gradientLayer.locations = [0.0, 0.5, 1.0]
        gradientLayer.startPoint = CGPoint(x: 0, y: 0)
        gradientLayer.endPoint = CGPoint(x: 1, y: 1)
        gradientLayer.frame = CGRect(x: 0, y: 0, width: 44, height: 44)
        gradientLayer.cornerRadius = 22

        let highlightLayer = CAGradientLayer()
        highlightLayer.colors = [
            UIColor.white.withAlphaComponent(0.2).cgColor,
            UIColor.clear.cgColor
        ]
        highlightLayer.locations = [0.0, 0.5]
        highlightLayer.startPoint = CGPoint(x: 0.5, y: 0)
        highlightLayer.endPoint = CGPoint(x: 0.5, y: 1)
        highlightLayer.frame = CGRect(x: 0, y: 0, width: 44, height: 22)
        highlightLayer.cornerRadius = 22
        highlightLayer.maskedCorners = [.layerMinXMinYCorner, .layerMaxXMinYCorner]

        let containerView = UIView()
        containerView.translatesAutoresizingMaskIntoConstraints = false
        containerView.isUserInteractionEnabled = false
        containerView.backgroundColor = .clear
        containerView.layer.addSublayer(gradientLayer)
        containerView.layer.addSublayer(highlightLayer)

        let chevronConfig = UIImage.SymbolConfiguration(pointSize: 18, weight: .semibold)
        let chevronImage = UIImage(systemName: "chevron.left", withConfiguration: chevronConfig)
        let chevronImageView = UIImageView(image: chevronImage)
        chevronImageView.translatesAutoresizingMaskIntoConstraints = false
        chevronImageView.tintColor = .white
        chevronImageView.isUserInteractionEnabled = false

        backButton.layer.cornerRadius = 22
        backButton.layer.borderWidth = 1
        backButton.layer.borderColor = UIColor.white.withAlphaComponent(0.2).cgColor
        backButton.clipsToBounds = true

        backButton.layer.shadowColor = UIColor.black.cgColor
        backButton.layer.shadowOffset = CGSize(width: 0, height: 4)
        backButton.layer.shadowRadius = 8
        backButton.layer.shadowOpacity = 0.3
        backButton.layer.masksToBounds = false

        backButton.addSubview(blurView)
        backButton.addSubview(containerView)
        backButton.addSubview(chevronImageView)

        view.addSubview(backButton)
        liquidGlassBackButton = backButton

        NSLayoutConstraint.activate([
            backButton.widthAnchor.constraint(equalToConstant: 44),
            backButton.heightAnchor.constraint(equalToConstant: 44),
            backButton.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 16),
            backButton.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 16),

            blurView.topAnchor.constraint(equalTo: backButton.topAnchor),
            blurView.leadingAnchor.constraint(equalTo: backButton.leadingAnchor),
            blurView.trailingAnchor.constraint(equalTo: backButton.trailingAnchor),
            blurView.bottomAnchor.constraint(equalTo: backButton.bottomAnchor),

            containerView.topAnchor.constraint(equalTo: backButton.topAnchor),
            containerView.leadingAnchor.constraint(equalTo: backButton.leadingAnchor),
            containerView.trailingAnchor.constraint(equalTo: backButton.trailingAnchor),
            containerView.bottomAnchor.constraint(equalTo: backButton.bottomAnchor),

            chevronImageView.centerXAnchor.constraint(equalTo: backButton.centerXAnchor),
            chevronImageView.centerYAnchor.constraint(equalTo: backButton.centerYAnchor)
        ])

        backButton.addTarget(self, action: #selector(backButtonTapped), for: .touchUpInside)
        backButton.addTarget(self, action: #selector(backButtonTouchDown), for: .touchDown)
        backButton.addTarget(self, action: #selector(backButtonTouchUp), for: [.touchUpInside, .touchUpOutside, .touchCancel])
    }

    @objc private func backButtonTapped() {
        navigationController?.popViewController(animated: true)
    }

    @objc private func backButtonTouchDown() {
        UIView.animate(withDuration: 0.15, delay: 0, options: [.curveEaseOut]) {
            self.liquidGlassBackButton?.transform = CGAffineTransform(scaleX: 0.9, y: 0.9)
            self.liquidGlassBackButton?.alpha = 0.8
        }
    }

    @objc private func backButtonTouchUp() {
        UIView.animate(withDuration: 0.3, delay: 0, usingSpringWithDamping: 0.5, initialSpringVelocity: 0.5, options: []) {
            self.liquidGlassBackButton?.transform = .identity
            self.liquidGlassBackButton?.alpha = 1.0
        }
    }

    // MARK: - Segue

    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        if segue.identifier == "ShowCreateAnnouncement",
           let createVC = segue.destination as? CreateAnnouncementViewController {
            createVC.hackathonId = hackathon?.id
            createVC.hackathonEndDate = hackathon?.dates.end
            createVC.organizerName = hackathon?.organizer
                ?? UserDataModel.shared.getCurrentUser()?.fullName
        }
    }
}

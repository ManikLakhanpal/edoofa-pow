//
//  OrganizerHackathonOverviewViewController.swift
//  HackMate
//
//  Created by Manik lakhanpal on 18/12/25.
//

import UIKit
import XLPagerTabStrip

class OrganizerHackathonOverviewViewController: UIViewController, IndicatorInfoProvider {

    // MARK: - Properties

    var hackathon: Hackathon?

    private let scrollView = UIScrollView()
    private let contentView = UIView()
    private let mainStackView = UIStackView()

    private let bannerImageView = UIImageView()
    private let hackathonNameLabel = UILabel()
    private let taglineLabel = UILabel()
    private let metadataStackView = UIStackView()

    private let tabsContainerView = UIView()
    private let tabsStackView = UIStackView()
    private var tabButtons: [UIButton] = []
    private var tabUnderlines: [UIView] = []
    private let tabTitles = ["Overview", "Announcements", "Teams", "Submissions"]

    private let quickActionsStackView = UIStackView()
    private let overviewStackView = UIStackView()
    private let removeHackathonButton = UIButton(type: .system)

    private let dateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "MMM d"
        return f
    }()

    private let deadlineDateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "MMM d, yyyy"
        return f
    }()

    private let actionGuardDateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "MMM d, yyyy"
        return f
    }()

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        populateData()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        if let pager = parent as? ButtonBarPagerTabStripViewController {
            updateTabSelection(selectedIndex: pager.currentIndex)
        }
    }

    // MARK: - Setup

    private func setupUI() {
        view.backgroundColor = UIColor(red: 0.063, green: 0.067, blue: 0.114, alpha: 1.0)

        scrollView.translatesAutoresizingMaskIntoConstraints = false
        scrollView.showsVerticalScrollIndicator = true
        scrollView.alwaysBounceVertical = true

        contentView.translatesAutoresizingMaskIntoConstraints = false

        mainStackView.translatesAutoresizingMaskIntoConstraints = false
        mainStackView.axis = .vertical
        mainStackView.spacing = 28
        mainStackView.alignment = .fill

        view.addSubview(scrollView)
        scrollView.addSubview(contentView)
        contentView.addSubview(mainStackView)

        // Hero Section
        setupHeroSection()

        // Tabs (between header and Quick Actions)
        setupTabsSection()

        // Quick Actions
        setupQuickActionsSection()

        // Overview / Analytics
        setupOverviewSection()

        // Danger Zone
        setupDangerZone()

        // Custom spacing: 24pt between header and tabs, 16pt between tabs and Quick Actions
        if mainStackView.arrangedSubviews.count >= 2 {
            mainStackView.setCustomSpacing(24, after: mainStackView.arrangedSubviews[0])
            mainStackView.setCustomSpacing(16, after: mainStackView.arrangedSubviews[1])
        }

        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: view.topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: view.bottomAnchor),

            contentView.topAnchor.constraint(equalTo: scrollView.contentLayoutGuide.topAnchor),
            contentView.leadingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.leadingAnchor),
            contentView.trailingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.trailingAnchor),
            contentView.bottomAnchor.constraint(equalTo: scrollView.contentLayoutGuide.bottomAnchor),
            contentView.widthAnchor.constraint(equalTo: scrollView.frameLayoutGuide.widthAnchor),

            mainStackView.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 0),
            mainStackView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16),
            mainStackView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -16),
            mainStackView.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -32)
        ])
    }

    private func setupHeroSection() {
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

        metadataStackView.axis = .horizontal
        metadataStackView.spacing = 8
        metadataStackView.alignment = .center

        let heroInfoStack = UIStackView(arrangedSubviews: [hackathonNameLabel, taglineLabel, metadataStackView])
        heroInfoStack.axis = .vertical
        heroInfoStack.spacing = 10
        heroInfoStack.alignment = .leading

        let heroStack = UIStackView(arrangedSubviews: [bannerImageView, heroInfoStack])
        heroStack.axis = .vertical
        heroStack.spacing = 12
        heroStack.alignment = .fill

        mainStackView.addArrangedSubview(heroStack)

        NSLayoutConstraint.activate([
            bannerImageView.heightAnchor.constraint(equalToConstant: 200),
            heroInfoStack.leadingAnchor.constraint(equalTo: heroStack.leadingAnchor, constant: 0),
            heroInfoStack.trailingAnchor.constraint(equalTo: heroStack.trailingAnchor, constant: 0)
        ])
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
            button.titleLabel?.font = UIFont.systemFont(ofSize: 12, weight: .medium)
            button.titleLabel?.numberOfLines = 1
            button.titleLabel?.adjustsFontSizeToFitWidth = true
            button.titleLabel?.minimumScaleFactor = 0.8
            button.contentHorizontalAlignment = .center
            button.tag = index
            button.addTarget(self, action: #selector(tabButtonTapped(_:)), for: .touchUpInside)
            return button
        }

        tabButtons.forEach { button in
            let wrapper = UIView()
            wrapper.translatesAutoresizingMaskIntoConstraints = false
            let underline = UIView()
            underline.translatesAutoresizingMaskIntoConstraints = false
            underline.backgroundColor = .white
            underline.isHidden = true
            tabUnderlines.append(underline)
            wrapper.addSubview(button)
            wrapper.addSubview(underline)
            NSLayoutConstraint.activate([
                button.topAnchor.constraint(equalTo: wrapper.topAnchor),
                button.leadingAnchor.constraint(equalTo: wrapper.leadingAnchor),
                button.trailingAnchor.constraint(equalTo: wrapper.trailingAnchor),
                button.bottomAnchor.constraint(equalTo: wrapper.bottomAnchor),
                underline.heightAnchor.constraint(equalToConstant: 2),
                underline.leadingAnchor.constraint(equalTo: wrapper.leadingAnchor),
                underline.trailingAnchor.constraint(equalTo: wrapper.trailingAnchor),
                underline.bottomAnchor.constraint(equalTo: wrapper.bottomAnchor)
            ])
            tabsStackView.addArrangedSubview(wrapper)
        }
        tabsContainerView.addSubview(tabsStackView)

        mainStackView.addArrangedSubview(tabsContainerView)

        NSLayoutConstraint.activate([
            tabsStackView.topAnchor.constraint(equalTo: tabsContainerView.topAnchor),
            tabsStackView.leadingAnchor.constraint(equalTo: tabsContainerView.leadingAnchor),
            tabsStackView.trailingAnchor.constraint(equalTo: tabsContainerView.trailingAnchor),
            tabsStackView.bottomAnchor.constraint(equalTo: tabsContainerView.bottomAnchor),
            tabsContainerView.heightAnchor.constraint(equalToConstant: 44)
        ])

        updateTabSelection(selectedIndex: 0)
    }

    @objc private func tabButtonTapped(_ sender: UIButton) {
        let index = sender.tag
        (parent as? ButtonBarPagerTabStripViewController)?.moveToViewController(at: index, animated: true)
        updateTabSelection(selectedIndex: index)
    }

    private func updateTabSelection(selectedIndex: Int) {
        let activeColor = UIColor.white
        let inactiveColor = UIColor(red: 0.6, green: 0.6, blue: 0.6, alpha: 1.0)

        tabButtons.enumerated().forEach { index, button in
            button.setTitleColor(index == selectedIndex ? activeColor : inactiveColor, for: .normal)
            button.titleLabel?.font = UIFont.systemFont(ofSize: 12, weight: index == selectedIndex ? .semibold : .medium)
        }
        tabUnderlines.enumerated().forEach { index, underline in
            underline.isHidden = index != selectedIndex
        }
    }

    private func setupQuickActionsSection() {
        let titleLabel = makeSectionTitle("Quick Actions")
        quickActionsStackView.axis = .vertical
        quickActionsStackView.spacing = 10
        quickActionsStackView.alignment = .fill

        let makeAnnouncementRow = ActionRowView()
        makeAnnouncementRow.configure(
            icon: UIImage(systemName: "megaphone.fill", withConfiguration: UIImage.SymbolConfiguration(pointSize: 20, weight: .medium)),
            title: "Make Announcement"
        )
        makeAnnouncementRow.onTap = { [weak self] in self?.makeAnnouncementTapped() }

        let publishResultsRow = ActionRowView()
        publishResultsRow.configure(
            icon: UIImage(systemName: "trophy.fill", withConfiguration: UIImage.SymbolConfiguration(pointSize: 20, weight: .medium)),
            title: "Publish Results"
        )
        publishResultsRow.onTap = { [weak self] in self?.publishResultsTapped() }



        quickActionsStackView.addArrangedSubview(makeAnnouncementRow)
        quickActionsStackView.addArrangedSubview(publishResultsRow)

        let sectionStack = UIStackView(arrangedSubviews: [titleLabel, quickActionsStackView])
        sectionStack.axis = .vertical
        sectionStack.spacing = 12
        mainStackView.addArrangedSubview(sectionStack)
    }

    private func setupOverviewSection() {
        let titleLabel = makeSectionTitle("Overview")
        overviewStackView.axis = .vertical
        overviewStackView.spacing = 12
        overviewStackView.alignment = .fill

        let sectionStack = UIStackView(arrangedSubviews: [titleLabel, overviewStackView])
        sectionStack.axis = .vertical
        sectionStack.spacing = 12
        mainStackView.addArrangedSubview(sectionStack)
    }

    private func setupDangerZone() {
        removeHackathonButton.backgroundColor = UIColor(red: 0.96, green: 0.26, blue: 0.21, alpha: 0.2)
        removeHackathonButton.setTitleColor(UIColor(red: 0.96, green: 0.26, blue: 0.21, alpha: 1.0), for: .normal)
        removeHackathonButton.layer.cornerRadius = 12
        removeHackathonButton.titleLabel?.font = UIFont.systemFont(ofSize: 17, weight: .semibold)
        removeHackathonButton.setTitle("Delete Hackathon", for: .normal)
        removeHackathonButton.addTarget(self, action: #selector(removeHackathonTapped), for: .touchUpInside)

        mainStackView.addArrangedSubview(removeHackathonButton)

        NSLayoutConstraint.activate([
            removeHackathonButton.heightAnchor.constraint(equalToConstant: 52)
        ])
    }

    private func makeSectionTitle(_ text: String) -> UILabel {
        let label = UILabel()
        label.text = text
        label.font = UIFont.boldSystemFont(ofSize: 20)
        label.textColor = .white
        label.numberOfLines = 1
        return label
    }

    private func makeAnalyticsCard(title: String, value: String, progress: Float? = nil) -> UIView {
        let container = UIView()
        container.backgroundColor = UIColor(red: 0.103, green: 0.110, blue: 0.194, alpha: 1.0)
        container.layer.cornerRadius = 12
        container.translatesAutoresizingMaskIntoConstraints = false

        let titleLabel = UILabel()
        titleLabel.text = title
        titleLabel.font = UIFont.systemFont(ofSize: 14)
        titleLabel.textColor = UIColor(red: 0.6, green: 0.6, blue: 0.6, alpha: 1.0)
        titleLabel.numberOfLines = 0

        let valueLabel = UILabel()
        valueLabel.text = value
        valueLabel.font = UIFont.boldSystemFont(ofSize: 18)
        valueLabel.textColor = .white
        valueLabel.numberOfLines = 0

        let cardStack = UIStackView(arrangedSubviews: [titleLabel, valueLabel])
        cardStack.axis = .vertical
        cardStack.spacing = 4
        cardStack.translatesAutoresizingMaskIntoConstraints = false

        container.addSubview(cardStack)

        var constraints: [NSLayoutConstraint] = [
            cardStack.topAnchor.constraint(equalTo: container.topAnchor, constant: 16),
            cardStack.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 16),
            cardStack.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -16)
        ]

        if let progress = progress {
            let progressView = UIProgressView(progressViewStyle: .default)
            progressView.progress = progress
            progressView.translatesAutoresizingMaskIntoConstraints = false
            progressView.progressTintColor = UIColor(red: 0.357, green: 0.388, blue: 0.917, alpha: 1.0)
            progressView.trackTintColor = UIColor(white: 0.3, alpha: 1.0)
            container.addSubview(progressView)
            constraints += [
                progressView.topAnchor.constraint(equalTo: cardStack.bottomAnchor, constant: 12),
                progressView.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 16),
                progressView.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -16),
                progressView.bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -16)
            ]
        } else {
            constraints.append(cardStack.bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -16))
        }

        NSLayoutConstraint.activate(constraints)
        return container
    }

    private func makeAnalyticsCardWithChips(title: String, chips: [String]) -> UIView {
        let container = UIView()
        container.backgroundColor = UIColor(red: 0.103, green: 0.110, blue: 0.194, alpha: 1.0)
        container.layer.cornerRadius = 12
        container.translatesAutoresizingMaskIntoConstraints = false

        let titleLabel = UILabel()
        titleLabel.text = title
        titleLabel.font = UIFont.systemFont(ofSize: 14)
        titleLabel.textColor = UIColor(red: 0.6, green: 0.6, blue: 0.6, alpha: 1.0)
        titleLabel.numberOfLines = 0

        let chipsStack = UIStackView()
        chipsStack.axis = .horizontal
        chipsStack.spacing = 8
        chipsStack.alignment = .leading
        chipsStack.distribution = .fillProportionally
        chipsStack.translatesAutoresizingMaskIntoConstraints = false

        for chipText in chips {
            let chipLabel = UILabel()
            chipLabel.text = chipText
            chipLabel.font = UIFont.systemFont(ofSize: 13, weight: .medium)
            chipLabel.textColor = .white
            chipLabel.numberOfLines = 1
            chipLabel.translatesAutoresizingMaskIntoConstraints = false

            let chipContainer = UIView()
            chipContainer.backgroundColor = UIColor(red: 0.357, green: 0.388, blue: 0.917, alpha: 0.3)
            chipContainer.layer.cornerRadius = 8
            chipContainer.clipsToBounds = true
            chipContainer.translatesAutoresizingMaskIntoConstraints = false
            chipContainer.addSubview(chipLabel)

            NSLayoutConstraint.activate([
                chipLabel.topAnchor.constraint(equalTo: chipContainer.topAnchor, constant: 6),
                chipLabel.leadingAnchor.constraint(equalTo: chipContainer.leadingAnchor, constant: 10),
                chipLabel.trailingAnchor.constraint(equalTo: chipContainer.trailingAnchor, constant: -10),
                chipLabel.bottomAnchor.constraint(equalTo: chipContainer.bottomAnchor, constant: -6)
            ])
            chipsStack.addArrangedSubview(chipContainer)
        }

        let cardStack = UIStackView(arrangedSubviews: [titleLabel, chipsStack])
        cardStack.axis = .vertical
        cardStack.spacing = 8
        cardStack.translatesAutoresizingMaskIntoConstraints = false

        container.addSubview(cardStack)

        NSLayoutConstraint.activate([
            cardStack.topAnchor.constraint(equalTo: container.topAnchor, constant: 16),
            cardStack.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 16),
            cardStack.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -16),
            cardStack.bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -16)
        ])
        return container
    }

    // MARK: - Data Population

    private func populateData() {
        guard let h = hackathon else {
            hackathonNameLabel.text = "Hackathon Name"
            taglineLabel.text = "Tagline"
            buildOverviewCards(participants: 0, maxParticipants: nil, registrationDeadline: nil, registrationStatus: nil, teamSize: 0, categories: nil)
            return
        }

        bannerImageView.loadHackathonBanner(from: h.bannerImage)
        hackathonNameLabel.text = h.name
        taglineLabel.text = h.tagline
        taglineLabel.isHidden = h.tagline.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty

        // Metadata row
        metadataStackView.arrangedSubviews.forEach { $0.removeFromSuperview() }
        var metaItems: [String] = [
            h.registrationStatus.text,
            "\(dateFormatter.string(from: h.dates.start)) - \(dateFormatter.string(from: h.dates.end))",
            h.type.rawValue
        ]
        if let prize = h.totalPrize { metaItems.append(prize) }
        if let loc = h.location { metaItems.append(loc) }

        let metaLabel = UILabel()
        metaLabel.text = metaItems.joined(separator: " • ")
        metaLabel.font = UIFont.systemFont(ofSize: 13)
        metaLabel.textColor = UIColor(red: 0.6, green: 0.6, blue: 0.6, alpha: 1.0)
        metaLabel.numberOfLines = 0
        metaLabel.lineBreakMode = .byWordWrapping
        metadataStackView.addArrangedSubview(metaLabel)

        let participants = h.currentParticipants ?? 0
        let maxParticipants = h.maxParticipants
        let progress: Float? = maxParticipants.map { max(0, min(1, Float(participants) / Float(max(1, $0)))) }
        buildOverviewCards(
            participants: participants,
            maxParticipants: maxParticipants,
            registrationDeadline: h.registrationDeadline,
            registrationStatus: h.registrationStatus,
            teamSize: h.teamSize,
            categories: h.categories
        )
    }

    private func registrationDeadlineDisplay(registrationDeadline: Date?, registrationStatus: RegistrationStatus?) -> String {
        guard let deadline = registrationDeadline else { return "—" }
        let dateStr = deadlineDateFormatter.string(from: deadline)
        switch registrationStatus {
        case .closed, .full: return "Closed on \(dateStr)"
        default: return "Closes on \(dateStr)"
        }
    }

    private func buildOverviewCards(participants: Int, maxParticipants: Int?, registrationDeadline: Date?, registrationStatus: RegistrationStatus?, teamSize: Int, categories: [String]?) {
        overviewStackView.arrangedSubviews.forEach { $0.removeFromSuperview() }

        let participantsValue = maxParticipants.map { "\(participants)/\($0)" } ?? "\(participants)"
        let participantsProgress: Float? = maxParticipants.map { max(0, min(1, Float(participants) / Float(max(1, $0)))) }
        overviewStackView.addArrangedSubview(makeAnalyticsCard(title: "Participants", value: participantsValue, progress: participantsProgress))

        let registrationDeadlineValue = registrationDeadlineDisplay(registrationDeadline: registrationDeadline, registrationStatus: registrationStatus)
        overviewStackView.addArrangedSubview(makeAnalyticsCard(title: "Registration Deadline", value: registrationDeadlineValue))

        overviewStackView.addArrangedSubview(makeAnalyticsCard(title: "Team Size", value: "1 – \(teamSize) members"))

        if let cats = categories, !cats.isEmpty {
            overviewStackView.addArrangedSubview(makeAnalyticsCardWithChips(title: "Categories", chips: cats))
        }
    }

    // MARK: - Actions

    private func isPastHackathon() -> Bool {
        guard let hackathon = hackathon else { return false }
        return Date() >= hackathon.dates.end
    }

    private func pastHackathonMessage() -> String {
        guard let hackathon = hackathon else { return "This hackathon has ended." }
        let endDate = actionGuardDateFormatter.string(from: hackathon.dates.end)
        return "This hackathon ended on \(endDate). You can no longer make announcements or publish results."
    }

    private func makeAnnouncementTapped() {
        if isPastHackathon() {
            showAlert(title: "Hackathon Ended", message: pastHackathonMessage())
            return
        }
        performSegue(withIdentifier: "ShowCreateAnnouncement", sender: nil)
    }

    private func publishResultsTapped() {
        if isPastHackathon() {
            showAlert(title: "Hackathon Ended", message: pastHackathonMessage())
            return
        }
        let vc = PublishResultsViewController()
        vc.hackathon = hackathon
        vc.modalPresentationStyle = .pageSheet
        if let sheet = vc.sheetPresentationController {
            sheet.detents = [.large()]
        }
        // Present from the navigation controller (or parent) since this VC
        // is a child tab inside XLPagerTabStrip and self.present() may be intercepted.
        let presenter = navigationController ?? parent ?? self
        presenter.present(vc, animated: true)
    }

    private func editHackathonTapped() {
        showAlert(title: "Edit Hackathon", message: "Edit flow coming soon.")
    }

    @objc private func removeHackathonTapped() {
        let alert = UIAlertController(
            title: "Delete Hackathon",
            message: "Are you sure you want to remove this hackathon? This action cannot be undone.",
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        alert.addAction(UIAlertAction(title: "Remove", style: .destructive) { [weak self] _ in
            self?.confirmRemoveHackathon()
        })
        present(alert, animated: true)
    }

    private func confirmRemoveHackathon() {
        guard let hackathon = hackathon else { return }
        Task {
            do {
                _ = try await HackathonDataModel.shared.deleteHackathonInSupabase(by: hackathon.id)
                await MainActor.run {
                    if let tabBarController = self.tabBarController {
                        tabBarController.selectedIndex = 0
                        navigationController?.popToRootViewController(animated: true)
                    }
                    showAlert(title: "Success", message: "Hackathon removed successfully")
                }
            } catch {
                await MainActor.run {
                    showAlert(title: "Error", message: error.localizedDescription)
                }
            }
        }
    }

    private func showAlert(title: String, message: String) {
        let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }

    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        if segue.identifier == "ShowCreateAnnouncement",
           let createVC = segue.destination as? CreateAnnouncementViewController {
            createVC.hackathonId = hackathon?.id
            createVC.hackathonEndDate = hackathon?.dates.end
            createVC.organizerName = hackathon?.organizer
                ?? UserDataModel.shared.getCurrentUser()?.fullName
        }
    }

    // MARK: - IndicatorInfoProvider

    func indicatorInfo(for pagerTabStripController: PagerTabStripViewController) -> IndicatorInfo {
        return IndicatorInfo(title: "Overview")
    }
}

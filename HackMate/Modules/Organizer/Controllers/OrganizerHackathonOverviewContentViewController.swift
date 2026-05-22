//
//  OrganizerHackathonOverviewContentViewController.swift
//  HackMate
//
//  Content-only view for Overview tab: Quick Actions, Analytics, Danger Zone.
//  No header, no tabs. Used as child of ViewHackathonViewController.
//

import UIKit

class OrganizerHackathonOverviewContentViewController: UIViewController {

    // MARK: - Properties

    var hackathon: Hackathon?

    private let mainStackView = UIStackView()

    private let quickActionsStackView = UIStackView()
    private let overviewStackView = UIStackView()
    private let removeHackathonButton = UIButton(type: .system)

    private let actionGuardDateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "MMM d, yyyy"
        return f
    }()

    private var isDescriptionExpanded = false
    private let descriptionLabel = UILabel()
    private let readMoreButton = UIButton(type: .system)
    private var descriptionStack: UIStackView?

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        populateData()
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        Task { await loadLiveStats() }
    }

    // MARK: - Setup

    private func setupUI() {
        view.backgroundColor = UIColor(red: 0.063, green: 0.067, blue: 0.114, alpha: 1.0)

        mainStackView.translatesAutoresizingMaskIntoConstraints = false
        mainStackView.axis = .vertical
        mainStackView.spacing = 0
        mainStackView.alignment = .fill

        view.addSubview(mainStackView)

        setupDescriptionSection()
        setupQuickActionsSection()
        setupOverviewSection()
        setupDangerZone()

        NSLayoutConstraint.activate([
            mainStackView.topAnchor.constraint(equalTo: view.topAnchor, constant: 24),
            mainStackView.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            mainStackView.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16)
        ])
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        let contentHeight = mainStackView.frame.maxY + 24
        NotificationCenter.default.post(
            name: .hackathonTabContentHeightDidChange,
            object: nil,
            userInfo: ["height": contentHeight, "viewController": self]
        )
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
        mainStackView.setCustomSpacing(28, after: sectionStack)
    }

    private func setupDescriptionSection() {
        let titleLabel = makeSectionTitle("Description")

        descriptionLabel.font = UIFont.systemFont(ofSize: 15)
        descriptionLabel.textColor = UIColor(red: 0.6, green: 0.6, blue: 0.6, alpha: 1.0)
        descriptionLabel.numberOfLines = 0
        descriptionLabel.lineBreakMode = .byWordWrapping

        readMoreButton.setTitle("Read More", for: .normal)
        readMoreButton.setTitleColor(UIColor(red: 0.357, green: 0.388, blue: 0.917, alpha: 1.0), for: .normal)
        readMoreButton.titleLabel?.font = UIFont.systemFont(ofSize: 15, weight: .medium)
        readMoreButton.addTarget(self, action: #selector(readMoreTapped), for: .touchUpInside)
        readMoreButton.contentHorizontalAlignment = .left
        readMoreButton.isHidden = true

        let descStack = UIStackView(arrangedSubviews: [descriptionLabel, readMoreButton])
        descStack.axis = .vertical
        descStack.spacing = 8
        descStack.alignment = .leading
        descriptionStack = descStack

        let sectionStack = UIStackView(arrangedSubviews: [titleLabel, descStack])
        sectionStack.axis = .vertical
        sectionStack.spacing = 10
        mainStackView.addArrangedSubview(sectionStack)
        mainStackView.setCustomSpacing(28, after: sectionStack)
    }

    private func setupOverviewSection() {
        let titleLabel = makeSectionTitle("Overview")
        overviewStackView.axis = .vertical
        overviewStackView.spacing = 16
        overviewStackView.alignment = .fill

        let sectionStack = UIStackView(arrangedSubviews: [titleLabel, overviewStackView])
        sectionStack.axis = .vertical
        sectionStack.spacing = 12
        mainStackView.addArrangedSubview(sectionStack)
        mainStackView.setCustomSpacing(28, after: sectionStack)
    }

    @objc private func readMoreTapped() {
        isDescriptionExpanded.toggle()
        descriptionLabel.numberOfLines = isDescriptionExpanded ? 0 : 4
        readMoreButton.setTitle(isDescriptionExpanded ? "Show Less" : "Read More", for: .normal)
    }

    private func setupDangerZone() {
        removeHackathonButton.backgroundColor = UIColor(red: 0.96, green: 0.26, blue: 0.21, alpha: 0.2)
        removeHackathonButton.setTitleColor(UIColor(red: 0.96, green: 0.26, blue: 0.21, alpha: 1.0), for: .normal)
        removeHackathonButton.layer.cornerRadius = 16
        removeHackathonButton.titleLabel?.font = UIFont.systemFont(ofSize: 17, weight: .semibold)
        removeHackathonButton.setTitle("Delete Hackathon", for: .normal)
        removeHackathonButton.addTarget(self, action: #selector(removeHackathonTapped), for: .touchUpInside)

        mainStackView.addArrangedSubview(removeHackathonButton)
        mainStackView.setCustomSpacing(16, after: mainStackView.arrangedSubviews[mainStackView.arrangedSubviews.count - 2])

        NSLayoutConstraint.activate([
            removeHackathonButton.heightAnchor.constraint(equalToConstant: 52)
        ])
    }

    private func makeSectionTitle(_ text: String) -> UILabel {
        let label = UILabel()
        label.text = text
        label.font = UIFont.systemFont(ofSize: 17, weight: .semibold)
        label.textColor = .white
        label.numberOfLines = 1
        return label
    }

    private func makeAnalyticsCard(title: String, value: String, progress: Float? = nil) -> UIView {
        let container = UIView()
        container.backgroundColor = UIColor(red: 0.103, green: 0.110, blue: 0.194, alpha: 1.0)
        container.layer.cornerRadius = 16
        container.layer.shadowColor = UIColor.black.cgColor
        container.layer.shadowOffset = CGSize(width: 0, height: 2)
        container.layer.shadowRadius = 8
        container.layer.shadowOpacity = 0.03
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

        let cardPadding: CGFloat = 18
        var constraints: [NSLayoutConstraint] = [
            cardStack.topAnchor.constraint(equalTo: container.topAnchor, constant: cardPadding),
            cardStack.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: cardPadding),
            cardStack.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -cardPadding)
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
                progressView.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: cardPadding),
                progressView.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -cardPadding),
                progressView.bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -cardPadding)
            ]
        } else {
            constraints.append(cardStack.bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -cardPadding))
        }

        NSLayoutConstraint.activate(constraints)
        return container
    }

    private func makeAnalyticsCardWithChips(title: String, chips: [String]) -> UIView {
        let container = UIView()
        container.backgroundColor = UIColor(red: 0.103, green: 0.110, blue: 0.194, alpha: 1.0)
        container.layer.cornerRadius = 16
        container.layer.shadowColor = UIColor.black.cgColor
        container.layer.shadowOffset = CGSize(width: 0, height: 2)
        container.layer.shadowRadius = 8
        container.layer.shadowOpacity = 0.03
        container.translatesAutoresizingMaskIntoConstraints = false

        let titleLabel = UILabel()
        titleLabel.text = title
        titleLabel.font = UIFont.systemFont(ofSize: 14)
        titleLabel.textColor = UIColor(red: 0.6, green: 0.6, blue: 0.6, alpha: 1.0)
        titleLabel.numberOfLines = 0

        let categoriesContainerView = CategoryChipsView()
        categoriesContainerView.translatesAutoresizingMaskIntoConstraints = false
        categoriesContainerView.categories = chips

        let cardStack = UIStackView(arrangedSubviews: [titleLabel, categoriesContainerView])
        cardStack.axis = .vertical
        cardStack.spacing = 8
        cardStack.translatesAutoresizingMaskIntoConstraints = false

        container.addSubview(cardStack)

        let cardPadding: CGFloat = 18
        NSLayoutConstraint.activate([
            cardStack.topAnchor.constraint(equalTo: container.topAnchor, constant: cardPadding),
            cardStack.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: cardPadding),
            cardStack.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -cardPadding),
            cardStack.bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -cardPadding)
        ])
        return container
    }

    // MARK: - Data Population

    private func populateData() {
        guard let h = hackathon else {
            descriptionLabel.text = nil
            readMoreButton.isHidden = true
            buildOverviewCards(totalTeams: 0, totalSubmissions: 0, teamSize: 0, categories: nil)
            return
        }
        let desc = h.description.trimmingCharacters(in: .whitespacesAndNewlines)
        descriptionLabel.text = desc.isEmpty ? nil : desc
        descriptionLabel.numberOfLines = isDescriptionExpanded ? 0 : 4
        let maxWidth = UIScreen.main.bounds.width - 32 - 32
        let tempLabel = UILabel()
        tempLabel.text = desc
        tempLabel.font = UIFont.systemFont(ofSize: 15)
        tempLabel.numberOfLines = 0
        let fullSize = tempLabel.sizeThatFits(CGSize(width: maxWidth, height: CGFloat.greatestFiniteMagnitude))
        let lineHeight = UIFont.systemFont(ofSize: 15).lineHeight
        let fourLineHeight = lineHeight * 4
        let needsReadMore = !desc.isEmpty && fullSize.height > fourLineHeight
        readMoreButton.isHidden = !needsReadMore
        descriptionStack?.isHidden = desc.isEmpty
        if needsReadMore {
            readMoreButton.setTitle(isDescriptionExpanded ? "Show Less" : "Read More", for: .normal)
        }

        buildOverviewCards(totalTeams: 0, totalSubmissions: 0, teamSize: h.teamSize, categories: h.categories)
    }

    private func buildOverviewCards(totalTeams: Int, totalSubmissions: Int, teamSize: Int, categories: [String]?) {
        overviewStackView.arrangedSubviews.forEach { $0.removeFromSuperview() }

        overviewStackView.addArrangedSubview(makeAnalyticsCard(title: "Total Teams", value: "\(totalTeams)"))
        overviewStackView.addArrangedSubview(makeAnalyticsCard(title: "Total Submissions", value: "\(totalSubmissions)"))
        overviewStackView.addArrangedSubview(makeAnalyticsCard(title: "Team Size", value: "1 – \(teamSize) members"))

        if let cats = categories, !cats.isEmpty {
            overviewStackView.addArrangedSubview(makeAnalyticsCardWithChips(title: "Categories", chips: cats))
        }
    }

    // MARK: - Live Stats

    private func loadLiveStats() async {
        guard let hackathon = hackathon else { return }
        do {
            async let teams = SupabaseDataService.shared.fetchTeams(forHackathon: hackathon.id)
            async let submissions = SupabaseDataService.shared.fetchSubmissions(forHackathon: hackathon.id)
            let (fetchedTeams, fetchedSubmissions) = try await (teams, submissions)
            await MainActor.run {
                buildOverviewCards(
                    totalTeams: fetchedTeams.count,
                    totalSubmissions: fetchedSubmissions.count,
                    teamSize: hackathon.teamSize,
                    categories: hackathon.categories
                )
            }
        } catch {
            print("⚠️ loadLiveStats failed: \(error)")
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
        parent?.performSegue(withIdentifier: "ShowCreateAnnouncement", sender: nil)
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
        // Present from parent (ViewHackathonViewController) — same pattern as makeAnnouncementTapped
        let presenter = parent ?? self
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
}

//
//  PublishResultsViewController.swift
//  HackMate
//
//  Prize Assignment screen — one card per hackathon prize.
//  Organiser picks a winning team for each prize, then publishes.
//

import UIKit

final class PublishResultsViewController: UIViewController {

    private enum PublishFlowError: LocalizedError {
        case hackathonUnavailable
        case teamAlreadyAwarded(teamName: String)

        var errorDescription: String? {
            switch self {
            case .hackathonUnavailable:
                return "This hackathon could not be refreshed from server. Please reopen and try again."
            case .teamAlreadyAwarded(let teamName):
                return "\(teamName) already has a published reward for this hackathon. A team can receive only one reward."
            }
        }
    }

    // MARK: - Input
    var hackathon: Hackathon?

    // MARK: - Palette
    private enum K {
        static let bg        = UIColor(red: 0.075, green: 0.082, blue: 0.145, alpha: 1)
        static let card      = UIColor(red: 0.118, green: 0.125, blue: 0.216, alpha: 1)
        static let accent    = UIColor(red: 0.357, green: 0.388, blue: 0.917, alpha: 1)
        static let secondary = UIColor(red: 0.6, green: 0.6, blue: 0.6, alpha: 1)
    }

    // MARK: - UI — Header

    private let dragHandle: UIView = {
        let v = UIView()
        v.backgroundColor = UIColor.white.withAlphaComponent(0.2)
        v.layer.cornerRadius = 2.5
        v.translatesAutoresizingMaskIntoConstraints = false
        return v
    }()

    private let headerIconView: UIView = {
        let container = UIView()
        container.backgroundColor = UIColor(red: 0.357, green: 0.388, blue: 0.917, alpha: 0.18)
        container.layer.cornerRadius = 22
        container.translatesAutoresizingMaskIntoConstraints = false
        let icon = UIImageView(image: UIImage(systemName: "trophy.fill"))
        icon.tintColor = UIColor(red: 0.557, green: 0.588, blue: 1.0, alpha: 1.0)
        icon.contentMode = .scaleAspectFit
        icon.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(icon)
        NSLayoutConstraint.activate([
            icon.centerXAnchor.constraint(equalTo: container.centerXAnchor),
            icon.centerYAnchor.constraint(equalTo: container.centerYAnchor),
            icon.widthAnchor.constraint(equalToConstant: 22),
            icon.heightAnchor.constraint(equalToConstant: 22)
        ])
        return container
    }()

    private let titleLabel: UILabel = {
        let l = UILabel()
        l.text = "Assign Winners"
        l.font = .systemFont(ofSize: 20, weight: .bold)
        l.textColor = .white
        l.translatesAutoresizingMaskIntoConstraints = false
        return l
    }()

    private let subtitleLabel: UILabel = {
        let l = UILabel()
        l.text = "Assign winners, or skip prizes with no eligible team"
        l.font = .systemFont(ofSize: 13)
        l.textColor = UIColor.white.withAlphaComponent(0.45)
        l.translatesAutoresizingMaskIntoConstraints = false
        return l
    }()

    private let closeButton: UIButton = {
        let b = UIButton(type: .system)
        let cfg = UIImage.SymbolConfiguration(pointSize: 14, weight: .medium)
        b.setImage(UIImage(systemName: "xmark", withConfiguration: cfg), for: .normal)
        b.tintColor = UIColor.white.withAlphaComponent(0.5)
        b.backgroundColor = UIColor.white.withAlphaComponent(0.08)
        b.layer.cornerRadius = 15
        b.translatesAutoresizingMaskIntoConstraints = false
        return b
    }()

    // MARK: - UI — Body

    private let scrollView: UIScrollView = {
        let sv = UIScrollView()
        sv.showsVerticalScrollIndicator = false
        sv.alwaysBounceVertical = true
        sv.translatesAutoresizingMaskIntoConstraints = false
        return sv
    }()

    private let prizeStack: UIStackView = {
        let sv = UIStackView()
        sv.axis = .vertical
        sv.spacing = 16
        sv.translatesAutoresizingMaskIntoConstraints = false
        return sv
    }()

    // MARK: - UI — Footer

    private let publishButton: UIButton = {
        let b = UIButton(type: .system)
        b.setTitle("Publish Results", for: .normal)
        b.setTitleColor(.white, for: .normal)
        b.titleLabel?.font = .systemFont(ofSize: 16, weight: .semibold)
        b.backgroundColor = UIColor(red: 0.357, green: 0.388, blue: 0.917, alpha: 1)
        b.layer.cornerRadius = 16
        b.translatesAutoresizingMaskIntoConstraints = false
        let cfg = UIImage.SymbolConfiguration(pointSize: 14, weight: .semibold)
        b.setImage(UIImage(systemName: "trophy.fill", withConfiguration: cfg), for: .normal)
        b.tintColor = .white
        b.semanticContentAttribute = .forceRightToLeft
        b.imageEdgeInsets = UIEdgeInsets(top: 0, left: 10, bottom: 0, right: -10)
        return b
    }()

    private let activityIndicator: UIActivityIndicatorView = {
        let ai = UIActivityIndicatorView(style: .medium)
        ai.color = .white
        ai.hidesWhenStopped = true
        ai.translatesAutoresizingMaskIntoConstraints = false
        return ai
    }()

    // MARK: - State

    private var cardViews: [PrizeAssignmentCardView] = []
    private var teams: [Team] = []
    private var isLoadingTeams = false
    private lazy var publishDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter
    }()

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        setupBackground()
        setupHeader()
        setupScrollArea()
        setupFooter()
        loadTeams()
        buildPrizeCards()
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        animateIn()
    }

    // MARK: - Setup

    private func setupBackground() {
        view.backgroundColor = K.bg
        let gradient = CAGradientLayer()
        gradient.colors = [
            UIColor(red: 0.357, green: 0.388, blue: 0.917, alpha: 0.10).cgColor,
            UIColor.clear.cgColor
        ]
        gradient.startPoint = CGPoint(x: 0.5, y: 0)
        gradient.endPoint   = CGPoint(x: 0.5, y: 1)
        gradient.frame = CGRect(x: 0, y: 0, width: UIScreen.main.bounds.width, height: 200)
        view.layer.insertSublayer(gradient, at: 0)
    }

    private func setupHeader() {
        [dragHandle, headerIconView, titleLabel, subtitleLabel, closeButton].forEach {
            view.addSubview($0)
        }
        NSLayoutConstraint.activate([
            dragHandle.topAnchor.constraint(equalTo: view.topAnchor, constant: 12),
            dragHandle.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            dragHandle.widthAnchor.constraint(equalToConstant: 36),
            dragHandle.heightAnchor.constraint(equalToConstant: 5),

            headerIconView.topAnchor.constraint(equalTo: dragHandle.bottomAnchor, constant: 20),
            headerIconView.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            headerIconView.widthAnchor.constraint(equalToConstant: 44),
            headerIconView.heightAnchor.constraint(equalToConstant: 44),

            titleLabel.topAnchor.constraint(equalTo: headerIconView.topAnchor, constant: 1),
            titleLabel.leadingAnchor.constraint(equalTo: headerIconView.trailingAnchor, constant: 12),
            titleLabel.trailingAnchor.constraint(equalTo: closeButton.leadingAnchor, constant: -8),

            subtitleLabel.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 2),
            subtitleLabel.leadingAnchor.constraint(equalTo: titleLabel.leadingAnchor),
            subtitleLabel.trailingAnchor.constraint(equalTo: titleLabel.trailingAnchor),

            closeButton.centerYAnchor.constraint(equalTo: headerIconView.centerYAnchor),
            closeButton.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20),
            closeButton.widthAnchor.constraint(equalToConstant: 30),
            closeButton.heightAnchor.constraint(equalToConstant: 30)
        ])
        closeButton.addTarget(self, action: #selector(closeTapped), for: .touchUpInside)
    }

    private func setupScrollArea() {
        view.addSubview(scrollView)
        scrollView.addSubview(prizeStack)
        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: headerIconView.bottomAnchor, constant: 20),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -88),

            prizeStack.topAnchor.constraint(equalTo: scrollView.contentLayoutGuide.topAnchor, constant: 4),
            prizeStack.leadingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.leadingAnchor, constant: 20),
            prizeStack.trailingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.trailingAnchor, constant: -20),
            prizeStack.bottomAnchor.constraint(equalTo: scrollView.contentLayoutGuide.bottomAnchor, constant: -16),
            prizeStack.widthAnchor.constraint(equalTo: scrollView.frameLayoutGuide.widthAnchor, constant: -40)
        ])
    }

    private func setupFooter() {
        view.addSubview(publishButton)
        publishButton.addSubview(activityIndicator)
        NSLayoutConstraint.activate([
            publishButton.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            publishButton.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20),
            publishButton.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -16),
            publishButton.heightAnchor.constraint(equalToConstant: 56),
            activityIndicator.centerXAnchor.constraint(equalTo: publishButton.centerXAnchor),
            activityIndicator.centerYAnchor.constraint(equalTo: publishButton.centerYAnchor)
        ])
        publishButton.addTarget(self, action: #selector(publishTapped), for: .touchUpInside)
        publishButton.addTarget(self, action: #selector(buttonDown(_:)), for: .touchDown)
        publishButton.addTarget(self, action: #selector(buttonUp(_:)),   for: [.touchUpInside, .touchUpOutside, .touchCancel])
    }

    // MARK: - Prize Cards

    private func buildPrizeCards() {
        prizeStack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        cardViews.removeAll()

        let prizes = hackathon?.prizes ?? []

        if prizes.isEmpty {
            let emptyLabel = UILabel()
            emptyLabel.text = "No prizes defined for this hackathon.\nAdd prizes when editing the hackathon."
            emptyLabel.font = .systemFont(ofSize: 14)
            emptyLabel.textColor = UIColor.white.withAlphaComponent(0.4)
            emptyLabel.numberOfLines = 0
            emptyLabel.textAlignment = .center
            prizeStack.addArrangedSubview(emptyLabel)
            return
        }

        prizes.enumerated().forEach { _, prize in
            let card = PrizeAssignmentCardView()
            card.prize = prize
            card.teams = teams
            card.onSelectedTeamChanged = { [weak self] _ in
                self?.refreshTeamOptionsAcrossCards()
            }
            prizeStack.addArrangedSubview(card)
            cardViews.append(card)
        }

        refreshTeamOptionsAcrossCards()
    }

    // MARK: - Team Loading

    private func loadTeams() {
        guard !isLoadingTeams else { return }
        guard let hackathon = hackathon else { return }
        isLoadingTeams = true
        let localTeams = TeamDataModel.shared.getTeams(forHackathon: hackathon.id)
        if !localTeams.isEmpty {
            teams = deduplicatedTeams(localTeams)
            refreshTeamOptionsAcrossCards()
            isLoadingTeams = false
            return
        }
        Task {
            do {
                // Fetch all teams and filter locally
                let allTeams = try await SupabaseDataService.shared.fetchTeams()
                allTeams.forEach { TeamDataModel.shared.addTeam($0) }
                await MainActor.run {
                    self.teams = self.deduplicatedTeams(TeamDataModel.shared.getTeams(forHackathon: hackathon.id))
                    self.refreshTeamOptionsAcrossCards()
                    self.isLoadingTeams = false
                }
            } catch {
                print("⚠️ PublishResults: Could not fetch teams — \(error)")
                await MainActor.run {
                    self.isLoadingTeams = false
                }
            }
        }
    }

    // MARK: - Animation

    private func animateIn() {
        [scrollView, publishButton].enumerated().forEach { i, v in
            v.alpha = 0
            v.transform = CGAffineTransform(translationX: 0, y: 20)
            UIView.animate(withDuration: 0.45,
                           delay: 0.04 + Double(i) * 0.07,
                           usingSpringWithDamping: 0.85,
                           initialSpringVelocity: 0.5,
                           options: .curveEaseOut) {
                v.alpha = 1
                v.transform = .identity
            }
        }
    }

    // MARK: - Actions

    @objc private func closeTapped() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        dismiss(animated: true)
    }

    @objc private func publishTapped() {
        view.endEditing(true)

        guard let hackathon = hackathon else {
            showAlert(title: "Publish Failed", message: "Hackathon details are unavailable. Please reopen and try again.")
            return
        }

        if let guardAlert = publishGuardAlert(for: hackathon) {
            showAlert(title: guardAlert.title, message: guardAlert.message)
            return
        }

        // Validate all cards
        for card in cardViews {
            if let err = card.validate() {
                showAlert(title: "Missing Assignment", message: err)
                return
            }
        }

        if cardViews.isEmpty {
            showAlert(title: "No Prizes", message: "There are no prizes defined for this hackathon.")
            return
        }

        if let duplicateMessage = duplicateWinnerMessage() {
            showAlert(title: "Duplicate Winner", message: duplicateMessage)
            return
        }

        // Confirmation
        let hackathonName = hackathon.name
        let totalPrizeCount = cardViews.count
        let awardedPrizeCount = cardViews.filter { $0.selectedTeam != nil }.count
        let skippedPrizeCount = max(0, totalPrizeCount - awardedPrizeCount)
        let confirmationMessage: String
        if skippedPrizeCount > 0 {
            confirmationMessage = "This will publish \(awardedPrizeCount) of \(totalPrizeCount) prizes, mark \(hackathonName) as completed, and notify all participants. This cannot be undone."
        } else {
            confirmationMessage = "This will mark \(hackathonName) as completed and notify all participants. This cannot be undone."
        }
        let alert = UIAlertController(
            title: "Publish Results?",
            message: confirmationMessage,
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        alert.addAction(UIAlertAction(title: "Publish", style: .destructive) { [weak self] _ in
            self?.beginPublish()
        })
        present(alert, animated: true)
    }

    @objc private func buttonDown(_ sender: UIButton) {
        UIView.animate(withDuration: 0.12) {
            sender.transform = CGAffineTransform(scaleX: 0.97, y: 0.97)
            sender.alpha = 0.9
        }
    }

    @objc private func buttonUp(_ sender: UIButton) {
        UIView.animate(withDuration: 0.2, delay: 0, usingSpringWithDamping: 0.7, initialSpringVelocity: 0.5) {
            sender.transform = .identity
            sender.alpha = 1.0
        }
    }

    // MARK: - Async Publish Flow

    private func beginPublish() {
        guard let hackathon = hackathon else { return }
        publishButton.setTitle("", for: .normal)
        publishButton.setImage(nil, for: .normal)
        publishButton.isEnabled = false
        activityIndicator.startAnimating()
        closeButton.isEnabled = false

        Task {
            do {
                guard let latestHackathon = try await SupabaseDataService.shared.fetchHackathon(id: hackathon.id) else {
                    throw PublishFlowError.hackathonUnavailable
                }

                if let guardAlert = publishGuardAlert(for: hackathon) {
                    await MainActor.run {
                        self.resetPublishButton()
                        self.showAlert(title: guardAlert.title, message: guardAlert.message)
                    }
                    return
                }

                if let guardAlert = publishGuardAlert(for: latestHackathon) {
                    await MainActor.run {
                        self.resetPublishButton()
                        self.showAlert(title: guardAlert.title, message: guardAlert.message)
                    }
                    return
                }

                if let duplicateMessage = duplicateWinnerMessage() {
                    await MainActor.run {
                        self.resetPublishButton()
                        self.showAlert(title: "Duplicate Winner", message: duplicateMessage)
                    }
                    return
                }

                // Fetch submissions to get project titles for winning teams
                let allSubmissions = (try? await SupabaseDataService.shared.fetchSubmissions(forHackathon: hackathon.id)) ?? []
                let submissionByTeam = Dictionary(uniqueKeysWithValues: allSubmissions.compactMap { s -> (UUID, Submission)? in
                    s.status == .submitted || s.status == .underReview || s.status == .reviewed ? (s.teamId, s) : nil
                })

                let selectedWinnersByNormalizedName = selectedWinnerNameMap()
                try await validateNoExistingWinnerConflict(
                    hackathonId: latestHackathon.id,
                    selectedWinnersByNormalizedName: selectedWinnersByNormalizedName
                )

                // Step 1: Insert one Result per prize card
                var resultsToInsert: [Result] = []
                resultsToInsert.reserveCapacity(cardViews.count)
                for (index, card) in cardViews.enumerated() {
                    let prize = latestHackathon.prizes?[index]
                    guard let team = card.selectedTeam else { continue }
                    let projectTitle: String
                    if let sub = submissionByTeam[team.id] {
                        projectTitle = sub.title
                    } else {
                        projectTitle = ""
                    }
                    let result = Result(
                        teamName: team.name,
                        projectTitle: projectTitle,
                        awardTitle: prize?.description ?? "Prize \(index + 1)",
                        awardCategory: nil,
                        hackathonId: latestHackathon.id,
                        position: index + 1
                    )
                    resultsToInsert.append(result)
                }

                try await SupabaseDataService.shared.insertResults(resultsToInsert)

                // Step 2: Mark hackathon completed
                try await HackathonDataModel.shared.markCompletedInSupabase(latestHackathon.id)

                // Step 3: Publish announcement in this hackathon
                try await publishResultsAnnouncement(
                    for: latestHackathon,
                    awardedPrizeCount: resultsToInsert.count,
                    totalPrizeCount: cardViews.count
                )

                // Step 4: Notify participants
                try await notifyParticipants(hackathon: latestHackathon)

                await MainActor.run {
                    UINotificationFeedbackGenerator().notificationOccurred(.success)
                    dismiss(animated: true)
                }

            } catch {
                await MainActor.run {
                    self.resetPublishButton()
                    self.showAlert(title: "Publish Failed", message: self.friendlyPublishErrorMessage(from: error))
                }
            }
        }
    }

    private func notifyParticipants(hackathon: Hackathon) async throws {
        let hackathonTeams = TeamDataModel.shared.getTeams(forHackathon: hackathon.id)
        var participantIds = Set<UUID>()
        for team in hackathonTeams {
            participantIds.insert(team.leaderId)
            team.memberIds.forEach { participantIds.insert($0) }
        }
        let userLookup = Dictionary(
            uniqueKeysWithValues: UserDataModel.shared.getAllUsers().map { ($0.id, $0.username) }
        )
        for userId in participantIds {
            let username = userLookup[userId] ?? userId.uuidString
            let notification = AppNotification(
                username: username,
                title: "🏆 Results are in!",
                message: "\(hackathon.name) has published results. See how you placed!",
                type: .results,
                actionTitle: "View Results",
                relatedId: hackathon.id
            )
            try await SupabaseDataService.shared.insertNotification(notification, userId: userId)
        }
    }

    private func resetPublishButton() {
        activityIndicator.stopAnimating()
        publishButton.setTitle("Publish Results", for: .normal)
        let cfg = UIImage.SymbolConfiguration(pointSize: 14, weight: .semibold)
        publishButton.setImage(UIImage(systemName: "trophy.fill", withConfiguration: cfg), for: .normal)
        publishButton.isEnabled = true
        closeButton.isEnabled = true
    }

    private func deduplicatedTeams(_ source: [Team]) -> [Team] {
        var seenTeamIDs = Set<UUID>()
        var seenNames = Set<String>()
        var uniqueTeams: [Team] = []
        uniqueTeams.reserveCapacity(source.count)

        for team in source {
            let normalizedName = normalizedTeamName(team.name)
            let isDuplicateByID = seenTeamIDs.contains(team.id)
            let isDuplicateByName = !normalizedName.isEmpty && seenNames.contains(normalizedName)
            if isDuplicateByID || isDuplicateByName { continue }

            uniqueTeams.append(team)
            seenTeamIDs.insert(team.id)
            if !normalizedName.isEmpty {
                seenNames.insert(normalizedName)
            }
        }

        return uniqueTeams.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    private func refreshTeamOptionsAcrossCards() {
        guard !cardViews.isEmpty else { return }

        let allTeams = deduplicatedTeams(teams)

        for currentCard in cardViews {
            let selectedTeamIDsInOtherCards = Set(
                cardViews
                    .filter { $0 !== currentCard }
                    .compactMap { $0.selectedTeam?.id }
            )

            var availableTeams = allTeams.filter { !selectedTeamIDsInOtherCards.contains($0.id) }
            if let ownSelectedTeam = currentCard.selectedTeam,
               !availableTeams.contains(where: { $0.id == ownSelectedTeam.id }) {
                availableTeams.append(ownSelectedTeam)
            }

            currentCard.teams = deduplicatedTeams(availableTeams)
        }
    }

    // MARK: - Helpers

    private func showAlert(title: String, message: String) {
        let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }

    private func publishGuardAlert(for hackathon: Hackathon) -> (title: String, message: String)? {
        if hackathon.isCompleted {
            return (
                title: "Already Published",
                message: "Results for this hackathon are already published."
            )
        }

        let now = Date()
        if let registrationDeadline = hackathon.registrationDeadline, now <= registrationDeadline {
            return (
                title: "Cannot Publish Yet",
                message: "Results can only be published after registration closes at \(publishDateFormatter.string(from: registrationDeadline))."
            )
        }

        if now <= hackathon.dates.start {
            return (
                title: "Cannot Publish Yet",
                message: "Results can only be published after the hackathon starts at \(publishDateFormatter.string(from: hackathon.dates.start))."
            )
        }

        if now >= hackathon.dates.end {
            return (
                title: "Publish Window Closed",
                message: "Results can only be published before the hackathon ends at \(publishDateFormatter.string(from: hackathon.dates.end))."
            )
        }

        return nil
    }

    private func duplicateWinnerMessage() -> String? {
        var seenTeamIDs = Set<UUID>()
        var seenNormalizedNames = Set<String>()

        for card in cardViews {
            guard let team = card.selectedTeam else { continue }

            let normalizedName = normalizedTeamName(team.name)
            if seenTeamIDs.contains(team.id) || (!normalizedName.isEmpty && seenNormalizedNames.contains(normalizedName)) {
                return "\(team.name) is assigned to multiple prizes. Each team can win only one prize."
            }

            seenTeamIDs.insert(team.id)
            if !normalizedName.isEmpty {
                seenNormalizedNames.insert(normalizedName)
            }
        }

        return nil
    }

    private func normalizedTeamName(_ name: String) -> String {
        name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }

    private func selectedWinnerNameMap() -> [String: String] {
        var selectedWinnersByNormalizedName: [String: String] = [:]
        for card in cardViews {
            guard let team = card.selectedTeam else { continue }
            let normalized = normalizedTeamName(team.name)
            guard !normalized.isEmpty else { continue }
            selectedWinnersByNormalizedName[normalized] = team.name
        }
        return selectedWinnersByNormalizedName
    }

    private func validateNoExistingWinnerConflict(
        hackathonId: UUID,
        selectedWinnersByNormalizedName: [String: String]
    ) async throws {
        guard !selectedWinnersByNormalizedName.isEmpty else { return }
        let existingResults = try await SupabaseDataService.shared.fetchResults(forHackathon: hackathonId)
        for existing in existingResults {
            let normalizedExistingName = normalizedTeamName(existing.teamName)
            if let displayName = selectedWinnersByNormalizedName[normalizedExistingName] {
                throw PublishFlowError.teamAlreadyAwarded(teamName: displayName)
            }
        }
    }

    private func publishResultsAnnouncement(
        for hackathon: Hackathon,
        awardedPrizeCount: Int,
        totalPrizeCount: Int
    ) async throws {
        let authorName = resolveAnnouncementAuthorName(for: hackathon)
        let message: String
        if awardedPrizeCount == 0 {
            message = "Results for \(hackathon.name) are now published. No prizes were awarded this round."
        } else if awardedPrizeCount < totalPrizeCount {
            message = "Results for \(hackathon.name) are now published. \(awardedPrizeCount) of \(totalPrizeCount) prizes were awarded."
        } else {
            message = "Results for \(hackathon.name) are now published. Check the leaderboard to see winner placements."
        }

        let announcement = HackathonAnnouncement(
            id: UUID(),
            hackathonId: hackathon.id,
            authorName: authorName,
            title: "Results Published",
            message: message,
            createdAt: Date()
        )
        try await SupabaseDataService.shared.insertHackathonAnnouncement(announcement)
        await MainActor.run {
            HackathonAnnouncementDataModel.shared.addAnnouncement(announcement)
        }
    }

    private func resolveAnnouncementAuthorName(for hackathon: Hackathon) -> String {
        let trimmedHackathonOrganizer = hackathon.organizer?.trimmingCharacters(in: .whitespacesAndNewlines)
        if let organizer = trimmedHackathonOrganizer, !organizer.isEmpty {
            return organizer
        }

        if let orgName = OrganizationDataModel.shared.getCurrentOrganization()?.organizationName.trimmingCharacters(in: .whitespacesAndNewlines),
           !orgName.isEmpty {
            return orgName
        }

        if let currentUser = UserDataModel.shared.getCurrentUser()?.fullName.trimmingCharacters(in: .whitespacesAndNewlines),
           !currentUser.isEmpty {
            return currentUser
        }

        return "Organizer"
    }

    private func friendlyPublishErrorMessage(from error: Error) -> String {
        if let publishError = error as? PublishFlowError,
           let description = publishError.errorDescription {
            return description
        }

        let message = error.localizedDescription
        let lowered = message.lowercased()

        if lowered.contains("uq_results_hackathon_team_name_normalized") ||
            (lowered.contains("duplicate") && lowered.contains("team")) {
            return "A team has been assigned multiple prizes. Each team can win only one prize."
        }

        if lowered.contains("registration") || lowered.contains("publish window") {
            return "Results can only be published after registration closes, after the hackathon starts, and before it ends."
        }

        if lowered.contains("after the hackathon starts") || lowered.contains("before the hackathon ends") {
            return "Results can only be published after registration closes, after the hackathon starts, and before it ends."
        }

        if lowered.contains("one prize per hackathon") || lowered.contains("only one prize") {
            return "A team has been assigned multiple prizes. Each team can win only one prize."
        }

        if lowered.contains("already completed") || lowered.contains("is completed") {
            return "This hackathon is already completed, so results cannot be published again."
        }

        return message
    }
}

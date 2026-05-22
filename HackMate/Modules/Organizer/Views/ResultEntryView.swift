//
//  PrizeAssignmentCardView.swift
//  HackMate
//
//  One card per prize — shows the prize image/title and a searchable team picker.
//

import UIKit

final class PrizeAssignmentCardView: UIView {

    // MARK: - Palette
    private enum K {
        static let card        = UIColor(red: 0.118, green: 0.125, blue: 0.216, alpha: 1)
        static let accent      = UIColor(red: 0.357, green: 0.388, blue: 0.917, alpha: 1)
        static let accentDim   = UIColor(red: 0.357, green: 0.388, blue: 0.917, alpha: 0.15)
        static let accentBg    = UIColor(red: 0.357, green: 0.388, blue: 0.917, alpha: 0.1)
        static let accentBorder = UIColor(red: 0.357, green: 0.388, blue: 0.917, alpha: 0.25)
        static let border      = UIColor.white.withAlphaComponent(0.07)
        static let secondary   = UIColor(red: 0.6, green: 0.6, blue: 0.6, alpha: 1)
        static let placeholder = UIColor.white.withAlphaComponent(0.3)
        static let dropdownBg  = UIColor(red: 0.10, green: 0.107, blue: 0.18, alpha: 1)
        static let rowSep      = UIColor.white.withAlphaComponent(0.06)
    }

    private static let dropdownMaxHeight: CGFloat = 180
    private static let rowHeight: CGFloat          = 44
    private static let skipOptionTitle             = "Skip This Prize"

    // MARK: - Public

    var prize: Hackathon.Prize? { didSet { configure() } }

    var selectedTeam: Team? {
        didSet {
            if let selectedTeam {
                searchField.text = selectedTeam.name
                searchField.textColor = .white
                didChooseSkipOption = false
            } else if didChooseSkipOption {
                searchField.text = Self.skipOptionTitle
                searchField.textColor = UIColor.white.withAlphaComponent(0.55)
            } else {
                searchField.text = ""
                searchField.textColor = K.placeholder
            }
            if oldValue?.id != selectedTeam?.id {
                onSelectedTeamChanged?(selectedTeam)
            }
        }
    }

    var onSelectedTeamChanged: ((Team?) -> Void)?

    /// Full list of teams to search through — set by the parent VC.
    var teams: [Team] = [] {
        didSet {
            recomputeFilteredTeams(query: searchField.text ?? "", reloadTable: true)
        }
    }

    // MARK: - Private state

    private var filteredTeams: [Team] = []
    private var dropdownHeightConstraint: NSLayoutConstraint!
    private var didChooseSkipOption = false

    // MARK: - Subviews

    private let prizeImageView: UIImageView = {
        let iv = UIImageView()
        iv.contentMode = .scaleAspectFill
        iv.clipsToBounds = true
        iv.layer.cornerRadius = 12
        iv.backgroundColor = UIColor(red: 0.118, green: 0.125, blue: 0.216, alpha: 1)
        iv.translatesAutoresizingMaskIntoConstraints = false
        return iv
    }()

    private let prizeFallbackIcon: UIImageView = {
        let iv = UIImageView()
        let cfg = UIImage.SymbolConfiguration(pointSize: 28, weight: .medium)
        iv.image = UIImage(systemName: "trophy.fill", withConfiguration: cfg)
        iv.tintColor = UIColor(red: 0.357, green: 0.388, blue: 0.917, alpha: 0.6)
        iv.contentMode = .scaleAspectFit
        iv.translatesAutoresizingMaskIntoConstraints = false
        return iv
    }()

    private let prizeTitleLabel: UILabel = {
        let l = UILabel()
        l.font = .systemFont(ofSize: 17, weight: .bold)
        l.textColor = .white
        l.numberOfLines = 2
        l.translatesAutoresizingMaskIntoConstraints = false
        return l
    }()

    private let fieldLabel: UILabel = {
        let l = UILabel()
        let attr = NSMutableAttributedString(string: "WINNER TEAM")
        attr.addAttribute(.kern, value: 1.2, range: NSRange(location: 0, length: 11))
        attr.addAttribute(.foregroundColor, value: UIColor.white.withAlphaComponent(0.4),
                          range: NSRange(location: 0, length: 11))
        attr.addAttribute(.font, value: UIFont.systemFont(ofSize: 10, weight: .semibold),
                          range: NSRange(location: 0, length: 11))
        l.attributedText = attr
        l.translatesAutoresizingMaskIntoConstraints = false
        return l
    }()

    private lazy var searchField: UITextField = {
        let tf = UITextField()
        tf.backgroundColor = K.accentBg
        tf.layer.cornerRadius = 12
        tf.layer.borderWidth = 1
        tf.layer.borderColor = K.accentBorder.cgColor
        tf.font = .systemFont(ofSize: 15)
        tf.textColor = K.placeholder
        tf.tintColor = K.accent
        tf.returnKeyType = .done
        tf.autocorrectionType = .no
        tf.autocapitalizationType = .words
        tf.translatesAutoresizingMaskIntoConstraints = false

        // Left padding
        let leftPad = UIView(frame: CGRect(x: 0, y: 0, width: 14, height: 1))
        tf.leftView = leftPad
        tf.leftViewMode = .always

        // Right chevron accessory
        let cfg = UIImage.SymbolConfiguration(pointSize: 13, weight: .medium)
        let chevron = UIImageView(image: UIImage(systemName: "chevron.up.chevron.down", withConfiguration: cfg))
        chevron.tintColor = K.accent.withAlphaComponent(0.8)
        chevron.contentMode = .scaleAspectFit
        let rightPad = UIView(frame: CGRect(x: 0, y: 0, width: 38, height: 20))
        chevron.frame = CGRect(x: 4, y: 0, width: 20, height: 20)
        rightPad.addSubview(chevron)
        tf.rightView = rightPad
        tf.rightViewMode = .always

        // Placeholder
        tf.attributedPlaceholder = NSAttributedString(
            string: "Select Team",
            attributes: [.foregroundColor: UIColor.white.withAlphaComponent(0.3)]
        )

        tf.delegate = self
        return tf
    }()

    private lazy var dropdownTableView: UITableView = {
        let tv = UITableView(frame: .zero, style: .plain)
        tv.backgroundColor = K.dropdownBg
        tv.layer.cornerRadius = 10
        tv.layer.borderWidth = 1
        tv.layer.borderColor = K.accentBorder.cgColor
        tv.clipsToBounds = true
        tv.isScrollEnabled = true
        tv.showsVerticalScrollIndicator = false
        tv.separatorColor = K.rowSep
        tv.separatorInset = UIEdgeInsets(top: 0, left: 14, bottom: 0, right: 14)
        tv.rowHeight = Self.rowHeight
        tv.tableFooterView = UIView()
        tv.translatesAutoresizingMaskIntoConstraints = false
        tv.dataSource = self
        tv.delegate = self
        tv.register(TeamDropdownCell.self, forCellReuseIdentifier: TeamDropdownCell.reuseID)
        return tv
    }()

    // MARK: - Init

    override init(frame: CGRect) {
        super.init(frame: frame)
        setup()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setup()
    }

    // MARK: - Setup

    private func setup() {
        backgroundColor = K.card
        layer.cornerRadius = 18
        layer.borderWidth = 1
        layer.borderColor = K.border.cgColor
        translatesAutoresizingMaskIntoConstraints = false

        // Image container
        let imageContainer = UIView()
        imageContainer.backgroundColor = K.accentDim
        imageContainer.layer.cornerRadius = 12
        imageContainer.clipsToBounds = true
        imageContainer.translatesAutoresizingMaskIntoConstraints = false
        imageContainer.addSubview(prizeImageView)
        imageContainer.addSubview(prizeFallbackIcon)

        NSLayoutConstraint.activate([
            prizeImageView.topAnchor.constraint(equalTo: imageContainer.topAnchor),
            prizeImageView.leadingAnchor.constraint(equalTo: imageContainer.leadingAnchor),
            prizeImageView.trailingAnchor.constraint(equalTo: imageContainer.trailingAnchor),
            prizeImageView.bottomAnchor.constraint(equalTo: imageContainer.bottomAnchor),
            prizeFallbackIcon.centerXAnchor.constraint(equalTo: imageContainer.centerXAnchor),
            prizeFallbackIcon.centerYAnchor.constraint(equalTo: imageContainer.centerYAnchor),
            prizeFallbackIcon.widthAnchor.constraint(equalToConstant: 36),
            prizeFallbackIcon.heightAnchor.constraint(equalToConstant: 36)
        ])

        // Top row: image + title
        let topStack = UIStackView(arrangedSubviews: [imageContainer, prizeTitleLabel])
        topStack.axis = .horizontal
        topStack.spacing = 14
        topStack.alignment = .center
        topStack.translatesAutoresizingMaskIntoConstraints = false

        // Separator
        let sep = UIView()
        sep.backgroundColor = UIColor.white.withAlphaComponent(0.07)
        sep.translatesAutoresizingMaskIntoConstraints = false
        sep.heightAnchor.constraint(equalToConstant: 1).isActive = true

        // Dropdown height (starts at 0 = hidden)
        dropdownHeightConstraint = dropdownTableView.heightAnchor.constraint(equalToConstant: 0)
        dropdownHeightConstraint.isActive = true

        // Main stack
        let mainStack = UIStackView(arrangedSubviews: [topStack, sep, fieldLabel, searchField, dropdownTableView])
        mainStack.axis = .vertical
        mainStack.spacing = 14
        mainStack.setCustomSpacing(16, after: topStack)
        mainStack.setCustomSpacing(8, after: fieldLabel)
        mainStack.setCustomSpacing(4, after: searchField)
        mainStack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(mainStack)

        NSLayoutConstraint.activate([
            imageContainer.widthAnchor.constraint(equalToConstant: 72),
            imageContainer.heightAnchor.constraint(equalToConstant: 72),
            searchField.heightAnchor.constraint(equalToConstant: 48),
            mainStack.topAnchor.constraint(equalTo: topAnchor, constant: 18),
            mainStack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 18),
            mainStack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -18),
            mainStack.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -18)
        ])
    }

    // MARK: - Configuration

    private func configure() {
        guard let prize = prize else { return }
        prizeTitleLabel.text = prize.description

        if let url = URL(string: prize.image), prize.image.hasPrefix("http") {
            prizeImageView.isHidden = false
            prizeFallbackIcon.isHidden = true
            URLSession.shared.dataTask(with: url) { data, _, _ in
                guard let data = data, let image = UIImage(data: data) else { return }
                DispatchQueue.main.async { self.prizeImageView.image = image }
            }.resume()
        } else if !prize.image.isEmpty, let localImage = UIImage(named: prize.image) {
            prizeImageView.image = localImage
            prizeImageView.isHidden = false
            prizeFallbackIcon.isHidden = true
        } else {
            prizeImageView.isHidden = true
            prizeFallbackIcon.isHidden = false
        }
    }

    // MARK: - Dropdown helpers

    private func deduplicatedTeams(from source: [Team]) -> [Team] {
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

        return uniqueTeams
    }

    private func recomputeFilteredTeams(query: String, reloadTable: Bool) {
        let uniqueTeams = deduplicatedTeams(from: teams)
        let q = query.trimmingCharacters(in: .whitespaces)
        if q.isEmpty {
            filteredTeams = uniqueTeams.sorted { $0.name < $1.name }
        } else {
            filteredTeams = uniqueTeams
                .filter { $0.name.localizedCaseInsensitiveContains(q) }
                .sorted { $0.name < $1.name }
        }
        let syncUI = { [weak self] in
            guard let self else { return }
            if reloadTable {
                self.dropdownTableView.reloadData()
            }
            self.setDropdownVisible(self.searchField.isFirstResponder && self.dropdownRowCount > 0)
        }

        if Thread.isMainThread {
            syncUI()
        } else {
            DispatchQueue.main.async(execute: syncUI)
        }
    }

    private func filterTeams(query: String) {
        recomputeFilteredTeams(query: query, reloadTable: true)
    }

    private func setDropdownVisible(_ visible: Bool) {
        let targetHeight: CGFloat
        if visible {
            let natural = CGFloat(dropdownRowCount) * Self.rowHeight
            targetHeight = min(natural, Self.dropdownMaxHeight)
        } else {
            targetHeight = 0
        }
        guard dropdownHeightConstraint.constant != targetHeight else { return }
        dropdownHeightConstraint.constant = targetHeight
        UIView.animate(withDuration: 0.22, delay: 0,
                       usingSpringWithDamping: 0.9, initialSpringVelocity: 0.3) {
            self.superview?.layoutIfNeeded() ?? self.layoutIfNeeded()
        }
    }

    private func selectTeam(_ team: Team) {
        selectedTeam = team
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        searchField.resignFirstResponder()
        setDropdownVisible(false)
    }

    private func selectSkipOption() {
        didChooseSkipOption = true
        selectedTeam = nil
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        searchField.resignFirstResponder()
        setDropdownVisible(false)
    }

    private var dropdownRowCount: Int {
        filteredTeams.count + 1
    }

    // MARK: - Validation

    func validate() -> String? {
        let typed = searchField.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let normalizedTyped = normalizedTeamName(typed)
        let normalizedSkipTitle = normalizedTeamName(Self.skipOptionTitle)

        if selectedTeam == nil, let resolvedTeam = resolveTeam(matching: typed) {
            selectedTeam = resolvedTeam
        }

        if selectedTeam == nil {
            if normalizedTyped == normalizedSkipTitle {
                didChooseSkipOption = true
                searchField.text = Self.skipOptionTitle
                searchField.textColor = UIColor.white.withAlphaComponent(0.55)
                return nil
            }

            if typed.isEmpty || didChooseSkipOption {
                return nil
            }
            shake()
            return "Please select a winning team from the list, or choose \"\(Self.skipOptionTitle)\" for \"\(prize?.description ?? "a prize")\"."
        }

        return nil
    }

    private func resolveTeam(matching typedName: String) -> Team? {
        let normalizedTyped = normalizedTeamName(typedName)
        guard !normalizedTyped.isEmpty else { return nil }

        let exactMatches = teams.filter { normalizedTeamName($0.name) == normalizedTyped }
        if exactMatches.count == 1 {
            return exactMatches[0]
        }

        return nil
    }

    private func normalizedTeamName(_ value: String) -> String {
        value.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }

    func shake() {
        UIView.animate(withDuration: 0.15) {
            self.layer.borderColor = UIColor(red: 0.96, green: 0.26, blue: 0.21, alpha: 0.6).cgColor
        }
        let animation = CAKeyframeAnimation(keyPath: "transform.translation.x")
        animation.timingFunction = CAMediaTimingFunction(name: .linear)
        animation.duration = 0.35
        animation.values = [-8, 8, -5, 5, -3, 3, 0]
        layer.add(animation, forKey: "shake")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { [weak self] in
            UIView.animate(withDuration: 0.2) {
                self?.layer.borderColor = UIColor.white.withAlphaComponent(0.07).cgColor
            }
        }
    }
}

// MARK: - UITextFieldDelegate

extension PrizeAssignmentCardView: UITextFieldDelegate {

    func textFieldDidBeginEditing(_ textField: UITextField) {
        // Clear committed selection so the user can type a new query
        didChooseSkipOption = false
        selectedTeam = nil
        filterTeams(query: textField.text ?? "")
        searchField.textColor = .white
    }

    func textField(_ textField: UITextField,
                   shouldChangeCharactersIn range: NSRange,
                   replacementString string: String) -> Bool {
        let current = (textField.text ?? "") as NSString
        let updated = current.replacingCharacters(in: range, with: string)
        filterTeams(query: updated)
        return true
    }

    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        let typed = textField.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if filteredTeams.count == 1 {
            selectTeam(filteredTeams[0])
            return false
        }

        if let resolvedTeam = resolveTeam(matching: typed) {
            selectTeam(resolvedTeam)
            return false
        }

        textField.resignFirstResponder()
        setDropdownVisible(false)
        return false
    }

    func textFieldDidEndEditing(_ textField: UITextField) {
        setDropdownVisible(false)
        let typed = textField.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let normalizedTyped = normalizedTeamName(typed)
        let normalizedSkipTitle = normalizedTeamName(Self.skipOptionTitle)

        if selectedTeam == nil, let resolvedTeam = resolveTeam(matching: typed) {
            selectedTeam = resolvedTeam
        }

        if selectedTeam == nil && normalizedTyped == normalizedSkipTitle {
            didChooseSkipOption = true
            searchField.text = Self.skipOptionTitle
            searchField.textColor = UIColor.white.withAlphaComponent(0.55)
            return
        }

        searchField.textColor = selectedTeam != nil ? .white : K.placeholder
    }
}

// MARK: - UITableViewDataSource / Delegate

extension PrizeAssignmentCardView: UITableViewDataSource, UITableViewDelegate {

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        dropdownRowCount
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: TeamDropdownCell.reuseID, for: indexPath) as! TeamDropdownCell

        if indexPath.row == 0 {
            cell.configureSkipOption(title: Self.skipOptionTitle, isSelected: didChooseSkipOption && selectedTeam == nil)
            return cell
        }

        let teamIndex = indexPath.row - 1
        guard teamIndex < filteredTeams.count else { return cell }
        let team = filteredTeams[teamIndex]
        cell.configure(with: team,
                       isSelected: team.id == selectedTeam?.id)
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)

        if indexPath.row == 0 {
            selectSkipOption()
            return
        }

        let teamIndex = indexPath.row - 1
        guard teamIndex < filteredTeams.count else { return }
        selectTeam(filteredTeams[teamIndex])
    }
}

// MARK: - TeamDropdownCell

private final class TeamDropdownCell: UITableViewCell {

    static let reuseID = "TeamDropdownCell"

    private let nameLabel: UILabel = {
        let l = UILabel()
        l.font = .systemFont(ofSize: 14, weight: .medium)
        l.textColor = .white
        l.translatesAutoresizingMaskIntoConstraints = false
        return l
    }()

    private let checkmark: UIImageView = {
        let cfg = UIImage.SymbolConfiguration(pointSize: 13, weight: .semibold)
        let iv = UIImageView(image: UIImage(systemName: "checkmark", withConfiguration: cfg))
        iv.tintColor = UIColor(red: 0.357, green: 0.388, blue: 0.917, alpha: 1)
        iv.translatesAutoresizingMaskIntoConstraints = false
        iv.isHidden = true
        return iv
    }()

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        backgroundColor = .clear
        selectedBackgroundView = {
            let v = UIView()
            v.backgroundColor = UIColor.white.withAlphaComponent(0.06)
            return v
        }()
        contentView.addSubview(nameLabel)
        contentView.addSubview(checkmark)
        NSLayoutConstraint.activate([
            nameLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 14),
            nameLabel.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
            nameLabel.trailingAnchor.constraint(equalTo: checkmark.leadingAnchor, constant: -8),
            checkmark.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -14),
            checkmark.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
            checkmark.widthAnchor.constraint(equalToConstant: 16)
        ])
    }

    required init?(coder: NSCoder) { fatalError() }

    func configure(with team: Team, isSelected: Bool) {
        nameLabel.text = team.name
        checkmark.isHidden = !isSelected
        nameLabel.textColor = isSelected
            ? UIColor(red: 0.557, green: 0.588, blue: 1.0, alpha: 1.0)
            : .white
    }

    func configureSkipOption(title: String, isSelected: Bool) {
        nameLabel.text = title
        checkmark.isHidden = !isSelected
        nameLabel.textColor = isSelected
            ? UIColor(red: 0.557, green: 0.588, blue: 1.0, alpha: 1.0)
            : UIColor.white.withAlphaComponent(0.68)
    }
}

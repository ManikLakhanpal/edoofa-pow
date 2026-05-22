//
//  SubmissionDetailViewController.swift
//  HackMate
//
//  Read-only submission detail view. Shows title, description, GitHub, demo link, team, date.
//

import UIKit
import SafariServices

final class SubmissionDetailViewController: UIViewController {

    // MARK: - Properties
    var submission: Submission?
    var hackathon: Hackathon?
    /// True when the viewer owns this submission and the hackathon is still ongoing.
    var canEdit: Bool = false
    /// Called when the user taps the edit (pencil) button.
    var onEdit: (() -> Void)?

    // MARK: - UI Elements
    private let scrollView = UIScrollView()
    private let contentStack = UIStackView()
    private let titleLabel = UILabel()
    private let teamLabel = UILabel()
    private let descriptionLabel = UILabel()
    private let githubSection = LinkSectionView()
    private let demoSection = LinkSectionView()
    private let dateLabel = UILabel()

    // MARK: - Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UIColor(red: 0.06, green: 0.07, blue: 0.11, alpha: 1.0)
        setupNavBar()
        setupUI()
        populateData()
    }

    // MARK: - Setup
    private func setupNavBar() {
        title = "Submission Details"
        navigationItem.leftBarButtonItem = UIBarButtonItem(title: "Close", style: .plain, target: self, action: #selector(closeTapped))
        navigationItem.leftBarButtonItem?.tintColor = .white
        navigationController?.navigationBar.titleTextAttributes = [.foregroundColor: UIColor.white]
        if canEdit {
            let editBtn = UIBarButtonItem(
                image: UIImage(systemName: "square.and.pencil"),
                style: .plain,
                target: self,
                action: #selector(editTapped)
            )
            editBtn.tintColor = .white
            navigationItem.rightBarButtonItem = editBtn
        }
    }

    private func setupUI() {
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(scrollView)

        contentStack.axis = .vertical
        contentStack.spacing = 20
        contentStack.translatesAutoresizingMaskIntoConstraints = false
        scrollView.addSubview(contentStack)

        titleLabel.font = .boldSystemFont(ofSize: 22)
        titleLabel.textColor = .white
        titleLabel.numberOfLines = 0
        contentStack.addArrangedSubview(titleLabel)

        teamLabel.font = .systemFont(ofSize: 14)
        teamLabel.textColor = UIColor(white: 0.6, alpha: 1.0)
        contentStack.addArrangedSubview(teamLabel)

        let descTitle = makeSectionLabel("Description")
        contentStack.addArrangedSubview(descTitle)
        descriptionLabel.font = .systemFont(ofSize: 15)
        descriptionLabel.textColor = UIColor(white: 0.85, alpha: 1.0)
        descriptionLabel.numberOfLines = 0
        contentStack.addArrangedSubview(descriptionLabel)

        contentStack.addArrangedSubview(githubSection)
        contentStack.addArrangedSubview(demoSection)

        dateLabel.font = .systemFont(ofSize: 13)
        dateLabel.textColor = UIColor(white: 0.5, alpha: 1.0)
        contentStack.addArrangedSubview(dateLabel)

        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: view.bottomAnchor),

            contentStack.topAnchor.constraint(equalTo: scrollView.contentLayoutGuide.topAnchor, constant: 24),
            contentStack.leadingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.leadingAnchor, constant: 20),
            contentStack.trailingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.trailingAnchor, constant: -20),
            contentStack.bottomAnchor.constraint(equalTo: scrollView.contentLayoutGuide.bottomAnchor, constant: -24),
            contentStack.widthAnchor.constraint(equalTo: scrollView.frameLayoutGuide.widthAnchor, constant: -40)
        ])
    }

    private func makeSectionLabel(_ text: String) -> UILabel {
        let lbl = UILabel()
        lbl.text = text
        lbl.font = .systemFont(ofSize: 14, weight: .semibold)
        lbl.textColor = UIColor(white: 0.7, alpha: 1.0)
        return lbl
    }

    private func populateData() {
        guard let s = submission else { return }

        titleLabel.text = s.title
        let teamName = TeamDataModel.shared.getTeam(by: s.teamId)?.name ?? "Unknown Team"
        teamLabel.text = "Team: \(teamName)"

        descriptionLabel.text = s.description.isEmpty ? "No description provided." : s.description

        if let url = s.githubRepoLink, !url.isEmpty {
            githubSection.configure(title: "GitHub Repository", urlString: url)
            githubSection.isHidden = false
        } else {
            githubSection.isHidden = true
        }

        if let url = s.demoLink, !url.isEmpty {
            demoSection.configure(title: "Demo Link", urlString: url)
            demoSection.isHidden = false
        } else {
            demoSection.isHidden = true
        }

        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        dateLabel.text = "Submitted: \(formatter.string(from: s.submittedAt))"
    }

    @objc private func closeTapped() {
        dismiss(animated: true)
    }

    @objc private func editTapped() {
        // Capture onEdit strongly before dismiss — self is deallocated
        // during the animation, making weak self?.onEdit a no-op.
        let editCallback = onEdit
        dismiss(animated: true) {
            editCallback?()
        }
    }
}

// MARK: - LinkSectionView
private final class LinkSectionView: UIView {
    private let titleLabel = UILabel()
    private let linkButton = UIButton(type: .system)
    private var urlString: String?

    override init(frame: CGRect) {
        super.init(frame: frame)
        setup()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setup()
    }

    private func setup() {
        titleLabel.font = .systemFont(ofSize: 14, weight: .semibold)
        titleLabel.textColor = UIColor(white: 0.7, alpha: 1.0)
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        addSubview(titleLabel)

        linkButton.translatesAutoresizingMaskIntoConstraints = false
        linkButton.setTitleColor(UIColor(red: 0.33, green: 0.38, blue: 0.96, alpha: 1.0), for: .normal)
        linkButton.titleLabel?.font = .systemFont(ofSize: 15)
        linkButton.contentHorizontalAlignment = .left
        linkButton.addTarget(self, action: #selector(linkTapped), for: .touchUpInside)
        addSubview(linkButton)

        NSLayoutConstraint.activate([
            titleLabel.topAnchor.constraint(equalTo: topAnchor),
            titleLabel.leadingAnchor.constraint(equalTo: leadingAnchor),
            titleLabel.trailingAnchor.constraint(equalTo: trailingAnchor),

            linkButton.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 4),
            linkButton.leadingAnchor.constraint(equalTo: leadingAnchor),
            linkButton.trailingAnchor.constraint(equalTo: trailingAnchor),
            linkButton.bottomAnchor.constraint(equalTo: bottomAnchor)
        ])
    }

    func configure(title: String, urlString: String) {
        self.urlString = urlString
        titleLabel.text = title
        let display = urlString.count > 50 ? String(urlString.prefix(47)) + "..." : urlString
        linkButton.setTitle(display, for: .normal)
    }

    @objc private func linkTapped() {
        guard let urlString = urlString,
              var components = URLComponents(string: urlString) else { return }
        if components.scheme == nil {
            components.scheme = "https"
        }
        guard let url = components.url else { return }
        let safari = SFSafariViewController(url: url)
        safari.preferredControlTintColor = UIColor(red: 0.33, green: 0.38, blue: 0.96, alpha: 1.0)
        viewController?.present(safari, animated: true)
    }

    private var viewController: UIViewController? {
        var responder: UIResponder? = self
        while let r = responder {
            if let vc = r as? UIViewController { return vc }
            responder = r.next
        }
        return nil
    }
}

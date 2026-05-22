//
//  CreateSubmissionViewController.swift
//  HackMate
//
//  Created for HackMate project.
//

import UIKit

final class CreateSubmissionViewController: UIViewController {

    // MARK: - Properties
    var hackathonId: UUID?
    var teamId: UUID?
    var existingSubmission: Submission?
    var onSaved: (() -> Void)?

    // MARK: - UI Elements
    private let scrollView = UIScrollView()
    private let contentStack = UIStackView()
    private let titleLabel = UILabel()
    private let titleTextField = UITextField()
    private let descriptionLabel = UILabel()
    private let descriptionTextView = UITextView()
    private let githubLabel = UILabel()
    private let githubTextField = UITextField()
    private let demoLabel = UILabel()
    private let demoTextField = UITextField()
    private let submitButton = UIButton(type: .system)
    private let activityIndicator = UIActivityIndicatorView(style: .medium)

    // MARK: - Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UIColor(red: 0.06, green: 0.07, blue: 0.11, alpha: 1.0)
        setupNavBar()
        setupUI()
        populateIfEditing()
    }

    // MARK: - Setup
    private func setupNavBar() {
        title = existingSubmission != nil ? "Edit Submission" : "Add Submission"
        navigationItem.leftBarButtonItem = UIBarButtonItem(title: "Cancel", style: .plain, target: self, action: #selector(cancelTapped))
        navigationItem.leftBarButtonItem?.tintColor = .white
        navigationController?.navigationBar.titleTextAttributes = [.foregroundColor: UIColor.white]
    }

    private func setupUI() {
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        scrollView.keyboardDismissMode = .onDrag
        view.addSubview(scrollView)

        contentStack.axis = .vertical
        contentStack.spacing = 20
        contentStack.translatesAutoresizingMaskIntoConstraints = false
        scrollView.addSubview(contentStack)

        let fieldStyle: (UILabel) -> Void = { lbl in
            lbl.font = .systemFont(ofSize: 14, weight: .semibold)
            lbl.textColor = UIColor(white: 0.85, alpha: 1.0)
        }

        titleLabel.text = "Project Title"
        fieldStyle(titleLabel)
        contentStack.addArrangedSubview(titleLabel)

        titleTextField.placeholder = "e.g. AI-Powered Task Manager"
        styleTextField(titleTextField)
        contentStack.addArrangedSubview(titleTextField)

        descriptionLabel.text = "Description"
        fieldStyle(descriptionLabel)
        contentStack.addArrangedSubview(descriptionLabel)

        descriptionTextView.font = .systemFont(ofSize: 16)
        descriptionTextView.textColor = .white
        descriptionTextView.backgroundColor = UIColor(red: 0.11, green: 0.12, blue: 0.18, alpha: 1.0)
        descriptionTextView.layer.cornerRadius = 12
        descriptionTextView.textContainerInset = UIEdgeInsets(top: 12, left: 12, bottom: 12, right: 12)
        descriptionTextView.translatesAutoresizingMaskIntoConstraints = false
        descriptionTextView.heightAnchor.constraint(greaterThanOrEqualToConstant: 100).isActive = true
        descriptionTextView.heightAnchor.constraint(lessThanOrEqualToConstant: 200).isActive = true
        contentStack.addArrangedSubview(descriptionTextView)

        githubLabel.text = "GitHub Repo (optional)"
        fieldStyle(githubLabel)
        contentStack.addArrangedSubview(githubLabel)

        githubTextField.placeholder = "https://github.com/username/repo"
        githubTextField.keyboardType = .URL
        githubTextField.autocapitalizationType = .none
        styleTextField(githubTextField)
        contentStack.addArrangedSubview(githubTextField)

        demoLabel.text = "Demo Link (optional)"
        fieldStyle(demoLabel)
        contentStack.addArrangedSubview(demoLabel)

        demoTextField.placeholder = "https://demo.example.com"
        demoTextField.keyboardType = .URL
        demoTextField.autocapitalizationType = .none
        styleTextField(demoTextField)
        contentStack.addArrangedSubview(demoTextField)

        let buttonStack = UIStackView()
        buttonStack.axis = .vertical
        buttonStack.spacing = 12
        contentStack.addArrangedSubview(buttonStack)

        submitButton.setTitle("Submit", for: .normal)
        submitButton.setTitleColor(.white, for: .normal)
        submitButton.titleLabel?.font = .systemFont(ofSize: 16, weight: .semibold)
        submitButton.backgroundColor = UIColor(red: 0.33, green: 0.38, blue: 0.96, alpha: 1.0)
        submitButton.layer.cornerRadius = 12
        submitButton.addTarget(self, action: #selector(submitTapped), for: .touchUpInside)
        submitButton.translatesAutoresizingMaskIntoConstraints = false
        submitButton.heightAnchor.constraint(equalToConstant: 50).isActive = true
        buttonStack.addArrangedSubview(submitButton)

        activityIndicator.color = .white
        activityIndicator.hidesWhenStopped = true
        activityIndicator.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(activityIndicator)

        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: view.bottomAnchor),

            contentStack.topAnchor.constraint(equalTo: scrollView.contentLayoutGuide.topAnchor, constant: 24),
            contentStack.leadingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.leadingAnchor, constant: 20),
            contentStack.trailingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.trailingAnchor, constant: -20),
            contentStack.bottomAnchor.constraint(equalTo: scrollView.contentLayoutGuide.bottomAnchor, constant: -24),
            contentStack.widthAnchor.constraint(equalTo: scrollView.frameLayoutGuide.widthAnchor, constant: -40),

            activityIndicator.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            activityIndicator.centerYAnchor.constraint(equalTo: view.centerYAnchor)
        ])
    }

    private func styleTextField(_ tf: UITextField) {
        tf.backgroundColor = UIColor(red: 0.11, green: 0.12, blue: 0.18, alpha: 1.0)
        tf.textColor = .white
        tf.leftView = UIView(frame: CGRect(x: 0, y: 0, width: 16, height: 50))
        tf.leftViewMode = .always
        tf.rightView = UIView(frame: CGRect(x: 0, y: 0, width: 16, height: 50))
        tf.rightViewMode = .always
        tf.layer.cornerRadius = 12
        tf.attributedPlaceholder = NSAttributedString(
            string: tf.placeholder ?? "",
            attributes: [.foregroundColor: UIColor(white: 0.5, alpha: 1.0)]
        )
        tf.translatesAutoresizingMaskIntoConstraints = false
        tf.heightAnchor.constraint(equalToConstant: 50).isActive = true
    }

    private func populateIfEditing() {
        guard let s = existingSubmission else { return }
        titleTextField.text = s.title
        descriptionTextView.text = s.description
        githubTextField.text = s.githubRepoLink
        demoTextField.text = s.demoLink
    }

    // MARK: - Actions
    @objc private func cancelTapped() {
        dismiss(animated: true)
    }

    @objc private func submitTapped() {
        saveSubmission(status: .submitted)
    }

    private func isHackathonCompleted() -> Bool {
        guard let hackathonId = hackathonId else { return false }
        return HackathonDataModel.shared.getHackathon(by: hackathonId)?.isCompleted == true
    }

    private func verifyLatestHackathonIsEditable(hackathonId: UUID) async -> Bool {
        do {
            let hackathon = try await SupabaseDataService.shared.fetchHackathon(id: hackathonId)
            return !(hackathon?.isCompleted ?? false)
        } catch {
            return !(HackathonDataModel.shared.getHackathon(by: hackathonId)?.isCompleted ?? false)
        }
    }

    private func showHackathonCompletedAlert() {
        showAlert(
            title: "Hackathon Completed",
            message: "This hackathon is completed. You can no longer add or edit submissions."
        )
    }

    private func saveSubmission(status: Submission.SubmissionStatus) {
        guard let title = titleTextField.text?.trimmingCharacters(in: .whitespacesAndNewlines), !title.isEmpty else {
            showAlert(title: "Missing Title", message: "Please enter a project title.")
            return
        }
        let description = descriptionTextView.text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !description.isEmpty else {
            showAlert(title: "Missing Description", message: "Please enter a project description.")
            return
        }
        guard let hackathonId = hackathonId, let teamId = teamId else {
            showAlert(title: "Error", message: "Hackathon or team not found.")
            return
        }

        if isHackathonCompleted() {
            showHackathonCompletedAlert()
            return
        }

        let github = githubTextField.text?.trimmingCharacters(in: .whitespacesAndNewlines).nilIfEmpty
        let demo = demoTextField.text?.trimmingCharacters(in: .whitespacesAndNewlines).nilIfEmpty

        setLoading(true)

        Task {
            let isEditable = await verifyLatestHackathonIsEditable(hackathonId: hackathonId)
            if !isEditable {
                await MainActor.run {
                    setLoading(false)
                    showHackathonCompletedAlert()
                }
                return
            }

            await performSave(
                hackathonId: hackathonId,
                teamId: teamId,
                title: title,
                description: description,
                githubRepoLink: github,
                demoLink: demo,
                status: status
            )
            await MainActor.run {
                setLoading(false)
                UINotificationFeedbackGenerator().notificationOccurred(.success)
                onSaved?()
                dismiss(animated: true)
            }
        }
    }

    private func performSave(
        hackathonId: UUID,
        teamId: UUID,
        title: String,
        description: String,
        githubRepoLink: String?,
        demoLink: String?,
        status: Submission.SubmissionStatus
    ) async {
        if var existing = existingSubmission {
            existing.title = title
            existing.description = description
            existing.githubRepoLink = githubRepoLink
            existing.demoLink = demoLink
            existing.status = status
            existing.updatedAt = Date()
            // Local save is source of truth — always succeeds.
            SubmissionDataModel.shared.updateSubmission(existing)
            // Remote sync is best-effort; a failure must not block the UI.
            try? await SupabaseDataService.shared.updateSubmission(existing)
        } else {
            let submission = Submission(
                hackathonId: hackathonId,
                teamId: teamId,
                title: title,
                description: description,
                githubRepoLink: githubRepoLink,
                demoLink: demoLink,
                status: status
            )
            SubmissionDataModel.shared.addSubmission(submission)
            try? await SupabaseDataService.shared.insertSubmission(submission)
        }
    }

    private func setLoading(_ loading: Bool) {
        submitButton.isEnabled = !loading
        navigationItem.leftBarButtonItem?.isEnabled = !loading
        if loading {
            activityIndicator.startAnimating()
        } else {
            activityIndicator.stopAnimating()
        }
    }

    private func showAlert(title: String, message: String) {
        let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }
}


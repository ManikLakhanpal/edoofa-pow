//
//  CreateAnnouncementViewController.swift
//  HackMate
//
//  Fully programmatic redesign of the Create Announcement sheet.
//

import UIKit

final class CreateAnnouncementViewController: UIViewController {

    // MARK: - IBOutlets (kept for storyboard compatibility, unused)
    @IBOutlet weak var authorNameTextField: UITextField?
    @IBOutlet weak var messageTextView: UITextView?
    @IBOutlet weak var createButton: UIButton?
    @IBOutlet weak var cancelButton: UIButton?

    // MARK: - Properties
    var hackathonId: UUID?
    var organizerName: String?
    var hackathonEndDate: Date?

    private let maxCharacterCount = 500

    private let announcementDateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "MMM d, yyyy"
        return f
    }()

    // MARK: - UI Components

    private let dragHandle: UIView = {
        let v = UIView()
        v.backgroundColor = UIColor.white.withAlphaComponent(0.2)
        v.layer.cornerRadius = 2.5
        v.translatesAutoresizingMaskIntoConstraints = false
        return v
    }()

    private let headerIconView: UIView = {
        let container = UIView()
        container.backgroundColor = UIColor(red: 0.357, green: 0.388, blue: 0.918, alpha: 0.18)
        container.layer.cornerRadius = 22
        container.translatesAutoresizingMaskIntoConstraints = false

        let icon = UIImageView(image: UIImage(systemName: "megaphone.fill"))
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
        l.text = "Make Announcement"
        l.font = .systemFont(ofSize: 20, weight: .bold)
        l.textColor = .white
        l.translatesAutoresizingMaskIntoConstraints = false
        return l
    }()

    private let subtitleLabel: UILabel = {
        let l = UILabel()
        l.text = "Notify all participants instantly"
        l.font = .systemFont(ofSize: 13, weight: .regular)
        l.textColor = UIColor.white.withAlphaComponent(0.45)
        l.translatesAutoresizingMaskIntoConstraints = false
        return l
    }()

    private let closeButton: UIButton = {
        let b = UIButton(type: .system)
        let config = UIImage.SymbolConfiguration(pointSize: 14, weight: .medium)
        b.setImage(UIImage(systemName: "xmark", withConfiguration: config), for: .normal)
        b.tintColor = UIColor.white.withAlphaComponent(0.5)
        b.backgroundColor = UIColor.white.withAlphaComponent(0.08)
        b.layer.cornerRadius = 15
        b.translatesAutoresizingMaskIntoConstraints = false
        return b
    }()

    // ── Title card ────────────────────────────────────────────
    private let titleCard: UIView = {
        let v = UIView()
        v.backgroundColor = UIColor(red: 0.118, green: 0.125, blue: 0.216, alpha: 1.0)
        v.layer.cornerRadius = 16
        v.layer.borderWidth = 1
        v.layer.borderColor = UIColor.white.withAlphaComponent(0.07).cgColor
        v.translatesAutoresizingMaskIntoConstraints = false
        return v
    }()

    private let titleFieldLabel: UILabel = {
        let l = UILabel()
        l.text = "TITLE"
        l.font = .systemFont(ofSize: 10, weight: .semibold)
        l.textColor = UIColor.white.withAlphaComponent(0.4)
        l.translatesAutoresizingMaskIntoConstraints = false
        return l
    }()

    private let titleInputField: UITextField = {
        let tf = UITextField()
        tf.backgroundColor = .clear
        tf.textColor = .white
        tf.font = .systemFont(ofSize: 15, weight: .regular)
        tf.attributedPlaceholder = NSAttributedString(
            string: "Enter announcement title...",
            attributes: [.foregroundColor: UIColor.white.withAlphaComponent(0.25)]
        )
        tf.translatesAutoresizingMaskIntoConstraints = false
        return tf
    }()

    // ── Author card ──────────────────────────────────────────
    // ── Message card ─────────────────────────────────────────
    private let messageCard: UIView = {
        let v = UIView()
        v.backgroundColor = UIColor(red: 0.118, green: 0.125, blue: 0.216, alpha: 1.0)
        v.layer.cornerRadius = 16
        v.layer.borderWidth = 1
        v.layer.borderColor = UIColor.white.withAlphaComponent(0.07).cgColor
        v.translatesAutoresizingMaskIntoConstraints = false
        return v
    }()

    private let messageFieldLabel: UILabel = {
        let l = UILabel()
        l.text = "MESSAGE"
        l.font = .systemFont(ofSize: 10, weight: .semibold)
        l.textColor = UIColor.white.withAlphaComponent(0.4)
        l.translatesAutoresizingMaskIntoConstraints = false
        return l
    }()

    private let messagePlaceholderLabel: UILabel = {
        let l = UILabel()
        l.text = "Write your announcement here..."
        l.font = .systemFont(ofSize: 15, weight: .regular)
        l.textColor = UIColor.white.withAlphaComponent(0.25)
        l.numberOfLines = 0
        l.translatesAutoresizingMaskIntoConstraints = false
        return l
    }()

    private let messageInputView: UITextView = {
        let tv = UITextView()
        tv.backgroundColor = .clear
        tv.textColor = .white
        tv.font = .systemFont(ofSize: 15, weight: .regular)
        tv.textContainerInset = .zero
        tv.textContainer.lineFragmentPadding = 0
        tv.translatesAutoresizingMaskIntoConstraints = false
        return tv
    }()

    private let characterCountLabel: UILabel = {
        let l = UILabel()
        l.text = "0 / 500"
        l.font = .systemFont(ofSize: 11, weight: .medium)
        l.textColor = UIColor.white.withAlphaComponent(0.3)
        l.translatesAutoresizingMaskIntoConstraints = false
        return l
    }()

    // ── Divider ───────────────────────────────────────────────
    private let divider: UIView = {
        let v = UIView()
        v.backgroundColor = UIColor.white.withAlphaComponent(0.06)
        v.translatesAutoresizingMaskIntoConstraints = false
        return v
    }()

    // ── Buttons ───────────────────────────────────────────────
    private let postButton: UIButton = {
        let b = UIButton(type: .system)
        b.setTitle("Post Announcement", for: .normal)
        b.setTitleColor(.white, for: .normal)
        b.titleLabel?.font = .systemFont(ofSize: 16, weight: .semibold)
        b.backgroundColor = UIColor(red: 0.357, green: 0.388, blue: 0.918, alpha: 1.0)
        b.layer.cornerRadius = 16
        b.translatesAutoresizingMaskIntoConstraints = false


        // Leading icon
        let config = UIImage.SymbolConfiguration(pointSize: 14, weight: .semibold)
        b.setImage(UIImage(systemName: "paperplane.fill", withConfiguration: config), for: .normal)
        b.tintColor = .white
        b.semanticContentAttribute = .forceRightToLeft
        b.imageEdgeInsets = UIEdgeInsets(top: 0, left: 10, bottom: 0, right: -10)
        return b
    }()

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        view.subviews.forEach { $0.removeFromSuperview() }
        setupBackground()
        setupViews()
        setupConstraints()
        setupInteractions()
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        animateIn()
    }

    // MARK: - Setup

    private func setupBackground() {
        view.backgroundColor = UIColor(red: 0.075, green: 0.082, blue: 0.145, alpha: 1.0)

        // Top gradient stripe
        let gradient = CAGradientLayer()
        gradient.colors = [
            UIColor(red: 0.357, green: 0.388, blue: 0.918, alpha: 0.12).cgColor,
            UIColor.clear.cgColor
        ]
        gradient.startPoint = CGPoint(x: 0.5, y: 0)
        gradient.endPoint = CGPoint(x: 0.5, y: 1)
        gradient.frame = CGRect(x: 0, y: 0, width: UIScreen.main.bounds.width, height: 180)
        view.layer.insertSublayer(gradient, at: 0)
    }

    private func setupViews() {
        let allViews: [UIView] = [
            dragHandle, headerIconView, titleLabel, subtitleLabel, closeButton,
            titleCard, messageCard, postButton
        ]
        allViews.forEach { view.addSubview($0) }

        // Title card internals
        [titleFieldLabel, titleInputField].forEach { titleCard.addSubview($0) }

        // Message card internals
        [messageFieldLabel, messageInputView, messagePlaceholderLabel, divider, characterCountLabel]
            .forEach { messageCard.addSubview($0) }

        messageInputView.delegate = self

        // Apply letter spacing now that text is set
        applyLetterSpacing(to: titleFieldLabel, spacing: 1.2)
        applyLetterSpacing(to: messageFieldLabel, spacing: 1.2)
    }

    private func applyLetterSpacing(to label: UILabel, spacing: CGFloat) {
        guard let text = label.text else { return }
        let attrs = NSMutableAttributedString(string: text)
        attrs.addAttribute(.kern, value: spacing, range: NSRange(location: 0, length: text.count))
        attrs.addAttribute(.foregroundColor, value: UIColor.white.withAlphaComponent(0.4), range: NSRange(location: 0, length: text.count))
        attrs.addAttribute(.font, value: UIFont.systemFont(ofSize: 10, weight: .semibold), range: NSRange(location: 0, length: text.count))
        label.attributedText = attrs
    }

    private func setupConstraints() {
        NSLayoutConstraint.activate([

            // Drag handle
            dragHandle.topAnchor.constraint(equalTo: view.topAnchor, constant: 12),
            dragHandle.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            dragHandle.widthAnchor.constraint(equalToConstant: 36),
            dragHandle.heightAnchor.constraint(equalToConstant: 5),

            // Header icon
            headerIconView.topAnchor.constraint(equalTo: dragHandle.bottomAnchor, constant: 24),
            headerIconView.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            headerIconView.widthAnchor.constraint(equalToConstant: 44),
            headerIconView.heightAnchor.constraint(equalToConstant: 44),

            // Title
            titleLabel.topAnchor.constraint(equalTo: headerIconView.topAnchor, constant: 1),
            titleLabel.leadingAnchor.constraint(equalTo: headerIconView.trailingAnchor, constant: 12),
            titleLabel.trailingAnchor.constraint(equalTo: closeButton.leadingAnchor, constant: -8),

            // Subtitle
            subtitleLabel.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 2),
            subtitleLabel.leadingAnchor.constraint(equalTo: titleLabel.leadingAnchor),
            subtitleLabel.trailingAnchor.constraint(equalTo: titleLabel.trailingAnchor),

            // Close button
            closeButton.centerYAnchor.constraint(equalTo: headerIconView.centerYAnchor),
            closeButton.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20),
            closeButton.widthAnchor.constraint(equalToConstant: 30),
            closeButton.heightAnchor.constraint(equalToConstant: 30),

            // ── Title card ──
            titleCard.topAnchor.constraint(equalTo: headerIconView.bottomAnchor, constant: 28),
            titleCard.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            titleCard.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20),
            titleCard.heightAnchor.constraint(equalToConstant: 70),

            titleFieldLabel.topAnchor.constraint(equalTo: titleCard.topAnchor, constant: 14),
            titleFieldLabel.leadingAnchor.constraint(equalTo: titleCard.leadingAnchor, constant: 16),
            titleFieldLabel.trailingAnchor.constraint(equalTo: titleCard.trailingAnchor, constant: -16),

            titleInputField.topAnchor.constraint(equalTo: titleFieldLabel.bottomAnchor, constant: 8),
            titleInputField.leadingAnchor.constraint(equalTo: titleCard.leadingAnchor, constant: 16),
            titleInputField.trailingAnchor.constraint(equalTo: titleCard.trailingAnchor, constant: -16),
            titleInputField.bottomAnchor.constraint(equalTo: titleCard.bottomAnchor, constant: -12),

            // ── Message card ──
            messageCard.topAnchor.constraint(equalTo: titleCard.bottomAnchor, constant: 16),
            messageCard.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            messageCard.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20),
            messageCard.heightAnchor.constraint(equalToConstant: 200),

            messageFieldLabel.topAnchor.constraint(equalTo: messageCard.topAnchor, constant: 14),
            messageFieldLabel.leadingAnchor.constraint(equalTo: messageCard.leadingAnchor, constant: 16),
            messageFieldLabel.trailingAnchor.constraint(equalTo: messageCard.trailingAnchor, constant: -16),

            messageInputView.topAnchor.constraint(equalTo: messageFieldLabel.bottomAnchor, constant: 8),
            messageInputView.leadingAnchor.constraint(equalTo: messageCard.leadingAnchor, constant: 16),
            messageInputView.trailingAnchor.constraint(equalTo: messageCard.trailingAnchor, constant: -16),
            messageInputView.bottomAnchor.constraint(equalTo: divider.topAnchor, constant: -10),

            messagePlaceholderLabel.topAnchor.constraint(equalTo: messageInputView.topAnchor),
            messagePlaceholderLabel.leadingAnchor.constraint(equalTo: messageInputView.leadingAnchor),
            messagePlaceholderLabel.trailingAnchor.constraint(equalTo: messageInputView.trailingAnchor),

            divider.bottomAnchor.constraint(equalTo: messageCard.bottomAnchor, constant: -38),
            divider.leadingAnchor.constraint(equalTo: messageCard.leadingAnchor, constant: 16),
            divider.trailingAnchor.constraint(equalTo: messageCard.trailingAnchor, constant: -16),
            divider.heightAnchor.constraint(equalToConstant: 1),

            characterCountLabel.bottomAnchor.constraint(equalTo: messageCard.bottomAnchor, constant: -12),
            characterCountLabel.trailingAnchor.constraint(equalTo: messageCard.trailingAnchor, constant: -16),

            // ── Post button ──
            postButton.topAnchor.constraint(equalTo: messageCard.bottomAnchor, constant: 20),
            postButton.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            postButton.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20),
            postButton.heightAnchor.constraint(equalToConstant: 56)
        ])
    }


    private func setupInteractions() {
        postButton.addTarget(self, action: #selector(createButtonTapped(_:)), for: .touchUpInside)
        postButton.addTarget(self, action: #selector(buttonTouchDown(_:)), for: .touchDown)
        postButton.addTarget(self, action: #selector(buttonTouchUp(_:)), for: [.touchUpInside, .touchUpOutside, .touchCancel])

        closeButton.addTarget(self, action: #selector(cancelButtonTapped(_:)), for: .touchUpInside)

        let tap = UITapGestureRecognizer(target: self, action: #selector(dismissKeyboard))
        view.addGestureRecognizer(tap)
    }

    private func animateIn() {
        let cards: [UIView] = [titleCard, messageCard, postButton]
        cards.enumerated().forEach { i, card in
            card.alpha = 0
            card.transform = CGAffineTransform(translationX: 0, y: 20)
            UIView.animate(
                withDuration: 0.45,
                delay: 0.05 + Double(i) * 0.07,
                usingSpringWithDamping: 0.85,
                initialSpringVelocity: 0.5,
                options: .curveEaseOut
            ) {
                card.alpha = 1
                card.transform = .identity
            }
        }
    }

    // MARK: - Actions

    @IBAction func createButtonTapped(_ sender: UIButton) {
        guard let hackathonId = hackathonId else {
            showAlert(title: "Error", message: "No hackathon selected.")
            return
        }

        if let endDate = hackathonEndDate, Date() >= endDate {
            showAlert(title: "Hackathon Ended", message: announcementCutoffMessage(endDate: endDate))
            return
        }

        let resolvedAuthorName = organizerName
            ?? UserDataModel.shared.getCurrentUser()?.fullName
            ?? "Organizer"
        let message = (messageInputView.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)

        guard !message.isEmpty else {
            shakeCard(messageCard)
            showAlert(title: "Message Required", message: "Please enter your announcement message.")
            return
        }

        let title = (titleInputField.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let announcement = HackathonAnnouncement(
            id: UUID(),
            hackathonId: hackathonId,
            authorName: resolvedAuthorName,
            title: title,
            message: message,
            createdAt: Date()
        )

        setPostingState(isPosting: true)
        Task { [weak self] in
            guard let self = self else { return }
            do {
                if let latestHackathon = try await SupabaseDataService.shared.fetchHackathon(id: hackathonId) {
                    let latestEndDate = latestHackathon.dates.end
                    self.hackathonEndDate = latestEndDate
                    if Date() >= latestEndDate {
                        await MainActor.run {
                            self.setPostingState(isPosting: false)
                            self.showAlert(title: "Hackathon Ended", message: self.announcementCutoffMessage(endDate: latestEndDate))
                        }
                        return
                    }
                }

                try await SupabaseDataService.shared.insertHackathonAnnouncement(announcement)
                await MainActor.run {
                    HackathonAnnouncementDataModel.shared.addAnnouncement(announcement)
                    UINotificationFeedbackGenerator().notificationOccurred(.success)
                    self.dismiss(animated: true)
                }
            } catch {
                await MainActor.run {
                    self.setPostingState(isPosting: false)
                    let details = error.localizedDescription
                    self.showAlert(
                        title: "Unable to Post",
                        message: "Announcement could not be saved to server.\n\nDetails: \(details)"
                    )
                }
                print("⚠️ Failed to sync announcement to Supabase: \(error)")
            }
        }
    }

    @IBAction func cancelButtonTapped(_ sender: UIButton) {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        dismiss(animated: true)
    }

    @objc private func buttonTouchDown(_ sender: UIButton) {
        UIView.animate(withDuration: 0.12, delay: 0, options: .curveEaseIn) {
            sender.transform = CGAffineTransform(scaleX: 0.97, y: 0.97)
            sender.alpha = 0.9
        }
    }

    @objc private func buttonTouchUp(_ sender: UIButton) {
        UIView.animate(withDuration: 0.2, delay: 0, usingSpringWithDamping: 0.7, initialSpringVelocity: 0.5) {
            sender.transform = .identity
            sender.alpha = 1.0
        }
    }

    @objc private func dismissKeyboard() {
        view.endEditing(true)
    }

    // MARK: - Helpers

    private func shakeCard(_ card: UIView) {
        let animation = CAKeyframeAnimation(keyPath: "transform.translation.x")
        animation.timingFunction = CAMediaTimingFunction(name: .linear)
        animation.duration = 0.4
        animation.values = [-8, 8, -6, 6, -4, 4, 0]
        card.layer.add(animation, forKey: "shake")
        card.layer.borderColor = UIColor.systemRed.withAlphaComponent(0.6).cgColor
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { [weak self] in
            UIView.animate(withDuration: 0.3) {
                card.layer.borderColor = UIColor.white.withAlphaComponent(0.07).cgColor
            }
        }
    }

    private func showAlert(title: String, message: String) {
        let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }

    private func announcementCutoffMessage(endDate: Date) -> String {
        let endDateText = announcementDateFormatter.string(from: endDate)
        return "Announcements cannot be posted after \(endDateText), when this hackathon ends."
    }

    private func updateCharacterCount(_ count: Int) {
        characterCountLabel.text = "\(count) / \(maxCharacterCount)"
        let ratio = CGFloat(count) / CGFloat(maxCharacterCount)
        if ratio > 0.9 {
            characterCountLabel.textColor = UIColor.systemOrange.withAlphaComponent(0.9)
        } else if ratio > 0.75 {
            characterCountLabel.textColor = UIColor.white.withAlphaComponent(0.5)
        } else {
            characterCountLabel.textColor = UIColor.white.withAlphaComponent(0.3)
        }
    }

    private func setPostingState(isPosting: Bool) {
        postButton.isEnabled = !isPosting
        postButton.alpha = isPosting ? 0.7 : 1.0
        closeButton.isEnabled = !isPosting
    }
}

// MARK: - UITextViewDelegate

extension CreateAnnouncementViewController: UITextViewDelegate {
    func textViewDidChange(_ textView: UITextView) {
        messagePlaceholderLabel.isHidden = !textView.text.isEmpty
        updateCharacterCount(textView.text.count)

        // Highlight message card border while typing
        UIView.animate(withDuration: 0.2) {
            self.messageCard.layer.borderColor = textView.text.isEmpty
                ? UIColor.white.withAlphaComponent(0.07).cgColor
                : UIColor(red: 0.357, green: 0.388, blue: 0.918, alpha: 0.35).cgColor
        }
    }

    func textView(_ textView: UITextView, shouldChangeTextIn range: NSRange, replacementText text: String) -> Bool {
        let current = textView.text ?? ""
        guard let textRange = Range(range, in: current) else { return true }
        let updated = current.replacingCharacters(in: textRange, with: text)
        return updated.count <= maxCharacterCount
    }

    func textViewDidBeginEditing(_ textView: UITextView) {
        UIView.animate(withDuration: 0.2) {
            self.messageCard.layer.borderColor = UIColor(red: 0.357, green: 0.388, blue: 0.918, alpha: 0.35).cgColor
        }
    }

    func textViewDidEndEditing(_ textView: UITextView) {
        UIView.animate(withDuration: 0.2) {
            self.messageCard.layer.borderColor = UIColor.white.withAlphaComponent(0.07).cgColor
        }
    }
}


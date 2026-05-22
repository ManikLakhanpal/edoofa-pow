//
//  CreateHackathonStep3ViewController.swift
//  HackMate
//
//  Created by Ankit Bansal on 23/11/25.
//

import UIKit

class CreateHackathonStep3ViewController: UIViewController {
    
    // MARK: - Outlets
    @IBOutlet weak var scrollView: UIScrollView!
    @IBOutlet weak var prizesStackView: UIStackView!
    @IBOutlet weak var addPrizeButton: UIButton!
    @IBOutlet weak var nextButton: UIButton!
    
    // MARK: - Properties
    private var prizes: [PrizeEntry] = []
    private let maxPrizes = 3
    private var imagePickerHelper: ImagePickerHelper?
    
    struct PrizeEntry {
        var image: UIImage?
        var description: String
        var imageButton: UIButton
        var descriptionTextView: UITextView
    }
    
    // MARK: - Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        setupButtons()
        setupKeyboardHandling()
        setupGestures()
        addInitialPrize()
    }
    
    // MARK: - Setup
    private func setupUI() {
        view.backgroundColor = UIColor(red: 0.070, green: 0.070, blue: 0.129, alpha: 1.0)
        
        // Configure navigation bar
        navigationController?.navigationBar.tintColor = .white
        navigationController?.navigationBar.titleTextAttributes = [
            .foregroundColor: UIColor.white
        ]
    }
    
    private func setupButtons() {
        addPrizeButton.addTarget(self, action: #selector(addPrizeTapped), for: .touchUpInside)
        nextButton.addTarget(self, action: #selector(nextTapped), for: .touchUpInside)
        updateAddPrizeButton()
    }
    
    private func setupKeyboardHandling() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(keyboardWillShow),
            name: UIResponder.keyboardWillShowNotification,
            object: nil
        )
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(keyboardWillHide),
            name: UIResponder.keyboardWillHideNotification,
            object: nil
        )
    }
    
    private func setupGestures() {
        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(dismissKeyboard))
        tapGesture.cancelsTouchesInView = false
        view.addGestureRecognizer(tapGesture)
    }
    
    private func addInitialPrize() {
        addPrizeEntry()
    }
    
    private func addPrizeEntry() {
        let prizeView = createPrizeView()
        prizesStackView.addArrangedSubview(prizeView)
        updateAddPrizeButton()
    }
    
    private func createPrizeView() -> UIView {
        let containerView = UIView()
        containerView.translatesAutoresizingMaskIntoConstraints = false
        containerView.backgroundColor = UIColor(red: 0.118, green: 0.125, blue: 0.216, alpha: 1.0)
        containerView.layer.cornerRadius = 12
        containerView.clipsToBounds = true
        
        // Prize title
        let prizeNumber = prizes.count + 1
        let prizeNames = ["First Prize", "Second Prize", "Third Prize"]
        let titleLabel = UILabel()
        titleLabel.font = UIFont.boldSystemFont(ofSize: 16)
        let prizeTitleColor = UIColor(red: 0.302, green: 0.345, blue: 0.757, alpha: 1.0)
        titleLabel.textColor = prizeTitleColor
        let baseTitle = prizeNumber <= 3 ? prizeNames[prizeNumber - 1] : "Prize \(prizeNumber)"
        titleLabel.attributedText = requiredLabelTitle(
            baseText: baseTitle,
            font: titleLabel.font,
            baseColor: prizeTitleColor
        )
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        containerView.addSubview(titleLabel)
        
        // Content container for horizontal layout
        let contentContainer = UIView()
        contentContainer.translatesAutoresizingMaskIntoConstraints = false
        containerView.addSubview(contentContainer)
        
        // Image upload button (left side)
        let imageButton = UIButton(type: .custom)
        imageButton.translatesAutoresizingMaskIntoConstraints = false
        imageButton.backgroundColor = UIColor(red: 0.07, green: 0.07, blue: 0.129, alpha: 1.0)
        imageButton.layer.cornerRadius = 8
        imageButton.layer.borderWidth = 1
        imageButton.layer.borderColor = UIColor(white: 0.3, alpha: 0.5).cgColor
        imageButton.clipsToBounds = true
        imageButton.contentMode = .scaleAspectFill
        
        // Add placeholder icon
        let config = UIImage.SymbolConfiguration(pointSize: 28, weight: .regular)
        let placeholderImage = UIImage(systemName: "photo.badge.plus", withConfiguration: config)
        imageButton.setImage(placeholderImage, for: .normal)
        imageButton.tintColor = UIColor(white: 0.6, alpha: 0.8)
        imageButton.imageView?.contentMode = .scaleAspectFit
        
        imageButton.tag = prizes.count
        imageButton.addTarget(self, action: #selector(imageUploadTapped(_:)), for: .touchUpInside)
        contentContainer.addSubview(imageButton)
        
        // Description text view (right side)
        let descriptionTextView = UITextView()
        descriptionTextView.translatesAutoresizingMaskIntoConstraints = false
        descriptionTextView.backgroundColor = UIColor(red: 0.07, green: 0.07, blue: 0.129, alpha: 1.0)
        descriptionTextView.textColor = .white
        descriptionTextView.font = UIFont.systemFont(ofSize: 14)
        descriptionTextView.layer.cornerRadius = 8
        descriptionTextView.layer.borderWidth = 1
        descriptionTextView.layer.borderColor = UIColor(white: 0.3, alpha: 0.5).cgColor
        descriptionTextView.textContainerInset = UIEdgeInsets(top: 8, left: 8, bottom: 8, right: 8)
        descriptionTextView.text = "Describe the prize"
        descriptionTextView.textColor = UIColor(white: 0.6, alpha: 0.8)
        descriptionTextView.delegate = self
        descriptionTextView.tag = prizes.count
        contentContainer.addSubview(descriptionTextView)
        
        // Remove button (if not first prize)
        if prizes.count > 0 {
            let removeButton = UIButton(type: .system)
            removeButton.translatesAutoresizingMaskIntoConstraints = false
            removeButton.setTitle("Remove", for: .normal)
            removeButton.setTitleColor(.systemRed, for: .normal)
            removeButton.titleLabel?.font = UIFont.systemFont(ofSize: 14, weight: .medium)
            removeButton.tag = prizes.count
            removeButton.addTarget(self, action: #selector(removePrizeTapped(_:)), for: .touchUpInside)
            containerView.addSubview(removeButton)
            
            NSLayoutConstraint.activate([
                removeButton.topAnchor.constraint(equalTo: contentContainer.bottomAnchor, constant: 8),
                removeButton.trailingAnchor.constraint(equalTo: containerView.trailingAnchor, constant: -12),
                removeButton.heightAnchor.constraint(equalToConstant: 32),
                containerView.bottomAnchor.constraint(equalTo: removeButton.bottomAnchor, constant: 12)
            ])
        } else {
            NSLayoutConstraint.activate([
                containerView.bottomAnchor.constraint(equalTo: contentContainer.bottomAnchor, constant: 16)
            ])
        }
        
        NSLayoutConstraint.activate([
            titleLabel.topAnchor.constraint(equalTo: containerView.topAnchor, constant: 12),
            titleLabel.leadingAnchor.constraint(equalTo: containerView.leadingAnchor, constant: 12),
            titleLabel.trailingAnchor.constraint(equalTo: containerView.trailingAnchor, constant: -12),
            
            contentContainer.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 12),
            contentContainer.leadingAnchor.constraint(equalTo: containerView.leadingAnchor, constant: 12),
            contentContainer.trailingAnchor.constraint(equalTo: containerView.trailingAnchor, constant: -12),
            contentContainer.heightAnchor.constraint(equalToConstant: 120),
            
            imageButton.leadingAnchor.constraint(equalTo: contentContainer.leadingAnchor),
            imageButton.topAnchor.constraint(equalTo: contentContainer.topAnchor),
            imageButton.bottomAnchor.constraint(equalTo: contentContainer.bottomAnchor),
            imageButton.widthAnchor.constraint(equalToConstant: 120),
            
            descriptionTextView.leadingAnchor.constraint(equalTo: imageButton.trailingAnchor, constant: 12),
            descriptionTextView.trailingAnchor.constraint(equalTo: contentContainer.trailingAnchor),
            descriptionTextView.topAnchor.constraint(equalTo: contentContainer.topAnchor),
            descriptionTextView.bottomAnchor.constraint(equalTo: contentContainer.bottomAnchor)
        ])
        
        // Store the prize entry
        let prizeEntry = PrizeEntry(
            image: nil,
            description: "",
            imageButton: imageButton,
            descriptionTextView: descriptionTextView
        )
        prizes.append(prizeEntry)
        
        return containerView
    }

    private func requiredLabelTitle(baseText: String, font: UIFont, baseColor: UIColor) -> NSAttributedString {
        let attributed = NSMutableAttributedString(
            string: baseText,
            attributes: [
                .font: font,
                .foregroundColor: baseColor
            ]
        )

        attributed.append(
            NSAttributedString(
                string: " *",
                attributes: [
                    .font: font,
                    .foregroundColor: UIColor.systemRed
                ]
            )
        )

        return attributed
    }
    
    private func updateAddPrizeButton() {
        addPrizeButton.isEnabled = prizes.count < maxPrizes
        addPrizeButton.alpha = prizes.count < maxPrizes ? 1.0 : 0.5
    }
    
    // MARK: - Actions
    @objc private func imageUploadTapped(_ sender: UIButton) {
        let index = sender.tag
        imagePickerHelper = ImagePickerHelper(presentationController: self)
        imagePickerHelper?.presentImagePicker { [weak self] image in
            guard let self = self, index < self.prizes.count else { return }
            self.prizes[index].image = image
            self.updateImageButton(sender, with: image)
        }
    }
    
    private func updateImageButton(_ button: UIButton, with image: UIImage) {
        button.setImage(nil, for: .normal)
        button.setBackgroundImage(image, for: .normal)
        button.imageView?.contentMode = .scaleAspectFill
    }
    
    @objc private func addPrizeTapped() {
        guard prizes.count < maxPrizes else {
            showAlert(title: "Maximum Reached", message: "You can add up to \(maxPrizes) prizes.")
            return
        }
        addPrizeEntry()
    }
    
    @objc private func removePrizeTapped(_ sender: UIButton) {
        let index = sender.tag
        guard index < prizesStackView.arrangedSubviews.count, index < prizes.count else { return }
        
        let viewToRemove = prizesStackView.arrangedSubviews[index]
        prizesStackView.removeArrangedSubview(viewToRemove)
        viewToRemove.removeFromSuperview()
        prizes.remove(at: index)
        
        // Update tags for remaining prizes
        for (newIndex, prizeView) in prizesStackView.arrangedSubviews.enumerated() {
            if let containerView = prizeView as? UIView {
                // Update image button and text view tags
                for subview in containerView.subviews {
                    if let contentContainer = subview as? UIView {
                        for innerSubview in contentContainer.subviews {
                            if let button = innerSubview as? UIButton {
                                button.tag = newIndex
                            } else if let textView = innerSubview as? UITextView {
                                textView.tag = newIndex
                            }
                        }
                    } else if let removeBtn = subview as? UIButton, subview != containerView {
                        removeBtn.tag = newIndex
                    }
                }
            }
        }
        
        updateAddPrizeButton()
    }
    
    @objc private func nextTapped(_ sender: UIButton) {
        // Validate form
        guard validateForm() else {
            return
        }
        
        // Save data to draft manager
        let draftManager = HackathonDraftManager.shared
        draftManager.prizes.removeAll()
        
        // Save all prizes
        for prize in prizes {
            let desc = prize.descriptionTextView.text ?? ""
            if !desc.isEmpty && desc != "Describe the prize" {
                let prizeDraft = HackathonDraftManager.PrizeDraft(
                    image: prize.image,
                    description: desc
                )
                draftManager.prizes.append(prizeDraft)
            }
        }
        
        // Navigate to Step 4 (Review & Publish) using segue
        performSegue(withIdentifier: "showStep4", sender: self)
    }
    
    @objc private func keyboardWillShow(_ notification: Notification) {
        guard let keyboardFrame = notification.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect else { return }
        scrollView.contentInset = UIEdgeInsets(top: 0, left: 0, bottom: keyboardFrame.height, right: 0)
        scrollView.scrollIndicatorInsets = scrollView.contentInset
    }
    
    @objc private func keyboardWillHide(_ notification: Notification) {
        scrollView.contentInset = .zero
        scrollView.scrollIndicatorInsets = .zero
    }
    
    @objc private func dismissKeyboard() {
        view.endEditing(true)
    }
    
    private func validateForm() -> Bool {
        // Check if at least one prize is filled
        var hasValidPrize = false
        
        for prize in prizes {
            let desc = prize.descriptionTextView.text ?? ""
            if !desc.isEmpty && desc != "Describe the prize" {
                hasValidPrize = true
                break
            }
        }
        
        guard hasValidPrize else {
            showAlert(title: "Missing Information", message: "Please describe at least one prize.")
            return false
        }
        
        return true
    }
    
    private func showAlert(title: String, message: String) {
        let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }
    
    // MARK: - Deinit
    deinit {
        NotificationCenter.default.removeObserver(self)
    }
}

// MARK: - UITextViewDelegate
extension CreateHackathonStep3ViewController: UITextViewDelegate {
    func textViewDidBeginEditing(_ textView: UITextView) {
        if textView.text == "Describe the prize" {
            textView.text = ""
            textView.textColor = .white
        }
    }
    
    func textViewDidEndEditing(_ textView: UITextView) {
        if textView.text.isEmpty {
            textView.text = "Describe the prize"
            textView.textColor = UIColor(white: 0.6, alpha: 0.8)
        }
        
        // Update the prize description
        let index = textView.tag
        if index < prizes.count {
            prizes[index].description = textView.text ?? ""
        }
    }
    
    func textView(_ textView: UITextView, shouldChangeTextIn range: NSRange, replacementText text: String) -> Bool {
        let currentText = textView.text ?? ""
        guard let stringRange = Range(range, in: currentText) else { return false }
        let updatedText = currentText.replacingCharacters(in: stringRange, with: text)
        
        // Limit description to 300 characters
        return updatedText.count <= 300
    }
}

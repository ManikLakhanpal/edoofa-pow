//
//  CreateHackathonStep2ViewController.swift
//  HackMate
//
//  Created by Manik Lakhanpal on 23/11/25.
//

import UIKit

class CreateHackathonStep2ViewController: UIViewController {
    
    // MARK: - Outlets
    @IBOutlet weak var scrollView: UIScrollView!
    @IBOutlet weak var eligibilityTextView: UITextView!
    @IBOutlet weak var rulesTextView: UITextView!
    @IBOutlet weak var eligibilityHeightConstraint: NSLayoutConstraint!
    @IBOutlet weak var rulesHeightConstraint: NSLayoutConstraint!

    @IBOutlet weak var minSizeLabel: UILabel!
    @IBOutlet weak var minMinusButton: UIButton!
    @IBOutlet weak var minPlusButton: UIButton!
    @IBOutlet weak var maxSizeLabel: UILabel!
    @IBOutlet weak var maxMinusButton: UIButton!
    @IBOutlet weak var maxPlusButton: UIButton!
    @IBOutlet weak var nextButton: UIButton!
    
    // MARK: - Properties
    private var minTeamSize: Int = 2
    private var maxTeamSize: Int = 3
    private var rulesList: [String] = []
    /// Returns the numbered prefix for the next line based on current line count in the text view.
    private func nextNumberPrefix(in textView: UITextView) -> String {
        let lineCount = (textView.text ?? "").components(separatedBy: .newlines).count
        return "\(lineCount + 1)) "
    }
    private func strippedRuleLines(from text: String) -> [String] {
        text.components(separatedBy: .newlines)
            .map { line -> String in
                // Strip leading "N) " pattern
                if let range = line.range(of: #"^\d+\) "#, options: .regularExpression) {
                    return String(line[range.upperBound...])
                }
                return line
            }
    }
    
    // Hackathon Type Tags
    private let hackathonTypes = ["AI/ML", "Web Dev", "Design", "Blockchain", "Mobile", "IoT", "AR/VR"]
    private var selectedCategories: Set<String> = []
    private var tagButtons: [UIButton] = []
    
    // Colors (matching app theme)
    private let accentColor = UIColor(red: 0.357, green: 0.388, blue: 0.917, alpha: 1.0)
    private let cardColor = UIColor(red: 0.118, green: 0.125, blue: 0.216, alpha: 1.0)
    private let bgColor = UIColor(red: 0.070, green: 0.070, blue: 0.129, alpha: 1.0)
    
    // MARK: - Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        setupTextViews()
        setupButtons()
        setupHackathonTypeTags()
        setupKeyboardHandling()
        setupGestures()
        updateTeamSizeLabels()
    }
    
    // MARK: - Setup
    private func setupUI() {
        view.backgroundColor = bgColor
        
        // Configure navigation bar
        navigationController?.navigationBar.tintColor = .white
        navigationController?.navigationBar.titleTextAttributes = [
            .foregroundColor: UIColor.white
        ]
        
        // Enable standard back button
        navigationController?.navigationBar.topItem?.backBarButtonItem = UIBarButtonItem(title: "", style: .plain, target: nil, action: nil)

        applyRequiredFieldIndicators()
    }

    private func applyRequiredFieldIndicators() {
        let requiredLabels = [
            "Eligibility Criteria",
            "Rules",
            "Minimum Team Size",
            "Maximum Team Size"
        ]

        for title in requiredLabels {
            guard let label = findLabel(in: view, exactText: title) else { continue }
            label.attributedText = requiredLabelTitle(
                baseText: title,
                font: label.font,
                baseColor: label.textColor
            )
        }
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

    private func findLabel(in root: UIView, exactText: String) -> UILabel? {
        if let label = root as? UILabel, label.text == exactText {
            return label
        }

        for subview in root.subviews {
            if let found = findLabel(in: subview, exactText: exactText) {
                return found
            }
        }

        return nil
    }
    
    private func setupTextViews() {
        eligibilityTextView.delegate = self
        rulesTextView.delegate = self
        eligibilityTextView.isScrollEnabled = false
        rulesTextView.isScrollEnabled = false
        
        eligibilityTextView.textContainerInset = UIEdgeInsets(top: 12, left: 12, bottom: 12, right: 12)
        rulesTextView.textContainerInset = UIEdgeInsets(top: 12, left: 12, bottom: 12, right: 12)

        // Apply justified paragraph style with hanging indent for numbered list
        let bulletParagraph = NSMutableParagraphStyle()
        bulletParagraph.alignment = .justified
        bulletParagraph.firstLineHeadIndent = 0
        bulletParagraph.headIndent = 20   // indent continuation lines past "1) "
        rulesTextView.typingAttributes = [
            .font: UIFont.systemFont(ofSize: 15),
            .foregroundColor: UIColor.white,
            .paragraphStyle: bulletParagraph
        ]

        // Add placeholders
        if eligibilityTextView.text.isEmpty {
            eligibilityTextView.text = "Enter eligibility criteria"
            eligibilityTextView.textColor = UIColor(white: 0.6, alpha: 0.8)
        }
        
        if rulesTextView.text.isEmpty {
            rulesTextView.text = "Enter rules (one per line)"
            rulesTextView.textColor = UIColor(white: 0.6, alpha: 0.8)
        }
    }
    
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        updateTextViewsHeight()
    }
    
    private func updateTextViewsHeight() {
        let minH: CGFloat = 80
        let maxH: CGFloat = 400
        var needsLayout = false
        
        let eligWidth = eligibilityTextView.bounds.width > 0 ? eligibilityTextView.bounds.width : (view.bounds.width - 32)
        let eligSize = eligibilityTextView.sizeThatFits(CGSize(width: eligWidth, height: .greatestFiniteMagnitude))
        let eligH = max(minH, min(maxH, eligSize.height))
        if eligibilityHeightConstraint.constant != eligH {
            eligibilityHeightConstraint.constant = eligH
            needsLayout = true
        }
        
        let rulesWidth = rulesTextView.bounds.width > 0 ? rulesTextView.bounds.width : (view.bounds.width - 32)
        let rulesSize = rulesTextView.sizeThatFits(CGSize(width: rulesWidth, height: .greatestFiniteMagnitude))
        let rulesH = max(minH, min(maxH, rulesSize.height))
        if rulesHeightConstraint.constant != rulesH {
            rulesHeightConstraint.constant = rulesH
            needsLayout = true
        }
        
        if needsLayout {
            view.layoutIfNeeded()
        }
    }
    
    private func setupButtons() {
        // Style +/- buttons with proper symbols
        let buttonConfig = UIImage.SymbolConfiguration(pointSize: 16, weight: .semibold)
        
        minMinusButton.setImage(UIImage(systemName: "minus", withConfiguration: buttonConfig), for: .normal)
        minMinusButton.setTitle("", for: .normal)
        minMinusButton.tintColor = .white
        
        minPlusButton.setImage(UIImage(systemName: "plus", withConfiguration: buttonConfig), for: .normal)
        minPlusButton.setTitle("", for: .normal)
        minPlusButton.tintColor = .white
        
        maxMinusButton.setImage(UIImage(systemName: "minus", withConfiguration: buttonConfig), for: .normal)
        maxMinusButton.setTitle("", for: .normal)
        maxMinusButton.tintColor = .white
        
        maxPlusButton.setImage(UIImage(systemName: "plus", withConfiguration: buttonConfig), for: .normal)
        maxPlusButton.setTitle("", for: .normal)
        maxPlusButton.tintColor = .white
        
        minMinusButton.addTarget(self, action: #selector(minMinusTapped), for: .touchUpInside)
        minPlusButton.addTarget(self, action: #selector(minPlusTapped), for: .touchUpInside)
        maxMinusButton.addTarget(self, action: #selector(maxMinusTapped), for: .touchUpInside)
        maxPlusButton.addTarget(self, action: #selector(maxPlusTapped), for: .touchUpInside)

        nextButton.addTarget(self, action: #selector(nextTapped), for: .touchUpInside)
    }
    
    // MARK: - Hackathon Type Tags
    private func setupHackathonTypeTags() {
        // Find the content view (parent of the next button)
        guard let contentView = nextButton.superview else { return }
        
        // Find the max-team-container (parent of max size label)
        guard let maxTeamContainer = maxSizeLabel.superview else { return }
        
        // Remove the existing constraint that pins nextButton.top to max-team-container.bottom
        // NOTE: Storyboard XML 'id' is NOT NSLayoutConstraint.identifier at runtime,
        // so we match by firstItem/secondItem instead.
        for constraint in contentView.constraints {
            let matchesForward = (constraint.firstItem === nextButton && constraint.firstAttribute == .top &&
                                 constraint.secondItem === maxTeamContainer && constraint.secondAttribute == .bottom)
            let matchesReverse = (constraint.firstItem === maxTeamContainer && constraint.firstAttribute == .bottom &&
                                 constraint.secondItem === nextButton && constraint.secondAttribute == .top)
            if matchesForward || matchesReverse {
                contentView.removeConstraint(constraint)
                break
            }
        }
        
        // --- Section Title Label ---
        let titleLabel = UILabel()
        titleLabel.font = UIFont.boldSystemFont(ofSize: 20)
        titleLabel.textColor = .white
        titleLabel.attributedText = requiredLabelTitle(
            baseText: "Hackathon Type",
            font: titleLabel.font,
            baseColor: titleLabel.textColor
        )
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(titleLabel)
        
        // --- Subtitle Label ---
        let subtitleLabel = UILabel()
        subtitleLabel.text = "Select one or more categories"
        subtitleLabel.font = UIFont.systemFont(ofSize: 13, weight: .regular)
        subtitleLabel.textColor = UIColor(white: 0.6, alpha: 0.8)
        subtitleLabel.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(subtitleLabel)
        
        // --- Tag Flow Container ---
        let tagContainer = UIView()
        tagContainer.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(tagContainer)
        
        // Layout: title label below max-team-container
        NSLayoutConstraint.activate([
            titleLabel.topAnchor.constraint(equalTo: maxTeamContainer.bottomAnchor, constant: 24),
            titleLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16),
            titleLabel.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -16),
            
            subtitleLabel.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 6),
            subtitleLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16),
            subtitleLabel.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -16),
            
            tagContainer.topAnchor.constraint(equalTo: subtitleLabel.bottomAnchor, constant: 14),
            tagContainer.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16),
            tagContainer.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -16),
            
            nextButton.topAnchor.constraint(equalTo: tagContainer.bottomAnchor, constant: 28),
        ])
        
        // Create tag buttons using a flow layout
        layoutTagButtons(in: tagContainer)
    }
    
    private func layoutTagButtons(in container: UIView) {
        // Remove any existing tag buttons
        container.subviews.forEach { $0.removeFromSuperview() }
        tagButtons.removeAll()
        
        let horizontalSpacing: CGFloat = 10
        let verticalSpacing: CGFloat = 10
        let tagHeight: CGFloat = 38
        
        // We need the container's width. Since it may not have been laid out yet,
        // we calculate based on the view width minus margins (16 + 16 = 32)
        let containerWidth = UIScreen.main.bounds.width - 32
        
        var currentX: CGFloat = 0
        var currentY: CGFloat = 0
        
        for (index, type) in hackathonTypes.enumerated() {
            let button = createTagButton(title: type, tag: index)
            container.addSubview(button)
            
            // Calculate button width based on title text
            let titleWidth = (type as NSString).size(withAttributes: [
                .font: UIFont.systemFont(ofSize: 14, weight: .semibold)
            ]).width
            let buttonWidth = titleWidth + 32 // padding left + right
            
            // Check if button fits in current row
            if currentX + buttonWidth > containerWidth && currentX > 0 {
                currentX = 0
                currentY += tagHeight + verticalSpacing
            }
            
            button.frame = CGRect(x: currentX, y: currentY, width: buttonWidth, height: tagHeight)
            currentX += buttonWidth + horizontalSpacing
            
            tagButtons.append(button)
        }
        
        // Set container height constraint
        let totalHeight = currentY + tagHeight
        let heightConstraint = container.constraints.first { $0.firstAttribute == .height }
        if let existing = heightConstraint {
            existing.constant = totalHeight
        } else {
            container.heightAnchor.constraint(equalToConstant: totalHeight).isActive = true
        }
    }
    
    private func createTagButton(title: String, tag: Int) -> UIButton {
        let button = UIButton(type: .system)
        button.tag = tag
        button.setTitle(title, for: .normal)
        button.titleLabel?.font = UIFont.systemFont(ofSize: 14, weight: .semibold)
        button.layer.cornerRadius = 19
        button.clipsToBounds = true
        button.addTarget(self, action: #selector(tagButtonTapped(_:)), for: .touchUpInside)
        
        // Apply initial deselected style
        applyTagStyle(button: button, isSelected: false)
        
        return button
    }
    
    private func applyTagStyle(button: UIButton, isSelected: Bool) {
        if isSelected {
            button.backgroundColor = accentColor
            button.setTitleColor(.white, for: .normal)
            button.layer.borderWidth = 0
        } else {
            button.backgroundColor = cardColor
            button.setTitleColor(UIColor(white: 0.7, alpha: 1.0), for: .normal)
            button.layer.borderWidth = 1
            button.layer.borderColor = UIColor(white: 0.3, alpha: 0.5).cgColor
        }
    }
    
    @objc private func tagButtonTapped(_ sender: UIButton) {
        let category = hackathonTypes[sender.tag]
        
        if selectedCategories.contains(category) {
            selectedCategories.remove(category)
            applyTagStyle(button: sender, isSelected: false)
        } else {
            selectedCategories.insert(category)
            applyTagStyle(button: sender, isSelected: true)
        }
        
        // Subtle haptic feedback
        let generator = UIImpactFeedbackGenerator(style: .light)
        generator.impactOccurred()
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
    
    private func updateTeamSizeLabels() {
        minSizeLabel.text = "Size: \(minTeamSize)"
        maxSizeLabel.text = "Size: \(maxTeamSize)"
    }
    
    // MARK: - Actions
    @objc private func minMinusTapped() {
        if minTeamSize > 1 {
            minTeamSize -= 1
            if minTeamSize > maxTeamSize {
                maxTeamSize = minTeamSize
            }
            updateTeamSizeLabels()
        }
    }
    
    @objc private func minPlusTapped() {
        if minTeamSize < 10 {
            minTeamSize += 1
            if minTeamSize > maxTeamSize {
                maxTeamSize = minTeamSize
            }
            updateTeamSizeLabels()
        }
    }
    
    @objc private func maxMinusTapped() {
        if maxTeamSize > minTeamSize {
            maxTeamSize -= 1
            updateTeamSizeLabels()
        }
    }
    
    @objc private func maxPlusTapped() {
        if maxTeamSize < 10 {
            maxTeamSize += 1
            updateTeamSizeLabels()
        }
    }
    

    
    @objc private func nextTapped(_ sender: UIButton) {
        // Validate form
        guard validateForm() else {
            return
        }
        
        // Save data to draft manager — strip bullet prefixes before storing
        let draftManager = HackathonDraftManager.shared
        draftManager.eligibility = eligibilityTextView.text ?? ""
        let rawRules = rulesTextView.text ?? ""
        draftManager.rules = strippedRuleLines(from: rawRules).joined(separator: "\n")
        draftManager.minTeamSize = minTeamSize
        draftManager.maxTeamSize = maxTeamSize
        draftManager.hackathonCategories = selectedCategories
        
        // Navigate to Step 3 using segue
        performSegue(withIdentifier: "showStep3", sender: self)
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
        // Check eligibility criteria
        guard !eligibilityTextView.text.isEmpty,
              eligibilityTextView.text != "Enter eligibility criteria" else {
            showAlert(title: "Missing Information", message: "Please enter eligibility criteria.")
            return false
        }
        
        // Check rules
        guard !rulesTextView.text.isEmpty,
              rulesTextView.text != "Enter rules (one per line)" else {
            showAlert(title: "Missing Information", message: "Please enter at least one rule.")
            return false
        }
        
        // Validate team sizes
        guard minTeamSize > 0, maxTeamSize > 0 else {
            showAlert(title: "Missing Information", message: "Please set both minimum and maximum team size.")
            return false
        }

        guard minTeamSize <= 10, maxTeamSize <= 10 else {
            showAlert(title: "Invalid Team Size", message: "Team size must be 10 or less.")
            return false
        }

        guard minTeamSize <= maxTeamSize else {
            showAlert(title: "Invalid Team Size", message: "Minimum team size cannot be greater than maximum team size.")
            return false
        }
        
        // Check at least one hackathon type tag is selected
        guard !selectedCategories.isEmpty else {
            showAlert(title: "Missing Information", message: "Please select at least one hackathon type tag.")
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
extension CreateHackathonStep2ViewController: UITextViewDelegate {
    func textViewDidBeginEditing(_ textView: UITextView) {
        if textView == eligibilityTextView && textView.text == "Enter eligibility criteria" {
            textView.text = ""
            textView.textColor = .white
        } else if textView == rulesTextView && textView.text == "Enter rules (one per line)" {
            // Seed with first numbered line
            let para = NSMutableParagraphStyle()
            para.alignment = .justified
            para.headIndent = 20
            textView.attributedText = NSAttributedString(
                string: "1) ",
                attributes: [
                    .font: UIFont.systemFont(ofSize: 15),
                    .foregroundColor: UIColor.white,
                    .paragraphStyle: para
                ]
            )
            textView.selectedRange = NSRange(location: textView.text.count, length: 0)
        }
    }
    
    func textViewDidEndEditing(_ textView: UITextView) {
        if textView == eligibilityTextView && textView.text.isEmpty {
            textView.text = "Enter eligibility criteria"
            textView.textColor = UIColor(white: 0.6, alpha: 0.8)
        } else if textView == rulesTextView {
            let stripped = strippedRuleLines(from: textView.text ?? "")
                .joined()
                .trimmingCharacters(in: .whitespacesAndNewlines)
            if stripped.isEmpty {
                textView.text = "Enter rules (one per line)"
                textView.textColor = UIColor(white: 0.6, alpha: 0.8)
            }
        }
    }
    
    func textViewDidChange(_ textView: UITextView) {
        updateTextViewsHeight()
    }
    
    func textView(_ textView: UITextView, shouldChangeTextIn range: NSRange, replacementText text: String) -> Bool {
        let currentText = textView.text ?? ""
        guard let stringRange = Range(range, in: currentText) else { return false }
        let updatedText = currentText.replacingCharacters(in: stringRange, with: text)
        
        if textView == eligibilityTextView {
            return updatedText.count <= 500
        } else if textView == rulesTextView {
            guard updatedText.count <= 1000 else { return false }

            // Auto-insert numbered prefix on newline.
            // Defer the mutation to the next run loop to avoid recursive
            // layout cycles (setting attributedText here triggers
            // textViewDidChange → updateTextViewsHeight → layoutIfNeeded
            // → viewDidLayoutSubviews → updateTextViewsHeight → …).
            if text == "\n" {
                let currentLineCount = currentText.components(separatedBy: .newlines).count
                let nextNumber = currentLineCount + 1
                let nextPrefix = "\(nextNumber)) "
                let para = NSMutableParagraphStyle()
                para.alignment = .justified
                para.headIndent = 20
                let attrs: [NSAttributedString.Key: Any] = [
                    .font: UIFont.systemFont(ofSize: 15),
                    .foregroundColor: UIColor.white,
                    .paragraphStyle: para
                ]
                let cursorAfterInsertion = range.location + ("\n" + nextPrefix).count
                DispatchQueue.main.async { [weak self, weak textView] in
                    guard let self, let textView else { return }
                    let mutable = NSMutableAttributedString(attributedString: textView.attributedText)
                    let insertion = NSAttributedString(string: "\n" + nextPrefix, attributes: attrs)
                    // Only mutate if the cursor didn't move (user didn't type fast)
                    if textView.selectedRange.location == range.location {
                        mutable.replaceCharacters(in: range, with: insertion)
                        textView.attributedText = mutable
                        textView.selectedRange = NSRange(location: cursorAfterInsertion, length: 0)
                        // Restore typing attributes – iOS resets them when attributedText is set
                        textView.typingAttributes = attrs
                    }
                    self.updateTextViewsHeight()
                }
                return false
            }
            return true
        }
        
        return true
    }
}

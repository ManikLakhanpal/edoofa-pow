//
//  CreateHackathonViewController.swift
//  HackMate
//
//  Created by Ketan Sharma on 23/11/25.
//

import UIKit

class CreateHackathonViewController: UIViewController {
    
    // MARK: - Outlets
    @IBOutlet weak var scrollView: UIScrollView!
    @IBOutlet weak var bannerUploadButton: UIButton!
    @IBOutlet weak var nameTextField: UITextField!
    @IBOutlet weak var taglineTextField: UITextField!
    @IBOutlet weak var descriptionTextView: UITextView!
    @IBOutlet weak var descriptionHeightConstraint: NSLayoutConstraint!
    @IBOutlet weak var startDateButton: UIButton!
    @IBOutlet weak var endDateButton: UIButton!
    @IBOutlet weak var registrationDateButton: UIButton!
    @IBOutlet weak var onlineButton: UIButton!
    @IBOutlet weak var onsiteButton: UIButton!
    @IBOutlet weak var hybridButton: UIButton!
    @IBOutlet weak var nextButton: UIButton!
    
    // MARK: - Properties
    private var imagePickerHelper: ImagePickerHelper?
    private var selectedBannerImage: UIImage?
    private var startDate: Date!
    private var endDate: Date!
    private var registrationDate: Date!
    private var selectedEventType: Hackathon.HackathonType? = nil
    
    private let calendar = Calendar.current
    private let startDatePicker = UIDatePicker()
    private let endDatePicker = UIDatePicker()
    private let registrationDatePicker = UIDatePicker()
    
    private let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM d, yyyy"
        return formatter
    }()
    
    // MARK: - Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()
        initializeDefaultDates()
        setupUI()
        setupTextFields()
        setupTextView()
        setupDatePickers()
        setupEventTypeButtons()
        setupKeyboardHandling()
        setupGestures()
        updateDateButtons()
        
        // Hide the back button
        navigationItem.hidesBackButton = true
        
        // Observe reset notification (when user taps close on Hackathon Published)
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(resetForm),
            name: .createHackathonShouldResetForm,
            object: nil
        )
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        // Add a Cancel button only when we are the root of a modally-presented nav controller
        if tabBarController == nil, navigationController?.presentingViewController != nil {
            let cancelButton = UIBarButtonItem(barButtonSystemItem: .cancel, target: self, action: #selector(cancelCreateHackathon))
            cancelButton.tintColor = .white
            navigationItem.leftBarButtonItem = cancelButton
        }
    }
    
    // MARK: - Setup
    private func setupUI() {
        view.backgroundColor = UIColor(red: 0.070, green: 0.070, blue: 0.129, alpha: 1.0)
        
        // Configure navigation bar
        navigationController?.navigationBar.tintColor = .white
        navigationController?.navigationBar.titleTextAttributes = [
            .foregroundColor: UIColor.white
        ]
        navigationController?.navigationBar.prefersLargeTitles = true
        navigationController?.navigationBar.largeTitleTextAttributes = [.foregroundColor: UIColor.white]
        navigationController?.navigationBar.tintColor = .white

        applyRequiredFieldIndicators()
    }

    private func applyRequiredFieldIndicators() {
        let requiredLabels = [
            "Banner Image",
            "Hackathon Name",
            "Description",
            "Start Date",
            "End Date",
            "Registration Closes On",
            "Event Details"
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
    
    private func setupTextFields() {
        nameTextField.delegate = self
        taglineTextField.delegate = self
        
        // Add padding to text fields
        addLeftPadding(to: nameTextField)
        addLeftPadding(to: taglineTextField)
        
        // Setup placeholder colors
        setupPlaceholder(for: nameTextField, text: "Enter hackathon name")
        setupPlaceholder(for: taglineTextField, text: "A short one-line description")
    }
    
    private func setupTextView() {
        descriptionTextView.delegate = self
        descriptionTextView.textContainerInset = UIEdgeInsets(top: 12, left: 12, bottom: 12, right: 12)
        descriptionTextView.isScrollEnabled = false
        
        // Add placeholder
        if descriptionTextView.text.isEmpty {
            descriptionTextView.text = "Write a description"
            descriptionTextView.textColor = UIColor(white: 0.6, alpha: 0.8)
        }
    }
    
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        updateDescriptionHeight()
    }
    
    private func updateDescriptionHeight() {
        let width = descriptionTextView.bounds.width > 0 ? descriptionTextView.bounds.width : (view.bounds.width - 32)
        let size = descriptionTextView.sizeThatFits(CGSize(width: width, height: .greatestFiniteMagnitude))
        let minH: CGFloat = 80
        let maxH: CGFloat = 400
        let h = max(minH, min(maxH, size.height))
        if descriptionHeightConstraint.constant != h {
            descriptionHeightConstraint.constant = h
            view.layoutIfNeeded()
        }
    }
    
    private func initializeDefaultDates() {
        let today = calendar.startOfDay(for: Date())
        let tomorrow = calendar.date(byAdding: .day, value: 1, to: today)!
        let dayAfterTomorrow = calendar.date(byAdding: .day, value: 1, to: tomorrow)!
        startDate = tomorrow
        endDate = calendar.date(byAdding: .day, value: 2, to: tomorrow)! // 2 days after start
        registrationDate = today // Registration closes today (before start)
    }
    
    private var minimumStartDate: Date {
        let today = calendar.startOfDay(for: Date())
        return calendar.date(byAdding: .day, value: 1, to: today)!
    }
    
    private var minimumEndDate: Date {
        let startDay = calendar.startOfDay(for: startDate)
        return calendar.date(byAdding: .day, value: 1, to: startDay)!
    }
    
    private var maximumRegistrationDate: Date {
        let startDay = calendar.startOfDay(for: startDate)
        return calendar.date(byAdding: .day, value: -1, to: startDay)!
    }
    
    private var minimumRegistrationDate: Date {
        calendar.startOfDay(for: Date())
    }
    
    private func setupDatePickers() {
        // Configure start date picker: minimum = tomorrow (at least 1 day ahead)
        startDatePicker.datePickerMode = .date
        startDatePicker.preferredDatePickerStyle = .wheels
        startDatePicker.minimumDate = minimumStartDate
        startDatePicker.addTarget(self, action: #selector(startDateChanged), for: .valueChanged)
        
        // Configure end date picker: minimum = day after start (end > start)
        endDatePicker.datePickerMode = .date
        endDatePicker.preferredDatePickerStyle = .wheels
        endDatePicker.minimumDate = minimumEndDate
        endDatePicker.addTarget(self, action: #selector(endDateChanged), for: .valueChanged)
        
        // Set initial dates
        startDatePicker.date = startDate
        endDatePicker.date = endDate
        
        // Add toolbar for date pickers
        let toolbar = UIToolbar()
        toolbar.sizeToFit()
        let doneButton = UIBarButtonItem(barButtonSystemItem: .done, target: self, action: #selector(dismissDatePicker))
        let flexSpace = UIBarButtonItem(barButtonSystemItem: .flexibleSpace, target: nil, action: nil)
        toolbar.setItems([flexSpace, doneButton], animated: false)
        
        // Create invisible text fields to host date pickers
        let startDateTextField = UITextField()
        startDateTextField.inputView = startDatePicker
        startDateTextField.inputAccessoryView = toolbar
        view.addSubview(startDateTextField)
        startDateTextField.isHidden = true
        
        let endDateTextField = UITextField()
        endDateTextField.inputView = endDatePicker
        endDateTextField.inputAccessoryView = toolbar
        view.addSubview(endDateTextField)
        endDateTextField.isHidden = true
        
        // Store references
        startDateButton.tag = 100
        endDateButton.tag = 101
    }
    
    private func setupEventTypeButtons() {
        // Add actions
        onlineButton.addTarget(self, action: #selector(eventTypeButtonTapped(_:)), for: .touchUpInside)
        onsiteButton.addTarget(self, action: #selector(eventTypeButtonTapped(_:)), for: .touchUpInside)
        hybridButton.addTarget(self, action: #selector(eventTypeButtonTapped(_:)), for: .touchUpInside)
        
        // Set initial selection
        updateEventTypeButtons()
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
        
        // Add tap gestures to date buttons
        let startDateTap = UITapGestureRecognizer(target: self, action: #selector(startDateButtonTapped))
        startDateButton.addGestureRecognizer(startDateTap)
        
        let endDateTap = UITapGestureRecognizer(target: self, action: #selector(endDateButtonTapped))
        endDateButton.addGestureRecognizer(endDateTap)
        
        let regDateTap = UITapGestureRecognizer(target: self, action: #selector(registrationDateButtonTapped))
        registrationDateButton.addGestureRecognizer(regDateTap)
        
        // Add tap gesture to banner upload button
        bannerUploadButton.addTarget(self, action: #selector(bannerUploadTapped), for: .touchUpInside)
    }
    
    private func addLeftPadding(to textField: UITextField) {
        let paddingView = UIView(frame: CGRect(x: 0, y: 0, width: 16, height: textField.frame.height))
        textField.leftView = paddingView
        textField.leftViewMode = .always
        textField.rightView = paddingView
        textField.rightViewMode = .always
    }
    
    private func setupPlaceholder(for textField: UITextField, text: String) {
        textField.attributedPlaceholder = NSAttributedString(
            string: text,
            attributes: [
                .foregroundColor: UIColor(white: 0.6, alpha: 0.8),
                .font: UIFont.systemFont(ofSize: 15)
            ]
        )
    }
    
    // MARK: - Actions
    @objc private func bannerUploadTapped() {
        imagePickerHelper = ImagePickerHelper(presentationController: self)
        imagePickerHelper?.presentImagePicker { [weak self] image in
            self?.selectedBannerImage = image
            self?.updateBannerButton(with: image)
        }
    }
    
    private func updateBannerButton(with image: UIImage) {
        // Clear existing content
        bannerUploadButton.setImage(nil, for: .normal)
        bannerUploadButton.setTitle("", for: .normal)
        bannerUploadButton.configuration = nil
        
        // Remove any existing image views
        bannerUploadButton.subviews.forEach { subview in
            if subview is UIImageView && subview.tag == 999 {
                subview.removeFromSuperview()
            }
        }
        
        // Create and add image view
        let imageView = UIImageView(image: image)
        imageView.contentMode = .scaleAspectFill
        imageView.clipsToBounds = true
        imageView.tag = 999
        imageView.translatesAutoresizingMaskIntoConstraints = false
        bannerUploadButton.addSubview(imageView)
        bannerUploadButton.sendSubviewToBack(imageView)
        
        // Add constraints to fill the button
        NSLayoutConstraint.activate([
            imageView.topAnchor.constraint(equalTo: bannerUploadButton.topAnchor),
            imageView.leadingAnchor.constraint(equalTo: bannerUploadButton.leadingAnchor),
            imageView.trailingAnchor.constraint(equalTo: bannerUploadButton.trailingAnchor),
            imageView.bottomAnchor.constraint(equalTo: bannerUploadButton.bottomAnchor)
        ])
    }
    
    @objc private func startDateButtonTapped() {
        // Show date picker for start date (minimum = tomorrow)
        let alert = UIAlertController(title: "Select Start Date", message: "\n\n\n\n\n\n\n\n\n\n", preferredStyle: .actionSheet)
        
        let datePicker = UIDatePicker()
        datePicker.datePickerMode = .date
        datePicker.preferredDatePickerStyle = .wheels
        datePicker.minimumDate = minimumStartDate
        datePicker.date = startDate
        datePicker.translatesAutoresizingMaskIntoConstraints = false
        datePicker.addTarget(self, action: #selector(startDateChanged), for: .valueChanged)
        
        alert.view.addSubview(datePicker)
        
        NSLayoutConstraint.activate([
            datePicker.leadingAnchor.constraint(equalTo: alert.view.leadingAnchor),
            datePicker.trailingAnchor.constraint(equalTo: alert.view.trailingAnchor),
            datePicker.topAnchor.constraint(equalTo: alert.view.topAnchor, constant: 50),
            datePicker.heightAnchor.constraint(equalToConstant: 216)
        ])
        
        alert.addAction(UIAlertAction(title: "Done", style: .default, handler: { _ in
            self.startDate = datePicker.date
            self.endDatePicker.minimumDate = self.minimumEndDate
            if self.endDate < self.minimumEndDate {
                self.endDate = self.minimumEndDate
            }
            if self.registrationDate >= self.startDate || self.registrationDate < self.minimumRegistrationDate {
                self.registrationDate = self.maximumRegistrationDate
            }
            self.updateDateButtons()
        }))
        
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        
        present(alert, animated: true)
    }
    
    @objc private func endDateButtonTapped() {
        // Show date picker for end date (minimum = day after start)
        let alert = UIAlertController(title: "Select End Date", message: "\n\n\n\n\n\n\n\n\n\n", preferredStyle: .actionSheet)
        
        let datePicker = UIDatePicker()
        datePicker.datePickerMode = .date
        datePicker.preferredDatePickerStyle = .wheels
        datePicker.minimumDate = minimumEndDate
        datePicker.date = endDate
        datePicker.translatesAutoresizingMaskIntoConstraints = false
        datePicker.addTarget(self, action: #selector(endDateChanged), for: .valueChanged)
        
        alert.view.addSubview(datePicker)
        
        NSLayoutConstraint.activate([
            datePicker.leadingAnchor.constraint(equalTo: alert.view.leadingAnchor),
            datePicker.trailingAnchor.constraint(equalTo: alert.view.trailingAnchor),
            datePicker.topAnchor.constraint(equalTo: alert.view.topAnchor, constant: 50),
            datePicker.heightAnchor.constraint(equalToConstant: 216)
        ])
        
        alert.addAction(UIAlertAction(title: "Done", style: .default, handler: { _ in
            self.endDate = datePicker.date
            self.updateDateButtons()
        }))
        
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        
        present(alert, animated: true)
    }
    
    @objc private func startDateChanged() {
        startDate = startDatePicker.date
        endDatePicker.minimumDate = minimumEndDate
        if endDate < minimumEndDate {
            endDate = minimumEndDate
            endDatePicker.date = endDate
        }
        // Clamp registration date: must be >= today and < start date
        if registrationDate >= startDate || registrationDate < minimumRegistrationDate {
            registrationDate = maximumRegistrationDate
        }
        updateDateButtons()
    }
    
    @objc private func endDateChanged() {
        endDate = endDatePicker.date
        updateDateButtons()
    }
    
    @objc private func dismissDatePicker() {
        view.endEditing(true)
    }
    
    private func updateDateButtons() {
        startDateButton.setTitle(dateFormatter.string(from: startDate), for: .normal)
        endDateButton.setTitle(dateFormatter.string(from: endDate), for: .normal)
        registrationDateButton.setTitle(dateFormatter.string(from: registrationDate), for: .normal)
    }
    
    @objc private func registrationDateButtonTapped() {
        // Show date picker for registration date (today <= reg < start date)
        let alert = UIAlertController(title: "Select Registration Deadline", message: "\n\n\n\n\n\n\n\n\n\n", preferredStyle: .actionSheet)
        
        let datePicker = UIDatePicker()
        datePicker.datePickerMode = .date
        datePicker.preferredDatePickerStyle = .wheels
        datePicker.minimumDate = minimumRegistrationDate
        datePicker.maximumDate = maximumRegistrationDate
        let clampedReg = min(max(registrationDate, minimumRegistrationDate), maximumRegistrationDate)
        datePicker.date = clampedReg
        datePicker.translatesAutoresizingMaskIntoConstraints = false
        
        alert.view.addSubview(datePicker)
        
        NSLayoutConstraint.activate([
            datePicker.leadingAnchor.constraint(equalTo: alert.view.leadingAnchor),
            datePicker.trailingAnchor.constraint(equalTo: alert.view.trailingAnchor),
            datePicker.topAnchor.constraint(equalTo: alert.view.topAnchor, constant: 50),
            datePicker.heightAnchor.constraint(equalToConstant: 216)
        ])
        
        alert.addAction(UIAlertAction(title: "Done", style: .default, handler: { _ in
            self.registrationDate = self.calendar.startOfDay(for: datePicker.date)
            self.updateDateButtons()
        }))
        
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        
        present(alert, animated: true)
    }
    
    @objc private func eventTypeButtonTapped(_ sender: UIButton) {
        if sender == onlineButton {
            selectedEventType = Hackathon.HackathonType.online
        } else if sender == onsiteButton {
            selectedEventType = Hackathon.HackathonType.offline
        } else if sender == hybridButton {
            selectedEventType = Hackathon.HackathonType.hybrid
        }
        updateEventTypeButtons()
    }
    
    private func updateEventTypeButtons() {
        let selectedColor = UIColor(red: 0.302, green: 0.345, blue: 0.757, alpha: 1.0)
        let unselectedColor = UIColor(red: 0.118, green: 0.125, blue: 0.216, alpha: 1.0)
        let selectedTextColor = UIColor.white
        let unselectedTextColor = UIColor(white: 0.6, alpha: 1.0)
        
        // Reset all buttons
        [onlineButton, onsiteButton, hybridButton].forEach { button in
            button?.backgroundColor = unselectedColor
            button?.setTitleColor(unselectedTextColor, for: .normal)
        }
        
        guard let eventType = selectedEventType else { return }
        
        // Highlight selected button
        switch eventType {
        case .online:
            onlineButton.backgroundColor = selectedColor
            onlineButton.setTitleColor(selectedTextColor, for: .normal)
        case .offline:
            onsiteButton.backgroundColor = selectedColor
            onsiteButton.setTitleColor(selectedTextColor, for: .normal)
        case .hybrid:
            hybridButton.backgroundColor = selectedColor
            hybridButton.setTitleColor(selectedTextColor, for: .normal)
        }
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
    
    @IBAction func nextButtonTapped(_ sender: UIButton) {
        // Validate form
        guard validateForm() else {
            return
        }
        
        // Save data to draft manager
        let draftManager = HackathonDraftManager.shared
        draftManager.bannerImage = selectedBannerImage
        draftManager.name = nameTextField.text ?? ""
        draftManager.tagline = taglineTextField.text ?? ""
        draftManager.description = descriptionTextView.text ?? ""
        draftManager.startDate = startDate
        draftManager.endDate = endDate
        draftManager.registrationDate = registrationDate
        draftManager.eventType = selectedEventType ?? .online
        
        // Navigate to Step 2 using segue
        performSegue(withIdentifier: "showStep2", sender: self)
    }
    
    private func validateForm() -> Bool {
        // Check required fields
        guard selectedBannerImage != nil else {
            showAlert(title: "Validation Error", message: "Please upload a banner image.")
            return false
        }

        guard let name = nameTextField.text, !name.isEmpty else {
            showAlert(title: "Validation Error", message: "Please enter a hackathon name.")
            return false
        }
        


        guard !descriptionTextView.text.isEmpty,
              descriptionTextView.text != "Write a description" else {
            showAlert(title: "Validation Error", message: "Please enter a description.")
            return false
        }
        
        // Validate dates
        let today = calendar.startOfDay(for: Date())
        let tomorrow = calendar.date(byAdding: .day, value: 1, to: today)!
        let startDay = calendar.startOfDay(for: startDate)
        let endDay = calendar.startOfDay(for: endDate)
        let regDay = calendar.startOfDay(for: registrationDate)
        
        guard startDay >= tomorrow else {
            showAlert(title: "Validation Error", message: "Start date must be at least 1 day ahead of today.")
            return false
        }
        guard endDay > startDay else {
            showAlert(title: "Validation Error", message: "End date must be after start date.")
            return false
        }
        guard regDay >= today else {
            showAlert(title: "Validation Error", message: "Registration deadline cannot be before today.")
            return false
        }
        guard regDay < startDay else {
            showAlert(title: "Validation Error", message: "Registration deadline must be before the start date.")
            return false
        }
        
        // Validate event type selection
        guard selectedEventType != nil else {
            showAlert(title: "Validation Error", message: "Please select a hackathon type (Online, In-person, or Hybrid).")
            return false
        }
        
        return true
    }
    
    private func showAlert(title: String, message: String) {
        let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }
    
    /// Resets all form fields to their initial state (called when user taps close on Hackathon Published)
    @objc private func resetForm() {
        // Clear text fields
        nameTextField.text = ""
        taglineTextField.text = ""
        descriptionTextView.text = "Write a description"
        descriptionTextView.textColor = UIColor(white: 0.6, alpha: 0.8)
        
        // Reset banner
        selectedBannerImage = nil
        resetBannerButton()
        
        // Reset dates to defaults
        initializeDefaultDates()
        startDatePicker.date = startDate
        endDatePicker.date = endDate
        startDatePicker.minimumDate = minimumStartDate
        endDatePicker.minimumDate = minimumEndDate
        updateDateButtons()
        
        // Reset event type
        selectedEventType = nil
        updateEventTypeButtons()
    }
    
    private func resetBannerButton() {
        bannerUploadButton.setImage(nil, for: .normal)
        bannerUploadButton.setTitle("", for: .normal)
        bannerUploadButton.configuration = nil
        bannerUploadButton.subviews.forEach { subview in
            if subview is UIImageView && subview.tag == 999 {
                subview.removeFromSuperview()
            }
        }
        var config = UIButton.Configuration.plain()
        config.title = "  Upload Banner Image"
        config.image = UIImage(systemName: "photo.badge.plus")
        config.preferredSymbolConfigurationForImage = UIImage.SymbolConfiguration(scale: .large)
        config.baseForegroundColor = UIColor(white: 0.6, alpha: 0.8)
        bannerUploadButton.configuration = config
    }
    
    // MARK: - Modal Dismissal
    @objc private func cancelCreateHackathon() {
        HackathonDraftManager.shared.clear()
        navigationController?.dismiss(animated: true)
    }
    
    // MARK: - Deinit
    deinit {
        NotificationCenter.default.removeObserver(self)
    }
}

// MARK: - UITextFieldDelegate
extension CreateHackathonViewController: UITextFieldDelegate {
    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        if textField == nameTextField {
            taglineTextField.becomeFirstResponder()
        } else if textField == taglineTextField {
            descriptionTextView.becomeFirstResponder()
        }
        return true
    }
    
    func textField(_ textField: UITextField, shouldChangeCharactersIn range: NSRange, replacementString string: String) -> Bool {
        let currentText = textField.text ?? ""
        guard let stringRange = Range(range, in: currentText) else { return false }
        let updatedText = currentText.replacingCharacters(in: stringRange, with: string)
        
        // Limit name to 50 characters
        if textField == nameTextField {
            return updatedText.count <= 50
        }
        
        // Limit tagline to 80 characters
        if textField == taglineTextField {
            return updatedText.count <= 80
        }
        
        return true
    }
}

// MARK: - UITextViewDelegate
extension CreateHackathonViewController: UITextViewDelegate {
    func textViewDidBeginEditing(_ textView: UITextView) {
        if textView.text == "Write a description" {
            textView.text = ""
            textView.textColor = .white
        }
    }
    
    func textViewDidChange(_ textView: UITextView) {
        updateDescriptionHeight()
    }
    
    func textViewDidEndEditing(_ textView: UITextView) {
        if textView.text.isEmpty {
            textView.text = "Write a description"
            textView.textColor = UIColor(white: 0.6, alpha: 0.8)
        }
    }
    
    func textView(_ textView: UITextView, shouldChangeTextIn range: NSRange, replacementText text: String) -> Bool {
        let currentText = textView.text ?? ""
        guard let stringRange = Range(range, in: currentText) else { return false }
        let updatedText = currentText.replacingCharacters(in: stringRange, with: text)
        
        // Limit description to 500 characters
        return updatedText.count <= 500
    }
}

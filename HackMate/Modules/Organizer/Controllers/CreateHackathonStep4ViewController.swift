//
//  CreateHackathonStep4ViewController.swift
//  HackMate
//
//  Created by Ketan Sharma on 24/11/25.
//

import UIKit

class CreateHackathonStep4ViewController: UIViewController {
    
    // MARK: - Outlets
    @IBOutlet weak var scrollView: UIScrollView!
    @IBOutlet weak var contentView: UIView!
    
    // Hackathon Info Section
    @IBOutlet weak var hackathonInfoContainer: UIView!
    @IBOutlet weak var bannerImageView: UIImageView!
    @IBOutlet weak var hackathonNameLabel: UILabel!
    @IBOutlet weak var taglineLabel: UILabel!
    @IBOutlet weak var descriptionLabel: UILabel!
    @IBOutlet weak var tagsContainerView: UIView!
    
    // Event Details Section
    @IBOutlet weak var eventDetailsContainer: UIView!
    @IBOutlet weak var startDateLabel: UILabel!
    @IBOutlet weak var endDateLabel: UILabel!
    @IBOutlet weak var modeLabel: UILabel!
    @IBOutlet weak var locationLabel: UILabel!
    @IBOutlet weak var locationContainer: UIView!
    
    // Eligibility & Teams Section
    @IBOutlet weak var eligibilityContainer: UIView!
    @IBOutlet weak var eligibilityLabel: UILabel!
    @IBOutlet weak var teamSizeLabel: UILabel!
    
    // Rules Section
    @IBOutlet weak var rulesContainer: UIView!
    @IBOutlet weak var rulesStackView: UIStackView!
    
    // Prizes Section
    @IBOutlet weak var prizesContainer: UIView!
    @IBOutlet weak var prizesStackView: UIStackView!
    
    // Bottom Buttons
    @IBOutlet weak var publishButton: UIButton!
    
    // MARK: - Properties
    private let draftManager = HackathonDraftManager.shared
    private var isPublishing = false
    private lazy var publishActivityIndicator: UIActivityIndicatorView = {
        let indicator = UIActivityIndicatorView(style: .medium)
        indicator.color = .white
        indicator.hidesWhenStopped = true
        indicator.translatesAutoresizingMaskIntoConstraints = false
        return indicator
    }()
    private let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMMM d, yyyy"
        return formatter
    }()
    
    // MARK: - Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        populateData()
        setupButtons()
    }
    
    
    // MARK: - Setup
    private func setupUI() {
        view.backgroundColor = UIColor(red: 0.070, green: 0.070, blue: 0.129, alpha: 1.0)
        
        // Configure navigation bar
        navigationController?.navigationBar.tintColor = .white
        navigationController?.navigationBar.titleTextAttributes = [
            .foregroundColor: UIColor.white
        ]
        
        // Style containers
        let containers = [hackathonInfoContainer, eventDetailsContainer, eligibilityContainer, rulesContainer, prizesContainer]
        containers.compactMap { $0 }.forEach { container in
            container.backgroundColor = UIColor(red: 0.118, green: 0.125, blue: 0.216, alpha: 1.0)
            container.layer.cornerRadius = 12
            container.clipsToBounds = true
        }
        
        // Style banner image
        bannerImageView?.layer.cornerRadius = 12
        bannerImageView?.clipsToBounds = true
        bannerImageView?.contentMode = .scaleAspectFill
    }
    
    private func setupButtons() {
        publishButton.addTarget(self, action: #selector(publishTapped), for: .touchUpInside)
    }
    
    // MARK: - Data Population
    private func populateData() {
        // Hackathon Info Section
        if let banner = draftManager.bannerImage {
            bannerImageView?.image = banner
            bannerImageView?.isHidden = false
        } else {
            bannerImageView?.isHidden = true
        }
        
        hackathonNameLabel?.text = draftManager.name
        taglineLabel?.text = draftManager.tagline
        descriptionLabel?.text = draftManager.description
        
        // Hackathon Tags
        populateTags()
        
        // Event Details Section
        startDateLabel?.text = dateFormatter.string(from: draftManager.startDate)
        endDateLabel?.text = dateFormatter.string(from: draftManager.endDate)
        modeLabel?.text = draftManager.eventType.rawValue
        
        // Hide location if online
        if draftManager.eventType == .online || draftManager.location.isEmpty {
            locationContainer?.isHidden = true
        } else {
            locationContainer?.isHidden = false
            locationLabel?.text = draftManager.location
        }
        
        // Eligibility & Teams Section
        eligibilityLabel?.text = draftManager.eligibility
        teamSizeLabel?.text = "Team Size: " + draftManager.getTeamSizeString()
        
        // Rules Section
        populateRules()
        
        // Prizes Section
        populatePrizes()
    }
    
    private func populateRules() {
        rulesStackView?.arrangedSubviews.forEach { $0.removeFromSuperview() }
        
        let rulesArray = draftManager.getRulesArray()
        
        if rulesArray.isEmpty {
            rulesContainer?.isHidden = true
            return
        }
        
        rulesContainer?.isHidden = false

        let bulletParagraph = NSMutableParagraphStyle()
        bulletParagraph.alignment = .justified
        bulletParagraph.headIndent = 14
        bulletParagraph.firstLineHeadIndent = 0

        for (index, rule) in rulesArray.enumerated() {
            let label = UILabel()
            label.numberOfLines = 0
            label.attributedText = NSAttributedString(
                string: "\(index + 1)) \(rule)",
                attributes: [
                    .font: UIFont.systemFont(ofSize: 15),
                    .foregroundColor: UIColor(white: 0.9, alpha: 1.0),
                    .paragraphStyle: bulletParagraph
                ]
            )
            rulesStackView?.addArrangedSubview(label)
        }
    }
    
    private func populateTags() {
        guard let tagsContainer = tagsContainerView else { return }
        
        // Clear any previously added chips view
        tagsContainer.subviews.forEach { $0.removeFromSuperview() }
        
        let categories = Array(draftManager.hackathonCategories).sorted()
        
        if categories.isEmpty {
            tagsContainer.isHidden = true
            return
        }
        
        tagsContainer.isHidden = false
        
        // Use CategoryChipsView — it measures its own width in layoutSubviews
        // so text is never truncated regardless of when layout runs.
        let chipsView = CategoryChipsView()
        chipsView.translatesAutoresizingMaskIntoConstraints = false
        chipsView.categories = categories
        tagsContainer.addSubview(chipsView)
        
        NSLayoutConstraint.activate([
            chipsView.topAnchor.constraint(equalTo: tagsContainer.topAnchor),
            chipsView.leadingAnchor.constraint(equalTo: tagsContainer.leadingAnchor),
            chipsView.trailingAnchor.constraint(equalTo: tagsContainer.trailingAnchor),
            chipsView.bottomAnchor.constraint(equalTo: tagsContainer.bottomAnchor)
        ])
    }
    
    private func populatePrizes() {
        // Clear existing prizes
        prizesStackView?.arrangedSubviews.forEach { $0.removeFromSuperview() }
        
        if draftManager.prizes.isEmpty {
            prizesContainer?.isHidden = true
            return
        }
        
        prizesContainer?.isHidden = false
        
        let prizeNames = ["First Prize", "Second Prize", "Third Prize"]
        
        for (index, prize) in draftManager.prizes.prefix(3).enumerated() {
            let prizeView = createPrizeView(
                title: prizeNames[index],
                image: prize.image,
                description: prize.description
            )
            prizesStackView?.addArrangedSubview(prizeView)
        }
    }
    
    private func createPrizeView(title: String, image: UIImage?, description: String) -> UIView {
        let containerView = UIView()
        containerView.translatesAutoresizingMaskIntoConstraints = false
        
        // Title Label
        let titleLabel = UILabel()
        titleLabel.text = title
        titleLabel.font = UIFont.boldSystemFont(ofSize: 16)
        titleLabel.textColor = UIColor(red: 0.302, green: 0.345, blue: 0.757, alpha: 1.0)
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        containerView.addSubview(titleLabel)
        
        // Prize Image (if available)
        if let prizeImage = image {
            let imageView = UIImageView(image: prizeImage)
            imageView.contentMode = .scaleAspectFill
            imageView.layer.cornerRadius = 8
            imageView.clipsToBounds = true
            imageView.translatesAutoresizingMaskIntoConstraints = false
            containerView.addSubview(imageView)
            
            NSLayoutConstraint.activate([
                imageView.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 8),
                imageView.leadingAnchor.constraint(equalTo: containerView.leadingAnchor),
                imageView.trailingAnchor.constraint(equalTo: containerView.trailingAnchor),
                imageView.heightAnchor.constraint(equalToConstant: 120)
            ])
            
            // Description Label
            let descLabel = UILabel()
            descLabel.text = description
            descLabel.font = UIFont.systemFont(ofSize: 15)
            descLabel.textColor = UIColor(white: 0.9, alpha: 1.0)
            descLabel.numberOfLines = 0
            descLabel.translatesAutoresizingMaskIntoConstraints = false
            containerView.addSubview(descLabel)
            
            NSLayoutConstraint.activate([
                descLabel.topAnchor.constraint(equalTo: imageView.bottomAnchor, constant: 8),
                descLabel.leadingAnchor.constraint(equalTo: containerView.leadingAnchor),
                descLabel.trailingAnchor.constraint(equalTo: containerView.trailingAnchor),
                descLabel.bottomAnchor.constraint(equalTo: containerView.bottomAnchor)
            ])
        } else {
            // Description only
            let descLabel = UILabel()
            descLabel.text = description
            descLabel.font = UIFont.systemFont(ofSize: 15)
            descLabel.textColor = UIColor(white: 0.9, alpha: 1.0)
            descLabel.numberOfLines = 0
            descLabel.translatesAutoresizingMaskIntoConstraints = false
            containerView.addSubview(descLabel)
            
            NSLayoutConstraint.activate([
                descLabel.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 8),
                descLabel.leadingAnchor.constraint(equalTo: containerView.leadingAnchor),
                descLabel.trailingAnchor.constraint(equalTo: containerView.trailingAnchor),
                descLabel.bottomAnchor.constraint(equalTo: containerView.bottomAnchor)
            ])
        }
        
        NSLayoutConstraint.activate([
            titleLabel.topAnchor.constraint(equalTo: containerView.topAnchor),
            titleLabel.leadingAnchor.constraint(equalTo: containerView.leadingAnchor),
            titleLabel.trailingAnchor.constraint(equalTo: containerView.trailingAnchor)
        ])
        
        return containerView
    }
    
    // MARK: - Actions
    @objc private func publishTapped() {
        guard !isPublishing else { return }
        isPublishing = true
        let originalTitle = publishButton.title(for: .normal)
        publishButton.setTitle("Publishing...", for: .normal)
        publishButton.isEnabled = false
        
        // Add and show activity indicator
        publishButton.addSubview(publishActivityIndicator)
        NSLayoutConstraint.activate([
            publishActivityIndicator.centerXAnchor.constraint(equalTo: publishButton.centerXAnchor),
            publishActivityIndicator.centerYAnchor.constraint(equalTo: publishButton.centerYAnchor)
        ])
        publishActivityIndicator.startAnimating()
        
        Task {
            do {
                let hackathon = await HackathonDraftManager.shared.buildHackathon()
                try await HackathonDataModel.shared.addHackathonInSupabase(hackathon)
                HackathonDraftManager.shared.clear()
                await MainActor.run {
                    performSegue(withIdentifier: "showPublished", sender: hackathon)
                }
            } catch {
                await MainActor.run {
                    publishActivityIndicator.stopAnimating()
                    publishActivityIndicator.removeFromSuperview()
                    isPublishing = false
                    publishButton.setTitle(originalTitle, for: .normal)
                    publishButton.isEnabled = true
                    let alert = UIAlertController(title: "Error", message: error.localizedDescription, preferredStyle: .alert)
                    alert.addAction(UIAlertAction(title: "OK", style: .default))
                    present(alert, animated: true)
                }
            }
        }
    }
    
    // MARK: - Navigation
    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        if segue.identifier == "showPublished" {
            if let publishedVC = segue.destination as? HackathonPublishedViewController,
               let hackathon = sender as? Hackathon {
                publishedVC.hackathon = hackathon
            }
        }
    }
}

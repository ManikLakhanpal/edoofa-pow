//
//  UpcomingHackathonCell.swift
//  HackMate
//
//  Created by Ankit Bansal on 21/11/25.
//

import UIKit

class UpcomingHackathonCell: UITableViewCell {
    
    // MARK: - Outlets
    @IBOutlet weak var containerView: UIView!
    @IBOutlet weak var thumbnailImageView: UIImageView!
    @IBOutlet weak var titleLabel: UILabel!
    @IBOutlet weak var dateLabel: UILabel!
    @IBOutlet weak var teamSizeLabel: UILabel!
    @IBOutlet weak var registrationDeadlineLabel: UILabel!
    @IBOutlet weak var chevronImageView: UIImageView!
    
    // New outlets for enhanced information
    private var statusBadge: UIView!
    private var statusLabel: UILabel!
    private var deadlineLabel: UILabel!
    private var taglineLabel: UILabel!
    private var tagsContainerView: UIView!
    
    // MARK: - Lifecycle
    override func awakeFromNib() {
        super.awakeFromNib()
        setupUI()
    }
    
    override func prepareForReuse() {
        super.prepareForReuse()
        thumbnailImageView.image = nil
        titleLabel.text = nil
        dateLabel.text = nil
        teamSizeLabel.text = nil
        registrationDeadlineLabel.text = nil
        tagsContainerView?.subviews.forEach { $0.removeFromSuperview() }
    }
    
    override func setSelected(_ selected: Bool, animated: Bool) {
        super.setSelected(selected, animated: animated)
        // No selection style needed
    }
    
    // MARK: - Setup
    private func setupUI() {
        backgroundColor = .clear
        selectionStyle = .none
        
        // Container
        containerView.layer.cornerRadius = 12
        containerView.layer.masksToBounds = true
        containerView.backgroundColor = UIColor(red: 0.103, green: 0.110, blue: 0.194, alpha: 1.0)
        
        // Thumbnail
        thumbnailImageView.contentMode = .scaleAspectFill
        thumbnailImageView.layer.cornerRadius = 8
        thumbnailImageView.layer.masksToBounds = true
        
        // Title
        titleLabel.font = UIFont.boldSystemFont(ofSize: 16)
        titleLabel.textColor = .white
        titleLabel.numberOfLines = 2
        
        // Date
        dateLabel.font = UIFont.systemFont(ofSize: 13)
        dateLabel.textColor = UIColor(red: 0.6, green: 0.6, blue: 0.6, alpha: 1.0)
        
        // Team Size
        teamSizeLabel.font = UIFont.systemFont(ofSize: 13)
        teamSizeLabel.textColor = UIColor(red: 0.6, green: 0.6, blue: 0.6, alpha: 1.0)
        
        // Registration Deadline
        registrationDeadlineLabel.font = UIFont.systemFont(ofSize: 13)
        registrationDeadlineLabel.textColor = UIColor(red: 1.0, green: 0.76, blue: 0.03, alpha: 1.0)
        
        // Chevron
        chevronImageView.tintColor = UIColor(red: 0.6, green: 0.6, blue: 0.6, alpha: 1.0)
        chevronImageView.contentMode = .scaleAspectFit
        
        // Setup new UI elements
        setupStatusBadge()
        setupDeadlineLabel()
        setupTaglineLabel()
        setupTagsContainer()
        
        // Bring status badge to front so it's visible on top of thumbnail
        containerView.bringSubviewToFront(statusBadge)
    }
    
    private func setupTaglineLabel() {
        taglineLabel = UILabel()
        taglineLabel.font = UIFont.systemFont(ofSize: 12)
        taglineLabel.textColor = UIColor(red: 0.5, green: 0.5, blue: 0.5, alpha: 1.0)
        taglineLabel.numberOfLines = 1
        taglineLabel.translatesAutoresizingMaskIntoConstraints = false
        containerView.addSubview(taglineLabel)
        
        NSLayoutConstraint.activate([
            taglineLabel.leadingAnchor.constraint(equalTo: thumbnailImageView.trailingAnchor, constant: 12),
            taglineLabel.trailingAnchor.constraint(equalTo: chevronImageView.leadingAnchor, constant: -8),
            taglineLabel.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 4)
        ])
    }
    
    private func setupStatusBadge() {
        statusBadge = UIView()
        statusBadge.layer.cornerRadius = 10
        statusBadge.translatesAutoresizingMaskIntoConstraints = false
        containerView.addSubview(statusBadge)
        
        statusLabel = UILabel()
        statusLabel.font = UIFont.systemFont(ofSize: 10, weight: .semibold)
        statusLabel.textColor = .white
        statusLabel.translatesAutoresizingMaskIntoConstraints = false
        statusBadge.addSubview(statusLabel)
        
        NSLayoutConstraint.activate([
            statusBadge.topAnchor.constraint(equalTo: thumbnailImageView.topAnchor, constant: -8),
            statusBadge.leadingAnchor.constraint(equalTo: thumbnailImageView.leadingAnchor, constant: -8),
            statusBadge.heightAnchor.constraint(equalToConstant: 24),
            
            statusLabel.leadingAnchor.constraint(equalTo: statusBadge.leadingAnchor, constant: 8),
            statusLabel.trailingAnchor.constraint(equalTo: statusBadge.trailingAnchor, constant: -8),
            statusLabel.topAnchor.constraint(equalTo: statusBadge.topAnchor),
            statusLabel.bottomAnchor.constraint(equalTo: statusBadge.bottomAnchor)
        ])
    }
    
    private func setupDeadlineLabel() {
        deadlineLabel = UILabel()
        deadlineLabel.font = UIFont.systemFont(ofSize: 11)
        deadlineLabel.textColor = UIColor(red: 1.0, green: 0.76, blue: 0.03, alpha: 1.0)
        deadlineLabel.translatesAutoresizingMaskIntoConstraints = false
        containerView.addSubview(deadlineLabel)
        
        NSLayoutConstraint.activate([
            deadlineLabel.leadingAnchor.constraint(equalTo: thumbnailImageView.trailingAnchor, constant: 12),
            deadlineLabel.topAnchor.constraint(equalTo: dateLabel.bottomAnchor, constant: 4)
        ])
    }
    
    // MARK: - Configuration
    func configure(with hackathon: Hackathon, isRegistered: Bool = false) {
        titleLabel.text = hackathon.name
        
        // Format date
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "MMM d"
        let startDate = dateFormatter.string(from: hackathon.dates.start)
        let endDate = dateFormatter.string(from: hackathon.dates.end)
        dateLabel.text = "\(startDate)–\(endDate) • \(hackathon.type.rawValue)"
        
        thumbnailImageView.loadHackathonBanner(from: hackathon.bannerImage)
        
        // Badge: for upcoming open-reg hackathons, show registered/closingSoon/open badge
        let status: RegistrationStatus = isRegistered ? .registered : hackathon.registrationStatus
        statusBadge.backgroundColor = status.badgeColor
        statusLabel.text = status.text
        
        // Hide tagline to prevent overlap with storyboard labels
        taglineLabel.isHidden = true
        
        // Set team size
        if hackathon.teamSize == 1 {
            teamSizeLabel.text = "Team size: Solo"
        } else {
            teamSizeLabel.text = "Team size: 1-\(hackathon.teamSize)"
        }
        
        // Always show registration deadline for upcoming hackathons - it's a key decision driver
        if let deadlineText = hackathon.deadlineText {
            registrationDeadlineLabel.text = deadlineText
            registrationDeadlineLabel.isHidden = false
            // Color-code urgency: closing soon = amber, otherwise green tint
            if status == .closingSoon {
                registrationDeadlineLabel.textColor = UIColor(red: 1.0, green: 0.76, blue: 0.03, alpha: 1.0)
            } else {
                registrationDeadlineLabel.textColor = UIColor(red: 0.30, green: 0.80, blue: 0.50, alpha: 1.0)
            }
        } else {
            registrationDeadlineLabel.isHidden = true
        }
        
        // Hide the programmatic deadline label (duplicate)
        deadlineLabel.isHidden = true
        
        // Configure category tags
        populateTags(categories: hackathon.categories)
    }

    
    private func setupTagsContainer() {
        tagsContainerView = UIView()
        tagsContainerView.translatesAutoresizingMaskIntoConstraints = false
        containerView.addSubview(tagsContainerView)
        
        NSLayoutConstraint.activate([
            tagsContainerView.leadingAnchor.constraint(equalTo: thumbnailImageView.trailingAnchor, constant: 12),
            tagsContainerView.trailingAnchor.constraint(lessThanOrEqualTo: chevronImageView.leadingAnchor, constant: -8),
            tagsContainerView.bottomAnchor.constraint(equalTo: containerView.bottomAnchor, constant: -12),
            tagsContainerView.heightAnchor.constraint(equalToConstant: 22)
        ])
    }
    
    private func populateTags(categories: [String]?) {
        tagsContainerView?.subviews.forEach { $0.removeFromSuperview() }
        
        guard let categories = categories, !categories.isEmpty else {
            tagsContainerView?.isHidden = true
            return
        }
        
        tagsContainerView?.isHidden = false
        
        var currentX: CGFloat = 0
        let tagHeight: CGFloat = 22
        let spacing: CGFloat = 4
        
        for category in categories.prefix(2) {
            let tagView = createTagPill(title: category)
            tagsContainerView?.addSubview(tagView)
            
            let titleWidth = (category as NSString).size(withAttributes: [
                .font: UIFont.systemFont(ofSize: 10, weight: .semibold)
            ]).width
            let tagWidth = ceil(titleWidth) + 14
            
            tagView.frame = CGRect(x: currentX, y: 0, width: tagWidth, height: tagHeight)
            currentX += tagWidth + spacing
        }
        
        if categories.count > 2 {
            let moreLabel = UILabel()
            moreLabel.text = "+\(categories.count - 2)"
            moreLabel.font = UIFont.systemFont(ofSize: 10, weight: .medium)
            moreLabel.textColor = UIColor(red: 0.502, green: 0.545, blue: 0.957, alpha: 1.0)
            moreLabel.frame = CGRect(x: currentX, y: 0, width: 24, height: tagHeight)
            tagsContainerView?.addSubview(moreLabel)
        }
    }
    
    private func createTagPill(title: String) -> UIView {
        let pill = UIView()
        pill.backgroundColor = UIColor(red: 0.302, green: 0.345, blue: 0.757, alpha: 0.2)
        pill.layer.cornerRadius = 11
        pill.layer.borderWidth = 1
        pill.layer.borderColor = UIColor(red: 0.302, green: 0.345, blue: 0.757, alpha: 0.4).cgColor
        pill.clipsToBounds = true
        
        let label = UILabel()
        label.text = title
        label.font = UIFont.systemFont(ofSize: 10, weight: .semibold)
        label.textColor = UIColor(red: 0.502, green: 0.545, blue: 0.957, alpha: 1.0)
        label.textAlignment = .center
        label.lineBreakMode = .byClipping
        label.translatesAutoresizingMaskIntoConstraints = false
        pill.addSubview(label)
        
        NSLayoutConstraint.activate([
            label.leadingAnchor.constraint(equalTo: pill.leadingAnchor, constant: 7),
            label.trailingAnchor.constraint(equalTo: pill.trailingAnchor, constant: -7),
            label.topAnchor.constraint(equalTo: pill.topAnchor),
            label.bottomAnchor.constraint(equalTo: pill.bottomAnchor)
        ])
        
        return pill
    }
}

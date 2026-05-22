//
//  TrendingHackathonCell.swift
//  HackMate
//
//  Created by Ankit Bansal on 21/11/25.
//

import UIKit

class TrendingHackathonCell: UICollectionViewCell {
    
    // MARK: - Outlets
    @IBOutlet weak var containerView: UIView!
    @IBOutlet weak var bannerImageView: UIImageView!
    @IBOutlet weak var trendingBadge: UIView!
    @IBOutlet weak var trendingLabel: UILabel!
    @IBOutlet weak var titleLabel: UILabel!
    @IBOutlet weak var dateLabel: UILabel!
    @IBOutlet weak var viewDetailsButton: UIButton!
    
    // New outlets for enhanced information
    private var statusBadge: UIView!
    private var statusLabel: UILabel!
    private var deadlineLabel: UILabel!
    private var seatsLabel: UILabel!
    private var locationLabel: UILabel!
    private var locationIcon: UIImageView!
    private var tagsContainerView: UIView!
    private var liveDot: UIView!
    
    // MARK: - Properties
    var onViewDetailsTapped: (() -> Void)?
    
    // MARK: - Lifecycle
    override func awakeFromNib() {
        super.awakeFromNib()
        setupUI()
    }
    
    override func prepareForReuse() {
        super.prepareForReuse()
        bannerImageView.image = nil
        titleLabel.text = nil
        dateLabel.text = nil
        onViewDetailsTapped = nil
        tagsContainerView?.subviews.forEach { $0.removeFromSuperview() }
        liveDot?.layer.removeAllAnimations()
    }
    
    // MARK: - Setup
    private func setupUI() {
        // Container
        containerView.layer.cornerRadius = 16
        containerView.layer.masksToBounds = true
        containerView.backgroundColor = UIColor(red: 0.103, green: 0.110, blue: 0.194, alpha: 1.0)
        
        // Banner Image
        bannerImageView.contentMode = .scaleAspectFill
        bannerImageView.layer.cornerRadius = 12
        bannerImageView.layer.masksToBounds = true
        
        // Trending Badge
        trendingBadge.layer.cornerRadius = 12
        trendingBadge.backgroundColor = UIColor(red: 0.357, green: 0.388, blue: 0.917, alpha: 1.0)
        
        trendingLabel.font = UIFont.systemFont(ofSize: 11, weight: .semibold)
        trendingLabel.textColor = .white
        trendingLabel.text = "Featured"
        
        // Title
        titleLabel.font = UIFont.boldSystemFont(ofSize: 18)
        titleLabel.textColor = .white
        titleLabel.numberOfLines = 2
        
        // Date
        dateLabel.font = UIFont.systemFont(ofSize: 13)
        dateLabel.textColor = UIColor(red: 0.6, green: 0.6, blue: 0.6, alpha: 1.0)
        
        // Button
        viewDetailsButton.setTitle("View Details", for: .normal)
        viewDetailsButton.titleLabel?.font = UIFont.systemFont(ofSize: 14, weight: .semibold)
        viewDetailsButton.setTitleColor(UIColor(red: 0.357, green: 0.388, blue: 0.917, alpha: 1.0), for: .normal)
        viewDetailsButton.addTarget(self, action: #selector(viewDetailsTapped), for: .touchUpInside)
        
        // Setup new UI elements
        setupStatusBadge()
        setupDeadlineLabel()
        setupSeatsLabel()
        setupLocationViews()
        setupTagsContainer()
        setupLiveBadge()
    }
    
    private func setupLiveBadge() {
        // Override the storyboard badge to show "Live Now" with animated dot
        trendingLabel.text = "Live Now"
        trendingBadge.backgroundColor = UIColor(red: 0.18, green: 0.70, blue: 0.42, alpha: 1.0)
        
        // Deactivate the storyboard's leading constraint on trendingLabel so we can
        // re-pin it relative to the live dot without a conflict.
        trendingBadge.constraints.forEach { constraint in
            if constraint.firstItem === trendingLabel && constraint.firstAttribute == .leading {
                constraint.isActive = false
            }
        }
        
        // Add a pulsing dot to the left of the label
        liveDot = UIView()
        liveDot.backgroundColor = .white
        liveDot.layer.cornerRadius = 4
        liveDot.translatesAutoresizingMaskIntoConstraints = false
        trendingBadge.addSubview(liveDot)
        trendingBadge.bringSubviewToFront(trendingLabel)
        
        NSLayoutConstraint.activate([
            liveDot.widthAnchor.constraint(equalToConstant: 8),
            liveDot.heightAnchor.constraint(equalToConstant: 8),
            liveDot.centerYAnchor.constraint(equalTo: trendingBadge.centerYAnchor),
            liveDot.leadingAnchor.constraint(equalTo: trendingBadge.leadingAnchor, constant: 10),
            trendingLabel.leadingAnchor.constraint(equalTo: liveDot.trailingAnchor, constant: 6)
        ])
        
        startPulseAnimation()
    }
    
    private func startPulseAnimation() {
        let pulse = CABasicAnimation(keyPath: "opacity")
        pulse.fromValue = 1.0
        pulse.toValue = 0.2
        pulse.duration = 0.9
        pulse.autoreverses = true
        pulse.repeatCount = .infinity
        liveDot?.layer.add(pulse, forKey: "livePulse")
    }
    
    private func setupStatusBadge() {
        statusBadge = UIView()
        statusBadge.layer.cornerRadius = 12
        statusBadge.translatesAutoresizingMaskIntoConstraints = false
        containerView.addSubview(statusBadge)
        
        statusLabel = UILabel()
        statusLabel.font = UIFont.systemFont(ofSize: 11, weight: .semibold)
        statusLabel.textColor = .white
        statusLabel.translatesAutoresizingMaskIntoConstraints = false
        statusBadge.addSubview(statusLabel)
        
        NSLayoutConstraint.activate([
            statusBadge.topAnchor.constraint(equalTo: containerView.topAnchor, constant: 24),
            statusBadge.trailingAnchor.constraint(equalTo: containerView.trailingAnchor, constant: -24),
            statusBadge.heightAnchor.constraint(equalToConstant: 28),
            
            statusLabel.leadingAnchor.constraint(equalTo: statusBadge.leadingAnchor, constant: 10),
            statusLabel.trailingAnchor.constraint(equalTo: statusBadge.trailingAnchor, constant: -10),
            statusLabel.topAnchor.constraint(equalTo: statusBadge.topAnchor),
            statusLabel.bottomAnchor.constraint(equalTo: statusBadge.bottomAnchor)
        ])
    }
    
    private func setupDeadlineLabel() {
        deadlineLabel = UILabel()
        deadlineLabel.font = UIFont.systemFont(ofSize: 12)
        deadlineLabel.textColor = UIColor(red: 1.0, green: 0.76, blue: 0.03, alpha: 1.0)
        deadlineLabel.translatesAutoresizingMaskIntoConstraints = false
        containerView.addSubview(deadlineLabel)
        
        NSLayoutConstraint.activate([
            deadlineLabel.leadingAnchor.constraint(equalTo: containerView.leadingAnchor, constant: 16),
            deadlineLabel.topAnchor.constraint(equalTo: dateLabel.bottomAnchor, constant: 6)
        ])
    }
    
    private func setupSeatsLabel() {
        seatsLabel = UILabel()
        seatsLabel.font = UIFont.systemFont(ofSize: 12, weight: .medium)
        seatsLabel.textColor = UIColor(red: 0.6, green: 0.6, blue: 0.6, alpha: 1.0)
        seatsLabel.translatesAutoresizingMaskIntoConstraints = false
        containerView.addSubview(seatsLabel)
        
        NSLayoutConstraint.activate([
            seatsLabel.leadingAnchor.constraint(equalTo: containerView.leadingAnchor, constant: 16),
            seatsLabel.bottomAnchor.constraint(equalTo: viewDetailsButton.topAnchor, constant: -12)
        ])
    }
    
    private func setupLocationViews() {
        locationIcon = UIImageView()
        locationIcon.contentMode = .scaleAspectFit
        locationIcon.tintColor = UIColor(red: 0.6, green: 0.6, blue: 0.6, alpha: 1.0)
        locationIcon.image = UIImage(systemName: "mappin.circle.fill")
        locationIcon.translatesAutoresizingMaskIntoConstraints = false
        containerView.addSubview(locationIcon)
        
        locationLabel = UILabel()
        locationLabel.font = UIFont.systemFont(ofSize: 12)
        locationLabel.textColor = UIColor(red: 0.6, green: 0.6, blue: 0.6, alpha: 1.0)
        locationLabel.translatesAutoresizingMaskIntoConstraints = false
        containerView.addSubview(locationLabel)
        
        NSLayoutConstraint.activate([
            locationIcon.leadingAnchor.constraint(equalTo: dateLabel.trailingAnchor, constant: 12),
            locationIcon.centerYAnchor.constraint(equalTo: dateLabel.centerYAnchor),
            locationIcon.widthAnchor.constraint(equalToConstant: 16),
            locationIcon.heightAnchor.constraint(equalToConstant: 16),
            
            locationLabel.leadingAnchor.constraint(equalTo: locationIcon.trailingAnchor, constant: 4),
            locationLabel.centerYAnchor.constraint(equalTo: dateLabel.centerYAnchor),
            locationLabel.trailingAnchor.constraint(lessThanOrEqualTo: viewDetailsButton.leadingAnchor, constant: -12)
        ])
    }
    
    private func setupTagsContainer() {
        tagsContainerView = UIView()
        tagsContainerView.translatesAutoresizingMaskIntoConstraints = false
        tagsContainerView.clipsToBounds = false
        containerView.addSubview(tagsContainerView)
        
        NSLayoutConstraint.activate([
            tagsContainerView.leadingAnchor.constraint(equalTo: containerView.leadingAnchor, constant: 16),
            tagsContainerView.trailingAnchor.constraint(lessThanOrEqualTo: containerView.trailingAnchor, constant: -16),
            tagsContainerView.topAnchor.constraint(equalTo: dateLabel.bottomAnchor, constant: 8),
            tagsContainerView.heightAnchor.constraint(equalToConstant: 22)
        ])
    }
    
    // MARK: - Actions
    @objc private func viewDetailsTapped() {
        onViewDetailsTapped?()
    }
    
    // MARK: - Configuration
    func configure(with hackathon: Hackathon, isRegistered: Bool = false, onViewDetails: @escaping () -> Void) {
        titleLabel.text = hackathon.name
        
        // Format date
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "MMM d"
        let startDate = dateFormatter.string(from: hackathon.dates.start)
        let endDate = dateFormatter.string(from: hackathon.dates.end)
        dateLabel.text = "\(startDate) – \(endDate) • \(hackathon.type.rawValue)"
        
        bannerImageView.loadHackathonBanner(from: hackathon.bannerImage)
        
        // For ongoing hackathons, show registration status badge (registered/closed/full)
        let status: RegistrationStatus = isRegistered ? .registered : hackathon.registrationStatus
        statusBadge.backgroundColor = status.badgeColor
        statusLabel.text = status.text
        
        // Restart live pulse animation (cleared on reuse)
        startPulseAnimation()
        
        // Hide deadline and seats labels to avoid overlap with tags
        deadlineLabel.isHidden = true
        seatsLabel.isHidden = true
        
        // Configure location (only show for offline/hybrid)
        if let location = hackathon.location, (hackathon.type == .offline || hackathon.type == .hybrid) {
            locationLabel.text = location
            locationIcon.isHidden = false
            locationLabel.isHidden = false
        } else {
            locationIcon.isHidden = true
            locationLabel.isHidden = true
        }
        
        // For ongoing hackathons: registered users see "View Team", others see "View Details"
        // Registration is always closed for this section
        if isRegistered {
            viewDetailsButton.setTitle("View Team", for: .normal)
            viewDetailsButton.setTitleColor(UIColor(red: 0.0, green: 0.72, blue: 0.67, alpha: 1.0), for: .normal)
            viewDetailsButton.layer.borderColor = UIColor(red: 0.0, green: 0.72, blue: 0.67, alpha: 1.0).cgColor
            viewDetailsButton.isEnabled = true
            viewDetailsButton.alpha = 1.0
        } else {
            viewDetailsButton.setTitle("View Details", for: .normal)
            viewDetailsButton.setTitleColor(UIColor(red: 0.357, green: 0.388, blue: 0.917, alpha: 1.0), for: .normal)
            viewDetailsButton.layer.borderColor = UIColor(red: 0.357, green: 0.388, blue: 0.917, alpha: 1.0).cgColor
            viewDetailsButton.isEnabled = true
            viewDetailsButton.alpha = 1.0
        }
        
        // Configure category tags
        populateTags(categories: hackathon.categories)
        
        onViewDetailsTapped = onViewDetails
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
        let spacing: CGFloat = 6
        
        for category in categories.prefix(3) {
            let tagView = createTagPill(title: category)
            tagsContainerView?.addSubview(tagView)
            
            let titleWidth = (category as NSString).size(withAttributes: [
                .font: UIFont.systemFont(ofSize: 10, weight: .semibold)
            ]).width
            let tagWidth = ceil(titleWidth) + 16
            
            tagView.frame = CGRect(x: currentX, y: 0, width: tagWidth, height: tagHeight)
            currentX += tagWidth + spacing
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
            label.leadingAnchor.constraint(equalTo: pill.leadingAnchor, constant: 8),
            label.trailingAnchor.constraint(equalTo: pill.trailingAnchor, constant: -8),
            label.centerYAnchor.constraint(equalTo: pill.centerYAnchor)
        ])
        
        return pill
    }
}


//
//  HackathonCardCell.swift
//  HackMate
//
//  Created by Manik Lakhanpal on 19/11/25.
//

import UIKit

class HackathonCardCell: UITableViewCell {
    
    // MARK: - Outlets
    @IBOutlet weak var containerView: UIView!
    @IBOutlet weak var thumbnailImageView: UIImageView!
    @IBOutlet weak var titleLabel: UILabel!
    @IBOutlet weak var dateTypeLabel: UILabel!
    @IBOutlet weak var registrationDeadlineLabel: UILabel!
    @IBOutlet weak var teamSizeLabel: UILabel!
    @IBOutlet weak var chevronImageView: UIImageView!
    
    // MARK: - Lifecycle
    override func awakeFromNib() {
        super.awakeFromNib()
        setupUI()
    }
    
    override func prepareForReuse() {
        super.prepareForReuse()
        thumbnailImageView.image = nil
        titleLabel.text = nil
        dateTypeLabel.text = nil
        registrationDeadlineLabel.text = nil
        teamSizeLabel.text = nil
    }
    
    // MARK: - Setup
    private func setupUI() {
        // Cell background
        backgroundColor = .clear
        contentView.backgroundColor = .clear
        selectionStyle = .none
        
        // Container view styling
        containerView.backgroundColor = UIColor(red: 0.103, green: 0.110, blue: 0.194, alpha: 1.0)
        containerView.layer.cornerRadius = 12
        containerView.clipsToBounds = true

        // Thumbnail
        thumbnailImageView.contentMode = .scaleAspectFill
        thumbnailImageView.layer.cornerRadius = 12
        thumbnailImageView.clipsToBounds = true
        
        // Title label
        titleLabel.textColor = .white
        titleLabel.font = UIFont.boldSystemFont(ofSize: 20)
        titleLabel.numberOfLines = 0
        titleLabel.lineBreakMode = .byWordWrapping
        
        // Date/Type label
        dateTypeLabel.textColor = UIColor(white: 0.7, alpha: 1.0)
        dateTypeLabel.font = UIFont.systemFont(ofSize: 15, weight: .medium)

        // Registration deadline label
        registrationDeadlineLabel.textColor = UIColor(white: 0.7, alpha: 1.0)
        registrationDeadlineLabel.font = UIFont.systemFont(ofSize: 13)
        
        // Team size label
        teamSizeLabel.textColor = UIColor(white: 0.7, alpha: 1.0)
        teamSizeLabel.font = UIFont.systemFont(ofSize: 13)
        
        // Chevron icon
        chevronImageView.tintColor = UIColor(white: 0.7, alpha: 1.0)
        chevronImageView.contentMode = .scaleAspectFit
    }
    
    // MARK: - Configuration
    func configure(with hackathon: Hackathon) {
        titleLabel.text = hackathon.name

        thumbnailImageView.loadHackathonBanner(from: hackathon.bannerImage)
        
        // Format type properly: "Onsite" -> "In-person"
        var typeString = hackathon.type.rawValue
        if typeString == "Onsite" {
            typeString = "In-person"
        }
        
        dateTypeLabel.text = formatDateRange(start: hackathon.dates.start, end: hackathon.dates.end) + " • " + typeString

        // Registration deadline
        if let deadlineText = hackathon.deadlineText {
            registrationDeadlineLabel.text = deadlineText
        } else {
            registrationDeadlineLabel.text = "Registration open"
        }
        
        // Team size
        teamSizeLabel.text = "Team size: 1-\(hackathon.teamSize)"

        // Set chevron SF Symbol
        let config = UIImage.SymbolConfiguration(pointSize: 14, weight: .semibold)
        chevronImageView.image = UIImage(systemName: "chevron.right", withConfiguration: config)
    }
    
    // MARK: - Helper Methods
    private func formatDateRange(start: Date, end: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM d"
        
        let startString = formatter.string(from: start)
        let endString = formatter.string(from: end)

        return "\(startString)–\(endString)"
    }
}

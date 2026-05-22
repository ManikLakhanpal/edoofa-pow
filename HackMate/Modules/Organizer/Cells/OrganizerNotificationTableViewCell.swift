//
//  OrganizerNotificationTableViewCell.swift
//  HackMate
//
//  Created by Aniket Singla on 24/11/25.
//

import UIKit

class OrganizerNotificationTableViewCell: UITableViewCell {
    
    // MARK: - Outlets
    @IBOutlet weak var containerView: UIView!
    @IBOutlet weak var iconImageView: UIImageView!
    @IBOutlet weak var titleLabel: UILabel!
    @IBOutlet weak var metaLabel: UILabel!
    @IBOutlet weak var messageLabel: UILabel!
    @IBOutlet weak var chevronImageView: UIImageView!

    override func awakeFromNib() {
        super.awakeFromNib()
        setupUI()
    }

    override func setSelected(_ selected: Bool, animated: Bool) {
        super.setSelected(selected, animated: animated)
        // No selection style needed
    }
    
    // MARK: - Setup
    private func setupUI() {
        // Container styling
        containerView.layer.cornerRadius = 12
        containerView.clipsToBounds = true
        
        // Background
        backgroundColor = .clear
        contentView.backgroundColor = .clear
        selectionStyle = .none
    }
    
    // MARK: - Configuration
    func configure(with notification: AppNotification) {
        // Set icon based on notification type
        let iconConfig = UIImage.SymbolConfiguration(pointSize: 20, weight: .semibold)
        let iconName: String
        
        switch notification.type {
        case .hackathon:
            iconName = "megaphone.fill"
        case .team:
            iconName = "person.2.fill"
        case .results:
            iconName = "trophy.fill"
        case .system:
            iconName = "bell.fill"
        }
        
        iconImageView.image = UIImage(systemName: iconName, withConfiguration: iconConfig)
        iconImageView.tintColor = .white
        
        // Set title
        titleLabel.text = notification.title
        
        // Set meta (timestamp + author)
        let timestamp = formatTimestamp(notification.createdAt)
        metaLabel.text = "\(timestamp) · by Alex Chen"
        
        // Set message
        messageLabel.text = notification.message
        
        // Update appearance for read/unread
        let alpha: CGFloat = notification.isRead ? 0.7 : 1.0
        titleLabel.alpha = alpha
        metaLabel.alpha = alpha
        messageLabel.alpha = alpha
    }
    
    private func formatTimestamp(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM d, h:mm a"
        return "Posted " + formatter.string(from: date)
    }
}

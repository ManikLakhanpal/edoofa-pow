//
//  TeamNotificationCell.swift
//  HackMate
//
//  Created by Aniket Singla on 21/11/25.
//

import UIKit

class TeamNotificationCell: UITableViewCell {
    
    // MARK: - Outlets
    @IBOutlet weak var containerView: UIView!
    @IBOutlet weak var iconImageView: UIImageView!
    @IBOutlet weak var titleLabel: UILabel!
    @IBOutlet weak var messageLabel: UILabel!
    @IBOutlet weak var actionButton: UIButton!
    
    // MARK: - Lifecycle
    override func awakeFromNib() {
        super.awakeFromNib()
        setupUI()
    }
    
    override func prepareForReuse() {
        super.prepareForReuse()
        titleLabel.text = nil
        messageLabel.text = nil
        iconImageView.image = nil
    }
    
    // MARK: - Setup
    private func setupUI() {
        backgroundColor = .clear
        contentView.backgroundColor = .clear
        selectionStyle = .none
        
        containerView.clipsToBounds = true
    }
    
    // MARK: - Configuration
    func configure(with notification: AppNotification) {
        titleLabel.text = notification.title
        messageLabel.text = notification.message
        
        // Show chevron for all invitation-related notifications
        let isInvitationNotification = notification.title.contains("Invitation")
        
        if isInvitationNotification {
            // Hide action button and show chevron for all invitation types
            actionButton.isHidden = true
            accessoryType = .disclosureIndicator
        } else if let actionTitle = notification.actionTitle {
            // Show action button for non-invitation notifications
            actionButton.setTitle(actionTitle, for: .normal)
            actionButton.isHidden = false
            accessoryType = .none
        } else {
            // No action button, no chevron
            actionButton.isHidden = true
            accessoryType = .none
        }
        
        // Set icon
        let config = UIImage.SymbolConfiguration(pointSize: 24, weight: .regular)
        iconImageView.image = UIImage(systemName: "person.2.fill", withConfiguration: config)
        
        // Apply read/unread styling
        if notification.isRead {
            titleLabel.font = UIFont.systemFont(ofSize: 17, weight: .medium)
            containerView.backgroundColor = UIColor(red: 0.070588, green: 0.070588, blue: 0.129412, alpha: 0.8) // Dimmed
        } else {
            titleLabel.font = UIFont.boldSystemFont(ofSize: 17)
            containerView.backgroundColor = UIColor(red: 0.070588, green: 0.070588, blue: 0.129412, alpha: 1.0) // Normal
        }
    }
}

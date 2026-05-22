//
//  SystemNotificationCell.swift
//  HackMate
//
//  Created by Aniket Singla on 21/11/25.
//

import UIKit

class SystemNotificationCell: UITableViewCell {
    
    // MARK: - Outlets
    @IBOutlet weak var containerView: UIView!
    @IBOutlet weak var iconImageView: UIImageView!
    @IBOutlet weak var titleLabel: UILabel!
    @IBOutlet weak var messageLabel: UILabel!
    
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
        
        // Set icon
        let config = UIImage.SymbolConfiguration(pointSize: 24, weight: .regular)
        iconImageView.image = UIImage(systemName: "bell.fill", withConfiguration: config)
        
        // Apply read/unread styling
        if notification.isRead {
            titleLabel.font = UIFont.systemFont(ofSize: 17, weight: .medium)
            containerView.backgroundColor = UIColor(red: 0.070588, green: 0.070588, blue: 0.129412, alpha: 0.8)
        } else {
            titleLabel.font = UIFont.boldSystemFont(ofSize: 17)
            containerView.backgroundColor = UIColor(red: 0.070588, green: 0.070588, blue: 0.129412, alpha: 1.0)
        }
    }
}

//
//  AnnouncementTableViewCell.swift
//  HackMate
//
//  Created by Aniket Singla on 16/12/25.
//

import UIKit

final class AnnouncementTableViewCell: UITableViewCell {

    private let containerView = UIView()
    private let avatarImageView = UIImageView()
    private let authorLabel = UILabel()
    private let messageLabel = UILabel()
    private let timeLabel = UILabel()

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        setupUI()
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        authorLabel.text = nil
        messageLabel.text = nil
        timeLabel.text = nil
        avatarImageView.image = nil
    }

    private func setupUI() {
        backgroundColor = .clear
        contentView.backgroundColor = .clear
        selectionStyle = .none

        // Container View
        containerView.backgroundColor = UIColor(red: 0.11, green: 0.12, blue: 0.18, alpha: 1.0) // Dark card background
        containerView.layer.cornerRadius = 12
        containerView.clipsToBounds = true
        containerView.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(containerView)
        
        // Avatar
        avatarImageView.contentMode = .scaleAspectFit
        avatarImageView.tintColor = UIColor(white: 0.7, alpha: 1.0)
        avatarImageView.layer.cornerRadius = 20
        avatarImageView.clipsToBounds = true
        avatarImageView.translatesAutoresizingMaskIntoConstraints = false
        containerView.addSubview(avatarImageView)
        
        // Author Label
        authorLabel.font = .boldSystemFont(ofSize: 16)
        authorLabel.textColor = .white
        authorLabel.translatesAutoresizingMaskIntoConstraints = false
        containerView.addSubview(authorLabel)
        
        // Time Label
        timeLabel.font = .systemFont(ofSize: 12)
        timeLabel.textColor = .lightGray
        timeLabel.textAlignment = .right
        timeLabel.translatesAutoresizingMaskIntoConstraints = false
        containerView.addSubview(timeLabel)
        
        // Message Label
        messageLabel.font = .systemFont(ofSize: 14)
        messageLabel.textColor = UIColor(white: 0.9, alpha: 1.0)
        messageLabel.numberOfLines = 0
        messageLabel.translatesAutoresizingMaskIntoConstraints = false
        containerView.addSubview(messageLabel)
        
        // Constraints
        NSLayoutConstraint.activate([
            // Container View - padding 16 horz, 6 vert
            containerView.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 6),
            containerView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16),
            containerView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -16),
            containerView.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -6),
            
            // Avatar
            avatarImageView.topAnchor.constraint(equalTo: containerView.topAnchor, constant: 12),
            avatarImageView.leadingAnchor.constraint(equalTo: containerView.leadingAnchor, constant: 12),
            avatarImageView.widthAnchor.constraint(equalToConstant: 40),
            avatarImageView.heightAnchor.constraint(equalToConstant: 40),
            
            // Author
            authorLabel.topAnchor.constraint(equalTo: containerView.topAnchor, constant: 12),
            authorLabel.leadingAnchor.constraint(equalTo: avatarImageView.trailingAnchor, constant: 12),
            
            // Time
            timeLabel.centerYAnchor.constraint(equalTo: authorLabel.centerYAnchor),
            timeLabel.trailingAnchor.constraint(equalTo: containerView.trailingAnchor, constant: -12),
            timeLabel.leadingAnchor.constraint(greaterThanOrEqualTo: authorLabel.trailingAnchor, constant: 8),
            
            // Message
            messageLabel.topAnchor.constraint(equalTo: authorLabel.bottomAnchor, constant: 6),
            messageLabel.leadingAnchor.constraint(equalTo: authorLabel.leadingAnchor),
            messageLabel.trailingAnchor.constraint(equalTo: containerView.trailingAnchor, constant: -12),
            messageLabel.bottomAnchor.constraint(equalTo: containerView.bottomAnchor, constant: -12)
        ])
    }

    func configure(with announcement: HackathonAnnouncement) {
        authorLabel.text = announcement.title.isEmpty ? announcement.authorName : announcement.title
        messageLabel.text = announcement.message
        timeLabel.text = announcement.timeAgo()

        let config = UIImage.SymbolConfiguration(pointSize: 24, weight: .regular)
        avatarImageView.image = UIImage(systemName: "person.circle.fill", withConfiguration: config)
    }
}



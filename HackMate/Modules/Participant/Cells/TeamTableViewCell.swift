//
//  TeamTableViewCell.swift
//  HackMate
//
//  Created by Aniket Singla on 15/12/25.
//

import UIKit

class TeamTableViewCell: UITableViewCell {
    
    // MARK: - UI Elements
    private let containerView: UIView = {
        let view = UIView()
        view.translatesAutoresizingMaskIntoConstraints = false
        view.backgroundColor = UIColor(red: 0.103, green: 0.110, blue: 0.194, alpha: 1.0)
        view.layer.cornerRadius = 16
        return view
    }()
    
    private let teamImageView: UIImageView = {
        let iv = UIImageView()
        iv.translatesAutoresizingMaskIntoConstraints = false
        iv.layer.cornerRadius = 28
        iv.contentMode = .scaleAspectFill
        iv.backgroundColor = UIColor(red: 0.20, green: 0.22, blue: 0.30, alpha: 1.0)
        iv.clipsToBounds = true
        return iv
    }()
    
    private let teamNameLabel: UILabel = {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.textColor = .white
        label.font = .systemFont(ofSize: 18, weight: .semibold)
        return label
    }()
    
    private let hackathonNameLabel: UILabel = {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.textColor = UIColor(red: 0.60, green: 0.60, blue: 0.60, alpha: 1.0)
        label.font = .systemFont(ofSize: 14)
        return label
    }()
    
    private let memberCountLabel: UILabel = {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.textColor = UIColor(red: 0.60, green: 0.60, blue: 0.60, alpha: 1.0)
        label.font = .systemFont(ofSize: 14)
        return label
    }()
    
    private let statusBadge: UIView = {
        let view = UIView()
        view.translatesAutoresizingMaskIntoConstraints = false
        view.layer.cornerRadius = 12
        return view
    }()
    
    private let statusLabel: UILabel = {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.textColor = .white
        label.font = .systemFont(ofSize: 12, weight: .medium)
        return label
    }()
    
    private let chevronImageView: UIImageView = {
        let iv = UIImageView()
        iv.translatesAutoresizingMaskIntoConstraints = false
        iv.image = UIImage(systemName: "chevron.right")
        iv.tintColor = UIColor(red: 0.60, green: 0.60, blue: 0.60, alpha: 1.0)
        return iv
    }()
    
    // MARK: - Init
    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        setupUI()
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupUI()
    }
    
    override func prepareForReuse() {
        super.prepareForReuse()
        teamImageView.image = nil
        teamNameLabel.text = nil
        hackathonNameLabel.text = nil
        memberCountLabel.text = nil
        statusLabel.text = nil
    }
    
    // MARK: - Setup
    private func setupUI() {
        backgroundColor = .clear
        contentView.backgroundColor = .clear
        selectionStyle = .none
        
        contentView.addSubview(containerView)
        containerView.addSubview(teamImageView)
        containerView.addSubview(teamNameLabel)
        containerView.addSubview(hackathonNameLabel)
        containerView.addSubview(memberCountLabel)
        containerView.addSubview(statusBadge)
        statusBadge.addSubview(statusLabel)
        containerView.addSubview(chevronImageView)
        
        NSLayoutConstraint.activate([
            // Container
            containerView.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 6),
            containerView.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -6),
            containerView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16),
            containerView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -16),
            
            // Image
            teamImageView.leadingAnchor.constraint(equalTo: containerView.leadingAnchor, constant: 12),
            teamImageView.centerYAnchor.constraint(equalTo: containerView.centerYAnchor),
            teamImageView.widthAnchor.constraint(equalToConstant: 56),
            teamImageView.heightAnchor.constraint(equalToConstant: 56),
            
            // Team Name
            teamNameLabel.topAnchor.constraint(equalTo: containerView.topAnchor, constant: 12),
            teamNameLabel.leadingAnchor.constraint(equalTo: teamImageView.trailingAnchor, constant: 12),
            teamNameLabel.trailingAnchor.constraint(lessThanOrEqualTo: statusBadge.leadingAnchor, constant: -8),
            
            // Hackathon Name
            hackathonNameLabel.topAnchor.constraint(equalTo: teamNameLabel.bottomAnchor, constant: 4),
            hackathonNameLabel.leadingAnchor.constraint(equalTo: teamNameLabel.leadingAnchor),
            hackathonNameLabel.trailingAnchor.constraint(equalTo: containerView.trailingAnchor, constant: -12),
            
            // Member Count
            memberCountLabel.topAnchor.constraint(equalTo: hackathonNameLabel.bottomAnchor, constant: 4),
            memberCountLabel.leadingAnchor.constraint(equalTo: teamNameLabel.leadingAnchor),
            memberCountLabel.bottomAnchor.constraint(equalTo: containerView.bottomAnchor, constant: -12),
            
            // Status Badge
            statusBadge.topAnchor.constraint(equalTo: containerView.topAnchor, constant: 12),
            statusBadge.trailingAnchor.constraint(equalTo: chevronImageView.leadingAnchor, constant: -8),
            statusBadge.heightAnchor.constraint(equalToConstant: 24),
            
            // Status Label
            statusLabel.leadingAnchor.constraint(equalTo: statusBadge.leadingAnchor, constant: 8),
            statusLabel.trailingAnchor.constraint(equalTo: statusBadge.trailingAnchor, constant: -8),
            statusLabel.centerYAnchor.constraint(equalTo: statusBadge.centerYAnchor),
            
            // Chevron
            chevronImageView.centerYAnchor.constraint(equalTo: containerView.centerYAnchor),
            chevronImageView.trailingAnchor.constraint(equalTo: containerView.trailingAnchor, constant: -12),
            chevronImageView.widthAnchor.constraint(equalToConstant: 12),
            chevronImageView.heightAnchor.constraint(equalToConstant: 20)
        ])
    }
    
    // MARK: - Configuration
    func configure(with team: Team, hackathon: Hackathon?, status: TeamStatus) {
        // Team icon - load from URL (Supabase) or local documents
        let initialsPlaceholder = createInitialsImage(from: team.name)
        if let icon = team.teamIcon, !icon.isEmpty {
            if icon.hasPrefix("http") {
                teamImageView.loadImage(from: icon, placeholder: initialsPlaceholder)
            } else {
                let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
                let fullPath = documentsPath.appendingPathComponent(icon).path
                teamImageView.loadImage(from: fullPath, placeholder: initialsPlaceholder)
            }
            teamImageView.contentMode = .scaleAspectFill
        } else {
            teamImageView.image = initialsPlaceholder
            teamImageView.contentMode = .scaleAspectFill
        }
        
        // Team name
        teamNameLabel.text = team.name
        
        // Hackathon name (handle optional hackathon)
        if let hackathon = hackathon {
            hackathonNameLabel.text = hackathon.name
        } else {
            hackathonNameLabel.text = "No hackathon"
        }
        
        // Member count
        let memberCount = team.teamMembers?.count ?? team.memberIds.count
        memberCountLabel.text = "\(memberCount) members"
        
        // Status badge
        statusLabel.text = status.displayText
        statusBadge.backgroundColor = status.badgeColor
    }
    
    // MARK: - Helper Methods
    private func createInitialsImage(from name: String) -> UIImage? {
        let initials = name.components(separatedBy: " ")
            .compactMap { $0.first }
            .prefix(2)
            .map { String($0) }
            .joined()
        
        let size = CGSize(width: 56, height: 56)
        let renderer = UIGraphicsImageRenderer(size: size)
        
        return renderer.image { context in
            // Background
            UIColor(red: 0.33, green: 0.38, blue: 0.96, alpha: 1.0).setFill()
            context.fill(CGRect(origin: .zero, size: size))
            
            // Text
            let attributes: [NSAttributedString.Key: Any] = [
                .font: UIFont.boldSystemFont(ofSize: 20),
                .foregroundColor: UIColor.white
            ]
            
            let textSize = (initials as NSString).size(withAttributes: attributes)
            let textRect = CGRect(
                x: (size.width - textSize.width) / 2,
                y: (size.height - textSize.height) / 2,
                width: textSize.width,
                height: textSize.height
            )
            
            (initials as NSString).draw(in: textRect, withAttributes: attributes)
        }
    }
}

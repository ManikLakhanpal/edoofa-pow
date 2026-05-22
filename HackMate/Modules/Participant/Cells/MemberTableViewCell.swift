//
//  MemberTableViewCell.swift
//  HackMate
//
//  Created by Aniket Singla on 15/12/25.
//

import UIKit

class MemberTableViewCell: UITableViewCell {
    
    // MARK: - IBOutlets
    @IBOutlet weak var containerView: UIView!
    @IBOutlet weak var avatarView: UIView!
    @IBOutlet weak var initialsLabel: UILabel!
    @IBOutlet weak var nameLabel: UILabel!
    @IBOutlet weak var roleLabel: UILabel!
    @IBOutlet weak var leaderBadge: UILabel!
    
    // MARK: - Lifecycle
    override func awakeFromNib() {
        super.awakeFromNib()
        setupUI()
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
        
        // Avatar view styling
        avatarView.layer.cornerRadius = 22 // 44/2 for circular
        avatarView.backgroundColor = generateRandomColor()
        
        // Initials label styling
        initialsLabel.textColor = .white
        initialsLabel.font = UIFont.systemFont(ofSize: 16, weight: .semibold)
        initialsLabel.textAlignment = .center
        
        // Name label styling
        nameLabel.textColor = .white
        nameLabel.font = UIFont.systemFont(ofSize: 16, weight: .semibold)
        
        // Role label styling
        roleLabel.textColor = UIColor(red: 0.60, green: 0.60, blue: 0.60, alpha: 1.0)
        roleLabel.font = UIFont.systemFont(ofSize: 14)
        
        // Leader badge styling
        leaderBadge.backgroundColor = UIColor(red: 0.33, green: 0.38, blue: 0.96, alpha: 1.0)
        leaderBadge.textColor = .white
        leaderBadge.font = UIFont.systemFont(ofSize: 12, weight: .semibold)
        leaderBadge.layer.cornerRadius = 10
        leaderBadge.clipsToBounds = true
        leaderBadge.textAlignment = .center
    }
    
    // MARK: - Configuration
    func configure(with user: User, role: TeamMember.TeamRole) {
        // Set initials
        let initials = getInitials(from: user.fullName)
        initialsLabel.text = initials
        
        // Set avatar background color based on name
        avatarView.backgroundColor = getColorForName(user.fullName)
        
        // Set name
        nameLabel.text = user.fullName
        
        // Set role
        roleLabel.text = getRoleDescription(user: user)
        
        // Show/hide leader badge
        leaderBadge.isHidden = (role != .leader)
        leaderBadge.text = "Leader"
    }
    
    // MARK: - Helper Methods
    private func getInitials(from name: String) -> String {
        let components = name.components(separatedBy: " ")
        let initials = components.prefix(2).compactMap { $0.first }.map { String($0).uppercased() }
        return initials.joined()
    }
    
    private func getColorForName(_ name: String) -> UIColor {
        // Generate consistent color based on name
        let hash = abs(name.hashValue)
        let colors: [UIColor] = [
            UIColor(red: 0.33, green: 0.38, blue: 0.96, alpha: 1.0), // Blue
            UIColor(red: 0.55, green: 0.38, blue: 0.96, alpha: 1.0), // Purple
            UIColor(red: 0.96, green: 0.26, blue: 0.21, alpha: 1.0), // Red
            UIColor(red: 0.30, green: 0.69, blue: 0.31, alpha: 1.0), // Green
            UIColor(red: 1.0, green: 0.76, blue: 0.03, alpha: 1.0),  // Yellow/Orange
            UIColor(red: 0.20, green: 0.60, blue: 0.86, alpha: 1.0), // Light Blue
        ]
        return colors[hash % colors.count]
    }
    
    private func generateRandomColor() -> UIColor {
        return UIColor(red: 0.33, green: 0.38, blue: 0.96, alpha: 1.0)
    }
    
    private func getRoleDescription(user: User) -> String {
        // You can enhance this to show user's primary skill or role
        if let skills = user.skills, !skills.isEmpty {
            return skills[0]
        }
        return "Team Member"
    }
}

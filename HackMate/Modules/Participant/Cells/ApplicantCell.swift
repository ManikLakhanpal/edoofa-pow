//
//  ApplicantCell.swift
//  HackMate
//
//  Created by Ankit Bansal on 18/12/25.
//

import UIKit

class ApplicantCell: UITableViewCell {
    
    // MARK: - IBOutlets
    @IBOutlet weak var avatarView: UIView!
    @IBOutlet weak var initialsLabel: UILabel!
    @IBOutlet weak var nameLabel: UILabel!
    @IBOutlet weak var skillsLabel: UILabel!
    @IBOutlet weak var acceptButton: UIButton!
    @IBOutlet weak var rejectButton: UIButton!
    
    // MARK: - Properties
    weak var delegate: ApplicantCellDelegate?
    private var currentRequest: TeamJoinRequest?
    private var currentUser: User?
    
    // MARK: - Initialization
    override func awakeFromNib() {
        super.awakeFromNib()
        setupUI()
        setupButtons()
    }
    
    // MARK: - Setup
    private func setupUI() {
        // Cell background
        backgroundColor = .clear
        contentView.backgroundColor = .clear
        selectionStyle = .none
        
        // Avatar styling (already has corner radius from storyboard)
        avatarView.clipsToBounds = true
        
        // Text colors (already set in storyboard but good to ensure)
        nameLabel.textColor = .white
        skillsLabel.textColor = UIColor(red: 0.6, green: 0.6, blue: 0.6, alpha: 1.0)
        initialsLabel.textColor = .white
    }
    
    private func setupButtons() {
        // Accept button (green)
        acceptButton.backgroundColor = UIColor(red: 0.30, green: 0.69, blue: 0.31, alpha: 1.0)
        acceptButton.setTitleColor(.white, for: .normal)
        acceptButton.layer.cornerRadius = 8
        acceptButton.clipsToBounds = true
        acceptButton.addTarget(self, action: #selector(acceptTapped), for: .touchUpInside)
        
        // Reject button (red)
        rejectButton.backgroundColor = UIColor(red: 0.96, green: 0.26, blue: 0.21, alpha: 1.0)
        rejectButton.setTitleColor(.white, for: .normal)
        rejectButton.layer.cornerRadius = 8
        rejectButton.clipsToBounds = true
        rejectButton.addTarget(self, action: #selector(rejectTapped), for: .touchUpInside)
    }
    
    // MARK: - Configuration
    func configure(with user: User, request: TeamJoinRequest) {
        currentUser = user
        currentRequest = request
        
        // Set name
        nameLabel.text = user.fullName
        
        // Set skills (show first 3)
        if let skills = user.skills, !skills.isEmpty {
            let skillsToShow = skills.prefix(3)
            skillsLabel.text = skillsToShow.joined(separator: ", ")
        } else {
            skillsLabel.text = "No skills listed"
        }
        
        // Set initials
        initialsLabel.text = getInitials(from: user.fullName)
        
        // Set avatar color (deterministic based on name)
        avatarView.backgroundColor = getColorForName(user.fullName)
    }
    
    // MARK: - Actions
    @objc private func acceptTapped() {
        guard let request = currentRequest,
              let user = currentUser else { return }
        delegate?.didTapAccept(for: request, user: user)
    }
    
    @objc private func rejectTapped() {
        guard let request = currentRequest,
              let user = currentUser else { return }
        delegate?.didTapReject(for: request, user: user)
    }
    
    // MARK: - Helper Methods
    private func getInitials(from name: String) -> String {
        let components = name.components(separatedBy: " ")
        let initials = components.compactMap { $0.first }.map { String($0).uppercased() }
        
        if initials.count >= 2 {
            return initials[0] + initials[1]
        } else if initials.count == 1 {
            return initials[0]
        } else {
            return "?"
        }
    }
    
    private func getColorForName(_ name: String) -> UIColor {
        // Generate a deterministic color based on the name
        let hash = abs(name.hashValue)
        let colors: [UIColor] = [
            UIColor(red: 0.33, green: 0.38, blue: 0.96, alpha: 1.0), // Blue
            UIColor(red: 0.96, green: 0.26, blue: 0.21, alpha: 1.0), // Red
            UIColor(red: 0.30, green: 0.69, blue: 0.31, alpha: 1.0), // Green
            UIColor(red: 0.96, green: 0.61, blue: 0.00, alpha: 1.0), // Orange
            UIColor(red: 0.61, green: 0.35, blue: 0.71, alpha: 1.0), // Purple
            UIColor(red: 0.96, green: 0.44, blue: 0.56, alpha: 1.0), // Pink
            UIColor(red: 0.00, green: 0.74, blue: 0.83, alpha: 1.0), // Cyan
            UIColor(red: 0.96, green: 0.77, blue: 0.19, alpha: 1.0), // Yellow
        ]
        
        return colors[hash % colors.count]
    }
    
    // MARK: - Reuse
    override func prepareForReuse() {
        super.prepareForReuse()
        currentRequest = nil
        currentUser = nil
        nameLabel.text = nil
        skillsLabel.text = nil
        initialsLabel.text = nil
    }
}

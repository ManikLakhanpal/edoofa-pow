//
//  ViewJoinRequestTableViewCell.swift
//  HackMate
//
//  Created by Aniket Singla on 24/11/25.
//

import UIKit

class ViewJoinRequestTableViewCell: UITableViewCell {
    
    // MARK: - Outlets
    @IBOutlet weak var containerView: UIView!
    @IBOutlet weak var profileImageView: UIImageView!
    @IBOutlet weak var nameLabel: UILabel!
    @IBOutlet weak var skillsLabel: UILabel!
    @IBOutlet weak var acceptButton: UIButton!
    @IBOutlet weak var rejectButton: UIButton!
    
    // MARK: - Properties
    var onAccept: (() -> Void)?
    var onReject: (() -> Void)?
    
    // MARK: - Lifecycle
    override func awakeFromNib() {
        super.awakeFromNib()
        setupUI()
    }
    
    override func prepareForReuse() {
        super.prepareForReuse()
        nameLabel.text = nil
        skillsLabel.text = nil
        profileImageView.image = nil
        onAccept = nil
        onReject = nil
    }
    
    // MARK: - Setup
    private func setupUI() {
        backgroundColor = .clear
        contentView.backgroundColor = .clear
        selectionStyle = .none
        
        // Container view styling
        containerView.layer.cornerRadius = 12
        containerView.layer.masksToBounds = true
        containerView.backgroundColor = UIColor(red: 0.102, green: 0.106, blue: 0.188, alpha: 1.0)
        
        // Profile image styling
        profileImageView.layer.cornerRadius = 25
        profileImageView.layer.masksToBounds = true
        profileImageView.contentMode = .scaleAspectFill
        
        // Button styling
        acceptButton.layer.cornerRadius = 8
        acceptButton.layer.masksToBounds = true
        
        rejectButton.layer.cornerRadius = 8
        rejectButton.layer.masksToBounds = true
    }
    
    // MARK: - Configuration
    func configure(with request: TeamJoinRequest) {
        // Get user data
        guard let user = UserDataModel.shared.getAllUsers().first(where: { $0.id == request.userId }) else {
            return
        }
        
        // Set name
        nameLabel.text = user.fullName
        
        // Set skills
        if let skills = user.skills, !skills.isEmpty {
            skillsLabel.text = skills.joined(separator: ", ")
        } else {
            skillsLabel.text = "No skills listed"
        }
        
        // Set placeholder profile image (SF Symbol)
        let config = UIImage.SymbolConfiguration(pointSize: 50, weight: .regular)
        profileImageView.image = UIImage(systemName: "person.circle.fill", withConfiguration: config)
        profileImageView.tintColor = UIColor(red: 0.7, green: 0.7, blue: 0.7, alpha: 1.0)
    }
    
    // MARK: - Actions
    @IBAction func acceptButtonTapped(_ sender: UIButton) {
        onAccept?()
    }
    
    @IBAction func rejectButtonTapped(_ sender: UIButton) {
        onReject?()
    }
}

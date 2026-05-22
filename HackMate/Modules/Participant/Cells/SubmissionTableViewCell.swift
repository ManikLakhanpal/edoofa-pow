//
//  SubmissionTableViewCell.swift
//  HackMate
//
//  Created by Ankit Bansal on 17/12/25.
//

import UIKit

final class SubmissionTableViewCell: UITableViewCell {

    // MARK: - UI Elements
    private let containerView = UIView()
    private let titleLabel = UILabel()
    private let teamNameLabel = UILabel()
    private let descriptionLabel = UILabel()
    private let submittedDateLabel = UILabel()
    private let statusBadge = UIView()
    private let statusLabel = UILabel()
    private let chevronImageView = UIImageView()
    private var teamNameTopToTitleConstraint: NSLayoutConstraint?
    private var teamNameTopToContainerConstraint: NSLayoutConstraint?
    private var submittedDateTopToDescriptionConstraint: NSLayoutConstraint?
    private var submittedDateTopToTeamNameConstraint: NSLayoutConstraint?
    private var submittedDateTopToTitleConstraint: NSLayoutConstraint?

    // MARK: - Lifecycle
    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        setupUI()
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        titleLabel.text = nil
        titleLabel.isHidden = false
        teamNameLabel.text = nil
        teamNameLabel.isHidden = true
        teamNameLabel.font = .systemFont(ofSize: 12)
        teamNameLabel.textColor = UIColor(white: 0.55, alpha: 1.0)
        descriptionLabel.text = nil
        descriptionLabel.isHidden = false
        submittedDateLabel.text = nil
        statusLabel.text = nil
        statusBadge.isHidden = false
    }

    // MARK: - Setup
    private func setupUI() {
        backgroundColor = .clear
        contentView.backgroundColor = .clear
        selectionStyle = .none

        // Container View
        containerView.backgroundColor = UIColor(red: 0.11, green: 0.12, blue: 0.18, alpha: 1.0)
        containerView.layer.cornerRadius = 12
        containerView.clipsToBounds = true
        containerView.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(containerView)
        
        // Title
        titleLabel.font = .boldSystemFont(ofSize: 16)
        titleLabel.textColor = .white
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        containerView.addSubview(titleLabel)

        teamNameLabel.font = .systemFont(ofSize: 12)
        teamNameLabel.textColor = UIColor(white: 0.55, alpha: 1.0)
        teamNameLabel.translatesAutoresizingMaskIntoConstraints = false
        containerView.addSubview(teamNameLabel)
        
        // Status Badge
        statusBadge.layer.cornerRadius = 10
        statusBadge.clipsToBounds = true
        statusBadge.translatesAutoresizingMaskIntoConstraints = false
        containerView.addSubview(statusBadge)
        
        // Status Label
        statusLabel.font = .boldSystemFont(ofSize: 10)
        statusLabel.textColor = .white
        statusLabel.translatesAutoresizingMaskIntoConstraints = false
        statusBadge.addSubview(statusLabel)
        
        // Description
        descriptionLabel.font = .systemFont(ofSize: 14)
        descriptionLabel.textColor = UIColor(white: 0.7, alpha: 1.0)
        descriptionLabel.numberOfLines = 2
        descriptionLabel.translatesAutoresizingMaskIntoConstraints = false
        containerView.addSubview(descriptionLabel)
        
        // Submitted Date
        submittedDateLabel.font = .systemFont(ofSize: 12)
        submittedDateLabel.textColor = .gray
        submittedDateLabel.translatesAutoresizingMaskIntoConstraints = false
        containerView.addSubview(submittedDateLabel)
        
        // Chevron
        chevronImageView.image = UIImage(systemName: "chevron.right")
        chevronImageView.tintColor = .gray
        chevronImageView.contentMode = .scaleAspectFit
        chevronImageView.translatesAutoresizingMaskIntoConstraints = false
        containerView.addSubview(chevronImageView)

        // Constraints
        NSLayoutConstraint.activate([
            // Container
            containerView.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 6),
            containerView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16),
            containerView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -16),
            containerView.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -6),
            
            // Title
            titleLabel.topAnchor.constraint(equalTo: containerView.topAnchor, constant: 12),
            titleLabel.leadingAnchor.constraint(equalTo: containerView.leadingAnchor, constant: 12),
            titleLabel.trailingAnchor.constraint(lessThanOrEqualTo: statusBadge.leadingAnchor, constant: -8),

            teamNameLabel.leadingAnchor.constraint(equalTo: titleLabel.leadingAnchor),
            
            // Status Badge
            statusBadge.centerYAnchor.constraint(equalTo: titleLabel.centerYAnchor),
            statusBadge.trailingAnchor.constraint(equalTo: chevronImageView.leadingAnchor, constant: -12),
            statusBadge.heightAnchor.constraint(equalToConstant: 20),
            
            // Status Label
            statusLabel.leadingAnchor.constraint(equalTo: statusBadge.leadingAnchor, constant: 8),
            statusLabel.trailingAnchor.constraint(equalTo: statusBadge.trailingAnchor, constant: -8),
            statusLabel.centerYAnchor.constraint(equalTo: statusBadge.centerYAnchor),
            
            // Description
            descriptionLabel.topAnchor.constraint(equalTo: teamNameLabel.bottomAnchor, constant: 6),
            descriptionLabel.leadingAnchor.constraint(equalTo: containerView.leadingAnchor, constant: 12),
            descriptionLabel.trailingAnchor.constraint(equalTo: chevronImageView.leadingAnchor, constant: -12),
            
            // Date
            submittedDateLabel.leadingAnchor.constraint(equalTo: containerView.leadingAnchor, constant: 12),
            submittedDateLabel.bottomAnchor.constraint(equalTo: containerView.bottomAnchor, constant: -12),
            
            // Chevron
            chevronImageView.trailingAnchor.constraint(equalTo: containerView.trailingAnchor, constant: -12),
            chevronImageView.centerYAnchor.constraint(equalTo: containerView.centerYAnchor),
            chevronImageView.widthAnchor.constraint(equalToConstant: 12),
            chevronImageView.heightAnchor.constraint(equalToConstant: 12)
        ])

        teamNameTopToTitleConstraint = teamNameLabel.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 2)
        teamNameTopToContainerConstraint = teamNameLabel.topAnchor.constraint(equalTo: containerView.topAnchor, constant: 12)
        teamNameTopToTitleConstraint?.isActive = true

        submittedDateTopToDescriptionConstraint = submittedDateLabel.topAnchor.constraint(equalTo: descriptionLabel.bottomAnchor, constant: 8)
        submittedDateTopToTeamNameConstraint = submittedDateLabel.topAnchor.constraint(equalTo: teamNameLabel.bottomAnchor, constant: 8)
        submittedDateTopToTitleConstraint = submittedDateLabel.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 8)
        submittedDateTopToDescriptionConstraint?.isActive = true
    }

    // MARK: - Configuration
    func configure(with submission: Submission, teamName: String? = nil, isOrganizerView: Bool = false) {
        titleLabel.text = submission.title

        let trimmedTeamName = teamName?.trimmingCharacters(in: .whitespacesAndNewlines)
        let resolvedTeamName = (trimmedTeamName?.isEmpty == false) ? trimmedTeamName! : "Unknown Team"
        teamNameLabel.text = isOrganizerView ? resolvedTeamName : "Team: \(resolvedTeamName)"
        teamNameLabel.isHidden = false

        titleLabel.isHidden = isOrganizerView
        teamNameLabel.font = isOrganizerView ? .boldSystemFont(ofSize: 16) : .systemFont(ofSize: 12)
        teamNameLabel.textColor = isOrganizerView ? .white : UIColor(white: 0.55, alpha: 1.0)

        descriptionLabel.text = submission.description
        descriptionLabel.isHidden = isOrganizerView

        teamNameTopToTitleConstraint?.isActive = !isOrganizerView
        teamNameTopToContainerConstraint?.isActive = isOrganizerView

        submittedDateTopToDescriptionConstraint?.isActive = !isOrganizerView
        submittedDateTopToTeamNameConstraint?.isActive = isOrganizerView
        submittedDateTopToTitleConstraint?.isActive = false
        
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        submittedDateLabel.text = "Submitted: \(formatter.string(from: submission.submittedAt))"
        
        statusLabel.text = submission.status.rawValue.uppercased()
        statusBadge.isHidden = isOrganizerView
        
        switch submission.status {
        case .draft:
            statusBadge.backgroundColor = .gray
        case .submitted:
            statusBadge.backgroundColor = .blue
        case .underReview:
            statusBadge.backgroundColor = .orange
        case .reviewed:
            statusBadge.backgroundColor = .green
        }
    }
}

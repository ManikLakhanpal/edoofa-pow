//
//  OrganizerTeamTableViewCell.swift
//  HackMate
//
//  Created for organizer teams list.
//

import UIKit

final class OrganizerTeamTableViewCell: UITableViewCell {

    private let containerView = UIView()
    private let teamIconImageView = UIImageView()
    private let teamNameLabel = UILabel()
    private let leaderNameLabel = UILabel()
    private let memberCountLabel = UILabel()
    private let chevronImageView = UIImageView()

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        setupUI()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        teamNameLabel.text = nil
        leaderNameLabel.text = nil
        memberCountLabel.text = nil
        teamIconImageView.image = nil
    }

    private func setupUI() {
        backgroundColor = .clear
        contentView.backgroundColor = .clear
        selectionStyle = .none

        containerView.backgroundColor = UIColor(red: 0.11, green: 0.12, blue: 0.18, alpha: 1.0)
        containerView.layer.cornerRadius = 12
        containerView.clipsToBounds = true
        containerView.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(containerView)

        teamIconImageView.contentMode = .scaleAspectFill
        teamIconImageView.layer.cornerRadius = 24
        teamIconImageView.clipsToBounds = true
        teamIconImageView.translatesAutoresizingMaskIntoConstraints = false
        containerView.addSubview(teamIconImageView)

        teamNameLabel.font = .boldSystemFont(ofSize: 16)
        teamNameLabel.textColor = .white
        teamNameLabel.translatesAutoresizingMaskIntoConstraints = false
        containerView.addSubview(teamNameLabel)

        leaderNameLabel.font = .systemFont(ofSize: 14)
        leaderNameLabel.textColor = UIColor(white: 0.7, alpha: 1.0)
        leaderNameLabel.translatesAutoresizingMaskIntoConstraints = false
        containerView.addSubview(leaderNameLabel)

        memberCountLabel.font = .systemFont(ofSize: 12)
        memberCountLabel.textColor = UIColor(white: 0.6, alpha: 1.0)
        memberCountLabel.translatesAutoresizingMaskIntoConstraints = false
        containerView.addSubview(memberCountLabel)

        chevronImageView.image = UIImage(systemName: "chevron.right")
        chevronImageView.tintColor = .gray
        chevronImageView.contentMode = .scaleAspectFit
        chevronImageView.translatesAutoresizingMaskIntoConstraints = false
        containerView.addSubview(chevronImageView)

        NSLayoutConstraint.activate([
            containerView.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 6),
            containerView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16),
            containerView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -16),
            containerView.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -6),

            teamIconImageView.topAnchor.constraint(equalTo: containerView.topAnchor, constant: 12),
            teamIconImageView.leadingAnchor.constraint(equalTo: containerView.leadingAnchor, constant: 12),
            teamIconImageView.widthAnchor.constraint(equalToConstant: 48),
            teamIconImageView.heightAnchor.constraint(equalToConstant: 48),

            teamNameLabel.topAnchor.constraint(equalTo: containerView.topAnchor, constant: 12),
            teamNameLabel.leadingAnchor.constraint(equalTo: teamIconImageView.trailingAnchor, constant: 12),
            teamNameLabel.trailingAnchor.constraint(lessThanOrEqualTo: chevronImageView.leadingAnchor, constant: -8),

            leaderNameLabel.topAnchor.constraint(equalTo: teamNameLabel.bottomAnchor, constant: 4),
            leaderNameLabel.leadingAnchor.constraint(equalTo: teamNameLabel.leadingAnchor),

            memberCountLabel.topAnchor.constraint(equalTo: leaderNameLabel.bottomAnchor, constant: 4),
            memberCountLabel.leadingAnchor.constraint(equalTo: teamNameLabel.leadingAnchor),
            memberCountLabel.bottomAnchor.constraint(equalTo: containerView.bottomAnchor, constant: -12),

            chevronImageView.trailingAnchor.constraint(equalTo: containerView.trailingAnchor, constant: -12),
            chevronImageView.centerYAnchor.constraint(equalTo: containerView.centerYAnchor),
            chevronImageView.widthAnchor.constraint(equalToConstant: 12),
            chevronImageView.heightAnchor.constraint(equalToConstant: 12)
        ])
    }

    func configure(teamName: String, leaderName: String, memberCount: Int, maxMembers: Int, teamIcon: UIImage?) {
        teamNameLabel.text = teamName
        leaderNameLabel.text = "Leader: \(leaderName)"
        memberCountLabel.text = "\(memberCount) of \(maxMembers) members"
        teamIconImageView.image = teamIcon ?? UIImage(systemName: "person.3.fill")
        teamIconImageView.tintColor = teamIcon == nil ? UIColor(white: 0.6, alpha: 1.0) : nil
    }
}

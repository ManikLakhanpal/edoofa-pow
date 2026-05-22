//
//  MyHackathonTableViewCell.swift
//  HackMate
//
//  Created by Aniket Singla on 22/11/25.
//

import UIKit

class MyHackathonTableViewCell: UITableViewCell {
    
    // MARK: - Outlets
    @IBOutlet weak var containerView: UIView!
    @IBOutlet weak var categoryLabel: UILabel!
    @IBOutlet weak var titleLabel: UILabel!
    @IBOutlet weak var dateTypeLabel: UILabel!
    @IBOutlet weak var teamSizeLabel: UILabel!
    @IBOutlet weak var thumbnailImageView: UIImageView!
    @IBOutlet weak var chevronImageView: UIImageView!
    
    // MARK: - Properties
    var onViewDetailsTapped: (() -> Void)?
    
    // MARK: - Lifecycle
    override func awakeFromNib() {
        super.awakeFromNib()
        setupUI()
    }
    
    override func prepareForReuse() {
        super.prepareForReuse()
        thumbnailImageView.image = nil
        titleLabel.text = nil
        dateTypeLabel.text = nil
        teamSizeLabel.text = nil
        categoryLabel.text = "Hackathon"
        onViewDetailsTapped = nil
    }
    
    override func setSelected(_ selected: Bool, animated: Bool) {
        super.setSelected(selected, animated: animated)
        // No selection style needed
    }
    
    // MARK: - Setup
    private func setupUI() {
        backgroundColor = .clear
        contentView.backgroundColor = .clear
        selectionStyle = .none
        
        // Container view styling
        containerView.backgroundColor = UIColor(red: 0.103, green: 0.110, blue: 0.194, alpha: 1.0)
        containerView.layer.cornerRadius = 16
        containerView.clipsToBounds = true
        
        // Category label
        categoryLabel.font = UIFont.systemFont(ofSize: 13)
        categoryLabel.textColor = UIColor(red: 0.6, green: 0.6, blue: 0.6, alpha: 1.0)
        categoryLabel.text = "Hackathon"
        
        // Title label
        titleLabel.font = UIFont.boldSystemFont(ofSize: 22)
        titleLabel.textColor = .white
        titleLabel.numberOfLines = 2
        
        // Date/Type label
        dateTypeLabel.font = UIFont.systemFont(ofSize: 15)
        dateTypeLabel.textColor = UIColor(red: 0.6, green: 0.6, blue: 0.6, alpha: 1.0)
        
        // Team Size label
        teamSizeLabel.font = UIFont.systemFont(ofSize: 13)
        teamSizeLabel.textColor = UIColor(red: 0.6, green: 0.6, blue: 0.6, alpha: 1.0)
        
        // Thumbnail image
        thumbnailImageView.contentMode = .scaleAspectFill
        thumbnailImageView.layer.cornerRadius = 12
        thumbnailImageView.layer.masksToBounds = true
        
        // Chevron image
        let chevronConfig = UIImage.SymbolConfiguration(pointSize: 20, weight: .regular)
        chevronImageView.image = UIImage(systemName: "chevron.right", withConfiguration: chevronConfig)
        chevronImageView.tintColor = UIColor(red: 0.6, green: 0.6, blue: 0.6, alpha: 1.0)
        chevronImageView.contentMode = .scaleAspectFit
    }
    
    // MARK: - Configuration
    func configure(with hackathon: Hackathon, onViewDetails: @escaping () -> Void) {
        titleLabel.text = hackathon.name
        
        // Format date - "Nov 10–12 • Online"
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "MMM d"
        let startDate = dateFormatter.string(from: hackathon.dates.start)
        let endDate = dateFormatter.string(from: hackathon.dates.end)
        
        // Format type properly: "Onsite" -> "In-person"
        var typeString = hackathon.type.rawValue
        if typeString == "Onsite" {
            typeString = "In-person"
        }
        
        dateTypeLabel.text = "\(startDate)–\(endDate) • \(typeString)"
        
        // Set team size
        if hackathon.teamSize == 1 {
            teamSizeLabel.text = "Team size: Solo"
        } else {
            teamSizeLabel.text = "Team size: 1-\(hackathon.teamSize)"
        }
        
        thumbnailImageView.loadHackathonBanner(from: hackathon.bannerImage)
        
        onViewDetailsTapped = onViewDetails
    }
}

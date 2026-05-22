//
//  CategoryFilterCell.swift
//  HackMate
//
//  Created by Ankit Bansal on 21/11/25.
//

import UIKit

class CategoryFilterCell: UICollectionViewCell {
    
    // MARK: - Outlets
    @IBOutlet weak var containerView: UIView!
    @IBOutlet weak var titleButton: UIButton!
    
    // MARK: - Properties
    var onTap: (() -> Void)?
    
    // MARK: - Lifecycle
    override func awakeFromNib() {
        super.awakeFromNib()
        setupUI()
    }
    
    override func prepareForReuse() {
        super.prepareForReuse()
        titleButton.setTitle(nil, for: .normal)
        applyDeselectedStyle()
    }
    
    // MARK: - Setup
    private func setupUI() {
        containerView.layer.cornerRadius = 16
        containerView.clipsToBounds = true
        
        // Configure button to prevent text truncation
        titleButton.titleLabel?.lineBreakMode = .byClipping
        titleButton.titleLabel?.adjustsFontSizeToFitWidth = false
        titleButton.contentEdgeInsets = UIEdgeInsets(top: 0, left: 12, bottom: 0, right: 12)
        
        // Add button action for immediate tap response
        titleButton.addTarget(self, action: #selector(buttonTapped), for: .touchUpInside)
        
        applyDeselectedStyle()
    }
    
    @objc private func buttonTapped() {
        onTap?()
    }
    
    private func applySelectedStyle() {
        containerView.backgroundColor = UIColor(red: 0.357, green: 0.388, blue: 0.917, alpha: 1.0)
        titleButton.setTitleColor(.white, for: .normal)
        titleButton.titleLabel?.font = UIFont.systemFont(ofSize: 14, weight: .semibold)
    }
    
    private func applyDeselectedStyle() {
        containerView.backgroundColor = UIColor(red: 0.118, green: 0.125, blue: 0.216, alpha: 1.0)
        titleButton.setTitleColor(UIColor(red: 0.7, green: 0.7, blue: 0.7, alpha: 1.0), for: .normal)
        titleButton.titleLabel?.font = UIFont.systemFont(ofSize: 14, weight: .medium)
    }
    
    // MARK: - Configuration
    func configure(with title: String, isSelected: Bool = false, onTap: (() -> Void)? = nil) {
        titleButton.setTitle(title, for: .normal)
        self.onTap = onTap
        
        if isSelected {
            applySelectedStyle()
        } else {
            applyDeselectedStyle()
        }
    }
}


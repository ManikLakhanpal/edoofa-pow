//
//  SkillTagCell.swift
//  HackMate
//
//  Created by Manik Lakhanpal on 18/11/25.
//

import UIKit

class SkillTagCell: UICollectionViewCell {
    
    private let label: UILabel = {
        let label = UILabel()
        label.font = UIFont.systemFont(ofSize: 15, weight: .medium)
        label.textAlignment = .center
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        setupUI()
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupUI()
    }
    
    private func setupUI() {
        contentView.addSubview(label)
        contentView.layer.cornerRadius = 8
        contentView.clipsToBounds = true
        
        NSLayoutConstraint.activate([
            label.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 12),
            label.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -12),
            label.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 8),
            label.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -8)
        ])
    }
    
    func configure(with skill: String, isSelected: Bool) {
        label.text = skill
        
        if isSelected {
            contentView.backgroundColor = UIColor(red: 0.3, green: 0.345, blue: 0.758, alpha: 1.0)
            label.textColor = .white
        } else {
            contentView.backgroundColor = UIColor(red: 0.103, green: 0.110, blue: 0.194, alpha: 1.0)
            label.textColor = UIColor(white: 0.8, alpha: 1.0)
        }
    }
    
    override func prepareForReuse() {
        super.prepareForReuse()
        label.text = nil
    }
}


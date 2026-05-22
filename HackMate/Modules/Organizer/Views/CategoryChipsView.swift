//
//  CategoryChipsView.swift
//  HackMate
//
//  Wrapping chip view using UIStackView for hackathon categories.
//

import UIKit

final class CategoryChipsView: UIView {

    var categories: [String] = [] {
        didSet {
            setNeedsLayout()
        }
    }

    private let verticalStackView: UIStackView = {
        let sv = UIStackView()
        sv.axis = .vertical
        sv.spacing = 8
        sv.alignment = .leading
        sv.translatesAutoresizingMaskIntoConstraints = false
        return sv
    }()

    private var lastBuiltWidth: CGFloat = 0
    private var lastBuiltCategories: [String] = []

    override init(frame: CGRect) {
        super.init(frame: frame)
        setupUI()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupUI()
    }

    private func setupUI() {
        addSubview(verticalStackView)
        NSLayoutConstraint.activate([
            verticalStackView.topAnchor.constraint(equalTo: topAnchor),
            verticalStackView.leadingAnchor.constraint(equalTo: leadingAnchor),
            verticalStackView.trailingAnchor.constraint(equalTo: trailingAnchor),
            verticalStackView.bottomAnchor.constraint(equalTo: bottomAnchor)
        ])
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        rebuildChipsIfNeeded()
    }

    private func rebuildChipsIfNeeded() {
        let availableWidth = bounds.width
        if categories.isEmpty {
            verticalStackView.arrangedSubviews.forEach { $0.removeFromSuperview() }
            lastBuiltWidth = 0
            lastBuiltCategories = []
            return
        }
        guard availableWidth > 0 else {
            setNeedsLayout()
            return
        }

        if abs(lastBuiltWidth - availableWidth) < 1 && lastBuiltCategories == categories {
            return
        }
        lastBuiltWidth = availableWidth
        lastBuiltCategories = categories

        verticalStackView.arrangedSubviews.forEach { $0.removeFromSuperview() }

        let chipSpacing: CGFloat = 8
        let chipPadding: CGFloat = 12
        let font = UIFont.systemFont(ofSize: 14, weight: .medium)

        var currentRow = makeHorizontalStackView()
        var currentRowWidth: CGFloat = 0

        for category in categories {
            let chipWidth = (category as NSString).size(withAttributes: [.font: font]).width + chipPadding * 2
            let neededWidth = chipWidth + (currentRow.arrangedSubviews.isEmpty ? 0 : chipSpacing)

            if currentRowWidth + neededWidth > availableWidth && !currentRow.arrangedSubviews.isEmpty {
                verticalStackView.addArrangedSubview(currentRow)
                currentRow = makeHorizontalStackView()
                currentRowWidth = 0
            }

            let chipView = makeChipView(text: category)
            currentRow.addArrangedSubview(chipView)
            currentRowWidth += neededWidth
        }

        if !currentRow.arrangedSubviews.isEmpty {
            verticalStackView.addArrangedSubview(currentRow)
        }
    }

    private func makeHorizontalStackView() -> UIStackView {
        let sv = UIStackView()
        sv.axis = .horizontal
        sv.spacing = 8
        sv.alignment = .center
        sv.distribution = .fill
        return sv
    }

    private func makeChipView(text: String) -> UIView {
        let label = UILabel()
        label.text = text
        label.font = UIFont.systemFont(ofSize: 14, weight: .medium)
        label.textColor = .white
        label.numberOfLines = 1

        let container = UIView()
        container.backgroundColor = UIColor.systemIndigo.withAlphaComponent(0.18)
        container.layer.cornerRadius = 12
        container.clipsToBounds = true
        container.addSubview(label)

        label.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            label.topAnchor.constraint(equalTo: container.topAnchor, constant: 6),
            label.bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -6),
            label.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 12),
            label.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -12)
        ])
        return container
    }
}

//
//  HackathonOverviewViewController.swift
//  HackMate
//
//  Created by Manik Lakhanpal on 17/12/25.
//

import UIKit
import ObjectiveC
import XLPagerTabStrip

private var prizeTapClosureKey: UInt8 = 0

class HackathonOverviewViewController: UIViewController, IndicatorInfoProvider {

    private let hackathon: Hackathon

    private let stackView = UIStackView()

    init(hackathon: Hackathon) {
        self.hackathon = hackathon
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        configureContent()
        view.backgroundColor = UIColor(red: 0.06, green: 0.07, blue: 0.11, alpha: 1.0)
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        let contentHeight = stackView.frame.maxY + 20
        NotificationCenter.default.post(
            name: .hackathonTabContentHeightDidChange,
            object: nil,
            userInfo: ["height": contentHeight, "viewController": self]
        )
    }

    private func setupUI() {
        view.addSubview(stackView)
        stackView.translatesAutoresizingMaskIntoConstraints = false

        NSLayoutConstraint.activate([
            stackView.topAnchor.constraint(equalTo: view.topAnchor, constant: 20),
            stackView.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            stackView.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16)
        ])

        stackView.axis = .vertical
        stackView.spacing = 24
    }

    private func configureContent() {
        // About Section
        addSection(header: "About", text: hackathon.description)

        // Rules Section
        if !hackathon.rules.isEmpty {
            addSection(header: "Rules", text: hackathon.rules.joined(separator: "\n"))
        }

        // Prizes Section
        if let prizes = hackathon.prizes, !prizes.isEmpty {
            // Wrap header + cards in one tight section so the outer stack's
            // 24-pt spacing does not insert an extra gap between them.
            let sectionStack = UIStackView()
            sectionStack.axis = .vertical
            sectionStack.spacing = 8

            let headerLabel = UILabel()
            headerLabel.text = "Prizes"
            headerLabel.font = .boldSystemFont(ofSize: 20)
            headerLabel.textColor = .white
            sectionStack.addArrangedSubview(headerLabel)

            for (index, prize) in prizes.enumerated() {
                let place = index == 0 ? "1st" : (index == 1 ? "2nd" : "3rd")
                let hasAnnouncedPrize = !prize.image.isEmpty
                let imageURLOrAsset = hasAnnouncedPrize ? prize.image : nil

                let cardTitle: String
                if hasAnnouncedPrize {
                    cardTitle = formatPrizeText(place: place, description: prize.description)
                } else {
                    cardTitle = "\(place.capitalized) Place: No prize yet"
                }

                let onTap: (() -> Void)?
                if hasAnnouncedPrize {
                    onTap = { [weak self] in
                        self?.showPrizeImagePreview(imageURLOrAsset: imageURLOrAsset)
                    }
                } else {
                    onTap = nil
                }

                let prizeView = createPrizeView(title: cardTitle, imageURLOrAsset: imageURLOrAsset, onTap: onTap)
                sectionStack.addArrangedSubview(prizeView)
            }

            stackView.addArrangedSubview(sectionStack)
        } else {
            // Empty state when prizes are missing/empty.
            let sectionStack = UIStackView()
            sectionStack.axis = .vertical
            sectionStack.spacing = 8

            let headerLabel = UILabel()
            headerLabel.text = "Prizes"
            headerLabel.font = .boldSystemFont(ofSize: 20)
            headerLabel.textColor = .white
            sectionStack.addArrangedSubview(headerLabel)

            let emptyLabel = UILabel()
            emptyLabel.text = "No prizes announced yet."
            emptyLabel.font = .systemFont(ofSize: 15)
            emptyLabel.textColor = UIColor(white: 0.6, alpha: 1.0)
            emptyLabel.numberOfLines = 0
            sectionStack.addArrangedSubview(emptyLabel)

            stackView.addArrangedSubview(sectionStack)
        }

    }

    private func addSection(header: String, text: String) {
        addHeaderLabel(text: header)
        addBodyLabel(text: text)
    }

    private func addHeaderLabel(text: String) {
        let label = UILabel()
        label.text = text
        label.font = .boldSystemFont(ofSize: 20)
        label.textColor = .white
        stackView.addArrangedSubview(label)
    }

    private func addBodyLabel(text: String) {
        let label = UILabel()
        label.text = text
        label.font = .systemFont(ofSize: 15)
        label.textColor = UIColor(white: 0.8, alpha: 1.0)
        label.numberOfLines = 0
        stackView.addArrangedSubview(label)
    }
    
    @objc private func handlePrizeTap(_ gesture: UITapGestureRecognizer) {
        guard let view = gesture.view,
              let closure = objc_getAssociatedObject(view, &prizeTapClosureKey) as? () -> Void else { return }
        closure()
    }

    private func showPrizeImagePreview(imageURLOrAsset: String?) {
        let previewVC = PrizeImagePreviewViewController(imageURLOrAsset: imageURLOrAsset)
        previewVC.modalPresentationStyle = .overFullScreen
        previewVC.modalTransitionStyle = .crossDissolve
        present(previewVC, animated: true)
    }

    private func createPrizeView(title: String, imageURLOrAsset: String?, onTap: (() -> Void)?) -> UIView {
        let container = UIView()
        container.backgroundColor = UIColor(red: 0.1, green: 0.11, blue: 0.19, alpha: 1.0)
        container.layer.cornerRadius = 12
        container.isUserInteractionEnabled = onTap != nil
        container.alpha = onTap != nil ? 1.0 : 0.6

        if let onTap {
            objc_setAssociatedObject(container, &prizeTapClosureKey, onTap, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
            let tap = UITapGestureRecognizer(target: self, action: #selector(handlePrizeTap(_:)))
            container.addGestureRecognizer(tap)
        }

        let stack = UIStackView()
        stack.axis = .horizontal
        stack.spacing = 12
        stack.alignment = .center
        stack.translatesAutoresizingMaskIntoConstraints = false
        
        let imageView = UIImageView()
        imageView.translatesAutoresizingMaskIntoConstraints = false
        imageView.heightAnchor.constraint(equalToConstant: 40).isActive = true
        imageView.widthAnchor.constraint(equalToConstant: 40).isActive = true
        imageView.contentMode = .scaleAspectFit
        imageView.clipsToBounds = true
        let trophyPlaceholder = UIImage(systemName: "trophy")
        imageView.loadImage(from: imageURLOrAsset, placeholder: trophyPlaceholder, placeholderTintColor: .yellow)

        let label = UILabel()
        label.text = title
        label.font = .boldSystemFont(ofSize: 16)
        label.textColor = .white
        label.numberOfLines = 2
        
        stack.addArrangedSubview(imageView)
        stack.addArrangedSubview(label)
        
        container.addSubview(stack)
        
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: container.topAnchor, constant: 12),
            stack.bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -12),
            stack.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 16),
            stack.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -16)
        ])
        
        return container
    }

    private func formatPrizeText(place: String, description: String) -> String {
        let prizeText = description.replacingOccurrences(of: "$", with: "₹")
        if prizeText.contains(place) {
            return prizeText
        } else {
            return "\(place) Place: \(prizeText)"
        }
    }

    // MARK: - IndicatorInfoProvider
    func indicatorInfo(for pagerTabStripController: PagerTabStripViewController) -> IndicatorInfo {
        return IndicatorInfo(title: "Overview")
    }
}

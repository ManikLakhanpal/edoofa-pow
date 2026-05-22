//
//  PrizeImagePreviewViewController.swift
//  HackMate
//
//  Full-screen preview of a prize image with close button.
//

import UIKit

class PrizeImagePreviewViewController: UIViewController {

    private let imageURLOrAsset: String?
    private let placeholder = UIImage(systemName: "trophy")

    private let imageView: UIImageView = {
        let iv = UIImageView()
        iv.translatesAutoresizingMaskIntoConstraints = false
        iv.contentMode = .scaleAspectFit
        iv.clipsToBounds = true
        return iv
    }()

    private lazy var closeButton: UIButton = {
        let config = UIImage.SymbolConfiguration(pointSize: 20, weight: .semibold)
        let image = UIImage(systemName: "xmark.circle.fill", withConfiguration: config)
        let button = UIButton(type: .system)
        button.translatesAutoresizingMaskIntoConstraints = false
        button.setImage(image, for: .normal)
        button.tintColor = .white
        button.addTarget(self, action: #selector(closeTapped), for: .touchUpInside)
        return button
    }()

    init(imageURLOrAsset: String?) {
        self.imageURLOrAsset = imageURLOrAsset
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UIColor.black.withAlphaComponent(0.9)
        view.addSubview(imageView)
        view.addSubview(closeButton)

        let hasImage = !(imageURLOrAsset?.isEmpty ?? true)

        NSLayoutConstraint.activate([
            imageView.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            imageView.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            imageView.leadingAnchor.constraint(greaterThanOrEqualTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 24),
            imageView.trailingAnchor.constraint(lessThanOrEqualTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -24),
            imageView.topAnchor.constraint(greaterThanOrEqualTo: view.safeAreaLayoutGuide.topAnchor, constant: 60),
            imageView.bottomAnchor.constraint(lessThanOrEqualTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -24),

            closeButton.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 16),
            closeButton.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -16),
            closeButton.widthAnchor.constraint(equalToConstant: 44),
            closeButton.heightAnchor.constraint(equalToConstant: 44)
        ])

        if hasImage {
            imageView.isHidden = false
            imageView.loadImage(from: imageURLOrAsset, placeholder: placeholder, placeholderTintColor: .yellow)
        } else {
            imageView.isHidden = true

            let emptyLabel = UILabel()
            emptyLabel.text = "No prize announced yet."
            emptyLabel.font = .boldSystemFont(ofSize: 16)
            emptyLabel.textColor = .white
            emptyLabel.textAlignment = .center
            emptyLabel.numberOfLines = 0
            emptyLabel.translatesAutoresizingMaskIntoConstraints = false

            view.addSubview(emptyLabel)

            NSLayoutConstraint.activate([
                emptyLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
                emptyLabel.centerYAnchor.constraint(equalTo: view.centerYAnchor)
            ])
        }
    }

    @objc private func closeTapped() {
        dismiss(animated: true)
    }
}

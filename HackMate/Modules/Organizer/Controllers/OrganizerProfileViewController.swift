//
//  OrganizerProfileViewController.swift
//  HackMate
//
//  Displays the organizer's profile with data from setup.
//

import UIKit

class OrganizerProfileViewController: UIViewController {

    // MARK: - Outlets
    @IBOutlet weak var logoImageView: UIImageView!
    @IBOutlet weak var organizationNameLabel: UILabel!
    @IBOutlet weak var contactEmailLabel: UILabel!
    @IBOutlet weak var descriptionLabel: UILabel!
    @IBOutlet weak var verifiedBadgeImageView: UIImageView!
    @IBOutlet weak var hackathonsCountLabel: UILabel!
    @IBOutlet weak var participantsCountLabel: UILabel!
    @IBOutlet weak var activeEventsCountLabel: UILabel!
    @IBOutlet weak var websiteButton: UIButton!
    @IBOutlet weak var githubButton: UIButton!
    @IBOutlet weak var linkedinButton: UIButton!
    @IBOutlet weak var twitterButton: UIButton!

    // MARK: - Properties
    private var organization: Organization?

    // MARK: - Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        if let lv = logoImageView { lv.layer.cornerRadius = lv.bounds.width / 2 }
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        loadProfileData()
    }

    // MARK: - Setup
    private func setupUI() {
        view.backgroundColor = UIColor(red: 0.071, green: 0.071, blue: 0.125, alpha: 1.0)
        navigationController?.navigationBar.prefersLargeTitles = true
        navigationController?.navigationBar.largeTitleTextAttributes = [.foregroundColor: UIColor.white]
        navigationController?.navigationBar.tintColor = .white

        logoImageView?.clipsToBounds = true
        logoImageView?.contentMode = .scaleAspectFill
        logoImageView?.backgroundColor = UIColor(white: 0.2, alpha: 1.0)
    }

    // MARK: - Data Loading
    private func loadProfileData() {
        Task {
            if OrganizationDataModel.shared.getCurrentOrganization() == nil {
                try? await OrganizationDataModel.shared.fetchOrganizationsFromSupabase()
            }
            if OrganizationDataModel.shared.getCurrentOrganization() == nil,
               let authId = await SupabaseManager.shared.currentAuthUserId(),
               let org = try? await SupabaseDataService.shared.fetchOrganizationByAuthId(authId) {
                await MainActor.run {
                    OrganizationDataModel.shared.setCurrentOrganization(org)
                }
            }
            await MainActor.run {
                organization = OrganizationDataModel.shared.getCurrentOrganization()
                populateUI()
            }
        }
    }

    private func populateUI() {
        guard let org = organization else {
            organizationNameLabel?.text = "Organization"
            contactEmailLabel?.text = ""
            descriptionLabel?.text = ""
            hackathonsCountLabel?.text = "0"
            participantsCountLabel?.text = "0"
            activeEventsCountLabel?.text = "0"
            updateSocialButtons(urls: nil)
            return
        }

        organizationNameLabel?.text = org.organizationName
        contactEmailLabel?.text = org.contactEmail
        descriptionLabel?.text = org.description ?? ""
        descriptionLabel?.isHidden = (org.description?.isEmpty ?? true)

        verifiedBadgeImageView?.isHidden = !org.verified

        // Stats: hackathons created by this organizer
        let allHackathons = HackathonDataModel.shared.getAllHackathons()
        let myHackathons = allHackathons.filter { $0.organizerId == org.id }
        let hackathonsCount = myHackathons.count

        let now = Date()
        let activeHackathons = myHackathons.filter { $0.dates.start <= now && $0.dates.end >= now }
        let activeCount = activeHackathons.count

        var participantsCount = 0
        for h in myHackathons {
            participantsCount += (h.currentParticipants ?? 0)
        }

        hackathonsCountLabel?.text = "\(hackathonsCount)"
        participantsCountLabel?.text = "\(participantsCount)"
        activeEventsCountLabel?.text = "\(activeCount)"

        // Logo: URL, file path, or placeholder (with shimmer while fetching)
        let logoPlaceholder = UIImage(systemName: "building.2.crop.circle.fill")
        let logoTint = UIColor(white: 0.5, alpha: 1.0)
        if let logo = org.logo, !logo.isEmpty {
            let pathToLoad: String
            if logo.hasPrefix("http") {
                pathToLoad = logo
            } else {
                let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
                pathToLoad = documentsPath.appendingPathComponent(logo).path
            }
            logoImageView?.loadImage(from: pathToLoad, placeholder: logoPlaceholder, placeholderTintColor: logoTint)
        } else {
            logoImageView?.loadImage(from: nil, placeholder: logoPlaceholder, placeholderTintColor: logoTint)
        }

        updateSocialButtons(urls: (website: org.website, github: org.github, linkedin: org.linkedIn, twitter: org.twitter))
    }

    private func updateSocialButtons(urls: (website: String?, github: String?, linkedin: String?, twitter: String?)?) {
        let hasWebsite  = !(urls?.website?.trimmingCharacters(in: .whitespaces).isEmpty ?? true)
        let hasGithub   = !(urls?.github?.trimmingCharacters(in: .whitespaces).isEmpty ?? true)
        let hasLinkedin = !(urls?.linkedin?.trimmingCharacters(in: .whitespaces).isEmpty ?? true)
        let hasTwitter  = !(urls?.twitter?.trimmingCharacters(in: .whitespaces).isEmpty ?? true)

        // Hide the whole row (button's superview) so no empty box remains
        setLinkRow(websiteButton,  visible: hasWebsite)
        setLinkRow(githubButton,   visible: hasGithub)
        setLinkRow(linkedinButton, visible: hasLinkedin)
        setLinkRow(twitterButton,  visible: hasTwitter)
    }

    /// Hides/shows a link row. Hides the button's superview (the storyboard row
    /// container) when not visible so no empty space is left behind.
    private func setLinkRow(_ button: UIButton?, visible: Bool) {
        guard let button else { return }
        // If the button is directly inside a stack view cell / container view, hide that.
        // Fall back to hiding the button itself.
        let rowView = button.superview ?? button
        rowView.isHidden = !visible
        button.isHidden = !visible
    }

    // MARK: - Actions
    @IBAction func websiteButtonTapped(_ sender: UIButton) {
        openURL(organization?.website)
    }

    @IBAction func githubButtonTapped(_ sender: UIButton) {
        openURL(organization?.github)
    }

    @IBAction func linkedinButtonTapped(_ sender: UIButton) {
        openURL(organization?.linkedIn)
    }

    @IBAction func twitterButtonTapped(_ sender: UIButton) {
        openURL(organization?.twitter)
    }

    private func openURL(_ urlString: String?) {
        guard let urlString = urlString?.trimmingCharacters(in: .whitespacesAndNewlines),
              !urlString.isEmpty,
              var url = URL(string: urlString) else { return }
        if url.scheme == nil {
            url = URL(string: "https://\(urlString)") ?? url
        }
        UIApplication.shared.open(url)
    }
}

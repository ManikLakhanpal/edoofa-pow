//
//  HackathonDetailsViewController.swift
//  HackMate
//
//  Created by Ketan Sharma on 18/11/25.
//

import UIKit
import XLPagerTabStrip

class HackathonDetailsViewController: ButtonBarPagerTabStripViewController {

    // MARK: - Outlets
    @IBOutlet weak var heroImageView: UIImageView?
    @IBOutlet weak var dateLabel: UILabel?
    @IBOutlet weak var registerBtn: UIButton?
    @IBOutlet weak var containerHeightConstraint: NSLayoutConstraint?
    
    var hackathon: Hackathon?
    
    private let minContainerHeight: CGFloat = 300
    private let defaultContainerHeight: CGFloat = 600

    override func viewDidLoad() {
        configureButtonBar()
        super.viewDidLoad()
        // Disable swipe-between-tabs so cell swipe-to-delete isn't intercepted
        // by the pager's scroll view. Users navigate tabs via the button bar.
        containerView.isScrollEnabled = false
        setupNavigationBar()
        setupUI()
        // Storyboard defines the share bar button without wiring; assign target/action here.
        navigationItem.rightBarButtonItem?.target = self
        navigationItem.rightBarButtonItem?.action = #selector(shareHackathonTapped)

        observeTabContentHeight()
        observeRegistrationChanges()
    }
    
    deinit {
        NotificationCenter.default.removeObserver(self)
    }
    
    private func observeTabContentHeight() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleTabContentHeightChange(_:)),
            name: .hackathonTabContentHeightDidChange,
            object: nil
        )
    }

    private func observeRegistrationChanges() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleRegistrationDidChange(_:)),
            name: .hackathonRegistrationDidChange,
            object: nil
        )
    }
    
    @objc private func handleTabContentHeightChange(_ notification: Notification) {
        guard let userInfo = notification.userInfo,
              let height = userInfo["height"] as? CGFloat,
              let tabVC = userInfo["viewController"] as? UIViewController else { return }
        // Only update when the notification is from the currently visible tab
        let vcs = viewControllers
        guard currentIndex < vcs.count, vcs[currentIndex] === tabVC else { return }
        let newHeight = max(minContainerHeight, height)
        guard containerHeightConstraint?.constant != newHeight else { return }
        containerHeightConstraint?.constant = newHeight
        view.layoutIfNeeded()
    }

    @objc private func handleRegistrationDidChange(_ notification: Notification) {
        guard let hackathon = hackathon else { return }
        guard let hackathonId = notification.userInfo?["hackathonId"] as? UUID else { return }
        guard hackathonId == hackathon.id else { return }

        updateRegisterButtonState()
        updateAddToCalendarVisibility()
        // Registration state also determines which tabs exist (My Team / Submissions, etc.).
        reloadPagerTabStripView()

        // Fetch fresh hackathon data from the server so the details screen stays up to date.
        Task { [weak self] in
            guard let self = self else { return }
            do {
                let fresh = try await SupabaseEdgeFunctions.invokeFetchHackathon(id: hackathonId)
                await MainActor.run {
                    self.hackathon = fresh
                    self.setupUI()
                }
            } catch {
                // Keep existing UI if refresh fails.
            }
        }
    }
   
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        // Refresh register button state when returning from team creation/join flow
        updateRegisterButtonState()
    }
    
    func configureButtonBar() {
         // ButtonBar customization
         settings.style.buttonBarBackgroundColor = .clear
         settings.style.buttonBarItemBackgroundColor = .clear
         settings.style.selectedBarBackgroundColor = .white
         settings.style.buttonBarItemFont = .boldSystemFont(ofSize: 14)
         settings.style.selectedBarHeight = 2.0
         settings.style.buttonBarMinimumLineSpacing = 0
         settings.style.buttonBarItemTitleColor = .white
         settings.style.buttonBarItemsShouldFillAvailableWidth = true
         settings.style.buttonBarLeftContentInset = 0
         settings.style.buttonBarRightContentInset = 0

         changeCurrentIndexProgressive = { [weak self] (oldCell: ButtonBarViewCell?, newCell: ButtonBarViewCell?, progressPercentage, changeCurrentIndex, animated) in
             guard changeCurrentIndex == true else { return }
             oldCell?.label.textColor = UIColor(red: 0.45, green: 0.48, blue: 0.56, alpha: 1.0)
             newCell?.label.textColor = .white
         }
    }

    @objc private func shareHackathonTapped() {
        guard let hackathon else { return }

        let deepLinkString = "https://hackmate.w16manik.ninja/hackathon/\(hackathon.id.uuidString)"
        guard let deepLinkURL = URL(string: deepLinkString) else { return }

        let shareItems: [Any] = [
            hackathon.name,
            deepLinkURL
        ]

        let activityVC = UIActivityViewController(activityItems: shareItems, applicationActivities: nil)
        if let popover = activityVC.popoverPresentationController {
            popover.barButtonItem = navigationItem.rightBarButtonItem
        }
        present(activityVC, animated: true)
    }

    private func setupNavigationBar() {
        navigationController?.navigationBar.titleTextAttributes = [
            .foregroundColor: UIColor.white
        ]
        navigationController?.navigationBar.largeTitleTextAttributes = [
            .foregroundColor: UIColor.white
        ]
    }

    func setupUI() {
        guard let h = hackathon else { return }

        self.title = h.name
        heroImageView?.loadHackathonBanner(from: h.bannerImage)

        // Date label
        dateLabel?.text = "\(formatted(h.dates.start)) - \(formatted(h.dates.end)) • \(h.type.rawValue)"
        
        // Show or hide the Add to Calendar button based on registration state
        updateAddToCalendarVisibility()
        
        // Fetch Calendar Status only when the user is registered (and the button exists)
        let isRegistered = TeamDataModel.shared.isCurrentUserRegistered(for: h.id)
        if isRegistered {
            Task {
                let addedEventIds = await SupabaseManager.shared.getAddedToCalendarEventIds()
                if addedEventIds.contains(h.id.uuidString) {
                    await MainActor.run {
                        if let btn = self.view.viewWithTag(999) as? UIButton {
                            btn.setImage(UIImage(systemName: "checkmark"), for: .normal)
                            btn.setTitle(" Added to Calendar", for: .normal)
                            btn.backgroundColor = UIColor(red: 0.45, green: 0.48, blue: 0.56, alpha: 1.0)
                            btn.isEnabled = false
                        }
                    }
                }
            }
        }
        
        // Update register button based on registration status
        updateRegisterButtonState()
    }
    
    private func updateAddToCalendarVisibility() {
        guard let hackathon = hackathon else { return }
        
        let isRegistered = TeamDataModel.shared.isCurrentUserRegistered(for: hackathon.id)
        
        if isRegistered {
            setupAddToCalendarButton()
        } else {
            // Remove the button if the user is not registered
            view.viewWithTag(999)?.removeFromSuperview()
        }
    }
    
    private func setupAddToCalendarButton() {
        // Remove if it already exists (in case of reloads)
        view.viewWithTag(999)?.removeFromSuperview()
        
        guard let registerBtn = registerBtn else { return }
        
        let calendarBtn = UIButton(type: .system)
        calendarBtn.tag = 999
        calendarBtn.setImage(UIImage(systemName: "calendar.badge.plus"), for: .normal)
        calendarBtn.setTitle(" Add to Calendar", for: .normal)
        calendarBtn.titleLabel?.font = UIFont.systemFont(ofSize: 12, weight: .semibold)
        calendarBtn.tintColor = .white
        calendarBtn.backgroundColor = UIColor(red: 0.2, green: 0.2, blue: 0.3, alpha: 0.8)
        calendarBtn.layer.cornerRadius = 14
        calendarBtn.contentEdgeInsets = UIEdgeInsets(top: 6, left: 10, bottom: 6, right: 10)
        
        calendarBtn.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(calendarBtn)
        
        // Change constraint so it aligns with the dateLabel vertically, ensuring good spacing from the image
        NSLayoutConstraint.activate([
            calendarBtn.trailingAnchor.constraint(equalTo: registerBtn.trailingAnchor),
            calendarBtn.centerYAnchor.constraint(equalTo: dateLabel!.centerYAnchor)
        ])
        
        calendarBtn.addTarget(self, action: #selector(addToCalendarTapped), for: .touchUpInside)
    }
    
    @objc private func addToCalendarTapped() {
        guard let hackathon = hackathon else { return }
        
        EventKitManager.shared.addEventToCalendar(
            title: hackathon.name,
            startDate: hackathon.dates.start,
            endDate: hackathon.dates.end,
            location: hackathon.location ?? hackathon.type.rawValue,
            notes: hackathon.tagline
        ) { [weak self] success, error in
            DispatchQueue.main.async {
                if success {
                    if let btn = self?.view.viewWithTag(999) as? UIButton {
                        btn.setImage(UIImage(systemName: "checkmark"), for: .normal)
                        btn.setTitle(" Added to Calendar", for: .normal)
                        btn.backgroundColor = UIColor(red: 0.45, green: 0.48, blue: 0.56, alpha: 1.0) // Greyed out like the disabled Register button
                        btn.isEnabled = false
                    }
                    
                    // Save persistently to Supabase
                    Task {
                        try? await SupabaseManager.shared.markEventAsAddedToCalendar(eventId: hackathon.id)
                    }
                    
                    let alert = UIAlertController(title: "Success", message: "Event added to your calendar.", preferredStyle: .alert)
                    alert.addAction(UIAlertAction(title: "OK", style: .default))
                    self?.present(alert, animated: true)
                } else if let error = error {
                    let alert = UIAlertController(title: "Error", message: "Failed to add event: \(error.localizedDescription)", preferredStyle: .alert)
                    alert.addAction(UIAlertAction(title: "OK", style: .default))
                    self?.present(alert, animated: true)
                }
            }
        }
    }
    
    private func updateRegisterButtonState() {
        guard let hackathon = hackathon else { return }
        
        let isRegistered = TeamDataModel.shared.isCurrentUserRegistered(for: hackathon.id)
        let registrationClosed = hackathon.registrationStatus == .closed || hackathon.registrationStatus == .full
        
        if isRegistered {
            // User is already in a team for this hackathon — grey "Registered" button
            registerBtn?.setTitle("Registered", for: .normal)
            registerBtn?.backgroundColor = UIColor(red: 0.45, green: 0.48, blue: 0.56, alpha: 1.0) // Grey
            registerBtn?.isEnabled = true // Keep enabled so tap navigates to My Team
        } else if registrationClosed {
            // Registration is closed — show disabled state
            registerBtn?.setTitle("Registration Closed", for: .normal)
            registerBtn?.backgroundColor = UIColor(red: 0.45, green: 0.48, blue: 0.56, alpha: 1.0) // Grey
            registerBtn?.isEnabled = false
        } else {
            // User can register
            registerBtn?.setTitle("Register", for: .normal)
            registerBtn?.backgroundColor = UIColor(red: 0.357, green: 0.388, blue: 0.918, alpha: 1.0) // Blue
            registerBtn?.isEnabled = true
        }
    }
    
    @IBAction func registerButtonTapped(_ sender: UIButton) {
        AuthGate.requireAuth(from: self) { [weak self] in
            guard let self = self, let hackathon = self.hackathon else { return }
            
            // Block registration when closed or full
            if hackathon.registrationStatus == .closed || hackathon.registrationStatus == .full {
                return
            }
            
            let isRegistered = TeamDataModel.shared.isCurrentUserRegistered(for: hackathon.id)
            
            if isRegistered {
                // Already registered — navigate to My Team tab (index 2)
                self.moveToViewController(at: 2, animated: true)
            } else {
                // Not registered — check for date-overlap conflicts first
                let allHackathons = HackathonDataModel.shared.getAllHackathons()
                if let conflict = TeamDataModel.shared.conflictingRegistration(
                    for: hackathon,
                    allHackathons: allHackathons
                ) {
                    let alert = UIAlertController(
                        title: "Already Registered",
                        message: "You can't register for this hackathon as you are already registered for \"\(conflict.hackathonName)\" which overlaps with these dates.",
                        preferredStyle: .alert
                    )
                    alert.addAction(UIAlertAction(title: "OK", style: .default))
                    self.present(alert, animated: true)
                } else {
                    // No conflict — push FindTeamViewController directly with hackathon context
                    let homeStoryboard = UIStoryboard(name: "Home", bundle: nil)
                    guard let findTeamVC = homeStoryboard.instantiateViewController(withIdentifier: "FindTeamViewController") as? FindTeamViewController else { return }
                    findTeamVC.hackathonId = hackathon.id
                    findTeamVC.hidesBottomBarWhenPushed = true
                    self.navigationController?.pushViewController(findTeamVC, animated: true)
                }
            }
        }
    }
    
    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        if segue.identifier == "ShowJoinTeam",
           let findTeamVC = segue.destination as? FindTeamViewController,
           let hackathonId = sender as? UUID {
            findTeamVC.hackathonId = hackathonId
            findTeamVC.hidesBottomBarWhenPushed = true
        }
    }
    
    private func formatted(_ date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "MMM d"
        return f.string(from: date)
    }

    // MARK: - PagerTabStripDataSource

    override func viewControllers(for pagerTabStripController: PagerTabStripViewController) -> [UIViewController] {
        guard let hackathon = hackathon else { return [] }
        
        let overviewVC = HackathonOverviewViewController(hackathon: hackathon)
        let announcementsVC = HackathonAnnouncementsViewController(hackathonId: hackathon.id)
        
        // Only show My Team, Teammates, and Submissions tabs if the user has registered
        let isRegistered = TeamDataModel.shared.isCurrentUserRegistered(for: hackathon.id)
        if isRegistered {
            let teamsVC = HackathonMyTeamsViewController(hackathonId: hackathon.id)
            let submissionsVC = HackathonSubmissionsViewController(hackathonId: hackathon.id)
            return [overviewVC, announcementsVC, teamsVC, submissionsVC]
        }
        
        return [overviewVC, announcementsVC]
    }
}




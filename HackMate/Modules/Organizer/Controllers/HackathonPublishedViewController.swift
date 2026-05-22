//
//  HackathonPublishedViewController.swift
//  HackMate
//
//  Created by Ankit Bansal on 24/11/25.
//

import UIKit

class HackathonPublishedViewController: UIViewController {
    
    // MARK: - Outlets
    @IBOutlet weak var trophyImageView: UIImageView!
    @IBOutlet weak var titleLabel: UILabel!
    @IBOutlet weak var messageLabel: UILabel!
    @IBOutlet weak var viewHackathonButton: UIButton!
    @IBOutlet weak var backToDashboardButton: UIButton!
    @IBOutlet weak var closeButton: UIButton!
    
    // MARK: - Properties
    var hackathon: Hackathon?
    
    // MARK: - Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
    }
    
    // MARK: - Setup
    private func setupUI() {
        view.backgroundColor = UIColor(red: 0.067, green: 0.071, blue: 0.118, alpha: 1.0)
        
        // Hide navigation bar
        navigationController?.setNavigationBarHidden(true, animated: false)
        
        // Setup trophy icon
        let config = UIImage.SymbolConfiguration(pointSize: 80, weight: .light)
        trophyImageView.image = UIImage(systemName: "trophy.fill", withConfiguration: config)
        trophyImageView.tintColor = UIColor(red: 0.824, green: 0.647, blue: 0.282, alpha: 1.0)
        
        // Setup labels
        titleLabel.text = "Hackathon Published!"
        titleLabel.font = UIFont.boldSystemFont(ofSize: 24)
        titleLabel.textColor = .white
        titleLabel.textAlignment = .center
        
        messageLabel.text = "Your hackathon is now live and visible to\nparticipants."
        messageLabel.font = UIFont.systemFont(ofSize: 16)
        messageLabel.textColor = UIColor(white: 0.7, alpha: 1.0)
        messageLabel.textAlignment = .center
        messageLabel.numberOfLines = 0
        
        // Setup View Hackathon button
        viewHackathonButton.setTitle("View Hackathon", for: .normal)
        viewHackathonButton.setTitleColor(.white, for: .normal)
        viewHackathonButton.titleLabel?.font = UIFont.systemFont(ofSize: 17, weight: .semibold)
        viewHackathonButton.backgroundColor = UIColor(red: 0.3, green: 0.345, blue: 0.758, alpha: 1.0)
        viewHackathonButton.layer.cornerRadius = 12
        viewHackathonButton.clipsToBounds = true
        
        // Setup Back to Dashboard button
        backToDashboardButton.setTitle("Back to Dashboard", for: .normal)
        backToDashboardButton.setTitleColor(.white, for: .normal)
        backToDashboardButton.titleLabel?.font = UIFont.systemFont(ofSize: 17, weight: .medium)
        backToDashboardButton.backgroundColor = .clear
        
        // Setup close button
        let closeConfig = UIImage.SymbolConfiguration(pointSize: 20, weight: .medium)
        closeButton.setImage(UIImage(systemName: "xmark", withConfiguration: closeConfig), for: .normal)
        closeButton.tintColor = .white
        closeButton.backgroundColor = UIColor(white: 1.0, alpha: 0.1)
        closeButton.layer.cornerRadius = 20
        closeButton.clipsToBounds = true
    }
    // MARK: - Actions
    @IBAction func viewHackathonTapped(_ sender: UIButton) {
        // Switch to Home tab and navigate to ViewHackathonViewController
        if let tabBarController = self.tabBarController {
            navigateToViewHackathon(from: tabBarController)
        } else if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
                  let window = windowScene.windows.first,
                  let rootTabBar = window.rootViewController as? UITabBarController {
            // Modal case: dismiss the Create Hackathon modal, then navigate
            let hackathonData = self.hackathon
            navigationController?.presentingViewController?.dismiss(animated: true) {
                rootTabBar.selectedIndex = 0
                guard let homeNav = rootTabBar.viewControllers?[0] as? UINavigationController else { return }
                homeNav.popToRootViewController(animated: false)
                let storyboard = UIStoryboard(name: "CreateHackathon", bundle: nil)
                if let viewHackathonVC = storyboard.instantiateViewController(withIdentifier: "ViewHackathonViewController") as? ViewHackathonViewController {
                    viewHackathonVC.hackathon = hackathonData
                    homeNav.pushViewController(viewHackathonVC, animated: true)
                }
            }
        }
    }
    
    private func navigateToViewHackathon(from tabBarController: UITabBarController) {
        // Capture hackathon data before any async operations
        guard let hackathonData = self.hackathon else {
            print("⚠️ Warning: hackathon data is nil, cannot navigate to view")
            return
        }
        
        // Switch to Home tab (index 0)
        tabBarController.selectedIndex = 0
        
        // Get the navigation controller for the Home tab
        guard let navigationController = tabBarController.viewControllers?[0] as? UINavigationController else {
            return
        }
        
        // Pop to root first to ensure clean navigation stack
        navigationController.popToRootViewController(animated: false)
        
        // Load ViewHackathonViewController from CreateHackathon storyboard
        let storyboard = UIStoryboard(name: "CreateHackathon", bundle: nil)
        if let viewHackathonVC = storyboard.instantiateViewController(withIdentifier: "ViewHackathonViewController") as? ViewHackathonViewController {
            // Use the captured hackathon data
            viewHackathonVC.hackathon = hackathonData
            
            // Push the view controller with animation
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                navigationController.pushViewController(viewHackathonVC, animated: true)
            }
        }
    }
    
    @IBAction func backToDashboardTapped(_ sender: UIButton) {
        // Navigate back to OrganizerHomeViewController (Home tab)
        navigationController?.setNavigationBarHidden(false, animated: false)
        
        // Get the tab bar controller
        var tabBarController: UITabBarController?
        
        // Try to get from current view controller
        if let tbc = self.tabBarController {
            tabBarController = tbc
        } else {
            // Fallback: try to find tab bar controller from window
            if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
               let window = windowScene.windows.first,
               let rootTabBar = window.rootViewController as? UITabBarController {
                tabBarController = rootTabBar
            }
        }
        
        guard let tabBar = tabBarController else {
            navigationController?.popToRootViewController(animated: true)
            return
        }
        
        // Switch to Home tab (index 0)
        tabBar.selectedIndex = 0
        if let homeNavController = tabBar.viewControllers?[0] as? UINavigationController {
            homeNavController.popToRootViewController(animated: false)
        }
        
        // If this nav controller was presented modally, dismiss it
        if self.tabBarController == nil {
            navigationController?.presentingViewController?.dismiss(animated: true)
        }
    }
    
    @IBAction func closeTapped(_ sender: UIButton) {
        // Clear draft data so the form starts fresh
        HackathonDraftManager.shared.clear()
        // Notify CreateHackathonStep1 to reset its fields
        NotificationCenter.default.post(name: .createHackathonShouldResetForm, object: nil)
        // If presented modally, dismiss the entire modal; otherwise pop to root
        if tabBarController == nil {
            navigationController?.presentingViewController?.dismiss(animated: true)
        } else {
            navigationController?.popToRootViewController(animated: true)
        }
    }
}

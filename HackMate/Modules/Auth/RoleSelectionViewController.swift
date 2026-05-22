//
//  RoleSelectionViewController.swift
//  HackMate
//
//  Created by Manik Lakhanpal on 18/11/25.
//

import UIKit

class RoleSelectionViewController: UIViewController {
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        // Configure navigation bar for large title with white text
        navigationController?.navigationBar.prefersLargeTitles = true
        navigationController?.navigationBar.largeTitleTextAttributes = [.foregroundColor: UIColor.white]
        navigationItem.largeTitleDisplayMode = .always
    }
    
}


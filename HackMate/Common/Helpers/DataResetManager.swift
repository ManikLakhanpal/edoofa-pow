//
//  DataResetManager.swift
//  HackMate
//
//  Created by Manik Lakhanpal on 16/12/25.
//

import Foundation

/// Utility class to reset all persisted data and reload from sample JSON files
class DataResetManager {
    
    static let shared = DataResetManager()
    
    private let documentsDirectory = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
    
    private init() {}
    
    /// Clears local cache and reloads from Supabase (or sample for models not yet migrated)
    func clearAllPersistedData() {
        UserDefaults.standard.removeObject(forKey: "currentUserId")
        UserDefaults.standard.removeObject(forKey: "currentOrganizationId")
        
        Task {
            await UserDataModel.shared.forceReloadFromSampleData()
            await HackathonDataModel.shared.forceReloadFromSampleData()
            await TeamDataModel.shared.forceReloadFromSampleData()
            await TeamMemberDataModel.shared.forceReloadFromSampleData()
            await TeamJoinRequestDataModel.shared.forceReloadFromSampleData()
            await MainActor.run { print("✅ Data models reloaded from Supabase") }
        }
    }
    
    /// Resets the app to use fresh sample data
    /// Call this and then restart the app (or re-initialize data models)
    func resetToSampleData() {
        clearAllPersistedData()
        
        // Force reload all data models from sample JSON
        // This requires the app to be restarted or data models to be reloaded
        print("✅ App data reset. Please restart the app to load fresh sample data.")
    }
}


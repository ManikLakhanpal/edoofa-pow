import Foundation
import EventKit
import UIKit

class EventKitManager {
    static let shared = EventKitManager()
    let eventStore = EKEventStore()
    
    private init() {
        startObservingRegistrations()
    }
    
    // Call this explicitly on app launch or just rely on the singleton initialization
    // when it's first accessed
    func setup() {
        // Just an empty method to force lazy initialization if needed
    }
    
    private func startObservingRegistrations() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleRegistrationDidChange(_:)),
            name: .hackathonRegistrationDidChange,
            object: nil
        )
    }
    
    @objc private func handleRegistrationDidChange(_ notification: Notification) {
        guard UserDefaults.standard.bool(forKey: "autoCalendarSyncEnabled") else { return }
        
        // Ensure this is a registration, not a deregistration (if applicable in the app)
        // Usually, .hackathonRegistrationDidChange happens when creating or joining a team.
        // We'll extract hackathonId from userInfo
        guard let hackathonId = notification.userInfo?["hackathonId"] as? UUID else { return }
        
        // Fetch the hackathon locally
        guard let hackathon = HackathonDataModel.shared.getHackathon(by: hackathonId) else { return }
        
        // Check if user is registered for it indeed
        guard TeamDataModel.shared.isCurrentUserRegistered(for: hackathonId) else { return }
        
        addEventToCalendar(
            title: hackathon.name,
            startDate: hackathon.dates.start,
            endDate: hackathon.dates.end,
            location: hackathon.location ?? hackathon.type.rawValue,
            notes: hackathon.tagline
        ) { success, error in
            if success {
                print("Automatically added \(hackathon.name) to calendar.")
            } else if let error = error {
                print("Failed to auto-add hackathon to calendar: \(error.localizedDescription)")
            }
        }
    }
    
    func addEventToCalendar(title: String, startDate: Date, endDate: Date, location: String?, notes: String?, completion: @escaping (Bool, Error?) -> Void) {
        requestAccess { [weak self] granted, error in
            guard let self = self else { return }
            
            if granted {
                let event = EKEvent(eventStore: self.eventStore)
                event.title = title
                event.startDate = startDate
                event.endDate = endDate
                event.location = location
                event.notes = notes
                event.calendar = self.eventStore.defaultCalendarForNewEvents
                
                do {
                    try self.eventStore.save(event, span: .thisEvent)
                    completion(true, nil)
                } catch let saveError {
                    completion(false, saveError)
                }
            } else {
                completion(false, error ?? NSError(domain: "EventKitManager", code: 1, userInfo: [NSLocalizedDescriptionKey: "Calendar access not granted"]))
            }
        }
    }
    
    private func requestAccess(completion: @escaping (Bool, Error?) -> Void) {
        if #available(iOS 17.0, *) {
            eventStore.requestWriteOnlyAccessToEvents { granted, error in
                DispatchQueue.main.async {
                    completion(granted, error)
                }
            }
        } else {
            eventStore.requestAccess(to: .event) { granted, error in
                DispatchQueue.main.async {
                    completion(granted, error)
                }
            }
        }
    }
}

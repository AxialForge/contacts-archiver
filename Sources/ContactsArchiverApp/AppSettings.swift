import AppKit
import ContactsCore
import Foundation
import Observation
import SwiftUI

/// The user's choices. Saved as they are made.
@MainActor @Observable
final class AppSettings {
    enum Interval: Int, CaseIterable, Identifiable {
        case quarterHour = 900, fiveMinutes = 300, hour = 3600, day = 86_400, never = 0
        var id: Self { self }
        var name: String {
            switch self {
            case .quarterHour: "Every 15 minutes"
            case .fiveMinutes: "Every 5 minutes"
            case .hour: "Every hour"
            case .day: "Once a day"
            case .never: "Only when I ask"
            }
        }
    }

    var interval: Interval { didSet { options.defaults.set(interval.rawValue, forKey: options.key("checkInterval")) } }
    /// Stops automatic checks. Check Now still works.
    var isPaused: Bool { didSet { options.defaults.set(isPaused, forKey: options.key("checksPaused")) } }
    /// 0 means never.
    var reminderDays: Int { didSet { options.defaults.set(reminderDays, forKey: options.key("reminderDays")) } }
    var theme: Theme { didSet { options.defaults.set(theme.rawValue, forKey: options.key("theme")); theme.apply() } }

    var schedule: CheckSchedule { CheckSchedule(interval: interval == .never ? nil : TimeInterval(interval.rawValue), isPaused: isPaused) }

    @ObservationIgnored private let options: LaunchOptions

    init(options: LaunchOptions) {
        self.options = options
        let d = options.defaults
        interval = (d.object(forKey: options.key("checkInterval")) as? Int).flatMap(Interval.init) ?? .quarterHour
        isPaused = d.bool(forKey: options.key("checksPaused"))
        reminderDays = d.object(forKey: options.key("reminderDays")) as? Int ?? 3
        theme = d.string(forKey: options.key("theme")).flatMap(Theme.init) ?? .system
    }
}

enum Theme: String, CaseIterable, Identifiable {
    case system, light, dark
    var id: Self { self }
    var name: LocalizedStringKey {
        switch self {
        case .system: "Match macOS"
        case .light: "Light"
        case .dark: "Dark"
        }
    }
    @MainActor func apply() {
        NSApp.appearance = switch self {
        case .system: nil
        case .light: NSAppearance(named: .aqua)
        case .dark: NSAppearance(named: .darkAqua)
        }
    }
}

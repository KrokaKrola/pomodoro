import UserNotifications

final class Notifier: NSObject, UNUserNotificationCenterDelegate {
    enum Action: String {
        case start, extendFocus

        var title: String {
            switch self {
            case .start: "Start"
            case .extendFocus: "5 More Minutes"
            }
        }
    }

    enum Kind: String, CaseIterable {
        case focusEnded, breakEnded, welcomeBack

        var actions: [Action] {
            switch self {
            case .focusEnded: [.start, .extendFocus]
            case .breakEnded, .welcomeBack: [.start]
            }
        }
    }

    var onAction: ((Action) -> Void)?
    private let center = UNUserNotificationCenter.current()

    override init() {
        super.init()
        center.delegate = self
        center.setNotificationCategories(Set(Kind.allCases.map { kind in
            UNNotificationCategory(
                identifier: kind.rawValue,
                actions: kind.actions.map { UNNotificationAction(identifier: $0.rawValue, title: $0.title) },
                intentIdentifiers: [])
        }))
    }

    func requestAuthorizationIfUndecided() {
        center.requestAuthorization(options: [.alert]) { @Sendable _, _ in }
    }

    func post(_ kind: Kind, title: String, body: String) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.categoryIdentifier = kind.rawValue
        let replacesPrevious = "timer"
        center.add(UNNotificationRequest(identifier: replacesPrevious, content: content, trigger: nil))
    }

    static func isDenied() async -> Bool {
        await UNUserNotificationCenter.current().notificationSettings().authorizationStatus == .denied
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter, willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .list]
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse
    ) async {
        guard let action = Action(rawValue: response.actionIdentifier) else { return }
        await MainActor.run { onAction?(action) }
    }
}

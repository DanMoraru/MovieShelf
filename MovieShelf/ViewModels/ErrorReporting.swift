import Foundation

/// Shared error handling for ViewModels that write to SwiftData.
/// The view shows `errorMessage` in an alert (see `View.errorAlert`).
@MainActor
protocol ErrorReporting: AnyObject {
    var errorMessage: String? { get set }
}

extension ErrorReporting {
    /// Runs a throwing data operation. On failure, stores a readable message.
    /// Returns true if it succeeded.
    @discardableResult
    func attempt(_ action: () throws -> Void) -> Bool {
        do {
            try action()
            return true
        } catch {
            errorMessage = "Couldn't save your changes. \(error.localizedDescription)"
            return false
        }
    }
}

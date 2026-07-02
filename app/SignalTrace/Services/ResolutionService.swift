import Foundation
import SwiftData

struct ResolutionService {
    func resolve(
        failureCase: STFailureCase,
        component: String,
        action: ResolutionAction,
        notes: String,
        context: ModelContext
    ) {
        let trimmedComponent = component.trimmingCharacters(in: .whitespacesAndNewlines)
        failureCase.resolutionComponent = trimmedComponent
        failureCase.resolutionAction = action.label
        failureCase.resolutionNotes = notes.trimmingCharacters(in: .whitespacesAndNewlines)
        failureCase.status = .resolved
        failureCase.updatedAt = Date()
        failureCase.project?.updatedAt = Date()
        try? context.save()
    }

    func reopen(failureCase: STFailureCase, context: ModelContext) {
        failureCase.status = .open
        failureCase.updatedAt = Date()
        failureCase.project?.updatedAt = Date()
        try? context.save()
    }
}

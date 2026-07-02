import Foundation
import SwiftData

@Model
final class STProject {
    var id: UUID
    var name: String = ""
    var manufacturer: String
    var product: String
    var boardNumber: String
    var revision: String
    var notes: String
    var createdAt: Date
    var updatedAt: Date

    @Relationship(deleteRule: .cascade, inverse: \STFailureCase.project)
    var failureCases: [STFailureCase]

    @Relationship(deleteRule: .cascade, inverse: \STBoard.project)
    var boards: [STBoard]

    init(
        name: String = "",
        manufacturer: String = "",
        product: String = "",
        boardNumber: String = "",
        revision: String = "",
        notes: String = ""
    ) {
        self.id = UUID()
        self.name = name
        self.manufacturer = manufacturer
        self.product = product
        self.boardNumber = boardNumber
        self.revision = revision
        self.notes = notes
        self.createdAt = Date()
        self.updatedAt = Date()
        self.failureCases = []
        self.boards = []
    }

    var displayName: String {
        if !name.isEmpty { return name }
        if !boardNumber.isEmpty { return boardNumber }
        if !product.isEmpty { return product }
        return "Untitled Project"
    }

    var subtitle: String {
        [manufacturer, product].filter { !$0.isEmpty }.joined(separator: " · ")
    }
}

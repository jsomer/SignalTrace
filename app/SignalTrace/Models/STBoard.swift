import Foundation
import SwiftData

@Model
final class STBoard {
    var id: UUID
    var name: String
    var sourcePath: String
    var importedAt: Date
    var notes: String

    var project: STProject?

    @Relationship(deleteRule: .cascade, inverse: \STComponent.board)
    var components: [STComponent]

    @Relationship(deleteRule: .cascade, inverse: \STNet.board)
    var nets: [STNet]

    @Relationship(deleteRule: .cascade, inverse: \STMeasurementPoint.board)
    var measurementPoints: [STMeasurementPoint]

    init(name: String, sourcePath: String = "", notes: String = "") {
        self.id = UUID()
        self.name = name
        self.sourcePath = sourcePath
        self.importedAt = Date()
        self.notes = notes
        self.components = []
        self.nets = []
        self.measurementPoints = []
    }

    var powerNets: [STNet] {
        nets.filter { $0.domain == .power }.sorted { $0.name < $1.name }
    }

    var groundNets: [STNet] {
        nets.filter { $0.domain == .ground }.sorted { $0.name < $1.name }
    }
}

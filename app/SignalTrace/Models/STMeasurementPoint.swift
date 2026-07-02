import Foundation
import SwiftData

@Model
final class STMeasurementPoint {
    var id: UUID
    var identifier: String
    var label: String
    var netName: String
    var location: String
    var notes: String

    var board: STBoard?

    init(identifier: String, label: String = "", netName: String = "", location: String = "") {
        self.id = UUID()
        self.identifier = identifier
        self.label = label
        self.netName = netName
        self.location = location
        self.notes = ""
    }
}

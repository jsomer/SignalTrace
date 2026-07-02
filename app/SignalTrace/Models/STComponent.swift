import Foundation
import SwiftData

@Model
final class STComponent {
    var id: UUID
    var referenceDesignator: String
    var value: String
    var partType: String
    var footprint: String
    var libName: String
    var notes: String

    var board: STBoard?

    init(
        referenceDesignator: String,
        value: String = "",
        partType: String = "",
        footprint: String = "",
        libName: String = ""
    ) {
        self.id = UUID()
        self.referenceDesignator = referenceDesignator
        self.value = value
        self.partType = partType
        self.footprint = footprint
        self.libName = libName
        self.notes = ""
    }

    var isConnector: Bool {
        referenceDesignator.hasPrefix("J") || referenceDesignator.hasPrefix("CN")
    }
}

import Foundation
import SwiftData

@Model
final class STNetNode {
    var id: UUID
    var componentRef: String
    var pin: String
    var pinFunction: String
    var pinType: String

    var net: STNet?

    init(componentRef: String, pin: String, pinFunction: String = "", pinType: String = "") {
        self.id = UUID()
        self.componentRef = componentRef
        self.pin = pin
        self.pinFunction = pinFunction
        self.pinType = pinType
    }
}

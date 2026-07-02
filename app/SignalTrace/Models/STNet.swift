import Foundation
import SwiftData

@Model
final class STNet {
    var id: UUID
    var name: String
    var netClass: String
    var domainRaw: String
    var notes: String

    var board: STBoard?

    @Relationship(deleteRule: .cascade, inverse: \STNetNode.net)
    var nodes: [STNetNode]

    init(name: String, netClass: String = "", domain: NetDomain = .unknown) {
        self.id = UUID()
        self.name = name
        self.netClass = netClass
        self.domainRaw = domain.rawValue
        self.notes = ""
        self.nodes = []
    }

    var domain: NetDomain {
        get { NetDomain(rawValue: domainRaw) ?? .unknown }
        set { domainRaw = newValue.rawValue }
    }

    var nodeSummary: String {
        nodes
            .sorted { ($0.componentRef, $0.pin) < ($1.componentRef, $1.pin) }
            .map { "\($0.componentRef)-\($0.pin)" }
            .joined(separator: ", ")
    }
}

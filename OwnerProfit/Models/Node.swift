import Foundation

enum NodeKind: String, Codable {
    case revenue
    case cost
}

/// One line in the tree. A leaf holds a number typed by the owner (or an estimate).
/// Once it has children, its value becomes the sum of its children, plus any
/// "unclassified" remainder when the owner's original guess exceeds that sum.
struct Node: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var name: String
    var kind: NodeKind
    /// Amount typed directly. Meaningful only while there are no children.
    var amount: Double = 0
    /// The owner's rough guess, kept after the node is expanded into children.
    var estimate: Double? = nil
    /// True when the amount was filled from an industry default rather than typed.
    var isEstimated: Bool = false
    /// Ratio of revenue used for the estimate (so the range can widen around it).
    var estimateRatio: Double? = nil
    /// Owner's own labor node: hours drive the hourly-wage figure.
    var isOwner: Bool = false
    var hoursPerDay: Double = 10
    var daysPerWeek: Double = 6
    var children: [Node] = []

    var isLeaf: Bool { children.isEmpty }

    var childrenSum: Double { children.reduce(0) { $0 + $1.total } }

    /// Remainder the owner guessed but has not yet broken down.
    var unclassified: Double {
        guard !isLeaf, let estimate else { return 0 }
        return max(estimate - childrenSum, 0)
    }

    var total: Double {
        isLeaf ? amount : childrenSum + unclassified
    }

    /// Total with estimated leaves scaled by a factor (for the uncertainty range).
    func total(estimatedScale: Double) -> Double {
        if isLeaf { return isEstimated ? amount * estimatedScale : amount }
        let sum = children.reduce(0) { $0 + $1.total(estimatedScale: estimatedScale) }
        if let estimate { return max(sum, estimate) }
        return sum
    }

    var estimatedLeafCount: Int {
        if isLeaf { return isEstimated ? 1 : 0 }
        return children.reduce(0) { $0 + $1.estimatedLeafCount }
    }

    var monthlyOwnerHours: Double {
        hoursPerDay * daysPerWeek * 52 / 12
    }

    // MARK: - Tree helpers

    func find(_ id: UUID) -> Node? {
        if self.id == id { return self }
        for c in children { if let f = c.find(id) { return f } }
        return nil
    }

    /// Apply a mutation to the node with the given id. Returns true if found.
    @discardableResult
    mutating func update(_ id: UUID, _ body: (inout Node) -> Void) -> Bool {
        if self.id == id { body(&self); return true }
        for i in children.indices {
            if children[i].update(id, body) { return true }
        }
        return false
    }

    mutating func remove(_ id: UUID) {
        children.removeAll { $0.id == id }
        for i in children.indices { children[i].remove(id) }
    }

    func parent(of id: UUID) -> Node? {
        if children.contains(where: { $0.id == id }) { return self }
        for c in children { if let p = c.parent(of: id) { return p } }
        return nil
    }

    /// Children for OutlineGroup: nil when a leaf so no disclosure arrow is drawn.
    var outlineChildren: [Node]? { children.isEmpty ? nil : children }
}

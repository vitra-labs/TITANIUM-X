import Foundation

/// Compares marketing versions only. Build identifiers remain opaque identifiers
/// and are never treated as globally increasing numbers.
public enum FirmwareVersionOrdering {
    public static func isNewer(_ lhs: String, than rhs: String) -> Bool {
        compare(lhs, rhs) == .orderedDescending
    }

    public static func compare(_ lhs: String, _ rhs: String) -> ComparisonResult {
        let left = ParsedVersion(lhs)
        let right = ParsedVersion(rhs)

        for index in 0..<max(left.components.count, right.components.count) {
            let leftValue = index < left.components.count ? left.components[index] : 0
            let rightValue = index < right.components.count ? right.components[index] : 0
            if leftValue != rightValue {
                return leftValue < rightValue ? .orderedAscending : .orderedDescending
            }
        }

        if left.channelRank != right.channelRank {
            return left.channelRank < right.channelRank ? .orderedAscending : .orderedDescending
        }

        for index in 0..<max(left.channelNumbers.count, right.channelNumbers.count) {
            let leftValue = index < left.channelNumbers.count ? left.channelNumbers[index] : 0
            let rightValue = index < right.channelNumbers.count ? right.channelNumbers[index] : 0
            if leftValue != rightValue {
                return leftValue < rightValue ? .orderedAscending : .orderedDescending
            }
        }

        return left.unknownSuffix.localizedStandardCompare(right.unknownSuffix)
    }

    private struct ParsedVersion {
        let components: [Int]
        let channelRank: Int
        let channelNumbers: [Int]
        let unknownSuffix: String

        init(_ value: String) {
            let characters = Array(value)
            guard let start = characters.firstIndex(where: { $0.isNumber }) else {
                components = []
                channelRank = -1
                channelNumbers = []
                unknownSuffix = value.lowercased()
                return
            }

            var end = start
            while end < characters.count,
                  characters[end].isNumber || characters[end] == "." {
                end += 1
            }

            components = String(characters[start..<end])
                .split(separator: ".")
                .compactMap { Int($0) }
            let suffix = String(characters[end...]).lowercased()
            let digits = suffix.split(whereSeparator: { !$0.isNumber }).compactMap { Int($0) }

            if suffix.contains("alpha") {
                channelRank = 0
            } else if suffix.contains("beta") {
                channelRank = 1
            } else if suffix.contains("rc") || suffix.contains("release candidate") {
                channelRank = 2
            } else if suffix.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                channelRank = 3
            } else {
                channelRank = -1
            }

            channelNumbers = digits
            unknownSuffix = suffix
        }
    }
}

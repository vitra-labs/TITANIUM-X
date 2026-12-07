import Foundation

public enum FirmwareEvidenceState: String, Codable, Sendable {
    case passed
    case failed
    case unknown
}

public struct FirmwareRiskCheck: Codable, Identifiable, Sendable {
    public let id: String
    public let title: String
    public let state: FirmwareEvidenceState
    public let detail: String

    public init(id: String, title: String, state: FirmwareEvidenceState, detail: String) {
        self.id = id
        self.title = title
        self.state = state
        self.detail = detail
    }
}

public struct FirmwareRiskAssessment: Codable, Sendable {
    /// Heuristic caution index from 0 (all checks passed) to 100 (all checks failed).
    public let score: Int
    public let checks: [FirmwareRiskCheck]
    public let evaluatedAt: Date
    public let methodology: String
}

public struct FirmwareRiskEvidence: Sendable {
    public let archiveIntegrityValid: Bool?
    public let manifestMetadataComplete: Bool
    public let sourceIsTrusted: Bool?
    public let referenceHashMatches: Bool?
    public let expectedSizeMatches: Bool?
    public let signatureReportedActive: Bool?

    public init(
        archiveIntegrityValid: Bool?,
        manifestMetadataComplete: Bool,
        sourceIsTrusted: Bool?,
        referenceHashMatches: Bool?,
        expectedSizeMatches: Bool?,
        signatureReportedActive: Bool?
    ) {
        self.archiveIntegrityValid = archiveIntegrityValid
        self.manifestMetadataComplete = manifestMetadataComplete
        self.sourceIsTrusted = sourceIsTrusted
        self.referenceHashMatches = referenceHashMatches
        self.expectedSizeMatches = expectedSizeMatches
        self.signatureReportedActive = signatureReportedActive
    }
}

public enum FirmwareRiskEngine {
    /// Each check contributes 0 for passed, 0.5 for unknown, or 1 for failed;
    /// the sum is normalized to 0...100 across the fixed check set.
    /// This transparent heuristic is not an Apple certification or authenticity proof.
    public static func assess(_ evidence: FirmwareRiskEvidence, at date: Date = Date()) -> FirmwareRiskAssessment {
        let checks = [
            check("archive", "Integrità archivio", evidence.archiveIntegrityValid,
                  passed: "Test archivio superato.", failed: "Il test dell'archivio è fallito.", unknown: "Il test completo dell'archivio non è stato eseguito."),
            check("manifest", "Metadati manifest", evidence.manifestMetadataComplete,
                  passed: "Versione, build e ProductType sono presenti.", failed: "Il manifest è incompleto.", unknown: "Metadati non disponibili."),
            check("source", "Provenienza URL", evidence.sourceIsTrusted,
                  passed: "La sorgente soddisfa la policy HTTPS/CDN Apple configurata.", failed: "La sorgente non soddisfa la policy configurata.", unknown: "Il file locale non conserva una provenienza verificabile."),
            check("reference-hash", "Hash di riferimento", evidence.referenceHashMatches,
                  passed: "L'hash coincide con il riferimento fornito.", failed: "L'hash non coincide con il riferimento fornito.", unknown: "Nessun hash di riferimento attendibile disponibile."),
            check("size", "Dimensione attesa", evidence.expectedSizeMatches,
                  passed: "La dimensione coincide con i metadati forniti.", failed: "La dimensione non coincide con i metadati forniti.", unknown: "Nessuna dimensione di riferimento disponibile."),
            check("signature", "Stato firma riportato", evidence.signatureReportedActive,
                  passed: "La sorgente consultata riporta la firma attiva.", failed: "La sorgente consultata riporta la firma non attiva.", unknown: "Stato firma non verificato per questo file e dispositivo.")
        ]
        let weightedEvidence = checks.reduce(into: 0) { total, item in
            total += points(for: item.state)
        }
        let score = Int((Double(weightedEvidence) / Double(checks.count * 2) * 100).rounded())
        return FirmwareRiskAssessment(
            score: score,
            checks: checks,
            evaluatedAt: date,
            methodology: "Indice euristico normalizzato: 6 controlli a peso uguale; superato 0, non verificabile 0,5, fallito 1 per controllo. Non è una certificazione Apple."
        )
    }

    private static func check(
        _ id: String,
        _ title: String,
        _ value: Bool?,
        passed: String,
        failed: String,
        unknown: String
    ) -> FirmwareRiskCheck {
        let state: FirmwareEvidenceState
        let detail: String
        switch value {
        case .some(true): state = .passed; detail = passed
        case .some(false): state = .failed; detail = failed
        case .none: state = .unknown; detail = unknown
        }
        return FirmwareRiskCheck(id: id, title: title, state: state, detail: detail)
    }

    private static func points(for state: FirmwareEvidenceState) -> Int {
        switch state {
        case .passed: 0
        case .unknown: 1
        case .failed: 2
        }
    }
}

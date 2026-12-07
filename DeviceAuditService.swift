import Foundation
import FirmwareCatalogCore

struct DeviceAuditFinding: Codable, Identifiable {
    enum Severity: String, Codable {
        case information
        case warning
        case error
    }

    let id: UUID
    let severity: Severity
    let title: String
    let detail: String

    init(id: UUID = UUID(), severity: Severity, title: String, detail: String) {
        self.id = id
        self.severity = severity
        self.title = title
        self.detail = detail
    }
}

struct DeviceAuditDevice: Codable, Identifiable {
    let identifier: String
    let name: String
    let productType: String?
    let systemVersion: String?
    let buildVersion: String?
    let catalogMatches: [String]

    var id: String { identifier }
}

struct DeviceAuditReport: Codable {
    let generatedAt: Date
    let catalogSource: String
    let catalogCheckedAt: Date?
    let catalogContentUpdatedAt: Date?
    let catalogAvailable: Bool
    let catalogIsStale: Bool
    let devices: [DeviceAuditDevice]
    let findings: [DeviceAuditFinding]
    let limitations: [String]
}

struct DeviceAuditService {
    private let deviceService = DeviceDiagnosticsService()
    private let catalogService = FirmwareCatalogService()

    func run() async throws -> DeviceAuditReport {
        var findings: [DeviceAuditFinding] = []
        let devices: [ConnectedAppleDevice]
        do {
            devices = try await deviceService.inspectConnectedDevices()
        } catch let error as DeviceDiagnosticsError {
            devices = []
            let noDevice: Bool
            if case .noDevice = error {
                noDevice = true
            } else {
                noDevice = false
            }
            findings.append(DeviceAuditFinding(
                severity: noDevice ? .information : .warning,
                title: noDevice ? "Nessun dispositivo USB rilevato" : "Diagnostica USB non disponibile",
                detail: error.localizedDescription
            ))
        } catch {
            devices = []
            findings.append(DeviceAuditFinding(
                severity: .warning,
                title: "Diagnostica USB non riuscita",
                detail: error.localizedDescription
            ))
        }
        var catalogSnapshot: AppleCatalogSnapshot?

        do {
            catalogSnapshot = try await catalogService.applePublicCatalogSnapshot()
        } catch {
            findings.append(DeviceAuditFinding(
                severity: .warning,
                title: "Catalogo Apple non disponibile",
                detail: error.localizedDescription
            ))
        }

        let catalog = catalogSnapshot?.catalog
        let assets = ((catalog?.PublicAssetSets?.all ?? []) + (catalog?.AssetSets?.all ?? []))
            .filter { $0.isAvailable() }
        let auditedDevices = devices.map { device in
            let matches = assets
                .filter { $0.SupportedDevices?.contains(device.productType ?? "") == true }
                .map { "\($0.ProductVersion) (\($0.Build))" }
                .uniqued()
            if device.productType == nil {
                findings.append(DeviceAuditFinding(
                    severity: .warning,
                    title: "Identificativo modello non disponibile",
                    detail: "Non è possibile confrontare il dispositivo con i ProductType del catalogo."
                ))
            } else if catalog != nil && matches.isEmpty {
                findings.append(DeviceAuditFinding(
                    severity: .information,
                    title: "Nessuna corrispondenza nel catalogo GDMF",
                    detail: "Nessun asset del catalogo consultato elenca \(device.productType ?? "modello sconosciuto"). Questo non dimostra che il dispositivo non sia supportato."
                ))
            }
            return DeviceAuditDevice(
                identifier: device.id,
                name: device.name,
                productType: device.productType,
                systemVersion: device.systemVersion,
                buildVersion: device.buildVersion,
                catalogMatches: matches
            )
        }

        findings.append(DeviceAuditFinding(
            severity: .information,
            title: "Ambito della verifica",
            detail: "GDMF riporta disponibilità/applicabilità software; non verifica da solo compatibilità IPSW completa, stato di firma per uno specifico file o possibilità di ripristino."
        ))

        if let snapshot = catalogSnapshot, snapshot.isStale {
            findings.append(DeviceAuditFinding(
                severity: .warning,
                title: "Catalogo Apple non aggiornato",
                detail: "Uso la copia locale aggiornata il \(snapshot.lastContentUpdateAt.formatted(date: .abbreviated, time: .shortened)). \(snapshot.refreshError ?? "")"
            ))
        }

        return DeviceAuditReport(
            generatedAt: Date(),
            catalogSource: "Apple GDMF · https://gdmf.apple.com/v2/pmv",
            catalogCheckedAt: catalogSnapshot?.lastCheckedAt,
            catalogContentUpdatedAt: catalogSnapshot?.lastContentUpdateAt,
            catalogAvailable: catalog != nil,
            catalogIsStale: catalogSnapshot?.isStale ?? true,
            devices: auditedDevices,
            findings: findings,
            limitations: [
                "Le informazioni hardware dipendono dai dati accessibili tramite libimobiledevice e dal consenso del dispositivo.",
                "Il catalogo GDMF non fornisce tutti gli URL IPSW né prova la firma di un file locale.",
                "Questo audit è di sola lettura e non avvia aggiornamenti o ripristini."
            ]
        )
    }
}

private extension Sequence where Element == String {
    func uniqued() -> [String] {
        var seen = Set<String>()
        return filter { seen.insert($0).inserted }
    }
}

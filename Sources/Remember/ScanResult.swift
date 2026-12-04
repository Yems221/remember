import Foundation

/// Ancienneté de la dernière activité d'un fichier (ouverture ou modification, la plus récente des deux).
enum AgeBucket: Int, CaseIterable, Identifiable, Sendable {
    case week, twoWeeks, month, year, older

    var id: Int { rawValue }

    init(age: TimeInterval) {
        switch age / 86_400 {
        case ..<7: self = .week
        case ..<14: self = .twoWeeks
        case ..<30: self = .month
        case ..<365: self = .year
        default: self = .older
        }
    }

    var label: String {
        switch self {
        case .week: "Cette semaine"
        case .twoWeeks: "Il y a 1 à 2 semaines"
        case .month: "Il y a 2 semaines à 1 mois"
        case .year: "Il y a 1 mois à 1 an"
        case .older: "Plus d'un an"
        }
    }

    var shortLabel: String {
        switch self {
        case .week: "7 jours"
        case .twoWeeks: "1 à 2 sem."
        case .month: "2 sem. à 1 mois"
        case .year: "1 mois à 1 an"
        case .older: "Plus d'un an"
        }
    }
}

struct FileEntry: Identifiable, Sendable {
    enum Kind: Sendable {
        /// Un fichier personnel ordinaire.
        case file
        /// Un document que macOS range comme un dossier (Pages, RTFD) : traité comme un fichier.
        case documentPackage
        /// Un ensemble géré par une app (photothèque Photos, application) : rien à l'intérieur n'est proposé.
        case managedPackage
    }

    let path: String
    let size: Int64
    let lastActivity: Date
    let bucket: AgeBucket
    let folder: Int
    let kind: Kind

    var id: String { path }
    var name: String { (path as NSString).lastPathComponent }
}

struct FolderNode: Sendable {
    enum Package: Sendable { case document, managed }

    let name: String
    let path: String
    let parent: Int?
    /// Bibliothèque et dossiers cachés du dossier personnel : affichés, sans action.
    let isAppData: Bool
    var package: Package?
    var children: [Int] = []
    /// Place occupée par tout le contenu, par période.
    var bytes = [Int64](repeating: 0, count: AgeBucket.allCases.count)
    /// Fichiers rangés directement ici mais pas listés un par un (code, formats système).
    var unlistedHere = [Int64](repeating: 0, count: AgeBucket.allCases.count)
    var codeBytes: Int64 = 0
    var lastActivity: Date?
    /// Au moins la moitié du contenu est du code.
    var isCode = false

    init(name: String, path: String, parent: Int?, isAppData: Bool) {
        self.name = name
        self.path = path
        self.parent = parent
        self.isAppData = isAppData
    }

    var total: Int64 { bytes.reduce(0, +) }

    func bytes(in period: AgeBucket?) -> Int64 {
        period.map { bytes[$0.rawValue] } ?? total
    }

    func unlisted(in period: AgeBucket?) -> Int64 {
        period.map { unlistedHere[$0.rawValue] } ?? unlistedHere.reduce(0, +)
    }
}

struct ScanResult: Sendable {
    /// L'arbre des dossiers ; l'indice 0 est le dossier personnel.
    let nodes: [FolderNode]
    /// Fichiers personnels et ensembles gérés par une app, du plus lourd au plus léger.
    let files: [FileEntry]
    /// Pour chaque dossier, les indices de ses fichiers personnels ordinaires dans `files`.
    let filesByFolder: [Int: [Int]]
    /// Les dossiers de code (le plus haut de chaque branche), du plus lourd au plus léger.
    let codeFolders: [Int]
    /// Les dossiers de données d'apps les plus hauts (leur parent n'en est pas un).
    let appDataFolders: [Int]
    let fileCount: Int
    let unreadableCount: Int
    let volumeTotal: Int64?
    let volumeAvailable: Int64?
    let scannedAt: Date
    let duration: TimeInterval

    var totalBytes: Int64 { nodes[0].total }

    /// Données des apps et du système, où qu'elles soient (Bibliothèque, dossiers cachés).
    func appDataBytes(in period: AgeBucket?) -> Int64 {
        appDataFolders.reduce(0) { $0 + nodes[$1].bytes(in: period) }
    }

    /// Du dossier personnel jusqu'au dossier donné, inclus.
    func trail(to index: Int) -> [Int] {
        var trail = [index]
        while let parent = nodes[trail[0]].parent { trail.insert(parent, at: 0) }
        return trail
    }
}

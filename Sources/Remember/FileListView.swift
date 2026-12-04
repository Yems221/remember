import SwiftUI

/// Vue « Par fichier » : tes plus gros fichiers personnels, du plus lourd au plus léger.
struct FileListView: View {
    let result: ScanResult
    let period: AgeBucket?
    let openFolder: (Int) -> Void

    private static let limit = 300
    private static let codeFoldersShown = 10

    var body: some View {
        let entries = Array(result.files.lazy.filter { period == nil || $0.bucket == period }.prefix(Self.limit))
        let codeFolders = result.codeFolders
            .filter { result.nodes[$0].bytes(in: period) > 0 }
            .sorted { result.nodes[$0].bytes(in: period) > result.nodes[$1].bytes(in: period) }
            .prefix(Self.codeFoldersShown)
        List {
            Section {
                if entries.isEmpty {
                    Text("Aucun fichier personnel sur cette période.").foregroundStyle(.secondary)
                }
                ForEach(entries) { file in
                    ItemRow(path: file.path, title: file.name,
                            badge: file.kind == .managedPackage ? ManagedBy.label(for: file.path) : nil,
                            detail: "\(result.nodes[file.folder].path.tildePath) · \(file.lastActivity.lastUseText)",
                            size: file.size, revealable: true)
                }
            } header: {
                Text(entries.count == Self.limit ? "Tes \(Self.limit) plus gros fichiers" : "Tes fichiers, du plus lourd au plus léger")
            }

            Section("Non listés un par un") {
                Text("Les fichiers de code ne sont pas listés : ils servent à des projets de développement. Voici les dossiers où ils prennent le plus de place.")
                    .foregroundStyle(.secondary)
                ForEach(codeFolders, id: \.self) { index in
                    let node = result.nodes[index]
                    Button { openFolder(index) } label: {
                        ItemRow(path: node.path, title: node.name, badge: "Code de développement",
                                detail: node.path.tildePath, size: node.bytes(in: period), showsChevron: true)
                    }
                    .buttonStyle(.plain)
                }
                let appData = result.appDataBytes(in: period)
                if appData > 0 {
                    HStack {
                        Text("Données des apps et du système (Bibliothèque, dossiers cachés), à voir dans « Par dossier »")
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text(appData.bytesText).monospacedDigit().foregroundStyle(.secondary)
                    }
                }
            }
        }
    }
}

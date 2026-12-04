import AppKit
import SwiftUI

/// Vue « Par dossier » : le contenu d'un dossier, du plus lourd au plus léger. Un clic sur un dossier l'ouvre.
struct FolderBrowserView: View {
    let result: ScanResult
    @Binding var folder: Int
    let period: AgeBucket?

    private enum Row: Identifiable {
        case folder(Int), package(Int), file(Int), unlisted(Int64)

        var id: String {
            switch self {
            case .folder(let index): "d\(index)"
            case .package(let index): "p\(index)"
            case .file(let index): "f\(index)"
            case .unlisted: "u"
            }
        }
    }

    var body: some View {
        let node = result.nodes[folder]
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                trail
                Spacer()
                Button("Afficher dans le Finder") {
                    NSWorkspace.shared.activateFileViewerSelecting([URL(fileURLWithPath: node.path)])
                }
            }
            .padding(.horizontal, 16)

            if node.isAppData {
                Text("Ces fichiers appartiennent aux apps et au système. Remember les affiche pour information et ne propose rien ici.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 16)
            }

            let rows = rows(of: node)
            if rows.isEmpty {
                Text("Rien sur cette période dans ce dossier.")
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List(rows) { row in rowView(row) }
            }
        }
        .padding(.top, 10)
    }

    private var trail: some View {
        let steps = result.trail(to: folder)
        return HStack(spacing: 4) {
            ForEach(steps, id: \.self) { index in
                if index != steps.first {
                    Image(systemName: "chevron.right")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                        .accessibilityHidden(true)
                }
                if index == folder {
                    Text(result.nodes[index].name).fontWeight(.semibold)
                } else {
                    Button(result.nodes[index].name) { folder = index }
                        .buttonStyle(.link)
                }
            }
        }
        .lineLimit(1)
    }

    private func rows(of node: FolderNode) -> [Row] {
        var sized: [(row: Row, size: Int64)] = []
        for child in node.children {
            let childNode = result.nodes[child]
            sized.append((childNode.package == nil ? .folder(child) : .package(child), childNode.bytes(in: period)))
        }
        for index in result.filesByFolder[folder] ?? [] {
            let file = result.files[index]
            if period == nil || file.bucket == period { sized.append((.file(index), file.size)) }
        }
        let unlisted = node.unlisted(in: period)
        sized.append((.unlisted(unlisted), unlisted))
        return sized.filter { $0.size > 0 }.sorted { $0.size > $1.size }.map(\.row)
    }

    @ViewBuilder
    private func rowView(_ row: Row) -> some View {
        switch row {
        case .folder(let index):
            let node = result.nodes[index]
            Button { folder = index } label: {
                ItemRow(path: node.path, title: node.name, badge: badge(for: node),
                        detail: node.lastActivity?.lastUseText, size: node.bytes(in: period),
                        bar: period == nil ? node.bytes : nil, showsChevron: true)
            }
            .buttonStyle(.plain)
        case .package(let index):
            let node = result.nodes[index]
            ItemRow(path: node.path, title: node.name,
                    badge: node.package == .managed ? ManagedBy.label(for: node.path) : nil,
                    detail: node.lastActivity?.lastUseText, size: node.bytes(in: period), revealable: true)
        case .file(let index):
            let file = result.files[index]
            ItemRow(path: file.path, title: file.name, detail: file.lastActivity.lastUseText,
                    size: file.size, revealable: true)
        case .unlisted(let size):
            HStack {
                Text("Autres fichiers rangés ici (code, réglages, formats système)")
                    .foregroundStyle(.secondary)
                Spacer()
                Text(size.bytesText).monospacedDigit().foregroundStyle(.secondary)
            }
            .padding(.vertical, 3)
        }
    }

    private func badge(for node: FolderNode) -> String? {
        if node.isAppData { return "Données d'apps" }
        if node.isCode { return "Code de développement" }
        return nil
    }
}

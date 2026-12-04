import AppKit
import SwiftUI

/// Une ligne de liste : icône du Finder, nom, étiquette, détail, taille.
struct ItemRow: View {
    let path: String
    let title: String
    var badge: String?
    var detail: String?
    let size: Int64
    var bar: [Int64]?
    var showsChevron = false
    var revealable = false

    var body: some View {
        HStack(spacing: 10) {
            Image(nsImage: NSWorkspace.shared.icon(forFile: path))
                .resizable()
                .frame(width: 22, height: 22)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 3) {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(title).lineLimit(1).truncationMode(.middle)
                    if let badge {
                        Text(badge)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 1)
                            .background(.quaternary, in: Capsule())
                    }
                }
                if let detail {
                    Text(detail)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                }
                if let bar { BucketBar(bytesByBucket: bar) }
            }
            Spacer(minLength: 12)
            Text(size.bytesText).monospacedDigit()
            if revealable {
                Button {
                    NSWorkspace.shared.activateFileViewerSelecting([URL(fileURLWithPath: path)])
                } label: {
                    Image(systemName: "magnifyingglass")
                }
                .buttonStyle(.borderless)
                .help("Afficher dans le Finder")
                .accessibilityLabel("Afficher \(title) dans le Finder")
            }
            if showsChevron {
                Image(systemName: "chevron.right")
                    .foregroundStyle(.tertiary)
                    .accessibilityHidden(true)
            }
        }
        .padding(.vertical, 3)
        .contentShape(Rectangle())
    }
}

enum ManagedBy {
    /// « Géré par Photos », « Application »… pour un ensemble que macOS présente comme un seul fichier.
    static func label(for path: String) -> String {
        let url = URL(fileURLWithPath: path)
        if url.pathExtension.lowercased() == "app" { return "Application" }
        guard let app = NSWorkspace.shared.urlForApplication(toOpen: url) else { return "Géré par une app" }
        let name = FileManager.default.displayName(atPath: app.path(percentEncoded: false))
        return "Géré par " + (name.hasSuffix(".app") ? String(name.dropLast(4)) : name)
    }
}

extension Date {
    var lastUseText: String {
        self == .distantPast ? "Date inconnue" : "Utilisé le \(formatted(date: .abbreviated, time: .omitted))"
    }
}

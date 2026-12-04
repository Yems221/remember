import AppKit
import SwiftUI

struct ResultView: View {
    let result: ScanResult
    let onRescan: () -> Void

    enum Mode: String, CaseIterable, Identifiable {
        case folders = "Par dossier"
        case files = "Par fichier"
        var id: String { rawValue }
    }

    @State private var mode: Mode = .folders
    @State private var period: AgeBucket?
    @State private var folder = 0

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider()
            switch mode {
            case .folders:
                FolderBrowserView(result: result, folder: $folder, period: period)
            case .files:
                FileListView(result: result, period: period) { index in
                    folder = index
                    mode = .folders
                }
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Ton dossier personnel occupe \(result.totalBytes.bytesText)")
                        .font(.title2.weight(.semibold))
                    if let free = result.volumeAvailable, let total = result.volumeTotal {
                        Text("Disque : \(free.bytesText) libres sur \(total.bytesText)")
                            .foregroundStyle(.secondary)
                    }
                    Text("\(result.fileCount.formatted()) fichiers analysés le \(result.scannedAt.formatted(date: .abbreviated, time: .shortened)), en \(Duration.seconds(result.duration).formatted(.units(allowed: [.minutes, .seconds], width: .abbreviated)))")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button("Relancer l'analyse", action: onRescan)
            }

            if result.unreadableCount > 0 {
                HStack {
                    Text("\(result.unreadableCount.formatted()) éléments n'ont pas pu être lus : les totaux sont incomplets. Pour une analyse complète, donne à Remember l'accès complet au disque.")
                    Spacer()
                    Button("Ouvrir les réglages") {
                        NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_AllFiles")!)
                    }
                }
                .font(.callout)
                .padding(10)
                .background(.orange.opacity(0.12), in: RoundedRectangle(cornerRadius: 8))
            }

            HStack(spacing: 12) {
                Picker("Affichage", selection: $mode) {
                    ForEach(Mode.allCases) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .fixedSize()
                Spacer()
                Text("Dernière utilisation").foregroundStyle(.secondary)
                Picker("Dernière utilisation", selection: $period) {
                    Text("Tout").tag(AgeBucket?.none)
                    ForEach(AgeBucket.allCases) { Text($0.shortLabel).tag(AgeBucket?.some($0)) }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .fixedSize()
            }

            if period == nil && mode == .folders { legend }
        }
        .padding(16)
    }

    private var legend: some View {
        HStack(spacing: 12) {
            ForEach(AgeBucket.allCases) { bucket in
                HStack(spacing: 4) {
                    Circle().fill(bucket.color).frame(width: 8, height: 8)
                    Text(bucket.label)
                }
            }
        }
        .font(.caption)
        .foregroundStyle(.secondary)
    }
}

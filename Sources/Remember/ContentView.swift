import SwiftUI

struct ContentView: View {
    @State private var model = ScanModel()

    var body: some View {
        switch model.state {
        case .idle:
            StartView(onStart: model.start)
        case .scanning(let seen):
            VStack(spacing: 12) {
                ProgressView()
                Text("Analyse en cours… \(seen.formatted()) fichiers lus")
                    .monospacedDigit()
                Text("Remember lit seulement les tailles, les dates et les types, jamais le contenu.")
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        case .done(let result):
            ResultView(result: result, onRescan: model.start)
        }
    }
}

private struct StartView: View {
    let onStart: () -> Void

    var body: some View {
        VStack(spacing: 16) {
            Text("Ce qui occupe ton disque")
                .font(.largeTitle.weight(.semibold))
            Text("Remember parcourt ton dossier personnel et additionne la taille de chaque fichier, par dossier et selon la dernière fois que tu t'en es servi. Il lit seulement les tailles, les dates et les types, jamais le contenu, et ne modifie rien.")
                .multilineTextAlignment(.center)
                .frame(maxWidth: 520)
                .foregroundStyle(.secondary)
            Button("Analyser mon dossier personnel", action: onStart)
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
            Text("L'analyse peut prendre quelques minutes.")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .padding(40)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

extension AgeBucket {
    var color: Color {
        switch self {
        case .week: .blue
        case .twoWeeks: .cyan
        case .month: .teal
        case .year: .orange
        case .older: .gray
        }
    }
}

/// Barre empilée : la part de chaque ancienneté dans un groupe.
struct BucketBar: View {
    let bytesByBucket: [Int64]

    var body: some View {
        let total = max(bytesByBucket.reduce(0, +), 1)
        GeometryReader { proxy in
            HStack(spacing: 0) {
                ForEach(AgeBucket.allCases) { bucket in
                    Rectangle()
                        .fill(bucket.color)
                        .frame(width: proxy.size.width * CGFloat(bytesByBucket[bucket.rawValue]) / CGFloat(total))
                }
            }
        }
        .frame(height: 6)
        .clipShape(Capsule())
        .accessibilityHidden(true)
    }
}

extension Int64 {
    var bytesText: String { formatted(.byteCount(style: .file)) }
}

extension String {
    /// Remplace le chemin du dossier personnel par « ~ ».
    var tildePath: String {
        let home = FileManager.default.homeDirectoryForCurrentUser.path(percentEncoded: false)
        let trimmedHome = home.hasSuffix("/") ? String(home.dropLast()) : home
        return hasPrefix(trimmedHome) ? "~" + dropFirst(trimmedHome.count) : self
    }
}

import UniformTypeIdentifiers

enum FileCategory: Sendable {
    /// Images, vidéos, sons, PDF, documents, présentations, tableurs, archives.
    case personal
    /// Fichiers de développement : listés par dossier, jamais un par un.
    case code
    /// Tout le reste : formats système, réglages, bases internes, bibliothèques.
    case other
}

/// Le seul tri que fait Remember : d'après le type du fichier, déduit de son extension.
enum FileTypes {
    /// Extensions de code que macOS ne reconnaît pas, ou confond avec autre chose (« .ts » passe pour de la vidéo).
    private static let codeExtensions: Set<String> = [
        "ts", "tsx", "mts", "cts", "jsx", "vue", "svelte", "map", "lock", "md",
        "css", "scss", "sass", "less",
    ]

    /// Extensions que macOS range parmi les documents mais qui sont des formats techniques (« .bin » : modèles, binaires).
    private static let technicalExtensions: Set<String> = ["bin"]

    private static let codeTypes: [UTType] = [.sourceCode, .script, .json, .xml, .yaml, .html]

    private static let personalTypes: [UTType] = [
        .image, .audiovisualContent, .audio, .pdf, .presentation, .spreadsheet,
        .archive, .diskImage, .plainText, .rtf, .rtfd, .epub,
        .commaSeparatedText, .tabSeparatedText,
    ] + [
        "org.openxmlformats.wordprocessingml.document", "com.microsoft.word.doc",
        "com.apple.iwork.pages.sffpages", "com.apple.iwork.pages.pages",
        "org.oasis-open.opendocument.text",
    ].compactMap { UTType($0) }

    static func category(forExtension ext: String) -> FileCategory {
        guard !ext.isEmpty else { return .other }
        if codeExtensions.contains(ext) { return .code }
        if technicalExtensions.contains(ext) { return .other }
        guard let type = UTType(filenameExtension: ext) else { return .other }
        if codeTypes.contains(where: { type.conforms(to: $0) }) { return .code }
        if personalTypes.contains(where: { type.conforms(to: $0) }) { return .personal }
        return .other
    }
}

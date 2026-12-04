import Foundation

/// Parcourt le dossier personnel et additionne la place occupée, dossier par dossier et par période.
/// Ne lit que des métadonnées (taille, dates, extension) : jamais le contenu des fichiers. Ne modifie rien.
struct Scanner: Sendable {
    let root: URL

    private static let progressEvery = 2_000

    func scan(progress: @escaping @Sendable (Int) -> Void) async -> ScanResult {
        walk(progress: progress)
    }

    private func walk(progress: @Sendable (Int) -> Void) -> ScanResult {
        let start = Date()
        let rootPath = root.path(percentEncoded: false).trimmingSuffix("/")
        let keys: Set<URLResourceKey> = [
            .isDirectoryKey, .isRegularFileKey, .isPackageKey,
            .totalFileAllocatedSizeKey, .fileAllocatedSizeKey, .contentModificationDateKey,
        ]

        var nodes = [FolderNode(name: "Dossier personnel", path: rootPath, parent: nil, isAppData: false)]
        var nodeByPath = [rootPath: 0]
        var files: [FileEntry] = []
        var categories: [String: FileCategory] = [:]
        var openPackage: (path: String, node: Int)?
        var unreadable = 0
        var fileCount = 0

        func category(_ ext: String) -> FileCategory {
            if let known = categories[ext] { return known }
            let found = FileTypes.category(forExtension: ext)
            categories[ext] = found
            return found
        }

        let walker = FileManager().enumerator(
            at: root, includingPropertiesForKeys: Array(keys), options: [],
            errorHandler: { _, _ in unreadable += 1; return true }
        )

        while let url = walker?.nextObject() as? URL {
            let path = url.path(percentEncoded: false).trimmingSuffix("/")
            if let package = openPackage, !path.hasPrefix(package.path + "/") {
                openPackage = nil
            }
            guard let values = try? url.resourceValues(forKeys: keys) else {
                unreadable += 1
                continue
            }
            let parentPath = (path as NSString).deletingLastPathComponent
            let ext = url.pathExtension.lowercased()

            if values.isDirectory == true {
                // Le contenu d'un paquet (photothèque, app) compte dans sa taille mais n'est pas détaillé.
                guard openPackage == nil, let parent = nodeByPath[parentPath] else { continue }
                let name = url.lastPathComponent
                var node = FolderNode(
                    name: name, path: path, parent: parent,
                    isAppData: nodes[parent].isAppData || Self.isAppDataFolder(name, inHome: parent == 0)
                )
                if values.isPackage == true {
                    node.package = category(ext) == .personal ? .document : .managed
                }
                nodes.append(node)
                let index = nodes.count - 1
                nodes[parent].children.append(index)
                nodeByPath[path] = index
                if node.package != nil { openPackage = (path, index) }
                continue
            }

            guard values.isRegularFile == true,
                  let folder = openPackage?.node ?? nodeByPath[parentPath] else { continue }

            let size = Int64(values.totalFileAllocatedSize ?? values.fileAllocatedSize ?? 0)
            let activity = [values.contentModificationDate, Self.lastOpened(path)]
                .compactMap { $0 }.max() ?? .distantPast
            let bucket = AgeBucket(age: start.timeIntervalSince(activity))
            let kind = category(ext)
            let listed = openPackage == nil && !nodes[folder].isAppData && kind == .personal

            nodes[folder].bytes[bucket.rawValue] += size
            if !listed { nodes[folder].unlistedHere[bucket.rawValue] += size }
            if kind == .code { nodes[folder].codeBytes += size }
            if nodes[folder].lastActivity.map({ activity > $0 }) ?? true { nodes[folder].lastActivity = activity }
            if listed {
                files.append(FileEntry(path: path, size: size, lastActivity: activity,
                                       bucket: bucket, folder: folder, kind: .file))
            }

            fileCount += 1
            if fileCount % Self.progressEvery == 0 { progress(fileCount) }
        }

        // Chaque dossier reçoit la somme de ses sous-dossiers (un enfant a toujours un indice plus grand).
        for index in nodes.indices.reversed() {
            guard let parent = nodes[index].parent else { continue }
            let child = nodes[index]
            for bucket in AgeBucket.allCases {
                nodes[parent].bytes[bucket.rawValue] += child.bytes[bucket.rawValue]
            }
            nodes[parent].codeBytes += child.codeBytes
            if let activity = child.lastActivity,
               nodes[parent].lastActivity.map({ activity > $0 }) ?? true {
                nodes[parent].lastActivity = activity
            }
        }

        for index in nodes.indices {
            let node = nodes[index]
            nodes[index].isCode = node.package == nil && !node.isAppData
                && node.total > 0 && node.codeBytes * 2 >= node.total

            if let package = node.package, !node.isAppData, let parent = node.parent {
                let activity = node.lastActivity ?? .distantPast
                files.append(FileEntry(
                    path: node.path, size: node.total, lastActivity: activity,
                    bucket: AgeBucket(age: start.timeIntervalSince(activity)), folder: parent,
                    kind: package == .document ? .documentPackage : .managedPackage
                ))
            }
        }

        files.sort { $0.size > $1.size }
        var filesByFolder: [Int: [Int]] = [:]
        for (index, file) in files.enumerated() where file.kind == .file {
            filesByFolder[file.folder, default: []].append(index)
        }

        // Le dossier de code le plus haut l'emporte sur ceux qu'il contient.
        let codeFolders = nodes.indices
            .filter { index in
                guard nodes[index].isCode else { return false }
                guard let parent = nodes[index].parent else { return true }
                return !nodes[parent].isCode
            }
            .sorted { nodes[$0].total > nodes[$1].total }

        let appDataFolders = nodes.indices.filter { index in
            guard nodes[index].isAppData, let parent = nodes[index].parent else { return false }
            return !nodes[parent].isAppData
        }

        let volume = try? root.resourceValues(forKeys: [.volumeTotalCapacityKey, .volumeAvailableCapacityKey])

        return ScanResult(
            nodes: nodes,
            files: files,
            filesByFolder: filesByFolder,
            codeFolders: codeFolders,
            appDataFolders: appDataFolders,
            fileCount: fileCount,
            unreadableCount: unreadable,
            volumeTotal: volume?.volumeTotalCapacity.map(Int64.init),
            volumeAvailable: volume?.volumeAvailableCapacity.map(Int64.init),
            scannedAt: start,
            duration: Date().timeIntervalSince(start)
        )
    }

    /// Données des apps et du système : la Bibliothèque du dossier personnel, et tout dossier caché, où qu'il soit.
    private static func isAppDataFolder(_ name: String, inHome: Bool) -> Bool {
        name.hasPrefix(".") || (inHome && name == "Library")
    }

    /// Date de dernière ouverture enregistrée par macOS (celle qu'affiche le Finder).
    private static func lastOpened(_ path: String) -> Date? {
        var stamp = timespec()
        let length = MemoryLayout<timespec>.size
        guard getxattr(path, "com.apple.lastuseddate#PS", &stamp, length, 0, XATTR_NOFOLLOW) == length else {
            return nil
        }
        return Date(timeIntervalSince1970: TimeInterval(stamp.tv_sec) + TimeInterval(stamp.tv_nsec) / 1e9)
    }
}

private extension String {
    func trimmingSuffix(_ suffix: String) -> String {
        hasSuffix(suffix) && count > suffix.count ? String(dropLast(suffix.count)) : self
    }
}

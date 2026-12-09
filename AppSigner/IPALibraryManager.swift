import Cocoa
import Foundation

enum IPASigningStatus: String, Codable {
    case signed
    case expired
    case unsigned

    var displayTitle: String {
        switch self {
        case .signed:
            return L10n.SigningStatus.signed
        case .expired:
            return L10n.SigningStatus.expired
        case .unsigned:
            return L10n.SigningStatus.unsigned
        }
    }

    var badgeBackgroundColor: NSColor {
        switch self {
        case .signed:
            return DSColor.successContainer
        case .expired:
            return DSColor.warningContainer
        case .unsigned:
            return DSColor.surfaceVariant
        }
    }

    var badgeDotColor: NSColor {
        switch self {
        case .signed:
            return DSColor.success
        case .expired:
            return DSColor.warning
        case .unsigned:
            return DSColor.outline
        }
    }

    var badgeTextColor: NSColor {
        switch self {
        case .signed:
            return DSColor.onSuccessContainer
        case .expired:
            return DSColor.onWarningContainer
        case .unsigned:
            return DSColor.onSurfaceVariant
        }
    }
}

struct IPALibraryItem: Codable, Equatable {
    let id: UUID
    var filePath: String
    var addedAt: Date
    var displayName: String
    var bundleID: String?
    var shortVersion: String?
    var buildVersion: String?
    var minOSVersion: String?
    var fileSize: Int64
    var signingStatus: IPASigningStatus
    var signingTeamID: String?
    var signingProfileName: String?
    var signingExpirationDate: Date?
    var frameworkCount: Int
    var pluginCount: Int
    var iconCacheFilename: String?

    var fileExists: Bool {
        FileManager.default.fileExists(atPath: filePath)
    }

    var versionSummary: String {
        switch (shortVersion, buildVersion) {
        case let (.some(short), .some(build)) where !short.isEmpty && !build.isEmpty && short != build:
            return "\(short) (\(build))"
        case let (.some(short), _) where !short.isEmpty:
            return short
        case let (_, .some(build)) where !build.isEmpty:
            return build
        default:
            return L10n.Common.unknown
        }
    }

    var formattedFileSize: String {
        let formatter = ByteCountFormatter()
        formatter.countStyle = .file
        return formatter.string(fromByteCount: fileSize)
    }
}

struct IPAInspector {
    private static let unzipPath = "/usr/bin/unzip"

    /// Inspects an .ipa, .app, .appex, .xcarchive, or .deb file without performing a full extraction.
    static func inspect(path: String, iconCacheDir: URL, existingID: UUID? = nil) -> IPALibraryItem {
        let standardizedPath = URL(fileURLWithPath: path).standardizedFileURL.path
        let fileManager = FileManager.default
        let itemID = existingID ?? UUID()
        let fallbackName = standardizedPath.lastPathComponent.stringByDeletingPathExtension
        let size = fileOrDirectorySize(at: standardizedPath)
        let ext = standardizedPath.pathExtension.lowercased()

        switch ext {
        case "ipa":
            return inspectIPA(
                path: standardizedPath,
                itemID: itemID,
                fallbackName: fallbackName,
                fileSize: size,
                iconCacheDir: iconCacheDir
            )
        case "app", "appex":
            return inspectAppBundle(
                bundlePath: standardizedPath,
                sourcePath: standardizedPath,
                itemID: itemID,
                fallbackName: fallbackName,
                fileSize: size,
                iconCacheDir: iconCacheDir
            )
        case "xcarchive":
            let appsDir = standardizedPath.stringByAppendingPathComponent("Products/Applications")
            if let contents = try? fileManager.contentsOfDirectory(atPath: appsDir),
               let appName = contents.first(where: { $0.pathExtension.lowercased() == "app" }) {
                return inspectAppBundle(
                    bundlePath: appsDir.stringByAppendingPathComponent(appName),
                    sourcePath: standardizedPath,
                    itemID: itemID,
                    fallbackName: fallbackName,
                    fileSize: size,
                    iconCacheDir: iconCacheDir
                )
            }
        default:
            break
        }

        return IPALibraryItem(
            id: itemID,
            filePath: standardizedPath,
            addedAt: Date(),
            displayName: fallbackName,
            bundleID: nil,
            shortVersion: nil,
            buildVersion: nil,
            minOSVersion: nil,
            fileSize: size,
            signingStatus: .unsigned,
            signingTeamID: nil,
            signingProfileName: nil,
            signingExpirationDate: nil,
            frameworkCount: 0,
            pluginCount: 0,
            iconCacheFilename: nil
        )
    }

    private static func inspectIPA(
        path: String,
        itemID: UUID,
        fallbackName: String,
        fileSize: Int64,
        iconCacheDir: URL
    ) -> IPALibraryItem {
        let listResult = Process().execute(unzipPath, workingDirectory: nil, arguments: ["-Z1", path])
        let entries = listResult.status == 0
            ? listResult.output.components(separatedBy: .newlines).map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
            : []

        // Find Payload/<AppName>.app/Info.plist
        let infoPlistEntry = entries.first { entry in
            guard entry.hasPrefix("Payload/"), entry.hasSuffix("/Info.plist") else { return false }
            let parts = entry.split(separator: "/")
            return parts.count == 3 && parts[1].hasSuffix(".app")
        }

        let appPrefix: String
        if let infoPlistEntry = infoPlistEntry {
            let parts = infoPlistEntry.split(separator: "/")
            appPrefix = "Payload/\(parts[1])/"
        } else {
            appPrefix = ""
        }

        var displayName = fallbackName
        var bundleID: String?
        var shortVersion: String?
        var buildVersion: String?
        var minOSVersion: String?
        var iconNames: [String] = []

        if let infoPlistEntry = infoPlistEntry {
            let plistResult = Process().executeData(unzipPath, workingDirectory: nil, arguments: ["-p", path, infoPlistEntry], mergeStderr: false)
            if plistResult.status == 0,
               let plist = try? PropertyListSerialization.propertyList(from: plistResult.data, options: [], format: nil) as? [String: Any] {
                if let name = (plist["CFBundleDisplayName"] as? String).nonEmpty ?? (plist["CFBundleName"] as? String).nonEmpty {
                    displayName = name
                }
                bundleID = (plist["CFBundleIdentifier"] as? String).nonEmpty
                shortVersion = (plist["CFBundleShortVersionString"] as? String).nonEmpty
                buildVersion = (plist["CFBundleVersion"] as? String).nonEmpty
                minOSVersion = (plist["MinimumOSVersion"] as? String).nonEmpty
                iconNames = extractIconNames(from: plist)
            }
        }

        var frameworkCount = 0
        var pluginCount = 0
        var hasCodeSignature = false
        var hasEmbeddedProfile = false

        if !appPrefix.isEmpty {
            let fwPrefix = appPrefix + "Frameworks/"
            let plugPrefix = appPrefix + "PlugIns/"
            var frameworks = Set<String>()
            var plugins = Set<String>()

            for entry in entries {
                if entry == appPrefix + "_CodeSignature/CodeResources" {
                    hasCodeSignature = true
                } else if entry == appPrefix + "embedded.mobileprovision" {
                    hasEmbeddedProfile = true
                } else if entry.hasPrefix(fwPrefix) {
                    let rest = entry.dropFirst(fwPrefix.count)
                    if let first = rest.split(separator: "/").first, first.hasSuffix(".framework") {
                        frameworks.insert(String(first))
                    }
                } else if entry.hasPrefix(plugPrefix) {
                    let rest = entry.dropFirst(plugPrefix.count)
                    if let first = rest.split(separator: "/").first, first.hasSuffix(".appex") {
                        plugins.insert(String(first))
                    }
                }
            }
            frameworkCount = frameworks.count
            pluginCount = plugins.count
        }

        var signingStatus: IPASigningStatus = .unsigned
        var signingTeamID: String?
        var signingProfileName: String?
        var signingExpirationDate: Date?

        if hasEmbeddedProfile, !appPrefix.isEmpty {
            let profileEntry = appPrefix + "embedded.mobileprovision"
            let profResult = Process().executeData(unzipPath, workingDirectory: nil, arguments: ["-p", path, profileEntry], mergeStderr: false)
            if profResult.status == 0, !profResult.data.isEmpty {
                let tempURL = FileManager.default.temporaryDirectory.appendingPathComponent("inspect-\(UUID().uuidString).mobileprovision")
                do {
                    try profResult.data.write(to: tempURL)
                    defer { try? FileManager.default.removeItem(at: tempURL) }
                    if let profile = ProvisioningProfile(filename: tempURL.path) {
                        signingTeamID = profile.teamID.nonEmpty
                        signingProfileName = profile.name.nonEmpty
                        signingExpirationDate = profile.expires
                        if profile.expires < Date() {
                            signingStatus = .expired
                        } else if hasCodeSignature {
                            signingStatus = .signed
                        }
                    }
                } catch {
                    // Ignore temporary profile read errors
                }
            }
        }

        var iconCacheFilename: String?
        if !appPrefix.isEmpty,
           let iconEntry = selectBestIconEntry(entries: entries, appPrefix: appPrefix, iconNames: iconNames) {
            let iconResult = Process().executeData(unzipPath, workingDirectory: nil, arguments: ["-p", path, iconEntry], mergeStderr: false)
            if iconResult.status == 0, !iconResult.data.isEmpty {
                iconCacheFilename = cacheIconData(iconResult.data, itemID: itemID, iconCacheDir: iconCacheDir)
            }
        }

        return IPALibraryItem(
            id: itemID,
            filePath: path,
            addedAt: Date(),
            displayName: displayName,
            bundleID: bundleID,
            shortVersion: shortVersion,
            buildVersion: buildVersion,
            minOSVersion: minOSVersion,
            fileSize: fileSize,
            signingStatus: signingStatus,
            signingTeamID: signingTeamID,
            signingProfileName: signingProfileName,
            signingExpirationDate: signingExpirationDate,
            frameworkCount: frameworkCount,
            pluginCount: pluginCount,
            iconCacheFilename: iconCacheFilename
        )
    }

    private static func inspectAppBundle(
        bundlePath: String,
        sourcePath: String,
        itemID: UUID,
        fallbackName: String,
        fileSize: Int64,
        iconCacheDir: URL
    ) -> IPALibraryItem {
        let fileManager = FileManager.default
        let infoPlistPath = bundlePath.stringByAppendingPathComponent("Info.plist")

        var displayName = fallbackName
        var bundleID: String?
        var shortVersion: String?
        var buildVersion: String?
        var minOSVersion: String?
        var iconNames: [String] = []

        if let data = try? Data(contentsOf: URL(fileURLWithPath: infoPlistPath)),
           let plist = try? PropertyListSerialization.propertyList(from: data, options: [], format: nil) as? [String: Any] {
            if let name = (plist["CFBundleDisplayName"] as? String).nonEmpty ?? (plist["CFBundleName"] as? String).nonEmpty {
                displayName = name
            }
            bundleID = (plist["CFBundleIdentifier"] as? String).nonEmpty
            shortVersion = (plist["CFBundleShortVersionString"] as? String).nonEmpty
            buildVersion = (plist["CFBundleVersion"] as? String).nonEmpty
            minOSVersion = (plist["MinimumOSVersion"] as? String).nonEmpty
            iconNames = extractIconNames(from: plist)
        }

        let fwDir = bundlePath.stringByAppendingPathComponent("Frameworks")
        let fwCount = (try? fileManager.contentsOfDirectory(atPath: fwDir))?.filter { $0.pathExtension.lowercased() == "framework" }.count ?? 0

        let plugDir = bundlePath.stringByAppendingPathComponent("PlugIns")
        let plugCount = (try? fileManager.contentsOfDirectory(atPath: plugDir))?.filter { $0.pathExtension.lowercased() == "appex" }.count ?? 0

        let hasCodeSignature = fileManager.fileExists(atPath: bundlePath.stringByAppendingPathComponent("_CodeSignature/CodeResources"))
        let profilePath = bundlePath.stringByAppendingPathComponent("embedded.mobileprovision")

        var signingStatus: IPASigningStatus = .unsigned
        var signingTeamID: String?
        var signingProfileName: String?
        var signingExpirationDate: Date?

        if fileManager.fileExists(atPath: profilePath), let profile = ProvisioningProfile(filename: profilePath) {
            signingTeamID = profile.teamID.nonEmpty
            signingProfileName = profile.name.nonEmpty
            signingExpirationDate = profile.expires
            if profile.expires < Date() {
                signingStatus = .expired
            } else if hasCodeSignature {
                signingStatus = .signed
            }
        }

        var iconCacheFilename: String?
        if let files = try? fileManager.contentsOfDirectory(atPath: bundlePath) {
            let entries = files.map { "Bundle/\($0)" }
            if let best = selectBestIconEntry(entries: entries, appPrefix: "Bundle/", iconNames: iconNames) {
                let iconFileName = String(best.dropFirst("Bundle/".count))
                let fullIconPath = bundlePath.stringByAppendingPathComponent(iconFileName)
                if let iconData = try? Data(contentsOf: URL(fileURLWithPath: fullIconPath)) {
                    iconCacheFilename = cacheIconData(iconData, itemID: itemID, iconCacheDir: iconCacheDir)
                }
            }
        }

        return IPALibraryItem(
            id: itemID,
            filePath: sourcePath,
            addedAt: Date(),
            displayName: displayName,
            bundleID: bundleID,
            shortVersion: shortVersion,
            buildVersion: buildVersion,
            minOSVersion: minOSVersion,
            fileSize: fileSize,
            signingStatus: signingStatus,
            signingTeamID: signingTeamID,
            signingProfileName: signingProfileName,
            signingExpirationDate: signingExpirationDate,
            frameworkCount: fwCount,
            pluginCount: plugCount,
            iconCacheFilename: iconCacheFilename
        )
    }

    private static func extractIconNames(from plist: [String: Any]) -> [String] {
        var names: [String] = []
        if let icons = plist["CFBundleIcons"] as? [String: Any],
           let primary = icons["CFBundlePrimaryIcon"] as? [String: Any],
           let files = primary["CFBundleIconFiles"] as? [String] {
            names.append(contentsOf: files)
        }
        if let ipadIcons = plist["CFBundleIcons~ipad"] as? [String: Any],
           let primary = ipadIcons["CFBundlePrimaryIcon"] as? [String: Any],
           let files = primary["CFBundleIconFiles"] as? [String] {
            names.append(contentsOf: files)
        }
        if let legacy = plist["CFBundleIconFiles"] as? [String] {
            names.append(contentsOf: legacy)
        }
        if let single = plist["CFBundleIconFile"] as? String {
            names.append(single)
        }
        return names
    }

    private static func selectBestIconEntry(entries: [String], appPrefix: String, iconNames: [String]) -> String? {
        let topLevelPNGs = entries.filter { entry in
            guard entry.hasPrefix(appPrefix), entry.lowercased().hasSuffix(".png") else { return false }
            let rest = entry.dropFirst(appPrefix.count)
            return !rest.contains("/")
        }
        guard !topLevelPNGs.isEmpty else { return nil }

        let loweredNames = iconNames.map { $0.lowercased() }
        let matched = topLevelPNGs.filter { entry in
            let filename = entry.lastPathComponent.lowercased()
            return loweredNames.contains { prefix in
                filename == prefix || filename == "\(prefix).png" || filename.hasPrefix(prefix)
            }
        }
        let candidates = matched.isEmpty ? topLevelPNGs.filter { $0.lastPathComponent.lowercased().contains("appicon") } : matched
        let pool = candidates.isEmpty ? topLevelPNGs : candidates

        return pool.max { lhs, rhs in
            iconScore(lhs.lastPathComponent) < iconScore(rhs.lastPathComponent)
        }
    }

    private static func iconScore(_ filename: String) -> Int {
        let lower = filename.lowercased()
        var score = 0
        if lower.contains("appicon") { score += 50 }
        if lower.contains("60x60") { score += 40 }
        if lower.contains("76x76") { score += 30 }
        if lower.contains("@3x") { score += 25 }
        if lower.contains("@2x") { score += 15 }
        return score
    }

    private static func cacheIconData(_ data: Data, itemID: UUID, iconCacheDir: URL) -> String? {
        let fileManager = FileManager.default
        try? fileManager.createDirectory(at: iconCacheDir, withIntermediateDirectories: true, attributes: nil)
        let cacheFilename = "\(itemID.uuidString).png"
        let destURL = iconCacheDir.appendingPathComponent(cacheFilename)

        if let image = NSImage(data: data),
           let tiff = image.tiffRepresentation,
           let rep = NSBitmapImageRep(data: tiff),
           let pngData = rep.representation(using: .png, properties: [:]) {
            try? pngData.write(to: destURL)
            return cacheFilename
        }

        // Apple CgBI-crushed PNGs fail NSImage(data:) on macOS; uncrush via Xcode's pngcrush if available.
        let pngcrushPaths = [
            "/Applications/Xcode.app/Contents/Developer/Platforms/iPhoneOS.platform/Developer/usr/bin/pngcrush"
        ]
        if let pngcrush = pngcrushPaths.first(where: { fileManager.isExecutableFile(atPath: $0) }) {
            let tempIn = fileManager.temporaryDirectory.appendingPathComponent("cgbi-\(UUID().uuidString).png")
            do {
                try data.write(to: tempIn)
                defer { try? fileManager.removeItem(at: tempIn) }
                let result = Process().execute(pngcrush, workingDirectory: nil, arguments: ["-revert-iphone-optimizations", "-q", tempIn.path, destURL.path])
                if result.status == 0, fileManager.fileExists(atPath: destURL.path), NSImage(contentsOf: destURL) != nil {
                    return cacheFilename
                }
            } catch {
                // Ignore uncrush failure
            }
        }

        return nil
    }

    private static func fileOrDirectorySize(at path: String) -> Int64 {
        let fileManager = FileManager.default
        var isDir: ObjCBool = false
        guard fileManager.fileExists(atPath: path, isDirectory: &isDir) else { return 0 }
        if !isDir.boolValue {
            let attrs = try? fileManager.attributesOfItem(atPath: path)
            return (attrs?[.size] as? NSNumber)?.int64Value ?? 0
        }

        var total: Int64 = 0
        if let enumerator = fileManager.enumerator(atPath: path) {
            while let rel = enumerator.nextObject() as? String {
                let full = path.stringByAppendingPathComponent(rel)
                if let attrs = try? fileManager.attributesOfItem(atPath: full),
                   (attrs[.type] as? FileAttributeType) == .typeRegular,
                   let size = attrs[.size] as? NSNumber {
                    total += size.int64Value
                }
            }
        }
        return total
    }
}

final class IPALibraryStore {
    private let fileManager = FileManager.default
    private let supportDirectory: URL
    let iconCacheDirectory: URL
    private let libraryFileURL: URL
    private var iconMemoryCache: [String: NSImage] = [:]

    private(set) var items: [IPALibraryItem] = []

    init() {
        let appSupport = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("Library/Application Support")
        let newDir = appSupport.appendingPathComponent("iResign", isDirectory: true)
        let legacyDir = appSupport.appendingPathComponent("iOS App Signer", isDirectory: true)
        if !fileManager.fileExists(atPath: newDir.path), fileManager.fileExists(atPath: legacyDir.path) {
            try? fileManager.copyItem(at: legacyDir, to: newDir)
        }
        self.supportDirectory = newDir
        self.iconCacheDirectory = supportDirectory.appendingPathComponent("icons", isDirectory: true)
        self.libraryFileURL = supportDirectory.appendingPathComponent("library.json")
        load()
    }

    func load() {
        guard let data = try? Data(contentsOf: libraryFileURL) else {
            items = []
            return
        }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        items = (try? decoder.decode([IPALibraryItem].self, from: data)) ?? []
    }

    func save() {
        do {
            try fileManager.createDirectory(at: supportDirectory, withIntermediateDirectories: true, attributes: nil)
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            encoder.dateEncodingStrategy = .iso8601
            let data = try encoder.encode(items)
            try data.write(to: libraryFileURL, options: .atomic)
        } catch {
            Log.write("Failed to save IPA library: \(error.localizedDescription)")
        }
    }

    @discardableResult
    func upsert(_ item: IPALibraryItem) -> IPALibraryItem {
        let standardized = URL(fileURLWithPath: item.filePath).standardizedFileURL.path
        var updatedItem = item
        updatedItem.filePath = standardized

        if let existingIndex = items.firstIndex(where: { URL(fileURLWithPath: $0.filePath).standardizedFileURL.path == standardized }) {
            let oldItem = items[existingIndex]
            if let oldIcon = oldItem.iconCacheFilename, oldIcon != updatedItem.iconCacheFilename {
                try? fileManager.removeItem(at: iconCacheDirectory.appendingPathComponent(oldIcon))
                iconMemoryCache.removeValue(forKey: oldIcon)
            }
            items.remove(at: existingIndex)
        }

        items.insert(updatedItem, at: 0)
        save()
        return updatedItem
    }

    func remove(id: UUID) {
        guard let idx = items.firstIndex(where: { $0.id == id }) else { return }
        let removed = items.remove(at: idx)
        if let iconName = removed.iconCacheFilename {
            try? fileManager.removeItem(at: iconCacheDirectory.appendingPathComponent(iconName))
            iconMemoryCache.removeValue(forKey: iconName)
        }
        save()
    }

    func existingID(forPath path: String) -> UUID? {
        let standardized = URL(fileURLWithPath: path).standardizedFileURL.path
        return items.first(where: { URL(fileURLWithPath: $0.filePath).standardizedFileURL.path == standardized })?.id
    }

    func iconImage(for item: IPALibraryItem) -> NSImage {
        if let filename = item.iconCacheFilename {
            if let cached = iconMemoryCache[filename] {
                return cached
            }
            let url = iconCacheDirectory.appendingPathComponent(filename)
            if let image = NSImage(contentsOf: url) {
                iconMemoryCache[filename] = image
                return image
            }
        }

        if #available(macOS 11.0, *),
           let symbol = NSImage(systemSymbolName: "app.dashed", accessibilityDescription: item.displayName) {
            return symbol
        }
        return NSWorkspace.shared.icon(forFileType: "ipa")
    }
}

private extension String {
    var nonEmpty: String? {
        let value = trimmingCharacters(in: .whitespacesAndNewlines)
        return value.isEmpty ? nil : value
    }
}

private extension Optional where Wrapped == String {
    var nonEmpty: String? {
        return self?.nonEmpty
    }
}

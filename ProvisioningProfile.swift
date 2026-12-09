import Foundation
import AppKit
import Security
import CommonCrypto

struct ProvisioningProfile {
    var filename: String
    var name: String
    var created: Date
    var expires: Date
    var appID: String
    var teamID: String
    var teamIdentifiers: [String]
    var entitlements: [String : AnyObject]
    var developerCertificateSHA1s: Set<String>
    var developerCertificateNames: [String]
    var provisionedDevices: [String]
    var provisionsAllDevices: Bool

    static func getProfiles() -> [ProvisioningProfile] {
        let fileManager = FileManager.default

        var libraryPaths: [String] = []
        if let libraryURL = fileManager.urls(for: .libraryDirectory, in: .userDomainMask).first {
            libraryPaths.append(libraryURL.path)
        }
        let homeLibraryPath = NSHomeDirectory().stringByAppendingPathComponent("Library")
        if !libraryPaths.contains(homeLibraryPath) {
            libraryPaths.append(homeLibraryPath)
        }

        // Xcode 16+ / Xcode 26 / Xcode 27 stores provisioning profiles under Developer/Xcode/UserData/Provisioning Profiles,
        // while older Xcode versions used MobileDevice/Provisioning Profiles.
        var searchDirectories: [String] = []
        for libPath in libraryPaths {
            searchDirectories.append(libPath.stringByAppendingPathComponent("Developer/Xcode/UserData/Provisioning Profiles"))
            searchDirectories.append(libPath.stringByAppendingPathComponent("MobileDevice/Provisioning Profiles"))
        }

        var seenPaths = Set<String>()
        var profilePaths: [String] = []

        for directory in searchDirectories {
            guard fileManager.fileExists(atPath: directory) else { continue }
            if let enumerator = fileManager.enumerator(atPath: directory) {
                while let relativePath = enumerator.nextObject() as? String {
                    let fullPath = directory.stringByAppendingPathComponent(relativePath)
                    guard fullPath.pathExtension.lowercased() == "mobileprovision" else { continue }
                    let standardized = URL(fileURLWithPath: fullPath).standardizedFileURL.path
                    if seenPaths.insert(standardized).inserted {
                        profilePaths.append(standardized)
                    }
                }
            }
        }

        let profiles = profilePaths
            .compactMap { path in
                ProvisioningProfile(filename: path)
            }
            .sorted { lhs, rhs in
                lhs.created.timeIntervalSince1970 > rhs.created.timeIntervalSince1970
            }

        var names = Set<String>()
        return profiles.filter { profile in
            let inserted = names.insert("\(profile.name)|\(profile.appID)|\(profile.teamID)").inserted
            if inserted {
                NSLog("\(profile.name), \(profile.created)")
            }
            return inserted
        }
    }

    init?(filename: String) {
        guard let plistData = ProvisioningProfile.extractPlistData(from: filename) else {
            Log.write("Error reading \(filename.lastPathComponent)")
            return nil
        }

        guard let results = try? PropertyListSerialization.propertyList(
            from: plistData,
            options: .mutableContainers,
            format: nil
        ) as? [String : AnyObject] else {
            Log.write("Error parsing \(filename.lastPathComponent)")
            return nil
        }

        guard let expirationDate = results["ExpirationDate"] as? Date,
              let creationDate = results["CreationDate"] as? Date,
              let name = results["Name"] as? String,
              let entitlements = results["Entitlements"] as? [String : AnyObject],
              let applicationIdentifier = (entitlements["application-identifier"] as? String)
                ?? (entitlements["com.apple.application-identifier"] as? String),
              let periodIndex = applicationIdentifier.firstIndex(of: ".") else {
            Log.write("Error processing \(filename.lastPathComponent)")
            return nil
        }

        self.filename = filename
        self.expires = expirationDate
        self.created = creationDate
        self.appID = String(applicationIdentifier[applicationIdentifier.index(after: periodIndex)...])
        self.teamID = String(applicationIdentifier[..<periodIndex])
        self.teamIdentifiers = results["TeamIdentifier"] as? [String] ?? [self.teamID]
        self.name = name
        self.entitlements = entitlements

        var certSHA1s = Set<String>()
        var certNames: [String] = []
        if let devCerts = results["DeveloperCertificates"] as? [Data] {
            for certData in devCerts {
                certSHA1s.insert(ProvisioningProfile.sha1Hex(of: certData))
                if let secCert = SecCertificateCreateWithData(nil, certData as CFData),
                   let summary = SecCertificateCopySubjectSummary(secCert) as String? {
                    certNames.append(summary)
                }
            }
        }
        self.developerCertificateSHA1s = certSHA1s
        self.developerCertificateNames = certNames
        self.provisionedDevices = results["ProvisionedDevices"] as? [String] ?? []
        self.provisionsAllDevices = results["ProvisionsAllDevices"] as? Bool ?? false
    }

    func includesDevice(_ udid: String) -> Bool {
        if provisionsAllDevices { return true }
        let target = udid.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !target.isEmpty else { return false }
        return provisionedDevices.contains { $0.lowercased() == target }
    }

    /// Checks whether a local signing certificate matches this provisioning profile.
    func matches(certificateSHA1: String?, certificateName: String) -> Bool {
        if !developerCertificateSHA1s.isEmpty {
            if let sha1 = certificateSHA1, !sha1.isEmpty {
                return developerCertificateSHA1s.contains(sha1.uppercased())
            }
            return developerCertificateNames.contains(certificateName)
        }

        // Fallback if profile does not expose DeveloperCertificates
        if developerCertificateNames.contains(certificateName) {
            return true
        }
        let allTeamIDs = Set([teamID] + teamIdentifiers)
        return allTeamIDs.contains { tid in
            !tid.isEmpty && certificateName.contains("(\(tid))")
        }
    }

    mutating func removeGetTaskAllow() {
        if let _ = entitlements.removeValue(forKey: "get-task-allow") {
            Log.write("Skipped get-task-allow entitlement!")
        } else {
            Log.write("get-task-allow entitlement not found!")
        }
    }

    mutating func update(trueAppID: String) {
        let key: String
        if entitlements["application-identifier"] != nil {
            key = "application-identifier"
        } else if entitlements["com.apple.application-identifier"] != nil {
            key = "com.apple.application-identifier"
        } else {
            Log.write("Error reading application-identifier")
            return
        }
        let oldIdentifier = (entitlements[key] as? String) ?? ""
        let newIdentifier = teamID + "." + trueAppID
        entitlements[key] = newIdentifier as AnyObject
        Log.write("Updated \(key) from '\(oldIdentifier)' to '\(newIdentifier)'")
        // TODO: update any other wildcard entitlements
    }

    func getEntitlementsPlist() -> String? {
        guard let data = try? PropertyListSerialization.data(
            fromPropertyList: entitlements,
            format: .xml,
            options: 0
        ) else {
            return nil
        }
        return String(data: data, encoding: .utf8)
    }

    // MARK: - Decoding Helpers

    private static func extractPlistData(from filename: String) -> Data? {
        if let fileData = try? Data(contentsOf: URL(fileURLWithPath: filename)) {
            // 1. Primary: Native Security.framework CMSDecoder (avoids subprocess & stderr issues on macOS 15+/26+/27+)
            if let decoded = decodeWithCMSDecoder(fileData),
               let plistData = extractXMLPlistRange(from: decoded) ?? (decoded.isEmpty ? nil : decoded) {
                return plistData
            }

            // 2. Fallback: Direct XML plist extraction from raw .mobileprovision bytes
            if let directXML = extractXMLPlistRange(from: fileData) {
                return directXML
            }
        }

        // 3. Last resort: /usr/bin/security cms -D -i
        let taskOutput = Process().execute("/usr/bin/security", workingDirectory: nil, arguments: ["cms", "-D", "-i", filename])
        if taskOutput.status == 0,
           let rawData = taskOutput.output.data(using: .utf8),
           let xmlData = extractXMLPlistRange(from: rawData) {
            return xmlData
        }

        return nil
    }

    private static func decodeWithCMSDecoder(_ data: Data) -> Data? {
        var decoder: CMSDecoder?
        guard CMSDecoderCreate(&decoder) == errSecSuccess, let cmsDecoder = decoder else {
            return nil
        }
        let updateStatus = data.withUnsafeBytes { rawBuffer -> OSStatus in
            guard let baseAddress = rawBuffer.baseAddress else { return errSecParam }
            return CMSDecoderUpdateMessage(cmsDecoder, baseAddress, rawBuffer.count)
        }
        guard updateStatus == errSecSuccess else { return nil }
        guard CMSDecoderFinalizeMessage(cmsDecoder) == errSecSuccess else { return nil }

        var content: CFData?
        guard CMSDecoderCopyContent(cmsDecoder, &content) == errSecSuccess,
              let decodedData = content as Data? else {
            return nil
        }
        return decodedData
    }

    private static func extractXMLPlistRange(from data: Data) -> Data? {
        guard let startTag = "<?xml".data(using: .utf8),
              let endTag = "</plist>".data(using: .utf8),
              let startRange = data.range(of: startTag),
              let endRange = data.range(of: endTag, options: [], in: startRange.lowerBound..<data.endIndex) else {
            return nil
        }
        return data.subdata(in: startRange.lowerBound..<endRange.upperBound)
    }

    private static func sha1Hex(of data: Data) -> String {
        var digest = [UInt8](repeating: 0, count: Int(CC_SHA1_DIGEST_LENGTH))
        data.withUnsafeBytes { rawBuffer in
            _ = CC_SHA1(rawBuffer.baseAddress, CC_LONG(rawBuffer.count), &digest)
        }
        return digest.map { String(format: "%02X", $0) }.joined()
    }
}

import Foundation
import Security
import CommonCrypto

struct ConnectedIOSDevice {
    let name: String
    let udid: String
    let model: String?
    let osVersion: String?
    let isConnected: Bool

    var displayTitle: String {
        var parts = [name]
        if let osVersion = osVersion, !osVersion.isEmpty {
            parts.append("iOS \(osVersion)")
        }
        let statusSuffix = isConnected ? "" : " [Paired / Disconnected]"
        return "\(parts.joined(separator: " · ")) (\(udid))\(statusSuffix)"
    }
}

enum XcodeProvisioningFetchError: LocalizedError {
    case xcodeNotFound
    case invalidInput(String)
    case workspaceCreationFailed(String)
    case xcodebuildFailed(String)
    case profileNotFoundAfterFetch

    var errorDescription: String? {
        switch self {
        case .xcodeNotFound:
            return "Full Xcode installation not found (Command Line Tools alone cannot perform automatic provisioning). Please install Xcode and sign in with your Apple Developer account."
        case .invalidInput(let msg):
            return msg
        case .workspaceCreationFailed(let msg):
            return "Failed to create temporary project: \(msg)"
        case .xcodebuildFailed(let msg):
            return msg
        case .profileNotFoundAfterFetch:
            return "xcodebuild finished, but no matching provisioning profile was found in the local Provisioning Profiles directory."
        }
    }
}

struct XcodeProvisioningFetcher {
    private static let unzipPath = "/usr/bin/unzip"

    // MARK: - Bundle ID Extraction

    /// Extracts CFBundleIdentifier from an .ipa, .app, .appex, or .xcarchive without unpacking the full archive.
    static func extractBundleID(from inputPath: String) -> String? {
        let trimmed = inputPath.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !trimmed.lowercased().hasPrefix("http") else { return nil }

        let fileManager = FileManager.default
        var isDirectory: ObjCBool = false
        guard fileManager.fileExists(atPath: trimmed, isDirectory: &isDirectory) else { return nil }

        switch trimmed.pathExtension.lowercased() {
        case "ipa":
            return extractBundleIDFromIPA(trimmed)
        case "app", "appex":
            guard isDirectory.boolValue else { return nil }
            let plistPath = trimmed.stringByAppendingPathComponent("Info.plist")
            return readBundleIDFromPlist(atPath: plistPath)
        case "xcarchive":
            guard isDirectory.boolValue else { return nil }
            let appsDir = trimmed.stringByAppendingPathComponent("Products/Applications")
            guard let contents = try? fileManager.contentsOfDirectory(atPath: appsDir) else { return nil }
            for item in contents where item.pathExtension.lowercased() == "app" {
                let plistPath = appsDir.stringByAppendingPathComponent(item).stringByAppendingPathComponent("Info.plist")
                if let bundleID = readBundleIDFromPlist(atPath: plistPath) {
                    return bundleID
                }
            }
            return nil
        default:
            return nil
        }
    }

    private static func extractBundleIDFromIPA(_ ipaPath: String) -> String? {
        let listResult = Process().execute(unzipPath, workingDirectory: nil, arguments: ["-Z1", ipaPath])
        guard listResult.status == 0 else { return nil }

        // Match top-level Payload/<AppName>.app/Info.plist (avoid nested PlugIns/*.appex/Info.plist)
        let lines = listResult.output.components(separatedBy: .newlines)
        guard let infoPlistEntry = lines.first(where: { line in
            let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
            guard trimmed.hasPrefix("Payload/"), trimmed.hasSuffix("/Info.plist") else { return false }
            let components = trimmed.split(separator: "/")
            return components.count == 3 && components[1].hasSuffix(".app")
        }) else {
            return nil
        }

        let extractResult = Process().executeData(
            unzipPath,
            workingDirectory: nil,
            arguments: ["-p", ipaPath, infoPlistEntry],
            mergeStderr: false
        )
        guard extractResult.status == 0, !extractResult.data.isEmpty else { return nil }
        return readBundleIDFromPlistData(extractResult.data)
    }

    private static func readBundleIDFromPlist(atPath path: String) -> String? {
        guard let data = try? Data(contentsOf: URL(fileURLWithPath: path)) else { return nil }
        return readBundleIDFromPlistData(data)
    }

    private static func readBundleIDFromPlistData(_ data: Data) -> String? {
        guard let plist = try? PropertyListSerialization.propertyList(from: data, options: [], format: nil) as? [String: Any],
              let bundleID = plist["CFBundleIdentifier"] as? String,
              !bundleID.isEmpty else {
            return nil
        }
        return bundleID
    }

    // MARK: - Team ID Extraction

    /// Reads the authoritative Apple Team ID (X.509 Subject OU) and Organization Name (O)
    /// for all signing certificates in Keychain, keyed by uppercase certificate SHA-1.
    /// Note: For `Apple Development` certs, the ID in parentheses inside CN is the personal User ID,
    /// whereas the real Apple Team ID is always stored in the Subject OU field.
    static func extractTeamInfoByCertSHA1() -> [String: (teamID: String, orgName: String?)] {
        var result: [String: (teamID: String, orgName: String?)] = [:]

        let query: [String: Any] = [
            kSecClass as String: kSecClassIdentity,
            kSecReturnRef as String: true,
            kSecMatchLimit as String: kSecMatchLimitAll
        ]
        var itemsRef: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &itemsRef)
        guard status == errSecSuccess, let identities = itemsRef as? [SecIdentity] else {
            return result
        }

        let subjectKey = kSecOIDX509V1SubjectName as String
        let ouKey = kSecOIDOrganizationalUnitName as String
        let oKey = kSecOIDOrganizationName as String
        let labelKey = kSecPropertyKeyLabel as String
        let valueKey = kSecPropertyKeyValue as String

        for identity in identities {
            var certRef: SecCertificate?
            guard SecIdentityCopyCertificate(identity, &certRef) == errSecSuccess,
                  let cert = certRef else {
                continue
            }

            let certData = SecCertificateCopyData(cert) as Data
            let sha1 = sha1Hex(of: certData)

            guard let values = SecCertificateCopyValues(cert, [kSecOIDX509V1SubjectName] as CFArray, nil) as? [String: Any],
                  let subjectDict = values[subjectKey] as? [String: Any],
                  let subjectEntries = subjectDict[valueKey] as? [[String: Any]] else {
                continue
            }

            var teamID: String?
            var orgName: String?
            for entry in subjectEntries {
                guard let label = entry[labelKey] as? String,
                      let value = entry[valueKey] as? String else {
                    continue
                }
                if label == ouKey {
                    teamID = value
                } else if label == oKey {
                    orgName = value
                }
            }

            if let teamID = teamID, !teamID.isEmpty {
                result[sha1] = (teamID, orgName)
            }
        }

        return result
    }

    /// Reads the X.509 Validity NotAfter (expiration date) of a signing certificate in Keychain by its SHA-1.
    static func extractExpirationDate(forCertificateSHA1 targetSHA1: String) -> Date? {
        let normalizedTarget = targetSHA1.uppercased()
        guard !normalizedTarget.isEmpty else { return nil }

        let query: [String: Any] = [
            kSecClass as String: kSecClassIdentity,
            kSecReturnRef as String: true,
            kSecMatchLimit as String: kSecMatchLimitAll
        ]
        var itemsRef: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &itemsRef)
        guard status == errSecSuccess, let identities = itemsRef as? [SecIdentity] else {
            return nil
        }

        let notAfterKey = kSecOIDX509V1ValidityNotAfter as String
        let valueKey = kSecPropertyKeyValue as String

        for identity in identities {
            var certRef: SecCertificate?
            guard SecIdentityCopyCertificate(identity, &certRef) == errSecSuccess,
                  let cert = certRef else {
                continue
            }

            let certData = SecCertificateCopyData(cert) as Data
            guard sha1Hex(of: certData) == normalizedTarget else { continue }

            guard let values = SecCertificateCopyValues(cert, [kSecOIDX509V1ValidityNotAfter] as CFArray, nil) as? [String: Any],
                  let notAfterDict = values[notAfterKey] as? [String: Any],
                  let rawValue = notAfterDict[valueKey] else {
                return nil
            }

            if let date = rawValue as? Date {
                return date
            }
            if let number = rawValue as? NSNumber {
                return Date(timeIntervalSinceReferenceDate: number.doubleValue)
            }
            return nil
        }

        return nil
    }

    /// Fallback regex extraction from certificate Common Name (only used if Keychain OU lookup fails).
    static func extractTeamID(fromCertificateName name: String) -> String? {
        let pattern = "\\(([A-Z0-9]{10})\\)\\s*$"
        guard let regex = try? NSRegularExpression(pattern: pattern, options: []) else { return nil }
        let nsName = name as NSString
        guard let match = regex.firstMatch(in: name, options: [], range: NSRange(location: 0, length: nsName.length)),
              match.numberOfRanges >= 2 else {
            return nil
        }
        return nsName.substring(with: match.range(at: 1))
    }

    private static func sha1Hex(of data: Data) -> String {
        var digest = [UInt8](repeating: 0, count: Int(CC_SHA1_DIGEST_LENGTH))
        data.withUnsafeBytes { rawBuffer in
            _ = CC_SHA1(rawBuffer.baseAddress, CC_LONG(rawBuffer.count), &digest)
        }
        return digest.map { String(format: "%02X", $0) }.joined()
    }

    // MARK: - Xcode Discovery

    static func findXcodebuild() -> (executablePath: String, developerDir: String?)? {
        let fileManager = FileManager.default

        // 1. Check active xcode-select path first
        let selectResult = Process().execute("/usr/bin/xcode-select", workingDirectory: nil, arguments: ["-p"])
        if selectResult.status == 0 {
            let devDir = selectResult.output.trimmingCharacters(in: .whitespacesAndNewlines)
            let candidate = devDir.stringByAppendingPathComponent("usr/bin/xcodebuild")
            if !devDir.contains("CommandLineTools"), fileManager.isExecutableFile(atPath: candidate) {
                return (candidate, devDir)
            }
        }

        // 2. Scan /Applications for Xcode*.app
        let applicationsDir = "/Applications"
        if let apps = try? fileManager.contentsOfDirectory(atPath: applicationsDir) {
            let xcodeApps = apps
                .filter { $0.hasPrefix("Xcode") && $0.hasSuffix(".app") }
                .sorted { lhs, rhs in
                    if lhs == "Xcode.app" { return true }
                    if rhs == "Xcode.app" { return false }
                    return lhs > rhs
                }
            for app in xcodeApps {
                let devDir = applicationsDir
                    .stringByAppendingPathComponent(app)
                    .stringByAppendingPathComponent("Contents/Developer")
                let candidate = devDir.stringByAppendingPathComponent("usr/bin/xcodebuild")
                if fileManager.isExecutableFile(atPath: candidate) {
                    return (candidate, devDir)
                }
            }
        }

        return nil
    }

    // MARK: - Connected Physical iOS Device Discovery

    /// Lists physical iOS/iPadOS devices connected or paired with this Mac via `xcrun devicectl` (with `xctrace` fallback).
    static func listConnectedIOSDevices() -> [ConnectedIOSDevice] {
        var env: [String: String] = [:]
        if let devDir = findXcodebuild()?.developerDir {
            env["DEVELOPER_DIR"] = devDir
        }

        let devicectlDevices = listDevicesViaDevicectl(environment: env)
        if !devicectlDevices.isEmpty {
            return devicectlDevices
        }
        return listDevicesViaXctrace(environment: env)
    }

    private static func listDevicesViaDevicectl(environment: [String: String]) -> [ConnectedIOSDevice] {
        let tempJSON = NSTemporaryDirectory().stringByAppendingPathComponent("AppSignerDevices-\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(atPath: tempJSON) }

        let res = Process().execute(
            "/usr/bin/xcrun",
            workingDirectory: nil,
            arguments: ["devicectl", "list", "devices", "--json-output", tempJSON],
            environment: environment
        )
        guard res.status == 0,
              let data = try? Data(contentsOf: URL(fileURLWithPath: tempJSON)),
              let root = try? JSONSerialization.jsonObject(with: data, options: []) as? [String: Any],
              let resultObj = root["result"] as? [String: Any],
              let devicesArray = resultObj["devices"] as? [[String: Any]] else {
            return []
        }

        var devices: [ConnectedIOSDevice] = []
        var seenUDIDs = Set<String>()

        for item in devicesArray {
            let hw = item["hardwareProperties"] as? [String: Any] ?? [:]
            let dev = item["deviceProperties"] as? [String: Any] ?? [:]
            let conn = item["connectionProperties"] as? [String: Any] ?? [:]

            let reality = (hw["reality"] as? String ?? "").lowercased()
            if reality == "simulated" { continue }

            let platform = (hw["platform"] as? String ?? "").lowercased()
            guard platform == "ios" || platform == "ipados" else { continue }

            guard let udid = hw["udid"] as? String, !udid.isEmpty else { continue }
            guard seenUDIDs.insert(udid.lowercased()).inserted else { continue }

            let name = (dev["name"] as? String) ?? (hw["marketingName"] as? String) ?? "iOS Device"
            let model = hw["marketingName"] as? String
            let osVersion = dev["osVersionNumber"] as? String
            let tunnelState = (conn["tunnelState"] as? String ?? "").lowercased()
            let transportType = (conn["transportType"] as? String ?? "").lowercased()
            let isConnected = tunnelState == "connected" || transportType == "wired" || transportType == "localnetwork"

            devices.append(ConnectedIOSDevice(
                name: name,
                udid: udid,
                model: model,
                osVersion: osVersion,
                isConnected: isConnected
            ))
        }

        return devices.sorted { lhs, rhs in
            if lhs.isConnected != rhs.isConnected {
                return lhs.isConnected && !rhs.isConnected
            }
            return lhs.name < rhs.name
        }
    }

    private static func listDevicesViaXctrace(environment: [String: String]) -> [ConnectedIOSDevice] {
        let res = Process().execute(
            "/usr/bin/xcrun",
            workingDirectory: nil,
            arguments: ["xctrace", "list", "devices"],
            environment: environment
        )
        guard res.status == 0 else { return [] }

        var devices: [ConnectedIOSDevice] = []
        var seenUDIDs = Set<String>()
        var inDevicesSection = false
        let pattern = "^(.+?)\\s+\\(([0-9.]+)\\)\\s+\\(([0-9A-Fa-f-]+)\\)$"
        let regex = try? NSRegularExpression(pattern: pattern, options: [])

        for rawLine in res.output.components(separatedBy: .newlines) {
            let line = rawLine.trimmingCharacters(in: .whitespaces)
            if line == "== Devices ==" {
                inDevicesSection = true
                continue
            }
            if line.hasPrefix("== ") && inDevicesSection {
                break
            }
            guard inDevicesSection, !line.isEmpty else { continue }

            let nsLine = line as NSString
            guard let match = regex?.firstMatch(in: line, options: [], range: NSRange(location: 0, length: nsLine.length)),
                  match.numberOfRanges >= 4 else {
                continue
            }
            let name = nsLine.substring(with: match.range(at: 1))
            let osVersion = nsLine.substring(with: match.range(at: 2))
            let udid = nsLine.substring(with: match.range(at: 3))

            // Skip the host Mac entry (36-char standard UUID with 4 hyphens) and Apple Watch
            let hyphenCount = udid.filter { $0 == "-" }.count
            if hyphenCount >= 4 || name.lowercased().contains("mac") || name.lowercased().contains("watch") {
                continue
            }
            guard seenUDIDs.insert(udid.lowercased()).inserted else { continue }

            devices.append(ConnectedIOSDevice(
                name: name,
                udid: udid,
                model: nil,
                osVersion: osVersion,
                isConnected: true
            ))
        }

        return devices
    }

    // MARK: - Automatic Provisioning Profile Fetch

    static func fetchProfile(
        bundleID: String,
        teamID: String,
        deviceUDID: String? = nil,
        entitlementsPath: String? = nil,
        statusHandler: ((String) -> Void)? = nil
    ) -> Result<ProvisioningProfile, XcodeProvisioningFetchError> {
        let cleanBundleID = bundleID.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanTeamID = teamID.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !cleanBundleID.isEmpty else {
            return .failure(.invalidInput("Bundle ID cannot be empty."))
        }
        guard !cleanTeamID.isEmpty else {
            return .failure(.invalidInput("Team ID cannot be empty."))
        }
        guard let xcode = findXcodebuild() else {
            return .failure(.xcodeNotFound)
        }

        let fileManager = FileManager.default
        let tempRoot = NSTemporaryDirectory().stringByAppendingPathComponent("AppSignerAutoFetch-\(UUID().uuidString)")
        let stubSrcDir = tempRoot.stringByAppendingPathComponent("StubApp")
        let xcodeprojDir = tempRoot.stringByAppendingPathComponent("StubApp.xcodeproj")
        let derivedDataDir = tempRoot.stringByAppendingPathComponent("DerivedData")

        defer {
            try? fileManager.removeItem(atPath: tempRoot)
        }

        statusHandler?("Generating temporary project for automatic provisioning...")

        do {
            try fileManager.createDirectory(atPath: stubSrcDir, withIntermediateDirectories: true, attributes: nil)
            try fileManager.createDirectory(atPath: xcodeprojDir, withIntermediateDirectories: true, attributes: nil)

            // Minimal Objective-C main.m compiles very fast across all Xcode versions
            let mainM = """
            int main(int argc, char * argv[]) {
                return 0;
            }
            """
            try mainM.write(toFile: stubSrcDir.stringByAppendingPathComponent("main.m"), atomically: true, encoding: .utf8)

            let infoPlist = """
            <?xml version="1.0" encoding="UTF-8"?>
            <!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
            <plist version="1.0">
            <dict>
                <key>CFBundleDevelopmentRegion</key>
                <string>en</string>
                <key>CFBundleExecutable</key>
                <string>$(EXECUTABLE_NAME)</string>
                <key>CFBundleIdentifier</key>
                <string>$(PRODUCT_BUNDLE_IDENTIFIER)</string>
                <key>CFBundleInfoDictionaryVersion</key>
                <string>6.0</string>
                <key>CFBundleName</key>
                <string>$(PRODUCT_NAME)</string>
                <key>CFBundlePackageType</key>
                <string>APPL</string>
                <key>CFBundleShortVersionString</key>
                <string>1.0</string>
                <key>CFBundleVersion</key>
                <string>1</string>
            </dict>
            </plist>
            """
            try infoPlist.write(toFile: stubSrcDir.stringByAppendingPathComponent("Info.plist"), atomically: true, encoding: .utf8)

            var hasEntitlements = false
            if let entPath = entitlementsPath?.trimmingCharacters(in: .whitespacesAndNewlines),
               !entPath.isEmpty,
               fileManager.fileExists(atPath: entPath) {
                let destEnt = stubSrcDir.stringByAppendingPathComponent("StubApp.entitlements")
                try fileManager.copyItem(atPath: entPath, toPath: destEnt)
                hasEntitlements = true
            }

            let pbxproj = generateStubPbxproj(
                bundleID: cleanBundleID,
                teamID: cleanTeamID,
                includeEntitlements: hasEntitlements
            )
            try pbxproj.write(
                toFile: xcodeprojDir.stringByAppendingPathComponent("project.pbxproj"),
                atomically: true,
                encoding: .utf8
            )

            let schemesDir = xcodeprojDir.stringByAppendingPathComponent("xcshareddata/xcschemes")
            try fileManager.createDirectory(atPath: schemesDir, withIntermediateDirectories: true, attributes: nil)
            try generateStubScheme().write(
                toFile: schemesDir.stringByAppendingPathComponent("StubApp.xcscheme"),
                atomically: true,
                encoding: .utf8
            )
        } catch {
            return .failure(.workspaceCreationFailed(error.localizedDescription))
        }

        statusHandler?("Fetching provisioning profile via Xcode (\(cleanBundleID))...")

        var env: [String: String] = [:]
        if let devDir = xcode.developerDir {
            env["DEVELOPER_DIR"] = devDir
        }

        let cleanDeviceUDID = deviceUDID?.trimmingCharacters(in: .whitespacesAndNewlines)
        let destinationArg: String
        if let udid = cleanDeviceUDID, !udid.isEmpty {
            destinationArg = "id=\(udid)"
            statusHandler?("Registering device and fetching provisioning profile (\(cleanBundleID))...")
        } else {
            destinationArg = "generic/platform=iOS"
        }

        let buildArgs = [
            "-project", xcodeprojDir,
            "-scheme", "StubApp",
            "-configuration", "Debug",
            "-destination", destinationArg,
            "-derivedDataPath", derivedDataDir,
            "-allowProvisioningUpdates",
            "-allowProvisioningDeviceRegistration",
            "build"
        ]

        let result = Process().execute(xcode.executablePath, workingDirectory: tempRoot, arguments: buildArgs, environment: env)
        Log.write("Auto-fetch xcodebuild status=\(result.status)")
        if result.status != 0 {
            Log.write("Auto-fetch xcodebuild output:\n\(result.output)")
        }

        let now = Date().timeIntervalSince1970
        let profiles = ProvisioningProfile.getProfiles()
        let matchingProfiles = profiles.filter {
            $0.expires.timeIntervalSince1970 > now
            && $0.appID == cleanBundleID
            && ($0.teamID == cleanTeamID || $0.teamIdentifiers.contains(cleanTeamID))
        }

        // 1. If a device UDID was requested, prefer a profile that explicitly contains that device
        if let udid = cleanDeviceUDID, !udid.isEmpty {
            if let deviceMatch = matchingProfiles.first(where: { $0.includesDevice(udid) }) {
                return .success(deviceMatch)
            }
        }

        // 2. Check embedded.mobileprovision inside the built StubApp.app (always the exact profile Xcode just generated/used)
        let embeddedProfilePath = derivedDataDir
            .stringByAppendingPathComponent("Build/Products/Debug-iphoneos/StubApp.app/embedded.mobileprovision")
        if fileManager.fileExists(atPath: embeddedProfilePath),
           let installedPath = installProfileToXcodeDirectory(from: embeddedProfilePath),
           let profile = ProvisioningProfile(filename: installedPath) {
            return .success(profile)
        }

        // 3. Fallback to any valid cached exact match
        if let exactMatch = matchingProfiles.first {
            return .success(exactMatch)
        }

        // 3. Fallback: check wildcard match for the same Team ID if build succeeded
        if result.status == 0,
           let wildcardMatch = profiles.first(where: {
               $0.expires.timeIntervalSince1970 > now
               && ($0.teamID == cleanTeamID || $0.teamIdentifiers.contains(cleanTeamID))
               && matchesBundleID(cleanBundleID, profileAppID: $0.appID)
           }) {
            return .success(wildcardMatch)
        }

        if result.status != 0 {
            let errorSummary = summarizeXcodebuildErrors(result.output)
            return .failure(.xcodebuildFailed(errorSummary))
        }

        return .failure(.profileNotFoundAfterFetch)
    }

    private static func matchesBundleID(_ bundleID: String, profileAppID: String) -> Bool {
        if profileAppID == bundleID { return true }
        if profileAppID == "*" { return true }
        if profileAppID.hasSuffix("*") {
            let prefix = String(profileAppID.dropLast())
            return bundleID.hasPrefix(prefix)
        }
        return false
    }

    private static func installProfileToXcodeDirectory(from sourcePath: String) -> String? {
        let fileManager = FileManager.default
        guard let libraryURL = fileManager.urls(for: .libraryDirectory, in: .userDomainMask).first else {
            return nil
        }
        let targetDir = libraryURL.path.stringByAppendingPathComponent("Developer/Xcode/UserData/Provisioning Profiles")
        try? fileManager.createDirectory(atPath: targetDir, withIntermediateDirectories: true, attributes: nil)

        let destPath = targetDir.stringByAppendingPathComponent("\(UUID().uuidString).mobileprovision")
        do {
            try fileManager.copyItem(atPath: sourcePath, toPath: destPath)
            return destPath
        } catch {
            return nil
        }
    }

    private static func summarizeXcodebuildErrors(_ output: String) -> String {
        let errorLines = output
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { $0.contains("error:") || $0.contains("Code Signing Error") || $0.contains("No profiles for") }

        let uniqueLines = Array(NSOrderedSet(array: errorLines)) as? [String] ?? errorLines
        if !uniqueLines.isEmpty {
            return "Failed to auto-fetch provisioning profile via Xcode:\n" + uniqueLines.prefix(5).joined(separator: "\n")
        }
        let tail = output.components(separatedBy: .newlines).suffix(8).joined(separator: "\n")
        return "Failed to auto-fetch provisioning profile via Xcode:\n\(tail)"
    }

    // MARK: - Direct Device Installation

    /// Installs an .ipa or .app bundle onto a connected physical iOS device via `xcrun devicectl`.
    static func installApp(
        at appPath: String,
        toDeviceUDID deviceUDID: String,
        statusHandler: ((String) -> Void)? = nil
    ) -> Result<Void, XcodeProvisioningFetchError> {
        let cleanPath = appPath.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanUDID = deviceUDID.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !cleanPath.isEmpty, FileManager.default.fileExists(atPath: cleanPath) else {
            return .failure(.invalidInput("App file not found: \(cleanPath)"))
        }
        guard !cleanUDID.isEmpty else {
            return .failure(.invalidInput("No target device selected."))
        }
        guard let xcode = findXcodebuild() else {
            return .failure(.xcodeNotFound)
        }

        statusHandler?("Installing \(cleanPath.lastPathComponent) to device...")

        var env: [String: String] = [:]
        if let devDir = xcode.developerDir {
            env["DEVELOPER_DIR"] = devDir
        }

        let result = Process().execute(
            "/usr/bin/xcrun",
            workingDirectory: nil,
            arguments: ["devicectl", "device", "install", "app", "--device", cleanUDID, cleanPath],
            environment: env
        )

        Log.write("devicectl install status=\(result.status)")
        if result.status != 0 {
            Log.write("devicectl install output:\n\(result.output)")
            let errorLines = result.output
                .components(separatedBy: .newlines)
                .map { $0.trimmingCharacters(in: .whitespaces) }
                .filter { $0.localizedCaseInsensitiveContains("error") || $0.localizedCaseInsensitiveContains("failed") || $0.localizedCaseInsensitiveContains("unable") }
            let summary = errorLines.isEmpty
                ? result.output.components(separatedBy: .newlines).suffix(6).joined(separator: "\n")
                : errorLines.prefix(5).joined(separator: "\n")
            return .failure(.xcodebuildFailed("Failed to install app to device:\n\(summary)"))
        }

        return .success(())
    }

    private static func generateStubScheme() -> String {
        return """
        <?xml version="1.0" encoding="UTF-8"?>
        <Scheme
           LastUpgradeVersion = "1600"
           version = "1.7">
           <BuildAction
              parallelizeBuildables = "YES"
              buildImplicitDependencies = "YES">
              <BuildActionEntries>
                 <BuildActionEntry
                    buildForTesting = "NO"
                    buildForRunning = "YES"
                    buildForProfiling = "NO"
                    buildForArchiving = "NO"
                    buildForAnalyzing = "NO">
                    <BuildableReference
                       BuildableIdentifier = "primary"
                       BlueprintIdentifier = "A00000050000000000000001"
                       BuildableName = "StubApp.app"
                       BlueprintName = "StubApp"
                       ReferencedContainer = "container:StubApp.xcodeproj">
                    </BuildableReference>
                 </BuildActionEntry>
              </BuildActionEntries>
           </BuildAction>
           <LaunchAction
              buildConfiguration = "Debug"
              selectedDebuggerIdentifier = "Xcode.DebuggerFoundation.Debugger.LLDB"
              selectedLauncherIdentifier = "Xcode.DebuggerFoundation.Launcher.LLDB"
              launchStyle = "0"
              useCustomWorkingDirectory = "NO"
              ignoresPersistentStateOnLaunch = "NO"
              debugDocumentVersioning = "YES"
              debugServiceExtension = "internal"
              allowLocationSimulation = "YES">
           </LaunchAction>
        </Scheme>
        """
    }

    private static func generateStubPbxproj(bundleID: String, teamID: String, includeEntitlements: Bool) -> String {
        let escapedBundleID = bundleID.replacingOccurrences(of: "\"", with: "\\\"")
        let escapedTeamID = teamID.replacingOccurrences(of: "\"", with: "\\\"")
        let entitlementsSetting = includeEntitlements ? "\n\t\t\t\tCODE_SIGN_ENTITLEMENTS = StubApp/StubApp.entitlements;" : ""

        return """
        // !$*UTF8*$!
        {
        \tarchiveVersion = 1;
        \tclasses = {
        \t};
        \tobjectVersion = 56;
        \tobjects = {
        \t\tA00000010000000000000001 /* main.m in Sources */ = {isa = PBXBuildFile; fileRef = A00000020000000000000001 /* main.m */; };
        \t\tA00000020000000000000001 /* main.m */ = {isa = PBXFileReference; lastKnownFileType = sourcecode.c.objc; path = main.m; sourceTree = "<group>"; };
        \t\tA00000020000000000000002 /* StubApp.app */ = {isa = PBXFileReference; explicitFileType = wrapper.application; includeInIndex = 0; path = StubApp.app; sourceTree = BUILT_PRODUCTS_DIR; };
        \t\tA00000030000000000000001 /* Frameworks */ = {
        \t\t\tisa = PBXFrameworksBuildPhase;
        \t\t\tbuildActionMask = 2147483647;
        \t\t\tfiles = (
        \t\t\t);
        \t\t\trunOnlyForDeploymentPostprocessing = 0;
        \t\t};
        \t\tA00000040000000000000001 = {
        \t\t\tisa = PBXGroup;
        \t\t\tchildren = (
        \t\t\t\tA00000040000000000000002 /* StubApp */,
        \t\t\t\tA00000040000000000000003 /* Products */,
        \t\t\t);
        \t\t\tsourceTree = "<group>";
        \t\t};
        \t\tA00000040000000000000002 /* StubApp */ = {
        \t\t\tisa = PBXGroup;
        \t\t\tchildren = (
        \t\t\t\tA00000020000000000000001 /* main.m */,
        \t\t\t);
        \t\t\tpath = StubApp;
        \t\t\tsourceTree = "<group>";
        \t\t};
        \t\tA00000040000000000000003 /* Products */ = {
        \t\t\tisa = PBXGroup;
        \t\t\tchildren = (
        \t\t\t\tA00000020000000000000002 /* StubApp.app */,
        \t\t\t);
        \t\t\tname = Products;
        \t\t\tsourceTree = "<group>";
        \t\t};
        \t\tA00000050000000000000001 /* StubApp */ = {
        \t\t\tisa = PBXNativeTarget;
        \t\t\tbuildConfigurationList = A00000080000000000000002 /* Build configuration list for PBXNativeTarget "StubApp" */;
        \t\t\tbuildPhases = (
        \t\t\t\tA00000060000000000000001 /* Sources */,
        \t\t\t\tA00000030000000000000001 /* Frameworks */,
        \t\t\t);
        \t\t\tbuildRules = (
        \t\t\t);
        \t\t\tdependencies = (
        \t\t\t);
        \t\t\tname = StubApp;
        \t\t\tproductName = StubApp;
        \t\t\tproductReference = A00000020000000000000002 /* StubApp.app */;
        \t\t\tproductType = "com.apple.product-type.application";
        \t\t};
        \t\tA00000070000000000000001 /* Project object */ = {
        \t\t\tisa = PBXProject;
        \t\t\tattributes = {
        \t\t\t\tTargetAttributes = {
        \t\t\t\t\tA00000050000000000000001 = {
        \t\t\t\t\t\tDevelopmentTeam = "\(escapedTeamID)";
        \t\t\t\t\t\tProvisioningStyle = Automatic;
        \t\t\t\t\t};
        \t\t\t\t};
        \t\t\t};
        \t\t\tbuildConfigurationList = A00000080000000000000001 /* Build configuration list for PBXProject "StubApp" */;
        \t\t\tcompatibilityVersion = "Xcode 14.0";
        \t\t\tdevelopmentRegion = en;
        \t\t\thasScannedForEncodings = 0;
        \t\t\tknownRegions = (
        \t\t\t\ten,
        \t\t\t);
        \t\t\tmainGroup = A00000040000000000000001;
        \t\t\tproductRefGroup = A00000040000000000000003 /* Products */;
        \t\t\tprojectDirPath = "";
        \t\t\tprojectRoot = "";
        \t\t\ttargets = (
        \t\t\t\tA00000050000000000000001 /* StubApp */,
        \t\t\t);
        \t\t};
        \t\tA00000060000000000000001 /* Sources */ = {
        \t\t\tisa = PBXSourcesBuildPhase;
        \t\t\tbuildActionMask = 2147483647;
        \t\t\tfiles = (
        \t\t\t\tA00000010000000000000001 /* main.m in Sources */,
        \t\t\t);
        \t\t\trunOnlyForDeploymentPostprocessing = 0;
        \t\t};
        \t\tA00000090000000000000001 /* Debug */ = {
        \t\t\tisa = XCBuildConfiguration;
        \t\t\tbuildSettings = {
        \t\t\t\tSDKROOT = iphoneos;
        \t\t\t\tIPHONEOS_DEPLOYMENT_TARGET = 15.0;
        \t\t\t};
        \t\t\tname = Debug;
        \t\t};
        \t\tA00000090000000000000002 /* Debug */ = {
        \t\t\tisa = XCBuildConfiguration;
        \t\t\tbuildSettings = {
        \t\t\t\tCODE_SIGN_IDENTITY = "Apple Development";
        \t\t\t\tCODE_SIGN_STYLE = Automatic;
        \t\t\t\tDEVELOPMENT_TEAM = "\(escapedTeamID)";
        \t\t\t\tGENERATE_INFOPLIST_FILE = NO;
        \t\t\t\tINFOPLIST_FILE = StubApp/Info.plist;
        \t\t\t\tIPHONEOS_DEPLOYMENT_TARGET = 15.0;
        \t\t\t\tPRODUCT_BUNDLE_IDENTIFIER = "\(escapedBundleID)";
        \t\t\t\tPRODUCT_NAME = StubApp;
        \t\t\t\tSDKROOT = iphoneos;
        \t\t\t\tSUPPORTED_PLATFORMS = iphoneos;
        \t\t\t\tTARGETED_DEVICE_FAMILY = "1,2";\(entitlementsSetting)
        \t\t\t};
        \t\t\tname = Debug;
        \t\t};
        \t\tA00000080000000000000001 /* Build configuration list for PBXProject "StubApp" */ = {
        \t\t\tisa = XCConfigurationList;
        \t\t\tbuildConfigurations = (
        \t\t\t\tA00000090000000000000001 /* Debug */,
        \t\t\t);
        \t\t\tdefaultConfigurationIsVisible = 0;
        \t\t\tdefaultConfigurationName = Debug;
        \t\t};
        \t\tA00000080000000000000002 /* Build configuration list for PBXNativeTarget "StubApp" */ = {
        \t\t\tisa = XCConfigurationList;
        \t\t\tbuildConfigurations = (
        \t\t\t\tA00000090000000000000002 /* Debug */,
        \t\t\t);
        \t\t\tdefaultConfigurationIsVisible = 0;
        \t\t\tdefaultConfigurationName = Debug;
        \t\t};
        \t};
        \trootObject = A00000070000000000000001 /* Project object */;
        }
        """
    }
}

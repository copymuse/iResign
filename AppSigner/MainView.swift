import Cocoa
import Foundation

struct SigningCertificate {
    let sha1: String
    let name: String

    var codesignIdentity: String {
        return sha1.isEmpty ? name : sha1
    }
}

class ProfileMenuItemView: NSView {
    private let checkmarkLabel = NSTextField(labelWithString: "✓")
    private let titleLabel = NSTextField(labelWithString: "")
    private let subtitleLabel = NSTextField(labelWithString: "")
    private let deleteButton = NSButton()
    private var isHovered = false
    private var onSelect: (() -> Void)?
    private var onDelete: (() -> Void)?

    init(title: String, subtitle: String, width: CGFloat = 380, onSelect: @escaping () -> Void, onDelete: @escaping () -> Void) {
        self.onSelect = onSelect
        self.onDelete = onDelete
        super.init(frame: NSRect(x: 0, y: 0, width: width, height: 38))
        autoresizingMask = [.width]
        setupViews(title: title, subtitle: subtitle)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func setupViews(title: String, subtitle: String) {
        checkmarkLabel.font = NSFont.menuFont(ofSize: 13)
        checkmarkLabel.alignment = .center
        checkmarkLabel.frame = NSRect(x: 6, y: 11, width: 14, height: 17)
        addSubview(checkmarkLabel)

        titleLabel.stringValue = title
        titleLabel.font = NSFont.menuFont(ofSize: 13)
        titleLabel.lineBreakMode = .byTruncatingTail
        titleLabel.frame = NSRect(x: 22, y: 18, width: bounds.width - 58, height: 17)
        titleLabel.autoresizingMask = [.width]
        addSubview(titleLabel)

        subtitleLabel.stringValue = subtitle
        subtitleLabel.font = NSFont.systemFont(ofSize: 10.5)
        subtitleLabel.textColor = .secondaryLabelColor
        subtitleLabel.lineBreakMode = .byTruncatingTail
        subtitleLabel.frame = NSRect(x: 22, y: 4, width: bounds.width - 58, height: 14)
        subtitleLabel.autoresizingMask = [.width]
        addSubview(subtitleLabel)

        deleteButton.isBordered = false
        deleteButton.bezelStyle = .inline
        deleteButton.toolTip = "Delete provisioning profile"
        if #available(macOS 11.0, *), let trashImage = NSImage(systemSymbolName: "trash", accessibilityDescription: "Delete") {
            deleteButton.image = trashImage
            deleteButton.imagePosition = .imageOnly
            deleteButton.contentTintColor = .secondaryLabelColor
        } else {
            deleteButton.title = "×"
            deleteButton.font = NSFont.systemFont(ofSize: 13, weight: .medium)
        }
        deleteButton.frame = NSRect(x: bounds.width - 32, y: 7, width: 24, height: 24)
        deleteButton.autoresizingMask = [.minXMargin]
        deleteButton.target = self
        deleteButton.action = #selector(deleteClicked)
        addSubview(deleteButton)
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        isHovered = false
        updateAppearance()
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        for area in trackingAreas {
            removeTrackingArea(area)
        }
        let area = NSTrackingArea(
            rect: bounds,
            options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect],
            owner: self,
            userInfo: nil
        )
        addTrackingArea(area)
    }

    override func mouseEntered(with event: NSEvent) {
        isHovered = true
        updateAppearance()
    }

    override func mouseExited(with event: NSEvent) {
        isHovered = false
        updateAppearance()
    }

    override func mouseUp(with event: NSEvent) {
        let point = convert(event.locationInWindow, from: nil)
        if deleteButton.frame.contains(point) {
            return
        }
        enclosingMenuItem?.menu?.cancelTracking()
        onSelect?()
    }

    @objc private func deleteClicked() {
        enclosingMenuItem?.menu?.cancelTracking()
        DispatchQueue.main.async { [weak self] in
            self?.onDelete?()
        }
    }

    private func updateAppearance() {
        let isSelected = (enclosingMenuItem?.state == .on)
        checkmarkLabel.isHidden = !isSelected
        if isHovered {
            checkmarkLabel.textColor = .alternateSelectedControlTextColor
            titleLabel.textColor = .alternateSelectedControlTextColor
            subtitleLabel.textColor = NSColor.alternateSelectedControlTextColor.withAlphaComponent(0.85)
            if #available(macOS 11.0, *) {
                deleteButton.contentTintColor = .alternateSelectedControlTextColor
            }
        } else {
            checkmarkLabel.textColor = .labelColor
            titleLabel.textColor = .labelColor
            subtitleLabel.textColor = .secondaryLabelColor
            if #available(macOS 11.0, *) {
                deleteButton.contentTintColor = .secondaryLabelColor
            }
        }
        needsDisplay = true
    }

    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)
        if isHovered {
            NSColor.selectedContentBackgroundColor.setFill()
            let highlightRect = bounds.insetBy(dx: 5, dy: 1)
            NSBezierPath(roundedRect: highlightRect, xRadius: 5, yRadius: 5).fill()
        }
    }
}

class FlippedClipContentView: NSView {
    override var isFlipped: Bool { return true }
}

class IPALibraryCellView: NSTableCellView {
    private let cardView = NSView()
    private let iconView = NSImageView()
    private let titleLabel = NSTextField(labelWithString: "")
    private let subtitleLabel = NSTextField(labelWithString: "")
    private let metaLabel = NSTextField(labelWithString: "")
    private let statusBadge = DSStatusBadgeView()

    private var isRowSelected = false
    private var isHovered = false

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        setupViews()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupViews()
    }

    private func setupViews() {
        cardView.wantsLayer = true
        cardView.translatesAutoresizingMaskIntoConstraints = false

        iconView.wantsLayer = true
        iconView.layer?.cornerRadius = 8
        iconView.layer?.masksToBounds = true
        iconView.imageScaling = .scaleProportionallyUpOrDown
        iconView.translatesAutoresizingMaskIntoConstraints = false

        titleLabel.font = DSFont.titleMd
        titleLabel.textColor = DSColor.onSurface
        titleLabel.lineBreakMode = .byTruncatingTail
        titleLabel.translatesAutoresizingMaskIntoConstraints = false

        subtitleLabel.font = DSFont.monoSm
        subtitleLabel.textColor = DSColor.onSurfaceVariant
        subtitleLabel.lineBreakMode = .byTruncatingMiddle
        subtitleLabel.translatesAutoresizingMaskIntoConstraints = false

        metaLabel.font = DSFont.bodySm
        metaLabel.textColor = DSColor.onSurfaceVariant
        metaLabel.lineBreakMode = .byTruncatingTail
        metaLabel.translatesAutoresizingMaskIntoConstraints = false

        statusBadge.setContentHuggingPriority(.required, for: .horizontal)
        statusBadge.setContentCompressionResistancePriority(.required, for: .horizontal)
        titleLabel.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)

        addSubview(cardView)
        cardView.addSubview(iconView)
        cardView.addSubview(titleLabel)
        cardView.addSubview(subtitleLabel)
        cardView.addSubview(metaLabel)
        cardView.addSubview(statusBadge)

        NSLayoutConstraint.activate([
            cardView.topAnchor.constraint(equalTo: topAnchor, constant: 2),
            cardView.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -2),
            cardView.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 10),
            cardView.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -10),

            iconView.leadingAnchor.constraint(equalTo: cardView.leadingAnchor, constant: 12),
            iconView.centerYAnchor.constraint(equalTo: cardView.centerYAnchor),
            iconView.widthAnchor.constraint(equalToConstant: 40),
            iconView.heightAnchor.constraint(equalToConstant: 40),

            statusBadge.trailingAnchor.constraint(equalTo: cardView.trailingAnchor, constant: -12),
            statusBadge.centerYAnchor.constraint(equalTo: cardView.centerYAnchor),

            titleLabel.leadingAnchor.constraint(equalTo: iconView.trailingAnchor, constant: 12),
            titleLabel.trailingAnchor.constraint(lessThanOrEqualTo: statusBadge.leadingAnchor, constant: -8),
            titleLabel.topAnchor.constraint(equalTo: cardView.topAnchor, constant: 9),

            subtitleLabel.leadingAnchor.constraint(equalTo: titleLabel.leadingAnchor),
            subtitleLabel.trailingAnchor.constraint(lessThanOrEqualTo: statusBadge.leadingAnchor, constant: -8),
            subtitleLabel.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 1),

            metaLabel.leadingAnchor.constraint(equalTo: titleLabel.leadingAnchor),
            metaLabel.trailingAnchor.constraint(lessThanOrEqualTo: statusBadge.leadingAnchor, constant: -8),
            metaLabel.topAnchor.constraint(equalTo: subtitleLabel.bottomAnchor, constant: 1)
        ])

        updateCardAppearance()
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        for area in trackingAreas {
            removeTrackingArea(area)
        }
        addTrackingArea(NSTrackingArea(
            rect: bounds,
            options: [.mouseEnteredAndExited, .activeInKeyWindow, .inVisibleRect],
            owner: self,
            userInfo: nil
        ))
    }

    override func mouseEntered(with event: NSEvent) {
        isHovered = true
        updateCardAppearance()
    }

    override func mouseExited(with event: NSEvent) {
        isHovered = false
        updateCardAppearance()
    }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        updateCardAppearance()
    }

    func setSelected(_ selected: Bool) {
        isRowSelected = selected
        updateCardAppearance()
    }

    func configure(with item: IPALibraryItem, icon: NSImage, isSelected: Bool) {
        iconView.image = icon
        iconView.alphaValue = item.signingStatus == .signed ? 1.0 : 0.85
        titleLabel.stringValue = item.displayName
        subtitleLabel.stringValue = item.bundleID ?? item.filePath.lastPathComponent
        let missingSuffix = item.fileExists ? "" : " · Missing"
        metaLabel.stringValue = "v\(item.versionSummary) · \(item.formattedFileSize)\(missingSuffix)"
        metaLabel.textColor = item.fileExists ? DSColor.onSurfaceVariant : DSColor.error
        statusBadge.configure(
            text: item.signingStatus.displayTitle,
            backgroundColor: item.signingStatus.badgeBackgroundColor,
            dotColor: item.signingStatus.badgeDotColor,
            textColor: item.signingStatus.badgeTextColor
        )
        isRowSelected = isSelected
        updateCardAppearance()
    }

    private func updateCardAppearance() {
        effectiveAppearance.performAsCurrentDrawingAppearance {
            cardView.layer?.cornerRadius = 12
            cardView.layer?.borderWidth = 1

            if isRowSelected {
                cardView.layer?.backgroundColor = DSColor.sidebarCardSelected.cgColor
                cardView.layer?.borderColor = DSColor.primary.withAlphaComponent(0.45).cgColor
                cardView.layer?.shadowColor = NSColor.black.cgColor
                cardView.layer?.shadowOpacity = 0.06
                cardView.layer?.shadowRadius = 5
                cardView.layer?.shadowOffset = NSSize(width: 0, height: -1)
            } else if isHovered {
                cardView.layer?.backgroundColor = DSColor.sidebarCardHover.cgColor
                cardView.layer?.borderColor = DSColor.outlineVariant.withAlphaComponent(0.45).cgColor
                cardView.layer?.shadowOpacity = 0.0
            } else {
                cardView.layer?.backgroundColor = NSColor.clear.cgColor
                cardView.layer?.borderColor = NSColor.clear.cgColor
                cardView.layer?.shadowOpacity = 0.0
            }
        }
    }
}

class MainView: NSView, URLSessionDataDelegate, URLSessionDelegate, URLSessionDownloadDelegate, NSTextFieldDelegate, NSSearchFieldDelegate, NSTableViewDataSource, NSTableViewDelegate, NSSplitViewDelegate {

    //MARK: Programmatic UI Controls
    var ProvisioningProfilesPopup: NSPopUpButton!
    var RefreshProfilesButton: NSButton!
    var AutoFetchProfileButton: NSButton!
    var CodesigningCertsPopup: NSPopUpButton!
    var InstallDevicePopup: NSPopUpButton!
    var RefreshDevicesButton: NSButton!
    var InstallButton: NSButton!
    var StatusLabel: NSTextField!
    var InputFileText: NSTextField!
    var BrowseButton: NSButton!
    var StartButton: NSButton!
    var NewApplicationIDTextField: NSTextField!
    var downloadProgress: NSProgressIndicator!
    var appDisplayName: NSTextField!
    var appShortVersion: NSTextField!
    var appVersion: NSTextField!
    var ignorePluginsCheckbox: NSButton!
    var noGetTaskAllowCheckbox: NSButton!
    var NewEntitlementsTextField: NSTextField!
    var autoInstallCheckbox: NSButton!
    var browseEntitlementsButton: NSButton!

    //MARK: Library & Detail UI
    private let libraryStore = IPALibraryStore()
    private var filteredLibraryItems: [IPALibraryItem] = []
    private var selectedLibraryItem: IPALibraryItem?
    private var librarySearchQuery: String = ""
    private var libraryFilterIndex: Int = 0
    private var isControlsEnabled = true

    private var splitView: NSSplitView!
    private var libraryTableView: NSTableView!
    private var librarySearchField: NSSearchField!
    private var libraryFilterControl: DSSegmentedFilterView!
    private var libraryCountLabel: NSTextField!
    private var libraryEmptyStateView: NSView!
    private var detailEmptyStateView: NSView!
    private var detailScrollView: NSScrollView!

    private var detailIconView: NSImageView!
    private var detailTitleLabel: NSTextField!
    private var detailSubtitleLabel: NSTextField!
    private var detailStatusBadge: DSStatusBadgeView!
    private var detailRevealButton: NSButton!
    private var detailRemoveButton: NSButton!
    private var detailRefreshButton: NSButton!
    private var overviewCardView: NSView!
    private var statusDotView: NSView!

    private var infoBundleIDValue: NSTextField!
    private var infoVersionValue: NSTextField!
    private var infoMinOSValue: NSTextField!
    private var infoFileSizeValue: NSTextField!
    private var infoSigningValue: NSTextField!
    private var infoProfileValue: NSTextField!
    private var infoComponentsValue: NSTextField!
    private var infoPathValue: NSTextField!
    private var statusBarClickButton: NSButton!
    
    //MARK: Variables
    var provisioningProfiles:[ProvisioningProfile] = []
    @objc var codesigningCerts: [String] = []
    var allCodesigningCerts: [SigningCertificate] = []
    var displayedCodesigningCerts: [SigningCertificate] = []
    var connectedDevices: [ConnectedIOSDevice] = []
    var selectedProfile: ProvisioningProfile?
    var detectedInputBundleID: String?
    var lastAutoFilledBundleID: String?
    @objc var profileFilename: String?
    @objc var ReEnableNewApplicationID = false
    @objc var PreviousNewApplicationID = ""
    @objc var outputFile: String?
    var startSize: CGFloat?
    @objc var NibLoaded = false
    var shouldCheckPlugins: Bool!
    var shouldSkipGetTaskAllow: Bool!
    @objc var newEntitlementsPath: String!

    //MARK: Constants
    let signableExtensions = ["dylib","so","0","vis","pvr","framework","appex","app"]
    @objc let defaults = UserDefaults()
    @objc let fileManager = FileManager.default
    @objc let bundleID = Bundle.main.bundleIdentifier
    @objc let arPath = "/usr/bin/ar"
    @objc let mktempPath = "/usr/bin/mktemp"
    @objc let tarPath = "/usr/bin/tar"
    @objc let unzipPath = "/usr/bin/unzip"
    @objc let zipPath = "/usr/bin/zip"
    @objc let defaultsPath = "/usr/bin/defaults"
    @objc let codesignPath = "/usr/bin/codesign"
    @objc let securityPath = "/usr/bin/security"
    @objc let chmodPath = "/bin/chmod"
//    let plistbuddyPath = "/usr/libexec/plistbuddy"
    
    //MARK: Drag / Drop
    static let urlFileTypes = ["ipa", "deb"]
    static let allowedFileTypes = urlFileTypes + ["app", "appex", "xcarchive"]
    static let fileTypes = allowedFileTypes + ["mobileprovision"]
    @objc var fileTypeIsOk = false
    
    @objc func fileDropped(_ filename: String){
        switch filename.pathExtension.lowercased() {
        case let ext where MainView.allowedFileTypes.contains(ext):
            importFilesToLibrary([filename])
        case "mobileprovision":
            ProvisioningProfilesPopup.selectItem(at: 1)
            checkProfileID(ProvisioningProfile(filename: filename))
        default:
            break
        }
    }
    
    @objc func urlDropped(_ url: NSURL){
        if let urlString = url.absoluteString {
            InputFileText.stringValue = urlString
            selectLibraryItem(nil, clearInputField: false)
        }
    }
    
    override func draggingEntered(_ sender: NSDraggingInfo) -> NSDragOperation {
        if checkExtension(sender) == true {
            self.fileTypeIsOk = true
            return .copy
        } else {
            self.fileTypeIsOk = false
            return NSDragOperation()
        }
    }
    
    override func draggingUpdated(_ sender: NSDraggingInfo) -> NSDragOperation {
        if self.fileTypeIsOk {
            return .copy
        } else {
            return NSDragOperation()
        }
    }
    
    override func performDragOperation(_ sender: NSDraggingInfo) -> Bool {
        let pasteboard = sender.draggingPasteboard
        if let board = pasteboard.propertyList(forType: NSPasteboard.PasteboardType(rawValue: "NSFilenamesPboardType")) as? [String], !board.isEmpty {
            var appFiles: [String] = []
            for filePath in board {
                let ext = filePath.pathExtension.lowercased()
                if MainView.allowedFileTypes.contains(ext) {
                    appFiles.append(filePath)
                } else if ext == "mobileprovision" {
                    ProvisioningProfilesPopup.selectItem(at: 1)
                    checkProfileID(ProvisioningProfile(filename: filePath))
                }
            }
            if !appFiles.isEmpty {
                importFilesToLibrary(appFiles)
                return true
            }
            return true
        }
        if let types = pasteboard.types {
            if types.contains(NSPasteboard.PasteboardType(rawValue: "NSURLPboardType")) {
                if let url = NSURL(from: pasteboard) {
                    urlDropped(url)
                    return true
                }
            }
        }
        return false
    }
    
    @objc func checkExtension(_ drag: NSDraggingInfo) -> Bool {
        if let board = drag.draggingPasteboard.propertyList(forType: NSPasteboard.PasteboardType(rawValue: "NSFilenamesPboardType")) as? [String], !board.isEmpty {
            return board.contains { MainView.fileTypes.contains($0.pathExtension.lowercased()) }
        }
        if let types = drag.draggingPasteboard.types {
            if types.contains(NSPasteboard.PasteboardType(rawValue: "NSURLPboardType")) {
                if let url = NSURL(from: drag.draggingPasteboard),
                    let suffix = url.pathExtension {
                        return MainView.urlFileTypes.contains(suffix.lowercased())
                }
            }
        }
        return false
    }
    
    //MARK: Functions
    
    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        registerForDraggedTypes([NSPasteboard.PasteboardType(rawValue: "NSFilenamesPboardType"), NSPasteboard.PasteboardType(rawValue: "NSURLPboardType")])
    }
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        registerForDraggedTypes([NSPasteboard.PasteboardType(rawValue: "NSFilenamesPboardType"), NSPasteboard.PasteboardType(rawValue: "NSURLPboardType")])
    }
    override func awakeFromNib() {
        super.awakeFromNib()
        
        if NibLoaded == false {
            NibLoaded = true
            setupUI()
            InputFileText.delegate = self

            populateCodesigningCerts()
            if let defaultCert = defaults.string(forKey: "signingCertificate") {
                if let idx = displayedCodesigningCerts.firstIndex(where: { $0.name == defaultCert || $0.sha1 == defaultCert }) {
                    Log.write("Loaded Codesigning Certificate from Defaults: \(defaultCert)")
                    CodesigningCertsPopup.selectItem(at: idx)
                }
            }
            populateProvisioningProfiles()
            populateConnectedDevices(showStatus: false)

            reloadLibraryData(selectingID: libraryStore.items.first?.id)
            setStatus("Ready")
            if checkXcodeCLI() == false {
                if #available(OSX 10.10, *) {
                    let _ = installXcodeCLI()
                } else {
                    let alert = NSAlert()
                    alert.messageText = "Please install the Xcode command line tools and re-launch this application."
                    alert.runModal()
                }
                
                NSApplication.shared.terminate(self)
            }
            UpdatesController.checkForUpdate()
        }
    }
    
    func installXcodeCLI() -> AppSignerTaskOutput {
        return Process().execute("/usr/bin/xcode-select", workingDirectory: nil, arguments: ["--install"])
    }
    
    @objc func checkXcodeCLI() -> Bool {
        if #available(OSX 10.10, *) {
            if Process().execute("/usr/bin/xcode-select", workingDirectory: nil, arguments: ["-p"]).status   != 0 {
                return false
            }
        } else {
            if Process().execute("/usr/sbin/pkgutil", workingDirectory: nil, arguments: ["--pkg-info=com.apple.pkg.DeveloperToolsCLI"]).status != 0 {
                // Command line tools not available
                return false
            }
        }
        
        return true
    }
    
    @objc func makeTempFolder()->String?{
        let tempTask = Process().execute(mktempPath, workingDirectory: nil, arguments: ["-d","-t",bundleID!])
        if tempTask.status != 0 {
            return nil
        }
        return tempTask.output.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines)
    }
    
    @objc func setStatus(_ status: String){
        if (!Thread.isMainThread){
            DispatchQueue.main.sync{
                setStatus(status)
            }
        }
        else{
            StatusLabel?.stringValue = status
            let lower = status.lowercased()
            if lower.hasPrefix("error") || lower.hasPrefix("unable") || lower.contains("failed") || lower.contains("expired") {
                statusDotView?.layer?.backgroundColor = DSColor.error.cgColor
            } else if lower.contains("signing") || lower.contains("codesigning") || lower.contains("installing") || lower.contains("extracting") || lower.contains("packaging") || lower.contains("fetching") || lower.contains("refreshing") || lower.contains("inspecting") {
                statusDotView?.layer?.backgroundColor = DSColor.primaryContainer.cgColor
            } else {
                statusDotView?.layer?.backgroundColor = DSColor.success.cgColor
            }
            Log.write(status)
        }
    }
    
    @objc func populateProvisioningProfiles(){
        let zeroWidthSpace = "​"
        self.provisioningProfiles = ProvisioningProfile.getProfiles().sorted {
            ($0.name == $1.name && $0.created.timeIntervalSince1970 > $1.created.timeIntervalSince1970) || $0.name < $1.name
        }
        setStatus("Found \(provisioningProfiles.count) Provisioning Profile\(provisioningProfiles.count>1 || provisioningProfiles.count<1 ? "s":"")")
        ProvisioningProfilesPopup.removeAllItems()
        ProvisioningProfilesPopup.addItems(withTitles: [
            "Re-Sign Only",
            "Choose Custom File",
            "––––––––––––––––––––––"
        ])
        let formatter = DateFormatter()
        formatter.dateStyle = .short
        formatter.timeStyle = .medium
        let expiryDateFormatter = DateFormatter()
        expiryDateFormatter.dateFormat = "yyyy-MM-dd"
        var newProfiles: [ProvisioningProfile] = []
        var zeroWidthPadding: String = ""
        let menuWidth = max(ProvisioningProfilesPopup.bounds.width, 360)
        for profile in provisioningProfiles {
            zeroWidthPadding = "\(zeroWidthPadding)\(zeroWidthSpace)"
            if profile.expires.timeIntervalSince1970 > Date().timeIntervalSince1970 {
                let profileIndex = newProfiles.count
                newProfiles.append(profile)
                
                let closedTitle = "\(profile.name)\(zeroWidthPadding) (\(profile.teamID))"
                let displayTitle = "\(profile.name) (\(profile.teamID))"
                let expiryStr = expiryDateFormatter.string(from: profile.expires)
                let item = NSMenuItem(title: closedTitle, action: nil, keyEquivalent: "")
                let menuItemIndex = profileIndex + 3
                item.view = ProfileMenuItemView(
                    title: displayTitle,
                    subtitle: "Expires: \(expiryStr)",
                    width: menuWidth,
                    onSelect: { [weak self] in
                        guard let self = self else { return }
                        self.ProvisioningProfilesPopup.selectItem(at: menuItemIndex)
                        self.chooseProvisioningProfile(self.ProvisioningProfilesPopup)
                    },
                    onDelete: { [weak self] in
                        self?.confirmAndDeleteProfile(profile)
                    }
                )
                ProvisioningProfilesPopup.menu?.addItem(item)
                
                let toolTipItems = [
                    "\(profile.name)",
                    "",
                    "App ID: \(profile.appID)",
                    "Team ID: \(profile.teamID)",
                    "Created: \(formatter.string(from: profile.created as Date))",
                    "Expires: \(formatter.string(from: profile.expires as Date))",
                    "File: \(profile.filename)"
                ]
                item.toolTip = toolTipItems.joined(separator: "\n")
                setStatus("Added profile \(profile.appID), expires (\(formatter.string(from: profile.expires as Date)))")
            } else {
                setStatus("Skipped profile \(profile.appID), expired (\(formatter.string(from: profile.expires as Date)))")
            }
        }
        self.provisioningProfiles = newProfiles
        chooseProvisioningProfile(ProvisioningProfilesPopup)
    }
    
    func getCodesigningCertItems() -> [SigningCertificate] {
        var certsByKey: [String: SigningCertificate] = [:]
        let policies = ["codesigning", "appleID"]
        let pattern = "^\\s*\\d+\\)\\s+([0-9A-Fa-f]{40})\\s+\"(.+)\""
        let regex = try? NSRegularExpression(pattern: pattern, options: [])

        for policy in policies {
            let securityResult = Process().execute(securityPath, workingDirectory: nil, arguments: ["find-identity", "-v", "-p", policy])
            guard !securityResult.output.isEmpty else { continue }

            for line in securityResult.output.components(separatedBy: .newlines) {
                let nsLine = line as NSString
                if let match = regex?.firstMatch(in: line, options: [], range: NSRange(location: 0, length: nsLine.length)),
                   match.numberOfRanges >= 3 {
                    let sha1 = nsLine.substring(with: match.range(at: 1)).uppercased()
                    let name = nsLine.substring(with: match.range(at: 2))
                    if certsByKey[sha1] == nil {
                        certsByKey[sha1] = SigningCertificate(sha1: sha1, name: name)
                    }
                }
            }
        }

        return certsByKey.values.sorted { lhs, rhs in
            if lhs.name == rhs.name {
                return lhs.sha1 < rhs.sha1
            }
            return lhs.name < rhs.name
        }
    }

    @objc func getCodesigningCerts() -> [String] {
        return getCodesigningCertItems().map { $0.name }
    }
    
    @objc func showCodesignCertsErrorAlert(){
        let alert = NSAlert()
        alert.messageText = "No codesigning certificates found"
        alert.informativeText = "I can attempt to fix this automatically, would you like me to try?"
        alert.addButton(withTitle: "Yes")
        alert.addButton(withTitle: "No")
        if alert.runModal() == NSApplication.ModalResponse.alertFirstButtonReturn {
            if let tempFolder = makeTempFolder() {
                iASShared.fixSigning(tempFolder)
                try? fileManager.removeItem(atPath: tempFolder)
                populateCodesigningCerts()
            }
        }
    }
    
    @objc func showNewEntitlementsPathErrorAlert(){
        let alert = NSAlert()
        alert.messageText = "Entitlements file not found"
        alert.informativeText = "Please enter a valid path to an entitlements file."
        alert.addButton(withTitle: "OK")
        alert.runModal()
    }
    
    @objc func populateCodesigningCerts() {
        self.allCodesigningCerts = getCodesigningCertItems()
        self.codesigningCerts = self.allCodesigningCerts.map { $0.name }
        
        setStatus("Found \(self.allCodesigningCerts.count) Codesigning Certificate\(self.allCodesigningCerts.count>1 || self.allCodesigningCerts.count<1 ? "s":"")")
        if self.allCodesigningCerts.count > 0 {
            for cert in self.allCodesigningCerts {
                setStatus("Added signing certificate \"\(cert.name)\"")
            }
            updateCodesigningCerts(for: self.selectedProfile)
        } else {
            CodesigningCertsPopup.removeAllItems()
            self.displayedCodesigningCerts = []
            showCodesignCertsErrorAlert()
        }
    }

    func selectedSigningCertificate() -> SigningCertificate? {
        let index = CodesigningCertsPopup.indexOfSelectedItem
        guard index >= 0 && index < displayedCodesigningCerts.count else {
            return nil
        }
        return displayedCodesigningCerts[index]
    }

    func updateCodesigningCerts(for profile: ProvisioningProfile?) {
        guard allCodesigningCerts.count > 0 else {
            CodesigningCertsPopup.removeAllItems()
            displayedCodesigningCerts = []
            return
        }

        let previousSelectedCert = selectedSigningCertificate()
        let savedDefaultCert = defaults.string(forKey: "signingCertificate")

        CodesigningCertsPopup.removeAllItems()
        displayedCodesigningCerts = []

        guard let profile = profile else {
            displayedCodesigningCerts = allCodesigningCerts
            for cert in displayedCodesigningCerts {
                let item = NSMenuItem(title: cert.name, action: nil, keyEquivalent: "")
                item.toolTip = "SHA-1: \(cert.sha1)"
                CodesigningCertsPopup.menu?.addItem(item)
            }
            if let prev = previousSelectedCert,
               let idx = displayedCodesigningCerts.firstIndex(where: { $0.sha1 == prev.sha1 && $0.name == prev.name }) {
                CodesigningCertsPopup.selectItem(at: idx)
            } else if let def = savedDefaultCert,
                      let idx = displayedCodesigningCerts.firstIndex(where: { $0.name == def || $0.sha1 == def }) {
                CodesigningCertsPopup.selectItem(at: idx)
            } else if !displayedCodesigningCerts.isEmpty {
                CodesigningCertsPopup.selectItem(at: 0)
            }
            return
        }

        var matchingCerts: [SigningCertificate] = []
        var mismatchedCerts: [SigningCertificate] = []

        for cert in allCodesigningCerts {
            if profile.matches(certificateSHA1: cert.sha1, certificateName: cert.name) {
                matchingCerts.append(cert)
            } else {
                mismatchedCerts.append(cert)
            }
        }

        displayedCodesigningCerts = matchingCerts + mismatchedCerts

        for cert in matchingCerts {
            let item = NSMenuItem(title: cert.name, action: nil, keyEquivalent: "")
            item.toolTip = "Matches selected Provisioning Profile\nSHA-1: \(cert.sha1)"
            CodesigningCertsPopup.menu?.addItem(item)
        }

        let menuFont = NSFont.menuFont(ofSize: 0)
        for cert in mismatchedCerts {
            let plainTitle = "[Mismatch] \(cert.name)"
            let item = NSMenuItem(title: plainTitle, action: nil, keyEquivalent: "")
            let attributed = NSMutableAttributedString(
                string: "[Mismatch] ",
                attributes: [
                    .foregroundColor: NSColor.systemRed,
                    .font: menuFont
                ]
            )
            attributed.append(NSAttributedString(
                string: cert.name,
                attributes: [
                    .foregroundColor: NSColor.secondaryLabelColor,
                    .font: menuFont
                ]
            ))
            item.attributedTitle = attributed
            item.toolTip = "Does not match selected Provisioning Profile\nSHA-1: \(cert.sha1)"
            CodesigningCertsPopup.menu?.addItem(item)
        }

        if !matchingCerts.isEmpty {
            let targetIndex: Int
            if let prev = previousSelectedCert,
               let idx = matchingCerts.firstIndex(where: { $0.sha1 == prev.sha1 && $0.name == prev.name }) {
                targetIndex = idx
            } else if let def = savedDefaultCert,
                      let idx = matchingCerts.firstIndex(where: { $0.name == def || $0.sha1 == def }) {
                targetIndex = idx
            } else {
                targetIndex = 0
            }
            CodesigningCertsPopup.selectItem(at: targetIndex)
            let matched = matchingCerts[targetIndex]
            setStatus("Selected provisioning profile \(profile.appID) (matched certificate: \(matched.name))")
        } else {
            if !displayedCodesigningCerts.isEmpty {
                CodesigningCertsPopup.selectItem(at: 0)
            }
            setStatus("Selected provisioning profile \(profile.appID) (no matching signing certificate found)")
        }
    }
    
    func checkProfileID(_ profile: ProvisioningProfile?){
        if let profile = profile {
            if profile.expires.timeIntervalSince1970 < Date().timeIntervalSince1970 {
                self.selectedProfile = nil
                ProvisioningProfilesPopup.selectItem(at: 0)
                setStatus("Provisioning profile expired")
                chooseProvisioningProfile(ProvisioningProfilesPopup)
                return
            }
            self.selectedProfile = profile
            self.profileFilename = profile.filename
            setStatus("Selected provisioning profile \(profile.appID)")
            if profile.appID.firstIndex(of: "*") == nil {
                // Not a wildcard profile
                NewApplicationIDTextField.stringValue = profile.appID
                NewApplicationIDTextField.isEnabled = false
            } else {
                // Wildcard profile
                if NewApplicationIDTextField.isEnabled == false {
                    NewApplicationIDTextField.stringValue = ""
                    NewApplicationIDTextField.isEnabled = true
                }
            }
            updateCodesigningCerts(for: profile)
        } else {
            self.selectedProfile = nil
            ProvisioningProfilesPopup.selectItem(at: 0)
            setStatus("Invalid provisioning profile")
            chooseProvisioningProfile(ProvisioningProfilesPopup)
        }
    }
    
    @objc func controlsEnabled(_ enabled: Bool){
        
        if (!Thread.isMainThread){
            DispatchQueue.main.sync{
                controlsEnabled(enabled)
            }
        }
        else{
            isControlsEnabled = enabled
            if(enabled){
                InputFileText?.isEnabled = true
                BrowseButton?.isEnabled = true
                ProvisioningProfilesPopup?.isEnabled = true
                RefreshProfilesButton?.isEnabled = true
                AutoFetchProfileButton?.isEnabled = true
                CodesigningCertsPopup?.isEnabled = true
                InstallDevicePopup?.isEnabled = true
                RefreshDevicesButton?.isEnabled = true
                NewApplicationIDTextField?.isEnabled = ReEnableNewApplicationID
                NewApplicationIDTextField?.stringValue = PreviousNewApplicationID
                StartButton?.isEnabled = true
                appDisplayName?.isEnabled = true
                appShortVersion?.isEnabled = true
                appVersion?.isEnabled = true
                NewEntitlementsTextField?.isEnabled = true
                browseEntitlementsButton?.isEnabled = true
                ignorePluginsCheckbox?.isEnabled = true
                noGetTaskAllowCheckbox?.isEnabled = true
                autoInstallCheckbox?.isEnabled = true
                libraryTableView?.isEnabled = true
                librarySearchField?.isEnabled = true
                libraryFilterControl?.isEnabled = true
                detailRevealButton?.isEnabled = true
                detailRefreshButton?.isEnabled = true
                detailRemoveButton?.isEnabled = true
                updateInstallButtonState()
            } else {
                // Backup previous values
                PreviousNewApplicationID = NewApplicationIDTextField?.stringValue ?? ""
                ReEnableNewApplicationID = NewApplicationIDTextField?.isEnabled ?? true
                
                InputFileText?.isEnabled = false
                BrowseButton?.isEnabled = false
                ProvisioningProfilesPopup?.isEnabled = false
                RefreshProfilesButton?.isEnabled = false
                AutoFetchProfileButton?.isEnabled = false
                CodesigningCertsPopup?.isEnabled = false
                InstallDevicePopup?.isEnabled = false
                RefreshDevicesButton?.isEnabled = false
                InstallButton?.isEnabled = false
                NewApplicationIDTextField?.isEnabled = false
                StartButton?.isEnabled = false
                appDisplayName?.isEnabled = false
                appShortVersion?.isEnabled = false
                appVersion?.isEnabled = false
                NewEntitlementsTextField?.isEnabled = false
                browseEntitlementsButton?.isEnabled = false
                ignorePluginsCheckbox?.isEnabled = false
                noGetTaskAllowCheckbox?.isEnabled = false
                autoInstallCheckbox?.isEnabled = false
                libraryTableView?.isEnabled = false
                librarySearchField?.isEnabled = false
                libraryFilterControl?.isEnabled = false
                detailRevealButton?.isEnabled = false
                detailRefreshButton?.isEnabled = false
                detailRemoveButton?.isEnabled = false
            }
        }
    }
    
    @objc func recursiveDirectorySearch(_ path: String, extensions: [String], found: ((_ file: String) -> Void)){
        
        if let files = try? fileManager.contentsOfDirectory(atPath: path) {
            for file in files {
                let currentFile = path.stringByAppendingPathComponent(file)
                let attrs = try? fileManager.attributesOfItem(atPath: currentFile)
                let isSymlink = (attrs?[.type] as? FileAttributeType) == .typeSymbolicLink
                if isSymlink {
                    continue
                }

                var isDirectory: ObjCBool = false
                guard fileManager.fileExists(atPath: currentFile, isDirectory: &isDirectory) else {
                    continue
                }
                if isDirectory.boolValue {
                    recursiveDirectorySearch(currentFile, extensions: extensions, found: found)
                }
                if extensions.contains(file.pathExtension.lowercased()) {
                    if file.pathExtension != "" || file == "IpaSecurityRestriction" {
                        found(currentFile)
                    } else {
                        //NSLog("couldnt find: %@", file)
                    }
                } else if isDirectory.boolValue == false && checkMachOFile(currentFile) {
                    found(currentFile)
                }
                
            }
        }
    }

    func allowRecursiveSearchAt(_ path: String) -> Bool {
        return shouldCheckPlugins || path.lastPathComponent != "PlugIns"
    }
    
    /// check if Mach-O file
    @objc func checkMachOFile(_ path: String) -> Bool {
        if let file = FileHandle(forReadingAtPath: path) {
            let data = file.readData(ofLength: 4)
            file.closeFile()
            var machOFile = data.elementsEqual([0xCE, 0xFA, 0xED, 0xFE]) || data.elementsEqual([0xCF, 0xFA, 0xED, 0xFE]) || data.elementsEqual([0xCA, 0xFE, 0xBA, 0xBE])
            
            if machOFile == false && signableExtensions.contains(path.lastPathComponent.pathExtension.lowercased()) {
                Log.write("Detected binary by extension: \(path)")
                machOFile = true
            }
            return machOFile
        }
        return false
    }
    
    func unzip(_ inputFile: String, outputPath: String)->AppSignerTaskOutput {
        return Process().execute(unzipPath, workingDirectory: nil, arguments: ["-q",inputFile,"-d",outputPath])
    }
    func zip(_ inputPath: String, outputFile: String)->AppSignerTaskOutput {
        return Process().execute(zipPath, workingDirectory: inputPath, arguments: ["-qry", outputFile, "."])
    }
    
    @objc func cleanup(_ tempFolder: String){
        do {
            Log.write("Deleting: \(tempFolder)")
            try fileManager.removeItem(atPath: tempFolder)
        } catch let error as NSError {
            setStatus("Unable to delete temp folder")
            Log.write(error.localizedDescription)
        }
        controlsEnabled(true)
    }
    @objc func bytesToSmallestSi(_ size: Double) -> String {
        let prefixes = ["","K","M","G","T","P","E","Z","Y"]
        for i in 1...6 {
            let nextUnit = pow(1024.00, Double(i+1))
            let unitMax = pow(1024.00, Double(i))
            if size < nextUnit {
                return "\(round((size / unitMax)*100)/100)\(prefixes[i])B"
            }
            
        }
        return "\(size)B"
    }
    @objc func getPlistKey(_ plist: String, keyName: String)->String? {
        let dictionary = NSDictionary(contentsOfFile: plist);
        return dictionary?[keyName] as? String
    }
    
    func setPlistKey(_ plist: String, keyName: String, value: String)->AppSignerTaskOutput {
        return Process().execute(defaultsPath, workingDirectory: nil, arguments: ["write", plist, keyName, value])
    }
    
    //MARK: NSURL Delegate
    @objc var downloading = false
    @objc var downloadError: NSError?
    @objc var downloadPath: String!
    
    func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask, didFinishDownloadingTo location: URL) {
        downloadError = downloadTask.error as NSError?
        if downloadError == nil {
            do {
                try fileManager.moveItem(at: location, to: URL(fileURLWithPath: downloadPath))
            } catch let error as NSError {
                setStatus("Unable to move downloaded file")
                Log.write(error.localizedDescription)
            }
        }
        downloading = false
        downloadProgress.doubleValue = 0.0
        downloadProgress.stopAnimation(nil)
        DispatchQueue.main.async {
            self.downloadProgress.isHidden = true
        }
    }
    
    func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask, didWriteData bytesWritten: Int64, totalBytesWritten: Int64, totalBytesExpectedToWrite: Int64) {
        
        //StatusLabel.stringValue = "Downloading file: \(bytesToSmallestSi(Double(totalBytesWritten))) / \(bytesToSmallestSi(Double(totalBytesExpectedToWrite)))"
        let percentDownloaded = (Double(totalBytesWritten) / Double(totalBytesExpectedToWrite)) * 100
        downloadProgress.doubleValue = percentDownloaded
    }
    
    //MARK: Codesigning
    @discardableResult
    func codeSign(_ file: String, certificate: String, entitlements: String?,before:((_ file: String, _ certificate: String, _ entitlements: String?)->Void)?, after: ((_ file: String, _ certificate: String, _ entitlements: String?, _ codesignTask: AppSignerTaskOutput)->Void)?)->AppSignerTaskOutput{

        var needEntitlements: Bool = false
        let filePath: String
        switch file.pathExtension.lowercased() {
        case "framework":
            // Sign the framework bundle itself when Info.plist is present so CodeResources and CFBundleExecutable are handled properly.
            let infoPlist = file.stringByAppendingPathComponent("Info.plist")
            if fileManager.fileExists(atPath: infoPlist) {
                filePath = file
            } else {
                let fileName = file.lastPathComponent.stringByDeletingPathExtension
                let binaryPath = file.stringByAppendingPathComponent(fileName)
                filePath = fileManager.fileExists(atPath: binaryPath) ? binaryPath : file
            }
        case "app", "appex":
            filePath = file

            if let entitlementsPath = entitlements, fileManager.fileExists(atPath: entitlementsPath) {
                needEntitlements = true
            }
        default:
            filePath = file
        }

        if let beforeFunc = before {
            beforeFunc(file, certificate, entitlements)
        }

        var arguments = ["-f", "-s", certificate, "--generate-entitlement-der"]
        if needEntitlements {
            arguments += ["--entitlements", entitlements!]
        }
        arguments.append(filePath)

        var codesignTask = Process().execute(codesignPath, workingDirectory: nil, arguments: arguments)
        if codesignTask.status != 0 && codesignTask.output.contains("internal error in Code Signing subsystem") {
            let executableToRepair = resolveExecutablePath(for: filePath)
            if repairLinkeditCodeSignatureIfNeeded(at: executableToRepair) {
                Log.write("Repaired __LINKEDIT/LC_CODE_SIGNATURE alignment for \(executableToRepair), retrying codesign")
                codesignTask = Process().execute(codesignPath, workingDirectory: nil, arguments: arguments)
            }
        }
        if codesignTask.status != 0 {
            Log.write("Error codesign: \(codesignTask.output)")
            
            if (codesignTask.output.contains("ambiguous")) {
                let alert = NSAlert()
                alert.messageText = "Codesign failed due to ambiguous certificates"
                alert.informativeText = "\(codesignTask.output)\nOpen Keychain Access and remove the duplicate certificates."
                alert.alertStyle = .warning
                alert.addButton(withTitle: "OK")
                alert.runModal()
            }
        }
        
        if let afterFunc = after {
            afterFunc(file, certificate, entitlements, codesignTask)
        }
        return codesignTask
    }

    private func resolveExecutablePath(for path: String) -> String {
        var isDir: ObjCBool = false
        guard fileManager.fileExists(atPath: path, isDirectory: &isDir), isDir.boolValue else {
            return path
        }
        let infoPlist = path.stringByAppendingPathComponent("Info.plist")
        if let execName = getPlistKey(infoPlist, keyName: "CFBundleExecutable"), !execName.isEmpty {
            let candidate = path.stringByAppendingPathComponent(execName)
            if fileManager.fileExists(atPath: candidate) {
                return candidate
            }
        }
        let fallbackName = path.lastPathComponent.stringByDeletingPathExtension
        let fallbackPath = path.stringByAppendingPathComponent(fallbackName)
        return fileManager.fileExists(atPath: fallbackPath) ? fallbackPath : path
    }

    /// Fixes Mach-O binaries (e.g. tweaked by TrollFools/ldid) where trailing bytes after LC_CODE_SIGNATURE
    /// cause codesign_allocate to fail with "link edit information does not fill the __LINKEDIT segment".
    private func repairLinkeditCodeSignatureIfNeeded(at binaryPath: String) -> Bool {
        guard var data = try? Data(contentsOf: URL(fileURLWithPath: binaryPath)), data.count >= 32 else {
            return false
        }

        func readUInt32LE(_ offset: Int) -> UInt32 {
            data.subdata(in: offset..<(offset + 4)).withUnsafeBytes { $0.load(as: UInt32.self).littleEndian }
        }
        func readUInt32BE(_ offset: Int) -> UInt32 {
            data.subdata(in: offset..<(offset + 4)).withUnsafeBytes { $0.load(as: UInt32.self).bigEndian }
        }
        func readUInt64LE(_ offset: Int) -> UInt64 {
            data.subdata(in: offset..<(offset + 8)).withUnsafeBytes { $0.load(as: UInt64.self).littleEndian }
        }
        func writeUInt32LE(_ value: UInt32, at offset: Int) {
            var le = value.littleEndian
            withUnsafeBytes(of: &le) { bytes in
                data.replaceSubrange(offset..<(offset + 4), with: bytes)
            }
        }

        func repairSlice(offset sliceOffset: Int, size sliceSize: Int) -> Bool {
            guard sliceOffset + 32 <= data.count, sliceOffset + sliceSize <= data.count else { return false }
            let magic = readUInt32LE(sliceOffset)
            guard magic == 0xfeedfacf else { return false } // MH_MAGIC_64

            let ncmds = Int(readUInt32LE(sliceOffset + 16))
            var cmdOffset = sliceOffset + 32
            var linkeditFileoff: UInt64 = 0
            var linkeditFilesize: UInt64 = 0
            var hasLinkedit = false
            var csCmdOffset: Int?
            var csDataoff: UInt32 = 0
            var csDatasize: UInt32 = 0

            for _ in 0..<ncmds {
                guard cmdOffset + 8 <= sliceOffset + sliceSize else { break }
                let cmd = readUInt32LE(cmdOffset)
                let cmdsize = Int(readUInt32LE(cmdOffset + 4))
                guard cmdsize >= 8, cmdOffset + cmdsize <= sliceOffset + sliceSize else { break }

                if cmd == 0x19 && cmdsize >= 56 { // LC_SEGMENT_64
                    let segData = data.subdata(in: (cmdOffset + 8)..<(cmdOffset + 24))
                    let segName = String(bytes: segData.prefix(while: { $0 != 0 }), encoding: .utf8)
                    if segName == "__LINKEDIT" {
                        linkeditFileoff = readUInt64LE(cmdOffset + 40)
                        linkeditFilesize = readUInt64LE(cmdOffset + 48)
                        hasLinkedit = true
                    }
                } else if cmd == 0x1d && cmdsize >= 16 { // LC_CODE_SIGNATURE
                    csCmdOffset = cmdOffset
                    csDataoff = readUInt32LE(cmdOffset + 8)
                    csDatasize = readUInt32LE(cmdOffset + 12)
                }
                cmdOffset += cmdsize
            }

            guard hasLinkedit, let sigOffset = csCmdOffset else { return false }
            let linkeditEnd = linkeditFileoff &+ linkeditFilesize
            let csEnd = UInt64(csDataoff) &+ UInt64(csDatasize)
            guard UInt64(csDataoff) >= linkeditFileoff,
                  csEnd < linkeditEnd,
                  linkeditEnd <= UInt64(sliceSize),
                  linkeditEnd - UInt64(csDataoff) <= UInt64(UInt32.max) else {
                return false
            }

            let newDatasize = UInt32(linkeditEnd - UInt64(csDataoff))
            writeUInt32LE(newDatasize, at: sigOffset + 12)
            return true
        }

        var modified = false
        let topMagicBE = readUInt32BE(0)
        if topMagicBE == 0xcafebabe { // FAT_MAGIC
            let nfatArch = Int(readUInt32BE(4))
            for i in 0..<nfatArch {
                let archOffset = 8 + i * 20
                guard archOffset + 20 <= data.count else { break }
                let sliceOffset = Int(readUInt32BE(archOffset + 8))
                let sliceSize = Int(readUInt32BE(archOffset + 12))
                if repairSlice(offset: sliceOffset, size: sliceSize) {
                    modified = true
                }
            }
        } else {
            modified = repairSlice(offset: 0, size: data.count)
        }

        if modified {
            do {
                try data.write(to: URL(fileURLWithPath: binaryPath), options: .atomic)
                return true
            } catch {
                Log.write("Failed to write repaired Mach-O \(binaryPath): \(error.localizedDescription)")
                return false
            }
        }
        return false
    }
    func testSigning(_ certificate: String, tempFolder: String )->Bool? {
        let codesignTempFile = tempFolder.stringByAppendingPathComponent("test-sign")
        
        // Copy our binary to the temp folder to use for testing.
        let path = ProcessInfo.processInfo.arguments[0]
        if (try? fileManager.copyItem(atPath: path, toPath: codesignTempFile)) != nil {
            codeSign(codesignTempFile, certificate: certificate, entitlements: nil, before: nil, after: nil)
            
            let verificationTask = Process().execute(codesignPath, workingDirectory: nil, arguments: ["-v",codesignTempFile])
            try? fileManager.removeItem(atPath: codesignTempFile)
            if verificationTask.status == 0 {
                Log.write("Error testing codesign: \(verificationTask.output)")
                return true
            } else {
                return false
            }
        } else {
            setStatus("Error testing codesign")
        }
        return nil
    }
    
    @objc func startSigning() {
        let inputFile = InputFileText.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        if (inputFile.count < 4) {
            return
        }
        
        if inputFile.pathExtension.lowercased() == "appex" {
            outputFile = inputFile
        } else {
            //MARK: Save signed IPA directly in the same folder as the input file
            let isHTTP = inputFile.lowercased().hasPrefix("http://") || inputFile.lowercased().hasPrefix("https://")
            let outputDir: String
            if isHTTP {
                outputDir = fileManager.urls(for: .downloadsDirectory, in: .userDomainMask).first?.path
                    ?? NSHomeDirectory().stringByAppendingPathComponent("Downloads")
            } else {
                outputDir = inputFile.stringByDeletingLastPathComponent
            }

            let rawBaseName = inputFile.lastPathComponent.stringByDeletingPathExtension
            let cleanBaseName = rawBaseName.replacingOccurrences(
                of: "(-signed(-\\d{8})?)+$",
                with: "",
                options: .regularExpression
            )
            let baseName = cleanBaseName.isEmpty ? rawBaseName : cleanBaseName

            let expirationDate: Date? = {
                if let cert = selectedSigningCertificate(),
                   let certExpiry = XcodeProvisioningFetcher.extractExpirationDate(forCertificateSHA1: cert.sha1) {
                    return certExpiry
                }
                return selectedProfile?.expires
            }()

            let outputFilename: String
            if let expiry = expirationDate {
                let formatter = DateFormatter()
                formatter.dateFormat = "yyyyMMdd"
                outputFilename = "\(baseName)-signed-\(formatter.string(from: expiry)).ipa"
            } else {
                outputFilename = "\(baseName)-signed.ipa"
            }
            outputFile = outputDir.stringByAppendingPathComponent(outputFilename)
        }
        if outputFile != nil {
            controlsEnabled(false)
            Thread.detachNewThreadSelector(#selector(self.signingThread), toTarget: self, with: nil)
        }
    }
    
    @objc func signingThread(){
        
        
        //MARK: Set up variables
        var warnings = 0
        var inputFile : String = ""
        var signingCertificate : String?
        var newApplicationID : String = ""
        var newDisplayName : String = ""
        var newShortVersion : String = ""
        var newVersion : String = ""

        DispatchQueue.main.sync {
            downloadProgress.isHidden = true
            inputFile = self.InputFileText.stringValue
            signingCertificate = self.selectedSigningCertificate()?.codesignIdentity
            newApplicationID = self.NewApplicationIDTextField.stringValue.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines)
            newDisplayName = self.appDisplayName.stringValue.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines)
            newShortVersion = self.appShortVersion.stringValue.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines)
            newVersion = self.appVersion.stringValue.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines)
            shouldCheckPlugins = ignorePluginsCheckbox.state == .off
            shouldSkipGetTaskAllow = noGetTaskAllowCheckbox.state == .on
        }

        var provisioningFile = self.profileFilename
        let inputStartsWithHTTP = inputFile.lowercased().substring(to: inputFile.index(inputFile.startIndex, offsetBy: 4)) == "http"
        var eggCount: Int = 0
        var continueSigning: Bool? = nil
        
        //MARK: Sanity checks
        
        // Check signing certificate selection
        if signingCertificate == nil {
            setStatus("No signing certificate selected")
            return
        }
        
        // Check if input file exists
        var inputIsDirectory: ObjCBool = false
        if !inputStartsWithHTTP && !fileManager.fileExists(atPath: inputFile, isDirectory: &inputIsDirectory){
            DispatchQueue.main.async(execute: {
                let alert = NSAlert()
                alert.messageText = "Input file not found"
                alert.addButton(withTitle: "OK")
                alert.informativeText = "The file \(inputFile) could not be found"
                alert.runModal()
                self.controlsEnabled(true)
            })
            return
        }
        
        //MARK: Create working temp folder
        var tempFolder: String! = nil
        if let tmpFolder = makeTempFolder() {
            tempFolder = tmpFolder
        } else {
            setStatus("Error creating temp folder")
            return
        }
        let workingDirectory = tempFolder.stringByAppendingPathComponent("out")
        let eggDirectory = tempFolder.stringByAppendingPathComponent("eggs")
        let payloadDirectory = workingDirectory.stringByAppendingPathComponent("Payload/")
        let entitlementsPlist = tempFolder.stringByAppendingPathComponent("entitlements.plist")
        
        Log.write("Temp folder: \(tempFolder)")
        Log.write("Working directory: \(workingDirectory)")
        Log.write("Payload directory: \(payloadDirectory)")
        
        //MARK: Codesign Test
        
        DispatchQueue.main.async(execute: {
            if let codesignResult = self.testSigning(signingCertificate!, tempFolder: tempFolder) {
                if codesignResult == false {
                    let alert = NSAlert()
                    alert.messageText = "Codesigning error"
                    alert.addButton(withTitle: "Yes")
                    alert.addButton(withTitle: "No")
                    alert.informativeText = "You appear to have a error with your codesigning certificate, do you want me to try and fix the problem?"
                    let response = alert.runModal()
                    if response == NSApplication.ModalResponse.alertFirstButtonReturn {
                        iASShared.fixSigning(tempFolder)
                        if self.testSigning(signingCertificate!, tempFolder: tempFolder) == false {
                            let errorAlert = NSAlert()
                            errorAlert.messageText = "Unable to Fix"
                            errorAlert.addButton(withTitle: "OK")
                            errorAlert.informativeText = "I was unable to automatically resolve your codesigning issue ☹\n\nIf you have previously trusted your certificate using Keychain, please set the Trust setting back to the system default."
                            errorAlert.runModal()
                            continueSigning = false
                            return
                        }
                    } else {
                        continueSigning = false
                        return
                    }
                }
            }
            continueSigning = true
        })
        
        
        while true {
            if continueSigning != nil {
                if continueSigning! == false {
                    continueSigning = nil
                    cleanup(tempFolder); return
                }
                break
            }
            usleep(100)
        }
        
        //MARK: Create Egg Temp Directory
        do {
            try fileManager.createDirectory(atPath: eggDirectory, withIntermediateDirectories: true, attributes: nil)
        } catch let error as NSError {
            setStatus("Error creating egg temp directory")
            Log.write(error.localizedDescription)
            cleanup(tempFolder); return
        }
        
        //MARK: Download file
        downloading = false
        downloadError = nil
        downloadPath = tempFolder.stringByAppendingPathComponent("download.\(inputFile.pathExtension)")
        
        if inputStartsWithHTTP {
            let defaultConfigObject = URLSessionConfiguration.default
            let defaultSession = Foundation.URLSession(configuration: defaultConfigObject, delegate: self, delegateQueue: OperationQueue.main)
            if let url = URL(string: inputFile) {
                downloading = true
                
                let downloadTask = defaultSession.downloadTask(with: url)
                setStatus("Downloading file")
                DispatchQueue.main.async {
                    self.downloadProgress.isHidden = false
                }
                downloadProgress.startAnimation(nil)
                downloadTask.resume()
                defaultSession.finishTasksAndInvalidate()
            }
            
            while downloading {
                usleep(100000)
            }
            if downloadError != nil {
                setStatus("Error downloading file, \(downloadError!.localizedDescription.lowercased())")
                cleanup(tempFolder); return
            } else {
                inputFile = downloadPath
            }
        }
        
        //MARK: Process input file
        switch(inputFile.pathExtension.lowercased()){
        case "deb":
            //MARK: --Unpack deb
            let debPath = tempFolder.stringByAppendingPathComponent("deb")
            do {
                
                try fileManager.createDirectory(atPath: debPath, withIntermediateDirectories: true, attributes: nil)
                try fileManager.createDirectory(atPath: workingDirectory, withIntermediateDirectories: true, attributes: nil)
                setStatus("Extracting deb file")
                let debTask = Process().execute(arPath, workingDirectory: debPath, arguments: ["-x", inputFile])
                Log.write(debTask.output)
                if debTask.status != 0 {
                    setStatus("Error processing deb file")
                    cleanup(tempFolder); return
                }
                
                var tarUnpacked = false
                for tarFormat in ["tar","tar.gz","tar.bz2","tar.lzma","tar.xz"]{
                    let dataPath = debPath.stringByAppendingPathComponent("data.\(tarFormat)")
                    if fileManager.fileExists(atPath: dataPath){
                        
                        setStatus("Unpacking data.\(tarFormat)")
                        let tarTask = Process().execute(tarPath, workingDirectory: debPath, arguments: ["-xf",dataPath])
                        Log.write(tarTask.output)
                        if tarTask.status == 0 {
                            tarUnpacked = true
                        }
                        break
                    }
                }
                if !tarUnpacked {
                    setStatus("Error unpacking data.tar")
                    cleanup(tempFolder); return
                }
              
              var sourcePath = debPath.stringByAppendingPathComponent("Applications")
              if fileManager.fileExists(atPath: debPath.stringByAppendingPathComponent("var/mobile/Applications")){
                  sourcePath = debPath.stringByAppendingPathComponent("var/mobile/Applications")
              }
              
              try fileManager.moveItem(atPath: sourcePath, toPath: payloadDirectory)
                
            } catch {
                setStatus("Error processing deb file")
                cleanup(tempFolder); return
            }
            
        case "ipa":
            //MARK: --Unzip ipa
            do {
                try fileManager.createDirectory(atPath: workingDirectory, withIntermediateDirectories: true, attributes: nil)
                setStatus("Extracting ipa file")
                
                let unzipTask = self.unzip(inputFile, outputPath: workingDirectory)
                if unzipTask.status != 0 {
                    setStatus("Error extracting ipa file")
                    cleanup(tempFolder); return
                }
            } catch {
                setStatus("Error extracting ipa file")
                cleanup(tempFolder); return
            }
            
        case "app", "appex":
            //MARK: --Copy app bundle
            if !inputIsDirectory.boolValue {
                setStatus("Unsupported input file")
                cleanup(tempFolder); return
            }
            do {
                try fileManager.createDirectory(atPath: payloadDirectory, withIntermediateDirectories: true, attributes: nil)
                setStatus("Copying app to payload directory")
                try fileManager.copyItem(atPath: inputFile, toPath: payloadDirectory.stringByAppendingPathComponent(inputFile.lastPathComponent))
            } catch {
                setStatus("Error copying app to payload directory")
                cleanup(tempFolder); return
            }
            
        case "xcarchive":
            //MARK: --Copy app bundle from xcarchive
            if !inputIsDirectory.boolValue {
                setStatus("Unsupported input file")
                cleanup(tempFolder); return
            }
            do {
                try fileManager.createDirectory(atPath: workingDirectory, withIntermediateDirectories: true, attributes: nil)
                setStatus("Copying app to payload directory")
                try fileManager.copyItem(atPath: inputFile.stringByAppendingPathComponent("Products/Applications/"), toPath: payloadDirectory)
            } catch {
                setStatus("Error copying app to payload directory")
                cleanup(tempFolder); return
            }
            
        default:
            setStatus("Unsupported input file")
            cleanup(tempFolder); return
        }
        
        if !fileManager.fileExists(atPath: payloadDirectory){
            setStatus("Payload directory doesn't exist")
            cleanup(tempFolder); return
        }
        
        // Loop through app bundles in payload directory
        do {
            let files = try fileManager.contentsOfDirectory(atPath: payloadDirectory)
            var isDirectory: ObjCBool = true
            
            for file in files {
                
                fileManager.fileExists(atPath: payloadDirectory.stringByAppendingPathComponent(file), isDirectory: &isDirectory)
                if !isDirectory.boolValue { continue }
                
                //MARK: Bundle variables setup
                let appBundlePath = payloadDirectory.stringByAppendingPathComponent(file)
                let appBundleInfoPlist = appBundlePath.stringByAppendingPathComponent("Info.plist")
                let appBundleProvisioningFilePath = appBundlePath.stringByAppendingPathComponent("embedded.mobileprovision")
                let useAppBundleProfile = (provisioningFile == nil && fileManager.fileExists(atPath: appBundleProvisioningFilePath))
                
                //MARK: Delete CFBundleResourceSpecification from Info.plist
                Log.write(Process().execute(defaultsPath, workingDirectory: nil, arguments: ["delete",appBundleInfoPlist,"CFBundleResourceSpecification"]).output)
                
                //MARK: Copy Provisioning Profile
                if provisioningFile != nil {
                    if fileManager.fileExists(atPath: appBundleProvisioningFilePath) {
                        setStatus("Deleting embedded.mobileprovision")
                        do {
                            try fileManager.removeItem(atPath: appBundleProvisioningFilePath)
                        } catch let error as NSError {
                            setStatus("Error deleting embedded.mobileprovision")
                            Log.write(error.localizedDescription)
                            cleanup(tempFolder); return
                        }
                    }
                    setStatus("Copying provisioning profile to app bundle")
                    do {
                        try fileManager.copyItem(atPath: provisioningFile!, toPath: appBundleProvisioningFilePath)
                    } catch let error as NSError {
                        setStatus("Error copying provisioning profile")
                        Log.write(error.localizedDescription)
                        cleanup(tempFolder); return
                    }
                }
                
                let bundleID = getPlistKey(appBundleInfoPlist, keyName: "CFBundleIdentifier")
                
                //MARK: Generate entitlements.plist
                if provisioningFile != nil || useAppBundleProfile {
                    setStatus("Parsing entitlements")
                    
                    if var profile = ProvisioningProfile(filename: useAppBundleProfile ? appBundleProvisioningFilePath : provisioningFile!){
                        if shouldSkipGetTaskAllow {
                            profile.removeGetTaskAllow()
                        }

                        let hasNewAppID = !newApplicationID.isEmpty
                        if let wildcardIndex = profile.appID.firstIndex(of: "*") {
                            let allowedPrefix = profile.appID.prefix(upTo: wildcardIndex)
                            if hasNewAppID, newApplicationID.starts(with: allowedPrefix) {
                                profile.update(trueAppID: newApplicationID)
                            } else if let existingBundleID = bundleID {
                                profile.update(trueAppID: existingBundleID)
                            }
                        } else if hasNewAppID, newApplicationID != profile.appID {
                            setStatus("Unable to change App ID to \(newApplicationID), provisioning profile won't allow it")
                            cleanup(tempFolder)
                            return
                        }

                        if let entitlements = profile.getEntitlementsPlist() {
                            Log.write("–––––––––––––––––––––––\n\(entitlements)")
                            Log.write("–––––––––––––––––––––––")
                            do {
                                try entitlements.write(toFile: entitlementsPlist, atomically: false, encoding: .utf8)
                                setStatus("Saved entitlements to \(entitlementsPlist)")
                            } catch let error as NSError {
                                setStatus("Error writing entitlements.plist, \(error.localizedDescription)")
                            }
                        } else {
                            setStatus("Unable to read entitlements from provisioning profile")
                            warnings += 1
                        }
                    } else {
                        setStatus("Unable to parse provisioning profile, it may be corrupt")
                        warnings += 1
                    }
                    
                }
                
                //MARK: Make sure that the executable is well... executable.
                if let bundleExecutable = getPlistKey(appBundleInfoPlist, keyName: "CFBundleExecutable"){
                    _ = Process().execute(chmodPath, workingDirectory: nil, arguments: ["755", appBundlePath.stringByAppendingPathComponent(bundleExecutable)])
                }
                
                //MARK: Change Application ID
                if newApplicationID != "" {
                    
                    if let oldAppID = bundleID {
                        func changeAppexID(_ appexFile: String){
                            guard allowRecursiveSearchAt(appexFile.stringByDeletingLastPathComponent) else {
                                return
                            }

                            let appexPlist = appexFile.stringByAppendingPathComponent("Info.plist")
                            if let appexBundleID = getPlistKey(appexPlist, keyName: "CFBundleIdentifier"){
                                let newAppexID = "\(newApplicationID)\(appexBundleID.substring(from: oldAppID.endIndex))"
                                setStatus("Changing \(appexFile) id to \(newAppexID)")
                                _ = setPlistKey(appexPlist, keyName: "CFBundleIdentifier", value: newAppexID)
                            }
                            if Process().execute(defaultsPath, workingDirectory: nil, arguments: ["read", appexPlist,"WKCompanionAppBundleIdentifier"]).status == 0 {
                                _ = setPlistKey(appexPlist, keyName: "WKCompanionAppBundleIdentifier", value: newApplicationID)
                            }
                            // 修复微信改bundleid后安装失败问题
                            let pluginInfoPlist = NSMutableDictionary(contentsOfFile: appexPlist)
                            if let dictionaryArray = pluginInfoPlist?["NSExtension"] as? [String:AnyObject],
                                let attributes : NSMutableDictionary = dictionaryArray["NSExtensionAttributes"] as? NSMutableDictionary,
                                let wkAppBundleIdentifier = attributes["WKAppBundleIdentifier"] as? String{
                                let newAppesID = wkAppBundleIdentifier.replacingOccurrences(of:oldAppID, with:newApplicationID);
                                attributes["WKAppBundleIdentifier"] = newAppesID;
                                pluginInfoPlist!.write(toFile: appexPlist, atomically: true);
                            }
                            recursiveDirectorySearch(appexFile, extensions: ["app"], found: changeAppexID)
                        }
                        recursiveDirectorySearch(appBundlePath, extensions: ["appex"], found: changeAppexID)
                    }
                    
                    setStatus("Changing App ID to \(newApplicationID)")
                    let IDChangeTask = setPlistKey(appBundleInfoPlist, keyName: "CFBundleIdentifier", value: newApplicationID)
                    if IDChangeTask.status != 0 {
                        setStatus("Error changing App ID")
                        Log.write(IDChangeTask.output)
                        cleanup(tempFolder); return
                    }
                }
                
                //MARK: Change Display Name
                if newDisplayName != "" {
                    setStatus("Changing Display Name to \(newDisplayName))")
                    let displayNameChangeTask = Process().execute(defaultsPath, workingDirectory: nil, arguments: ["write",appBundleInfoPlist,"CFBundleDisplayName", newDisplayName])
                    if displayNameChangeTask.status != 0 {
                        setStatus("Error changing display name")
                        Log.write(displayNameChangeTask.output)
                        cleanup(tempFolder); return
                    }
                }
                
                //MARK: Change Version
                if newVersion != "" {
                    setStatus("Changing Version to \(newVersion)")
                    let versionChangeTask = Process().execute(defaultsPath, workingDirectory: nil, arguments: ["write",appBundleInfoPlist,"CFBundleVersion", newVersion])
                    if versionChangeTask.status != 0 {
                        setStatus("Error changing version")
                        Log.write(versionChangeTask.output)
                        cleanup(tempFolder); return
                    }
                }
                
                //MARK: Change Short Version
                if newShortVersion != "" {
                    setStatus("Changing Short Version to \(newShortVersion)")
                    let shortVersionChangeTask = Process().execute(defaultsPath, workingDirectory: nil, arguments: ["write",appBundleInfoPlist,"CFBundleShortVersionString", newShortVersion])
                    if shortVersionChangeTask.status != 0 {
                        setStatus("Error changing short version")
                        Log.write(shortVersionChangeTask.output)
                        cleanup(tempFolder); return
                    }
                }
                
                
                func generateFileSignFunc(_ payloadDirectory:String, entitlementsPath: String, signingCertificate: String)->((_ file:String)->Void){
                    
                    
                    let useEntitlements: Bool = ({
                        if !newEntitlementsPath.isEmpty && fileManager.fileExists(atPath: newEntitlementsPath) {
                            return true
                        }
                        if fileManager.fileExists(atPath: entitlementsPath) {
                            return true
                        }
                        return false
                    })()
                    
                    func shortName(_ file: String, payloadDirectory: String)->String{
                        return file.substring(from: payloadDirectory.endIndex)
                    }
                    
                    func beforeFunc(_ file: String, certificate: String, entitlements: String?){
                            setStatus("Codesigning \(shortName(file, payloadDirectory: payloadDirectory))\(useEntitlements ? " with entitlements":"")")
                    }
                    
                    func afterFunc(_ file: String, certificate: String, entitlements: String?, codesignOutput: AppSignerTaskOutput){
                        if codesignOutput.status != 0 {
                            setStatus("Error codesigning \(shortName(file, payloadDirectory: payloadDirectory))")
                            Log.write(codesignOutput.output)
                            warnings += 1
                        }
                    }
                    
                    func output(_ file:String){
                        let finalEntitlementsPath = !newEntitlementsPath.isEmpty ? newEntitlementsPath : entitlementsPath
                        codeSign(file, certificate: signingCertificate, entitlements: finalEntitlementsPath, before: beforeFunc, after: afterFunc)
                    }
                    return output
                }
                
                //MARK: Codesigning - Eggs
                let eggSigningFunction = generateFileSignFunc(eggDirectory, entitlementsPath: entitlementsPlist, signingCertificate: signingCertificate!)
                func signEgg(_ eggFile: String){
                    eggCount += 1
                    
                    let currentEggPath = eggDirectory.stringByAppendingPathComponent("egg\(eggCount)")
                    let shortName = eggFile.substring(from: payloadDirectory.endIndex)
                    setStatus("Extracting \(shortName)")
                    if self.unzip(eggFile, outputPath: currentEggPath).status != 0 {
                        Log.write("Error extracting \(shortName)")
                        return
                    }
                    recursiveDirectorySearch(currentEggPath, extensions: ["egg"], found: signEgg)
                    recursiveDirectorySearch(currentEggPath, extensions: signableExtensions, found: eggSigningFunction)
                    setStatus("Compressing \(shortName)")
                    _ = self.zip(currentEggPath, outputFile: eggFile)                    
                }
                
                recursiveDirectorySearch(appBundlePath, extensions: ["egg"], found: signEgg)
                
                //MARK: Strip extended attributes (quarantine, Finder info, resource forks) before signing
                _ = Process().execute("/usr/bin/xattr", workingDirectory: nil, arguments: ["-cr", appBundlePath])

                //MARK: Codesigning - App
                let signingFunction = generateFileSignFunc(payloadDirectory, entitlementsPath: entitlementsPlist, signingCertificate: signingCertificate!)
                
                recursiveDirectorySearch(appBundlePath, extensions: signableExtensions, found: signingFunction)
                signingFunction(appBundlePath)
                
                //MARK: Codesigning - Verification
                let verificationTask = Process().execute(codesignPath, workingDirectory: nil, arguments: ["-v", "--deep", "--strict", appBundlePath])
                if verificationTask.status != 0 {
                    self.setStatus("Error verifying code signature")
                    Log.write(verificationTask.output)
                    DispatchQueue.main.async(execute: {
                        let alert = NSAlert()
                        alert.addButton(withTitle: "OK")
                        alert.messageText = "Error verifying code signature!"
                        alert.informativeText = verificationTask.output
                        alert.alertStyle = .critical
                        alert.runModal()
                    })
                    cleanup(tempFolder); return
                }
            }
        } catch let error as NSError {
            setStatus("Error listing files in payload directory")
            Log.write(error.localizedDescription)
            cleanup(tempFolder); return
        }
        
        //MARK: Packaging
        //Check if output already exists and delete if so
        if fileManager.fileExists(atPath: outputFile!) {
            do {
                try fileManager.removeItem(atPath: outputFile!)
            } catch let error as NSError {
                setStatus("Error deleting output file")
                Log.write(error.localizedDescription)
                cleanup(tempFolder)
                return
            }
        }

        switch outputFile?.pathExtension.lowercased() {
        case "ipa":
            setStatus("Packaging IPA")
            let zipTask = self.zip(workingDirectory, outputFile: outputFile!)
            if zipTask.status != 0 {
                setStatus("Error packaging IPA")
            }
        case "appex":
            do {
                try fileManager.copyItem(atPath: payloadDirectory.stringByAppendingPathComponent(inputFile.lastPathComponent), toPath: outputFile!)
            } catch let error as NSError {
                setStatus("Error copying appex bundle to \(outputFile!)")
                Log.write(error.localizedDescription)
            }
        default:
            break
        }

        //MARK: Add Signed Output to IPA Library & Optional Auto-Install
        var targetInstallDevice: ConnectedIOSDevice? = nil
        var shouldAutoInstall = false
        DispatchQueue.main.sync {
            targetInstallDevice = self.selectedInstallDevice()
            shouldAutoInstall = (self.autoInstallCheckbox?.state == .on)
        }

        if let signedOutput = outputFile, fileManager.fileExists(atPath: signedOutput) {
            let existingID = libraryStore.existingID(forPath: signedOutput)
            let inspectedSignedItem = IPAInspector.inspect(
                path: signedOutput,
                iconCacheDir: libraryStore.iconCacheDirectory,
                existingID: existingID
            )
            DispatchQueue.main.sync {
                if self.libraryFilterIndex == 2 {
                    self.libraryFilterIndex = 0
                    self.libraryFilterControl?.selectedSegment = 0
                }
                let saved = self.libraryStore.upsert(inspectedSignedItem)
                self.reloadLibraryData(selectingID: saved.id)
                if let row = self.filteredLibraryItems.firstIndex(where: { $0.id == saved.id }) {
                    self.libraryTableView?.scrollRowToVisible(row)
                }
            }
        }

        if shouldAutoInstall, let device = targetInstallDevice, let signedOutput = outputFile, fileManager.fileExists(atPath: signedOutput) {
            do {
                Log.write("Deleting: \(tempFolder!)")
                try fileManager.removeItem(atPath: tempFolder)
            } catch let error as NSError {
                Log.write(error.localizedDescription)
            }

            let installResult = XcodeProvisioningFetcher.installApp(
                at: signedOutput,
                toDeviceUDID: device.udid,
                statusHandler: { msg in
                    self.setStatus(msg)
                }
            )
            controlsEnabled(true)
            switch installResult {
            case .success:
                setStatus("Done! Installed to \(device.name) (output at \(signedOutput))")
            case .failure(let error):
                setStatus("Signed successfully, but install to \(device.name) failed")
                DispatchQueue.main.async {
                    let errAlert = NSAlert()
                    errAlert.alertStyle = .warning
                    errAlert.messageText = "Device Install Failed"
                    errAlert.informativeText = "Signed IPA saved to \(signedOutput), but installation failed:\n\n\(error.localizedDescription)"
                    errAlert.addButton(withTitle: "OK")
                    errAlert.runModal()
                }
            }
        } else {
            //MARK: Cleanup
            cleanup(tempFolder)
            setStatus("Done, output at \(outputFile!)")
        }
    }

    //MARK: IBActions
    @IBAction func chooseProvisioningProfile(_ sender: NSPopUpButton) {
        
        switch(sender.indexOfSelectedItem){
        case 0:
            self.selectedProfile = nil
            self.profileFilename = nil
            if NewApplicationIDTextField.isEnabled == false {
                NewApplicationIDTextField.isEnabled = true
                NewApplicationIDTextField.stringValue = ""
            }
            updateCodesigningCerts(for: nil)
            
        case 1:
            let openDialog = NSOpenPanel()
            openDialog.canChooseFiles = true
            openDialog.canChooseDirectories = false
            openDialog.allowsMultipleSelection = false
            openDialog.allowsOtherFileTypes = false
            openDialog.allowedFileTypes = ["mobileprovision"]
            openDialog.runModal()
            if let filename = openDialog.urls.first {
                checkProfileID(ProvisioningProfile(filename: filename.path))
            } else {
                sender.selectItem(at: 0)
                chooseProvisioningProfile(sender)
            }
            
        case 2:
            sender.selectItem(at: 0)
            chooseProvisioningProfile(sender)
            
        default:
            let profile = provisioningProfiles[sender.indexOfSelectedItem - 3]
            checkProfileID(profile)
        }
        
    }
    func controlTextDidChange(_ obj: Notification) {
        if let searchField = obj.object as? NSSearchField, searchField == librarySearchField {
            librarySearchQuery = searchField.stringValue
            reloadLibraryData(selectingID: selectedLibraryItem?.id)
        }
    }

    func controlTextDidEndEditing(_ obj: Notification) {
        if let textField = obj.object as? NSTextField, textField == InputFileText {
            inspectInputFile(textField.stringValue)
        }
    }

    func inspectInputFile(_ filename: String) {
        let trimmed = filename.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            detectedInputBundleID = nil
            return
        }

        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            let bundleID = XcodeProvisioningFetcher.extractBundleID(from: trimmed)
            DispatchQueue.main.async {
                guard let self = self else { return }
                guard self.InputFileText.stringValue.trimmingCharacters(in: .whitespacesAndNewlines) == trimmed else { return }
                self.detectedInputBundleID = bundleID
                guard let bundleID = bundleID else { return }

                let currentField = self.NewApplicationIDTextField.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
                if self.NewApplicationIDTextField.isEnabled && (currentField.isEmpty || currentField == self.lastAutoFilledBundleID) {
                    self.NewApplicationIDTextField.stringValue = bundleID
                    self.lastAutoFilledBundleID = bundleID
                }

                let hasMatchingProfile = self.provisioningProfiles.contains { profile in
                    profile.appID == bundleID || (profile.appID.hasSuffix("*") && bundleID.hasPrefix(String(profile.appID.dropLast())))
                }
                if hasMatchingProfile {
                    self.setStatus("Detected Bundle ID: \(bundleID)")
                } else {
                    self.setStatus("Detected Bundle ID: \(bundleID) (no matching profile found — click Auto Fetch to download via Xcode)")
                }
            }
        }
    }

    @IBAction func doRefreshProfiles(_ sender: AnyObject) {
        let previousFilename = selectedProfile?.filename
        populateProvisioningProfiles()
        if let prevFile = previousFilename,
           let idx = provisioningProfiles.firstIndex(where: { $0.filename == prevFile }) {
            ProvisioningProfilesPopup.selectItem(at: idx + 3)
            checkProfileID(provisioningProfiles[idx])
        }
        setStatus("Refreshed provisioning profiles (\(provisioningProfiles.count) found)")
    }

    @IBAction func doAutoFetchProfile(_ sender: AnyObject) {
        let currentAppIDField = NewApplicationIDTextField.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        var initialBundleID = currentAppIDField
        if initialBundleID.isEmpty {
            let inputPath = InputFileText.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
            if let extracted = XcodeProvisioningFetcher.extractBundleID(from: inputPath) {
                detectedInputBundleID = extracted
                initialBundleID = extracted
            } else if let detected = detectedInputBundleID {
                initialBundleID = detected
            }
        }

        let certTeamMap = XcodeProvisioningFetcher.extractTeamInfoByCertSHA1()
        var teamEntries: [(teamID: String, label: String)] = []
        var seenTeamIDs = Set<String>()

        func appendTeam(from cert: SigningCertificate) {
            if let info = certTeamMap[cert.sha1.uppercased()] {
                if seenTeamIDs.insert(info.teamID).inserted {
                    if let org = info.orgName, !org.isEmpty {
                        teamEntries.append((info.teamID, "\(info.teamID) — \(org) (\(cert.name))"))
                    } else {
                        teamEntries.append((info.teamID, "\(info.teamID) — \(cert.name)"))
                    }
                }
            } else if let tid = XcodeProvisioningFetcher.extractTeamID(fromCertificateName: cert.name),
                      seenTeamIDs.insert(tid).inserted {
                teamEntries.append((tid, "\(tid) — \(cert.name)"))
            }
        }

        if let currentCert = selectedSigningCertificate() {
            appendTeam(from: currentCert)
        }
        for cert in allCodesigningCerts {
            appendTeam(from: cert)
        }
        for profile in provisioningProfiles {
            if !profile.teamID.isEmpty && seenTeamIDs.insert(profile.teamID).inserted {
                teamEntries.append((profile.teamID, profile.teamID))
            }
        }

        let connectedDevices = XcodeProvisioningFetcher.listConnectedIOSDevices()

        let alert = NSAlert()
        alert.messageText = "Auto Fetch Provisioning Profile"
        alert.informativeText = "Bundle ID is pre-filled from the input file (editable). If a connected iOS device is selected, Xcode will automatically register it and include it in the profile."
        alert.addButton(withTitle: "Fetch")
        alert.addButton(withTitle: "Cancel")

        let accessory = NSView(frame: NSRect(x: 0, y: 0, width: 440, height: 100))

        let bundleLabel = NSTextField(labelWithString: "Bundle ID:")
        bundleLabel.alignment = .right
        bundleLabel.frame = NSRect(x: 0, y: 72, width: 76, height: 20)
        accessory.addSubview(bundleLabel)

        let bundleField = NSTextField(frame: NSRect(x: 84, y: 70, width: 352, height: 24))
        bundleField.stringValue = initialBundleID
        bundleField.placeholderString = "e.g. com.example.myapp"
        accessory.addSubview(bundleField)

        let teamLabel = NSTextField(labelWithString: "Team ID:")
        teamLabel.alignment = .right
        teamLabel.frame = NSRect(x: 0, y: 40, width: 76, height: 20)
        accessory.addSubview(teamLabel)

        let teamCombo = NSComboBox(frame: NSRect(x: 84, y: 37, width: 352, height: 26))
        teamCombo.isEditable = true
        teamCombo.completes = true
        for entry in teamEntries {
            teamCombo.addItem(withObjectValue: entry.label)
        }
        if !teamEntries.isEmpty {
            teamCombo.selectItem(at: 0)
        }
        teamCombo.placeholderString = "Select or enter 10-character Apple Team ID"
        accessory.addSubview(teamCombo)

        let deviceLabel = NSTextField(labelWithString: "Device:")
        deviceLabel.alignment = .right
        deviceLabel.frame = NSRect(x: 0, y: 8, width: 76, height: 20)
        accessory.addSubview(deviceLabel)

        let devicePopup = NSPopUpButton(frame: NSRect(x: 82, y: 5, width: 356, height: 26), pullsDown: false)
        devicePopup.addItem(withTitle: "None (generic/platform=iOS)")
        for device in connectedDevices {
            devicePopup.addItem(withTitle: device.displayTitle)
        }
        if !connectedDevices.isEmpty {
            // Auto-select the first connected physical device so it is automatically registered into the profile
            devicePopup.selectItem(at: 1)
        }
        accessory.addSubview(devicePopup)

        alert.accessoryView = accessory
        alert.window.initialFirstResponder = bundleField

        guard alert.runModal() == .alertFirstButtonReturn else { return }

        let targetBundleID = bundleField.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        let rawTeamInput = teamCombo.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        let targetTeamID = rawTeamInput.components(separatedBy: " ").first?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let selectedDeviceIndex = devicePopup.indexOfSelectedItem
        let selectedDevice: ConnectedIOSDevice? = (selectedDeviceIndex > 0 && selectedDeviceIndex - 1 < connectedDevices.count)
            ? connectedDevices[selectedDeviceIndex - 1]
            : nil

        if targetBundleID.isEmpty || targetTeamID.isEmpty {
            let warn = NSAlert()
            warn.messageText = "Missing Information"
            warn.informativeText = "Please enter a valid Bundle ID and Team ID."
            warn.addButton(withTitle: "OK")
            warn.runModal()
            return
        }

        let customEntitlements = NewEntitlementsTextField?.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)

        controlsEnabled(false)
        setStatus("Fetching provisioning profile via Xcode (\(targetBundleID))...")

        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self = self else { return }
            let fetchResult = XcodeProvisioningFetcher.fetchProfile(
                bundleID: targetBundleID,
                teamID: targetTeamID,
                deviceUDID: selectedDevice?.udid,
                entitlementsPath: customEntitlements,
                statusHandler: { msg in
                    self.setStatus(msg)
                }
            )

            DispatchQueue.main.async {
                self.controlsEnabled(true)
                switch fetchResult {
                case .success(let fetchedProfile):
                    self.populateProvisioningProfiles()
                    if let idx = self.provisioningProfiles.firstIndex(where: { $0.filename == fetchedProfile.filename })
                        ?? self.provisioningProfiles.firstIndex(where: { $0.appID == fetchedProfile.appID && $0.teamID == fetchedProfile.teamID }) {
                        self.ProvisioningProfilesPopup.selectItem(at: idx + 3)
                        self.checkProfileID(self.provisioningProfiles[idx])
                        if self.provisioningProfiles[idx].appID.contains("*") {
                            self.NewApplicationIDTextField.stringValue = targetBundleID
                            self.NewApplicationIDTextField.isEnabled = true
                        }
                    } else {
                        self.ProvisioningProfilesPopup.selectItem(at: 1)
                        self.checkProfileID(fetchedProfile)
                    }
                    self.lastAutoFilledBundleID = targetBundleID
                    if let device = selectedDevice, fetchedProfile.includesDevice(device.udid) {
                        self.setStatus("Fetched provisioning profile: \(fetchedProfile.name) (includes \(device.name))")
                    } else {
                        self.setStatus("Fetched and selected provisioning profile: \(fetchedProfile.name) (\(fetchedProfile.appID))")
                    }

                case .failure(let error):
                    self.setStatus("Failed to auto-fetch provisioning profile")
                    let errAlert = NSAlert()
                    errAlert.alertStyle = .warning
                    errAlert.messageText = "Auto Fetch Failed"
                    errAlert.informativeText = error.localizedDescription
                    errAlert.addButton(withTitle: "OK")
                    errAlert.runModal()
                }
            }
        }
    }

    func confirmAndDeleteProfile(_ profile: ProvisioningProfile) {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd HH:mm"
        let expiryStr = formatter.string(from: profile.expires)

        let alert = NSAlert()
        alert.alertStyle = .warning
        alert.messageText = "Delete Provisioning Profile?"
        alert.informativeText = "Name: \(profile.name)\nApp ID: \(profile.appID)\nTeam ID: \(profile.teamID)\nExpires: \(expiryStr)\nFile: \(profile.filename)\n\nThe file will be moved to Trash."
        alert.addButton(withTitle: "Move to Trash")
        alert.addButton(withTitle: "Cancel")

        guard alert.runModal() == .alertFirstButtonReturn else { return }

        let fileURL = URL(fileURLWithPath: profile.filename)
        do {
            try fileManager.trashItem(at: fileURL, resultingItemURL: nil)
        } catch {
            do {
                try fileManager.removeItem(at: fileURL)
            } catch let removeError {
                let errAlert = NSAlert()
                errAlert.alertStyle = .critical
                errAlert.messageText = "Delete Failed"
                errAlert.informativeText = removeError.localizedDescription
                errAlert.addButton(withTitle: "OK")
                errAlert.runModal()
                return
            }
        }

        let wasSelected = (self.selectedProfile?.filename == profile.filename)
        if wasSelected {
            self.selectedProfile = nil
            self.profileFilename = nil
        }
        let previousSelectedFilename = wasSelected ? nil : self.selectedProfile?.filename
        populateProvisioningProfiles()
        if let prevFile = previousSelectedFilename,
           let idx = self.provisioningProfiles.firstIndex(where: { $0.filename == prevFile }) {
            ProvisioningProfilesPopup.selectItem(at: idx + 3)
            checkProfileID(self.provisioningProfiles[idx])
        }
        setStatus("Deleted provisioning profile: \(profile.name)")
    }

    @IBAction func doBrowse(_ sender: AnyObject) {
        let openDialog = NSOpenPanel()
        openDialog.canChooseFiles = true
        openDialog.canChooseDirectories = false
        openDialog.allowsMultipleSelection = true
        openDialog.allowsOtherFileTypes = false
        openDialog.allowedFileTypes = MainView.allowedFileTypes + MainView.allowedFileTypes.map({ $0.uppercased() })
        openDialog.runModal()
        let paths = openDialog.urls.map { $0.path }
        if !paths.isEmpty {
            importFilesToLibrary(paths)
        }
    }

    @objc func doBrowseEntitlements(_ sender: AnyObject) {
        let openDialog = NSOpenPanel()
        openDialog.canChooseFiles = true
        openDialog.canChooseDirectories = false
        openDialog.allowsMultipleSelection = false
        openDialog.allowedFileTypes = ["plist", "entitlements", "PLIST", "ENTITLEMENTS"]
        openDialog.runModal()
        if let url = openDialog.urls.first {
            NewEntitlementsTextField.stringValue = url.path
        }
    }
    @IBAction func chooseSigningCertificate(_ sender: NSPopUpButton) {
        if let cert = selectedSigningCertificate() {
            Log.write("Set Codesigning Certificate Default to: \(cert.name)")
            defaults.setValue(cert.name, forKey: "signingCertificate")
        }
    }
    
    func selectedInstallDevice() -> ConnectedIOSDevice? {
        guard let popup = InstallDevicePopup else { return nil }
        let index = popup.indexOfSelectedItem
        guard index > 0 && (index - 1) < connectedDevices.count else { return nil }
        return connectedDevices[index - 1]
    }

    func populateConnectedDevices(showStatus: Bool = false) {
        let previousUDID = selectedInstallDevice()?.udid
        if showStatus {
            setStatus("Refreshing connected iOS devices...")
        }
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            let devices = XcodeProvisioningFetcher.listConnectedIOSDevices()
            DispatchQueue.main.async {
                guard let self = self, let popup = self.InstallDevicePopup else { return }
                self.connectedDevices = devices
                popup.removeAllItems()
                popup.addItem(withTitle: "No Device Selected")
                for device in devices {
                    popup.addItem(withTitle: device.displayTitle)
                }
                if let prevUDID = previousUDID,
                   let idx = devices.firstIndex(where: { $0.udid == prevUDID }) {
                    popup.selectItem(at: idx + 1)
                } else if devices.count == 1 {
                    popup.selectItem(at: 1)
                } else {
                    popup.selectItem(at: 0)
                }
                self.updateInstallButtonState()
                if showStatus {
                    self.setStatus("Found \(devices.count) connected iOS device\(devices.count == 1 ? "" : "s")")
                }
            }
        }
    }

    @IBAction func chooseInstallDevice(_ sender: NSPopUpButton) {
        updateInstallButtonState()
        if let device = selectedInstallDevice() {
            setStatus("Target install device: \(device.name)")
        } else {
            setStatus("No target device selected")
        }
    }

    @IBAction func doRefreshDevices(_ sender: AnyObject) {
        populateConnectedDevices(showStatus: true)
    }

    @IBAction func doInstallToDevice(_ sender: AnyObject) {
        guard let device = selectedInstallDevice() else {
            let alert = NSAlert()
            alert.messageText = "No Device Selected"
            alert.informativeText = "Please select a connected iOS device in the top bar first."
            alert.addButton(withTitle: "OK")
            alert.runModal()
            return
        }

        let targetPath: String?
        if let selected = selectedLibraryItem, fileManager.fileExists(atPath: selected.filePath) {
            targetPath = selected.filePath
        } else if let signed = self.outputFile, fileManager.fileExists(atPath: signed) {
            targetPath = signed
        } else {
            let input = InputFileText.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
            let ext = input.pathExtension.lowercased()
            if !input.isEmpty && (ext == "ipa" || ext == "app") && fileManager.fileExists(atPath: input) {
                targetPath = input
            } else {
                targetPath = nil
            }
        }

        guard let appPath = targetPath else {
            let alert = NSAlert()
            alert.messageText = "No App to Install"
            alert.informativeText = "Please select a signed app in the library or sign an app first."
            alert.addButton(withTitle: "OK")
            alert.runModal()
            return
        }

        if let selected = selectedLibraryItem, selected.signingStatus != .signed {
            let confirm = NSAlert()
            confirm.alertStyle = .warning
            confirm.messageText = selected.signingStatus == .expired ? "App Provisioning Profile Expired" : "App Is Not Signed"
            confirm.informativeText = "\"\(selected.displayName)\" is marked as \(selected.signingStatus.displayTitle). Installing an unsigned or expired IPA to a non-jailbroken device will fail unless you sign it first.\n\nDo you still want to try installing?"
            confirm.addButton(withTitle: "Install Anyway")
            confirm.addButton(withTitle: "Cancel")
            if confirm.runModal() != .alertFirstButtonReturn {
                return
            }
        }

        controlsEnabled(false)
        setStatus("Installing \(appPath.lastPathComponent) to \(device.name)...")

        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self = self else { return }
            let result = XcodeProvisioningFetcher.installApp(
                at: appPath,
                toDeviceUDID: device.udid,
                statusHandler: { msg in
                    self.setStatus(msg)
                }
            )
            DispatchQueue.main.async {
                self.controlsEnabled(true)
                switch result {
                case .success:
                    self.setStatus("Installed \(appPath.lastPathComponent) to \(device.name)")
                case .failure(let error):
                    self.setStatus("Device install failed")
                    let errAlert = NSAlert()
                    errAlert.alertStyle = .warning
                    errAlert.messageText = "Device Install Failed"
                    errAlert.informativeText = error.localizedDescription
                    errAlert.addButton(withTitle: "OK")
                    errAlert.runModal()
                }
            }
        }
    }

    @IBAction func doSign(_ sender: NSButton) {
    
        if let textField = NewEntitlementsTextField {
            newEntitlementsPath = textField.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
            if !newEntitlementsPath.isEmpty && !fileManager.fileExists(atPath: newEntitlementsPath) {
                showNewEntitlementsPathErrorAlert()
                return
            }
        }

        if codesigningCerts.count > 0 {
            NSApplication.shared.windows[0].makeFirstResponder(self)
            startSigning()
        } else {
            showCodesignCertsErrorAlert()
        }
    }
    
    @IBAction func statusLabelClick(_ sender: NSButton) {
        let targetPath: String? = {
            if let outputFile = self.outputFile, fileManager.fileExists(atPath: outputFile) {
                return outputFile
            }
            if let selected = selectedLibraryItem, fileManager.fileExists(atPath: selected.filePath) {
                return selected.filePath
            }
            return nil
        }()
        if let path = targetPath {
            NSWorkspace.shared.activateFileViewerSelecting([URL(fileURLWithPath: path)])
        }
    }

    //MARK: - Programmatic UI Setup & Library Management

    private func setupUI() {
        subviews.forEach { $0.removeFromSuperview() }

        // Top Bar
        let topBar = DSBackgroundView(backgroundColor: DSColor.surfaceContainerLowest)

        let appIconView = NSImageView()
        appIconView.image = NSImage(named: "AppIcon") ?? NSApp.applicationIconImage
        appIconView.imageScaling = .scaleProportionallyUpOrDown
        appIconView.wantsLayer = true
        appIconView.layer?.cornerRadius = 6
        appIconView.layer?.masksToBounds = true
        appIconView.translatesAutoresizingMaskIntoConstraints = false

        let headerTitle = NSTextField(labelWithString: "iResign")
        headerTitle.font = DSFont.headlineMd
        headerTitle.textColor = DSColor.onSurface
        headerTitle.translatesAutoresizingMaskIntoConstraints = false

        BrowseButton = DSSecondaryButton(
            title: "Import IPA",
            symbolName: "plus",
            symbolTint: DSColor.primary,
            usesLowSurface: true,
            horizontalPadding: 12,
            target: self,
            action: #selector(doBrowse(_:))
        )
        BrowseButton.toolTip = "Import .ipa, .app, .appex, .xcarchive, or .deb files into the library"

        let deviceLabel = NSTextField(labelWithString: "Target Device")
        deviceLabel.font = DSFont.bodySm
        deviceLabel.textColor = DSColor.onSurfaceVariant
        deviceLabel.translatesAutoresizingMaskIntoConstraints = false

        InstallDevicePopup = NSPopUpButton()
        InstallDevicePopup.font = DSFont.bodyMd
        InstallDevicePopup.translatesAutoresizingMaskIntoConstraints = false
        InstallDevicePopup.target = self
        InstallDevicePopup.action = #selector(chooseInstallDevice(_:))
        InstallDevicePopup.addItem(withTitle: "No Device Selected")

        RefreshDevicesButton = DSSecondaryButton(
            symbolName: "arrow.clockwise",
            usesLowSurface: true,
            controlHeight: 25,
            target: self,
            action: #selector(doRefreshDevices(_:))
        )
        RefreshDevicesButton.toolTip = "Refresh connected iOS devices"

        topBar.addSubview(appIconView)
        topBar.addSubview(headerTitle)
        topBar.addSubview(BrowseButton)
        topBar.addSubview(deviceLabel)
        topBar.addSubview(InstallDevicePopup)
        topBar.addSubview(RefreshDevicesButton)

        let topSeparator = DSDividerView()

        // Bottom Status Bar
        let statusBar = DSBackgroundView(backgroundColor: DSColor.surfaceContainerLow)

        let statusSeparator = DSDividerView()

        statusDotView = NSView()
        statusDotView.wantsLayer = true
        statusDotView.layer?.cornerRadius = 4
        statusDotView.layer?.backgroundColor = DSColor.success.cgColor
        statusDotView.translatesAutoresizingMaskIntoConstraints = false

        StatusLabel = NSTextField(labelWithString: "Ready")
        StatusLabel.font = DSFont.bodySm
        StatusLabel.textColor = DSColor.onSurfaceVariant
        StatusLabel.lineBreakMode = .byTruncatingMiddle
        StatusLabel.translatesAutoresizingMaskIntoConstraints = false

        let toolchainLabel = NSTextField(labelWithString: "codesign · devicectl")
        toolchainLabel.font = DSFont.monoSm
        toolchainLabel.textColor = DSColor.onSurfaceVariant
        toolchainLabel.translatesAutoresizingMaskIntoConstraints = false

        downloadProgress = NSProgressIndicator()
        downloadProgress.isHidden = true
        downloadProgress.style = .bar
        downloadProgress.minValue = 0
        downloadProgress.maxValue = 100
        downloadProgress.isDisplayedWhenStopped = false
        downloadProgress.translatesAutoresizingMaskIntoConstraints = false

        statusBarClickButton = NSButton()
        statusBarClickButton.title = ""
        statusBarClickButton.isBordered = false
        statusBarClickButton.isTransparent = true
        statusBarClickButton.target = self
        statusBarClickButton.action = #selector(statusLabelClick(_:))
        statusBarClickButton.translatesAutoresizingMaskIntoConstraints = false

        statusBar.addSubview(statusSeparator)
        statusBar.addSubview(statusDotView)
        statusBar.addSubview(StatusLabel)
        statusBar.addSubview(downloadProgress)
        statusBar.addSubview(toolchainLabel)
        statusBar.addSubview(statusBarClickButton)

        // Main Split View
        splitView = NSSplitView()
        splitView.isVertical = true
        splitView.dividerStyle = .thin
        splitView.delegate = self
        splitView.translatesAutoresizingMaskIntoConstraints = false

        let sidebarContainer = buildSidebarPane()
        let detailContainer = buildDetailPane()
        splitView.addArrangedSubview(sidebarContainer)
        splitView.addArrangedSubview(detailContainer)

        addSubview(topBar)
        addSubview(topSeparator)
        addSubview(splitView)
        addSubview(statusBar)

        NSLayoutConstraint.activate([
            topBar.topAnchor.constraint(equalTo: topAnchor),
            topBar.leadingAnchor.constraint(equalTo: leadingAnchor),
            topBar.trailingAnchor.constraint(equalTo: trailingAnchor),
            topBar.heightAnchor.constraint(equalToConstant: 52),

            appIconView.leadingAnchor.constraint(equalTo: topBar.leadingAnchor, constant: 16),
            appIconView.centerYAnchor.constraint(equalTo: topBar.centerYAnchor),
            appIconView.widthAnchor.constraint(equalToConstant: 28),
            appIconView.heightAnchor.constraint(equalToConstant: 28),

            headerTitle.leadingAnchor.constraint(equalTo: appIconView.trailingAnchor, constant: 10),
            headerTitle.centerYAnchor.constraint(equalTo: topBar.centerYAnchor),

            BrowseButton.leadingAnchor.constraint(equalTo: headerTitle.trailingAnchor, constant: 16),
            BrowseButton.centerYAnchor.constraint(equalTo: topBar.centerYAnchor),

            RefreshDevicesButton.trailingAnchor.constraint(equalTo: topBar.trailingAnchor, constant: -16),
            RefreshDevicesButton.centerYAnchor.constraint(equalTo: topBar.centerYAnchor),

            InstallDevicePopup.trailingAnchor.constraint(equalTo: RefreshDevicesButton.leadingAnchor, constant: -8),
            InstallDevicePopup.centerYAnchor.constraint(equalTo: topBar.centerYAnchor),
            InstallDevicePopup.widthAnchor.constraint(greaterThanOrEqualToConstant: 220),
            InstallDevicePopup.widthAnchor.constraint(lessThanOrEqualToConstant: 300),

            deviceLabel.trailingAnchor.constraint(equalTo: InstallDevicePopup.leadingAnchor, constant: -8),
            deviceLabel.centerYAnchor.constraint(equalTo: topBar.centerYAnchor),
            deviceLabel.leadingAnchor.constraint(greaterThanOrEqualTo: BrowseButton.trailingAnchor, constant: 16),

            topSeparator.topAnchor.constraint(equalTo: topBar.bottomAnchor),
            topSeparator.leadingAnchor.constraint(equalTo: leadingAnchor),
            topSeparator.trailingAnchor.constraint(equalTo: trailingAnchor),

            statusBar.bottomAnchor.constraint(equalTo: bottomAnchor),
            statusBar.leadingAnchor.constraint(equalTo: leadingAnchor),
            statusBar.trailingAnchor.constraint(equalTo: trailingAnchor),
            statusBar.heightAnchor.constraint(equalToConstant: 30),

            statusSeparator.topAnchor.constraint(equalTo: statusBar.topAnchor),
            statusSeparator.leadingAnchor.constraint(equalTo: statusBar.leadingAnchor),
            statusSeparator.trailingAnchor.constraint(equalTo: statusBar.trailingAnchor),

            statusDotView.leadingAnchor.constraint(equalTo: statusBar.leadingAnchor, constant: 16),
            statusDotView.centerYAnchor.constraint(equalTo: statusBar.centerYAnchor),
            statusDotView.widthAnchor.constraint(equalToConstant: 8),
            statusDotView.heightAnchor.constraint(equalToConstant: 8),

            StatusLabel.leadingAnchor.constraint(equalTo: statusDotView.trailingAnchor, constant: 8),
            StatusLabel.trailingAnchor.constraint(lessThanOrEqualTo: downloadProgress.leadingAnchor, constant: -10),
            StatusLabel.centerYAnchor.constraint(equalTo: statusBar.centerYAnchor),

            toolchainLabel.trailingAnchor.constraint(equalTo: statusBar.trailingAnchor, constant: -16),
            toolchainLabel.centerYAnchor.constraint(equalTo: statusBar.centerYAnchor),

            downloadProgress.trailingAnchor.constraint(equalTo: toolchainLabel.leadingAnchor, constant: -12),
            downloadProgress.centerYAnchor.constraint(equalTo: statusBar.centerYAnchor),
            downloadProgress.widthAnchor.constraint(equalToConstant: 160),

            statusBarClickButton.topAnchor.constraint(equalTo: statusBar.topAnchor),
            statusBarClickButton.bottomAnchor.constraint(equalTo: statusBar.bottomAnchor),
            statusBarClickButton.leadingAnchor.constraint(equalTo: statusBar.leadingAnchor),
            statusBarClickButton.trailingAnchor.constraint(equalTo: statusBar.trailingAnchor),

            splitView.topAnchor.constraint(equalTo: topSeparator.bottomAnchor),
            splitView.leadingAnchor.constraint(equalTo: leadingAnchor),
            splitView.trailingAnchor.constraint(equalTo: trailingAnchor),
            splitView.bottomAnchor.constraint(equalTo: statusBar.topAnchor)
        ])

        splitView.setPosition(300, ofDividerAt: 0)
    }

    private func buildSidebarPane() -> NSView {
        let sidebar = DSBackgroundView(backgroundColor: DSColor.surfaceContainerLow)

        let libHeader = NSTextField(labelWithString: "IPA Library")
        libHeader.font = DSFont.titleMd
        libHeader.textColor = DSColor.onSurface
        libHeader.translatesAutoresizingMaskIntoConstraints = false

        libraryCountLabel = NSTextField(labelWithString: "0 items")
        libraryCountLabel.font = DSFont.bodySm
        libraryCountLabel.textColor = DSColor.onSurfaceVariant
        libraryCountLabel.translatesAutoresizingMaskIntoConstraints = false

        librarySearchField = NSSearchField()
        librarySearchField.placeholderString = "Filter by name or bundle ID"
        librarySearchField.font = DSFont.bodyMd
        librarySearchField.delegate = self
        librarySearchField.translatesAutoresizingMaskIntoConstraints = false

        libraryFilterControl = DSSegmentedFilterView(labels: ["All", "Signed", "Unsigned"])
        libraryFilterControl.onSelectionChanged = { [weak self] idx in
            guard let self = self else { return }
            self.libraryFilterIndex = idx
            self.reloadLibraryData(selectingID: self.selectedLibraryItem?.id)
        }

        let scrollView = NSScrollView()
        scrollView.hasVerticalScroller = true
        scrollView.drawsBackground = false
        scrollView.contentView.drawsBackground = false
        scrollView.borderType = .noBorder
        scrollView.translatesAutoresizingMaskIntoConstraints = false

        libraryTableView = NSTableView()
        libraryTableView.headerView = nil
        libraryTableView.rowHeight = 74
        libraryTableView.backgroundColor = .clear
        libraryTableView.usesAlternatingRowBackgroundColors = false
        if #available(macOS 11.0, *) {
            libraryTableView.style = .plain
        }
        libraryTableView.selectionHighlightStyle = .none
        libraryTableView.intercellSpacing = NSSize(width: 0, height: 4)
        libraryTableView.columnAutoresizingStyle = .uniformColumnAutoresizingStyle
        libraryTableView.dataSource = self
        libraryTableView.delegate = self

        let col = NSTableColumn(identifier: NSUserInterfaceItemIdentifier("IPAColumn"))
        col.resizingMask = .autoresizingMask
        libraryTableView.addTableColumn(col)

        let contextMenu = NSMenu()
        contextMenu.addItem(withTitle: "Install to Selected Device", action: #selector(contextInstallItem(_:)), keyEquivalent: "")
        contextMenu.addItem(withTitle: "Reveal in Finder", action: #selector(contextRevealItem(_:)), keyEquivalent: "")
        contextMenu.addItem(withTitle: "Refresh Info", action: #selector(contextRefreshItem(_:)), keyEquivalent: "")
        contextMenu.addItem(NSMenuItem.separator())
        contextMenu.addItem(withTitle: "Remove from Library", action: #selector(contextRemoveItem(_:)), keyEquivalent: "")
        for menuItem in contextMenu.items {
            menuItem.target = self
        }
        libraryTableView.menu = contextMenu

        scrollView.documentView = libraryTableView

        libraryEmptyStateView = NSView()
        libraryEmptyStateView.translatesAutoresizingMaskIntoConstraints = false
        let emptyLabel = NSTextField(wrappingLabelWithString: "Drop .ipa / .app / .xcarchive files here\nor click \"+ Import IPA\" above")
        emptyLabel.font = DSFont.bodySm
        emptyLabel.textColor = DSColor.onSurfaceVariant
        emptyLabel.alignment = .center
        emptyLabel.translatesAutoresizingMaskIntoConstraints = false
        libraryEmptyStateView.addSubview(emptyLabel)

        sidebar.addSubview(libHeader)
        sidebar.addSubview(libraryCountLabel)
        sidebar.addSubview(librarySearchField)
        sidebar.addSubview(libraryFilterControl)
        sidebar.addSubview(scrollView)
        sidebar.addSubview(libraryEmptyStateView)

        NSLayoutConstraint.activate([
            sidebar.widthAnchor.constraint(greaterThanOrEqualToConstant: 270),

            libHeader.topAnchor.constraint(equalTo: sidebar.topAnchor, constant: 16),
            libHeader.leadingAnchor.constraint(equalTo: sidebar.leadingAnchor, constant: 16),

            libraryCountLabel.centerYAnchor.constraint(equalTo: libHeader.centerYAnchor),
            libraryCountLabel.trailingAnchor.constraint(equalTo: sidebar.trailingAnchor, constant: -16),

            librarySearchField.topAnchor.constraint(equalTo: libHeader.bottomAnchor, constant: 10),
            librarySearchField.leadingAnchor.constraint(equalTo: sidebar.leadingAnchor, constant: 12),
            librarySearchField.trailingAnchor.constraint(equalTo: sidebar.trailingAnchor, constant: -12),

            libraryFilterControl.topAnchor.constraint(equalTo: librarySearchField.bottomAnchor, constant: 10),
            libraryFilterControl.leadingAnchor.constraint(equalTo: sidebar.leadingAnchor, constant: 12),
            libraryFilterControl.trailingAnchor.constraint(equalTo: sidebar.trailingAnchor, constant: -12),

            scrollView.topAnchor.constraint(equalTo: libraryFilterControl.bottomAnchor, constant: 10),
            scrollView.leadingAnchor.constraint(equalTo: sidebar.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: sidebar.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: sidebar.bottomAnchor, constant: -8),

            libraryEmptyStateView.centerXAnchor.constraint(equalTo: scrollView.centerXAnchor),
            libraryEmptyStateView.centerYAnchor.constraint(equalTo: scrollView.centerYAnchor),
            libraryEmptyStateView.leadingAnchor.constraint(greaterThanOrEqualTo: sidebar.leadingAnchor, constant: 18),
            libraryEmptyStateView.trailingAnchor.constraint(lessThanOrEqualTo: sidebar.trailingAnchor, constant: -18),

            emptyLabel.topAnchor.constraint(equalTo: libraryEmptyStateView.topAnchor),
            emptyLabel.bottomAnchor.constraint(equalTo: libraryEmptyStateView.bottomAnchor),
            emptyLabel.leadingAnchor.constraint(equalTo: libraryEmptyStateView.leadingAnchor),
            emptyLabel.trailingAnchor.constraint(equalTo: libraryEmptyStateView.trailingAnchor)
        ])

        return sidebar
    }

    private func buildDetailPane() -> NSView {
        let container = DSBackgroundView(backgroundColor: DSColor.surface)

        // Empty state card when no IPA is selected (keeps signing cards accessible)
        let emptyCard = DSCardView()
        detailEmptyStateView = emptyCard

        let emptyTitle = NSTextField(labelWithString: "No IPA Selected")
        emptyTitle.font = DSFont.headlineMd
        emptyTitle.textColor = DSColor.onSurface
        emptyTitle.alignment = .center
        emptyTitle.translatesAutoresizingMaskIntoConstraints = false

        let emptySubtitle = NSTextField(wrappingLabelWithString: "Drop an .ipa, .app, .xcarchive, or .deb file anywhere on the window, or click \"Import IPA\" to inspect its metadata, signing status, and install it.")
        emptySubtitle.font = DSFont.bodySm
        emptySubtitle.textColor = DSColor.onSurfaceVariant
        emptySubtitle.alignment = .center
        emptySubtitle.translatesAutoresizingMaskIntoConstraints = false

        emptyCard.addSubview(emptyTitle)
        emptyCard.addSubview(emptySubtitle)

        detailScrollView = NSScrollView()
        detailScrollView.hasVerticalScroller = true
        detailScrollView.drawsBackground = false
        detailScrollView.borderType = .noBorder
        detailScrollView.translatesAutoresizingMaskIntoConstraints = false

        let docView = FlippedClipContentView()
        docView.translatesAutoresizingMaskIntoConstraints = false
        detailScrollView.documentView = docView

        overviewCardView = buildOverviewCard()
        let signingCard = buildSigningCard()
        let customizationCard = buildCustomizationCard()

        StartButton = DSPrimaryButton(title: "Sign App", symbolName: "checkmark.shield", target: self, action: #selector(doSign(_:)))
        StartButton.keyEquivalent = "\r"

        let mainStack = makeFullWidthVerticalStack(
            views: [emptyCard, overviewCardView, signingCard, customizationCard, StartButton],
            spacing: 18
        )
        docView.addSubview(mainStack)
        container.addSubview(detailScrollView)

        NSLayoutConstraint.activate([
            emptyTitle.topAnchor.constraint(equalTo: emptyCard.topAnchor, constant: 24),
            emptyTitle.centerXAnchor.constraint(equalTo: emptyCard.centerXAnchor),

            emptySubtitle.topAnchor.constraint(equalTo: emptyTitle.bottomAnchor, constant: 6),
            emptySubtitle.leadingAnchor.constraint(equalTo: emptyCard.leadingAnchor, constant: 24),
            emptySubtitle.trailingAnchor.constraint(equalTo: emptyCard.trailingAnchor, constant: -24),
            emptySubtitle.bottomAnchor.constraint(equalTo: emptyCard.bottomAnchor, constant: -24),

            detailScrollView.topAnchor.constraint(equalTo: container.topAnchor),
            detailScrollView.bottomAnchor.constraint(equalTo: container.bottomAnchor),
            detailScrollView.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            detailScrollView.trailingAnchor.constraint(equalTo: container.trailingAnchor),

            docView.topAnchor.constraint(equalTo: detailScrollView.contentView.topAnchor),
            docView.leadingAnchor.constraint(equalTo: detailScrollView.contentView.leadingAnchor),
            docView.widthAnchor.constraint(equalTo: detailScrollView.contentView.widthAnchor),

            mainStack.topAnchor.constraint(equalTo: docView.topAnchor, constant: 22),
            mainStack.leadingAnchor.constraint(equalTo: docView.leadingAnchor, constant: 24),
            mainStack.trailingAnchor.constraint(equalTo: docView.trailingAnchor, constant: -24),
            mainStack.bottomAnchor.constraint(equalTo: docView.bottomAnchor, constant: -24)
        ])

        return container
    }

    private func buildOverviewCard() -> NSView {
        let card = DSCardView()

        detailIconView = NSImageView()
        detailIconView.wantsLayer = true
        detailIconView.layer?.cornerRadius = 12
        detailIconView.layer?.masksToBounds = true
        detailIconView.imageScaling = .scaleProportionallyUpOrDown
        detailIconView.translatesAutoresizingMaskIntoConstraints = false

        detailTitleLabel = NSTextField(labelWithString: "App Name")
        detailTitleLabel.font = DSFont.headlineLg
        detailTitleLabel.textColor = DSColor.onSurface
        detailTitleLabel.lineBreakMode = .byTruncatingTail
        detailTitleLabel.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        detailTitleLabel.setContentHuggingPriority(.defaultHigh, for: .horizontal)
        detailTitleLabel.translatesAutoresizingMaskIntoConstraints = false

        detailStatusBadge = DSStatusBadgeView()
        detailStatusBadge.setContentHuggingPriority(.required, for: .horizontal)
        detailStatusBadge.setContentCompressionResistancePriority(.required, for: .horizontal)

        detailSubtitleLabel = NSTextField(labelWithString: "")
        detailSubtitleLabel.font = DSFont.bodyMd
        detailSubtitleLabel.textColor = DSColor.onSurfaceVariant
        detailSubtitleLabel.lineBreakMode = .byTruncatingMiddle
        detailSubtitleLabel.translatesAutoresizingMaskIntoConstraints = false

        InstallButton = DSSecondaryButton(
            title: "Install to Device",
            symbolName: "iphone.and.arrow.forward",
            horizontalPadding: 12,
            target: self,
            action: #selector(doInstallToDevice(_:))
        )

        detailRevealButton = DSSecondaryButton(
            title: "Reveal",
            symbolName: "folder",
            horizontalPadding: 12,
            target: self,
            action: #selector(doRevealSelectedItem(_:))
        )
        detailRevealButton.toolTip = "Reveal file in Finder"

        detailRefreshButton = DSSecondaryButton(
            symbolName: "arrow.clockwise",
            target: self,
            action: #selector(doRefreshSelectedItem(_:))
        )
        detailRefreshButton.toolTip = "Re-inspect IPA metadata & signature status"

        detailRemoveButton = DSSecondaryButton(
            symbolName: "trash",
            isDestructive: true,
            target: self,
            action: #selector(doRemoveSelectedItem(_:))
        )
        detailRemoveButton.toolTip = "Remove from IPA library"

        let actionRow = NSStackView(views: [InstallButton, detailRevealButton, detailRefreshButton, detailRemoveButton])
        actionRow.orientation = .horizontal
        actionRow.spacing = 8
        actionRow.translatesAutoresizingMaskIntoConstraints = false

        let headerDivider = DSDividerView()

        infoBundleIDValue = makeValueLabel(font: DSFont.monoSm)
        infoVersionValue = makeValueLabel()
        infoMinOSValue = makeValueLabel()
        infoFileSizeValue = makeValueLabel()
        infoSigningValue = makeValueLabel()
        infoProfileValue = makeValueLabel()
        infoComponentsValue = makeValueLabel()
        infoPathValue = makeValueLabel(font: DSFont.monoSm, color: DSColor.onSurfaceVariant)
        infoPathValue.lineBreakMode = .byTruncatingMiddle

        let leftInfoStack = makeFullWidthVerticalStack(views: [
            makeInfoRow(title: "Bundle ID", valueLabel: infoBundleIDValue),
            makeInfoRow(title: "Minimum iOS", valueLabel: infoMinOSValue),
            makeInfoRow(title: "Signing", valueLabel: infoSigningValue),
            makeInfoRow(title: "Components", valueLabel: infoComponentsValue)
        ], spacing: 10)

        let rightInfoStack = makeFullWidthVerticalStack(views: [
            makeInfoRow(title: "Version", valueLabel: infoVersionValue),
            makeInfoRow(title: "File Size", valueLabel: infoFileSizeValue),
            makeInfoRow(title: "Profile", valueLabel: infoProfileValue),
            makeInfoRow(title: "File Path", valueLabel: infoPathValue)
        ], spacing: 10)

        let gridColumns = NSStackView(views: [leftInfoStack, rightInfoStack])
        gridColumns.orientation = .horizontal
        gridColumns.distribution = .fillEqually
        gridColumns.alignment = .top
        gridColumns.spacing = 24
        gridColumns.translatesAutoresizingMaskIntoConstraints = false

        card.addSubview(detailIconView)
        card.addSubview(detailTitleLabel)
        card.addSubview(detailStatusBadge)
        card.addSubview(detailSubtitleLabel)
        card.addSubview(actionRow)
        card.addSubview(headerDivider)
        card.addSubview(gridColumns)

        NSLayoutConstraint.activate([
            detailIconView.topAnchor.constraint(equalTo: card.topAnchor, constant: 20),
            detailIconView.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 22),
            detailIconView.widthAnchor.constraint(equalToConstant: 64),
            detailIconView.heightAnchor.constraint(equalToConstant: 64),

            detailTitleLabel.topAnchor.constraint(equalTo: detailIconView.topAnchor, constant: 6),
            detailTitleLabel.leadingAnchor.constraint(equalTo: detailIconView.trailingAnchor, constant: 16),

            detailStatusBadge.leadingAnchor.constraint(equalTo: detailTitleLabel.trailingAnchor, constant: 10),
            detailStatusBadge.centerYAnchor.constraint(equalTo: detailTitleLabel.centerYAnchor),
            detailStatusBadge.trailingAnchor.constraint(lessThanOrEqualTo: actionRow.leadingAnchor, constant: -12),

            detailSubtitleLabel.topAnchor.constraint(equalTo: detailTitleLabel.bottomAnchor, constant: 4),
            detailSubtitleLabel.leadingAnchor.constraint(equalTo: detailTitleLabel.leadingAnchor),
            detailSubtitleLabel.trailingAnchor.constraint(lessThanOrEqualTo: actionRow.leadingAnchor, constant: -12),

            actionRow.centerYAnchor.constraint(equalTo: detailIconView.centerYAnchor),
            actionRow.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -22),

            headerDivider.topAnchor.constraint(equalTo: detailIconView.bottomAnchor, constant: 18),
            headerDivider.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 22),
            headerDivider.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -22),

            gridColumns.topAnchor.constraint(equalTo: headerDivider.bottomAnchor, constant: 16),
            gridColumns.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 22),
            gridColumns.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -22),
            gridColumns.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -20)
        ])

        return card
    }

    private func buildSigningCard() -> NSView {
        let card = DSCardView()

        let sectionTitle = NSTextField(labelWithString: "Signing Configuration")
        sectionTitle.font = DSFont.headlineMd
        sectionTitle.textColor = DSColor.onSurface
        sectionTitle.translatesAutoresizingMaskIntoConstraints = false

        InputFileText = makeTextField(placeholder: "Drop .ipa / .app / .xcarchive or enter URL", font: DSFont.monoSm)

        ProvisioningProfilesPopup = NSPopUpButton()
        ProvisioningProfilesPopup.font = DSFont.bodyMd
        ProvisioningProfilesPopup.translatesAutoresizingMaskIntoConstraints = false
        ProvisioningProfilesPopup.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        ProvisioningProfilesPopup.setContentHuggingPriority(.defaultLow, for: .horizontal)
        ProvisioningProfilesPopup.target = self
        ProvisioningProfilesPopup.action = #selector(chooseProvisioningProfile(_:))

        RefreshProfilesButton = DSSecondaryButton(
            symbolName: "arrow.clockwise",
            controlHeight: 25,
            target: self,
            action: #selector(doRefreshProfiles(_:))
        )
        RefreshProfilesButton.toolTip = "Refresh provisioning profiles"

        AutoFetchProfileButton = DSSecondaryButton(
            title: "Auto Fetch",
            horizontalPadding: 12,
            controlHeight: 25,
            target: self,
            action: #selector(doAutoFetchProfile(_:))
        )
        AutoFetchProfileButton.toolTip = "Automatically fetch a matching provisioning profile using your signed-in Xcode developer account"
        AutoFetchProfileButton.setContentHuggingPriority(.required, for: .horizontal)
        AutoFetchProfileButton.setContentCompressionResistancePriority(.required, for: .horizontal)

        let profileRow = NSView()
        profileRow.translatesAutoresizingMaskIntoConstraints = false
        profileRow.addSubview(ProvisioningProfilesPopup)
        profileRow.addSubview(RefreshProfilesButton)
        profileRow.addSubview(AutoFetchProfileButton)
        NSLayoutConstraint.activate([
            profileRow.heightAnchor.constraint(greaterThanOrEqualToConstant: 26),

            ProvisioningProfilesPopup.leadingAnchor.constraint(equalTo: profileRow.leadingAnchor),
            ProvisioningProfilesPopup.centerYAnchor.constraint(equalTo: profileRow.centerYAnchor),
            ProvisioningProfilesPopup.topAnchor.constraint(greaterThanOrEqualTo: profileRow.topAnchor),
            ProvisioningProfilesPopup.bottomAnchor.constraint(lessThanOrEqualTo: profileRow.bottomAnchor),

            RefreshProfilesButton.leadingAnchor.constraint(equalTo: ProvisioningProfilesPopup.trailingAnchor, constant: 8),
            RefreshProfilesButton.centerYAnchor.constraint(equalTo: profileRow.centerYAnchor),
            RefreshProfilesButton.topAnchor.constraint(greaterThanOrEqualTo: profileRow.topAnchor),
            RefreshProfilesButton.bottomAnchor.constraint(lessThanOrEqualTo: profileRow.bottomAnchor),

            AutoFetchProfileButton.leadingAnchor.constraint(equalTo: RefreshProfilesButton.trailingAnchor, constant: 8),
            AutoFetchProfileButton.trailingAnchor.constraint(equalTo: profileRow.trailingAnchor),
            AutoFetchProfileButton.centerYAnchor.constraint(equalTo: profileRow.centerYAnchor)
        ])

        CodesigningCertsPopup = NSPopUpButton()
        CodesigningCertsPopup.font = DSFont.bodyMd
        CodesigningCertsPopup.translatesAutoresizingMaskIntoConstraints = false
        CodesigningCertsPopup.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        CodesigningCertsPopup.setContentHuggingPriority(.defaultLow, for: .horizontal)
        CodesigningCertsPopup.target = self
        CodesigningCertsPopup.action = #selector(chooseSigningCertificate(_:))

        NewEntitlementsTextField = makeTextField(placeholder: "Optional custom entitlements plist path")
        browseEntitlementsButton = DSSecondaryButton(
            title: "Browse...",
            horizontalPadding: 12,
            controlHeight: 25,
            target: self,
            action: #selector(doBrowseEntitlements(_:))
        )
        browseEntitlementsButton.setContentHuggingPriority(.required, for: .horizontal)
        browseEntitlementsButton.setContentCompressionResistancePriority(.required, for: .horizontal)

        let entitlementsRow = NSView()
        entitlementsRow.translatesAutoresizingMaskIntoConstraints = false
        entitlementsRow.addSubview(NewEntitlementsTextField)
        entitlementsRow.addSubview(browseEntitlementsButton)
        NSLayoutConstraint.activate([
            NewEntitlementsTextField.leadingAnchor.constraint(equalTo: entitlementsRow.leadingAnchor),
            NewEntitlementsTextField.centerYAnchor.constraint(equalTo: browseEntitlementsButton.centerYAnchor),

            browseEntitlementsButton.leadingAnchor.constraint(equalTo: NewEntitlementsTextField.trailingAnchor, constant: 8),
            browseEntitlementsButton.trailingAnchor.constraint(equalTo: entitlementsRow.trailingAnchor),
            browseEntitlementsButton.topAnchor.constraint(equalTo: entitlementsRow.topAnchor),
            browseEntitlementsButton.bottomAnchor.constraint(equalTo: entitlementsRow.bottomAnchor)
        ])

        let contentStack = makeFullWidthVerticalStack(views: [
            sectionTitle,
            makeFormRow(title: "Source File", control: InputFileText),
            makeFormRow(title: "Profile", control: profileRow),
            makeFormRow(title: "Certificate", control: CodesigningCertsPopup),
            makeFormRow(title: "Entitlements", control: entitlementsRow)
        ], spacing: 12)

        card.addSubview(contentStack)
        NSLayoutConstraint.activate([
            contentStack.topAnchor.constraint(equalTo: card.topAnchor, constant: 20),
            contentStack.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 22),
            contentStack.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -22),
            contentStack.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -20)
        ])

        return card
    }

    private func buildCustomizationCard() -> NSView {
        let card = DSCardView()

        let sectionTitle = NSTextField(labelWithString: "Customization (Optional)")
        sectionTitle.font = DSFont.headlineMd
        sectionTitle.textColor = DSColor.onSurface
        sectionTitle.translatesAutoresizingMaskIntoConstraints = false

        NewApplicationIDTextField = makeTextField(placeholder: "Auto-filled from input file (editable)", font: DSFont.monoSm)
        appDisplayName = makeTextField(placeholder: "Optional home screen app name")
        appVersion = makeTextField(placeholder: "Build (CFBundleVersion)")
        appShortVersion = makeTextField(placeholder: "Short Version (e.g. 1.0.0)")

        let versionRow = NSView()
        versionRow.translatesAutoresizingMaskIntoConstraints = false
        versionRow.addSubview(appShortVersion)
        versionRow.addSubview(appVersion)
        NSLayoutConstraint.activate([
            appShortVersion.leadingAnchor.constraint(equalTo: versionRow.leadingAnchor),
            appShortVersion.topAnchor.constraint(equalTo: versionRow.topAnchor),
            appShortVersion.bottomAnchor.constraint(equalTo: versionRow.bottomAnchor),

            appVersion.leadingAnchor.constraint(equalTo: appShortVersion.trailingAnchor, constant: 10),
            appVersion.trailingAnchor.constraint(equalTo: versionRow.trailingAnchor),
            appVersion.topAnchor.constraint(equalTo: versionRow.topAnchor),
            appVersion.bottomAnchor.constraint(equalTo: versionRow.bottomAnchor),
            appVersion.widthAnchor.constraint(equalTo: appShortVersion.widthAnchor)
        ])

        noGetTaskAllowCheckbox = NSButton(checkboxWithTitle: "No get-task-allow", target: nil, action: nil)
        noGetTaskAllowCheckbox.font = DSFont.bodyMd
        noGetTaskAllowCheckbox.state = .on
        noGetTaskAllowCheckbox.toolTip = "Don't add get-task-allow entitlement, as it might break certain apps"

        ignorePluginsCheckbox = NSButton(checkboxWithTitle: "Ignore PlugIns folder", target: nil, action: nil)
        ignorePluginsCheckbox.font = DSFont.bodyMd
        ignorePluginsCheckbox.state = .off
        ignorePluginsCheckbox.toolTip = "Don't resign extension bundles as they might contain their own code signature"

        autoInstallCheckbox = NSButton(checkboxWithTitle: "Auto-install after signing", target: nil, action: nil)
        autoInstallCheckbox.font = DSFont.bodyMd
        autoInstallCheckbox.state = .off
        autoInstallCheckbox.toolTip = "Automatically install the signed IPA to the selected device in the top bar"

        let checkboxTopRow = NSStackView(views: [noGetTaskAllowCheckbox, ignorePluginsCheckbox])
        checkboxTopRow.orientation = .horizontal
        checkboxTopRow.distribution = .fill
        checkboxTopRow.spacing = 20

        let checkboxContainer = NSStackView(views: [checkboxTopRow, autoInstallCheckbox])
        checkboxContainer.orientation = .vertical
        checkboxContainer.alignment = .leading
        checkboxContainer.spacing = 8
        checkboxContainer.translatesAutoresizingMaskIntoConstraints = false

        let contentStack = makeFullWidthVerticalStack(views: [
            sectionTitle,
            makeFormRow(title: "Bundle ID", control: NewApplicationIDTextField),
            makeFormRow(title: "Display Name", control: appDisplayName),
            makeFormRow(title: "Version", control: versionRow),
            makeFormRow(title: "Options", control: checkboxContainer, alignTop: true)
        ], spacing: 12)

        card.addSubview(contentStack)
        NSLayoutConstraint.activate([
            contentStack.topAnchor.constraint(equalTo: card.topAnchor, constant: 20),
            contentStack.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 22),
            contentStack.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -22),
            contentStack.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -20)
        ])

        return card
    }

    //MARK: - UI Factories

    private func makeTextField(placeholder: String, font: NSFont = DSFont.bodyMd) -> NSTextField {
        let tf = NSTextField()
        tf.placeholderString = placeholder
        tf.font = font
        tf.textColor = DSColor.onSurface
        tf.lineBreakMode = .byTruncatingMiddle
        tf.usesSingleLineMode = true
        tf.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        tf.setContentHuggingPriority(.defaultLow, for: .horizontal)
        tf.translatesAutoresizingMaskIntoConstraints = false
        return tf
    }

    private func makeValueLabel(font: NSFont = DSFont.bodyMd, color: NSColor = DSColor.onSurface) -> NSTextField {
        let tf = NSTextField(labelWithString: "—")
        tf.font = font
        tf.textColor = color
        tf.isSelectable = true
        tf.lineBreakMode = .byTruncatingTail
        tf.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        tf.setContentHuggingPriority(.defaultLow, for: .horizontal)
        tf.translatesAutoresizingMaskIntoConstraints = false
        return tf
    }

    private func makeInfoRow(title: String, valueLabel: NSTextField) -> NSView {
        let row = NSView()
        row.translatesAutoresizingMaskIntoConstraints = false

        let titleLabel = NSTextField(labelWithString: title)
        titleLabel.font = DSFont.bodySm
        titleLabel.textColor = DSColor.onSurfaceVariant
        titleLabel.alignment = .right
        titleLabel.translatesAutoresizingMaskIntoConstraints = false

        valueLabel.translatesAutoresizingMaskIntoConstraints = false
        row.addSubview(titleLabel)
        row.addSubview(valueLabel)

        NSLayoutConstraint.activate([
            titleLabel.leadingAnchor.constraint(equalTo: row.leadingAnchor),
            titleLabel.firstBaselineAnchor.constraint(equalTo: valueLabel.firstBaselineAnchor),
            titleLabel.widthAnchor.constraint(equalToConstant: 92),

            valueLabel.leadingAnchor.constraint(equalTo: titleLabel.trailingAnchor, constant: 10),
            valueLabel.trailingAnchor.constraint(equalTo: row.trailingAnchor),
            valueLabel.topAnchor.constraint(equalTo: row.topAnchor),
            valueLabel.bottomAnchor.constraint(equalTo: row.bottomAnchor)
        ])
        return row
    }

    private func makeFormRow(title: String, control: NSView, alignTop: Bool = false) -> NSView {
        let row = NSView()
        row.translatesAutoresizingMaskIntoConstraints = false

        let titleLabel = NSTextField(labelWithString: title)
        titleLabel.font = DSFont.bodyMd
        titleLabel.textColor = DSColor.onSurfaceVariant
        titleLabel.alignment = .right
        titleLabel.translatesAutoresizingMaskIntoConstraints = false

        control.translatesAutoresizingMaskIntoConstraints = false
        row.addSubview(titleLabel)
        row.addSubview(control)

        let titleVerticalConstraint: NSLayoutConstraint
        if alignTop {
            titleVerticalConstraint = titleLabel.topAnchor.constraint(equalTo: control.topAnchor, constant: 1)
        } else {
            titleVerticalConstraint = titleLabel.centerYAnchor.constraint(equalTo: control.centerYAnchor)
        }

        NSLayoutConstraint.activate([
            titleLabel.leadingAnchor.constraint(equalTo: row.leadingAnchor),
            titleLabel.widthAnchor.constraint(equalToConstant: 108),
            titleVerticalConstraint,

            control.leadingAnchor.constraint(equalTo: titleLabel.trailingAnchor, constant: 12),
            control.trailingAnchor.constraint(equalTo: row.trailingAnchor),
            control.topAnchor.constraint(equalTo: row.topAnchor),
            control.bottomAnchor.constraint(equalTo: row.bottomAnchor)
        ])
        return row
    }

    private func makeFullWidthVerticalStack(views: [NSView], spacing: CGFloat) -> NSStackView {
        let stack = NSStackView()
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = spacing
        stack.translatesAutoresizingMaskIntoConstraints = false
        for view in views {
            view.translatesAutoresizingMaskIntoConstraints = false
            stack.addArrangedSubview(view)
            NSLayoutConstraint.activate([
                view.leadingAnchor.constraint(equalTo: stack.leadingAnchor),
                view.trailingAnchor.constraint(equalTo: stack.trailingAnchor)
            ])
        }
        return stack
    }

    private func makeHorizontalDivider() -> NSView {
        return DSDividerView()
    }

    //MARK: - Library Import, Filtering & Selection

    private func importFilesToLibrary(_ paths: [String]) {
        let validPaths = paths.filter { MainView.allowedFileTypes.contains($0.pathExtension.lowercased()) }
        guard !validPaths.isEmpty else { return }

        setStatus("Inspecting \(validPaths.count) file\(validPaths.count == 1 ? "" : "s")...")
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self = self else { return }
            var lastID: UUID?
            for path in validPaths {
                let existingID = self.libraryStore.existingID(forPath: path)
                let inspected = IPAInspector.inspect(
                    path: path,
                    iconCacheDir: self.libraryStore.iconCacheDirectory,
                    existingID: existingID
                )
                DispatchQueue.main.sync {
                    let saved = self.libraryStore.upsert(inspected)
                    lastID = saved.id
                }
            }
            DispatchQueue.main.async {
                self.reloadLibraryData(selectingID: lastID)
                if let item = self.selectedLibraryItem {
                    self.setStatus("Loaded \(item.displayName) (\(item.signingStatus.displayTitle))")
                }
            }
        }
    }

    private func reloadLibraryData(selectingID: UUID? = nil) {
        let query = librarySearchQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        filteredLibraryItems = libraryStore.items.filter { item in
            switch libraryFilterIndex {
            case 1:
                if item.signingStatus != .signed { return false }
            case 2:
                if item.signingStatus == .signed { return false }
            default:
                break
            }
            if query.isEmpty { return true }
            let nameMatch = item.displayName.lowercased().contains(query)
            let bundleMatch = item.bundleID?.lowercased().contains(query) ?? false
            let fileMatch = item.filePath.lastPathComponent.lowercased().contains(query)
            return nameMatch || bundleMatch || fileMatch
        }

        libraryCountLabel?.stringValue = "\(filteredLibraryItems.count) item\(filteredLibraryItems.count == 1 ? "" : "s")"
        libraryEmptyStateView?.isHidden = !libraryStore.items.isEmpty
        libraryTableView?.reloadData()

        let targetID = selectingID ?? selectedLibraryItem?.id
        var selectedIndex: Int?
        if let targetID = targetID,
           let rowIndex = filteredLibraryItems.firstIndex(where: { $0.id == targetID }) {
            selectedIndex = rowIndex
            libraryTableView.selectRowIndexes(IndexSet(integer: rowIndex), byExtendingSelection: false)
            selectLibraryItem(filteredLibraryItems[rowIndex])
        } else if let first = filteredLibraryItems.first {
            selectedIndex = 0
            libraryTableView.selectRowIndexes(IndexSet(integer: 0), byExtendingSelection: false)
            selectLibraryItem(first)
        } else {
            libraryTableView.deselectAll(nil)
            selectLibraryItem(nil, clearInputField: false)
        }
        for row in 0..<filteredLibraryItems.count {
            if let cell = libraryTableView.view(atColumn: 0, row: row, makeIfNecessary: false) as? IPALibraryCellView {
                cell.setSelected(row == selectedIndex)
            }
        }
    }

    private func selectLibraryItem(_ item: IPALibraryItem?, clearInputField: Bool = true) {
        selectedLibraryItem = item
        guard let item = item else {
            overviewCardView?.isHidden = true
            detailEmptyStateView?.isHidden = false
            if clearInputField {
                InputFileText?.stringValue = ""
            }
            updateInstallButtonState()
            return
        }

        detailEmptyStateView?.isHidden = true
        overviewCardView?.isHidden = false
        InputFileText?.stringValue = item.filePath
        detectedInputBundleID = item.bundleID
        if let bundleID = item.bundleID, NewApplicationIDTextField.isEnabled {
            let currentField = NewApplicationIDTextField.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
            if currentField.isEmpty || currentField == lastAutoFilledBundleID {
                NewApplicationIDTextField.stringValue = bundleID
                lastAutoFilledBundleID = bundleID
            }
        }

        updateDetailCard(for: item)
        updateInstallButtonState()
    }

    private func updateDetailCard(for item: IPALibraryItem) {
        detailIconView.image = libraryStore.iconImage(for: item)
        detailTitleLabel.stringValue = item.displayName
        detailStatusBadge.configure(
            text: item.signingStatus.displayTitle,
            backgroundColor: item.signingStatus.badgeBackgroundColor,
            dotColor: item.signingStatus.badgeDotColor,
            textColor: item.signingStatus.badgeTextColor
        )

        let bundleText = item.bundleID ?? "Unknown Bundle ID"
        detailSubtitleLabel.stringValue = "\(bundleText) · v\(item.versionSummary) · \(item.formattedFileSize)"

        infoBundleIDValue.stringValue = item.bundleID ?? "—"
        infoVersionValue.stringValue = item.versionSummary
        infoMinOSValue.stringValue = item.minOSVersion.map { "iOS \($0)" } ?? "—"
        infoFileSizeValue.stringValue = item.formattedFileSize

        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        switch item.signingStatus {
        case .signed:
            var parts: [String] = ["Signed"]
            if let team = item.signingTeamID { parts.append("Team \(team)") }
            if let exp = item.signingExpirationDate { parts.append("exp \(formatter.string(from: exp))") }
            infoSigningValue.stringValue = parts.joined(separator: " · ")
            infoSigningValue.textColor = DSColor.success
        case .expired:
            if let exp = item.signingExpirationDate {
                infoSigningValue.stringValue = "Expired (\(formatter.string(from: exp)))"
            } else {
                infoSigningValue.stringValue = "Expired"
            }
            infoSigningValue.textColor = DSColor.warning
        case .unsigned:
            infoSigningValue.stringValue = "Unsigned"
            infoSigningValue.textColor = DSColor.onSurfaceVariant
        }

        infoProfileValue.stringValue = item.signingProfileName ?? "None"
        infoComponentsValue.stringValue = "\(item.frameworkCount) Framework\(item.frameworkCount == 1 ? "" : "s") · \(item.pluginCount) PlugIn\(item.pluginCount == 1 ? "" : "s")"
        infoPathValue.stringValue = item.fileExists ? item.filePath : "\(item.filePath) (Missing)"
        infoPathValue.textColor = item.fileExists ? DSColor.onSurfaceVariant : DSColor.error
    }

    private func updateInstallButtonState() {
        guard let button = InstallButton else { return }
        let device = selectedInstallDevice()
        let item = selectedLibraryItem

        if !isControlsEnabled {
            button.isEnabled = false
            return
        }

        if let item = item {
            button.isEnabled = (device != nil && item.fileExists)
            if device == nil {
                button.toolTip = "Select a target iOS device in the top bar first"
            } else if !item.fileExists {
                button.toolTip = "File not found on disk"
            } else if item.signingStatus != .signed {
                button.toolTip = "This IPA is \(item.signingStatus.displayTitle.lowercased()). Sign it first, or click to attempt install anyway."
            } else {
                button.toolTip = "Install \(item.displayName) to \(device!.name)"
            }
        } else {
            let hasFallbackFile = (outputFile != nil && fileManager.fileExists(atPath: outputFile!))
            button.isEnabled = (device != nil && hasFallbackFile)
        }
    }

    @objc private func doRevealSelectedItem(_ sender: AnyObject) {
        guard let item = selectedLibraryItem, fileManager.fileExists(atPath: item.filePath) else { return }
        NSWorkspace.shared.activateFileViewerSelecting([URL(fileURLWithPath: item.filePath)])
    }

    @objc private func doRefreshSelectedItem(_ sender: AnyObject) {
        guard let item = selectedLibraryItem else { return }
        refreshLibraryItem(item)
    }

    @objc private func doRemoveSelectedItem(_ sender: AnyObject) {
        guard let item = selectedLibraryItem else { return }
        libraryStore.remove(id: item.id)
        reloadLibraryData()
    }

    private func refreshLibraryItem(_ item: IPALibraryItem) {
        setStatus("Refreshing \(item.displayName)...")
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self = self else { return }
            let refreshed = IPAInspector.inspect(
                path: item.filePath,
                iconCacheDir: self.libraryStore.iconCacheDirectory,
                existingID: item.id
            )
            DispatchQueue.main.async {
                let saved = self.libraryStore.upsert(refreshed)
                self.reloadLibraryData(selectingID: saved.id)
                self.setStatus("Refreshed \(saved.displayName) (\(saved.signingStatus.displayTitle))")
            }
        }
    }

    private func clickedOrSelectedItem() -> IPALibraryItem? {
        let clickedRow = libraryTableView.clickedRow
        if clickedRow >= 0 && clickedRow < filteredLibraryItems.count {
            return filteredLibraryItems[clickedRow]
        }
        return selectedLibraryItem
    }

    @objc private func contextInstallItem(_ sender: AnyObject) {
        guard let item = clickedOrSelectedItem() else { return }
        if let idx = filteredLibraryItems.firstIndex(where: { $0.id == item.id }) {
            libraryTableView.selectRowIndexes(IndexSet(integer: idx), byExtendingSelection: false)
            selectLibraryItem(item)
        }
        doInstallToDevice(sender)
    }

    @objc private func contextRevealItem(_ sender: AnyObject) {
        guard let item = clickedOrSelectedItem(), fileManager.fileExists(atPath: item.filePath) else { return }
        NSWorkspace.shared.activateFileViewerSelecting([URL(fileURLWithPath: item.filePath)])
    }

    @objc private func contextRefreshItem(_ sender: AnyObject) {
        guard let item = clickedOrSelectedItem() else { return }
        refreshLibraryItem(item)
    }

    @objc private func contextRemoveItem(_ sender: AnyObject) {
        guard let item = clickedOrSelectedItem() else { return }
        libraryStore.remove(id: item.id)
        reloadLibraryData()
    }

    //MARK: - NSTableViewDataSource & NSTableViewDelegate

    func numberOfRows(in tableView: NSTableView) -> Int {
        return filteredLibraryItems.count
    }

    func tableView(_ tableView: NSTableView, viewFor tableColumn: NSTableColumn?, row: Int) -> NSView? {
        guard row >= 0 && row < filteredLibraryItems.count else { return nil }
        let item = filteredLibraryItems[row]
        let identifier = NSUserInterfaceItemIdentifier("IPALibraryCell")
        let cell = (tableView.makeView(withIdentifier: identifier, owner: self) as? IPALibraryCellView) ?? {
            let v = IPALibraryCellView()
            v.identifier = identifier
            return v
        }()
        let isSelected = (tableView.selectedRow == row) || (selectedLibraryItem?.id == item.id)
        cell.configure(with: item, icon: libraryStore.iconImage(for: item), isSelected: isSelected)
        return cell
    }

    func tableViewSelectionDidChange(_ notification: Notification) {
        let selectedRow = libraryTableView.selectedRow
        for row in 0..<filteredLibraryItems.count {
            if let cell = libraryTableView.view(atColumn: 0, row: row, makeIfNecessary: false) as? IPALibraryCellView {
                cell.setSelected(row == selectedRow)
            }
        }
        if selectedRow >= 0 && selectedRow < filteredLibraryItems.count {
            selectLibraryItem(filteredLibraryItems[selectedRow])
        }
    }

    //MARK: - NSSplitViewDelegate

    func splitView(_ splitView: NSSplitView, constrainMinCoordinate proposedMinimumPosition: CGFloat, ofSubviewAt dividerIndex: Int) -> CGFloat {
        return 265
    }

    func splitView(_ splitView: NSSplitView, constrainMaxCoordinate proposedMaximumPosition: CGFloat, ofSubviewAt dividerIndex: Int) -> CGFloat {
        return max(340, splitView.bounds.width * 0.45)
    }

}


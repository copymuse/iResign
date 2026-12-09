import Cocoa

enum DSColor {
    static func dynamic(light: String, dark: String, alpha: CGFloat = 1.0) -> NSColor {
        let lightColor = hex(light, alpha: alpha)
        let darkColor = hex(dark, alpha: alpha)
        if #available(macOS 10.15, *) {
            return NSColor(name: nil) { appearance in
                let match = appearance.bestMatch(from: [.darkAqua, .aqua])
                return match == .darkAqua ? darkColor : lightColor
            }
        }
        return lightColor
    }

    static func hex(_ hex: String, alpha: CGFloat = 1.0) -> NSColor {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&int)
        let r = CGFloat((int >> 16) & 0xFF) / 255.0
        let g = CGFloat((int >> 8) & 0xFF) / 255.0
        let b = CGFloat(int & 0xFF) / 255.0
        return NSColor(srgbRed: r, green: g, blue: b, alpha: alpha)
    }

    static let primary = dynamic(light: "#004FBD", dark: "#B1C5FF")
    static let primaryContainer = hex("#0066EE")
    static let onPrimaryContainer = hex("#F0F2FF")

    static let success = dynamic(light: "#137333", dark: "#34D399")
    static let successContainer = dynamic(light: "#E6F4EA", dark: "#113825")
    static let onSuccessContainer = dynamic(light: "#0D652D", dark: "#6EE7B7")

    static let warning = dynamic(light: "#C24403", dark: "#FFB59A")
    static let warningContainer = dynamic(light: "#FFEFEA", dark: "#4A1E0A")
    static let onWarningContainer = dynamic(light: "#9A3300", dark: "#FFD5C4")

    static let error = dynamic(light: "#BA1A1A", dark: "#FFB4AB")
    static let errorContainer = dynamic(light: "#FFDAD6", dark: "#93000A")
    static let onErrorContainer = dynamic(light: "#93000A", dark: "#FFDAD6")

    static let surface = dynamic(light: "#FAF8FF", dark: "#10131B")
    static let surfaceContainerLowest = dynamic(light: "#FFFFFF", dark: "#151822")
    static let surfaceContainerLow = dynamic(light: "#F2F3FE", dark: "#191B23")
    static let surfaceContainer = dynamic(light: "#ECEDF9", dark: "#1D1F28")
    static let surfaceContainerHigh = dynamic(light: "#E6E7F3", dark: "#272A32")
    static let surfaceVariant = dynamic(light: "#DEE2F4", dark: "#424655")

    static let onSurface = dynamic(light: "#191B23", dark: "#E1E2ED")
    static let onSurfaceVariant = dynamic(light: "#424655", dark: "#C2C6D7")
    static let outline = dynamic(light: "#727786", dark: "#8C90A0")
    static let outlineVariant = dynamic(light: "#C2C6D7", dark: "#424655")

    static let sidebarCardSelected = dynamic(light: "#FFFFFF", dark: "#242836")
    static let sidebarCardHover = dynamic(light: "#FFFFFF", dark: "#1F2330", alpha: 0.85)
}

enum DSFont {
    static let headlineLg = NSFont.systemFont(ofSize: 22, weight: .semibold)
    static let headlineMd = NSFont.systemFont(ofSize: 16, weight: .semibold)
    static let titleMd = NSFont.systemFont(ofSize: 14, weight: .semibold)
    static let bodyMd = NSFont.systemFont(ofSize: 13, weight: .regular)
    static let bodySm = NSFont.systemFont(ofSize: 12, weight: .regular)
    static let labelLg = NSFont.systemFont(ofSize: 13, weight: .medium)
    static let labelSm = NSFont.systemFont(ofSize: 12, weight: .medium)
    static let monoSm: NSFont = {
        if #available(macOS 10.15, *) {
            return NSFont.monospacedSystemFont(ofSize: 12, weight: .regular)
        }
        return NSFont(name: "Menlo", size: 12) ?? NSFont.systemFont(ofSize: 12)
    }()
}

final class DSBackgroundView: NSView {
    var backgroundColor: NSColor {
        didSet { applyColors() }
    }

    init(backgroundColor: NSColor) {
        self.backgroundColor = backgroundColor
        super.init(frame: .zero)
        wantsLayer = true
        translatesAutoresizingMaskIntoConstraints = false
        applyColors()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        applyColors()
    }

    private func applyColors() {
        effectiveAppearance.performAsCurrentDrawingAppearance {
            layer?.backgroundColor = backgroundColor.cgColor
        }
    }
}

final class DSDividerView: NSView {
    private let thickness: CGFloat
    private let isVerticalDivider: Bool

    init(vertical: Bool = false, thickness: CGFloat = 1) {
        self.isVerticalDivider = vertical
        self.thickness = thickness
        super.init(frame: .zero)
        wantsLayer = true
        translatesAutoresizingMaskIntoConstraints = false
        if vertical {
            widthAnchor.constraint(equalToConstant: thickness).isActive = true
        } else {
            heightAnchor.constraint(equalToConstant: thickness).isActive = true
        }
        applyColors()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        applyColors()
    }

    private func applyColors() {
        effectiveAppearance.performAsCurrentDrawingAppearance {
            layer?.backgroundColor = DSColor.outlineVariant.withAlphaComponent(0.6).cgColor
        }
    }
}

final class DSCardView: NSView {
    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        setup()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setup()
    }

    private func setup() {
        wantsLayer = true
        translatesAutoresizingMaskIntoConstraints = false
        applyColors()
    }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        applyColors()
    }

    private func applyColors() {
        effectiveAppearance.performAsCurrentDrawingAppearance {
            layer?.cornerRadius = 12
            layer?.borderWidth = 1
            layer?.backgroundColor = DSColor.surfaceContainerLowest.cgColor
            layer?.borderColor = DSColor.outlineVariant.withAlphaComponent(0.6).cgColor
            layer?.shadowColor = NSColor.black.cgColor
            layer?.shadowOpacity = 0.04
            layer?.shadowRadius = 6
            layer?.shadowOffset = NSSize(width: 0, height: -1)
        }
    }
}

final class DSStatusBadgeView: NSView {
    private let dotView = NSView()
    private let label = NSTextField(labelWithString: "")
    private var bgColor: NSColor = DSColor.surfaceVariant
    private var dotColor: NSColor = DSColor.outline
    private var textColor: NSColor = DSColor.onSurfaceVariant

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        setup()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setup()
    }

    private func setup() {
        wantsLayer = true
        translatesAutoresizingMaskIntoConstraints = false

        dotView.wantsLayer = true
        dotView.translatesAutoresizingMaskIntoConstraints = false

        label.font = DSFont.labelSm
        label.alignment = .center
        label.translatesAutoresizingMaskIntoConstraints = false

        addSubview(dotView)
        addSubview(label)

        NSLayoutConstraint.activate([
            heightAnchor.constraint(greaterThanOrEqualToConstant: 22),

            dotView.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 8),
            dotView.centerYAnchor.constraint(equalTo: centerYAnchor),
            dotView.widthAnchor.constraint(equalToConstant: 6),
            dotView.heightAnchor.constraint(equalToConstant: 6),

            label.leadingAnchor.constraint(equalTo: dotView.trailingAnchor, constant: 5),
            label.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -8),
            label.topAnchor.constraint(equalTo: topAnchor, constant: 3),
            label.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -3)
        ])
        applyColors()
    }

    func configure(text: String, backgroundColor: NSColor, dotColor: NSColor, textColor: NSColor) {
        self.bgColor = backgroundColor
        self.dotColor = dotColor
        self.textColor = textColor
        label.stringValue = text
        applyColors()
    }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        applyColors()
    }

    private func applyColors() {
        effectiveAppearance.performAsCurrentDrawingAppearance {
            layer?.cornerRadius = 11
            layer?.backgroundColor = bgColor.cgColor
            dotView.layer?.cornerRadius = 3
            dotView.layer?.backgroundColor = dotColor.cgColor
            label.textColor = textColor
        }
    }
}

final class DSSecondaryButton: NSButton {
    private var isHovered = false
    private let baseTitle: String?
    private let symbolName: String?
    private let symbolTint: NSColor?
    private let isDestructive: Bool
    private let usesLowSurface: Bool
    private let horizontalPadding: CGFloat
    private let controlHeight: CGFloat

    init(
        title: String? = nil,
        symbolName: String? = nil,
        symbolTint: NSColor? = nil,
        isDestructive: Bool = false,
        usesLowSurface: Bool = false,
        horizontalPadding: CGFloat = 12,
        controlHeight: CGFloat = 30,
        target: AnyObject,
        action: Selector
    ) {
        self.baseTitle = title
        self.symbolName = symbolName
        self.symbolTint = symbolTint
        self.isDestructive = isDestructive
        self.usesLowSurface = usesLowSurface
        self.horizontalPadding = horizontalPadding
        self.controlHeight = controlHeight
        super.init(frame: .zero)
        self.target = target
        self.action = action
        isBordered = false
        wantsLayer = true
        translatesAutoresizingMaskIntoConstraints = false
        setButtonType(.momentaryPushIn)
        setContentHuggingPriority(.required, for: .horizontal)
        setContentCompressionResistancePriority(.required, for: .horizontal)

        if let symbolName = symbolName, #available(macOS 11.0, *),
           let symbol = NSImage(systemSymbolName: symbolName, accessibilityDescription: title ?? symbolName) {
            let pointSize: CGFloat = controlHeight <= 26 ? 12 : 13
            let config = NSImage.SymbolConfiguration(pointSize: pointSize, weight: .medium)
            image = symbol.withSymbolConfiguration(config) ?? symbol
            if title == nil {
                imagePosition = .imageOnly
            } else {
                imagePosition = .imageLeading
                imageHugsTitle = true
            }
        }
        if title == nil {
            widthAnchor.constraint(equalToConstant: controlHeight).isActive = true
        }
        heightAnchor.constraint(equalToConstant: controlHeight).isActive = true
        applyAppearance()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override var alignmentRectInsets: NSEdgeInsets {
        return NSEdgeInsetsZero
    }

    override var intrinsicContentSize: NSSize {
        var size = super.intrinsicContentSize
        if baseTitle != nil {
            size.width += horizontalPadding * 2
            size.height = controlHeight
        } else {
            size.width = controlHeight
            size.height = controlHeight
        }
        return size
    }

    override var isHighlighted: Bool {
        didSet { applyAppearance() }
    }

    override var isEnabled: Bool {
        didSet { applyAppearance() }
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
        applyAppearance()
    }

    override func mouseExited(with event: NSEvent) {
        isHovered = false
        applyAppearance()
    }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        applyAppearance()
    }

    private func applyAppearance() {
        effectiveAppearance.performAsCurrentDrawingAppearance {
            layer?.cornerRadius = controlHeight <= 26 ? 6 : 8
            layer?.borderWidth = 1

            let bg: NSColor
            let border: NSColor
            let fg: NSColor
            let iconColor: NSColor

            if !isEnabled {
                bg = DSColor.surfaceContainerHigh
                border = DSColor.outlineVariant.withAlphaComponent(0.35)
                fg = DSColor.onSurfaceVariant.withAlphaComponent(0.55)
                iconColor = fg
            } else if isDestructive && (isHovered || isHighlighted) {
                bg = DSColor.errorContainer
                border = DSColor.error.withAlphaComponent(0.4)
                fg = DSColor.onErrorContainer
                iconColor = fg
            } else if isHighlighted {
                bg = DSColor.surfaceContainer
                border = DSColor.outlineVariant
                fg = DSColor.onSurface
                iconColor = symbolTint ?? DSColor.onSurface
            } else if isHovered {
                bg = usesLowSurface ? DSColor.surfaceContainer : DSColor.surfaceContainerLow
                border = DSColor.outlineVariant
                fg = DSColor.onSurface
                iconColor = symbolTint ?? DSColor.onSurface
            } else {
                bg = usesLowSurface ? DSColor.surfaceContainerLow : DSColor.surfaceContainerLowest
                border = DSColor.outlineVariant.withAlphaComponent(0.85)
                fg = DSColor.onSurface
                iconColor = symbolTint ?? DSColor.onSurfaceVariant
            }

            layer?.backgroundColor = bg.cgColor
            layer?.borderColor = border.cgColor

            if let text = baseTitle {
                attributedTitle = NSAttributedString(
                    string: text,
                    attributes: [
                        .font: DSFont.labelLg,
                        .foregroundColor: fg
                    ]
                )
            } else {
                title = ""
            }
            if #available(macOS 11.0, *) {
                contentTintColor = iconColor
            }
        }
    }
}

final class DSSegmentedFilterView: NSView {
    private var buttons: [NSButton] = []
    private let labels: [String]

    var selectedSegment: Int = 0 {
        didSet { updateSegmentAppearance() }
    }

    var isEnabled: Bool = true {
        didSet {
            for btn in buttons { btn.isEnabled = isEnabled }
            alphaValue = isEnabled ? 1.0 : 0.6
        }
    }

    var onSelectionChanged: ((Int) -> Void)?

    init(labels: [String]) {
        self.labels = labels
        super.init(frame: .zero)
        setup()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func setup() {
        wantsLayer = true
        translatesAutoresizingMaskIntoConstraints = false

        let stack = NSStackView()
        stack.orientation = .horizontal
        stack.distribution = .fillEqually
        stack.spacing = 2
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)

        for (idx, title) in labels.enumerated() {
            let btn = NSButton(title: title, target: self, action: #selector(segmentClicked(_:)))
            btn.tag = idx
            btn.isBordered = false
            btn.wantsLayer = true
            btn.translatesAutoresizingMaskIntoConstraints = false
            btn.heightAnchor.constraint(equalToConstant: 26).isActive = true
            buttons.append(btn)
            stack.addArrangedSubview(btn)
        }

        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: topAnchor, constant: 2),
            stack.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -2),
            stack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 2),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -2)
        ])

        updateSegmentAppearance()
    }

    @objc private func segmentClicked(_ sender: NSButton) {
        guard sender.tag != selectedSegment else { return }
        selectedSegment = sender.tag
        onSelectionChanged?(selectedSegment)
    }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        updateSegmentAppearance()
    }

    private func updateSegmentAppearance() {
        effectiveAppearance.performAsCurrentDrawingAppearance {
            layer?.cornerRadius = 8
            layer?.borderWidth = 1
            layer?.backgroundColor = DSColor.surfaceContainerHigh.cgColor
            layer?.borderColor = DSColor.outlineVariant.withAlphaComponent(0.5).cgColor

            for (idx, btn) in buttons.enumerated() {
                let isSelected = (idx == selectedSegment)
                btn.layer?.cornerRadius = 6
                if isSelected {
                    btn.layer?.backgroundColor = DSColor.primaryContainer.cgColor
                    btn.attributedTitle = NSAttributedString(
                        string: labels[idx],
                        attributes: [
                            .font: DSFont.labelSm,
                            .foregroundColor: DSColor.onPrimaryContainer
                        ]
                    )
                } else {
                    btn.layer?.backgroundColor = NSColor.clear.cgColor
                    btn.attributedTitle = NSAttributedString(
                        string: labels[idx],
                        attributes: [
                            .font: DSFont.labelSm,
                            .foregroundColor: DSColor.onSurfaceVariant
                        ]
                    )
                }
            }
        }
    }
}

final class DSPrimaryButton: NSButton {
    private var isHovered = false
    private let baseTitle: String

    init(title: String, symbolName: String, target: AnyObject, action: Selector) {
        self.baseTitle = title
        super.init(frame: .zero)
        self.target = target
        self.action = action
        isBordered = false
        wantsLayer = true
        translatesAutoresizingMaskIntoConstraints = false
        if #available(macOS 11.0, *),
           let symbol = NSImage(systemSymbolName: symbolName, accessibilityDescription: title) {
            let config = NSImage.SymbolConfiguration(pointSize: 15, weight: .semibold)
            image = symbol.withSymbolConfiguration(config) ?? symbol
            imagePosition = .imageLeading
            imageHugsTitle = true
        }
        heightAnchor.constraint(equalToConstant: 42).isActive = true
        updateAppearance()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override var alignmentRectInsets: NSEdgeInsets {
        return NSEdgeInsetsZero
    }

    override var isHighlighted: Bool {
        didSet { updateAppearance() }
    }

    override var isEnabled: Bool {
        didSet { updateAppearance() }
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
        updateAppearance()
    }

    override func mouseExited(with event: NSEvent) {
        isHovered = false
        updateAppearance()
    }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        updateAppearance()
    }

    private func updateAppearance() {
        effectiveAppearance.performAsCurrentDrawingAppearance {
            layer?.cornerRadius = 12

            let bgColor: NSColor
            if !isEnabled {
                bgColor = DSColor.primaryContainer.withAlphaComponent(0.4)
            } else if isHighlighted {
                bgColor = DSColor.hex("#003FA0")
            } else if isHovered {
                bgColor = DSColor.hex("#004FBD")
            } else {
                bgColor = DSColor.primaryContainer
            }
            layer?.backgroundColor = bgColor.cgColor
            layer?.shadowColor = DSColor.primaryContainer.cgColor
            layer?.shadowOpacity = isEnabled ? 0.22 : 0.0
            layer?.shadowRadius = 8
            layer?.shadowOffset = NSSize(width: 0, height: -2)

            let textColor = isEnabled ? DSColor.onPrimaryContainer : DSColor.onPrimaryContainer.withAlphaComponent(0.7)
            attributedTitle = NSAttributedString(
                string: baseTitle,
                attributes: [
                    .font: DSFont.labelLg,
                    .foregroundColor: textColor
                ]
            )
            if #available(macOS 11.0, *) {
                contentTintColor = textColor
            }
        }
    }
}

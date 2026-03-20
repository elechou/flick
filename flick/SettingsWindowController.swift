import AppKit

final class SettingsWindowController: NSWindowController, NSWindowDelegate {

    private let statusLabel = NSTextField(labelWithString: "")
    private let itemsStack = NSStackView()

    convenience init() {
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 360, height: 200),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        window.title = "flick"
        window.isMovableByWindowBackground = true
        self.init(window: window)
        window.delegate = self
        setupUI()
        refreshContent()
        sizeWindowToFit()
        window.center()
    }

    // MARK: - UI Setup

    private func setupUI() {
        guard let contentView = window?.contentView else { return }

        let rootStack = NSStackView()
        rootStack.orientation = .vertical
        rootStack.alignment = .leading
        rootStack.spacing = 16
        rootStack.translatesAutoresizingMaskIntoConstraints = false
        rootStack.edgeInsets = NSEdgeInsets(top: 20, left: 24, bottom: 20, right: 24)

        // Extension status
        let statusRow = NSStackView()
        statusRow.orientation = .horizontal
        statusRow.spacing = 8
        let extensionLabel = NSTextField(labelWithString: "Extension")
        extensionLabel.font = .systemFont(ofSize: 13, weight: .medium)
        extensionLabel.textColor = .secondaryLabelColor
        statusLabel.font = .systemFont(ofSize: 13)
        statusRow.addArrangedSubview(extensionLabel)
        statusRow.addArrangedSubview(statusLabel)
        rootStack.addArrangedSubview(statusRow)

        // Separator
        rootStack.addArrangedSubview(makeSeparator())

        // Menu items header
        let menuHeader = NSTextField(labelWithString: "Menu Items")
        menuHeader.font = .systemFont(ofSize: 13, weight: .medium)
        menuHeader.textColor = .secondaryLabelColor
        rootStack.addArrangedSubview(menuHeader)

        // Menu items list
        itemsStack.orientation = .vertical
        itemsStack.alignment = .leading
        itemsStack.spacing = 6
        rootStack.addArrangedSubview(itemsStack)

        // Separator
        rootStack.addArrangedSubview(makeSeparator())

        // Buttons
        let buttonRow = NSStackView()
        buttonRow.orientation = .horizontal
        buttonRow.spacing = 8
        let openConfigButton = NSButton(title: "Open Folder", target: self, action: #selector(openConfig))
        openConfigButton.bezelStyle = .push
        let reloadButton = NSButton(title: "Reload", target: self, action: #selector(reload))
        reloadButton.bezelStyle = .push
        let spacer = NSView()
        spacer.setContentHuggingPriority(.defaultLow, for: .horizontal)
        buttonRow.addArrangedSubview(openConfigButton)
        buttonRow.addArrangedSubview(spacer)
        buttonRow.addArrangedSubview(reloadButton)
        rootStack.addArrangedSubview(buttonRow)

        contentView.addSubview(rootStack)
        NSLayoutConstraint.activate([
            rootStack.topAnchor.constraint(equalTo: contentView.topAnchor),
            rootStack.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            rootStack.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            rootStack.bottomAnchor.constraint(equalTo: contentView.bottomAnchor),
            rootStack.widthAnchor.constraint(greaterThanOrEqualToConstant: 360),
            buttonRow.widthAnchor.constraint(equalTo: rootStack.widthAnchor, constant: -48),
        ])
    }

    // MARK: - Content

    private func refreshContent() {
        // Extension status
        let active = checkExtensionStatus()
        if active {
            statusLabel.stringValue = "● Active"
            statusLabel.textColor = .systemGreen
        } else {
            statusLabel.stringValue = "○ Inactive"
            statusLabel.textColor = .secondaryLabelColor
        }

        // Menu items
        itemsStack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        let items = ConfigParser.parse()
        if items.isEmpty {
            let emptyLabel = NSTextField(labelWithString: "No items configured")
            emptyLabel.textColor = .tertiaryLabelColor
            emptyLabel.font = .systemFont(ofSize: 12)
            itemsStack.addArrangedSubview(emptyLabel)
        } else {
            for item in items {
                let row = NSStackView()
                row.orientation = .horizontal
                row.spacing = 8

                let icon = NSImageView()
                if let iconPath = item.icon ?? item.app {
                    icon.image = NSWorkspace.shared.icon(forFile: iconPath)
                }
                icon.translatesAutoresizingMaskIntoConstraints = false
                NSLayoutConstraint.activate([
                    icon.widthAnchor.constraint(equalToConstant: 20),
                    icon.heightAnchor.constraint(equalToConstant: 20),
                ])

                let label = NSTextField(labelWithString: item.name)
                label.font = .systemFont(ofSize: 13)

                row.addArrangedSubview(icon)
                row.addArrangedSubview(label)
                itemsStack.addArrangedSubview(row)
            }
        }
    }

    // MARK: - Actions

    @objc private func openConfig() {
        NSWorkspace.shared.open(ConfigParser.configDirectory)
    }

    @objc private func reload() {
        DistributedNotificationCenter.default().postNotificationName(
            .init("com.elechou.flick.reloadConfig"),
            object: nil,
            userInfo: nil,
            deliverImmediately: true
        )
        refreshContent()
        sizeWindowToFit()
    }

    // MARK: - Helpers

    private func sizeWindowToFit() {
        guard let contentView = window?.contentView else { return }
        contentView.layoutSubtreeIfNeeded()
        let fittingSize = contentView.fittingSize
        window?.setContentSize(fittingSize)
    }

    private func checkExtensionStatus() -> Bool {
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/usr/bin/pluginkit")
        task.arguments = ["-m", "-i", "com.elechou.flick.flickFinder"]
        let pipe = Pipe()
        task.standardOutput = pipe
        task.standardError = FileHandle.nullDevice
        try? task.run()
        task.waitUntilExit()
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        let output = String(data: data, encoding: .utf8) ?? ""
        return !output.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private func makeSeparator() -> NSBox {
        let separator = NSBox()
        separator.boxType = .separator
        return separator
    }
}

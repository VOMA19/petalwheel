import AppKit
import UniformTypeIdentifiers

/// The "Actions" wheel: Float, AirDrop, Blip, Share…, Copy, Copy Path, Base64, Move To…, Terminal, VS Code.
@MainActor
final class ActionPerformer {
    func perform(_ action: FileAction, urls: [URL]) {
        switch action {
        case .float:
            FloatShelfController.shared.add(urls)
        case .airDrop:
            guard let service = NSSharingService(named: .sendViaAirDrop), service.canPerform(withItems: urls) else {
                return fail("AirDrop", L("AirDrop isn't available on this Mac right now."))
            }
            NSApp.activate(ignoringOtherApps: true)
            service.perform(withItems: urls)
        case .copy:
            let pb = NSPasteboard.general
            pb.clearContents()
            pb.writeObjects(urls as [NSURL])
            confirm(L("Copied %@", count(urls)))
        case .copyPath:
            let pb = NSPasteboard.general
            pb.clearContents()
            pb.setString(urls.map(\.path).joined(separator: "\n"), forType: .string)
            confirm(urls.count == 1 ? L("Copied path") : Lp("Copied %d paths", urls.count))
        case .move:
            move(urls)
        case .openTerminal:
            openTerminal(urls)
        case .sendBlip:
            sendWithBlip(urls)
        case .shareSheet:
            SharePickerAnchor.show(urls)
        case .copyBase64:
            copyBase64(urls)
        case .openVSCode:
            guard let app = NSWorkspace.shared.urlForApplication(withBundleIdentifier: FileAction.vsCodeBundleID) else {
                return fail(L("VS Code"), L("%@ isn't installed.", "Visual Studio Code"))
            }
            open(urls, with: app, name: L("VS Code"))
        }
    }

    /// Blip's Share Extension when it takes these items (it only declares public.data, so folders usually
    /// fall through); otherwise hand the files and folders to Blip.app itself.
    private func sendWithBlip(_ urls: [URL]) {
        let title = L("Send with Blip")
        if let service = NSSharingService(named: NSSharingService.Name(FileAction.blipShareExtensionID)),
           service.canPerform(withItems: urls) {
            NSApp.activate(ignoringOtherApps: true)
            service.perform(withItems: urls)
            return
        }
        guard let app = NSWorkspace.shared.urlForApplication(withBundleIdentifier: FileAction.blipBundleID) else {
            return fail(title, L("%@ isn't installed.", "Blip"))
        }
        open(urls, with: app, name: title)
    }

    private func copyBase64(_ urls: [URL]) {
        let title = L("Copy as Base64")
        guard urls.count == 1, let url = urls.first, !ArchiveSupport.isDirectory(url) else {
            return fail(title, L("Choose a single file to copy as Base64."))
        }
        let size = ImageCodec.fileSize(url)
        guard size <= Int64(FileAction.base64MaxBytes) else {
            return fail(title, L("%@ is %@. Copy as Base64 is limited to files up to %@.",
                                 url.lastPathComponent,
                                 ByteCountFormatter.string(fromByteCount: size, countStyle: .file),
                                 ByteCountFormatter.string(fromByteCount: Int64(FileAction.base64MaxBytes), countStyle: .file)))
        }
        let data: Data
        do { data = try Data(contentsOf: url) } catch { return fail(title, error.localizedDescription) }
        let pb = NSPasteboard.general
        pb.clearContents()
        pb.setString(Self.base64Text(data, pathExtension: url.pathExtension), forType: .string)
        confirm(L("Copied %@ as Base64", url.lastPathComponent))
    }

    /// Images (SVG included) become a data URI, everything else plain Base64.
    static func base64Text(_ data: Data, pathExtension: String) -> String {
        let base64 = data.base64EncodedString()
        guard let type = UTType(filenameExtension: pathExtension), type.conforms(to: .image),
              let mime = type.preferredMIMEType else { return base64 }
        return "data:\(mime);base64,\(base64)"
    }

    private func open(_ urls: [URL], with app: URL, name: String) {
        let config = NSWorkspace.OpenConfiguration()
        config.activates = true
        NSWorkspace.shared.open(urls, withApplicationAt: app, configuration: config) { _, error in
            if let error {
                Task { @MainActor in self.fail(name, error.localizedDescription) }
            }
        }
    }

    private func move(_ urls: [URL]) {
        NSApp.activate(ignoringOtherApps: true)
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.canCreateDirectories = true
        panel.prompt = L("Move Here")
        panel.message = L("Choose a destination for %@", count(urls))
        panel.directoryURL = urls.first?.deletingLastPathComponent()
        guard panel.runModal() == .OK, let destination = panel.url else { return }

        var moved: [URL] = []
        var failures: [String] = []
        for url in urls {
            let target = OutputNaming.unique(destination.appendingPathComponent(url.lastPathComponent))
            do {
                try FileManager.default.moveItem(at: url, to: target)
                moved.append(target)
            } catch {
                failures.append("\(url.lastPathComponent): \(error.localizedDescription)")
            }
        }
        let id = OperationProgress.shared.start(title: L("Moved %@", count(moved)), itemCount: urls.count, onCancel: {})
        OperationProgress.shared.finish(id, outputs: moved, failures: failures)
    }

    private func openTerminal(_ urls: [URL]) {
        guard let first = urls.first else { return }
        var isDir: ObjCBool = false
        FileManager.default.fileExists(atPath: first.path, isDirectory: &isDir)
        let folder = isDir.boolValue ? first : first.deletingLastPathComponent()
        let terminal = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.apple.Terminal")
            ?? URL(fileURLWithPath: "/System/Applications/Utilities/Terminal.app")
        open([folder], with: terminal, name: L("Terminal"))
    }

    private func count(_ urls: [URL]) -> String {
        urls.count == 1 ? urls[0].lastPathComponent : Lp("%d items", urls.count)
    }

    private func confirm(_ title: String) {
        let id = OperationProgress.shared.start(title: title, itemCount: 1, onCancel: {})
        OperationProgress.shared.finish(id, outputs: [], failures: [])
    }

    private func fail(_ title: String, _ message: String) {
        let id = OperationProgress.shared.start(title: title, itemCount: 1, onCancel: {})
        OperationProgress.shared.finish(id, outputs: [], failures: [message])
    }
}

/// Shows the native share menu for the dropped items. The fan is gone by then, so a tiny invisible
/// panel under the pointer anchors the menu and is closed once a service is chosen or the menu dismissed.
@MainActor
private final class SharePickerAnchor: NSObject, NSSharingServicePickerDelegate {
    private static var current: SharePickerAnchor?
    private let panel: KQPanel

    private init(panel: KQPanel) { self.panel = panel }

    static func show(_ urls: [URL]) {
        current?.close()
        let p = KQPanel(contentRect: KQWindowing.frameNearMouse(size: NSSize(width: 4, height: 4)),
                        styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        p.backgroundColor = .clear
        p.isOpaque = false
        p.hasShadow = false
        p.level = .popUpMenu
        p.isReleasedWhenClosed = false
        p.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient, .ignoresCycle]
        let anchor = SharePickerAnchor(panel: p)
        current = anchor
        NSApp.activate(ignoringOtherApps: true)
        p.orderFrontRegardless()
        guard let view = p.contentView else { return anchor.close() }
        let picker = NSSharingServicePicker(items: urls)
        picker.delegate = anchor
        picker.show(relativeTo: view.bounds, of: view, preferredEdge: .minY)
    }

    nonisolated func sharingServicePicker(_ picker: NSSharingServicePicker, didChoose service: NSSharingService?) {
        Task { @MainActor in self.close() }
    }

    private func close() {
        panel.orderOut(nil)
        if Self.current === self { Self.current = nil }
    }
}

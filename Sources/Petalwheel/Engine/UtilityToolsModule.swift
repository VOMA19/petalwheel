import Foundation
import CoreImage
import CryptoKit

/// Small dependency-free tools: SHA-256 checksums and QR codes from short text files.
struct UtilityToolsModule: ToolModule {
    /// QR version 40 holds 2,331 bytes at correction level M; stay below it.
    static let qrMaxBytes = 2_000

    func canRun(_ tool: FileTool, format: FileFormat?) -> Bool {
        switch tool {
        case .checksum: return true          // any file, known format or not
        case .generateQRCode: return format == .txt
        default: return false
        }
    }

    func run(_ tool: FileTool, inputs: [URL], options: ToolOptions,
             progress: @escaping ProgressHandler) async throws -> ToolResult {
        var result = ToolResult()
        for (i, url) in inputs.enumerated() {
            try Task.checkCancellation()
            let n = Double(inputs.count)
            let sub: ProgressHandler = { p in progress((Double(i) + p) / n) }
            switch tool {
            case .checksum:
                let (out, hash) = try Self.writeChecksum(url, progress: sub)
                result.outputs.append(out)
                result.messages.append("\(url.lastPathComponent): \(hash)")
            case .generateQRCode:
                result.outputs.append(try await Self.writeQRCode(url))
            default:
                throw PetalwheelError(l: "%@ isn't available for %@.", tool.title, url.lastPathComponent)
            }
        }
        return result
    }

    /// Streams the file through SHA-256 and writes `<name>.sha256` (shasum format) next to it.
    static func writeChecksum(_ url: URL, progress: ProgressHandler) throws -> (URL, String) {
        guard !ArchiveSupport.isDirectory(url) else {
            throw PetalwheelError(l: "%@ isn't available for %@.", FileTool.checksum.title, url.lastPathComponent)
        }
        let handle = try FileHandle(forReadingFrom: url)
        defer { try? handle.close() }
        let total = max(1, ImageCodec.fileSize(url))
        var hasher = SHA256()
        var read: Int64 = 0
        while let chunk = try handle.read(upToCount: 1 << 20), !chunk.isEmpty {
            try Task.checkCancellation()
            hasher.update(data: chunk)
            read += Int64(chunk.count)
            progress(Double(read) / Double(total))
        }
        let hash = hasher.finalize().map { String(format: "%02x", $0) }.joined()
        let out = OutputNaming.unique(url.appendingPathExtension("sha256"))
        try Data("\(hash)  \(url.lastPathComponent)\n".utf8).write(to: out, options: .withoutOverwriting)
        return (out, hash)
    }

    /// Renders the text of a short .txt file as a black-on-white QR code PNG next to it.
    static func writeQRCode(_ url: URL) async throws -> URL {
        let text = try DocumentTextDecoder.decode(contentsOf: url).trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { throw PetalwheelError(l: "%@ is empty.", url.lastPathComponent) }
        let data = Data(text.utf8)
        guard data.count <= qrMaxBytes else {
            throw PetalwheelError(l: "%@ is too long for a QR code (limit: %d bytes).", url.lastPathComponent, qrMaxBytes)
        }
        guard let filter = CIFilter(name: "CIQRCodeGenerator") else { throw PetalwheelError(l: "Couldn't create the QR code.") }
        filter.setValue(data, forKey: "inputMessage")
        filter.setValue("M", forKey: "inputCorrectionLevel")
        guard let output = filter.outputImage,
              let code = CIContext().createCGImage(output, from: output.extent) else {
            throw PetalwheelError(l: "Couldn't create the QR code.")
        }
        // Whole-pixel modules plus a 4-module quiet zone, about 512 px wide.
        let modules = code.width
        let scale = max(4, 512 / (modules + 8))
        let side = (modules + 8) * scale
        guard let ctx = ImageCodec.makeContext(width: side, height: side, opaque: true) else {
            throw PetalwheelError(l: "Couldn't create the QR code.")
        }
        ctx.setFillColor(CGColor(gray: 1, alpha: 1))
        ctx.fill(CGRect(x: 0, y: 0, width: side, height: side))
        ctx.interpolationQuality = .none
        ctx.draw(code, in: CGRect(x: 4 * scale, y: 4 * scale, width: modules * scale, height: modules * scale))
        guard let image = ctx.makeImage() else { throw PetalwheelError(l: "Couldn't create the QR code.") }
        let out = OutputNaming.url(for: url, ext: "png", suffix: "QR")
        try await ImageCodec.write(image, to: out, format: .png, quality: 1)
        return out
    }
}

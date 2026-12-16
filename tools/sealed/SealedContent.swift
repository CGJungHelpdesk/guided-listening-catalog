import CryptoKit
import Foundation

/// The protected form of the files the app reads from GitHub (D-287, D-288). They lie in a repository of
/// their own, `app-content`, where everything is sealed; the plain originals are the catalog repository's.
/// The app opens them with `SealedKey`, and `tools/sealed/seal.sh` makes them with this same file, so the
/// format is written once. The catalog repository holds a copy of this file, without the key (D-291). The key ships inside the app: this stops reading along and copying from the
/// public page, not someone who takes the app apart.
enum SealedContent {
    /// The first bytes of every sealed file: the format, then the number of the key.
    static let header = Data("JHS1".utf8) + Data([1])

    /// ".../guided-listening-catalog/main/glossary.json" -> ".../app-content/main/glossary.json.sealed".
    /// Nil for an address that is not a file on the main branch of one of our own repositories.
    static func address(for plain: URL) -> URL? {
        name(of: plain).flatMap { URL(string: account + "app-content/main/" + $0 + ".sealed") }
    }

    /// The file's name inside its repository, whichever of ours that is: the feed's transcript links may
    /// move. The feed's "transcripts/063.vtt" is the app's "transcripts-delivered/063.vtt". The name is
    /// sealed in with the content, so one sealed file put in another's place does not open.
    static func name(of plain: URL) -> String? {
        let text = plain.absoluteString
        guard text.hasPrefix(account) else { return nil }
        let parts = text.dropFirst(account.count).split(separator: "/", maxSplits: 2).map(String.init)
        guard parts.count == 3, parts[1] == "main", !parts[2].contains("..") else { return nil }
        let feedFolder = "transcripts/"
        return parts[2].hasPrefix(feedFolder)
            ? "transcripts-delivered/" + parts[2].dropFirst(feedFolder.count) : parts[2]
    }

    static func seal(_ content: Data, name: String) throws -> Data {
        let box = try AES.GCM.seal(content, using: key, authenticating: Data(name.utf8))
        guard let combined = box.combined else { throw CryptoKitError.incorrectParameterSize }
        return header + combined
    }

    /// The content, or an error when the file is not ours, was changed, or belongs to another name.
    static func open(_ sealed: Data, name: String) throws -> Data {
        guard sealed.starts(with: header) else { throw CryptoKitError.incorrectParameterSize }
        let box = try AES.GCM.SealedBox(combined: sealed.dropFirst(header.count))
        return try AES.GCM.open(box, using: key, authenticating: Data(name.utf8))
    }

    private static let account = "https://raw.githubusercontent.com/CGJungHelpdesk/"

    private static let key = SymmetricKey(data: SealedKey.bytes)
}

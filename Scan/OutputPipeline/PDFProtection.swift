import Foundation
import PDFKit
import Security

/// Password protection for exported PDFs. It runs as the very last step of
/// an export, after ocrmypdf, which cannot read an encrypted file.
nonisolated enum PDFProtection {
    /// Replaces the PDF at `url` with a copy that needs `password` to open.
    /// The same password is the owner password, so it also guards printing
    /// and editing permissions.
    static func encrypt(_ url: URL, password: String) throws {
        guard let document = PDFDocument(url: url) else { throw ScannerError.outputFailed("\(url.lastPathComponent) could not be opened to add the password.") }
        let temporary = url.deletingLastPathComponent().appendingPathComponent(".\(UUID().uuidString).pdf")
        let options: [PDFDocumentWriteOption: Any] = [.userPasswordOption: password, .ownerPasswordOption: password]
        guard document.write(to: temporary, withOptions: options) else {
            try? FileManager.default.removeItem(at: temporary)
            throw ScannerError.outputFailed("The password could not be added to \(url.lastPathComponent).")
        }
        _ = try FileManager.default.replaceItemAt(url, withItemAt: temporary)
    }
}

/// The PDF password of each profile, kept in the login keychain rather than
/// in the profile, which is stored in plain text in UserDefaults.
struct PDFPasswordStore {
    private let service = "Scan PDF password"

    func password(for profileID: UUID) -> String? {
        var query = baseQuery(profileID)
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne
        var result: AnyObject?
        guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess, let data = result as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }

    /// An empty password removes the entry.
    func setPassword(_ password: String, for profileID: UUID) {
        let query = baseQuery(profileID)
        SecItemDelete(query as CFDictionary)
        guard !password.isEmpty else { return }
        var item = query
        item[kSecValueData as String] = Data(password.utf8)
        item[kSecAttrLabel as String] = "Scan PDF password"
        SecItemAdd(item as CFDictionary, nil)
    }

    private func baseQuery(_ profileID: UUID) -> [String: Any] {
        [kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: service, kSecAttrAccount as String: profileID.uuidString]
    }
}

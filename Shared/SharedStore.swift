import Foundation
import CryptoKit
import WidgetKit

public final class SharedStore: @unchecked Sendable {
    public static let shared = SharedStore()
    public static let appGroupID = "group.com.quota.strawberry.bear"

    private let accountsKey = "quota_widget_accounts_v1"
    private let snapshotsKey = "quota_widget_snapshots_v1"
    private let refreshIntervalKey = "quota_widget_refresh_interval_v1"
    private let tokensDataKey = "quota_widget_tokens_enc_v1"
    private let masterKeyDefaultsKey = "quota_widget_vault_key_v1"

    private let lock = NSLock()

    private var defaults: UserDefaults {
        UserDefaults(suiteName: Self.appGroupID) ?? .standard
    }

    private init() {}

    // MARK: - Accounts

    public func loadAccounts() -> [AccountConfig] {
        lock.lock()
        defer { lock.unlock() }
        guard let data = defaults.data(forKey: accountsKey) else { return [] }
        return (try? JSONDecoder().decode([AccountConfig].self, from: data)) ?? []
    }

    public func saveAccounts(_ accounts: [AccountConfig]) {
        lock.lock()
        if let data = try? JSONEncoder().encode(accounts) {
            defaults.set(data, forKey: accountsKey)
        }
        lock.unlock()
        WidgetCenter.shared.reloadAllTimelines()
    }

    // MARK: - Snapshots

    public func loadSnapshots() -> [UUID: QuotaSnapshot] {
        lock.lock()
        defer { lock.unlock() }
        guard let data = defaults.data(forKey: snapshotsKey) else { return [:] }
        return (try? JSONDecoder().decode([UUID: QuotaSnapshot].self, from: data)) ?? [:]
    }

    public func saveSnapshots(_ snapshots: [UUID: QuotaSnapshot]) {
        lock.lock()
        if let data = try? JSONEncoder().encode(snapshots) {
            defaults.set(data, forKey: snapshotsKey)
        }
        lock.unlock()
        WidgetCenter.shared.reloadAllTimelines()
    }

    public func saveSnapshot(_ snapshot: QuotaSnapshot) {
        var all = loadSnapshots()
        all[snapshot.accountId] = snapshot
        saveSnapshots(all)
    }

    // MARK: - Refresh Interval

    public var refreshIntervalMinutes: Int {
        get {
            let val = defaults.integer(forKey: refreshIntervalKey)
            return val > 0 ? val : 15
        }
        set {
            defaults.set(max(5, newValue), forKey: refreshIntervalKey)
            WidgetCenter.shared.reloadAllTimelines()
        }
    }

    // MARK: - Encrypted Token Storage (Shared App Group Vault)

    private func getOrCreateSymmetricKey() -> SymmetricKey {
        if let b64 = defaults.string(forKey: masterKeyDefaultsKey),
           let keyData = Data(base64Encoded: b64),
           keyData.count == 32 {
            return SymmetricKey(data: keyData)
        }
        let key = SymmetricKey(size: .bits256)
        let b64 = key.withUnsafeBytes { Data($0).base64EncodedString() }
        defaults.set(b64, forKey: masterKeyDefaultsKey)
        return key
    }

    private func loadTokenMap() -> [String: String] {
        guard let sealedData = defaults.data(forKey: tokensDataKey) else { return [:] }
        let key = getOrCreateSymmetricKey()
        guard let box = try? AES.GCM.SealedBox(combined: sealedData),
              let plaintext = try? AES.GCM.open(box, using: key),
              let dict = try? JSONDecoder().decode([String: String].self, from: plaintext) else {
            return [:]
        }
        return dict
    }

    private func saveTokenMap(_ map: [String: String]) {
        let key = getOrCreateSymmetricKey()
        guard let plaintext = try? JSONEncoder().encode(map),
              let box = try? AES.GCM.seal(plaintext, using: key),
              let combined = box.combined else {
            return
        }
        defaults.set(combined, forKey: tokensDataKey)
    }

    public func token(for accountId: UUID) -> String {
        lock.lock()
        defer { lock.unlock() }
        return loadTokenMap()[accountId.uuidString] ?? ""
    }

    public func setToken(_ token: String, for accountId: UUID) {
        lock.lock()
        defer { lock.unlock() }
        var map = loadTokenMap()
        let trimmed = token.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            map.removeValue(forKey: accountId.uuidString)
        } else {
            map[accountId.uuidString] = trimmed
        }
        saveTokenMap(map)
    }

    public func deleteToken(for accountId: UUID) {
        setToken("", for: accountId)
    }
}

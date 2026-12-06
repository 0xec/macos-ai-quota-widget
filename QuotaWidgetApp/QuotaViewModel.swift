import Foundation
import SwiftUI
import WidgetKit

@MainActor
public final class QuotaViewModel: ObservableObject {
    @Published public var accounts: [AccountConfig] = []
    @Published public var snapshots: [UUID: QuotaSnapshot] = [:]
    @Published public var selectedAccountId: UUID?
    @Published public var isRefreshingAll: Bool = false
    @Published public var refreshingAccountIds: Set<UUID> = []
    @Published public var lastRefreshedAt: Date?

    private var autoRefreshTask: Task<Void, Never>?

    public init() {
        load()
        startAutoRefreshLoop()
    }

    public func load() {
        accounts = SharedStore.shared.loadAccounts().sorted { $0.sortOrder < $1.sortOrder }
        snapshots = SharedStore.shared.loadSnapshots()
        lastRefreshedAt = snapshots.values.map(\.updatedAt).max()
        if selectedAccountId == nil {
            selectedAccountId = accounts.first?.id
        }
    }

    public var selectedAccount: AccountConfig? {
        guard let id = selectedAccountId else { return nil }
        return accounts.first { $0.id == id }
    }

    public func saveAccount(_ config: AccountConfig, token: String) {
        var updated = config
        if let idx = accounts.firstIndex(where: { $0.id == config.id }) {
            accounts[idx] = updated
        } else {
            updated.sortOrder = (accounts.map(\.sortOrder).max() ?? -1) + 1
            accounts.append(updated)
        }
        SharedStore.shared.setToken(token, for: updated.id)
        SharedStore.shared.saveAccounts(accounts)
        selectedAccountId = updated.id

        Task {
            await refreshAccount(updated)
            startAutoRefreshLoop()
        }
    }

    public func moveAccounts(from source: IndexSet, to destination: Int) {
        accounts.move(fromOffsets: source, toOffset: destination)
        for idx in accounts.indices {
            accounts[idx].sortOrder = idx
        }
        SharedStore.shared.saveAccounts(accounts)
    }

    public func moveAccount(_ account: AccountConfig, offset: Int) {
        guard let idx = accounts.firstIndex(where: { $0.id == account.id }) else { return }
        let target = idx + offset
        guard target >= 0 && target < accounts.count else { return }
        accounts.swapAt(idx, target)
        for i in accounts.indices {
            accounts[i].sortOrder = i
        }
        SharedStore.shared.saveAccounts(accounts)
    }

    public func deleteAccount(_ account: AccountConfig) {
        accounts.removeAll { $0.id == account.id }
        snapshots.removeValue(forKey: account.id)
        SharedStore.shared.deleteToken(for: account.id)
        SharedStore.shared.saveAccounts(accounts)
        SharedStore.shared.saveSnapshots(snapshots)
        if selectedAccountId == account.id {
            selectedAccountId = accounts.first?.id
        }
        startAutoRefreshLoop()
    }

    public func refreshAccount(_ account: AccountConfig) async {
        refreshingAccountIds.insert(account.id)
        let snap = await QuotaAPIClient.shared.fetchQuota(for: account)
        snapshots[account.id] = snap
        lastRefreshedAt = snap.updatedAt
        SharedStore.shared.saveSnapshot(snap)
        refreshingAccountIds.remove(account.id)
    }

    public func refreshAll() async {
        guard !accounts.isEmpty else { return }
        isRefreshingAll = true
        let fetched = await QuotaAPIClient.shared.fetchAll(accounts: accounts)
        for (id, snap) in fetched {
            snapshots[id] = snap
        }
        lastRefreshedAt = Date()
        SharedStore.shared.saveSnapshots(snapshots)
        isRefreshingAll = false
    }

    public func updateRefreshInterval(_ minutes: Int, for account: AccountConfig) {
        guard let idx = accounts.firstIndex(where: { $0.id == account.id }) else { return }
        accounts[idx].refreshIntervalMinutes = max(5, minutes)
        SharedStore.shared.saveAccounts(accounts)
        startAutoRefreshLoop()
    }

    private func startAutoRefreshLoop() {
        autoRefreshTask?.cancel()
        autoRefreshTask = Task { [weak self] in
            while !Task.isCancelled {
                guard let self else { break }
                let nextSleep = await self.performDueRefreshesAndComputeNextSleep()
                try? await Task.sleep(nanoseconds: UInt64(nextSleep * 1_000_000_000))
            }
        }
    }

    private func performDueRefreshesAndComputeNextSleep() async -> TimeInterval {
        guard !accounts.isEmpty else { return 60 }

        let now = Date()
        let dueAccounts = accounts.filter { account in
            guard !refreshingAccountIds.contains(account.id) else { return false }
            guard let snap = snapshots[account.id] else { return true }
            let interval = TimeInterval(max(5, account.refreshIntervalMinutes) * 60)
            return now.timeIntervalSince(snap.updatedAt) >= interval
        }

        if !dueAccounts.isEmpty {
            await withTaskGroup(of: Void.self) { group in
                for account in dueAccounts {
                    group.addTask {
                        await self.refreshAccount(account)
                    }
                }
            }
        }

        let afterNow = Date()
        let nextDue = accounts.map { account -> Date in
            let base = snapshots[account.id]?.updatedAt ?? afterNow
            let interval = TimeInterval(max(5, account.refreshIntervalMinutes) * 60)
            return base.addingTimeInterval(interval)
        }.min() ?? afterNow.addingTimeInterval(60)

        return max(5, nextDue.timeIntervalSince(afterNow))
    }
}

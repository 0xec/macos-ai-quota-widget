import SwiftUI

struct ContentView: View {
    @ObservedObject var viewModel: QuotaViewModel

    @State private var showingAddSheet = false
    @State private var addInitialProvider: ProviderType = .deepseek
    @State private var editingAccount: AccountConfig?
    @State private var showRawJSON = false

    var body: some View {
        NavigationSplitView {
            sidebar
        } detail: {
            detailView
        }
        .navigationTitle("AI额度助手")
        .toolbar {
            ToolbarItemGroup(placement: .primaryAction) {
                Button {
                    Task { await viewModel.refreshAll() }
                } label: {
                    if viewModel.isRefreshingAll {
                        ProgressView()
                            .controlSize(.small)
                    } else {
                        Label("全部刷新", systemImage: "arrow.clockwise")
                    }
                }
                .disabled(viewModel.accounts.isEmpty || viewModel.isRefreshingAll)

                Button {
                    addInitialProvider = .deepseek
                    showingAddSheet = true
                } label: {
                    Label("添加 Token", systemImage: "plus")
                }
            }
        }
        .sheet(isPresented: $showingAddSheet) {
            AccountEditorSheet(initialProvider: addInitialProvider) { config, token in
                viewModel.saveAccount(config, token: token)
            }
        }
        .sheet(item: $editingAccount) { account in
            AccountEditorSheet(existingAccount: account) { config, token in
                viewModel.saveAccount(config, token: token)
            }
        }
        .task {
            if !viewModel.accounts.isEmpty {
                await viewModel.refreshAll()
            }
        }
    }

    // MARK: - Sidebar

    private var sidebar: some View {
        VStack(spacing: 0) {
            List(selection: $viewModel.selectedAccountId) {
                if viewModel.accounts.isEmpty {
                    ContentUnavailableView(
                        "暂无配置",
                        systemImage: "key.fill",
                        description: Text("点击右上角 + 添加模型 Token")
                    )
                } else {
                    Section("已添加的 Plan (\(viewModel.accounts.count))") {
                        ForEach(viewModel.accounts) { account in
                            AccountRowView(
                                account: account,
                                snapshot: viewModel.snapshots[account.id],
                                isRefreshing: viewModel.refreshingAccountIds.contains(account.id)
                            )
                            .tag(account.id)
                            .contextMenu {
                                Button("立即刷新") {
                                    Task { await viewModel.refreshAccount(account) }
                                }
                                Button("编辑") {
                                    editingAccount = account
                                }
                                Divider()
                                Button("上移") {
                                    viewModel.moveAccount(account, offset: -1)
                                }
                                .disabled(viewModel.accounts.first?.id == account.id)
                                Button("下移") {
                                    viewModel.moveAccount(account, offset: 1)
                                }
                                .disabled(viewModel.accounts.last?.id == account.id)
                                Divider()
                                Button("删除", role: .destructive) {
                                    viewModel.deleteAccount(account)
                                }
                            }
                        }
                        .onMove { indices, newOffset in
                            viewModel.moveAccounts(from: indices, to: newOffset)
                        }
                    }
                }
            }
            .listStyle(.sidebar)

            Divider()

            HStack(spacing: 8) {
                HStack(spacing: 5) {
                    Image(systemName: "clock.arrow.circlepath")
                        .font(.caption)
                    Text("各订阅独立自动刷新")
                        .font(.caption)
                }
                .foregroundStyle(.secondary)

                Spacer()

                if let last = viewModel.lastRefreshedAt {
                    Text(last.formatted(date: .omitted, time: .shortened))
                        .font(.caption2.monospacedDigit())
                        .foregroundStyle(.tertiary)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
        }
        .frame(minWidth: 240)
    }

    // MARK: - Detail View

    @ViewBuilder
    private var detailView: some View {
        if let account = viewModel.selectedAccount {
            let snapshot = viewModel.snapshots[account.id]
            let isRefreshing = viewModel.refreshingAccountIds.contains(account.id)

            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    // Header Card
                    HStack(spacing: 14) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 12)
                                .fill(account.provider.accentColor.opacity(0.15))
                                .frame(width: 52, height: 52)
                            ProviderIconView(provider: account.provider, size: 26)
                                .foregroundStyle(account.provider.accentColor)
                        }

                        VStack(alignment: .leading, spacing: 4) {
                            HStack(spacing: 8) {
                                Text(account.name)
                                    .font(.title2.bold())
                                Text(account.quotaMode.displayName)
                                    .font(.caption.weight(.medium))
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 3)
                                    .background(account.provider.accentColor.opacity(0.15))
                                    .foregroundStyle(account.provider.accentColor)
                                    .clipShape(Capsule())
                                if !account.isEnabled {
                                    Text("已停用")
                                        .font(.caption)
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 2)
                                        .background(Color.secondary.opacity(0.2))
                                        .clipShape(Capsule())
                                }
                            }
                            Text("\(account.provider.displayName)\(snapshot?.planName.map { " · \($0)" } ?? "")")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }

                        Spacer()

                        HStack(spacing: 8) {
                            Button {
                                Task { await viewModel.refreshAccount(account) }
                            } label: {
                                if isRefreshing {
                                    ProgressView().controlSize(.small)
                                } else {
                                    Label("刷新", systemImage: "arrow.clockwise")
                                }
                            }
                            .disabled(isRefreshing)

                            Button("编辑") {
                                editingAccount = account
                            }

                            Button(role: .destructive) {
                                viewModel.deleteAccount(account)
                            } label: {
                                Image(systemName: "trash")
                            }
                        }
                    }
                    .padding()
                    .background(Color(nsColor: .controlBackgroundColor))
                    .clipShape(RoundedRectangle(cornerRadius: 12))

                    // Status / Quota Windows
                    if let snapshot {
                        if let errMsg = snapshot.errorMessage {
                            HStack(spacing: 10) {
                                Image(systemName: "exclamationmark.triangle.fill")
                                    .foregroundStyle(.red)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("查询失败")
                                        .font(.headline)
                                    Text(errMsg)
                                        .font(.subheadline)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                            }
                            .padding()
                            .background(Color.red.opacity(0.08))
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                        }

                        if !snapshot.windows.isEmpty {
                            LazyVGrid(columns: [GridItem(.adaptive(minimum: 220), spacing: 14)], spacing: 14) {
                                ForEach(snapshot.windows) { window in
                                    QuotaWindowCard(window: window, accent: account.provider.accentColor)
                                }
                            }
                        } else if snapshot.errorMessage == nil {
                            ContentUnavailableView(
                                snapshot.primaryHeadline,
                                systemImage: "tray",
                                description: Text("未解析到具体额度窗口，可展开下方原始响应检查格式。")
                            )
                        }

                        HStack {
                            Text("最后刷新：\(snapshot.updatedAt.formatted(date: .abbreviated, time: .standard))")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Spacer()
                            Menu {
                                ForEach(AccountConfig.supportedRefreshIntervals, id: \.self) { mins in
                                    Button {
                                        viewModel.updateRefreshInterval(mins, for: account)
                                    } label: {
                                        HStack {
                                            Text("每 \(mins) 分钟自动刷新")
                                            if account.refreshIntervalMinutes == mins {
                                                Image(systemName: "checkmark")
                                            }
                                        }
                                    }
                                }
                            } label: {
                                HStack(spacing: 4) {
                                    Image(systemName: "clock.arrow.circlepath")
                                    Text("刷新频率：每 \(account.refreshIntervalMinutes) 分钟")
                                }
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            }
                            .menuStyle(.borderlessButton)
                            .fixedSize()
                        }

                        if let raw = snapshot.rawResponseSnippet, !raw.isEmpty {
                            DisclosureGroup("原始响应数据 (Debug)", isExpanded: $showRawJSON) {
                                ScrollView(.horizontal) {
                                    Text(raw)
                                        .font(.system(.caption, design: .monospaced))
                                        .textSelection(.enabled)
                                        .padding(10)
                                }
                                .frame(maxHeight: 180)
                                .background(Color(nsColor: .textBackgroundColor))
                                .clipShape(RoundedRectangle(cornerRadius: 8))
                            }
                        }
                    } else {
                        ContentUnavailableView(
                            "等待首次查询",
                            systemImage: "arrow.clockwise.circle",
                            description: Text("点击右上角“刷新”获取当前额度")
                        )
                    }

                    // Desktop Widget Tip
                    widgetTipBanner
                }
                .padding(24)
            }
        } else {
            emptyWelcomeView
        }
    }

    private var emptyWelcomeView: some View {
        ScrollView {
            VStack(spacing: 24) {
                Image(systemName: "square.grid.2x2.fill")
                    .font(.system(size: 48))
                    .foregroundStyle(.tint)

                VStack(spacing: 6) {
                    Text("添加你的模型 Plan Token")
                        .font(.title2.bold())
                    Text("支持 5小时/周/月、余额、周/月、月 等多种额度模式，并可直接在 macOS 桌面小组件实时查看。")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }

                LazyVGrid(columns: [GridItem(.adaptive(minimum: 180), spacing: 12)], spacing: 12) {
                    ForEach(ProviderType.allCases) { p in
                        Button {
                            addInitialProvider = p
                            showingAddSheet = true
                        } label: {
                            HStack(spacing: 10) {
                                ProviderIconView(provider: p, size: 22)
                                    .foregroundStyle(p.accentColor)
                                    .frame(width: 28)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(p.displayName)
                                        .font(.headline)
                                        .foregroundStyle(.primary)
                                    Text(p.defaultQuotaMode.displayName)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                Image(systemName: "plus.circle.fill")
                                    .foregroundStyle(p.accentColor)
                            }
                            .padding(12)
                            .background(Color(nsColor: .controlBackgroundColor))
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .frame(maxWidth: 620)

                widgetTipBanner
                    .frame(maxWidth: 620)
            }
            .padding(32)
        }
    }

    private var widgetTipBanner: some View {
        HStack(spacing: 12) {
            Image(systemName: "macwindow.on.rectangle")
                .font(.title2)
                .foregroundStyle(.blue)
            VStack(alignment: .leading, spacing: 3) {
                Text("添加到 macOS 桌面小组件")
                    .font(.subheadline.bold())
                Text("右键点击 macOS 桌面空白处 → 选择「编辑小组件…」→ 搜索「AI额度助手」即可将小号/中号/大号小组件拖到桌面。")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
        .padding(12)
        .background(Color.blue.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 10))
    }
}

// MARK: - Subviews

struct AccountRowView: View {
    let account: AccountConfig
    let snapshot: QuotaSnapshot?
    let isRefreshing: Bool

    var body: some View {
        HStack(spacing: 10) {
            ProviderIconView(provider: account.provider, size: 17)
                .foregroundStyle(account.provider.accentColor)
                .frame(width: 22)

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 4) {
                    Text(account.name)
                        .font(.body.weight(.medium))
                        .lineLimit(1)
                    Spacer()
                    Text(account.quotaMode.shortTag)
                        .font(.caption2)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 1)
                        .background(Color.secondary.opacity(0.15))
                        .clipShape(RoundedRectangle(cornerRadius: 4))
                }

                HStack {
                    if isRefreshing {
                        Text("查询中...")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    } else if let snapshot {
                        Circle()
                            .fill(snapshot.isError ? Color.red : Color.green)
                            .frame(width: 6, height: 6)
                        Text(snapshot.primaryHeadline)
                            .font(.caption)
                            .foregroundStyle(snapshot.isError ? .red : .secondary)
                            .lineLimit(1)
                    } else {
                        Text("未查询")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .padding(.vertical, 4)
    }
}

struct QuotaWindowCard: View {
    let window: QuotaWindow
    let accent: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(window.label)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)
                Spacer()
                Text(window.remainingText)
                    .font(.title3.bold().monospacedDigit())
                    .foregroundStyle(window.usedPercent == nil ? accent : window.statusColor)
            }

            if let usedPct = window.usedPercent {
                ProgressView(value: min(100, max(0, usedPct)), total: 100)
                    .tint(window.statusColor)
            }

            if let detail = window.detailText {
                Text(detail)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(14)
        .background(Color(nsColor: .controlBackgroundColor))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

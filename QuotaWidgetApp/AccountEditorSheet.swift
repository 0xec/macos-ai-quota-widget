import SwiftUI

struct AccountEditorSheet: View {
    @Environment(\.dismiss) private var dismiss

    let existingAccount: AccountConfig?
    let initialProvider: ProviderType
    let onSave: (AccountConfig, String) -> Void

    @State private var name: String
    @State private var provider: ProviderType
    @State private var quotaMode: QuotaMode
    @State private var token: String
    @State private var showToken: Bool = false
    @State private var teamOrOrgId: String
    @State private var projectId: String
    @State private var customEndpoint: String
    @State private var customHeadersJSON: String
    @State private var isEnabled: Bool
    @State private var refreshIntervalMinutes: Int
    @State private var widgetBarWidthStyle: WidgetBarWidthStyle
    @State private var showAdvanced: Bool = false

    init(
        existingAccount: AccountConfig? = nil,
        initialProvider: ProviderType = .deepseek,
        onSave: @escaping (AccountConfig, String) -> Void
    ) {
        self.existingAccount = existingAccount
        self.initialProvider = initialProvider
        self.onSave = onSave

        if let acc = existingAccount {
            _name = State(initialValue: acc.name)
            _provider = State(initialValue: acc.provider)
            _quotaMode = State(initialValue: acc.quotaMode)
            _token = State(initialValue: SharedStore.shared.token(for: acc.id))
            _teamOrOrgId = State(initialValue: acc.teamOrOrgId)
            _projectId = State(initialValue: acc.projectId)
            _customEndpoint = State(initialValue: acc.customEndpoint)
            _customHeadersJSON = State(initialValue: acc.customHeadersJSON)
            _isEnabled = State(initialValue: acc.isEnabled)
            _refreshIntervalMinutes = State(initialValue: acc.refreshIntervalMinutes)
            _widgetBarWidthStyle = State(initialValue: acc.widgetBarWidthStyle)
            _showAdvanced = State(initialValue: !acc.customEndpoint.isEmpty || !acc.customHeadersJSON.isEmpty)
        } else {
            _name = State(initialValue: initialProvider.shortName)
            _provider = State(initialValue: initialProvider)
            _quotaMode = State(initialValue: initialProvider.defaultQuotaMode)
            _token = State(initialValue: "")
            _teamOrOrgId = State(initialValue: "")
            _projectId = State(initialValue: "")
            _customEndpoint = State(initialValue: "")
            _customHeadersJSON = State(initialValue: "")
            _isEnabled = State(initialValue: true)
            _refreshIntervalMinutes = State(initialValue: AccountConfig.defaultRefreshIntervalMinutes)
            _widgetBarWidthStyle = State(initialValue: .fullWidth)
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                ProviderIconView(provider: provider, size: 22)
                    .foregroundStyle(provider.accentColor)
                Text(existingAccount == nil ? "添加模型 Plan Token" : "编辑配置")
                    .font(.headline)
                Spacer()
            }
            .padding()
            .background(Color(nsColor: .windowBackgroundColor))

            Divider()

            Form {
                Section("基本配置") {
                    Picker("模型 / 平台", selection: $provider) {
                        ForEach(ProviderType.allCases) { p in
                            Label {
                                Text(p.displayName)
                            } icon: {
                                if let img = ProviderIconView.cachedImage(for: p) {
                                    Image(nsImage: img)
                                } else {
                                    Image(systemName: p.symbolName)
                                }
                            }
                            .tag(p)
                        }
                    }
                    .onChange(of: provider) { oldVal, newVal in
                        if existingAccount == nil {
                            if name == oldVal.shortName || name.isEmpty {
                                name = newVal.shortName
                            }
                            quotaMode = newVal.defaultQuotaMode
                        }
                    }

                    TextField("显示名称", text: $name, prompt: Text("例如：我的 DeepSeek"))

                    Picker("额度统计维度", selection: $quotaMode) {
                        ForEach(QuotaMode.allCases) { mode in
                            Text(mode.displayName).tag(mode)
                        }
                    }
                    .pickerStyle(.segmented)

                    Picker("刷新频率", selection: $refreshIntervalMinutes) {
                        ForEach(AccountConfig.supportedRefreshIntervals, id: \.self) { mins in
                            Text("每 \(mins) 分钟").tag(mins)
                        }
                    }

                    if quotaMode != .balance {
                        Picker("小组件单栏样式", selection: $widgetBarWidthStyle) {
                            ForEach(WidgetBarWidthStyle.allCases) { style in
                                Text(style.displayName).tag(style)
                            }
                        }
                        .pickerStyle(.segmented)
                    }

                    Toggle("启用并在桌面小组件显示", isOn: $isEnabled)
                }

                Section("认证凭据") {
                    HStack {
                        Group {
                            if showToken {
                                TextField("Token / API Key", text: $token, prompt: Text(provider.tokenPlaceholder))
                            } else {
                                SecureField("Token / API Key", text: $token, prompt: Text(provider.tokenPlaceholder))
                            }
                        }
                        .font(.system(.body, design: .monospaced))

                        Button {
                            showToken.toggle()
                        } label: {
                            Image(systemName: showToken ? "eye.slash" : "eye")
                                .foregroundStyle(.secondary)
                        }
                        .buttonStyle(.borderless)
                    }

                    if provider.requiresTeamId {
                        TextField("xAI Team ID (必填)", text: $teamOrOrgId, prompt: Text("例如：team-xxxxxxxx"))
                            .font(.system(.body, design: .monospaced))
                    }

                    if provider.supportsOrgAndProject {
                        TextField("Organization ID (团队版可选)", text: $teamOrOrgId, prompt: Text("org-xxxxxx（个人版留空）"))
                            .font(.system(.body, design: .monospaced))
                        TextField("Project ID (团队版可选)", text: $projectId, prompt: Text("proj-xxxxxx（个人版留空）"))
                            .font(.system(.body, design: .monospaced))
                    }
                }

                DisclosureGroup("高级设置 (自定义 Endpoint / Headers)", isExpanded: $showAdvanced) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("默认接口：\(provider.defaultEndpointHint)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .textSelection(.enabled)

                        if let sec = provider.secondaryEndpointHint {
                            Text("备选接口：\(sec)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .textSelection(.enabled)
                        }

                        TextField("自定义 Endpoint URL (留空使用默认)", text: $customEndpoint, prompt: Text("https://..."))
                            .font(.system(.body, design: .monospaced))

                        Text("自定义请求头 JSON（可选，例如 Cookie 或特殊认证头）")
                            .font(.caption)
                            .foregroundStyle(.secondary)

                        TextEditor(text: $customHeadersJSON)
                            .font(.system(.caption, design: .monospaced))
                            .frame(height: 60)
                            .overlay(
                                RoundedRectangle(cornerRadius: 6)
                                    .stroke(Color.secondary.opacity(0.25), lineWidth: 1)
                            )
                    }
                    .padding(.vertical, 4)
                }
            }
            .formStyle(.grouped)

            Divider()

            // Footer
            HStack {
                Button("取消") {
                    dismiss()
                }
                .keyboardShortcut(.cancelAction)

                Spacer()

                Button(existingAccount == nil ? "添加并查询" : "保存并查询") {
                    let config = AccountConfig(
                        id: existingAccount?.id ?? UUID(),
                        name: name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? provider.shortName : name,
                        provider: provider,
                        quotaMode: quotaMode,
                        customEndpoint: customEndpoint,
                        teamOrOrgId: teamOrOrgId,
                        projectId: projectId,
                        customHeadersJSON: customHeadersJSON,
                        isEnabled: isEnabled,
                        sortOrder: existingAccount?.sortOrder ?? 0,
                        refreshIntervalMinutes: refreshIntervalMinutes,
                        widgetBarWidthStyle: widgetBarWidthStyle
                    )
                    onSave(config, token)
                    dismiss()
                }
                .buttonStyle(.borderedProminent)
                .keyboardShortcut(.defaultAction)
                .disabled(token.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
            .padding()
        }
        .frame(width: 520, height: 560)
    }
}

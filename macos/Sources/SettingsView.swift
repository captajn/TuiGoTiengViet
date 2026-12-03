import Cocoa
import SwiftUI

private enum SettingsTab: String, CaseIterable, Identifiable {
    case typing = "Bộ gõ"
    case macro = "Gõ tắt"
    case system = "Hệ thống"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .typing: return "keyboard"
        case .macro: return "text.badge.plus"
        case .system: return "slider.horizontal.3"
        }
    }
}

private struct TuiGoPalette {
    let isDark: Bool

    var bg: Color { isDark ? Color(hex: 0x0F1115) : Color(hex: 0xF8FAFC) }
    var sidebarBg: Color { isDark ? Color(hex: 0x13161C) : Color(hex: 0xF1F5F9) }
    var card: Color { isDark ? Color(hex: 0x181A20) : Color(hex: 0xFFFFFF) }
    var border: Color { isDark ? Color(hex: 0x272B35) : Color(hex: 0xE2E8F0) }
    var divider: Color { isDark ? Color(hex: 0x222630) : Color(hex: 0xEEF2F6) }
    var text: Color { isDark ? Color(hex: 0xF8FAFC) : Color(hex: 0x0F172A) }
    var muted: Color { isDark ? Color(hex: 0x94A3B8) : Color(hex: 0x64748B) }
    var accent: Color { isDark ? Color(hex: 0x3ED3B8) : Color(hex: 0x197F64) }
    var accentSoft: Color { accent.opacity(isDark ? 0.16 : 0.12) }
    var danger: Color { isDark ? Color(hex: 0xF87171) : Color(hex: 0xDC2626) }
    var keycapBg: Color { isDark ? Color(hex: 0x232732) : Color(hex: 0xF1F5F9) }
}

private extension Color {
    init(hex: UInt32, alpha: Double = 1.0) {
        let r = Double((hex >> 16) & 0xFF) / 255.0
        let g = Double((hex >> 8) & 0xFF) / 255.0
        let b = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: r, green: g, blue: b, opacity: alpha)
    }
}

struct SettingsView: View {
    @Environment(\.colorScheme) private var colorScheme
    @State private var selectedTab: SettingsTab = .typing
    @State private var cfg = TuiGoConfig.load()
    @State private var macroText = ""
    @State private var newMacroKey = ""
    @State private var newMacroValue = ""
    @State private var status = ""
    @State private var statusIsError = false
    @State private var isReloading = false

    private let inputMethods: [(title: String, subtitle: String, id: Int)] = [
        ("Telex", "aw, aa, s, f, r, x, j", 0),
        ("VNI", "Phím số 1–9", 1),
        ("VIQR", "Dấu ký tự ', `, ?, ~", 2),
        ("MS Vi", "AllCode / Windows", 3),
        ("Telex đơn giản", "Tắt w → ư đứng riêng", 5),
        ("Telex + VNI", "Kết hợp cả hai", 6),
    ]

    private var pal: TuiGoPalette {
        TuiGoPalette(isDark: colorScheme == .dark)
    }

    private var appVersion: String {
        (Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String) ?? "0.0.9"
    }

    var body: some View {
        HStack(spacing: 0) {
            sidebar
            Divider().background(pal.border)
            detailPane
        }
        .background(pal.bg)
        .accentColor(pal.accent)
        .onAppear {
            reloadFromDisk()
            loadMacrosFromDisk()
        }
        .onReceive(NotificationCenter.default.publisher(for: .tuiGoConfigDidChange)) { _ in
            reloadFromDisk()
        }
        .onChange(of: cfg) { newCfg in
            guard !isReloading else { return }
            do {
                try newCfg.setLaunchAtLogin(newCfg.launchAtLogin)
                try newCfg.save()
                setStatus("Đã áp dụng", isError: false)
            } catch {
                setStatus("Lỗi ghi: \(error.localizedDescription)", isError: true)
            }
        }
    }

    // MARK: Sidebar

    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 10) {
                MascotBadge(accent: pal.accent)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Tui Gõ")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(pal.text)
                    Text("macOS · v\(appVersion)")
                        .font(.system(size: 11))
                        .foregroundColor(pal.muted)
                }
            }
            .padding(.horizontal, 12)
            .padding(.top, 16)

            // Quick VI / EN pill indicator
            Button(action: { cfg.vietKey.toggle() }) {
                HStack(spacing: 8) {
                    Circle()
                        .fill(cfg.vietKey ? pal.accent : pal.muted.opacity(0.5))
                        .frame(width: 8, height: 8)
                    Text(cfg.vietKey ? "Tiếng Việt (VI)" : "Tiếng Anh (EN)")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(cfg.vietKey ? pal.accent : pal.muted)
                    Spacer()
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 7)
                .background(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(cfg.vietKey ? pal.accentSoft : pal.card)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .stroke(cfg.vietKey ? pal.accent.opacity(0.45) : pal.border, lineWidth: 1)
                )
            }
            .buttonStyle(.plain)
            .padding(.horizontal, 10)

            VStack(spacing: 4) {
                ForEach(SettingsTab.allCases) { tab in
                    let active = selectedTab == tab
                    Button(action: { selectedTab = tab }) {
                        HStack(spacing: 9) {
                            Image(systemName: tab.icon)
                                .font(.system(size: 13, weight: .medium))
                                .frame(width: 18)
                            Text(tab.rawValue)
                                .font(.system(size: 13, weight: active ? .semibold : .regular))
                            Spacer()
                        }
                        .foregroundColor(active ? pal.accent : pal.text)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 8)
                        .background(
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .fill(active ? pal.accentSoft : Color.clear)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 10)

            Spacer()

            VStack(alignment: .leading, spacing: 4) {
                Text("Xử lý cục bộ")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(pal.muted)
                Text("Không lưu lịch sử gõ · Không mạng")
                    .font(.system(size: 10))
                    .foregroundColor(pal.muted.opacity(0.8))
            }
            .padding(.horizontal, 14)
            .padding(.bottom, 14)
        }
        .frame(width: 184)
        .background(pal.sidebarBg)
    }

    // MARK: Detail Pane

    private var detailPane: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    switch selectedTab {
                    case .typing: typingTab
                    case .macro: macroTab
                    case .system: systemTab
                    }
                }
                .padding(20)
            }

            Divider().background(pal.border)

            HStack {
                if !status.isEmpty {
                    HStack(spacing: 6) {
                        Image(systemName: statusIsError ? "exclamationmark.triangle.fill" : "checkmark.circle.fill")
                            .font(.system(size: 12))
                        Text(status)
                            .font(.system(size: 12))
                    }
                    .foregroundColor(statusIsError ? pal.danger : pal.accent)
                } else {
                    Text("Tự động lưu vào ~/Library/Application Support/TuiGo/")
                        .font(.system(size: 11))
                        .foregroundColor(pal.muted)
                }
                Spacer()
                if selectedTab == .macro {
                    Button(action: saveAll) {
                        Text("Lưu gõ tắt")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(pal.isDark ? Color(hex: 0x0F1115) : .white)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 6)
                            .background(
                                RoundedRectangle(cornerRadius: 7, style: .continuous)
                                    .fill(pal.accent)
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 10)
            .background(pal.sidebarBg.opacity(0.6))
        }
    }

    // MARK: Tab 1 — Bộ gõ

    private var typingTab: some View {
        VStack(alignment: .leading, spacing: 16) {
            SectionCard(title: "Kiểu gõ", pal: pal) {
                let columns = [
                    GridItem(.flexible(), spacing: 8),
                    GridItem(.flexible(), spacing: 8),
                    GridItem(.flexible(), spacing: 8),
                ]
                LazyVGrid(columns: columns, spacing: 8) {
                    ForEach(inputMethods, id: \.id) { im in
                        let selected = cfg.inputMethod == im.id
                        Button(action: { cfg.inputMethod = im.id }) {
                            VStack(alignment: .leading, spacing: 3) {
                                HStack {
                                    Text(im.title)
                                        .font(.system(size: 12.5, weight: .semibold))
                                        .foregroundColor(selected ? pal.accent : pal.text)
                                        .lineLimit(1)
                                    Spacer(minLength: 2)
                                    if selected {
                                        Image(systemName: "checkmark.circle.fill")
                                            .font(.system(size: 12))
                                            .foregroundColor(pal.accent)
                                    }
                                }
                                Text(im.subtitle)
                                    .font(.system(size: 10.5))
                                    .foregroundColor(pal.muted)
                                    .lineLimit(1)
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 9)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(
                                RoundedRectangle(cornerRadius: 9, style: .continuous)
                                    .fill(selected ? pal.accentSoft : pal.bg)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 9, style: .continuous)
                                    .stroke(selected ? pal.accent : pal.border, lineWidth: selected ? 1.5 : 1)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            SectionCard(title: "Tùy chọn gõ tiếng Việt", pal: pal) {
                VStack(spacing: 0) {
                    ToggleRow(
                        title: "Bật gõ tiếng Việt",
                        subtitle: "Tạm tắt để gõ thẳng tiếng Anh không cần đổi nguồn nhập",
                        isOn: $cfg.vietKey,
                        pal: pal
                    )
                    CardDivider(pal: pal)
                    ToggleRow(
                        title: "Kiểm tra chính tả khi gõ",
                        subtitle: "Hạn chế biến đổi nhầm các từ tiếng Anh",
                        isOn: $cfg.spellCheck,
                        pal: pal
                    )
                    CardDivider(pal: pal)
                    ToggleRow(
                        title: "Đặt dấu kiểu mới",
                        subtitle: "oà, uý thay vì òa, úy",
                        isOn: $cfg.modernStyle,
                        pal: pal
                    )
                    CardDivider(pal: pal)
                    ToggleRow(
                        title: "Cho phép đặt dấu tự do",
                        subtitle: "Bỏ dấu ở bất kỳ vị trí nào trong từ đang gõ",
                        isOn: $cfg.freeMarking,
                        pal: pal
                    )
                    CardDivider(pal: pal)
                    ToggleRow(
                        title: "Tự khôi phục từ không đúng tiếng Việt",
                        subtitle: "Khôi phục phím gốc khi kết thúc từ sai chính tả",
                        isOn: $cfg.autoNonVnRestore,
                        pal: pal
                    )
                    CardDivider(pal: pal)
                    ToggleRow(
                        title: "Tự viết hoa sau dấu chấm câu",
                        subtitle: "Viết hoa chữ cái đầu sau dấu ., !, ? hoặc Enter",
                        isOn: $cfg.autoCap,
                        pal: pal
                    )
                }
            }
        }
    }

    // MARK: Tab 2 — Gõ tắt

    private var macroTab: some View {
        VStack(alignment: .leading, spacing: 16) {
            SectionCard(title: "Gõ tắt (Macro)", pal: pal) {
                ToggleRow(
                    title: "Bật gõ tắt",
                    subtitle: "Gõ từ tắt rồi bấm Space hoặc Enter để bung nội dung",
                    isOn: $cfg.macroEnabled,
                    pal: pal
                )
            }

            SectionCard(title: "Thêm nhanh", pal: pal) {
                HStack(spacing: 8) {
                    TextField("Từ tắt (vd: ko)", text: $newMacroKey)
                        .textFieldStyle(.roundedBorder)
                        .frame(width: 120)
                    Image(systemName: "arrow.right")
                        .font(.system(size: 11))
                        .foregroundColor(pal.muted)
                    TextField("Nội dung (vd: không)", text: $newMacroValue)
                        .textFieldStyle(.roundedBorder)
                    Button(action: appendQuickMacro) {
                        Text("Thêm")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(pal.isDark ? Color(hex: 0x0F1115) : .white)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 5)
                            .background(
                                RoundedRectangle(cornerRadius: 6, style: .continuous)
                                    .fill(pal.accent)
                            )
                    }
                    .buttonStyle(.plain)
                    .disabled(newMacroKey.trimmingCharacters(in: .whitespaces).isEmpty
                              || newMacroValue.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }

            SectionCard(title: "Danh sách macro.txt", pal: pal) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Mỗi dòng theo định dạng từ-tắt:nội-dung (dòng bắt đầu bằng # là ghi chú).")
                        .font(.system(size: 11.5))
                        .foregroundColor(pal.muted)
                    TextEditor(text: $macroText)
                        .font(.system(size: 12.5, design: .monospaced))
                        .frame(minHeight: 190)
                        .padding(6)
                        .background(
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .fill(pal.bg)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .stroke(pal.border, lineWidth: 1)
                        )
                }
            }
        }
    }

    // MARK: Tab 3 — Hệ thống

    private var systemTab: some View {
        VStack(alignment: .leading, spacing: 16) {
            SectionCard(title: "Phím tắt chuyển Việt / Anh", pal: pal) {
                VStack(spacing: 0) {
                    HStack {
                        VStack(alignment: .leading, spacing: 3) {
                            HStack(spacing: 6) {
                                Keycap("Ctrl", pal: pal)
                                Text("+").font(.system(size: 11)).foregroundColor(pal.muted)
                                Keycap("Shift", pal: pal)
                            }
                            Text("Bấm rồi thả tổ hợp Ctrl + Shift để đổi VI/EN")
                                .font(.system(size: 11))
                                .foregroundColor(pal.muted)
                        }
                        Spacer()
                        Toggle("", isOn: toggleBinding("ctrl+shift"))
                            .labelsHidden()
                            .toggleStyle(.switch)
                    }
                    .padding(.vertical, 4)

                    CardDivider(pal: pal)

                    HStack {
                        VStack(alignment: .leading, spacing: 3) {
                            HStack(spacing: 6) {
                                Keycap("⌥ Option", pal: pal)
                                Text("+").font(.system(size: 11)).foregroundColor(pal.muted)
                                Keycap("Z", pal: pal)
                            }
                            Text("Phím tắt quen thuộc kiểu UniKey (Alt + Z)")
                                .font(.system(size: 11))
                                .foregroundColor(pal.muted)
                        }
                        Spacer()
                        Toggle("", isOn: toggleBinding("alt+z"))
                            .labelsHidden()
                            .toggleStyle(.switch)
                    }
                    .padding(.vertical, 4)
                }
            }

            SectionCard(title: "Hiển thị & Bàn phím", pal: pal) {
                VStack(spacing: 0) {
                    ToggleRow(
                        title: "Không gạch chân chữ đang gõ",
                        subtitle: "Ẩn gạch chân và nền nổi khi đang ghép dấu",
                        isOn: $cfg.preeditNoUnderline,
                        pal: pal
                    )
                    CardDivider(pal: pal)
                    ToggleRow(
                        title: "Bàn phím JIS: phím ¥ gõ ra \\",
                        subtitle: "Áp dụng cho bàn phím Nhật (phím 英数/かな đổi EN/VI)",
                        isOn: $cfg.jisYenBackslash,
                        pal: pal
                    )
                    CardDivider(pal: pal)
                    ToggleRow(
                        title: "Khởi động cùng hệ thống",
                        subtitle: "Tạo LaunchAgent để sẵn sàng ngay khi đăng nhập macOS",
                        isOn: $cfg.launchAtLogin,
                        pal: pal
                    )
                }
            }
        }
    }

    // MARK: Helpers

    private func toggleBinding(_ key: String) -> Binding<Bool> {
        Binding(
            get: { cfg.toggles.contains(key) },
            set: { on in
                if on && !cfg.toggles.contains(key) { cfg.toggles.append(key) }
                if !on { cfg.toggles.removeAll { $0 == key } }
            })
    }

    private func reloadFromDisk() {
        let loaded = TuiGoConfig.load()
        guard loaded != cfg else { return }
        isReloading = true
        cfg = loaded
        isReloading = false
    }

    private func loadMacrosFromDisk() {
        macroText = (try? String(contentsOf: TuiGoConfig.macroURL, encoding: .utf8)) ?? ""
    }

    private func appendQuickMacro() {
        let k = newMacroKey.trimmingCharacters(in: .whitespacesAndNewlines)
        let v = newMacroValue.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !k.isEmpty, !v.isEmpty else { return }
        if k.contains(":") {
            setStatus("Từ tắt không được chứa dấu ':'", isError: true)
            return
        }
        let line = "\(k):\(v)"
        if macroText.isEmpty {
            macroText = line + "\n"
        } else if macroText.hasSuffix("\n") {
            macroText += line + "\n"
        } else {
            macroText += "\n" + line + "\n"
        }
        newMacroKey = ""
        newMacroValue = ""
        saveAll()
    }

    private func saveAll() {
        if let bad = badMacroLine(macroText) {
            setStatus("Lỗi gõ tắt (thiếu dấu ':'): \(bad)", isError: true)
            return
        }
        do {
            try FileManager.default.createDirectory(
                at: TuiGoConfig.configDir, withIntermediateDirectories: true)
            try macroText.write(
                to: TuiGoConfig.macroURL, atomically: true, encoding: .utf8)
            try cfg.setLaunchAtLogin(cfg.launchAtLogin)
            try cfg.save()
            setStatus("Đã lưu và áp dụng ngay", isError: false)
        } catch {
            setStatus("Lỗi ghi: \(error.localizedDescription)", isError: true)
        }
    }

    private func setStatus(_ msg: String, isError: Bool) {
        status = msg
        statusIsError = isError
    }
}

// MARK: Reusable Styled Components (macOS 12+)

private struct MascotBadge: View {
    let accent: Color

    private var mascotImage: NSImage? {
        if let url = Bundle.main.url(forResource: "logo", withExtension: "jpg") {
            return NSImage(contentsOf: url)
        }
        return nil
    }

    var body: some View {
        Group {
            if let img = mascotImage {
                Image(nsImage: img)
                    .resizable()
                    .scaledToFill()
            } else {
                Image(systemName: "keyboard.fill")
                    .font(.system(size: 18))
                    .foregroundColor(accent)
            }
        }
        .frame(width: 38, height: 38)
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .stroke(accent.opacity(0.6), lineWidth: 1.5)
        )
    }
}

private struct SectionCard<Content: View>: View {
    let title: String
    let pal: TuiGoPalette
    let content: Content

    init(title: String, pal: TuiGoPalette, @ViewBuilder content: () -> Content) {
        self.title = title
        self.pal = pal
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(pal.muted)
                .padding(.leading, 4)
            content
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(pal.card)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(pal.border, lineWidth: 1)
                )
        }
    }
}

private struct ToggleRow: View {
    let title: String
    let subtitle: String
    @Binding var isOn: Bool
    let pal: TuiGoPalette

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(pal.text)
                Text(subtitle)
                    .font(.system(size: 11))
                    .foregroundColor(pal.muted)
            }
            Spacer()
            Toggle("", isOn: $isOn)
                .labelsHidden()
                .toggleStyle(.switch)
        }
        .padding(.vertical, 4)
    }
}

private struct CardDivider: View {
    let pal: TuiGoPalette

    var body: some View {
        Rectangle()
            .fill(pal.divider)
            .frame(height: 1)
            .padding(.vertical, 6)
    }
}

private struct Keycap: View {
    let label: String
    let pal: TuiGoPalette

    init(_ label: String, pal: TuiGoPalette) {
        self.label = label
        self.pal = pal
    }

    var body: some View {
        Text(label)
            .font(.system(size: 11, weight: .semibold, design: .monospaced))
            .foregroundColor(pal.text)
            .padding(.horizontal, 7)
            .padding(.vertical, 3)
            .background(
                RoundedRectangle(cornerRadius: 5, style: .continuous)
                    .fill(pal.keycapBg)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 5, style: .continuous)
                    .stroke(pal.border, lineWidth: 1)
            )
    }
}

// First macro line without a ':' separator is invalid.
private func badMacroLine(_ text: String) -> String? {
    for raw in text.split(separator: "\n", omittingEmptySubsequences: false) {
        let line = raw.trimmingCharacters(in: .whitespaces)
        if line.isEmpty || line.hasPrefix("#") || line.hasPrefix(";") {
            continue
        }
        if !line.contains(":") { return line }
    }
    return nil
}

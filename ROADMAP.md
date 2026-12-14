# Roadmap

Cập nhật lần cuối: 2026-12-14. Đây là kế hoạch công khai, không phải cam kết thời hạn cứng — thứ tự có thể đổi theo báo cáo lỗi từ người dùng.

## Đang chạy

- Ba dòng phát hành độc lập: `v0.x` (Windows + Linux), `mobile-v0.x` (Android + iOS), `macos-v0.x`.
- Một engine, port sang Go / Kotlin / Swift; hành vi Telex, VNI, VIQR và preedit phải khớp giữa các port.
- 5 nền tảng, 28 release tính đến thời điểm cập nhật tài liệu này.

## 90 ngày tới

1. **Windows v0.2** — giao diện tiếng Anh ([#13](https://github.com/captajn/TuiGoTiengViet/issues/13)) và HUD tối giản chỉ hiện V/E ([#14](https://github.com/captajn/TuiGoTiengViet/issues/14)).
2. **macOS** — bản ký Developer ID + notarization, thay cho ký ad-hoc hiện tại (cần Apple Developer Program; chưa có thì mô tả release vẫn ghi rõ là ad-hoc).
3. **Đồng bộ mobile** — tính năng có trên Android thì iOS có tương đương, hoặc ghi rõ khác biệt trong README thay vì bỏ qua.
4. **Tài liệu** — GIF demo ở đầu README ([#15](https://github.com/captajn/TuiGoTiengViet/issues/15)); mỗi release ghi rõ phần nào chưa được kiểm chứng trên thiết bị thật.
5. **Đóng góp** — giữ tối thiểu 3 issue `good first issue` mở để người mới có chỗ bắt đầu.

## Cân nhắc (chưa cam kết)

- AppImage/Flatpak cho Linux ngoài DEB/RPM hiện có.
- Keymap tuỳ chỉnh trên macOS/Linux (Windows đã có).
- Trang so sánh quyền riêng tư với các bộ gõ khác, mỗi khẳng định kèm nguồn kiểm chứng.

## Ngoài phạm vi

- Telemetry, tài khoản người dùng, đồng bộ đám mây.
- Tự động cập nhật trên macOS/Linux/Android/iOS — chỉ Windows có `tuigo-updater.exe` tuỳ chọn.

## Mốc đã xong

- 2026-12: giấy phép GPL-3.0-or-later, `CONTRIBUTING.md`, `SECURITY.md`, ghi công upstream UniKey `ukengine`.
- 2026-12: macOS v0.1.0 đóng gói universal, sửa crash `IMKServer`, hỗ trợ bàn phím JIS (英数/かな, `¥` → `\`).
- 2026-11: Android/iOS đạt parity cơ bản (theme, macro, swipe-to-delete trên Backspace).
- 2026-10: addon fcitx5 chế độ Sen; gói DEB/RPM.

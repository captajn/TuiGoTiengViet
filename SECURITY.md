# Báo cáo lỗ hổng bảo mật

Tui Gõ chạy cục bộ và không có telemetry, nhưng nó vẫn chạm vào những bề mặt nhạy cảm: hook bàn phím/chuột trên Windows, đọc clipboard ở chế độ Clipboard, input method trên macOS/Linux, bàn phím Android và keyboard extension trên iOS.

## Cách báo

- **Đừng** mở issue công khai cho lỗ hổng.
- Dùng tab **Security → Report a vulnerability** của repo (GitHub Security Advisories). Nếu không dùng được, mở issue ngắn yêu cầu kênh liên hệ riêng — đừng kèm chi tiết khai thác.

## Nội dung nên có

- Nền tảng, phiên bản (tag/commit), kiến trúc máy.
- Điều kiện tái hiện và tác động thực tế: đọc được gì, vượt qua ranh giới nào.
- PoC tối thiểu nếu có.

## Phạm vi

Trong phạm vi:

- Thực thi mã hoặc leo thang quyền qua hook bàn phím/updater/IME.
- Rò rỉ nội dung gõ hoặc clipboard ra khỏi máy.
- Bypass cơ chế khôi phục clipboard.
- Asset phát hành bị thay thế hoặc chữ ký không khớp với mô tả release.

Ngoài phạm vi: lỗi cần quyền quản trị sẵn có trên máy, tấn công vật lý, và lỗi thuộc hệ điều hành hoặc bộ gõ khác.

## Cam kết

- Phản hồi trong khoảng 7 ngày.
- Sửa trong bản phát hành kế tiếp khi khả thi; chỉ hỗ trợ bản mới nhất.
- Ghi công người báo nếu bạn muốn.

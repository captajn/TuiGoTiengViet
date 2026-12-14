# Đóng góp cho Tui Gõ

Cảm ơn bạn đã quan tâm. Đây là bộ gõ tiếng Việt chạy trên năm nền tảng, nên một thay đổi nhỏ ở engine cũng có thể ảnh hưởng nhiều bản port.

## Trước khi viết code

- Mở issue mô tả vấn đề hoặc đề xuất trước khi làm thay đổi lớn (engine, hook bàn phím, giao diện, định dạng cấu hình).
- Với lỗi, kèm: nền tảng + phiên bản, ứng dụng đang gõ, cách tái hiện, ảnh chụp nếu có. App cố ý không ghi log chẩn đoán, nên mô tả tay càng chi tiết càng tốt.
- Không mở issue công khai cho lỗi bảo mật — xem [SECURITY.md](SECURITY.md).

## Quy ước

- Nhánh: `feat/<mô-tả>` hoặc `fix/<mô-tả>`.
- Commit: mở đầu bằng phạm vi, theo lịch sử repo — `Windows: ...`, `macOS: ...`, `app: ...`, `ios: ...`, `android: ...`, `linux: ...`.
- Giữ các bản port đồng bộ: thay đổi hành vi Telex/VNI/VIQR, macro hoặc preedit thì cập nhật Go, Kotlin và Swift trong cùng PR, hoặc ghi rõ lý do lệch.
- Không thêm log chẩn đoán, telemetry hay HTTP client vào app xử lý gõ; updater Windows tùy chọn là ngoại lệ duy nhất.
- Không đổi tên khoá `tuigo.ini`, định dạng `macro.txt`/`keymap.txt` mà không có đường migrate cho người dùng đang chạy.

## Kiểm chứng trước khi gửi PR

Chạy script tương ứng với nền tảng bạn chạm vào (chi tiết ở README, mục Kiểm chứng):

~~~powershell
python -P scripts/check-no-diagnostics.py
powershell -File scripts/check-diagnostics.ps1
powershell -File scripts/check-mobile.ps1
~~~

~~~sh
sh scripts/check-ios.sh      # cần macOS + Xcode
sh scripts/check-macos.sh    # cần macOS + Xcode
sh scripts/check-linux.sh    # cần Ubuntu + IBus/fcitx5
~~~

Trong PR, ghi rõ: đã chạy gì, kết quả, phần nào chưa kiểm chứng được và vì sao. Build xanh hoặc unit test không chứng minh bàn phím render đúng — nếu chạm vào giao diện, kèm ảnh chụp.

## Pull request

- Một PR một việc; mô tả theo hướng "vấn đề → cách sửa → bằng chứng".
- Để ngoài PR những thay đổi không liên quan (format lại file, đổi theme không được yêu cầu).
- Nêu rõ nếu hành vi thay đổi với người dùng đang dùng: migrate cấu hình, đổi phím tắt, đổi định dạng file.

## Giấy phép

Đóng góp được phát hành theo `GPL-3.0-or-later`, cùng giấy phép của repo. Bằng việc gửi PR, bạn đồng ý điều đó và xác nhận mình có quyền đóng góp phần code đó (không copy từ dự án có giấy phép không tương thích).

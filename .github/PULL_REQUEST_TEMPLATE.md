## Việc này làm gì

<!-- Một đoạn ngắn: thay đổi gì, vì sao. Link issue liên quan nếu có. -->

## Nền tảng bị ảnh hưởng

- [ ] Windows (`app/`)
- [ ] Android (`android/`)
- [ ] iOS / iPadOS (`ios/`)
- [ ] macOS (`macos/`)
- [ ] Linux (`linux/`, `fcitx5/`)

## Đã kiểm tra

- [ ] `cd app && go test ./...` (nếu có thay đổi Go)
- [ ] `python -P scripts/check-no-diagnostics.py` (không thêm log chẩn đoán / telemetry / HTTP client vào đường xử lý gõ)
- [ ] Đã build/chạy thử trên nền tảng bị ảnh hưởng — ghi rõ thiết bị hoặc hệ điều hành
- [ ] Không thêm file build, binary, khoá ký hay dữ liệu người dùng vào commit

## Ghi chú cho người review

<!-- Ảnh/GIF trước–sau, giới hạn đã biết, phần chưa kiểm chứng được. -->

# AC & Test Cases (Tối giản)

## 1. AC chính
- AC-01: Tìm kiếm 1 nguyên liệu (vd: trứng) trả kết quả phù hợp.
- AC-02: Tìm kiếm nhiều nguyên liệu (vd: trứng, cà chua) trả kết quả phù hợp.
- AC-03: Card kết quả có tên, ảnh, nguyên liệu, hướng dẫn ngắn.
- AC-04: Loading state hiển thị khi xử lý.
- AC-05: Empty state + gợi ý tìm lại khi không có kết quả.
- AC-06: Error state + nút Retry khi lỗi mạng/API.
- AC-07: Lịch sử tìm kiếm xuất hiện khi focus input, chọn lại được.
- AC-08: Cache hit trả kết quả nhanh.
- AC-09: TTL cache hết hạn thì lấy dữ liệu mới.
- AC-10: Offline fallback có cache thì hiển thị, không có thì báo lỗi.

## 2. Checklist kiểm thử
- [x] TC-01: Tìm kiếm nguyên liệu đơn
- [x] TC-02: Tìm kiếm nhiều nguyên liệu
- [x] TC-03: Kiểm tra input rỗng
- [x] TC-04: Kiểm tra loading state
- [x] TC-05: Kiểm tra empty state
- [x] TC-06: Kiểm tra error state và Retry
- [x] TC-07: Kiểm tra lịch sử tìm kiếm
- [x] TC-08: Kiểm tra cache hit
- [x] TC-09: Kiểm tra cache hết hạn
- [x] TC-10: Kiểm tra offline fallback

## 3. Nhật ký test
- Tester: Antigravity (Browser Subagent) & Flutter Test
- Ngày: 2026-05-05
- Môi trường: Chrome (Web) & Unit Test
- Kết quả: Tất cả PASS
- Ghi chú lỗi: Cần cải thiện UX (không lưu partial query) và ảnh placeholder.

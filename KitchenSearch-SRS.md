# SRS - Kitchen Search (Tối giản)

## 1. Tổng quan
- Ứng dụng tìm món ăn theo nguyên liệu, dùng dữ liệu mock JSON.
- Hỗ trợ cache, offline fallback và 4 trạng thái UI.

## 2. Yêu cầu chức năng
- FR-01: Tìm kiếm 1+ nguyên liệu; Enter hoặc nút Tìm.
- FR-02: Card hiển thị tên, ảnh, nguyên liệu, hướng dẫn ngắn.
- FR-03: Loading state khi xử lý.
- FR-04: Empty state + gợi ý tìm lại.
- FR-05: Error state + Retry.
- FR-06: Lịch sử tối đa 5 từ khóa, chọn lại nhanh.
- FR-07: Cache kết quả, ưu tiên cache hit khi tìm lại.
- FR-08: Offline fallback: có cache thì hiển thị, không có thì báo lỗi.

## 3. Phi chức năng
- NFR-01: Cache hit <= 100ms.
- NFR-02: Hoạt động trên trình duyệt hiện đại.
- NFR-03: Trạng thái UI rõ ràng.
- NFR-04: Tách module models/services/pages.

## 4. Dữ liệu
- Recipe: id, name, image, ingredients[], shortInstructions.

## 5. Quy tắc nghiệp vụ
- BR-01: Trim khoảng trắng đầu/cuối.
- BR-02: Query tối đa 50 ký tự.
- BR-03: Lưu tối đa 5 từ khóa gần nhất.
- BR-04: Offline chỉ hiển thị dữ liệu đã cache.
- BR-05: TTL cache 7 ngày.

## 6. Tham chiếu nhanh
- [KitchenSearch-AC-TestCases.md](KitchenSearch-AC-TestCases.md)
- [KitchenSearch-Progress.md](KitchenSearch-Progress.md)

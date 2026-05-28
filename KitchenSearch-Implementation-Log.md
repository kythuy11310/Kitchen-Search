# Kitchen Search - Implementation Log (Tối giản)

## Mục đích
Ghi nhanh các quyết định kỹ thuật và mốc triển khai chính.

## Mốc chính
- 2026-04-20: Hoàn tất UI cơ bản + load dữ liệu mock.
- 2026-05-05: Cập nhật search nhiều nguyên liệu, cache TTL và lịch sử tìm kiếm.

## Quyết định kỹ thuật
- Normalize tiếng Việt không dấu khi search.
- Multi-keyword theo AND (tách bằng dấu phẩy/khoảng trắng).
- Cache: tối đa 5 từ khóa, TTL 7 ngày, không lưu empty.
- Offline: ưu tiên cache exact, có thể fallback gần đúng.

## Tham chiếu
- [KitchenSearch-SRS.md](KitchenSearch-SRS.md)
- [KitchenSearch-AC-TestCases.md](KitchenSearch-AC-TestCases.md)
- [KitchenSearch-Progress.md](KitchenSearch-Progress.md)

# Kitchen Search — Roadmap: Chức năng mới & Cải thiện UI/UX

> Phân tích dựa trên: SRS, mock-recipes.json (40 món), code hiện tại, và kết quả dry-run test.

---

## A. Vấn đề UI/UX hiện tại cần sửa ngay

### 1. 🖼️ Ảnh món ăn — Random placeholder (Nghiêm trọng nhất)

**Hiện trạng:** Dùng `picsum.photos/seed/r001/640/480` → trả về ảnh phong cảnh, túi xách, sóng biển... không liên quan đến món ăn.

**Giải pháp đề xuất:**
- **Cách 1 (Nhanh):** Dùng emoji thay ảnh — `🍳` cho trứng, `🐔` cho gà, `🍤` cho tôm, `🐟` cho cá... Tạo widget hiển thị emoji lớn trên nền gradient theo loại món.
- **Cách 2 (Tốt hơn):** Thêm trường `category` vào mock data (ví dụ: "trứng", "gà", "tôm", "rau"), dùng local asset ảnh cho mỗi category.
- **Cách 3 (Tối ưu):** Generate ảnh minh họa cho từng nhóm món bằng AI tool, lưu vào `assets/images/`.

### 2. 📐 Layout Card kết quả — Thiếu sự tinh tế

**Hiện trạng:** Card chỉ có ảnh + 3 dòng text (tên, nguyên liệu, hướng dẫn) — rất basic.

**Đề xuất cải thiện:**
- Thêm **chip/tag nguyên liệu** thay vì text thuần (dễ scan hơn)
- Highlight nguyên liệu trùng với từ khóa search (màu nhấn)
- Thêm icon loại món (🍲 canh, 🍳 xào, 🔥 kho, 🥗 nướng...)
- Bo tròn ảnh, thêm shadow cho card
- Thêm animation khi card xuất hiện (fade-in / slide-up)

### 3. 🔍 Search bar — Thiếu feedback trực quan

**Đề xuất:**
- Thêm icon 🔍 trong ô search (prefix icon)
- Nút "Xóa" (clear) khi ô có text
- Gợi ý placeholder đổi liên tục: "Thử tìm: trứng, cà chua" → "Thử tìm: tôm" → ...
- Hiển thị **số kết quả** sau khi search: "Tìm thấy 3 món ăn"

### 4. 🎨 Theme & Typography — Quá mặc định

**Hiện trạng:** Dùng Material 3 mặc định, font hệ thống, chỉ có 1 màu seed `#0B6E4F`.

**Đề xuất:**
- Thêm Google Font (ví dụ: **Nunito** hoặc **Be Vietnam Pro** cho tiếng Việt đẹp)
- Dark mode support (toggle)
- Gradient cho AppBar thay vì solid color
- Màu nền nhẹ (off-white / warm gray) thay vì trắng tinh

### 5. 🧭 Cache panel & Offline toggle — Chiếm quá nhiều không gian

**Hiện trạng:** Cache panel + offline toggle + info banner LUÔN hiển thị → kết quả search bị đẩy xuống rất xa.

**Đề xuất:**
- Thu gọn cache panel vào một **bottom sheet** hoặc **expandable panel** (mặc định đóng)
- Hoặc chuyển vào **drawer/settings** — user thường không cần nhìn cache debug info
- Info banner chỉ hiển thị tạm 3-5 giây rồi tự ẩn (auto-dismiss)

### 6. 📱 Responsive — Chưa tối ưu cho mobile vs desktop

**Đề xuất:**
- Card kết quả dạng **grid 2 cột** trên màn hình rộng (web/tablet)
- Card dạng **list 1 cột** trên mobile
- Search bar responsive: full-width trên mobile, centered max-width trên desktop

---

## B. Chức năng mới đề xuất (theo mức ưu tiên)

### Data / Mock API Updates (Đã thực hiện 2026-05-05)
- [x] Thêm trường `category` vào `mock-recipes.json` bằng script Python làm nền tảng cho tính năng Lọc (F4).
- [x] Bổ sung 10 món ăn đặc trưng miền Bắc/Việt Nam (Bún chả, Phở bò, Chả cá, Xôi xéo...), nâng tổng số lên 50 món.
- [x] Đã parse trường `category` vào `Recipe` model và hiển thị lên `RecipeDetailPage`.

### UX Updates (Đã thực hiện 2026-05-05)
- [x] Sửa luồng tìm kiếm: Bỏ màn hình trống lúc mới mở app, mặc định hiển thị toàn bộ 50 món ăn.
- [x] Cho phép Filter chips hoạt động song song hoặc độc lập với thanh tìm kiếm (bấm chọn danh mục xem ngay món ăn mà không cần gõ từ khóa).

### Ưu tiên cao 🔴

| # | Chức năng | Mô tả | Lý do |
|---|-----------|-------|-------|
| F1 | **Chi tiết món ăn** | Tap vào card → mở trang chi tiết với ảnh lớn, nguyên liệu đầy đủ, hướng dẫn step-by-step | Đây là flow tự nhiên nhất mà user mong đợi. Hiện tap vào card không có gì xảy ra |
| F2 | **Highlight từ khóa** | Tô đậm nguyên liệu match trong card kết quả | Giúp user nhanh chóng thấy tại sao món đó xuất hiện |
| F3 | **Số lượng kết quả** | Hiển thị "Tìm thấy N món ăn" sau khi search | Feedback cơ bản mà mọi search UI cần có |

### Ưu tiên trung bình 🟡

| # | Chức năng | Mô tả |
|---|-----------|-------|
| F4 | **Lọc theo loại** (Đã làm) | Filter chips: Tất cả / Xào / Kho / Canh... giúp lọc danh sách kết quả trực tiếp. |
| F5 | **Gợi ý nguyên liệu** | Autocomplete khi gõ: gõ "tr" → gợi ý "trứng", "trà"... từ tập nguyên liệu có sẵn |
| F6 | **Sắp xếp kết quả** | Theo tên A-Z, theo số nguyên liệu khớp (relevance) |
| F7 | **Yêu thích / Bookmark** | Tap ❤️ để lưu món yêu thích, xem lại trong tab riêng |

### Ưu tiên thấp 🟢

| # | Chức năng | Mô tả |
|---|-----------|-------|
| F8 | **Chia sẻ món ăn** | Share link/text món ăn |
| F9 | **Chế độ random** | Nút "Hôm nay ăn gì?" → random 1 món |
| F10 | **Thống kê nguyên liệu** | Hiển thị tag cloud nguyên liệu phổ biến trên trang chủ |

---

## C. Lộ trình đề xuất

### Sprint 1: UI/UX Polish (Đã hoàn thành)
- [x] Sửa ảnh placeholder → emoji/category icon
- [x] Thêm prefix icon + clear button cho search bar
- [x] Hiển thị "Tìm thấy N món"
- [x] Thu gọn cache panel (collapse mặc định)
- [x] Card animation (fade-in)
- [x] Responsive grid layout

### Sprint 2: Core Features
- [x] Trang chi tiết món ăn (F1)
- [x] Lọc theo loại ngay trên trang chủ (F4)
- [ ] Highlight từ khóa (F2)
- [ ] Autocomplete nguyên liệu (F5)
- [ ] Google Font (Be Vietnam Pro)

### Sprint 3: Enhanced UX
- [ ] Yêu thích / Bookmark (F7)
- [ ] "Hôm nay ăn gì?" random (F9)
- [ ] Dark mode

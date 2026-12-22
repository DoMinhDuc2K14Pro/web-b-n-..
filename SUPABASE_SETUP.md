# Supabase setup — Hải Tặc Store 7S

Các file đã được đưa vào repository. **Backend chưa hoạt động cho đến khi bạn kết nối Supabase, chạy SQL và điền project key.** Không có mật khẩu quản trị hay service-role key nào được lưu trong GitHub.

## 1. Tạo / kết nối dự án Supabase
1. Tạo project tại https://supabase.com/dashboard (hoặc kết nối plugin Supabase trong ChatGPT để mình có thể thao tác trực tiếp).
2. Trong Project Settings → API, lấy Project URL và anon/publishable key.
3. Điền hai giá trị vào `supabase-config.js`. Chỉ dùng anon/publishable key ở trình duyệt; tuyệt đối không đưa service_role key vào GitHub.

## 2. Tạo database và chính sách bảo mật
1. Mở Supabase → SQL Editor.
2. Chạy toàn bộ nội dung `supabase/schema.sql`.
3. Kiểm tra các bảng `profiles`, `products`, `orders`, `order_items`, `admin_login_guard`.

## 3. Deploy cổng đăng nhập Admin
Cài Supabase CLI, đăng nhập và chạy từ thư mục repository:
```bash
supabase link --project-ref YOUR_PROJECT_REF
supabase secrets set SUPABASE_URL=https://YOUR_PROJECT.supabase.co SUPABASE_ANON_KEY=YOUR_ANON_KEY SUPABASE_SERVICE_ROLE_KEY=YOUR_SERVICE_ROLE_KEY
supabase functions deploy admin-login --no-verify-jwt
```
Service-role key chỉ được lưu trong Supabase Function secrets, không đưa vào frontend hoặc GitHub. Hàm admin-login kiểm tra khóa trước khi xác thực và khóa email sau 3 lần sai. Khóa không tự hết hạn.

## 4. Tạo tài khoản quản trị
1. Mở `auth.html`, chọn tab **Đăng ký**.
2. Đăng ký riêng từng email `phamminhkhang2014@gmail.com` và `dangloan188@gmail.com`, điền họ tên, username và mật khẩu.
3. Mở hộp thư của từng email, bấm liên kết xác minh.
4. Trigger `handle_new_user` tự gán role `admin` cho đúng hai email được allowlist; tài khoản khác mặc định là `member`.
5. Truy cập `admin-login.html` để đăng nhập. Hãy dùng mật khẩu mới, riêng biệt và mạnh; không dùng mật khẩu đã chia sẻ trong hội thoại làm mật khẩu lâu dài.

## 5. Mở khóa thủ công sau 3 lần sai
Supabase → Table Editor → `admin_login_guard`. Với email bị khóa, xóa dòng tương ứng hoặc đặt `failed_attempts=0`, `locked_at=NULL`. Chỉ người có quyền quản trị dự án Supabase mới làm được.

## Trang
- `hai-tac-store.html`: cửa hàng
- `auth.html`: đăng ký / đăng nhập thành viên
- `admin-login.html`: cổng đăng nhập admin
- `admin-panel.html`: dashboard quản trị

## Bảo mật và giới hạn hiện tại
- Mật khẩu do Supabase Auth quản lý và băm; ứng dụng không lưu mật khẩu thô. “Ghi nhớ đăng nhập” dùng phiên Supabase được lưu trên thiết bị.
- Không cấp quyền admin qua form đăng ký; tài khoản đầu tiên được nâng quyền thủ công trong SQL.
- RLS bảo vệ dữ liệu theo user và role. Admin panel có thống kê, quản lý sản phẩm (thêm/sửa/ẩn), cập nhật trạng thái đơn và xem thành viên.
- Đơn hàng hiện cần được tạo bởi luồng checkout có xác thực; giao diện catalog cũ vẫn tạo đơn nháp để sao chép, chưa tự gửi vào database.
- Hai email quản trị đã được allowlist trong trigger và chỉ được tạo profile Admin khi đăng ký bằng đúng email. Cần xác minh email trước khi sử dụng. Tiếp tục kiểm thử RLS, SMTP, khôi phục mật khẩu và backup trước khi mở công khai.

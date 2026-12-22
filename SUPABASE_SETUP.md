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

## 4. Tạo tài khoản quản trị đầu tiên
1. Mở `auth.html` và đăng ký bằng email mà bạn sở hữu, xác minh email nếu Supabase yêu cầu.
2. Supabase → Authentication → Users, sao chép UUID của tài khoản vừa tạo.
3. Trong SQL Editor, chạy:
```sql
update public.profiles set role='admin'
where id='DAN-UUID-TAI-KHOAN-VAO-DAY';
```
4. Truy cập `admin-login.html` để đăng nhập. Không dùng mật khẩu đã gửi trong cuộc trò chuyện làm mật khẩu lâu dài; hãy đặt mật khẩu mới, riêng biệt và mạnh.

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
- Sau khi kết nối backend, cần rà soát và kiểm thử chính sách RLS, email confirmation, SMTP, khôi phục mật khẩu và backup trước khi mở công khai.

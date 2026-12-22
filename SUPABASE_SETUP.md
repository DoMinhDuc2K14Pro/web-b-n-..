# Supabase setup — Hải Tặc Store 7S

Backend Supabase đã được tạo và kết nối. Cấu hình công khai nằm trong `supabase-config.js`; tuyệt đối không đưa service-role/secret key vào GitHub.

## 1. Tạo / kết nối dự án Supabase
1. Tạo project tại https://supabase.com/dashboard (hoặc kết nối plugin Supabase trong ChatGPT để mình có thể thao tác trực tiếp).
2. Trong Project Settings → API, lấy Project URL và anon/publishable key.
3. Điền hai giá trị vào `supabase-config.js`. Chỉ dùng anon/publishable key ở trình duyệt; tuyệt đối không đưa service_role key vào GitHub.

## 2. Database và chính sách bảo mật
Database đã được tạo. Các bảng `profiles`, `products`, `orders`, `order_items`, `admin_login_guard` đang được sử dụng. Không chạy lại toàn bộ seed trên dữ liệu đang có nếu chưa kiểm tra trùng lặp.

## 3. Deploy cổng đăng nhập Admin
Các Edge Function `admin-login` và `member-login` đã được deploy trên Supabase. Không cần tự deploy lại khi chỉ sử dụng website. Service/secret key được giữ ở phía máy chủ, không lưu trong GitHub.

## 4. Tài khoản quản trị
Hai email `phamminhkhang2014@gmail.com` và `dangloan188@gmail.com` được allowlist trong trigger, tự nhận role `admin` khi tạo tài khoản. Người dùng phải xác minh email trước khi đăng nhập. Mỗi tài khoản cần username riêng, không trùng nhau.

## 5. Mở khóa thủ công
 sau 3 lần sai
Supabase → Table Editor → `admin_login_guard`. Với email bị khóa, xóa dòng tương ứng hoặc đặt `failed_attempts=0`, `locked_at=NULL`. Chỉ người có quyền quản trị dự án Supabase mới làm được.

## Trang
- `hai-tac-store.html`: cửa hàng
- `auth.html`: đăng ký / đăng nhập thành viên
- `admin-login.html`: cổng đăng nhập admin
- `admin-panel.html`: dashboard quản trị

## Luồng tài khoản và lưu ý
- Mật khẩu do Supabase Auth quản lý và băm; website không lưu mật khẩu thô.
- Đăng nhập thành viên bằng email hoặc username. Lựa chọn ghi nhớ dùng localStorage; bỏ chọn sẽ dùng sessionStorage.
- Khi đăng ký, Supabase gửi thư xác minh. Nút gửi lại có thời gian chờ để tránh lỗi giới hạn 60 giây; kiểm tra Inbox và Spam.
- Admin Login kiểm tra email xác minh trước khi tính số lần sai. Chỉ sai mật khẩu sau khi email đã xác minh mới tăng bộ đếm; đủ 3 lần sẽ khóa đến khi khôi phục thủ công.
- RLS bảo vệ dữ liệu theo user và role. Admin panel có thống kê, quản lý sản phẩm, trạng thái đơn và thành viên.
- Trước khi mở rộng người dùng thật, nên thiết lập Site URL và Redirect URLs chính xác trong Supabase → Authentication → URL Configuration và dùng SMTP riêng để tăng độ tin cậy gửi thư.

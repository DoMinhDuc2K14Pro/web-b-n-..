# Đặc Sản Thanh Hoá Tại Hà Nội

Website giới thiệu thực đơn và hỗ trợ ghi nhận đơn hàng cho cửa hàng đặc sản Thanh Hoá tại Hà Nội.

## Các trang
- `index.html`: trang giới thiệu, thực đơn, tìm kiếm món, giỏ hàng và liên hệ.
- `admin.html`: trang quản trị với sổ đơn hàng, sổ chi phí, báo cáo doanh thu theo tháng/năm và sao lưu dữ liệu.

## Đưa website lên GitHub Pages
1. Mở **Settings → Pages**.
2. Tại **Build and deployment**, chọn **Deploy from a branch**.
3. Chọn nhánh **main**, thư mục **/(root)** rồi nhấn **Save**.
4. Sau khi Pages triển khai xong, mở địa chỉ website trong mục Pages. Trang quản trị nằm ở đường dẫn `/admin.html`.

## Cách dùng trang quản trị
- Mở đường dẫn `/admin.html` trên website.
- Đăng nhập bằng mật khẩu chủ cửa hàng đã thiết lập.
- Nhập các đơn đến từ điện thoại, Facebook hoặc Zalo vào mục **Đơn hàng**.
- Cập nhật trạng thái; chỉ đơn **Đã giao** được tính vào doanh thu.
- Ghi nguyên liệu, bao bì, giao hàng và khoản chi khác trong mục **Chi phí**.
- Xem số liệu ở **Tổng quan** hoặc **Báo cáo tháng**.
- Tải tệp sao lưu JSON định kỳ; có thể xuất sổ đơn hàng CSV.

## Giới hạn quan trọng của bản hiện tại
- Đây là website tĩnh. Đơn khách chọn trên trang bán hàng chưa tự động chuyển vào sổ quản trị; chủ shop cần ghi nhận đơn nhận từ Zalo/Facebook/điện thoại.
- Đơn hàng và chi phí được lưu trong localStorage của trình duyệt trên thiết bị đang dùng. Dữ liệu không tự đồng bộ giữa các máy và có thể mất khi xoá dữ liệu trình duyệt.
- Màn hình đăng nhập hiện chỉ là lớp khóa tiện dụng phía trình duyệt, không phải xác thực máy chủ. Không nên dùng bản này để lưu thông tin nhạy cảm hoặc mở quyền quản trị cho nhiều người.
- Muốn có tài khoản quản trị an toàn, dữ liệu đồng bộ nhiều thiết bị, phân quyền nhân viên và tự động nhận đơn trực tuyến, cần bổ sung backend, cơ sở dữ liệu và xác thực phía máy chủ.

## Thông tin cửa hàng
- Nhóm Zalo: https://zalo.me/g/tdfhni023
- Hotline: 0973 449 270
- Địa chỉ theo menu: Số nhà 12, ngõ 62, ngách 39 Trần Quý Cáp, Hà Nội.


## HaiTacStore7S (cửa hàng game)
- Trang cửa hàng: `hai-tac-store.html`.
- Tài khoản khách: `auth.html`; quản trị: `admin-login.html` và `admin-panel.html`.
- Trang hỗ trợ: `faq.html`, `terms.html`, `privacy.html`, `404.html`.
- Khách chọn món, nhập thông tin liên hệ và User ID game, đăng nhập rồi gửi đơn. Hàm Supabase `create_order` kiểm tra sản phẩm còn hoạt động và tính lại giá từ cơ sở dữ liệu.
- Khách có thể xem 20 đơn gần nhất của tài khoản trong giỏ hàng. Quản trị xem ghi chú khách và cập nhật trạng thái trong bảng điều khiển.
- Giỏ hàng được lưu trên thiết bị bằng localStorage. Dữ liệu đơn hàng được lưu trên Supabase; không lưu mật khẩu game hoặc mã OTP vào ghi chú đơn.
- Website chưa có cổng thanh toán trực tuyến. Shop cần xác nhận đơn và hướng dẫn thanh toán riêng.
- Không đưa Supabase service-role/secret key vào mã trình duyệt. Chỉ dùng publishable key ở `supabase-config.js`.

Lưu ý triển khai:
- GitHub Pages của repo đang có một website cũ ở `index.html`; trang HaiTacStore7S được mở bằng `/hai-tac-store.html`. Không thay index gốc để tránh ghi đè website còn lại.
- Khi đổi tên repo hoặc domain, cần cập nhật canonical URL, Open Graph URL, sitemap và URL redirect trong Supabase Auth.
- Trước khi dùng thật, hãy thử: đăng ký/xác minh email, đăng nhập, gửi một đơn thử, kiểm tra đơn trong Admin, cập nhật trạng thái và kiểm tra lịch sử đơn phía khách.

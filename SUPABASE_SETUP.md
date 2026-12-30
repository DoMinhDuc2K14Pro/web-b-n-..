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

## 4A. Đăng ký thành viên không cần email
- Thành viên tạo tài khoản bằng họ tên, tên đăng nhập và mật khẩu; không cần nhập email hoặc xác minh email.
- Hàm Edge Function `member-register` tạo tài khoản Supabase Auth ở phía máy chủ. Để Supabase Auth hoạt động mà không thu email người dùng, backend dùng một địa chỉ nội bộ thuộc miền `.invalid`; đây không phải địa chỉ email liên hệ và không nhận thư.
- Người dùng đăng nhập bằng tên đăng nhập hoặc email cũ. Các tài khoản email đã có vẫn tiếp tục hoạt động.
- Giới hạn đăng ký: tối đa 5 lần mỗi địa chỉ mạng trong một giờ, dùng mã băm địa chỉ mạng; bảng giới hạn không cấp quyền đọc/ghi cho `anon` hoặc `authenticated`.
- Tài khoản mới không có email khôi phục. Khi quên mật khẩu, người dùng cần liên hệ quản trị viên để được hỗ trợ. Không thể tự gửi liên kết đặt lại mật khẩu cho tài khoản không có email.
- Tài khoản quản trị vẫn được tạo qua luồng mời quản trị riêng, không qua biểu mẫu đăng ký thành viên.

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


## Luồng đặt hàng của HaiTacStore7S

- Trang công khai là `hai-tac-store.html`; khách có thể xem bảng giá và thêm sản phẩm vào giỏ.
- Giỏ hàng được lưu cục bộ trên thiết bị để giữ lựa chọn khi khách chuyển sang đăng nhập.
- Khi gửi đơn, trình duyệt gọi RPC `public.create_order(p_items jsonb, p_customer_note text)`.
- RPC yêu cầu `auth.uid()`, kiểm tra hồ sơ không bị khóa, giới hạn số dòng/số lượng, kiểm tra sản phẩm còn hoạt động và tự tính tổng theo `products.price_vnd` ở máy chủ.
- RPC ghi `orders` và `order_items`; ghi chú đơn chứa tên người nhận, tên nhân vật/User ID game và số điện thoại/Zalo.
- Khách xem tối đa 20 đơn gần nhất trong giỏ hàng. Admin xem ghi chú khách tại mục Đơn hàng và cập nhật trạng thái.
- Đã xác minh quyền thực thi hiện tại: `anon` không được gọi `create_order`; `authenticated` được gọi. RLS đang bật trên `products`, `orders` và `order_items`.
- Không đưa service-role key vào trình duyệt. Chỉ publishable key được phép xuất hiện trong `supabase-config.js`.

Để kiểm tra sau khi thay đổi cấu hình Auth, hãy thêm URL GitHub Pages của dự án vào danh sách Redirect URLs, bao gồm:
`https://dominhduc2k14pro.github.io/web-b-n-../auth.html`
và
`https://dominhduc2k14pro.github.io/web-b-n-../reset-password.html`.

Lưu ý: Website chưa tích hợp cổng thanh toán, email thông báo đơn tự động hoặc đồng bộ giỏ hàng giữa nhiều thiết bị.

## Bảng giá trái mới
Đã đồng bộ từ bảng giá shop gửi ngày 28/12/2026. Danh sách đang hiển thị 18 trái, đơn vị 1 trái:
- Shadow 25.000đ; Blizzard 25.000đ; Buddha - Phật Tổ 30.000đ; Gravity 30.000đ; Portal 30.000đ; Mammoth - Ma Mút 30.000đ.
- Pain 30.000đ; Spirit - Linh Hồn 37.000đ; Dough (Mochi - Bột) 45.000đ; T-Rex - Khủng Long 45.000đ; Gas 45.000đ; Lightning - Trái Lôi 50.000đ.
- Tiger - Hổ (Báo Đốm cũ) 95.000đ; Yeti 95.000đ; Control - Điều Khiển 95.000đ; Venom - Độc 130.000đ; Kitsune 160.000đ; Magnet - Nam Châm 180.000đ.
- Thứ tự hiển thị được lưu trong `products.sort_order`; sản phẩm mới và hình minh họa được đồng bộ vào website.
- Lưu ý: giá vốn Mammoth trong dữ liệu cũ là 35.000đ, cao hơn giá bán mới trong ảnh (30.000đ). Món này chưa được áp dụng ưu đãi và cần shop xác nhận lại giá vốn.
- Venom đã sửa về 130.000đ; giá cũ 1.000.000.000.000.000đ là lỗi dữ liệu.

## Ưu đãi theo biên lợi nhuận
- Một vật phẩm đủ điều kiện: giảm 5%; từ hai vật phẩm đủ điều kiện: giảm tối đa 8%.
- Đang bật mức giảm tối đa 8% cho Buddha, Portal, Shadow, Blizzard, Gas, Yeti, Kitsune và Magnet; T-Rex và Lightning chỉ tối đa 5%.
- Gravity, Pain, Spirit, Tiger, Control, Mammoth, Dough, Venom và các món chưa xác nhận được biên lãi giữ nguyên giá.
- Giới hạn giảm trên mỗi sản phẩm nằm ở `products.promo_discount_cap`: 0 = không giảm, 5 = tối đa 5%, 8 = tối đa 8%. RPC `create_order` xác định lại chiết khấu từ dữ liệu máy chủ trước khi lưu đơn.
- Khi đổi giá vốn/giá bán, chỉ mở ưu đãi sau khi kiểm tra lãi còn lại; không dựa riêng vào giá bán.


## Bảo vệ lợi nhuận cho chương trình khuyến mãi
- Giá vốn nằm trong bảng riêng `public.product_costs`, không được cấp quyền đọc cho `anon` hoặc `authenticated`.
- RPC `create_order` chỉ giảm giá trái có giá vốn đã ghi nhận và luôn giữ ít nhất 5.000đ lãi gộp/trái sau giảm, trước các chi phí khác.
- Trigger tự hạ/tắt trần ưu đãi khi giá bán giảm hoặc giá vốn tăng. T-Rex và Lightning tối đa 5%; các trái đủ điều kiện còn lại tối đa 8%.
- Sản phẩm có giá bán thấp hơn giá vốn đã lưu bị chặn khi gửi đơn.
- Mammoth hiện tạm ngừng nhận đơn vì giá bán 30.000đ thấp hơn giá vốn đã lưu 35.000đ. Chỉ mở lại khi shop xác nhận giá vốn hoặc điều chỉnh giá bán.
- Giá vốn còn lại chưa được xác nhận thì không bật ưu đãi. Lãi gộp 5.000đ chưa trừ phí cổng thanh toán, chi phí quảng cáo hoặc các chi phí kinh doanh khác.


## Vòng quay May Mắn và Siêu May Mắn
- SQL cài đặt đầy đủ: `supabase/lucky-wheels.sql`; nội dung cũng đã được gộp vào cuối `supabase/schema.sql`.
- `spin_wheel('lucky')`: một lượt miễn phí mỗi ngày theo múi giờ Asia/Bangkok. Tỷ lệ: 0% 25%, 1% 35%, 2% 22%, 3% 13%, 5% 5%. Voucher trúng có hạn 7 ngày.
- `spin_wheel('super_lucky')`: một lượt miễn phí mỗi 7 ngày. Tỷ lệ: 0% 20%, 3% 35%, 5% 25%, 8% 15%, 10% 5%. Voucher trúng có hạn 14 ngày.
- Cả hai vòng đều yêu cầu đăng nhập nhưng không yêu cầu mua hàng. Giới hạn lượt được kiểm tra ở máy chủ, có khóa hồ sơ trong lúc quay.
- Mỗi voucher gắn với user_id, có mã riêng, dùng một lần và không cho anon/authenticated đọc bảng `store_spin_rewards` trực tiếp. Chỉ RPC `spin_wheel`, `get_my_spin_status` được gọi bởi authenticated.
- Khi nhập voucher trong giỏ hàng, RPC `create_order(p_items,p_customer_note,p_coupon_code)` thay thế ưu đãi tự động, không cộng dồn; voucher chỉ giảm trên trái có giá vốn trong `product_costs`.
- Máy chủ chặn đơn có giá thấp hơn giá vốn; chiết khấu voucher không thể làm lãi gộp thấp hơn 5.000đ/trái trước các chi phí khác. Nếu thay đổi giá vốn, trigger cập nhật trần khuyến mãi tự động.
- Phần thưởng 0% là lượt chưa trúng voucher. Xác suất được hiển thị ngay dưới mỗi vòng quay.
- Kiểm thử transaction đã xác nhận voucher 10% cho Buddha 30.000đ / vốn 20.000đ giảm 3.000đ, thành tiền 27.000đ, lãi gộp 7.000đ. Test được rollback, không lưu đơn/voucher thử.


## Vòng quay tính phí 5.000đ/lượt (đang khóa chờ cấu hình)
- Cả Vòng May Mắn và Siêu May Mắn đều có giá 5.000đ cho mỗi lượt. Một lần thanh toán hợp lệ cấp đúng một spin credit; khách chọn dùng credit cho một trong hai vòng. Không còn cơ chế lượt miễn phí mỗi ngày/tuần.
- SQL triển khai: `supabase/paid-spin-setup.sql`; bản đầy đủ đã được gộp vào cuối `supabase/schema.sql`.
- `public.store_wheel_settings` hiện đặt `lucky_price_vnd=5000`, `super_price_vnd=8000`, `enabled=false`. Cả giao diện và RPC đều chặn quay khi cổng thanh toán chưa bật.
- `public.store_spin_payments` lưu đơn thanh toán theo loại vòng: 5.000đ hoặc 8.000đ/lượt, trạng thái pending/paid/cancelled/expired. `public.store_spin_credits` chỉ được cộng thông qua RPC `grant_paid_spin_credit`, dành riêng cho service_role sau khi webhook xác minh chữ ký payOS, order code, số tiền và mã giao dịch.
- Mỗi lượt quay sẽ trừ một credit ở máy chủ trước khi xác định phần thưởng; không dựa vào biến phía trình duyệt. Webhook gọi lặp không được cộng credit lần hai.
- Chưa bật thanh toán thật: cần tài khoản payOS đã xác thực, payment channel và API keys (Client ID, API Key, Checksum Key) được lưu bằng Supabase Edge Function Secrets, tuyệt đối không đưa vào frontend hoặc chat.
- Chỉ bật `store_wheel_settings.enabled=true` sau khi tích hợp và thử nghiệm webhook thành công, đồng thời hoàn tất việc xác nhận thủ tục pháp lý áp dụng cho hình thức vòng quay thu phí. Trước thời điểm đó, website hiển thị 5.000đ/lượt nhưng nút quay bị khóa và không thu tiền.
- Nghị định 239/2026/NĐ-CP sửa đổi quy định về chương trình khuyến mãi có yếu tố may rủi; không tự suy luận rằng một lượt quay thu phí độc lập được phép triển khai mà chưa được rà soát pháp lý.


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


## Vòng quay tính phí và ghi nhận tiền trực tiếp

- Vòng May Mắn: 5.000đ/lượt; Vòng Siêu May Mắn: 8.000đ/lượt. Lượt thanh toán và lượt quay được tách theo vòng; không thể đổi chéo.
- Mọi lượt đều phải được cấp sau khi shop xác nhận đã nhận tiền. Hiện luồng PayOS tự động chưa triển khai hoàn chỉnh nên `store_wheel_settings.enabled=false`; website không thu tiền online. Tài khoản được admin ghi nhận tiền mặt và cộng credit riêng vẫn có thể sử dụng đúng credit đó để quay.
- `public.store_spin_credits` lưu riêng `lucky_credits` và `super_credits`. RPC `spin_wheel` trừ đúng loại lượt tương ứng.
- Tỷ lệ May Mắn: 0% 35% (7 ô), 1% 25% (5 ô), 2% 20% (4 ô), 3% 10% (2 ô), 5% 10% (2 ô). Tổng cơ hội nhận voucher: 65%. Hạn mức voucher 7.000đ/đơn.
- Tỷ lệ Siêu May Mắn: 0% 30% (6 ô), 3% 25% (5 ô), 5% 20% (4 ô), 8% 15% (3 ô), 10% 10% (2 ô). Tổng cơ hội nhận voucher: 70%. Hạn mức voucher 10.500đ/đơn.
- Giá lượt giữ nguyên: 5.000đ May Mắn và 8.000đ Siêu May Mắn. Giới hạn giảm không cộng dồn với ưu đãi tự động. Ở kịch bản bảo thủ mọi voucher trúng đều dùng hết cap, chi phí voucher kỳ vọng tối đa lần lượt là 65% × 7.000đ = 4.550đ và 70% × 10.500đ = 7.350đ, vẫn thấp hơn giá lượt.
- Khách trúng mức cao có thể nhận giảm nhiều hơn phí quay nếu đơn đủ lớn: 5% trên tối thiểu 140.000đ trái đủ điều kiện có thể đạt cap 7.000đ; 10% trên tối thiểu 105.000đ có thể đạt cap 10.500đ. Hạn mức thực nhận còn phụ thuộc biên lãi của sản phẩm trong đơn.
- RPC `create_order` chỉ áp dụng voucher cho trái có giá vốn đã xác nhận, giữ tối thiểu 5.000đ lãi gộp trên mỗi trái đủ điều kiện sau voucher, và không cộng dồn ưu đãi khác. Mammoth hoặc mặt hàng không còn đủ biên lãi sẽ không tạo thêm giảm giá.
- SQL bổ sung: `supabase/balanced-spin-odds-and-caps.sql` (chạy sau khi đã có `spin_wheel` hỗ trợ credit admin và RPC voucher-aware `create_order(jsonb,text,text)`).
- PayOS chỉ được mở sau khi có checkout, webhook xác minh chữ ký, mã đơn, số tiền, tham chiếu giao dịch và kiểm thử chống cộng lượt trùng.

## Admin xác nhận tiền mặt/chuyển khoản và cộng lượt

- Trong `admin-panel.html`, mở tab **Cộng lượt quay**. Tìm tài khoản thành viên, chọn phương thức (tiền mặt trực tiếp hoặc chuyển khoản ngân hàng), loại vòng, số lượt (1–20) và ghi chú đối soát.
- Hệ thống tự tính số tiền phải khớp: 5.000đ × số lượt May Mắn hoặc 8.000đ × số lượt Siêu May Mắn. Admin phải xác nhận đã nhận đủ tiền mặt hoặc đã đối soát thấy tiền chuyển khoản vào tài khoản trước khi gửi; khi xác nhận thành công, lượt được cộng ngay.
- RPC `admin_grant_spin_credits_by_confirmed_payment` kiểm tra `public.is_admin()`, tài khoản thành viên còn hoạt động, phương thức, số tiền và số lượt ở máy chủ. Mỗi thao tác có `idempotency_key` để chống cộng trùng khi gửi lại do lỗi mạng.
- Lịch sử `store_manual_spin_grants` lưu người nhận, admin, loại vòng, số lượt, số tiền, phương thức, ghi chú và thời gian. Bảng không mở quyền đọc trực tiếp cho trình duyệt; admin xem qua RPC `admin_list_manual_spin_grants`.
- PayOS xác minh webhook là luồng riêng; hiện checkout online vẫn tắt. Không tự coi trạng thái đơn hàng sản phẩm là đã thanh toán vòng quay.
- SQL: `supabase/admin-manual-spin-grants.sql` và `supabase/admin-confirm-spin-payments.sql`; đã gộp vào cuối `supabase/schema.sql`.

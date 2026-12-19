# HermesEnabler 2

[English](README.md) · [Tiếng Việt](README.vi.md) · [한국어](README.ko.md) · [简体中文](README.zh-CN.md) · [繁體中文](README.zh-TW.md) · [日本語](README.ja.md) · [Español](README.es.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [Português](README.pt.md)

![](image.png)

HermesEnabler chỉ hỗ trợ **watchOS 27.0–27.3 beta 1** trên Apple Watch và **iOS 17.0–27.3 cùng iOS 27.4 beta 1** trên iPhone. Nếu cả hai thiết bị đều dùng phiên bản ngoài phạm vi hỗ trợ, hãy thử [Clocky](https://github.com/pookjw/Clocky).

## Hướng dẫn (thiết bị iOS [hỗ trợ hotd0g](https://github.com/lostfnm/hotd0g)) - Thử nghiệm

Nếu Apple Watch yêu cầu bạn tiếp tục trên iPhone, hãy làm theo hướng dẫn này để đồng bộ mặt đồng hồ Hermès. Đây là tính năng thử nghiệm.

**Phiên bản iOS được hỗ trợ:** iOS 17.0–27.3, iOS 27.4 beta 1

**Giới hạn quan trọng:** đường này hiện nhắm tới tuyến đồng bộ mặt đồng hồ của watchOS 27.3 chính thức (24S310). Trên 24S310, chỉ mặt **Hermès – Faubourg Party (2025)** được báo cáo hiển thị đúng. Mặt 2026 làm `ClockFace` bị crash, năm mặt Hermès cũ hiển thị màn hình đen, và trong quá trình thử nghiệm cũng quan sát thấy crash khi chọn mặt 2025 trên watchOS 27.3 beta 1 (24S5284h). Chế độ này không có giao diện sao lưu MobileGestalt. Chỉ dùng trên Watch có thể khôi phục.

### 1. Bạn cần gì

- Apple Watch và iPhone đã ghép đôi.
- **iCloud Drive** đã được bật trên iPhone. Mở **Cài đặt → [tên bạn] → iCloud → iCloud Drive** (hoặc cài đặt ứng dụng Tệp trên iOS mới hơn) và bật lên; mở ứng dụng **Tệp** một lần.
- Máy Mac hoặc PC Windows có kết nối mạng, cáp USB cho iPhone và Apple ID của bạn.

### 2. Cài HermesEnabler trên iPhone và Watch

1. Tải IPA từ [Releases](https://github.com/pookjw/HermesEnabler/releases).
2. Cài bằng Sideloadly trên macOS hoặc WatchBridge trên Windows:
   - **macOS:** cài [Sideloadly](https://sideloadly.io), kết nối iPhone, kéo IPA vào, nhập Apple ID, tắt **Use automatic bundle ID**, đặt Bundle Identifier cố định và ký.
   - **Windows:** cài **Apple Mobile Device Service**, kết nối iPhone đã ghép nối, tải và chạy [WatchBridge](https://github.com/AdminZachary/iloader-for-windows/releases/latest), ghép nối Watch, yêu cầu **Developer Mode**, đăng nhập Apple ID, chọn IPA và cài đặt.
3. Trên iPhone, tin cậy chứng chỉ nhà phát triển trong **Cài đặt → Cài đặt chung → VPN & Quản lý thiết bị**, sau đó bật **Cài đặt → Quyền riêng tư & Bảo mật → Chế độ nhà phát triển** và khởi động lại iPhone.
4. Trên iPhone, mở ứng dụng **Watch**, vào **Watch của tôi → Ứng dụng** và cài **HermesEnabler2** lên Watch.
5. Trên Watch, mở **Cài đặt → Quyền riêng tư & Bảo mật → Chế độ nhà phát triển**, bật lên, khởi động lại và xác nhận.

Nếu bạn tự biên dịch bằng Xcode: mở [HermesEnabler2.xcodeproj](HermesEnabler2.xcodeproj), chọn Apple Watch, nhấn **Run** và làm theo hướng dẫn trên Watch. Giữ nguyên Bundle Identifier và Apple ID khi cập nhật.

### 3. Bật mặt đồng hồ bằng HermesEnabler trên iPhone

1. Giữ Watch đã ghép nối ở gần iPhone, đã mở khóa và mở **HermesEnabler** trên iPhone.
2. Đợi ứng dụng iPhone hiển thị **Checking if this iPhone can sync watch faces…**. Nếu hiện **Ready to Sync**, hãy tiếp tục. Nếu hiện **Sync Unavailable**, đường này không dùng được trên iPhone này; hãy khởi động lại iPhone và thử lại, hoặc dùng [Clocky](https://github.com/pookjw/Clocky).
3. Nhấn **Add Hermès Faces** và đọc thông báo. Ứng dụng thêm hai mục Hermès vào kho mặt đồng hồ của iPhone và xếp hàng các tin nhắn đồng bộ; mặt được chọn mặc định là **Hermès – Faubourg Party (2025)**.
4. Khởi động lại dịch vụ đồng hành trên iPhone. Cách dễ nhất cho hầu hết người dùng là khởi động lại iPhone, mở khóa rồi mở ứng dụng **Watch** một lần. Nếu có Mac kết nối với iPhone, bạn có thể chạy `scripts/reload_nanotimekitcompaniond.sh <iPhone-UDID>` từ kho mã.
5. Giữ Watch ở gần iPhone đã mở khóa và đánh thức nó. Watch sẽ chuyển sang **Hermès – Faubourg Party (2025)**. Nếu không, hãy mở ứng dụng Watch trên iPhone vài giây rồi đánh thức Watch lại.
6. Nếu mặt đồng hồ bị crash hoặc hiện đen, hãy mở ứng dụng **Watch** trên iPhone và chọn mặt khác trong **My Faces** / Face Gallery. Bạn cũng có thể xóa các mục Hermès khỏi thư viện mặt đồng hồ tại đó.

### 4. Hoàn tác thay đổi đồng bộ mặt đồng hồ

1. Mở **HermesEnabler** trên iPhone và nhấn **Remove Hermès Faces**.
2. Khởi động lại iPhone và mở ứng dụng **Watch** một lần (hoặc chạy `scripts/reload_nanotimekitcompaniond.sh <iPhone-UDID>` trên Mac).
3. Nếu Watch vẫn hiện mặt Hermès, hãy chọn mặt khác trong ứng dụng Apple Watch.

## Hướng dẫn (watchOS 27.0~27.3 beta 1)

Bật mặt đồng hồ Hermès trực tiếp trên Apple Watch. Kiểm tra phiên bản watchOS trong **Cài đặt → Cài đặt chung → Giới thiệu**.

### 1. Bạn cần gì

- Apple Watch và iPhone đã ghép đôi.
- Máy Mac hoặc PC Windows có kết nối mạng, cáp USB cho iPhone và Apple ID của bạn.
- Tệp IPA từ [Releases](https://github.com/pookjw/HermesEnabler/releases).

### 2. Cài ứng dụng từ Releases

**Trên Mac (Sideloadly):**

1. Cài [Sideloadly](https://sideloadly.io) và kết nối iPhone bằng cáp.
2. Kéo tệp IPA đã tải vào Sideloadly, nhập Apple ID, tắt **Use automatic bundle ID**, đặt Bundle Identifier cố định (ví dụ `com.yourname.HermesEnabler`) và bắt đầu ký.
3. Trên iPhone, mở **Cài đặt → Cài đặt chung → VPN & Quản lý thiết bị**, tin cậy chứng chỉ nhà phát triển, sau đó bật **Cài đặt → Quyền riêng tư & Bảo mật → Chế độ nhà phát triển** và khởi động lại iPhone.
4. Trên iPhone, mở ứng dụng **Watch**, vào **Watch của tôi → Ứng dụng** và cài **HermesEnabler2** lên Watch.
5. Trên Watch, mở **Cài đặt → Quyền riêng tư & Bảo mật → Chế độ nhà phát triển**, bật lên, khởi động lại và xác nhận.

**Trên Windows (WatchBridge):**

1. Cài **Apple Mobile Device Service** (bằng [iTunes](https://www.apple.com/itunes/) hoặc ứng dụng **Apple Devices** từ Microsoft Store).
2. Tải và giải nén `watchbridge-windows.zip` từ [WatchBridge Releases](https://github.com/AdminZachary/iloader-for-windows/releases/latest), sau đó chạy `WatchBridge.exe`. Kết nối iPhone đã ghép nối qua USB và chọn nó.
3. Ghép nối Watch, xác nhận lời nhắc tin cậy, yêu cầu công tắc **Developer Mode**, rồi trên Watch mở **Cài đặt → Quyền riêng tư & Bảo mật → Chế độ nhà phát triển**, bật lên, khởi động lại và xác nhận. Quay lại WatchBridge và nhấn **Check again**.
4. Đăng nhập bằng Apple ID, chọn IPA HermesEnabler2 và hoàn tất ký cùng cài đặt. WatchBridge cài ứng dụng iPhone trước rồi mới cài ứng dụng Watch. Sau đó mở **HermesEnabler2** trên Watch.

Nếu bạn tự biên dịch từ mã nguồn bằng Xcode: mở [HermesEnabler2.xcodeproj](HermesEnabler2.xcodeproj), chọn Apple Watch của bạn, nhấn **Run** và làm theo các bước trên màn hình Watch. Giữ nguyên Bundle Identifier và Apple ID khi cập nhật để bảo toàn bản sao lưu.

### 3. Sử dụng HermesEnabler2 trên Watch

1. Mở **HermesEnabler2** trên Watch. Màn hình đầu tiên yêu cầu tạo bản sao lưu MobileGestalt ban đầu; nhấn **Create Initial Backup**. Hãy giữ bản sao lưu này an toàn.
2. Mở **Watch Faces**, bật các tùy chọn Hermès / mặt đồng hồ bạn muốn và xác nhận các lời nhắc. Sau khi xong, ứng dụng có thể yêu cầu khởi động lại Watch hoặc Carousel.
3. Nếu mặt đồng hồ chưa hiện ngay, hãy khởi động lại Watch và kiểm tra lại thư viện mặt đồng hồ.

> Trước khi xóa ứng dụng, luôn khôi phục bản sao lưu MobileGestalt qua ứng dụng HermesEnabler2. (**MG Backups**)

## Ghi công

- [Gester](https://github.com/sasobhabha/Gester)
- [hotd0g](https://github.com/lostfnm/hotd0g)
- [worse_query](https://github.com/forcequitOS/worse_query)

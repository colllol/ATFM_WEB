# Oracle Table Transfer

Ứng dụng Windows Forms chuyển dữ liệu theo một câu `SELECT * FROM ...` của Oracle từ cơ sở dữ liệu **A** sang bảng tương ứng tại **B**. Các cột của A phải tồn tại trong B và có kiểu tương thích. Với cột ký tự cùng kiểu, B được phép có độ dài lớn hơn A; ví dụ `VARCHAR2(5)` của A có thể chuyển vào `VARCHAR2(32)` của B.

## Cấu hình

1. Sao chép `.env.example` thành `.env` trong cùng thư mục với file `.exe`.
2. Điền `HOST`, `PORT`, `SERVICE_NAME`, `USER`, `PASSWORD` riêng cho A và B theo mẫu. Tool tự tạo Oracle `DESCRIPTION` đầy đủ, tương thích với Oracle Managed Driver cũ. Hai biến chuỗi kết nối `ORACLE_A_CONNECTION_STRING` và `ORACLE_B_CONNECTION_STRING` vẫn được hỗ trợ làm phương án dự phòng.
3. Mở `OracleTableTransfer.csproj` bằng Visual Studio, chọn cấu hình `Release`, rồi Build.

## Sử dụng

1. Nhấn **Kiểm tra kết nối** cho A và B.
2. Nhập câu SQL nguồn, ví dụ:

   ```sql
   SELECT * FROM T_SCHEDULE_DAYFLIGHTS
   WHERE FLIGHTDATE >= DATE '2026-10-01'
   ```

   Công cụ tự nhận bảng sau `FROM` làm bảng đích B; có thể sửa tên bảng đích nếu cần.
3. Nhấn **Kiểm tra cấu trúc** để xem các cột giống/khác nhau. Công cụ chạy cùng câu `SELECT` trên cả A và B, sau đó hiển thị số bản ghi cần đẩy từ A và số bản ghi tại B cần xóa theo đúng điều kiện `WHERE`. B có thể bổ sung cột nullable hoặc có giá trị mặc định; khi chuyển, tool chỉ insert các cột hiện có trong A. Chênh lệch độ dài cột ký tự vẫn được cảnh báo, nhưng không chặn chuyển nếu cột B rộng bằng hoặc rộng hơn cột A.
4. Nhấn **Trigger B** để xem các trigger đang bật/tắt. Tick cột **CHỌN** để bật hoặc tắt nhiều trigger trong một lần. Danh sách có cột nhận biết trigger có dùng sequence và tên sequence. Nhấp đúp một dòng để xem toàn bộ nội dung trigger. Với trigger tự tăng ID, tick đúng một trigger rồi nhấn **Đồng bộ sequence**; công cụ sẽ đọc tất cả cặp `sequence → :NEW.cột` trong nội dung trigger và đồng bộ riêng từng sequence theo `MAX` của đúng cột tương ứng.
5. Chọn **Chuyển dữ liệu A → B**.

Mặc định công cụ thêm dữ liệu vào B. Khi bật **Xóa dữ liệu ở B theo điều kiện SELECT trước khi chép**, công cụ chỉ xóa các bản ghi B thỏa cùng điều kiện `WHERE` rồi mới chép dữ liệu A. Nếu câu `SELECT` không có `WHERE`, toàn bộ bảng B sẽ bị xóa; ứng dụng luôn hỏi xác nhận trước khi thực hiện.

Tài khoản Oracle của A cần quyền `SELECT`; tài khoản của B cần quyền `INSERT` (và `DELETE` nếu chọn xóa dữ liệu trước khi chép).
Để bật/tắt trigger, tài khoản B cần quyền `ALTER` đối với trigger tương ứng. Để đồng bộ sequence, tài khoản B cần quyền đọc sequence và `ALTER SEQUENCE`.

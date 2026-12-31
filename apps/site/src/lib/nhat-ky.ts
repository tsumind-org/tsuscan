// Nhật ký phiên bản cho người dùng (trang chủ hiện 3 mục đầu, /changelog/ hiện đủ). Mốc chưa có bản cài ghi `phatHanh: false`,
// đúng như docs/PLAN.md, không hứa ngày. Thêm bản phát hành ⇒ thêm mục đầu danh sách + gửi phiếu WEB cho website chính.
export interface MucNhatKy {
  ngay: string;      // dd/mm/yyyy
  ten: string;       // Phiên bản hoặc mốc
  phatHanh: boolean; // false = mốc phát triển, chưa có bản cài
  y: string[];
}

export const NHAT_KY: MucNhatKy[] = [
  {
    ngay: '31/12/2026', ten: '26.12.3102: hỏi trước khi mở trình duyệt, sao lưu kho lớn', phatHanh: true,
    y: ['Mọi liên kết ra ngoài app hiện địa chỉ đầy đủ và chờ bạn đồng ý rồi mới mở.',
      'App nhả camera khi màn hình "Cần cập nhật ứng dụng" hiện lên.',
      'Sao lưu có dung lượng sát mức 2 GiB: xuất và khôi phục dùng chung một cách tính.'],
  },
  {
    ngay: '14/12/2026', ten: '26.12.1402: bản chính thức đầu tiên', phatHanh: true,
    y: ['Bản chính thức đầu tiên cho Android 8 trở lên. Từ bản này app tự báo khi có bản mới và cập nhật bằng nút "Cập nhật ngay".',
      'Bút "Đánh dấu" hiện nét đúng trên mọi máy; thông báo "Hoàn tác" sau khi xoá tự ẩn sau vài giây.',
      'Màu xanh dương tươi, tab đang chọn nhìn rõ ở cả chế độ Sáng và Tối.'],
  },
  {
    ngay: '13/12/2026', ten: '26.12.1301-beta.2: sửa mở khoá vân tay', phatHanh: true,
    y: ['Android 8 và 9 bật được mở khoá bằng vân tay (trước đây công tắc bị xám dù máy đã đăng ký vân tay).',
      'Hộp xác thực vân tay hiện tiếng Việt, có nút "Dùng mã PIN".'],
  },
  {
    ngay: '11/12/2026', ten: '26.12.1101-beta.1: bản thử nghiệm Android', phatHanh: true,
    y: ['Bản cài đầu tiên cho Android 8 trở lên: quét, nhận dạng chữ tiếng Việt, kho mã hoá, sao lưu .tsubak.',
      'Kiểm và cài bản cập nhật ngay trong app; gói tải về được kiểm chữ ký trước khi cài.'],
  },
  {
    ngay: '08/12/2026', ten: 'Sao lưu .tsubak', phatHanh: false,
    y: ['Xuất toàn bộ kho ra một tệp .tsubak mã hoá bằng cụm mật khẩu bạn đặt; nhập lại trên máy khác.',
      'Xuất và nhập chạy theo luồng: kho lớn bao nhiêu cũng không cần nạp hết vào bộ nhớ.'],
  },
  {
    ngay: '04/12/2026', ten: 'Nhận dạng chữ tiếng Việt', phatHanh: false,
    y: ['Đọc chữ có dấu ngay trên máy; tìm kiếm không dấu trên mọi tài liệu.',
      'Tự đặt tên theo ngày và loại giấy tờ; danh thiếp thành danh bạ vCard.'],
  },
  {
    ngay: '04/12/2026', ten: 'Dữ liệu chỉ ở thiết bị', phatHanh: false,
    y: ['Bỏ hẳn máy chủ đồng bộ và tài khoản: ảnh, chữ và tài liệu không bao giờ rời máy.'],
  },
  {
    ngay: '02/12/2026', ten: 'Sắp xếp, ký, che thông tin', phatHanh: false,
    y: ['Thư mục, thẻ, thùng rác; chữ ký tay lưu sẵn đã mã hoá.',
      'Che thông tin xoá hẳn điểm ảnh và chữ nhận dạng bên dưới; xuất PDF tìm kiếm được, PDF đặt mật khẩu.'],
  },
  {
    ngay: '19/11/2026', ten: 'Lõi quét trên máy', phatHanh: false,
    y: ['Dò mép giấy, nắn phối cảnh, bộ lọc Tự động, Màu, Xám, Đen trắng, Khử bóng, Bảng trắng.',
      'Kho tài liệu mã hoá toàn bộ, khoá cất trong kho bảo mật của hệ điều hành; khoá app bằng PIN hoặc sinh trắc.'],
  },
];

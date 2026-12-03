import 'dart:async';

import 'library_repository.dart';

/// Mô hình OCR trong manifest nhúng lúc build (`models/manifest.toml` - mỏ neo tin cậy, ADR-0011).
final class OcrModel {
  const OcrModel({
    required this.id,
    required this.name,
    required this.url,
    required this.sizeBytes,
    required this.license,
    required this.source,
    required this.required,
    required this.installed,
  });

  final String id;
  final String name;

  /// URL tải (HTTPS, ghim commit) - chỉ tầng tải dùng, không hiện cho người dùng.
  final String url;
  final int sizeBytes;
  final String license;

  /// Trang nguồn của mô hình (hiện trong màn giấy phép).
  final String source;

  /// Cần cho OCR (dò dòng + nhận dạng dòng); mô hình khác là tùy chọn.
  final bool required;
  final bool installed;
}

/// Tiến độ tải một mô hình.
final class OcrDownloadProgress {
  const OcrDownloadProgress({required this.modelId, required this.receivedBytes, required this.totalBytes});
  final String modelId;
  final int receivedBytes;
  final int totalBytes;
  double get fraction => totalBytes <= 0 ? 0 : (receivedBytes / totalBytes).clamp(0, 1).toDouble();
}

/// Loại giấy tờ đoán từ chữ OCR (khớp `DocKindDto` của lõi Rust).
enum DocKind { citizenId, passport, driverLicense, invoice, contract, businessCard, unknown }

/// Gợi ý từ chữ OCR: loại giấy tờ + chủ thể/ngày để đặt tên (chỉ tính trên máy, không gửi đi đâu).
final class SmartInfo {
  const SmartInfo({required this.kind, required this.confidence, this.subject, this.date});
  final DocKind kind;
  final double confidence;
  final String? subject;

  /// Ngày ISO `YYYY-MM-DD` tìm thấy trong chữ.
  final String? date;

  static const unknown = SmartInfo(kind: DocKind.unknown, confidence: 0);
}

/// Engine OCR đã nạp (giữ mô hình trong bộ nhớ). Kiểu cụ thể do [OcrBackend] tạo và [LibraryRepository] dùng.
abstract interface class OcrEngine {}

/// Mọi thứ về OCR mà giao diện cần: quản lý mô hình, nạp engine, tầng thông minh trên chữ.
abstract interface class OcrBackend {
  /// `false` trên bản xem trước web (chưa có lõi Rust) ⇒ giao diện ẩn nút nhận dạng chữ.
  bool get supported;

  Future<List<OcrModel>> models();

  /// Đủ mô hình bắt buộc chưa.
  Future<bool> ready();

  /// Tải rồi cài mọi mô hình bắt buộc còn thiếu. Hủy = hủy đăng ký luồng (tệp tạm bị xóa).
  ///
  /// Lỗi: `ApiErrorKind.modelIntegrity` (tệp tải về sai sha256/kích thước), [OcrDownloadException] (mạng).
  Stream<OcrDownloadProgress> downloadRequired();

  /// Xóa mọi mô hình đã tải và giải phóng engine.
  Future<void> removeModels();

  /// Engine dùng chung (nạp lần đầu, kiểm sha256 từng mô hình). Lỗi `ApiErrorKind.modelMissing` khi chưa tải.
  Future<OcrEngine> engine();

  SmartInfo smartInfo(String text, {DocKind? hint});

  /// vCard 3.0 từ chữ danh thiếp; `null` khi không tách được tên/số/email.
  String? businessCardVcard(String text);
}

/// Lỗi tải mô hình phía mạng (không phải lỗi toàn vẹn - lỗi đó là `ApiErrorKind.modelIntegrity`).
final class OcrDownloadException implements Exception {
  const OcrDownloadException(this.reason);
  final OcrDownloadFailure reason;
  @override
  String toString() => 'OcrDownloadException($reason)';
}

enum OcrDownloadFailure { network, insecureRedirect, tooManyRedirects, httpStatus, sizeMismatch }

/// Bản web (xem trước): chưa có lõi Rust nên không có OCR.
final class UnsupportedOcrBackend implements OcrBackend {
  const UnsupportedOcrBackend();

  static const _missing = ApiError(kind: ApiErrorKind.modelMissing, detail: 'OCR chưa có trên bản web');

  @override
  bool get supported => false;
  @override
  Future<List<OcrModel>> models() async => const [];
  @override
  Future<bool> ready() async => false;
  @override
  Stream<OcrDownloadProgress> downloadRequired() => Stream.error(_missing);
  @override
  Future<void> removeModels() async {}
  @override
  Future<OcrEngine> engine() => Future.error(_missing);
  @override
  SmartInfo smartInfo(String text, {DocKind? hint}) => SmartInfo.unknown;
  @override
  String? businessCardVcard(String text) => null;
}

# PHIẾU RÀ SOÁT BẢO MẬT - P8 `.tsubak` theo luồng (bỏ trần RAM), dọn tệp mồ côi, đếm thư mục phá vòng

> Bắt buộc theo `AGENTS.md` B.1 (D3: đổi bộ đọc dữ liệu không tin cậy + mã hóa tệp tạm). Bổ sung cho
> [`20261205-p8-tsubak.md`](20261205-p8-tsubak.md) - mọi mục không nêu ở đây giữ nguyên như phiếu đó.

- **PR / nhánh**: `feat/p8-tsubak-luong`
- **Người thực hiện**: agent-scan - **Người rà soát**: agent-scan (tự rà theo mẫu) + rà độc lập subagent Opus (mục 8)
- **Ngày**: 08/12/2026
- **Quyết định liên quan**: ADR-0013 mục 2.3, ADR-0014 (bảng thuật toán), phiếu XD-0014 (tsulink `v0.13.0` = `af85e4c`),
  `docs/PLAN.md` P8 (2 việc theo rà độc lập PR #29)

## 1. Thay đổi

| Phần | Trước | Sau |
| --- | --- | --- |
| Xuất | Giải mã CẢ kho vào RAM rồi `write_file_with`; trần riêng `MAX_BACKUP_PLAIN_BYTES` 512 MiB chỉ tính tệp (không tính JSON + khung) ⇒ kho sát trần xuất được mà không nhập lại được | `write_file_from` + nguồn `VaultInput`: mỗi lần `tsubak` mở nguồn mới giải mã ĐÚNG một tệp của kho (bộ đệm `Zeroizing`, bỏ khi đọc xong). Ảnh trang chỉ giải mã khối đầu (đã xác thực AEAD) để nhận dạng đuôi tệp. Trần tổng/số tệp là của `tsubak` (áp cả xuất lẫn nhập); JSON ≤ `MAX_MODEL_BYTES` (256 MiB) và số dòng ≤ `MAX_ROWS` kiểm cả khi xuất ⇒ xuất được thì nhập được |
| Nhập | `read_file_with` nạp mọi tệp vào RAM; chặn tệp > 512 MiB theo kích thước trên đĩa, mục Deflate vẫn bung tới 2 GiB trong RAM; Android chép tối đa 1 GiB | `read_file_into` + đích `Staging`: `begin` kiểm đường dẫn theo loại (lạ ⇒ từ chối) và kích thước khai trong bản kê theo trần của kho (ảnh 200 MiB, OCR 32 MiB, chú thích 4 MiB, chữ ký 8 MiB, JSON 256 MiB) TRƯỚC byte đầu ⇒ chặn bom nén; mỗi tệp nhận xong ghi ra `staging/<id ngẫu nhiên>/` bằng mã hóa luồng v1 của kho với khóa ngẫu nhiên chỉ trong RAM, ngữ cảnh `st|<tên>` |
| Gộp | Đọc tệp từ bảng băm trong RAM | Trait `Blobs`: nạp từng tệp khi cần (giải mã tệp tạm), bỏ ngay sau khi ghi vào kho |
| Mở kho | - | `sweep_orphans`: xóa `.tsf` không còn bản ghi (`files.id` ∪ chữ ký còn sống), `.tmp` dở, thư mục `staging/` sót - CHỈ khi cũ hơn 24 giờ |
| `MergeReport` | - | `cycles_broken`: số thư mục bị đưa lên gốc để phá vòng; app báo cho người dùng |
| Android `MainActivity` | Chép tệp chọn qua SAF vào `cacheDir` tối đa 1 GiB (thấp hơn trần xuất mới) | 3 GiB ≥ cỡ tệp lớn nhất lõi xuất được ⇒ tệp xuất ở máy nào cũng nhập được |

## 2. Phân loại dữ liệu

| Dữ liệu chạm tới | Mức | Mã hóa khi lưu | Thời hạn |
| --- | --- | --- | --- |
| Tệp tạm khi nhập (`staging/`) | D3 | CÓ: luồng XChaCha20-Poly1305 v1 của kho (`stream.rs`), khóa 256 bit ngẫu nhiên chỉ trong RAM | Xóa khi lần nhập kết thúc (thành công, lỗi, hủy - `Drop`); sót do tiến trình bị giết ⇒ khóa đã mất, `sweep_orphans` xóa sau 24 giờ |
| Bản rõ một tệp trong lúc xuất/nhập | D3 | Chỉ RAM, `Zeroizing<Vec<u8>>` | Một tệp |
| Mô hình JSON | D3 | Chỉ RAM (xuất: xóa sau ghi) | Một lần xuất/nhập |

## 3. Đối chiếu rủi ro

| Rủi ro | Biện pháp |
| --- | --- |
| Bom nén / tệp độc làm cạn RAM | Kích thước từng mục kiểm ở `begin` trước byte đầu (`tsubak` ràng buộc kích thước thật với bản kê, sai ⇒ lỗi trước `end`); trần tổng 2 GiB + 100 000 mục của `tsubak`; `data` từ chối nhận quá kích thước khai |
| Ghi bản rõ ra đĩa | Không: tệp tạm là bản mã; khóa tạm không bao giờ ra đĩa |
| Tráo/sửa tệp tạm trong lúc nhập (tiến trình khác cùng người dùng) | AEAD + ngữ cảnh `st|<tên>` ⇒ sửa/tráo bị phát hiện (`VaultError::Decrypt`), nhập thất bại, kho không đổi; thư mục tạm nằm trong thư mục riêng của app |
| Đường dẫn lạ trong tệp nhập | Từ chối ở `begin` (`VaultError::BackupModel`), không tạo tệp |
| Tệp nguồn của kho đổi giữa hai lượt ghi của `tsubak` | `Fault::SourceChanged` ⇒ không để lại tệp `.tsubak` dở (ghi nguyên tử của `tsubak`) |
| Dọn tệp mồ côi xóa nhầm tệp đang dùng | Chỉ xóa `.tsf` có tên không nằm trong `files.id` ∪ `signatures.id` còn `wrapped_fk`, và chỉ khi cũ hơn 24 giờ (giao dịch ghi luôn commit trong vài giây) ⇒ tệp vừa ghi chưa commit không bị đụng. Test: tệp đang dùng còn nguyên + xuất lại được sau dọn |
| Ngữ cảnh khóa mới trùng ngữ cảnh cũ | Tiền tố `st|` khác `dk|`/`fk|`/`sk|`/`an|`; khóa tạm khác mọi khóa của kho |

## 4. Kiểm chứng

- `cargo test -p tsuscan-vault` (test mới: mục quá trần theo loại bị từ chối, đường dẫn lạ, không sót thư mục tạm kể cả sai mật khẩu,
  `sweep_orphans` chỉ xóa rác đủ tuổi, `cycles_broken`), `clippy -D warnings`, `cargo deny`, fuzz `backup_json`; app: `flutter analyze`,
  `flutter test`.
- Xuất A ⇒ nhập B rỗng ⇒ xuất B khớp từng byte (test có sẵn) vẫn đạt với đường luồng.

## 5. Còn lại / chấp nhận

- Đỉnh RAM vẫn là một tệp (ảnh trang ≤ 200 MiB theo trần của kho) vì giải mã luồng của kho là kiểu đẩy (`decrypt(reader, writer)`);
  bộ đọc kéo theo khối sẽ hạ xuống 64 KiB - chỉ làm khi có số đo cho thấy cần (ảnh trang thực tế vài MiB).
- Tệp tạm đã mã hóa tốn thêm dung lượng bằng tổng bản rõ trong lúc nhập (cùng ổ với kho).

## 8. Rà độc lập

Subagent Opus 08/12/2026, lượt 1: KHÔNG ĐẠT - 2 trung bình + 3 thấp, đã sửa hết trong cùng PR:

| Mức | Phát hiện | Đã sửa |
| --- | --- | --- |
| Trung bình | "Xuất được thì nhập được" chưa đúng: nhập còn chặn OCR > 32 MiB, chữ OCR > 4 MiB, tên > 4096 B mà kho không chặn khi ghi | Xuất gọi `Model::validate` với kích thước thật TRƯỚC khi ghi; `VaultInput::open` kiểm trần theo loại trên bản rõ thật; kho áp cùng trần ở `create_folder`/`rename_folder`/`create_tag`/`create_document`/`update_document`/`add_page`/`set_page_ocr`/`add_signature`/`rename_signature` (hằng chung `MAX_NAME_BYTES`, `MAX_OCR_*` trong `store`); test `vault_refuses_values_a_backup_could_not_restore` |
| Trung bình | Bộ đệm nhập bắt đầu 64 KiB rồi giãn ⇒ khối bản rõ cũ giải phóng mà không xóa | Cấp đúng `entry.size` một lần ở `begin` (đã ≤ trần theo loại) ⇒ không giãn |
| Thấp | `tsubak` tính bản kê vào trần tổng khi nhập, không tính khi xuất | Xuất chừa lề ước lượng bản kê; phiếu `LO-0025` gửi tsulink sửa gốc |
| Thấp | `create_dir_all` dùng lại thư mục tạm có sẵn | `create_dir` (id ngẫu nhiên mới, có rồi ⇒ lỗi) |
| Thấp | `staging` là liên kết tượng trưng ⇒ dọn đi theo | Chỉ quét khi `symlink_metadata(staging)` là thư mục thật |

Đã kiểm đạt (theo rà): `tsubak` chỉ gọi `begin` sau khi kiểm bản kê, chặn `size` vượt trước `data`, không gọi `end` khi lỗi, từ chối trùng đường
dẫn; `refused` map đúng loại lỗi; không đường nào ghi bản rõ ra đĩa; `Drop` xóa thư mục tạm; `clock` chỉ cập nhật sau commit; tất định từng byte giữ nguyên.

Lượt 2 (cùng ngày, commit `ca4712d`): ĐẠT - 5 phát hiện đã sửa đúng, không lỗi mới mức trung bình/cao. Thấp: (1) kho cũ có tên > 4096 B không
xuất được tới khi rút tên - chấp nhận (chưa phát hành, lỗi `BackupModel` nêu lý do); (2) Android `copy()` không xóa bản sao dở khi vượt
trần/lỗi - đã sửa (xóa `dest` trong `cacheDir` rồi ném lại lỗi).

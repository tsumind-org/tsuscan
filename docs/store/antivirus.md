# Sổ antivirus / báo nhầm - TsuScan

Theo `.standards/docs/DISTRIBUTION_TRUST.md` mục 3, 3.1, 3.2. Job `virustotal` của `release.yml` quét mọi tệp chạy được của Release nháp;
có hãng gắn cờ thì Release giữ nháp và nộp báo nhầm trong 48 giờ. Đây là sổ duy nhất của repo.

## Kết quả đo

| Ngày phân tích | Bản | Tệp | SHA-256 | Kết quả | Hãng gắn cờ | Hồ sơ nộp | Ngày gỡ |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 31/12/2026 | `v26.12.3102` | `tsuscan_26.12.3102_android-arm64.apk` | `dbde364d414c025ee3f13f88080c5f8625c12aa508f1138607901243e49f284a` | 0/74 ([báo cáo](https://www.virustotal.com/gui/file/dbde364d414c025ee3f13f88080c5f8625c12aa508f1138607901243e49f284a)) | - | - | - |
| 31/12/2026 | `v26.12.3102` | `tsuscan_26.12.3102_android-universal.apk` | `434b0f4ffa6858a3cfcc574139957799c52bfe2bb0a691cfc1074dd093d0f0e5` | 0/74 ([báo cáo](https://www.virustotal.com/gui/file/434b0f4ffa6858a3cfcc574139957799c52bfe2bb0a691cfc1074dd093d0f0e5)) | - | - | - |
| 31/12/2026 | `v26.12.3102` | `tsuscan_26.12.3102_update-android-arm64.json` | `2617b5e7364da925030bbf7900fd3b97799a7c466ce463b13e0adff83316977a` | 0/74 ([báo cáo](https://www.virustotal.com/gui/file/2617b5e7364da925030bbf7900fd3b97799a7c466ce463b13e0adff83316977a)) | - | - | - |
| 31/12/2026 | `v26.12.3102` | `tsuscan_26.12.3102_update-android-universal.json` | `c1b29c692392538eafb080e88cf8095e160e94193f65f64edfcedbbdca86dc60` | 0/74 ([báo cáo](https://www.virustotal.com/gui/file/c1b29c692392538eafb080e88cf8095e160e94193f65f64edfcedbbdca86dc60)) | - | - | - |

Đo lại bản `v26.12.3102` một lần trong 03/01/2027 đến 07/01/2027 (mục 3.2). Kết quả các bản trước nằm trong ghi chú Release của từng bản.

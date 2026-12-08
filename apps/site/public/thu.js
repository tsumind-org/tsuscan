// Bản chạy thử trên trang chủ scan.tsumind.com (docs/ARCHITECTURE.md mục 8). Nạp defer, chỉ ở trang chủ; CSP script-src 'self'.
// Ba phần, đều làm tại chỗ trong trình duyệt và không gửi gì đi:
//   1. Thanh kéo so sánh ảnh chụp / trang đã quét (role="slider": kéo chuột, chạm, phím mũi tên, Home/End).
//   2. Thẻ chọn tình huống giấy tờ (role="tablist" theo mẫu WAI-ARIA, phím mũi tên chọn luôn).
//   3. Ô tìm thử không dấu: "hop dong" khớp "Hợp đồng" (bỏ dấu + đ → d, giống tìm kiếm FTS5 không dấu trong app).
// Không JavaScript: ảnh chia đôi tĩnh, mọi thẻ tình huống hiện liền nhau, danh sách tài liệu mẫu hiện đủ, không lọc.
(function () {
  'use strict';

  // ---- 1. So sánh trước / sau ----
  var soSanh = document.querySelector('[data-so-sanh]');
  if (soSanh) {
    var khung = soSanh.querySelector('.so-sanh__khung');
    var vach = soSanh.querySelector('.so-sanh__vach');
    var viTri = 50;
    var datViTri = function (v) {
      viTri = Math.max(0, Math.min(100, v));
      // CSSOM (không phải thuộc tính style trong HTML) nên CSP style-src 'self' vẫn cho phép
      khung.style.setProperty('--vi-tri', viTri + '%');
      vach.setAttribute('aria-valuenow', String(Math.round(viTri)));
      vach.setAttribute('aria-valuetext', Math.round(viTri) + '% ảnh chụp, ' + Math.round(100 - viTri) + '% trang đã quét');
    };
    var theoDiem = function (clientX) {
      var r = khung.getBoundingClientRect();
      if (r.width > 0) datViTri(((clientX - r.left) / r.width) * 100);
    };
    var dangKeo = false;
    vach.hidden = false;
    soSanh.classList.add('co-js');
    vach.addEventListener('pointerdown', function (e) {
      dangKeo = true;
      vach.setPointerCapture(e.pointerId);
      e.preventDefault();
    });
    vach.addEventListener('pointermove', function (e) { if (dangKeo) theoDiem(e.clientX); });
    var tha = function () { dangKeo = false; };
    vach.addEventListener('pointerup', tha);
    vach.addEventListener('pointercancel', tha);
    // Bấm vào vùng ảnh chụp (bên trái vạch) cũng dời vạch tới đó; vùng trang đã quét giữ cho việc bôi đen chữ
    soSanh.querySelector('.so-sanh__truoc').addEventListener('click', function (e) { theoDiem(e.clientX); });
    vach.addEventListener('keydown', function (e) {
      var buoc = e.shiftKey ? 10 : 2;
      var moi = e.key === 'ArrowLeft' || e.key === 'ArrowDown' ? viTri - buoc
        : e.key === 'ArrowRight' || e.key === 'ArrowUp' ? viTri + buoc
          : e.key === 'Home' ? 0 : e.key === 'End' ? 100 : e.key === 'PageDown' ? viTri - 20 : e.key === 'PageUp' ? viTri + 20 : null;
      if (moi === null) return;
      e.preventDefault();
      datViTri(moi);
    });
    datViTri(50);
  }

  // ---- 2. Thẻ chọn tình huống ----
  Array.prototype.forEach.call(document.querySelectorAll('[data-the]'), function (vung) {
    var ds = vung.querySelector('[role="tablist"]');
    var the = Array.prototype.slice.call(vung.querySelectorAll('[role="tab"]'));
    var bang = Array.prototype.slice.call(vung.querySelectorAll('[data-bang]'));
    if (!ds || !the.length) return;
    var chon = function (i, datTieuDiem) {
      the.forEach(function (t, k) {
        var dang = k === i;
        t.setAttribute('aria-selected', dang ? 'true' : 'false');
        t.tabIndex = dang ? 0 : -1;
        bang[k].hidden = !dang;
      });
      if (datTieuDiem) the[i].focus();
    };
    ds.hidden = false;
    vung.classList.add('co-js');
    the.forEach(function (t, i) {
      t.addEventListener('click', function () { chon(i, false); });
      t.addEventListener('keydown', function (e) {
        var k = e.key === 'ArrowRight' || e.key === 'ArrowDown' ? (i + 1) % the.length
          : e.key === 'ArrowLeft' || e.key === 'ArrowUp' ? (i - 1 + the.length) % the.length
            : e.key === 'Home' ? 0 : e.key === 'End' ? the.length - 1 : -1;
        if (k < 0) return;
        e.preventDefault();
        chon(k, true);
      });
    });
    chon(0, false);
  });

  // ---- 3. Tìm thử không dấu ----
  var boDau = function (s) {
    return s.normalize('NFD').replace(/[̀-ͯ]/g, '').replace(/đ/g, 'd').replace(/Đ/g, 'D').toLowerCase();
  };
  Array.prototype.forEach.call(document.querySelectorAll('[data-tim-thu]'), function (vung) {
    var o = vung.querySelector('[data-tim-thu-o]');
    var muc = Array.prototype.slice.call(vung.querySelectorAll('[data-tim-thu-muc]'));
    var khong = vung.querySelector('[data-tim-thu-khong]');
    var goc = muc.map(function (m) { return m.textContent; });
    var loc = function () {
      var q = boDau(o.value.trim());
      var thay = 0;
      muc.forEach(function (m, i) {
        var chu = goc[i];
        var khop = q ? boDau(chu).indexOf(q) : -1;
        // Bỏ dấu giữ nguyên số ký tự với chữ tiếng Việt đã chuẩn hoá NFC ⇒ vị trí khớp dùng thẳng trên chuỗi gốc
        m.textContent = '';
        if (q && khop < 0) { m.hidden = true; return; }
        m.hidden = false;
        thay++;
        if (khop < 0) { m.textContent = chu; return; }
        m.appendChild(document.createTextNode(chu.slice(0, khop)));
        var mark = document.createElement('mark');
        mark.textContent = chu.slice(khop, khop + q.length);
        m.appendChild(mark);
        m.appendChild(document.createTextNode(chu.slice(khop + q.length)));
      });
      khong.hidden = thay > 0;
    };
    o.hidden = false;
    vung.classList.add('co-js');
    o.addEventListener('input', loc);
    loc();
  });
})();

# mt5-ea-core-template

Template EA MQL5 chuẩn production (Phase 1) — nền tảng nhận job EA đơn giản.

## Mục tiêu

- **Risk % per trade** — Lot tính theo % balance/equity
- **One trade per day** — Tối đa 1 lệnh mới mỗi ngày (theo symbol/magic)
- **ATR stop loss** — SL động theo ATR
- **Break-even** — Đẩy SL về entry khi lời đủ pip/point
- **Trailing stop** — Dời SL theo giá (trailing)
- **Daily max loss** — Dừng giao dịch khi lỗ trong ngày vượt ngưỡng
- **Max trades per day** — Giới hạn số lệnh mở trong ngày
- **Structured log file** — Log ra file theo format cố định (CSV/JSON-like) để debug & audit

## Cấu trúc repo (gợi ý)

```
mt5-ea-core-template/
├── README.md                 # File này + hướng dẫn test
├── EACoreTemplate.mq5        # EA chính (entry point, OnInit/OnTick/OnDeinit)
├── Include/
│   ├── Logger.mqh            # Ghi log có cấu trúc ra file
│   ├── RiskManager.mqh       # Risk %, lot size, daily max loss
│   ├── TradeFilters.mqh      # One trade per day, max trades per day
│   ├── ATRStops.mqh          # Tính SL/TP theo ATR
│   ├── Breakeven.mqh         # Logic break-even (kích hoạt + đẩy SL)
│   └── TrailingStop.mqh      # Logic trailing stop
└── docs/
    └── TESTING_MT5.md        # Chi tiết cách test trên MT5
```

## Luồng xử lý (flow) trong EA

1. **OnInit**
   - Khởi tạo CTrade, CSymbolInfo, ATR handle.
   - Khởi tạo logger (mở file log).
   - Validate inputs (risk %, ATR period, magic, v.v.).
   - Reset/load state daily nếu cần (lưu ngày giao dịch, PnL ngày).

2. **OnTick**
   - **Bộ lọc (TradeFilters):**
     - Đã đạt max trades trong ngày? → không mở thêm.
     - Đã có “one trade per day” (đã mở 1 lệnh hôm nay)? → không mở thêm.
     - Daily PnL đã vượt daily max loss? → không mở lệnh mới (chỉ quản lý lệnh cũ).
   - **Quản lý lệnh đang mở (mỗi position của EA):**
     - **Breakeven:** Nếu chưa BE và giá đã đi đủ xa → modify SL về entry (+ offset).
     - **Trailing:** Nếu đã BE hoặc đã kích hoạt trailing → cập nhật SL theo trailing.
   - **Tín hiệu vào lệnh (do strategy quyết định):**
     - **RiskManager:** Tính lot theo risk % (và ATR nếu SL theo ATR).
     - **ATRStops:** Tính SL/TP theo ATR.
     - Mở lệnh (Buy/Sell) với SL/TP đã tính.

3. **OnDeinit**
   - Giải phóng indicator handle, đóng file log.

## Cách thực hành test trên MT5

### 1. Strategy Tester (backtest)

- Mở **View → Strategy Tester** (Ctrl+R).
- Chọn **Expert:** `EACoreTemplate` (hoặc tên file .mq5 của bạn).
- **Symbol:** EURUSD (hoặc cặp bạn đang làm).
- **Period:** M15 hoặc H1.
- **Model:** “Every tick” hoặc “1 minute OHLC” (cân bằng tốc độ/độ chính xác).
- **Dates:** 1–3 tháng gần nhất.
- **Deposit:** 10,000 (hoặc số bạn muốn test).
- **Inputs:** Bật Risk %, ATR period, break-even pip, trailing, daily max loss, max trades/day.
- Chạy → xem **Results / Graph / Journal**. Kiểm tra:
  - Số lệnh/ngày không vượt max.
  - Không mở lệnh mới khi daily loss vượt ngưỡng.
  - SL/TP đúng ATR; break-even và trailing hoạt động đúng.

### 2. Demo account (forward test)

- Mở tài khoản Demo (nếu chưa có).
- Kéo EA lên chart (symbol + timeframe đã test).
- Đặt **Allow Algo Trading** (nút trên toolbar).
- Theo dõi **Experts** và **Journal** tab; đối chiếu với file log do Logger ghi.

### 3. Kiểm tra log có cấu trúc

- Logger ghi vào `MQL5/Files/<tên_file>.log` (hoặc CSV trong `MQL5/Files/`).
- Mở file bằng Excel/editor: mỗi dòng một sự kiện (open/close/modify, lỗi, daily stats).
- Đảm bảo có: thời gian, symbol, ticket, action, price, SL, TP, lot, comment/lỗi.

### 4. Checklist nhanh trước khi giao job

- [ ] Risk % tính lot đúng với balance/equity và SL distance.
- [ ] One trade per day và max trades per day hoạt động đúng trong Tester.
- [ ] ATR SL (và TP nếu dùng) tính đúng; không bị lỗi do symbol/digits.
- [ ] Break-even chỉ kích hoạt 1 lần mỗi lệnh; SL được đẩy đúng entry (+ offset).
- [ ] Trailing không đè break-even; cập nhật SL theo đúng logic (ví dụ chỉ kéo, không đẩy ngược).
- [ ] Daily max loss dừng mở lệnh mới; vẫn cho phép đóng/sửa lệnh cũ.
- [ ] Log file có đủ thông tin để audit và debug.

## Mở rộng sau (Phase 2+)

- Thêm **time filter** (chỉ giao dịch trong khung giờ).
- **Symbol filter** (danh sách symbol cho phép).
- **News filter** (tạm dừng trước/sau tin).
- Tách **signal** (indicator/pattern) ra file riêng, EA chỉ gọi signal + dùng core template (risk, filters, BE, trailing).

## License

Dùng cho học tập và làm nền tảng nhận job EA đơn giản. Chỉnh sửa tùy ý.

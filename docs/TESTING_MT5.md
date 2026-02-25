# Cách thực hành test EA trên MT5

## 1. Strategy Tester (backtest)

### Mở Strategy Tester
- Menu **View → Strategy Tester** hoặc phím **Ctrl+R**.
- Cửa sổ Tester thường nằm dưới chart.

### Thiết lập cơ bản
| Mục | Gợi ý |
|-----|--------|
| **Expert** | Chọn `EACoreTemplate` (trong list EA). |
| **Symbol** | EURUSD (hoặc cặp bạn trade). |
| **Period** | M15 hoặc H1. |
| **Model** | "Every tick based on real ticks" (chính xác nhất) hoặc "1 minute OHLC" (nhanh). |
| **Date** | ít nhất 1–3 tháng. |
| **Deposit** | 10000 (USD). |
| **Leverage** | 1:100 (tùy broker). |

### Inputs cần kiểm tra
- **Risk %:** 1.0 → lot sẽ tính theo 1% balance.
- **One trade per day:** true → tối đa 1 lệnh mới/ngày.
- **Max trades per day:** 3.
- **Daily max loss %:** 5 → dừng mở lệnh mới khi lỗ trong ngày ≥ 5% balance.
- **ATR period / mult SL-TP:** 14, 2.0, 2.0.
- **Break-even / Trailing:** bật và xem log.

### Chạy và xem kết quả
- Nhấn **Start**.
- Tab **Results:** số lệnh, profit, drawdown.
- Tab **Graph:** đường equity.
- Tab **Journal:** lỗi, log in-game.

### Kiểm tra logic template (không có signal)
- EA mẫu **không mở lệnh** vì không gọi `OpenBuy()`/`OpenSell()`.
- Bạn có thể tạm gọi 1 lệnh mỗi bar trong `OnTick()` để test:
  - Gọi `OpenBuy()` hoặc `OpenSell()` khi đủ điều kiện (ví dụ nến xanh/đỏ).
- Cần verify:
  - Số lệnh/ngày ≤ Max trades per day và đúng One trade per day.
  - Khi lỗ trong ngày ≥ Daily max loss %, không còn lệnh mới.
  - SL/TP đúng khoảng ATR; BE và trailing xuất hiện trong Journal hoặc log file.

---

## 2. Log file (structured log)

- Bật **Write structured log file** = true trong inputs.
- File ghi vào thư mục **MQL5/Files/** (trong Data Folder của MT5).
- Trên máy: **File → Open Data Folder → MQL5 → Files**.
- Tên file dạng: `EACore_EURUSD_202601.csv`.
- Mở bằng Excel hoặc editor: cột Time, Symbol, Event, Ticket, Price, SL, TP, Lot, Comment, Extra.
- Dùng để audit: lệnh mở/đóng, BE, trail, lỗi.

---

## 3. Demo account (forward test)

- Mở **Demo** (không dùng Live khi mới test).
- Kéo EA `EACoreTemplate` lên chart (symbol + timeframe đã backtest).
- Trên toolbar: bật **AutoTrading** (nút "Algo Trading").
- Tab **Toolbox → Experts:** xem log MT5.
- Tab **Journal:** lỗi và thông báo.
- So sánh với file CSV trong **MQL5/Files/** để đảm bảo log khớp hành vi.

---

## 4. Checklist nhanh trước khi coi là “pass Phase 1”

- [ ] Backtest chạy không lỗi (không crash, không INIT_FAILED).
- [ ] Risk %: lot thay đổi theo balance/equity và khoảng cách SL (ATR).
- [ ] One trade per day: tối đa 1 lệnh mới/ngày khi bật.
- [ ] Max trades per day: không vượt số đã đặt.
- [ ] Daily max loss: khi lỗ trong ngày đạt ngưỡng %, không mở lệnh mới.
- [ ] ATR SL/TP: khoảng cách SL/TP tỷ lệ ATR.
- [ ] Break-even: SL được đẩy về entry (+ offset) khi giá đi đủ trigger.
- [ ] Trailing: SL được kéo theo giá, không đẩy ngược.
- [ ] File log có dòng OPEN/BREAKEVEN/TRAIL/ERROR khi có sự kiện.

---

## 5. Gợi ý thêm signal để test đầy đủ

Trong `OnTick()`, sau `ManagePositions();`, có thể thêm (chỉ để test):

```mq5
// Test: mở 1 BUY ở bar mới (chỉ khi chưa có lệnh)
static datetime lastBar = 0;
datetime barTime = iTime(_Symbol, _Period, 0);
if(barTime != lastBar)
{
   lastBar = barTime;
   if(PositionsTotal() == 0 && g_filters.CanOpenNewTrade())
      OpenBuy();  // hoặc OpenSell() tùy bạn
}
```

Sau khi test xong, xóa hoặc thay bằng logic tín hiệu thật (indicator, pattern, v.v.).

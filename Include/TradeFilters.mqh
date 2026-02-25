//+------------------------------------------------------------------+
//|                                                 TradeFilters.mqh |
//|           One trade per day, max trades per day, daily max loss  |
//+------------------------------------------------------------------+
#property copyright "mt5-ea-core-template"
#property strict

//+------------------------------------------------------------------+
//| Trade filters: daily limits                                      |
//+------------------------------------------------------------------+
class CTradeFilters
  {
private:
   string    m_symbol;
   long      m_magic;
   int       m_maxTradesPerDay;
   bool      m_oneTradePerDay;   // at most one new position per day
   double    m_dailyMaxLossPct;  // 0 = disabled
   datetime  m_lastDayChecked;
   int       m_tradesOpenedToday;
   double    m_dailyStartBalance;
   double    m_dailyPnL;

   void      UpdateDailyState()
     {
      MqlDateTime dt;
      TimeToStruct(TimeCurrent(), dt);
      datetime todayStart = StringToTime(StringFormat("%04d.%02d.%02d", dt.year, dt.mon, dt.day));
      if(todayStart != m_lastDayChecked)
        {
         m_lastDayChecked = todayStart;
         m_tradesOpenedToday = 0;
         m_dailyStartBalance = AccountInfoDouble(ACCOUNT_BALANCE);
        }
      CountTradesToday();
      UpdateDailyPnL();
     }

   void      CountTradesToday()
     {
      m_tradesOpenedToday = 0;
      datetime dayStart = m_lastDayChecked;
      HistorySelect(dayStart, TimeCurrent() + 86400);
      int deals = HistoryDealsTotal();
      for(int i = deals - 1; i >= 0; i--)
        {
         ulong d = HistoryDealGetTicket(i);
         if(d == 0) continue;
         if(HistoryDealGetString(d, DEAL_SYMBOL) != m_symbol) continue;
         if(HistoryDealGetInteger(d, DEAL_MAGIC) != m_magic) continue;
         if(HistoryDealGetInteger(d, DEAL_ENTRY) != DEAL_ENTRY_IN) continue;
         long typ = HistoryDealGetInteger(d, DEAL_TYPE);
         if(typ == DEAL_TYPE_BUY || typ == DEAL_TYPE_SELL)
           {
            datetime dealTime = (datetime)HistoryDealGetInteger(d, DEAL_TIME);
            if(dealTime >= dayStart) m_tradesOpenedToday++;
           }
        }
     }

   void      UpdateDailyPnL()
     {
      m_dailyPnL = AccountInfoDouble(ACCOUNT_EQUITY) - m_dailyStartBalance;
     }

public:
                     CTradeFilters() : m_magic(0), m_maxTradesPerDay(5), m_oneTradePerDay(false),
                                       m_dailyMaxLossPct(0), m_lastDayChecked(0),
                                       m_tradesOpenedToday(0), m_dailyStartBalance(0), m_dailyPnL(0) {}

   void              SetSymbol(const string sym) { m_symbol = sym; }
   void              SetMagic(long magic)        { m_magic = magic; }
   void              SetMaxTradesPerDay(int n)   { m_maxTradesPerDay = MathMax(1, n); }
   void              SetOneTradePerDay(bool b)   { m_oneTradePerDay = b; }
   void              SetDailyMaxLossPct(double pct) { m_dailyMaxLossPct = MathMax(0, pct); }

   bool              CanOpenNewTrade()
     {
      UpdateDailyState();
      if(m_oneTradePerDay && m_tradesOpenedToday >= 1) return false;
      if(m_tradesOpenedToday >= m_maxTradesPerDay) return false;
      if(m_dailyMaxLossPct > 0)
        {
         double balance = AccountInfoDouble(ACCOUNT_BALANCE);
         double maxLoss = balance * (m_dailyMaxLossPct / 100.0);
         if(m_dailyPnL <= -maxLoss) return false;
        }
      return true;
     }

   int               TradesOpenedToday() { UpdateDailyState(); return m_tradesOpenedToday; }
   double            DailyPnL()          { UpdateDailyState(); return m_dailyPnL; }
  };
//+------------------------------------------------------------------+

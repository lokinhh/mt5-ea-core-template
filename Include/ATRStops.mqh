//+------------------------------------------------------------------+
//|                                                     ATRStops.mqh |
//|                    mt5-ea-core-template — ATR-based SL/TP         |
//+------------------------------------------------------------------+
#property copyright "mt5-ea-core-template"
#property strict

#include <Trade\SymbolInfo.mqh>

//+------------------------------------------------------------------+
//| ATR-based stop loss and take profit (in ATR multiples)            |
//+------------------------------------------------------------------+
class CATRStops
  {
private:
   string    m_symbol;
   ENUM_TIMEFRAMES m_timeframe;
   int       m_atrPeriod;
   int       m_handle;

public:
                     CATRStops() : m_handle(INVALID_HANDLE), m_atrPeriod(14) {}
                    ~CATRStops() { Release(); }

   bool              Init(const string symbol, ENUM_TIMEFRAMES timeframe, int atrPeriod)
     {
      m_symbol   = symbol;
      m_timeframe= timeframe;
      m_atrPeriod= atrPeriod;
      m_handle   = iATR(m_symbol, m_timeframe, m_atrPeriod);
      return (m_handle != INVALID_HANDLE);
     }

   void              Release()
     {
      if(m_handle != INVALID_HANDLE) { IndicatorRelease(m_handle); m_handle = INVALID_HANDLE; }
     }

   double            GetATR()
     {
      if(m_handle == INVALID_HANDLE) return 0;
      double buf[];
      ArraySetAsSeries(buf, true);
      if(CopyBuffer(m_handle, 0, 0, 1, buf) != 1) return 0;
      return buf[0];
     }

   // Return SL price for BUY (below entry) and SELL (above entry)
   bool              GetSLTP(double entryPrice, bool isBuy, double atrMultSL, double atrMultTP,
                            double &sl, double &tp, CSymbolInfo *sym)
     {
      double atr = GetATR();
      if(atr <= 0 || sym == NULL) return false;
      int digits = sym.Digits();
      double point = sym.Point();
      if(isBuy)
        {
         sl = NormalizeDouble(entryPrice - atr * atrMultSL, digits);
         tp = NormalizeDouble(entryPrice + atr * atrMultTP, digits);
        }
      else
        {
         sl = NormalizeDouble(entryPrice + atr * atrMultSL, digits);
         tp = NormalizeDouble(entryPrice - atr * atrMultTP, digits);
        }
      return true;
     }

   // Distance from entry to SL in points (for lot calculation)
   double            GetSLDistancePoints(bool isBuy, double atrMultSL)
     {
      double atr = GetATR();
      if(atr <= 0) return 0;
      double point = SymbolInfoDouble(m_symbol, SYMBOL_POINT);
      if(point <= 0) return 0;
      return (atr * atrMultSL) / point;
     }
  };
//+------------------------------------------------------------------+

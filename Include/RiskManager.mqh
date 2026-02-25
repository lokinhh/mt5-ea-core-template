//+------------------------------------------------------------------+
//|                                                  RiskManager.mqh |
//|                    mt5-ea-core-template — risk % & lot size      |
//+------------------------------------------------------------------+
#property copyright "mt5-ea-core-template"
#property strict

#include <Trade\SymbolInfo.mqh>

//+------------------------------------------------------------------+
//| Risk % per trade: lot = (Balance * RiskPct/100) / (SL_distance * tick_value) |
//| Uses Balance or Equity depending on input.                        |
//+------------------------------------------------------------------+
class CRiskManager
  {
private:
   CSymbolInfo  *m_symbol;
   double        m_riskPct;      // 0..100
   bool          m_useEquity;    // true = Equity, false = Balance
   double        m_minLot;
   double        m_maxLot;
   double        m_lotStep;

public:
                     CRiskManager() : m_symbol(NULL), m_riskPct(1.0), m_useEquity(false) {}

   void              SetSymbol(CSymbolInfo *sym) { m_symbol = sym; }
   void              SetRiskPct(double pct)      { m_riskPct = MathMax(0, MathMin(100, pct)); }
   void              SetUseEquity(bool use)      { m_useEquity = use; }

   double            GetLotSize(double slDistancePoints)
     {
      if(m_symbol == NULL || slDistancePoints <= 0) return m_symbol != NULL ? m_symbol.LotsMin() : 0.01;
      if(!m_symbol.RefreshRates()) return m_symbol.LotsMin();

      double balance = m_useEquity ? AccountInfoDouble(ACCOUNT_EQUITY) : AccountInfoDouble(ACCOUNT_BALANCE);
      double riskMoney = balance * (m_riskPct / 100.0);
      double point   = m_symbol.Point();
      int    digits  = m_symbol.Digits();
      double tickVal = m_symbol.TickValue();
      double tickSize= m_symbol.TickSize();
      if(tickSize <= 0) tickSize = point;

      // SL distance in price
      double slDistPrice = slDistancePoints * point;
      double tickCount   = (slDistPrice <= 0) ? 1 : (slDistPrice / tickSize);
      double moneyPerLot = tickCount * tickVal;
      if(moneyPerLot <= 0) return m_symbol.LotsMin();

      double lot = riskMoney / moneyPerLot;
      double minL = m_symbol.LotsMin();
      double maxL = m_symbol.LotsMax();
      double step= m_symbol.LotsStep();
      lot = MathFloor(lot / step) * step;
      lot = MathMax(minL, MathMin(maxL, lot));
      return NormalizeDouble(lot, 2);
     }

   double            GetRiskPct() const { return m_riskPct; }
  };
//+------------------------------------------------------------------+

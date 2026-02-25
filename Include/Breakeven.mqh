//+------------------------------------------------------------------+
//|                                                    Breakeven.mqh |
//|                    mt5-ea-core-template — break-even logic        |
//+------------------------------------------------------------------+
#property copyright "mt5-ea-core-template"
#property strict

#include <Trade\Trade.mqh>
#include <Trade\SymbolInfo.mqh>

//+------------------------------------------------------------------+
//| When price moves in profit by trigger points, move SL to entry + offset |
//+------------------------------------------------------------------+
class CBreakeven
  {
private:
   CTrade       *m_trade;
   CSymbolInfo  *m_symbol;
   double        m_triggerPoints;  // profit in points to activate BE
   double        m_offsetPoints;   // put SL at entry + offset (points, + = more profit)

public:
                     CBreakeven() : m_trade(NULL), m_symbol(NULL), m_triggerPoints(20), m_offsetPoints(0) {}

   void              SetTrade(CTrade *t)   { m_trade = t; }
   void              SetSymbol(CSymbolInfo *s) { m_symbol = s; }
   void              SetTriggerPoints(double p) { m_triggerPoints = MathMax(0, p); }
   void              SetOffsetPoints(double p)  { m_offsetPoints = p; }

   bool              CheckAndModify(ulong ticket, double openPrice, double currentSL, double currentTP,
                                    bool isBuy, double point)
     {
      if(m_trade == NULL || m_symbol == NULL || point <= 0) return false;
      if(m_triggerPoints <= 0) return false;

      double triggerDist = m_triggerPoints * point;
      double bid = m_symbol.Bid();
      double ask = m_symbol.Ask();
      int digits = m_symbol.Digits();
      double newSL;

      if(isBuy)
        {
         if(bid <= openPrice + triggerDist) return false;
         newSL = NormalizeDouble(openPrice + m_offsetPoints * point, digits);
         if(newSL >= bid) return false;
         if(currentSL >= newSL && currentSL > 0) return false; // already at or past BE
        }
      else
        {
         if(ask >= openPrice - triggerDist) return false;
         newSL = NormalizeDouble(openPrice - m_offsetPoints * point, digits);
         if(newSL <= ask) return false;
         if(currentSL <= newSL && currentSL > 0) return false;
        }

      if(!m_trade.PositionModify(ticket, newSL, currentTP))
         return false;
      return true;
     }
  };
//+------------------------------------------------------------------+

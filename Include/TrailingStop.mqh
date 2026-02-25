//+------------------------------------------------------------------+
//|                                                TrailingStop.mqh |
//|                    mt5-ea-core-template — trailing stop          |
//+------------------------------------------------------------------+
#property copyright "mt5-ea-core-template"
#property strict

#include <Trade\Trade.mqh>
#include <Trade\SymbolInfo.mqh>

//+------------------------------------------------------------------+
//| Trail SL when price moves in profit by trailStart points;         |
//| new SL = price - trailDistance (buy) or price + trailDistance (sell) |
//+------------------------------------------------------------------+
class CTrailingStop
  {
private:
   CTrade       *m_trade;
   CSymbolInfo  *m_symbol;
   double        m_trailStartPoints;  // min profit (points) before trailing
   double        m_trailDistancePoints; // distance from current price to new SL

public:
                     CTrailingStop() : m_trade(NULL), m_symbol(NULL),
                                       m_trailStartPoints(30), m_trailDistancePoints(20) {}

   void              SetTrade(CTrade *t) { m_trade = t; }
   void              SetSymbol(CSymbolInfo *s) { m_symbol = s; }
   void              SetTrailStartPoints(double p)    { m_trailStartPoints    = MathMax(0, p); }
   void              SetTrailDistancePoints(double p) { m_trailDistancePoints = MathMax(0, p); }

   bool              CheckAndModify(ulong ticket, double openPrice, double currentSL, double currentTP,
                                   bool isBuy, double point)
     {
      if(m_trade == NULL || m_symbol == NULL || point <= 0) return false;

      double bid = m_symbol.Bid();
      double ask = m_symbol.Ask();
      int digits = m_symbol.Digits();
      double newSL;
      double startDist = m_trailStartPoints * point;
      double trailDist = m_trailDistancePoints * point;

      if(isBuy)
        {
         if(bid < openPrice + startDist) return false;
         newSL = NormalizeDouble(bid - trailDist, digits);
         if(newSL <= openPrice) return false;  // keep SL at least at entry
         if(currentSL > 0 && newSL <= currentSL) return false; // only move SL in favor
         if(newSL >= bid) return false;
        }
      else
        {
         if(ask > openPrice - startDist) return false;
         newSL = NormalizeDouble(ask + trailDist, digits);
         if(newSL >= openPrice) return false;
         if(currentSL > 0 && newSL >= currentSL) return false;
         if(newSL <= ask) return false;
        }

      if(!m_trade.PositionModify(ticket, newSL, currentTP))
         return false;
      return true;
     }
  };
//+------------------------------------------------------------------+

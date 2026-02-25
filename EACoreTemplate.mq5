//+------------------------------------------------------------------+
//|                                              EACoreTemplate.mq5   |
//|                    mt5-ea-core-template — Phase 1 production     |
//+------------------------------------------------------------------+
#property copyright "mt5-ea-core-template"
#property link      "https://www.mql5.com"
#property version   "1.00"

#include <Trade\Trade.mqh>
#include <Trade\SymbolInfo.mqh>
#include "Include/Logger.mqh"
#include "Include/RiskManager.mqh"
#include "Include/TradeFilters.mqh"
#include "Include/ATRStops.mqh"
#include "Include/Breakeven.mqh"
#include "Include/TrailingStop.mqh"

//--- Inputs: Risk & MM
input group "=== Risk & Money ==="
input double   InpRiskPct         = 1.0;    // Risk % per trade
input bool     InpUseEquity        = false;  // Use Equity (else Balance) for risk
input double   InpFixedLot         = 0;      // Fixed lot (0 = use Risk %)

//--- Inputs: Daily limits
input group "=== Daily Limits ==="
input bool     InpOneTradePerDay   = true;   // One trade per day
input int      InpMaxTradesPerDay  = 3;      // Max trades per day
input double   InpDailyMaxLossPct   = 5.0;    // Daily max loss % (0=off)

//--- Inputs: ATR
input group "=== ATR Stops ==="
input int      InpATRPeriod       = 14;     // ATR period
input double   InpATRMultSL        = 2.0;    // ATR multiplier for SL
input double   InpATRMultTP       = 2.0;    // ATR multiplier for TP

//--- Inputs: Break-even
input group "=== Break-even ==="
input double   InpBETriggerPoints  = 20;     // BE trigger (points profit)
input double   InpBEOffsetPoints  = 0;      // BE offset from entry (points)

//--- Inputs: Trailing
input group "=== Trailing Stop ==="
input double   InpTrailStartPoints = 30;     // Trail start (points profit)
input double   InpTrailDistancePoints = 20;  // Trail distance (points)

//--- Inputs: MA crossover strategy
input group "=== MA Strategy (Signal) ==="
input int      InpFastMAPeriod     = 10;               // Fast MA period
input int      InpSlowMAPeriod     = 30;               // Slow MA period
input ENUM_MA_METHOD   InpMAMethod = MODE_EMA;         // MA method
input ENUM_APPLIED_PRICE InpMAPrice = PRICE_CLOSE;     // Applied price
input ENUM_TIMEFRAMES InpMATimeframe = PERIOD_CURRENT; // Timeframe for MA

//--- Inputs: EA
input group "=== Expert ==="
input long     InpMagic            = 202601; // Magic Number
input uint     InpSlippage         = 10;     // Slippage (points)
input bool     InpEnableLog        = true;   // Write structured log file

//--- Globals
CTrade         g_trade;
CSymbolInfo    g_symbol;
CStructuredLogger g_log;
CRiskManager   g_risk;
CTradeFilters  g_filters;
CATRStops      g_atr;
CBreakeven     g_be;
CTrailingStop  g_trail;
int            g_fastMAHandle = INVALID_HANDLE;
int            g_slowMAHandle = INVALID_HANDLE;

// Forward declaration for MA signal
int GetMACrossSignal();

//+------------------------------------------------------------------+
//| Expert initialization function                                   |
//+------------------------------------------------------------------+
int OnInit()
  {
   if(!g_symbol.Name(_Symbol))
     {
      Print("Symbol select failed");
      return INIT_FAILED;
     }
   g_trade.SetExpertMagicNumber(InpMagic);
   g_trade.SetDeviationInPoints(InpSlippage);
   g_trade.LogLevel(LOG_LEVEL_ERRORS);

   g_risk.SetSymbol(GetPointer(g_symbol));
   g_risk.SetRiskPct(InpRiskPct);
   g_risk.SetUseEquity(InpUseEquity);

   g_filters.SetSymbol(_Symbol);
   g_filters.SetMagic(InpMagic);
   g_filters.SetMaxTradesPerDay(InpMaxTradesPerDay);
   g_filters.SetOneTradePerDay(InpOneTradePerDay);
   g_filters.SetDailyMaxLossPct(InpDailyMaxLossPct);

   if(!g_atr.Init(_Symbol, _Period, InpATRPeriod))
     {
      Print("ATR init failed");
      return INIT_FAILED;
     }

   g_fastMAHandle = iMA(_Symbol, InpMATimeframe, InpFastMAPeriod, 0, InpMAMethod, InpMAPrice);
   g_slowMAHandle = iMA(_Symbol, InpMATimeframe, InpSlowMAPeriod, 0, InpMAMethod, InpMAPrice);
   if(g_fastMAHandle == INVALID_HANDLE || g_slowMAHandle == INVALID_HANDLE)
     {
      Print("MA init failed");
      return INIT_FAILED;
     }

   g_be.SetTrade(GetPointer(g_trade));
   g_be.SetSymbol(GetPointer(g_symbol));
   g_be.SetTriggerPoints(InpBETriggerPoints);
   g_be.SetOffsetPoints(InpBEOffsetPoints);

   g_trail.SetTrade(GetPointer(g_trade));
   g_trail.SetSymbol(GetPointer(g_symbol));
   g_trail.SetTrailStartPoints(InpTrailStartPoints);
   g_trail.SetTrailDistancePoints(InpTrailDistancePoints);

   if(InpEnableLog)
     {
      string logName = "EACore_" + _Symbol + "_" + IntegerToString(InpMagic) + ".csv";
      if(!g_log.Init(logName, LOG_LEVEL_INFO))
         Print("Log file init failed, continuing without log");
      else
         g_log.LogEvent("INIT", "EACoreTemplate started", "");
     }

   return INIT_SUCCEEDED;
  }
//+------------------------------------------------------------------+
//| Expert deinitialization function                                 |
//+------------------------------------------------------------------+
void OnDeinit(const int reason)
  {
   g_atr.Release();
   if(g_fastMAHandle != INVALID_HANDLE)
      IndicatorRelease(g_fastMAHandle);
   if(g_slowMAHandle != INVALID_HANDLE)
      IndicatorRelease(g_slowMAHandle);
   if(InpEnableLog)
      g_log.LogEvent("DEINIT", "EACoreTemplate stopped", IntegerToString(reason));
   g_log.Close();
  }
//+------------------------------------------------------------------+
//| Expert tick function                                             |
//+------------------------------------------------------------------+
void OnTick()
  {
   if(!g_symbol.RefreshRates()) return;

   // --- Manage open positions: Breakeven then Trailing
   ManagePositions();

   // --- MA crossover signal (one decision per new bar on InpMATimeframe)
   static datetime lastSignalBar = 0;
   datetime barTime = iTime(_Symbol, InpMATimeframe, 0);
   if(barTime != 0 && barTime != lastSignalBar)
     {
      lastSignalBar = barTime;
      int sig = GetMACrossSignal();
      if(sig > 0)
         OpenBuy();
      else if(sig < 0)
         OpenSell();
     }
  }
//+------------------------------------------------------------------+
//| Manage BE and Trailing for all positions of this EA              |
//+------------------------------------------------------------------+
void ManagePositions()
  {
   double point = g_symbol.Point();
   if(point <= 0) return;

   for(int i = PositionsTotal() - 1; i >= 0; i--)
     {
      ulong ticket = PositionGetTicket(i);
      if(ticket == 0) continue;
      if(PositionGetString(POSITION_SYMBOL) != _Symbol) continue;
      if(PositionGetInteger(POSITION_MAGIC) != InpMagic) continue;

      double openPrice = PositionGetDouble(POSITION_PRICE_OPEN);
      double sl        = PositionGetDouble(POSITION_SL);
      double tp        = PositionGetDouble(POSITION_TP);
      bool   isBuy     = (PositionGetInteger(POSITION_TYPE) == POSITION_TYPE_BUY);

      // First try break-even (only if SL not yet at/past entry)
      if(g_be.CheckAndModify(ticket, openPrice, sl, tp, isBuy, point))
        {
         if(InpEnableLog)
            g_log.Log(_Symbol, "BREAKEVEN", ticket, openPrice, openPrice + InpBEOffsetPoints * point, tp, 0, "SL moved to BE", "");
         continue;
        }
      // Then trailing
      if(g_trail.CheckAndModify(ticket, openPrice, sl, tp, isBuy, point))
        {
         if(InpEnableLog)
            g_log.Log(_Symbol, "TRAIL", ticket, isBuy ? g_symbol.Bid() : g_symbol.Ask(), sl, tp, 0, "SL trailed", "");
        }
     }
  }

//+------------------------------------------------------------------+
//| MA crossover signal:  1 = buy, -1 = sell, 0 = none               |
//| Uses closed bars: compares MA values on bar 1 and bar 2          |
//+------------------------------------------------------------------+
int GetMACrossSignal()
  {
   if(g_fastMAHandle == INVALID_HANDLE || g_slowMAHandle == INVALID_HANDLE)
      return 0;

   double fast[], slow[];
   ArraySetAsSeries(fast, true);
   ArraySetAsSeries(slow, true);

   if(CopyBuffer(g_fastMAHandle, 0, 0, 3, fast) != 3) return 0;
   if(CopyBuffer(g_slowMAHandle, 0, 0, 3, slow) != 3) return 0;

   // Use bar 1 (last closed) and bar 2
   double fast_prev2 = fast[2];
   double fast_prev  = fast[1];
   double slow_prev2 = slow[2];
   double slow_prev  = slow[1];

   // Bullish cross: fast from below to above
   if(fast_prev2 <= slow_prev2 && fast_prev > slow_prev)
      return 1;

   // Bearish cross: fast from above to below
   if(fast_prev2 >= slow_prev2 && fast_prev < slow_prev)
      return -1;

   return 0;
  }
//+------------------------------------------------------------------+
//| Example: open BUY with ATR SL/TP and risk % lot (call from your signal) |
//+------------------------------------------------------------------+
bool OpenBuy()
  {
   if(!g_filters.CanOpenNewTrade()) return false;
   g_symbol.RefreshRates();
   double entry = g_symbol.Ask();
   double sl, tp;
   if(!g_atr.GetSLTP(entry, true, InpATRMultSL, InpATRMultTP, sl, tp, GetPointer(g_symbol)))
      return false;
   double lot = InpFixedLot > 0 ? InpFixedLot : g_risk.GetLotSize(g_atr.GetSLDistancePoints(true, InpATRMultSL));
   if(lot < g_symbol.LotsMin()) return false;

   if(!g_trade.Buy(lot, _Symbol, entry, sl, tp, "EACore"))
     {
      if(InpEnableLog) g_log.LogError("Buy failed", GetLastError());
      return false;
     }
   if(InpEnableLog)
      g_log.Log(_Symbol, "OPEN_BUY", g_trade.ResultOrder(), entry, sl, tp, lot, "EACore", "");
   return true;
  }
//+------------------------------------------------------------------+
//| Example: open SELL (call from your signal)                        |
//+------------------------------------------------------------------+
bool OpenSell()
  {
   if(!g_filters.CanOpenNewTrade()) return false;
   g_symbol.RefreshRates();
   double entry = g_symbol.Bid();
   double sl, tp;
   if(!g_atr.GetSLTP(entry, false, InpATRMultSL, InpATRMultTP, sl, tp, GetPointer(g_symbol)))
      return false;
   double lot = InpFixedLot > 0 ? InpFixedLot : g_risk.GetLotSize(g_atr.GetSLDistancePoints(false, InpATRMultSL));
   if(lot < g_symbol.LotsMin()) return false;

   if(!g_trade.Sell(lot, _Symbol, entry, sl, tp, "EACore"))
     {
      if(InpEnableLog) g_log.LogError("Sell failed", GetLastError());
      return false;
     }
   if(InpEnableLog)
      g_log.Log(_Symbol, "OPEN_SELL", g_trade.ResultOrder(), entry, sl, tp, lot, "EACore", "");
   return true;
  }
//+------------------------------------------------------------------+

//+------------------------------------------------------------------+
//| Robot Demo MT5 - educational rules-based prototype                |
//| No external services, DLLs or trained AI model.                   |
//+------------------------------------------------------------------+
#property strict
#property version "1.20"
#property description "Demo-only paired M1 orders with ATR stops; not AI."
#include <Trade/Trade.mqh>

input ENUM_TIMEFRAMES SignalTimeframe = PERIOD_M1;
input int FastEMA = 9;
input int SlowEMA = 21;
input int ATRPeriod = 14;
input double StopATR = 2.0;
input double RewardRisk = 1.5;
input double RiskPercent = 0.5;
input int MaxPositions = 2; // Set to 2; includes all positions on this symbol.
input double MaxSpreadATR = 0.20;
input ulong MagicNumber = 26031201;
input int DeviationPoints = 20;

CTrade trade;
int fastHandle = INVALID_HANDLE;
int slowHandle = INVALID_HANDLE;
int atrHandle = INVALID_HANDLE;
datetime lastBar = 0;

int OnInit()
{
   if(FastEMA < 2 || SlowEMA <= FastEMA || ATRPeriod < 2 ||
      StopATR <= 0 || RewardRisk <= 0 || RiskPercent <= 0 || RiskPercent > 1 ||
      MaxSpreadATR <= 0 || DeviationPoints < 0 || MaxPositions != 2)
   {
      Print("Invalid inputs: risk must be >0 and <=1%, slow EMA > fast EMA, MaxPositions must be 2.");
      return INIT_PARAMETERS_INCORRECT;
   }
   fastHandle = iMA(_Symbol, SignalTimeframe, FastEMA, 0, MODE_EMA, PRICE_CLOSE);
   slowHandle = iMA(_Symbol, SignalTimeframe, SlowEMA, 0, MODE_EMA, PRICE_CLOSE);
   atrHandle = iATR(_Symbol, SignalTimeframe, ATRPeriod);
   if(fastHandle == INVALID_HANDLE || slowHandle == INVALID_HANDLE || atrHandle == INVALID_HANDLE)
   {
      Print("Indicator initialization failed: ", GetLastError());
      return INIT_FAILED;
   }
   trade.SetExpertMagicNumber(MagicNumber);
   trade.SetDeviationInPoints((ulong)DeviationPoints);
   trade.SetTypeFillingBySymbol(_Symbol);
   // Do not trade immediately after startup on an old signal.
   lastBar = iTime(_Symbol, SignalTimeframe, 0);
   Print("Demo prototype started for ", _Symbol, ". No live trading permitted.");
   return INIT_SUCCEEDED;
}

void OnDeinit(const int reason)
{
   if(fastHandle != INVALID_HANDLE) IndicatorRelease(fastHandle);
   if(slowHandle != INVALID_HANDLE) IndicatorRelease(slowHandle);
   if(atrHandle != INVALID_HANDLE) IndicatorRelease(atrHandle);
   Comment("");
}

int PositionsOnSymbol()
{
   int count = 0;
   for(int i = PositionsTotal()-1; i >= 0; --i)
   {
      ulong ticket = PositionGetTicket(i);
      if(ticket != 0 && PositionGetString(POSITION_SYMBOL) == _Symbol) count++;
   }
   return count;
}

bool ReadValue(int handle, int shift, double &value)
{
   double buffer[1];
   if(CopyBuffer(handle, 0, shift, 1, buffer) != 1) return false;
   value = buffer[0];
   return MathIsValidNumber(value) && value != EMPTY_VALUE;
}

double DownToTick(double price, double tickSize)
{
   return NormalizeDouble(MathFloor(price / tickSize + 1e-9) * tickSize, _Digits);
}
double UpToTick(double price, double tickSize)
{
   return NormalizeDouble(MathCeil(price / tickSize - 1e-9) * tickSize, _Digits);
}

void OnTick()
{
   if(!MQLInfoInteger(MQL_TESTER) && AccountInfoInteger(ACCOUNT_TRADE_MODE) != ACCOUNT_TRADE_MODE_DEMO)
   {
      Comment("Robot DEMO ONLY: gunakan akun demo. Tidak membuka posisi di akun real.");
      return;
   }
   Comment("Robot Demo MT5 | ", _Symbol, " | ", EnumToString(SignalTimeframe),
           "\nStrategi EMA/ATR M1, bukan AI. Demo saja. Max posisi: ", MaxPositions);
   datetime bar = iTime(_Symbol, SignalTimeframe, 0);
   if(bar <= 0) return;
   if(lastBar == 0) { lastBar = bar; return; }
   if(bar == lastBar) return;
   lastBar = bar;

   if(!TerminalInfoInteger(TERMINAL_CONNECTED) && !MQLInfoInteger(MQL_TESTER)) { Print("No connection; signal skipped."); return; }
   if(!MQLInfoInteger(MQL_TRADE_ALLOWED) || !TerminalInfoInteger(TERMINAL_TRADE_ALLOWED) ||
      !AccountInfoInteger(ACCOUNT_TRADE_ALLOWED) || !AccountInfoInteger(ACCOUNT_TRADE_EXPERT))
   { Print("Automated trading not allowed; signal skipped."); return; }
   // Count all positions, including manual trades and other EAs, on this symbol.
   if(AccountInfoInteger(ACCOUNT_MARGIN_MODE) != ACCOUNT_MARGIN_MODE_RETAIL_HEDGING)
   { Print("Two separate positions require a hedging account; signal skipped."); return; }
   if(PositionsOnSymbol() != 0)
   { Print("Existing position on symbol; pair skipped."); return; }
   if(BarsCalculated(fastHandle) < SlowEMA + 3 || BarsCalculated(slowHandle) < SlowEMA + 3 || BarsCalculated(atrHandle) < ATRPeriod + 3)
   { Print("Indicators not ready; signal skipped."); return; }

   double f1, f2, s1, s2, atr;
   if(!ReadValue(fastHandle,1,f1) || !ReadValue(fastHandle,2,f2) ||
      !ReadValue(slowHandle,1,s1) || !ReadValue(slowHandle,2,s2) || !ReadValue(atrHandle,1,atr) || atr <= 0)
   { Print("Indicator data unavailable; signal skipped."); return; }
   // Enter in the EMA trend direction, once per completed signal candle.
   // This deliberately generates more opportunities than a crossover-only strategy.
   bool buy = f1 > s1 && f1 > f2;
   bool sell = f1 < s1 && f1 < f2;
   if(!buy && !sell) return;

   // OpenPosition recalculates quote, risk, stops and margin for each order.
   if(!OpenPosition(buy,atr)) return;
   // Never send a second order until the first position and its stops are visible.
   if(PositionsOnSymbol() != 1 || !PairFirstPositionProtected())
   { Print("First position not confirmed with SL and TP; second order skipped. Check Trade tab."); return; }
   if(!OpenPosition(buy,atr))
      Print("Second order not confirmed; first position may remain open. Check Trade tab.");
}

bool PairFirstPositionProtected()
{
   for(int i=PositionsTotal()-1; i>=0; --i)
   {
      ulong ticket=PositionGetTicket(i);
      if(ticket != 0 && PositionGetString(POSITION_SYMBOL)==_Symbol &&
         (ulong)PositionGetInteger(POSITION_MAGIC)==MagicNumber &&
         PositionGetDouble(POSITION_SL)>0 && PositionGetDouble(POSITION_TP)>0)
         return true;
   }
   return false;
}

bool OpenPosition(bool buy, double atr)
{
   if(PositionsOnSymbol() >= MaxPositions) { Print("Position limit reached."); return false; }
   MqlTick tick;
   if(!SymbolInfoTick(_Symbol,tick) || tick.ask <= 0 || tick.bid <= 0 || tick.ask < tick.bid) return false;
   double spread = tick.ask - tick.bid;
   if(spread > atr * MaxSpreadATR) { Print("Spread too high; order skipped."); return false; }
   double tickSize = SymbolInfoDouble(_Symbol,SYMBOL_TRADE_TICK_SIZE);
   double point = SymbolInfoDouble(_Symbol,SYMBOL_POINT);
   if(tickSize <= 0 || point <= 0) return false;
   double minDistance = (double)SymbolInfoInteger(_Symbol,SYMBOL_TRADE_STOPS_LEVEL) * point + tickSize;
   double entry = buy ? tick.ask : tick.bid;
   double distance = MathMax(StopATR * atr, minDistance + spread);
   double sl = buy ? DownToTick(entry-distance,tickSize) : UpToTick(entry+distance,tickSize);
   double tp = buy ? UpToTick(entry+distance*RewardRisk,tickSize) : DownToTick(entry-distance*RewardRisk,tickSize);
   if(sl <= 0 || tp <= 0 || (buy && (tick.bid-sl < minDistance || tp-tick.bid < minDistance)) ||
      (sell && (sl-tick.ask < minDistance || tick.ask-tp < minDistance)))
   { Print("Stops invalid for broker; order skipped."); return false; }

   ENUM_ORDER_TYPE orderType = buy ? ORDER_TYPE_BUY : ORDER_TYPE_SELL;
   double lossOneLot = 0;
   if(!OrderCalcProfit(orderType,_Symbol,1.0,entry,sl,lossOneLot) || lossOneLot >= 0)
   { Print("Cannot calculate risk; order skipped."); return false; }
   double equity = AccountInfoDouble(ACCOUNT_EQUITY);
   double riskMoney = equity * RiskPercent / 100.0;
   double minLot = SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_MIN);
   double maxLot = SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_MAX);
   double step = SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_STEP);
   if(equity <= 0 || minLot <= 0 || maxLot < minLot || step <= 0) return false;
   double rawLot = MathMin(riskMoney / MathAbs(lossOneLot), maxLot);
   double lot = NormalizeDouble(MathFloor(rawLot / step + 1e-9) * step,8);
   if(lot < minLot) { Print("Risk size below broker minimum; order skipped. risk=",riskMoney,
      ", estimated minimum-lot loss=",MathAbs(lossOneLot)*minLot,", currency=",AccountInfoString(ACCOUNT_CURRENCY),
      ", raw lot=",rawLot,", minimum lot=",minLot,", SL distance=",MathAbs(entry-sl)); return false; }
   double margin = 0;
   if(!OrderCalcMargin(orderType,_Symbol,lot,entry,margin) || margin > AccountInfoDouble(ACCOUNT_MARGIN_FREE))
   { Print("Insufficient or uncalculable margin; order skipped."); return false; }

   bool sent = buy ? trade.Buy(lot,_Symbol,0,sl,tp,"Demo EMA ATR") : trade.Sell(lot,_Symbol,0,sl,tp,"Demo EMA ATR");
   uint result = trade.ResultRetcode();
   if(!sent || result != TRADE_RETCODE_DONE)
   {
      Print("Order not fully confirmed; retcode=",result," ",trade.ResultRetcodeDescription(),
            ". Check Trade tab for partial or pending execution.");
      return false;
   }
   Print("Order completed; volume=",lot,", requested SL=",sl,", TP=",tp,
         ". Check actual position and protection in Trade tab.");
   return true;
}

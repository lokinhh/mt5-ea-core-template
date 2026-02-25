//+------------------------------------------------------------------+
//|                                                        Logger.mqh |
//|                    mt5-ea-core-template — structured log file    |
//+------------------------------------------------------------------+
#property copyright "mt5-ea-core-template"
#property strict

//+------------------------------------------------------------------+
//| Log level                                                         |
//+------------------------------------------------------------------+
enum ENUM_LOG_LEVEL
  {
   LOG_LEVEL_OFF   = 0,
   LOG_LEVEL_ERROR = 1,
   LOG_LEVEL_INFO  = 2,
   LOG_LEVEL_DEBUG = 3
  };

//+------------------------------------------------------------------+
//| Structured Logger — one line per event (CSV-like)                 |
//| Columns: Time,Symbol,Event,Ticket,Price,SL,TP,Lot,Comment,Extra  |
//+------------------------------------------------------------------+
class CStructuredLogger
  {
private:
   int       m_handle;
   string    m_filename;
   ENUM_LOG_LEVEL m_level;
   string    m_sep;   // separator

   string    TimeStr(datetime t) { return TimeToString(t, TIME_DATE|TIME_SECONDS); }

public:
                     CStructuredLogger() : m_handle(INVALID_HANDLE), m_level(LOG_LEVEL_INFO), m_sep(",") {}
                    ~CStructuredLogger() { Close(); }

   bool              Init(const string filename, ENUM_LOG_LEVEL level = LOG_LEVEL_INFO)
     {
      m_level = level;
      m_filename = filename;
      m_handle = FileOpen(filename, FILE_WRITE|FILE_TXT|FILE_ANSI|FILE_READ|FILE_CSV, m_sep);
      if(m_handle == INVALID_HANDLE)
        {
         Print("Logger: failed to open ", filename, " err=", GetLastError());
         return false;
        }
      FileSeek(m_handle, 0, SEEK_END);
      if(FileTell(m_handle) == 0)
        FileWrite(m_handle, "Time", "Symbol", "Event", "Ticket", "Price", "SL", "TP", "Lot", "Comment", "Extra");
      return true;
     }

   void              Close()
     {
      if(m_handle != INVALID_HANDLE)
        {
         FileClose(m_handle);
         m_handle = INVALID_HANDLE;
        }
     }

   void              Log(const string symbol, const string event, ulong ticket,
                        double price, double sl, double tp, double lot,
                        const string comment = "", const string extra = "")
     {
      if(m_handle == INVALID_HANDLE) return;
      FileWrite(m_handle, TimeStr(TimeCurrent()), symbol, event, ticket, price, sl, tp, lot, comment, extra);
      FileFlush(m_handle);
     }

   void              LogEvent(const string event, const string comment = "", const string extra = "")
     {
      if(m_handle == INVALID_HANDLE || m_level < LOG_LEVEL_INFO) return;
      Log("", event, 0, 0, 0, 0, 0, comment, extra);
     }

   void              LogError(const string msg, int err = 0)
     {
      if(m_level < LOG_LEVEL_ERROR) return;
      Log("", "ERROR", 0, 0, 0, 0, 0, msg, IntegerToString(err));
     }
  };
//+------------------------------------------------------------------+

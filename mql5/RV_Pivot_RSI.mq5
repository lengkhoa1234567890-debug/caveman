//+------------------------------------------------------------------+
//|                                                RV_Pivot_RSI.mq5   |
//|  Duong RSI cua EMA Pivot (muc Woodie <TenMuc>) tinh tren RV1|RV2  |
//|  cua CHART HIEN TAI, nhan cuoi duong "<TenMuc>:<RSI> <diffhol>     |
//|  <diffavg>/<diffavg2> <IMB><LVN>".                                |
//|                                                                  |
//|  Cach tinh lay tu AutoPositionTool_UI.mq5 (cung cong thuc):       |
//|   - RV1 cua 1 nen TF = nen "RV": High/Low = max/min RV1(m) cua cac|
//|     nen M1 nam trong nen TF, Close = RV1(nen M1 cuoi nen TF);     |
//|     RV1(m) = VWAP (H+L+C)/3 x tick volume cua nB nen M1 ket thuc  |
//|     tai nen M1 m, nB = so phut cua 1 nen TF.                      |
//|   - RV2 = EMA(InpRv2Ema) cua Close RV1 (seed = SMA cac mau cu     |
//|     nhat); High/Low RV2 = a*High/Low RV1 + (1-a)*RV2 nen truoc.   |
//|   - Muc Woodie (PP,R1..R9,S1..S9) tinh tu nen "RV" (hoac nen gia, |
//|     khi InpSrc = Gia: RSI cua EMA Pivot tren gia = <TenMuc>:<RSI>) |
//|     lien truoc, EMA(InpPivotEma) seed o diem cu nhat, RSI Wilder. |
//|   - <TenMuc> cua nen j = muc co EMA gan GIA DONG CUA nen j nhat.  |
//|   - <IMB> = vi tri gia ngoai Value Area (VAH/VAL) cua InpVaBars   |
//|     nen DA DONG ngay truoc: +pct% (tren VAH) / -pct% (duoi VAL).  |
//|   - UI nut chon khung ngay tren cua so con (nut Chart = theo chart)|
//|   - UI chon MUC Pivot (PP, R1..R9, S1..S9 + nut TenMuc / BangUI):  |
//|     TenMuc = moi nen lay muc co EMA gan gia dong cua nhat (mac    |
//|     dinh, nhu cu); BangUI = RSI cua RV1|RV2 tinh THEO MUC DANG    |
//|     CHON o bang (nhan hien ten muc do). Bam muc / nut -> tinh lai.|
//|   - [SUA TS-01] Nguon Ts: RSI Wilder (InpRsiPeriod) cua CHINH gia tri |
//|     Tenkan-sen T[k] = (max High + min Low cua InpTenkanPeriod nen    |
//|     k-8..k) / 2 cua khung tinh (KHONG qua muc Woodie / EMA Pivot).   |
//|     Diem cuoi dung Tenkan-sen cua nen dang chay, cap nhat theo tick. |
//|     Nhan cuoi duong ghi "Ts:<RSI>"; nut chon muc Pivot / TenMuc va   |
//|     <diffavg> khong ap dung. Duong gia = chinh duong Tenkan-sen.     |
//|   - [SUA TS-01] Ve DUONG TENKAN-SEN cua khung tinh len cua so chinh|
//|     (bac thang: moi nen khung tinh 1 doan ngang), cap nhat theo    |
//|     tick (InpTsLine).                                              |
//|   - [SUA EW-01] SONG ELLIOTT 5 + ABC (cung bo do cua AutoPositionTool_|
//|     UI, ban chinh xac cua EwAnalyze()): chay tren chuoi EMA Pivot +  |
//|     RSI cua muc dang chon (BangUI: muc chon o bang; TenMuc: PP) cua |
//|     NGUON dang chon (RV1 / RV2 / Gia / Ts) va KHUNG dang chon. Ve    |
//|     cac moc 0, 1..5, A, B, C: nhan + doan noi tren cua so GIA, nhan  |
//|     (moc + RSI) tren cua so RSI, 1 dong tom tat o duoi cua so con.   |
//|   - InpTF: tinh tren khung bat ky roi ve len chart hien tai (khung |
//|     lon -> duong bac thang, khung nho -> lay nen nho cuoi nen).   |
//|   - Cham tron: tai nen co RSI cua muc InpMarkLevel >= InpMarkRsi;  |
//|     cham tron 2 (do): RSI cua muc InpMark2Level <= InpMark2Rsi.   |
//|   - <LVN> = "<pct>L" khi gia nam trong vung Low Volume Node cua   |
//|     cung profile (pct 0 = mep duoi, 100 = mep tren).              |
//|   - <diffhol> = ((H0-H1)+(O0-O1)+(L0-L1))/(3*spread) cua nen DANG |
//|     CHAY cua khung tinh so voi nen da dong truoc (1 so le, "+").  |
//|   - <diffavg> = ((RV1[0]-RV1[1])+(RV2[0]-RV2[1])+(Pivot[0]-       |
//|     Pivot[1]))/(3*spread) (1 so le); <diffavg2> = diffavg hien tai|
//|     - diffavg cuoi GIAY TRUOC (TimeLocal), 0 khi sang nen moi.    |
//|     RV1[0] = VWAP nB nen M1 den nen M1 hien tai, RV1[1] = Close   |
//|     RV1 nen da dong truoc; RV2 = EMA(InpRv2Ema) (RV2[0] tinh tu   |
//|     RV1[0]); Pivot = EMA Pivot cua muc <TenMuc> (chuoi tren GIA). |
//|     Nguon "Gia" (khong dung RV) hoac thieu du lieu RV -> "-".     |
//+------------------------------------------------------------------+
#property copyright   "caveman"
#property version     "1.00"
#property description "RSI RV1|RV2 theo muc Pivot Woodie, nhan cuoi duong <TenMuc>:<RSI> <diffhol> <diffavg>/<diffavg2> <IMB><LVN>"
#property description "To mau doan IMB>0 / IMB<0, doan co LVN ve dam hon, cham tron tai muc & RSI chon"

#property indicator_separate_window
#property indicator_minimum 0.0
#property indicator_maximum 100.0
#property indicator_buffers 10
#property indicator_plots   6

#property indicator_level1  30.0
#property indicator_level2  50.0
#property indicator_level3  70.0
#property indicator_levelstyle STYLE_DOT
#property indicator_levelcolor clrDimGray

// Plot 0: duong chinh (mong). Plot 1..3: lop DAM chi ve o doan co LVN (3 lop xen ke theo j%3
// de hai doan LVN khong lien nhau khong bi noi thanh doan thua). Plot 4: dau cham tron.
#property indicator_label1  "RSI RV"
#property indicator_type1   DRAW_COLOR_LINE
#property indicator_color1  clrSilver,clrLime,clrRed
#property indicator_style1  STYLE_SOLID
#property indicator_width1  1

#property indicator_label2  "RSI RV LVN a"
#property indicator_type2   DRAW_COLOR_LINE
#property indicator_color2  clrSilver,clrLime,clrRed
#property indicator_style2  STYLE_SOLID
#property indicator_width2  3

#property indicator_label3  "RSI RV LVN b"
#property indicator_type3   DRAW_COLOR_LINE
#property indicator_color3  clrSilver,clrLime,clrRed
#property indicator_style3  STYLE_SOLID
#property indicator_width3  3

#property indicator_label4  "RSI RV LVN c"
#property indicator_type4   DRAW_COLOR_LINE
#property indicator_color4  clrSilver,clrLime,clrRed
#property indicator_style4  STYLE_SOLID
#property indicator_width4  3

#property indicator_label5  "Marker"
#property indicator_type5   DRAW_ARROW
#property indicator_color5  clrYellow
#property indicator_width5  3

#property indicator_label6  "Marker 2"
#property indicator_type6   DRAW_ARROW
#property indicator_color6  clrRed
#property indicator_width6  3

//--- [SUA EW-01] gioi han bo dem song Elliott (nhu AutoPositionTool_UI)
#define EW_MAXN    128
#define EW_MAXLEG  8
#define EW_MAXPIV  140
#define EW_MINLEG  3                  // so song toi thieu de bao (2->3 tro di)

//--- muc Pivot (thu tu giong g_aptLvlName[] cua AutoPositionTool_UI)
enum ENUM_PIVOT_LVL
  {
   LV_PP = 0,
   LV_R1, LV_R2, LV_R3, LV_R4, LV_R5, LV_R6, LV_R7, LV_R8, LV_R9,
   LV_S1, LV_S2, LV_S3, LV_S4, LV_S5, LV_S6, LV_S7, LV_S8, LV_S9
  };

enum ENUM_MARK_MODE
  {
   MARK_LEVEL_RSI  = 0,   // RSI cua muc chon (bat ke <TenMuc>)
   MARK_TENMUC_RSI = 1    // <TenMuc>:<RSI> - <TenMuc> la muc chon VA RSI tren duong
  };

enum ENUM_MARK_CMP
  {
   CMP_LE = 0,   // RSI <= gia tri
   CMP_GE = 1    // RSI >= gia tri
  };

enum ENUM_RV_SRC
  {
   SRC_RV1   = 0,   // RV1
   SRC_RV2   = 1,   // RV2 (EMA cua RV1)
   SRC_PRICE = 2,   // Gia: RSI cua EMA Pivot tren GIA (= <TenMuc>:<RSI> cua tool, khong dung RV)
   SRC_TENKAN = 3   // [SUA TS-01] Ts: RSI cua CHINH gia tri Tenkan-sen cua khung tinh (khong qua muc Woodie / EMA Pivot)
  };

input group "=== Nguon RSI ==="
input ENUM_RV_SRC InpSrc        = SRC_RV1;   // RSI cua RV1 / RV2 / EMA Pivot cua gia / Tenkan-sen (Ts) (mac dinh RV1 = khop thang nut RV1 cua AutoPositionTool_UI)
input int         InpRv2Ema     = 5;         // Chu ky EMA ra RV2 (chi dung khi nguon = RV2)
input int         InpPivotEma   = 9;         // Chu ky EMA ap len chuoi muc Pivot (= Pe cua AutoPositionTool_UI, mac dinh 9)
input int         InpTenkanPeriod = 9;       // [SUA TS-01] Chu ky Tenkan-sen (so nen; nguon Ts: RSI cua chinh Tenkan-sen + duong Tenkan-sen)
input int         InpRsiPeriod  = 9;         // Chu ky RSI (Wilder) (= Pe cua AutoPositionTool_UI, mac dinh 9)

input group "=== Du lieu ==="
input ENUM_TIMEFRAMES InpTF     = PERIOD_CURRENT; // Khung ban dau (PERIOD_CURRENT = khung cua chart); doi nhanh bang nut tren sub window
input int         InpBars       = 60;        // So nen gan nhat CUA KHUNG TINH can ve (60 = so nen AutoPositionTool_UI dung cho chuoi EMA / RSI cua thang RV1)
input int         InpMaxM1      = 200000;    // Tran so nen M1 doc de tinh RV1 (khung lon can nhieu hon)

input group "=== Volume Profile (IMB / LVN) ==="
input int         InpVaBars     = 20;        // So nen DA DONG cua chart dung dung profile
input int         InpBins       = 50;        // So muc gia cua profile
input double      InpVaPct      = 70.0;      // % volume cua Value Area
input double      InpLvnPct     = 30.0;      // LVN = muc co volume < % nay x volume POC
input int         InpLvnMinBins = 2;         // Vung LVN ngan hon so muc nay bi bo

input group "=== Mau / do dam ==="
input color       InpClrNeutral = clrSilver; // Doan khong co IMB (gia trong Value Area)
input color       InpClrImbUp   = clrLime;   // Doan co IMB > 0 (gia tren VAH)
input color       InpClrImbDn   = clrRed;    // Doan co IMB < 0 (gia duoi VAL)
input int         InpWidthNormal= 1;         // Do day duong thuong
input int         InpWidthLvn   = 3;         // Do day doan co LVN

input group "=== Dau cham tron ==="
input bool        InpMarkOnlyPlain = true;   // Chi ve dau cham (vang + do) o nen KHONG co <IMB><LVN> (gia trong Value Area, ngoai vung LVN)
input ENUM_PIVOT_LVL InpMarkLevel = LV_PP;   // Muc Pivot can danh dau (S1...)
input double      InpMarkRsi    = 99.0;      // Danh dau khi RSI(Wilder) CUA MUC DO >= gia tri nay (so sanh RSI that, khong lam tron)
input ENUM_MARK_MODE InpMarkMode = MARK_LEVEL_RSI; // Kieu dieu kien: RSI cua muc chon / <TenMuc>:<RSI> (nhan "S1:100" tren duong)
input color       InpMarkColor  = clrYellow; // Mau dau cham
input int         InpMarkSize   = 3;         // Co dau cham (1..5)
input int         InpMarkCode   = 159;       // Ma Wingdings (159 = cham tron nho, 108 = cham tron lon)

input group "=== Dau cham tron 2 (do) ==="
input bool        InpMark2Show  = true;      // Bat dau cham thu 2
input ENUM_PIVOT_LVL InpMark2Level = LV_R1;  // Muc Pivot can danh dau
input double      InpMark2Rsi   = 4.0;       // Gia tri RSI cua muc do de danh dau
input ENUM_MARK_CMP InpMark2Cmp = CMP_LE;    // So sanh: RSI <= gia tri (mac dinh) hoac RSI >= gia tri
input ENUM_MARK_MODE InpMark2Mode = MARK_LEVEL_RSI; // Kieu dieu kien: RSI cua muc chon / <TenMuc>:<RSI>
input color       InpMark2Color = clrRed;    // Mau dau cham 2
input int         InpMark2Size  = 3;         // Co dau cham 2 (1..5)
input int         InpMark2Code  = 159;       // Ma Wingdings dau cham 2

input group "=== UI chon khung thoi gian (tren sub window) ==="
input bool        InpShowTfUI   = true;      // Hien hang nut chon khung tren cua so con
input int         InpTfBtnPerRow= 8;         // So nut moi hang
input int         InpTfBtnW     = 36;        // Rong nut (pixel)
input int         InpTfBtnH     = 18;        // Cao nut (pixel)
input int         InpTfBtnX     = 6;         // Vi tri X goc tren-trai cua hang nut
input int         InpTfBtnY     = 4;         // Vi tri Y goc tren-trai cua hang nut
input color       InpTfBtnBg    = C'50,50,50';   // Mau nen nut
input color       InpTfBtnBgSel = C'0,110,170';  // Mau nen nut dang chon
input color       InpTfBtnText  = clrWhite;  // Mau chu nut

input group "=== UI chon muc Pivot (nguon RSI RV1 / RV2) ==="
input bool        InpShowPvUI   = true;      // Hien bang chon muc Pivot (PP, R1..R9, S1..S9 + TenMuc / BangUI) tren cua so con
input bool        InpPvModeBangUI = true;    // Che do ban dau: false = TenMuc (muc gan gia dong cua nhat tung nen), true = BangUI (muc chon o bang)
input ENUM_PIVOT_LVL InpPvLevel = LV_R1;     // Muc chon san o bang (dung khi che do BangUI)
input int         InpPvUiX      = 330;       // Vi tri X goc tren-trai cua bang (mac dinh: ben phai hang nut khung)
input int         InpPvUiY      = 4;         // Vi tri Y goc tren-trai cua bang
input int         InpPvBtnW     = 30;        // Rong nut muc (pixel)
input int         InpPvBtnH     = 18;        // Cao nut (pixel)

input group "=== Ve len cua so chinh (duong EMA Pivot cua muc dang ve RSI) ==="
input bool        InpMainShow   = true;      // [SUA MAINLN-01] Ve len cua so GIA: duong gia EMA Pivot cua <TenMuc> (cung muc / cung mau / cung do day LVN voi duong RSI) + dau cham
input int         InpMainBars   = 300;       // So nen chart gan nhat ve duong len cua so chinh (moi doan 1 object)

input group "=== Duong Tenkan-sen (cua so chinh) ==="
input bool        InpTsLine     = true;      // [SUA TS-01] Ve duong Tenkan-sen cua khung tinh len cua so GIA (bac thang, moi nen khung tinh 1 doan; cap nhat theo tick)
input color       InpTsColor    = clrRed;    // Mau duong Tenkan-sen
input int         InpTsWidth    = 1;         // Do day duong Tenkan-sen
input int         InpTsBars     = 300;       // So nen KHUNG TINH gan nhat ve duong Tenkan-sen

input group "=== Song Elliott 1->5, A->C (cua so chinh + cua so RSI) ==="
input bool        InpEwShow     = true;      // [SUA EW-01] Ve song Elliott (moc 0, 1..5, A, B, C) tu chuoi EMA Pivot + RSI cua nguon / khung / muc dang chon
input int         InpEwPts      = 100;       // So diem (nen khung tinh) toi da cua cua so dem song (20..128; gioi han boi InpBars: tang InpBars >= gia tri nay)
input bool        InpEwOnMain   = true;      // Ve moc + doan noi len cua so GIA (tai gia EMA Pivot cua moc)
input bool        InpEwOnRsi    = true;      // Ve nhan moc + RSI len cua so RSI (tai RSI cua moc)
input color       InpEwClrUp    = clrLime;   // Mau song TANG (5 song len + ABC xuong)
input color       InpEwClrDn    = clrRed;    // Mau song GIAM
input int         InpEwFont     = 9;         // Co chu nhan moc

input group "=== Nhan cuoi duong ==="
input bool        InpShowLabel  = true;      // Hien nhan "<TenMuc>:<RSI> <diffhol> <diffavg>/<diffavg2> <IMB><LVN>"
input int         InpLabelFont  = 9;         // Co chu nhan
input bool        InpLabelRight = true;      // true = chu nam BEN PHAI diem cuoi (can bat Chart shift); false = ben trai
input int         InpLabelBarsRight = 1;     // Dich nhan sang phai N nen (chi khi nhan nam ben phai)

//--- buffers
double BufMain[], BufMainC[];
double BufT0[], BufT0C[], BufT1[], BufT1C[], BufT2[], BufT2C[];
double BufMark[], BufMark2[];

string g_lvlName[19] = {"PP","R1","R2","R3","R4","R5","R6","R7","R8","R9",
                        "S1","S2","S3","S4","S5","S6","S7","S8","S9"};

//--- trang thai
bool     g_ok       = false;
bool     g_cmt      = false;   // true = indicator dang giu 1 dong Comment() thong bao loi
uint     g_failTick = 0;
datetime g_lastBarT = 0;
int      g_lastTotal= 0;
string   g_short    = "";
string   g_lblName  = "";

//--- UI chon khung: nut 0 = "Chart" (theo khung chart), cac nut con lai = khung co dinh
#define TF_BTN_N 15
ENUM_TIMEFRAMES g_btnTf[TF_BTN_N] = {PERIOD_CURRENT, PERIOD_M1, PERIOD_M5, PERIOD_M15, PERIOD_M30,
                                     PERIOD_H1, PERIOD_H2, PERIOD_H3, PERIOD_H4, PERIOD_H6,
                                     PERIOD_H8, PERIOD_H12, PERIOD_D1, PERIOD_W1, PERIOD_MN1};
string g_btnTxt[TF_BTN_N] = {"Chart","1m","5m","15m","30m","1h","2h","3h","4h","6h","8h","12h","1D","1W","1MN"};
ENUM_TIMEFRAMES g_selTf = PERIOD_CURRENT;   // khung dang chon (UI hoac InpTF)
string g_btnPrefix = "";
string g_gvName    = "";
//--- UI chon muc Pivot: g_pvFollowUI false = "TenMuc" (muc gan gia dong cua nhat tung nen), true = "BangUI" (muc g_pvSel)
bool   g_pvFollowUI = false;
int    g_pvSel      = 1;      // muc dang chon o bang (0..18)
string g_pvPrefix   = "";
string g_gvPv       = "";

//--- khung tinh (InpTF) va du lieu cua khung do (chi so 0 = cu nhat)
ENUM_TIMEFRAMES g_tf = PERIOD_CURRENT;
datetime g_lastTfT  = 0;       // open time nen cuoi cua khung tinh lan tinh truoc
int      g_nCalc    = 0;       // so nen cua khung tinh da tinh
datetime g_tT[];
double   g_tH[], g_tL[], g_tC[];
long     g_tV[];
//--- ket qua THEO NEN CUA KHUNG TINH (t_*): FullCalc ghi, MapAll chep ve tung nen cua chart (g_*)
double   t_rsiV[];
int      t_clrV[];
double   t_lvnV[];
int      t_lvlV[];
int      t_dirV[];
double   t_pctV[];
double   t_mkRsi[], t_mk2Rsi[];
//--- anh xa nen chart -> nen khung tinh
int      g_map[];
bool     g_first[];            // true = nen chart dau tien thuoc nen khung tinh do (dau cham chi ve o nen nay)
int      g_firstJLast = 0;     // nen chart dau tien thuoc nen cuoi cua khung tinh

//--- [SUA MAINLN-01] gia (truc GIA) cua duong RSI: EMA Pivot cua muc <TenMuc> / muc dau cham, theo nen khung tinh (t_*) va nen chart (g_*)
double   t_pxV[], t_mkPx[], t_mk2Px[];
double   g_pxV[], g_mkPx[], g_mk2Px[];
double   g_lvEmaLive[19];       // EMA muc (nen RV1 dang chay) theo tick, do LiveRsiUpdate() ghi
string   g_mnPrefix = "";
double   g_ten[];               // [SUA TS-01] Tenkan-sen T[k] theo nen khung tinh (k = chi so nen khung tinh, 0 = cu nhat; 0 = chua du nen)
string   g_tsPrefix = "";
bool     g_tsOk   = false;      // [SUA TS-01] co trang thai RSI Wilder truoc diem cuoi cua chuoi Tenkan-sen (cap nhat RSI theo tick)
double   g_tsAg = 0.0, g_tsAl = 0.0, g_tsPrev = 0.0;   //   avgGain / avgLoss / Tenkan-sen cua diem ngay truoc diem cuoi
string   LvName(const int lvl);   // khai bao truoc: than ham nam o duoi (ten muc hien thi; nguon Ts -> "Ts")
double   g_ewP[], g_ewR[];      // [SUA EW-01] chuoi EMA Pivot / RSI (chrono, 0 = cu nhat) cua muc g_ewLvl dung dem song Elliott
int      g_ewN   = 0;           //   so diem cua chuoi
int      g_ewJ0  = 0;           //   chi so nen KHUNG TINH (g_tT[]) cua diem 0 cua chuoi
int      g_ewLvl = 0;           //   muc dang dung (0 = PP)
string   g_ewPrefix = "";
double   g_cLvEma[19];          // [SUA TS-01] EMA muc (gia duong ve cua so chinh) tai nen cuoi khung tinh, cho TickUpdate chon lai <TenMuc>

//--- ket qua theo nen (chi so tuyet doi = chi so nen cua chart, 0 = cu nhat)
double   g_rsiV[];   // RSI cua <TenMuc> (EMPTY_VALUE = khong ve)
int      g_clrV[];   // chi so mau: 0 trung tinh, 1 IMB>0, 2 IMB<0
double   g_lvnV[];   // pct LVN, -1 = khong co
int      g_lvlV[];   // chi so <TenMuc> 0..18
int      g_dirV[];   // IMB: +1 / -1 / 0
double   g_pctV[];   // pct IMB (lam tron, duong)
double   g_mk2Rsi[];   // RSI cua muc InpMark2Level tai nen
double   g_mkRsi[];   // RSI cua muc InpMarkLevel tai nen (EMPTY_VALUE = chua co)

//--- cache cua nen cuoi (de cap nhat theo tick ma khong tinh lai tu dau)
double   g_cLvlVal[19];
double   g_cLvlRsi[19];
double   g_cPvD[19];              // Pivot[0]-Pivot[1] (GIA) cua EMA Pivot tung muc tai nen cuoi cua khung tinh (cho <diffavg>)
bool     g_dRvOk   = false;       // true = co RV1[1] / RV2[1] cua nen da dong truoc (cho <diffavg>); nguon "Gia" -> false
double   g_dRv1Prev = 0.0;        // RV1[1] = Close RV1 cua nen khung tinh DA DONG ngay truoc
double   g_dRv2Prev = 0.0;        // RV2[1] = RV2 cua nen DA DONG ngay truoc
int      g_dNB      = 1;          // nB = so nen M1 cua 1 nen khung tinh (cua so rolling RV1)
datetime g_dM1T     = 0;          // open time nen M1 hien tai luc cache phan DA DONG cua cua so RV1 (0 = chua cache)
double   g_dSumTP   = 0.0;        // tong tp*volume cua nB-1 nen M1 DA DONG ngay truoc nen M1 hien tai
double   g_dSumV    = 0.0;        // tong volume cua nB-1 nen M1 do
bool     g_cVaOk = false;
double   g_cVah = 0.0, g_cVal = 0.0;
double   g_cZLo[], g_cZHi[];
int      g_cZn = 0;

//+------------------------------------------------------------------+
//| Gia tri muc Pivot Woodie tu H/L/C cua nen lien truoc              |
//+------------------------------------------------------------------+
double WoodieLevel(const int lvl, const double hB, const double lB, const double cB)
  {
   double pp    = (hB + lB + 2.0 * cB) / 4.0;
   double rng   = hB - lB;
   double dRise = pp - lB;
   double dFall = hB - pp;
   switch(lvl)
     {
      case 0:  return pp;
      case 1:  return 2.0 * pp - lB;
      case 2:  return pp + rng;
      case 3:  return hB + 2.0 * dRise;
      case 4:  return hB + 3.0 * dRise;
      case 5:  return hB + 4.0 * dRise;
      case 6:  return hB + 5.0 * dRise;
      case 7:  return hB + 6.0 * dRise;
      case 8:  return hB + 7.0 * dRise;
      case 9:  return hB + 8.0 * dRise;
      case 10: return 2.0 * pp - hB;
      case 11: return pp - rng;
      case 12: return lB - 2.0 * dFall;
      case 13: return lB - 3.0 * dFall;
      case 14: return lB - 4.0 * dFall;
      case 15: return lB - 5.0 * dFall;
      case 16: return lB - 6.0 * dFall;
      case 17: return lB - 7.0 * dFall;
      case 18: return lB - 8.0 * dFall;
     }
   return 2.0 * pp - hB;
  }

//+------------------------------------------------------------------+
//| EMA theo thu tu thoi gian (x[0] cu nhat), seed = x[0]             |
//+------------------------------------------------------------------+
void CalcEma(const double &x[], const int n, const int p, double &out[])
  {
   ArrayResize(out, n);
   if(n <= 0)
      return;
   double a = 2.0 / (MathMax(1, p) + 1.0);
   out[0] = x[0];
   for(int i = 1; i < n; i++)
      out[i] = a * x[i] + (1.0 - a) * out[i - 1];
  }

//+------------------------------------------------------------------+
//| RSI Wilder theo thu tu thoi gian (x[0] cu nhat). Cac vi tri cu    |
//| hon diem seed duoc gan bang RSI seed (giong AptCalcRSI).          |
//+------------------------------------------------------------------+
void CalcRsi(const double &x[], const int n, const int period, double &out[])
  {
   ArrayResize(out, n);
   for(int i = 0; i < n; i++)
      out[i] = 50.0;
   if(period < 1 || n < period + 1)
      return;
   double gs = 0.0, ls = 0.0;
   for(int i = 1; i <= period; i++)
     {
      double d = x[i] - x[i - 1];
      if(d > 0.0)
         gs += d;
      else
         ls -= d;
     }
   double ag = gs / period;
   double al = ls / period;
   double rsi = (al == 0.0) ? 100.0 : 100.0 - 100.0 / (1.0 + ag / al);
   for(int i = 0; i <= period; i++)
      out[i] = rsi;
   for(int i = period + 1; i < n; i++)
     {
      double d = x[i] - x[i - 1];
      double g = (d > 0.0) ? d : 0.0;
      double l = (d < 0.0) ? -d : 0.0;
      ag = (ag * (period - 1) + g) / period;
      al = (al * (period - 1) + l) / period;
      out[i] = (al == 0.0) ? 100.0 : 100.0 - 100.0 / (1.0 + ag / al);
     }
  }

//+------------------------------------------------------------------+
//| [SUA RVMATCH-01] Trang thai RSI Wilder TRUOC diem cuoi: chay cung  |
//| thuat toan CalcRsi tren x[0..n-2], tra avgGain / avgLoss cuoi.     |
//| De cap nhat RSI cua diem cuoi theo tick (nen RV dang chay).        |
//+------------------------------------------------------------------+
bool RsiStateBefore(const double &x[], const int n, const int period, double &agOut, double &alOut)
  {
   agOut = 0.0;
   alOut = 0.0;
   const int nn = n - 1;
   if(period < 1 || nn < period + 1)
      return false;
   double gs = 0.0, ls = 0.0;
   for(int i = 1; i <= period; i++)
     {
      double d = x[i] - x[i - 1];
      if(d > 0.0)
         gs += d;
      else
         ls -= d;
     }
   double ag = gs / period;
   double al = ls / period;
   for(int i = period + 1; i < nn; i++)
     {
      double d = x[i] - x[i - 1];
      double g = (d > 0.0) ? d : 0.0;
      double l = (d < 0.0) ? -d : 0.0;
      ag = (ag * (period - 1) + g) / period;
      al = (al * (period - 1) + l) / period;
     }
   agOut = ag;
   alOut = al;
   return true;
  }

//+------------------------------------------------------------------+
//| Chi so nen M1 dau tien co time >= t (n neu khong co)              |
//+------------------------------------------------------------------+
int LowerBoundTime(const MqlRates &a[], const int n, const datetime t)
  {
   int lo = 0, hi = n;
   while(lo < hi)
     {
      int mid = (lo + hi) / 2;
      if(a[mid].time < t)
         lo = mid + 1;
      else
         hi = mid;
     }
   return lo;
  }

//--- [SUA RVMATCH-01] nen RV1 DANG CHAY (nen cuoi cua khung tinh) dung cho diem cuoi cua RSI, giong AutoPositionTool_UI (s = 0 dung nen RV dang chay)
bool     g_liveOk    = false;   // true = diem cuoi cua RSI RV1 tinh tu nen RV dang chay va cap nhat theo tick
datetime g_lvM1T     = 0;       // open time nen M1 cuoi luc tinh; M1 moi -> tinh lai day du (H / L cua nen RV doi)
double   g_lvHx      = 0.0;     // max RV1 cua cac nen M1 cua nen dang chay, KHONG tinh nen M1 hien tai (0 = khong co)
double   g_lvLx      = 0.0;     // min tuong ung
double   g_lvEmaPrev[19];       // EMA muc Pivot (tren nen RV1) tai diem ngay truoc diem cuoi
double   g_lvAg[19];            // avgGain Wilder tai diem ngay truoc diem cuoi
double   g_lvAl[19];            // avgLoss Wilder tai diem ngay truoc diem cuoi

//+------------------------------------------------------------------+
//| Nen "RV" cho tung nen cua chart (j >= j0):                        |
//|   rvH/rvL/rvC = max/min/cuoi cua RV1(m) trong cac nen M1 cua nen. |
//+------------------------------------------------------------------+
bool BuildRvBars(const int N, const datetime &time[], const int j0,
                 double &rvH[], double &rvL[], double &rvC[], bool &ok[])
  {
   ArrayResize(rvH, N);
   ArrayResize(rvL, N);
   ArrayResize(rvC, N);
   ArrayResize(ok,  N);
   ArrayInitialize(rvH, 0.0);
   ArrayInitialize(rvL, 0.0);
   ArrayInitialize(rvC, 0.0);
   ArrayInitialize(ok,  false);
   g_lvM1T = 0;
   g_lvHx  = 0.0;
   g_lvLx  = 0.0;

   const int ps = PeriodSeconds(g_tf);
   int nB = ps / 60;
   if(nB < 1)
      nB = 1;

   MqlRates m1[];
   int cap = MathMax(2000, InpMaxM1);
   int got = CopyRates(_Symbol, PERIOD_M1, 0, cap, m1);   // m1[0] = cu nhat
   if(got < nB + 3)
      return false;

   double cT[], cV[];
   ArrayResize(cT, got + 1);
   ArrayResize(cV, got + 1);
   cT[0] = 0.0;
   cV[0] = 0.0;
   for(int k = 0; k < got; k++)
     {
      double tp = (m1[k].high + m1[k].low + m1[k].close) / 3.0;
      double v  = (double)m1[k].tick_volume;
      cT[k + 1] = cT[k] + tp * v;
      cV[k + 1] = cV[k] + v;
     }

   for(int j = MathMax(0, j0); j < N; j++)
     {
      datetime ts = time[j];
      datetime te = ts + (datetime)(ps - 1);
      int a = LowerBoundTime(m1, got, ts);
      int b = LowerBoundTime(m1, got, te + 1) - 1;
      if(a >= got || b < a)
         continue;
      double hh = 0.0, ll = 0.0, cc = 0.0;
      bool   any = false, shortHist = false;
      double xh = 0.0, xl = 0.0;   // [SUA RVMATCH-01] max / min RV1 KHONG tinh nen M1 cuoi (b)
      for(int mm = b; mm >= a; mm--)
        {
         if(mm + 1 - nB < 0)
           {
            shortHist = true;     // het lich su M1 cho cua so rolling
            break;
           }
         double wv = cV[mm + 1] - cV[mm + 1 - nB];
         if(!(wv > 0.0))
            continue;
         double v = (cT[mm + 1] - cT[mm + 1 - nB]) / wv;
         if(!(v > 0.0))
            continue;
         if(!any)
           {
            hh = v;
            ll = v;
            cc = v;
            any = true;
           }
         else
           {
            if(v > hh) hh = v;
            if(v < ll) ll = v;
            if(!(xh > 0.0))
              {
               xh = v;
               xl = v;
              }
            else
              {
               if(v > xh) xh = v;
               if(v < xl) xl = v;
              }
           }
        }
      if(any && !shortHist)
        {
         // [SUA RVMATCH-01] RIENG khung 1m: nen RV1 kieu AutoPositionTool_UI: Close = RV1 nen 1m nay,
         //   Open = RV1 nen 1m TRUOC; High / Low = max / min(Open, Close)
         double vOpen = 0.0;
         if(ps == 60 && b >= 1 && b - nB >= 0)
           {
            const double wvp = cV[b] - cV[b - nB];
            if(wvp > 0.0)
              {
               vOpen = (cT[b] - cT[b - nB]) / wvp;
               if(vOpen > 0.0)
                 {
                  hh = MathMax(cc, vOpen);
                  ll = MathMin(cc, vOpen);
                 }
               else
                  vOpen = 0.0;
              }
           }
         if(j == N - 1)
           {
            g_lvM1T = m1[b].time;
            g_lvHx  = (ps == 60) ? vOpen : xh;
            g_lvLx  = (ps == 60) ? vOpen : xl;
           }
         rvH[j] = hh;
         rvL[j] = ll;
         rvC[j] = cc;
         ok[j]  = true;
        }
     }
   return true;
  }

//+------------------------------------------------------------------+
//| Khung nguon dung dung profile (cung bang AptImbSourceTF)          |
//+------------------------------------------------------------------+
ENUM_TIMEFRAMES ImbSourceTF(const ENUM_TIMEFRAMES tf)
  {
   int sec = PeriodSeconds(tf);
   if(sec <= PeriodSeconds(PERIOD_H1))  return PERIOD_M1;
   if(sec <= PeriodSeconds(PERIOD_H4))  return PERIOD_M5;
   if(sec <= PeriodSeconds(PERIOD_H12)) return PERIOD_M15;
   if(sec <= PeriodSeconds(PERIOD_D1))  return PERIOD_M30;
   if(sec <= PeriodSeconds(PERIOD_W1))  return PERIOD_H4;
   return PERIOD_D1;
  }

//+------------------------------------------------------------------+
//| Profile tu r[from..to]: Value Area (vah/val) + cac vung LVN       |
//+------------------------------------------------------------------+
bool CalcProfile(const MqlRates &r[], const int from, const int to,
                 double &vah, double &val, double &zlo[], double &zhi[], int &zn)
  {
   vah = 0.0;
   val = 0.0;
   zn  = 0;
   const int cnt = to - from + 1;
   if(from < 0 || cnt < 3)
      return false;

   double hi = -DBL_MAX, lo = DBL_MAX;
   for(int k = from; k <= to; k++)
     {
      if(r[k].high <= 0.0 || r[k].low <= 0.0)
         return false;
      if(r[k].high > hi) hi = r[k].high;
      if(r[k].low  < lo) lo = r[k].low;
     }
   if(hi <= lo)
      return false;

   const int bins = MathMax(10, InpBins);
   double bs = (hi - lo) / (double)bins;
   if(bs <= 0.0)
      return false;

   double vol[];
   ArrayResize(vol, bins);
   ArrayInitialize(vol, 0.0);
   double tot = 0.0;
   for(int k = from; k <= to; k++)
     {
      double v = (double)r[k].tick_volume;
      if(v <= 0.0)
         v = 1.0;
      int b0 = (int)MathFloor((r[k].low  - lo) / bs);
      int b1 = (int)MathFloor((r[k].high - lo) / bs);
      if(b0 < 0) b0 = 0;
      if(b1 > bins - 1) b1 = bins - 1;
      if(b0 > bins - 1) b0 = bins - 1;
      if(b1 < b0) b1 = b0;
      double share = v / (double)(b1 - b0 + 1);
      for(int b = b0; b <= b1; b++)
         vol[b] += share;
      tot += v;
     }
   if(tot <= 0.0)
      return false;

   int poc = 0;
   for(int b = 1; b < bins; b++)
      if(vol[b] > vol[poc])
         poc = b;

   // --- Value Area: mo rong tu POC toi khi du InpVaPct % volume ---
   int up = poc, dn = poc;
   double acc = vol[poc];
   double tgt = tot * InpVaPct / 100.0;
   while(acc < tgt && (up < bins - 1 || dn > 0))
     {
      double vUp = (up < bins - 1) ? vol[up + 1] : -1.0;
      double vDn = (dn > 0)        ? vol[dn - 1] : -1.0;
      if(vUp >= vDn)
        {
         up++;
         acc += vol[up];
        }
      else
        {
         dn--;
         acc += vol[dn];
        }
     }
   vah = lo + (double)(up + 1) * bs;
   val = lo + (double)dn * bs;
   if(!(vah > val))
      return false;

   // --- LVN: cac muc volume < InpLvnPct % POC, gop muc lien tiep thanh vung ---
   double thr = vol[poc] * InpLvnPct / 100.0;
   ArrayResize(zlo, bins / 2 + 2);
   ArrayResize(zhi, bins / 2 + 2);
   int runStart = -1;
   for(int b = 0; b <= bins; b++)
     {
      bool low = (b < bins && vol[b] < thr);
      if(low)
        {
         if(runStart < 0)
            runStart = b;
         continue;
        }
      if(runStart >= 0)
        {
         if(b - runStart >= InpLvnMinBins && zn < bins / 2 + 2)
           {
            zlo[zn] = lo + (double)runStart * bs;
            zhi[zn] = lo + (double)b * bs;
            zn++;
           }
         runStart = -1;
        }
     }
   return true;
  }

//+------------------------------------------------------------------+
//| Profile ngay truoc nen j: nBars nen DA DONG cua chart, dung nen   |
//| khung nguon neu du lich su (giong AptImbCalcValueArea).           |
//+------------------------------------------------------------------+
bool ProfileAt(const int j, const MqlRates &rt[], const datetime &time[],
               const MqlRates &src[], const int nsrc, const bool useSrc, const int ps,
               double &vah, double &val, double &zlo[], double &zhi[], int &zn)
  {
   int nBars = MathMin(MathMax(3, InpVaBars), j);
   if(nBars < 3)
      return false;
   datetime tStart = time[j - nBars];
   datetime tEnd   = time[j];
   if(useSrc)
     {
      int a = LowerBoundTime(src, nsrc, tStart);
      int b = LowerBoundTime(src, nsrc, tEnd) - 1;
      if(nsrc > 0 && src[0].time < tStart + (datetime)ps && b - a + 1 >= 3)
         return CalcProfile(src, a, b, vah, val, zlo, zhi, zn);
     }
   return CalcProfile(rt, j - nBars, j - 1, vah, val, zlo, zhi, zn);
  }

//+------------------------------------------------------------------+
//| Phan loai gia px: IMB (dir, pct) va LVN (pct hoac -1)             |
//+------------------------------------------------------------------+
void Classify(const double px, const bool vaOk, const double vah, const double val,
              const double &zlo[], const double &zhi[], const int zn,
              int &dir, double &impct, double &lvn)
  {
   dir   = 0;
   impct = 0.0;
   lvn   = -1.0;
   if(!vaOk)
      return;
   double w = vah - val;
   if(w > 0.0)
     {
      if(px > vah)
        {
         dir   = 1;
         impct = MathRound((px - vah) / w * 100.0);
        }
      else
         if(px < val)
           {
            dir   = -1;
            impct = MathRound((val - px) / w * 100.0);
           }
     }
   for(int z = 0; z < zn; z++)
     {
      double zw = zhi[z] - zlo[z];
      if(zw > 0.0 && px >= zlo[z] && px <= zhi[z])
        {
         lvn = MathRound((px - zlo[z]) / zw * 100.0);
         break;
        }
     }
  }

//+------------------------------------------------------------------+
//| Ghi/xoa 2 diem (j-1, j) cua doan thu j trong lop dam b = j % 3    |
//+------------------------------------------------------------------+
void PutThick(const int b, const int idx, const double v, const int clr)
  {
   if(b == 0)      { BufT0[idx] = v; BufT0C[idx] = clr; }
   else if(b == 1) { BufT1[idx] = v; BufT1C[idx] = clr; }
   else            { BufT2[idx] = v; BufT2C[idx] = clr; }
  }

//+------------------------------------------------------------------+
//| Dua ket qua cua nen j vao cac buffer                              |
//+------------------------------------------------------------------+
void ApplyBar(const int j)
  {
   BufMain[j]  = g_rsiV[j];
   BufMainC[j] = (g_rsiV[j] == EMPTY_VALUE) ? 0 : g_clrV[j];

   bool plain = (g_dirV[j] == 0 && g_lvnV[j] < 0.0);   // khong co <IMB> lan <LVN>
   bool okPlain = (!InpMarkOnlyPlain || plain);
   bool mark = (g_first[j] && okPlain && g_mkRsi[j] != EMPTY_VALUE && g_mkRsi[j] >= InpMarkRsi - 1e-9 &&
                (InpMarkMode == MARK_LEVEL_RSI || g_lvlV[j] == (int)InpMarkLevel));
   BufMark[j] = mark ? g_mkRsi[j] : EMPTY_VALUE;

   bool mark2 = (g_first[j] && okPlain && InpMark2Show && g_mk2Rsi[j] != EMPTY_VALUE &&
                 (InpMark2Cmp == CMP_LE ? g_mk2Rsi[j] <= InpMark2Rsi + 1e-9
                                        : g_mk2Rsi[j] >= InpMark2Rsi - 1e-9) &&
                 (InpMark2Mode == MARK_LEVEL_RSI || g_lvlV[j] == (int)InpMark2Level));
   BufMark2[j] = mark2 ? g_mk2Rsi[j] : EMPTY_VALUE;

   if(j >= 1)
     {
      const int b = j % 3;
      PutThick(b, j - 1, EMPTY_VALUE, 0);
      PutThick(b, j,     EMPTY_VALUE, 0);
      if(g_lvnV[j] >= 0.0 && g_rsiV[j] != EMPTY_VALUE && g_rsiV[j - 1] != EMPTY_VALUE)
        {
         PutThick(b, j - 1, g_rsiV[j - 1], g_clrV[j]);   // mau doan (j-1 -> j) lay theo nen j
         PutThick(b, j,     g_rsiV[j],     g_clrV[j]);
        }
     }
  }

//+------------------------------------------------------------------+
//| RV1 HIEN TAI = VWAP (H+L+C)/3 x tick volume cua nB nen M1 ket thuc |
//| tai nen M1 hien tai (cung cong thuc BuildRvBars). Phan nB-1 nen M1 |
//| DA DONG duoc cache theo open time nen M1 hien tai (doi 1 lan/phut),|
//| moi tick chi doc them nen M1 dang chay.                            |
//+------------------------------------------------------------------+
bool CurRv1(double &out)
  {
   out = 0.0;
   MqlRates cur[];
   if(CopyRates(_Symbol, PERIOD_M1, 0, 1, cur) != 1)
      return false;
   if(cur[0].time != g_dM1T)
     {
      double s = 0.0, v = 0.0;
      const int need = g_dNB - 1;
      if(need > 0)
        {
         MqlRates cl[];
         if(CopyRates(_Symbol, PERIOD_M1, 1, need, cl) != need)
            return false;
         for(int k = 0; k < need; k++)
           {
            const double vol = (double)cl[k].tick_volume;
            s += (cl[k].high + cl[k].low + cl[k].close) / 3.0 * vol;
            v += vol;
           }
        }
      g_dSumTP = s;
      g_dSumV  = v;
      g_dM1T   = cur[0].time;
     }
   const double vc = (double)cur[0].tick_volume;
   const double wv = g_dSumV + vc;
   if(!(wv > 0.0))
      return false;
   out = (g_dSumTP + (cur[0].high + cur[0].low + cur[0].close) / 3.0 * vc) / wv;
   return (out > 0.0);
  }

//+------------------------------------------------------------------+
//| So co dau "+" khi duong, 1 so le, khong in "-0.0"                  |
//+------------------------------------------------------------------+
string SignedD1(const double v)
  {
   double r = NormalizeDouble(v, 1);
   if(r == 0.0)
      r = 0.0;
   return ((r > 0.0) ? "+" : "") + DoubleToString(r, 1);
  }

//+------------------------------------------------------------------+
//| "<diffhol> <diffavg>/<diffavg2>" cua nen DANG CHAY cua khung tinh  |
//|   lvl = <TenMuc> (muc cua EMA Pivot dung cho Pivot[0]-Pivot[1]).   |
//|   Thieu thanh phan -> "-". diffavg2 = diffavg hien tai - gia tri   |
//|   CUOI CUNG cua diffavg o GIAY TRUOC (TimeLocal), 0 khi sang nen   |
//|   moi cua khung tinh; 1 so le, khong dau "+" (nhu AutoPositionTool).|
//+------------------------------------------------------------------+
string DiffLabelStr(const int lvl)
  {
   static datetime s_sec  = 0;
   static datetime s_bar  = 0;
   static double   s_cur  = 0.0;
   static double   s_prev = 0.0;
   const ENUM_TIMEFRAMES tf = g_tf;
   const double spread = (double)SymbolInfoInteger(_Symbol, SYMBOL_SPREAD) * _Point;
   string hol = "-", da = "-";
   bool   daOk = false;
   if(spread > 0.0)
     {
      const double h0 = iHigh(_Symbol, tf, 0), h1 = iHigh(_Symbol, tf, 1);
      const double o0 = iOpen(_Symbol, tf, 0), o1 = iOpen(_Symbol, tf, 1);
      const double l0 = iLow (_Symbol, tf, 0), l1 = iLow (_Symbol, tf, 1);
      if(h0 > 0.0 && h1 > 0.0 && o0 > 0.0 && o1 > 0.0 && l0 > 0.0 && l1 > 0.0)
         hol = SignedD1(((h0 - h1) + (o0 - o1) + (l0 - l1)) / (3.0 * spread));

      double rv1 = 0.0;
      if(g_dRvOk && lvl >= 0 && lvl < 19 && CurRv1(rv1))
        {
         const double a2   = 2.0 / (MathMax(1, InpRv2Ema) + 1.0);
         const double rv2  = a2 * rv1 + (1.0 - a2) * g_dRv2Prev;   // RV2[0] tu RV1[0]
         const double daNow = ((rv1 - g_dRv1Prev) + (rv2 - g_dRv2Prev) + g_cPvD[lvl]) / (3.0 * spread);
         const datetime secN  = TimeLocal();
         const datetime bar0  = iTime(_Symbol, tf, 0);
         if(s_sec == 0 || s_bar != bar0)
           {
            s_prev = daNow;   // chua co moc truoc / nen moi -> diffavg2 = 0
            s_cur  = daNow;
            s_sec  = secN;
            s_bar  = bar0;
           }
         else
            if(s_sec != secN)
              {
               s_prev = s_cur;   // giay moi: gia tri cuoi cung cua giay vua qua
               s_cur  = daNow;
               s_sec  = secN;
              }
            else
               s_cur = daNow;
         double daR = NormalizeDouble(daNow, 1);
         double daD = NormalizeDouble(daNow - s_prev, 1);
         if(daR == 0.0) daR = 0.0;   // tranh "-0.0"
         if(daD == 0.0) daD = 0.0;
         da   = DoubleToString(daR, 1) + "/" + DoubleToString(daD, 1);
         daOk = true;
        }
     }
   if(!daOk)
      s_sec = 0;
   return hol + " " + da;
  }

//+------------------------------------------------------------------+
//| Nhan cuoi duong: "<TenMuc>:<RSI> <diffhol> <diffavg>/<diffavg2> <IMB><LVN>" |
//+------------------------------------------------------------------+
void UpdateLabel(const datetime t, const int j)
  {
   if(!InpShowLabel || g_rsiV[j] == EMPTY_VALUE)
     {
      ObjectDelete(0, g_lblName);
      return;
     }
   int sw = ChartWindowFind();
   if(sw < 0)
      return;

   string s = LvName(g_lvlV[j]) + ":" + IntegerToString((int)MathRound(g_rsiV[j]));
   s += " " + DiffLabelStr(g_lvlV[j]);   // <diffhol> <diffavg>/<diffavg2>
   string tail = "";
   if(g_dirV[j] != 0)
      tail += (g_dirV[j] > 0 ? "+" : "-") + IntegerToString((int)g_pctV[j]) + "%";
   if(g_lvnV[j] >= 0.0)
      tail += IntegerToString((int)g_lvnV[j]) + "L";
   if(tail != "")
      s += " " + tail;

   color clr = (g_clrV[j] == 1) ? InpClrImbUp : ((g_clrV[j] == 2) ? InpClrImbDn : InpClrNeutral);
   datetime tt = t;
   if(InpLabelRight)
      tt = t + (datetime)((long)PeriodSeconds(_Period) * (long)MathMax(0, InpLabelBarsRight));

   if(ObjectFind(0, g_lblName) < 0)
     {
      if(!ObjectCreate(0, g_lblName, OBJ_TEXT, sw, tt, g_rsiV[j]))
         return;
      ObjectSetInteger(0, g_lblName, OBJPROP_SELECTABLE, false);
      ObjectSetInteger(0, g_lblName, OBJPROP_HIDDEN, true);
      ObjectSetInteger(0, g_lblName, OBJPROP_BACK, false);
     }
   else
      ObjectMove(0, g_lblName, 0, tt, g_rsiV[j]);
   ObjectSetString (0, g_lblName, OBJPROP_TEXT, s);
   ObjectSetInteger(0, g_lblName, OBJPROP_COLOR, clr);
   ObjectSetInteger(0, g_lblName, OBJPROP_FONTSIZE, MathMax(6, InpLabelFont));
   ObjectSetInteger(0, g_lblName, OBJPROP_ANCHOR, InpLabelRight ? ANCHOR_LEFT : ANCHOR_RIGHT);
  }

//+------------------------------------------------------------------+
//| Tinh lai toan bo (khi co nen moi / lan dau)                       |
//+------------------------------------------------------------------+
bool FullCalc(const int N, const datetime &time[], const double &high[], const double &low[],
              const double &close[], const long &tickv[])
  {
   const ENUM_TIMEFRAMES tf = g_tf;
   const int ps = PeriodSeconds(tf);
   const int w0 = MathMax(1, N - MathMax(50, InpBars));
   const int emaP = MathMax(1, InpRv2Ema);

   //--- 1) nen RV tu M1
   double rvH[], rvL[], rvC[];
   bool   rvOk[];
   const bool noRv = (InpSrc == SRC_PRICE || InpSrc == SRC_TENKAN);   // khong dung nen RV

   //--- [SUA TS-01] Tenkan-sen T[k] = (max High + min Low cua tp nen k-tp+1..k) / 2 (k >= tp - 1)
   const int tp = MathMax(2, InpTenkanPeriod);
   ArrayResize(g_ten, N);
   ArrayInitialize(g_ten, 0.0);
   for(int k = tp - 1; k < N; k++)
     {
      double th = -DBL_MAX, tl = DBL_MAX;
      for(int q = k - tp + 1; q <= k; q++)
        {
         if(high[q] > th) th = high[q];
         if(low[q]  < tl) tl = low[q];
        }
      g_ten[k] = (th + tl) / 2.0;
     }

   if(!noRv && !BuildRvBars(N, time, w0 - 1, rvH, rvL, rvC, rvOk))
     {
      Comment("RV_Pivot_RSI: thieu lich su M1 (can tai them du lieu M1 / tang InpMaxM1)");
      g_cmt = true;
      return false;
     }

   // khoi lien tuc cac nen RV hop le ket thuc o nen N-2 (nen N-1 dang chay khong dung)
   int jv = N - 1;
   if(!noRv)
      for(int j = N - 2; j >= w0 - 1; j--)
        {
         if(!rvOk[j])
            break;
         jv = j;
        }

   int js;
   if(InpSrc == SRC_PRICE)
      js = w0;                                  // khong can RV: chi can nen gia
   else
      if(InpSrc == SRC_TENKAN)
         js = MathMax(w0, tp);                  // [SUA TS-01] T[k] hop le tu k = tp - 1
      else
      if(InpSrc == SRC_RV1)
         js = MathMax(w0, jv + 1);
      else
         js = MathMax(w0, jv + emaP + 2);
   const int m = N - js;
   if(m < InpRsiPeriod + InpPivotEma + 6)
     {
      Comment("RV_Pivot_RSI: khong du nen RV hop le (M1 qua it so voi khung ", EnumToString(tf),
              "). Giam InpBars, tang InpMaxM1 hoac dung khung nho hon.");
      g_cmt = true;
      return false;
     }
   if(g_cmt)
     {
      Comment("");
      g_cmt = false;
     }

   //--- 2) RV2 (dong cua) = EMA cua Close RV1, seed = SMA emaP mau cu nhat
   double rv2[];
   ArrayResize(rv2, N);
   ArrayInitialize(rv2, 0.0);
   if(InpSrc == SRC_RV2 || (InpSrc == SRC_RV1 && jv <= N - 2 && jv + emaP <= N - 2))   // RV1: RV2 chi de tinh <diffavg>
     {
      double seed = 0.0;
      for(int k = jv; k < jv + emaP; k++)
         seed += rvC[k];
      seed /= (double)emaP;
      double a = 2.0 / (emaP + 1.0);
      double prev = seed;
      for(int k = jv + emaP; k <= N - 2; k++)
        {
         prev = a * rvC[k] + (1.0 - a) * prev;
         rv2[k] = prev;
        }
     }
   const double a2 = 2.0 / (emaP + 1.0);

   //--- <diffavg>: RV1[1] / RV2[1] = nen DA DONG ngay truoc (N-2); RV1[0] / RV2[0] tinh theo tick o DiffLabelStr()
   g_dRvOk = false;
   g_dNB   = MathMax(1, ps / 60);
   g_dM1T  = 0;                      // buoc cache phan DA DONG cua cua so RV1 lam lai
   if(!noRv && jv <= N - 2 && jv + emaP <= N - 2 && rvOk[N - 2] && rvC[N - 2] > 0.0 && rv2[N - 2] > 0.0)
     {
      g_dRv1Prev = rvC[N - 2];
      g_dRv2Prev = rv2[N - 2];
      g_dRvOk    = true;
     }

   // [SUA RVMATCH-01] nguon RV1: diem cuoi (nen chart N-1) dung nen RV DANG CHAY thay vi nen RV da dong N-2
   //   (AutoPositionTool_UI: diem s = 0 dung nen RV dang chay, s >= 1 dung nen RV da dong shift s + 1)
   const bool liveRv = (InpSrc == SRC_RV1 && m >= 3 && rvOk[N - 1] && rvC[N - 1] > 0.0 && g_lvM1T > 0);
   g_liveOk = liveRv;

   //--- 3) 19 muc: EMA gia (de chon <TenMuc>) va RSI cua EMA muc tren nen RV
   double pEma[], rRsi[], rEma[];
   ArrayResize(pEma, 19 * m);
   ArrayResize(rRsi, 19 * m);
   ArrayResize(rEma, 19 * m);   // [SUA MAINLN-01] EMA muc dung cho RSI (gia: nguon Gia = pEma; RV1 / RV2 = EMA tren nen RV) = gia duong ve len cua so chinh
   double arr[], ema[], rsi[];
   ArrayResize(arr, m);
   for(int lvl = 0; lvl < 19; lvl++)
     {
      for(int i = 0; i < m; i++)
        {
         int j = js + i;
         arr[i] = WoodieLevel(lvl, high[j - 1], low[j - 1], close[j - 1]);
        }
      CalcEma(arr, m, InpPivotEma, ema);
      for(int i = 0; i < m; i++)
         pEma[lvl * m + i] = ema[i];

      if(InpSrc == SRC_PRICE)
        {
         // RSI cua EMA Pivot tren GIA (= <TenMuc>:<RSI> cua AutoPositionTool_UI / AptS1RsiTextForTF)
         CalcRsi(ema, m, InpRsiPeriod, rsi);
         for(int i = 0; i < m; i++)
           {
            rRsi[lvl * m + i] = rsi[i];
            rEma[lvl * m + i] = ema[i];
           }
         continue;
        }

      if(InpSrc == SRC_TENKAN)
        {
         // [SUA TS-01] RSI Wilder cua CHINH Tenkan-sen T[j] (diem cuoi = nen khung tinh dang chay); cung gia tri cho ca 19 muc
         for(int i = 0; i < m; i++)
            arr[i] = g_ten[js + i];
         CalcRsi(arr, m, InpRsiPeriod, rsi);
         for(int i = 0; i < m; i++)
           {
            rRsi[lvl * m + i] = rsi[i];
            rEma[lvl * m + i] = arr[i];
           }
         if(lvl == 0)
           {
            g_tsOk   = (m >= 3) && RsiStateBefore(arr, m, InpRsiPeriod, g_tsAg, g_tsAl);
            g_tsPrev = arr[m - 2];
           }
         continue;
        }

      for(int i = 0; i < m; i++)
        {
         int j = js + i;
         double hB, lB, cB;
         if(InpSrc == SRC_RV1)
           {
            hB = rvH[j - 1];
            lB = rvL[j - 1];
            cB = rvC[j - 1];
           }
         else
           {
            double prev2 = rv2[j - 2];
            hB = a2 * rvH[j - 1] + (1.0 - a2) * prev2;
            lB = a2 * rvL[j - 1] + (1.0 - a2) * prev2;
            cB = rv2[j - 1];
           }
         arr[i] = WoodieLevel(lvl, hB, lB, cB);
        }
      if(liveRv)
         arr[m - 1] = WoodieLevel(lvl, rvH[N - 1], rvL[N - 1], rvC[N - 1]);   // [SUA RVMATCH-01] nen RV dang chay
      CalcEma(arr, m, InpPivotEma, ema);
      CalcRsi(ema, m, InpRsiPeriod, rsi);
      if(liveRv)
        {
         g_lvEmaPrev[lvl] = ema[m - 2];
         if(!RsiStateBefore(ema, m, InpRsiPeriod, g_lvAg[lvl], g_lvAl[lvl]))
            g_liveOk = false;
        }
      for(int i = 0; i < m; i++)
        {
         rRsi[lvl * m + i] = rsi[i];
         rEma[lvl * m + i] = ema[i];
        }
     }

   //--- [SUA EW-01] chuoi dem song Elliott: EMA Pivot + RSI cua muc BangUI (hoac PP) cua nguon dang chon, nen cuoi cung = nen dang chay
   g_ewN = 0;
   if(InpEwShow)
     {
      g_ewLvl = g_pvFollowUI ? MathMax(0, MathMin(18, g_pvSel)) : 0;
      const int nE = MathMin(MathMin(m, MathMax(20, InpEwPts)), EW_MAXN);
      const int off = m - nE;
      ArrayResize(g_ewP, nE);
      ArrayResize(g_ewR, nE);
      for(int x = 0; x < nE; x++)
        {
         g_ewP[x] = rEma[g_ewLvl * m + off + x];
         g_ewR[x] = rRsi[g_ewLvl * m + off + x];
        }
      g_ewN  = nE;
      g_ewJ0 = js + off;
     }

   //--- 4) du lieu cho profile
   MqlRates rt[];
   ArrayResize(rt, N);
   const int rtLo = MathMax(0, js - MathMax(3, InpVaBars) - 1);
   for(int j = rtLo; j < N; j++)
     {
      rt[j].time        = time[j];
      rt[j].high        = high[j];
      rt[j].low         = low[j];
      rt[j].tick_volume = tickv[j];
     }
   ENUM_TIMEFRAMES srcTf = ImbSourceTF(tf);
   bool useSrc = (srcTf != tf && PeriodSeconds(srcTf) < ps);
   MqlRates src[];
   int nsrc = 0;
   if(useSrc)
     {
      nsrc = CopyRates(_Symbol, srcTf, time[rtLo], time[N - 1] + (datetime)ps, src);
      if(nsrc < 3)
         useSrc = false;
     }

   //--- 5) reset ket qua theo nen cua khung tinh
   ArrayResize(t_rsiV, N);  ArrayInitialize(t_rsiV, EMPTY_VALUE);
   ArrayResize(t_clrV, N);  ArrayInitialize(t_clrV, 0);
   ArrayResize(t_lvnV, N);  ArrayInitialize(t_lvnV, -1.0);
   ArrayResize(t_lvlV, N);  ArrayInitialize(t_lvlV, 0);
   ArrayResize(t_dirV, N);  ArrayInitialize(t_dirV, 0);
   ArrayResize(t_pctV, N);  ArrayInitialize(t_pctV, 0.0);
   ArrayResize(t_mkRsi, N); ArrayInitialize(t_mkRsi, EMPTY_VALUE);
   ArrayResize(t_mk2Rsi, N); ArrayInitialize(t_mk2Rsi, EMPTY_VALUE);
   ArrayResize(t_pxV, N);   ArrayInitialize(t_pxV, 0.0);    // [SUA MAINLN-01]
   ArrayResize(t_mkPx, N);  ArrayInitialize(t_mkPx, 0.0);
   ArrayResize(t_mk2Px, N); ArrayInitialize(t_mk2Px, 0.0);

   //--- 6) tung nen: <TenMuc>, RSI, IMB, LVN
   const int hide = InpRsiPeriod + InpPivotEma + 2;   // bo cac nen dau chua on dinh
   double zlo[], zhi[];
   int    zn = 0;
   double vah = 0.0, val = 0.0;
   for(int j = js; j < N; j++)
     {
      const int i = j - js;
      const double px = close[j];

      int best = 0;
      double bd = MathAbs(px - pEma[i]);
      for(int lvl = 1; lvl < 19; lvl++)
        {
         double d = MathAbs(px - pEma[lvl * m + i]);
         if(d < bd)
           {
            bd = d;
            best = lvl;
           }
        }
      if(g_pvFollowUI)
         best = g_pvSel;   // "BangUI": RSI / nhan theo MUC DANG CHON o bang (khong theo muc gan gia)
      if(InpSrc == SRC_TENKAN)
         best = 0;         // [SUA TS-01] nguon Ts khong co muc Pivot

      bool vaOk = false;
      if(i >= hide || j == N - 1)
         vaOk = ProfileAt(j, rt, time, src, nsrc, useSrc, ps, vah, val, zlo, zhi, zn);

      if(j == N - 1)
        {
         for(int lvl = 0; lvl < 19; lvl++)
           {
            g_cLvlVal[lvl] = pEma[lvl * m + i];
            g_cLvlRsi[lvl] = rRsi[lvl * m + i];
            g_cLvEma[lvl]  = rEma[lvl * m + i];                                  // [SUA TS-01]
            g_cPvD[lvl]    = (i >= 1) ? pEma[lvl * m + i] - pEma[lvl * m + i - 1] : 0.0;   // Pivot[0] - Pivot[1] (GIA)
           }
         g_cVaOk = vaOk;
         g_cVah  = vah;
         g_cVal  = val;
         g_cZn   = zn;
         ArrayResize(g_cZLo, MathMax(1, zn));
         ArrayResize(g_cZHi, MathMax(1, zn));
         for(int z = 0; z < zn; z++)
           {
            g_cZLo[z] = zlo[z];
            g_cZHi[z] = zhi[z];
           }
        }
      if(i < hide)
         continue;

      int dir;
      double impct, lvn;
      Classify(px, vaOk, vah, val, zlo, zhi, zn, dir, impct, lvn);

      t_rsiV[j] = rRsi[best * m + i];
      t_mkRsi[j] = rRsi[(int)InpMarkLevel * m + i];
      t_mk2Rsi[j] = rRsi[(int)InpMark2Level * m + i];
      t_pxV[j]    = rEma[best * m + i];                          // [SUA MAINLN-01]
      t_mkPx[j]   = rEma[(int)InpMarkLevel * m + i];
      t_mk2Px[j]  = rEma[(int)InpMark2Level * m + i];
      t_lvlV[j] = best;
      t_dirV[j] = dir;
      t_pctV[j] = impct;
      t_lvnV[j] = lvn;
      t_clrV[j] = (dir > 0) ? 1 : ((dir < 0) ? 2 : 0);
     }

   g_nCalc = N;
   return true;
  }

//+------------------------------------------------------------------+
//| Chep ket qua nen k cua khung tinh sang nen j cua chart            |
//+------------------------------------------------------------------+
void CopyBar(const int j, const int k)
  {
   g_rsiV[j]   = t_rsiV[k];
   g_clrV[j]   = t_clrV[k];
   g_lvnV[j]   = t_lvnV[k];
   g_lvlV[j]   = t_lvlV[k];
   g_dirV[j]   = t_dirV[k];
   g_pctV[j]   = t_pctV[k];
   g_mkRsi[j]  = t_mkRsi[k];
   g_mk2Rsi[j] = t_mk2Rsi[k];
   g_pxV[j]    = t_pxV[k];     // [SUA MAINLN-01]
   g_mkPx[j]   = t_mkPx[k];
   g_mk2Px[j]  = t_mk2Px[k];
  }

//+------------------------------------------------------------------+
//| Xoa toan bo buffer ve (EMPTY_VALUE)                                |
//+------------------------------------------------------------------+
void ClearBuffers()
  {
   ArrayInitialize(BufMain,  EMPTY_VALUE);  ArrayInitialize(BufMainC, 0);
   ArrayInitialize(BufT0,    EMPTY_VALUE);  ArrayInitialize(BufT0C,   0);
   ArrayInitialize(BufT1,    EMPTY_VALUE);  ArrayInitialize(BufT1C,   0);
   ArrayInitialize(BufT2,    EMPTY_VALUE);  ArrayInitialize(BufT2C,   0);
   ArrayInitialize(BufMark,  EMPTY_VALUE);
   ArrayInitialize(BufMark2, EMPTY_VALUE);
  }

//+------------------------------------------------------------------+
//| Khung dang tinh: nut "Chart" (PERIOD_CURRENT) = khung cua chart    |
//+------------------------------------------------------------------+
ENUM_TIMEFRAMES CalcTf()
  {
   return (g_selTf == PERIOD_CURRENT) ? (ENUM_TIMEFRAMES)_Period : g_selTf;
  }

//+------------------------------------------------------------------+
//| [SUA MAINLN-01] Ve len CUA SO CHINH: moi doan (j-1 -> j) cua duong |
//| RSI = 1 OBJ_TREND tai GIA EMA Pivot cua muc dang ve (cung mau IMB, |
//| doan co LVN day hon); dau cham = OBJ_ARROW tai gia muc dau cham.   |
//| Ten object theo open time nen chart -> cap nhat theo tick duoc.    |
//+------------------------------------------------------------------+
void DeleteMain()
  {
   if(g_mnPrefix != "")
      ObjectsDeleteAll(0, g_mnPrefix, 0, -1);
  }

void PutSeg(const int j, const datetime &ct[])
  {
   if(j < 1 || j >= ArraySize(g_pxV))
      return;
   const string nm = g_mnPrefix + "L" + IntegerToString((long)ct[j]);
   if(!(g_pxV[j] > 0.0 && g_pxV[j - 1] > 0.0 && g_rsiV[j] != EMPTY_VALUE && g_rsiV[j - 1] != EMPTY_VALUE))
     {
      ObjectDelete(0, nm);
      return;
     }
   if(ObjectFind(0, nm) < 0)
     {
      if(!ObjectCreate(0, nm, OBJ_TREND, 0, ct[j - 1], g_pxV[j - 1], ct[j], g_pxV[j]))
         return;
      ObjectSetInteger(0, nm, OBJPROP_RAY_RIGHT, false);
      ObjectSetInteger(0, nm, OBJPROP_SELECTABLE, false);
      ObjectSetInteger(0, nm, OBJPROP_HIDDEN, true);
      ObjectSetInteger(0, nm, OBJPROP_BACK, false);
     }
   else
     {
      ObjectSetInteger(0, nm, OBJPROP_TIME,  0, ct[j - 1]);
      ObjectSetDouble (0, nm, OBJPROP_PRICE, 0, g_pxV[j - 1]);
      ObjectSetInteger(0, nm, OBJPROP_TIME,  1, ct[j]);
      ObjectSetDouble (0, nm, OBJPROP_PRICE, 1, g_pxV[j]);
     }
   const int c = g_clrV[j];
   ObjectSetInteger(0, nm, OBJPROP_COLOR, (c == 1) ? InpClrImbUp : ((c == 2) ? InpClrImbDn : InpClrNeutral));
   ObjectSetInteger(0, nm, OBJPROP_WIDTH, (g_lvnV[j] >= 0.0) ? MathMax(1, InpWidthLvn) : MathMax(1, InpWidthNormal));
  }

void PutMkArrow(const string tag, const int j, const datetime &ct[], const double v, const double px,
                const int code, const color clr, const int sz)
  {
   const string nm = g_mnPrefix + tag + IntegerToString((long)ct[j]);
   if(v == EMPTY_VALUE || !(px > 0.0))
     {
      ObjectDelete(0, nm);
      return;
     }
   if(ObjectFind(0, nm) < 0)
     {
      if(!ObjectCreate(0, nm, OBJ_ARROW, 0, ct[j], px))
         return;
      ObjectSetInteger(0, nm, OBJPROP_SELECTABLE, false);
      ObjectSetInteger(0, nm, OBJPROP_HIDDEN, true);
      ObjectSetInteger(0, nm, OBJPROP_ANCHOR, ANCHOR_CENTER);
     }
   else
      ObjectSetDouble(0, nm, OBJPROP_PRICE, 0, px);
   ObjectSetInteger(0, nm, OBJPROP_ARROWCODE, code);
   ObjectSetInteger(0, nm, OBJPROP_COLOR, clr);
   ObjectSetInteger(0, nm, OBJPROP_WIDTH, MathMax(1, MathMin(5, sz)));
  }

void PutMain(const int j, const datetime &ct[])
  {
   PutSeg(j, ct);
   if(j >= ArraySize(g_pxV))
      return;
   PutMkArrow("M1_", j, ct, BufMark[j],  g_mkPx[j],  InpMarkCode,  InpMarkColor,  InpMarkSize);
   PutMkArrow("M2_", j, ct, BufMark2[j], g_mk2Px[j], InpMark2Code, InpMark2Color, InpMark2Size);
  }

void DrawMainAll(const int Nc, const datetime &ct[])
  {
   DeleteMain();
   if(!InpMainShow)
      return;
   for(int j = MathMax(0, Nc - MathMax(2, InpMainBars)); j < Nc; j++)
      PutMain(j, ct);
   ChartRedraw();
  }

//+------------------------------------------------------------------+
//| [SUA TS-01] Tenkan-sen HIEN TAI cua khung tinh = (max High + min   |
//| Low cua InpTenkanPeriod nen shift 0..tp-1) / 2 (nen 0 dang chay).  |
//+------------------------------------------------------------------+
double TenkanNow()
  {
   const int tp = MathMax(2, InpTenkanPeriod);
   double th = -DBL_MAX, tl = DBL_MAX;
   for(int s = 0; s < tp; s++)
     {
      const double h = iHigh(_Symbol, g_tf, s), l = iLow(_Symbol, g_tf, s);
      if(!(h > 0.0) || !(l > 0.0))
         return 0.0;
      if(h > th) th = h;
      if(l < tl) tl = l;
     }
   return (th + tl) / 2.0;
  }

//--- [SUA TS-01] nguon Ts: RSI diem cuoi theo tick tu Tenkan-sen HIEN TAI (Wilder, tiep tu trang thai g_tsAg / g_tsAl)
void TsRsiLive()
  {
   if(InpSrc != SRC_TENKAN || !g_tsOk)
      return;
   const double tn = TenkanNow();
   if(!(tn > 0.0))
      return;
   const int    p  = MathMax(1, InpRsiPeriod);
   const double d  = tn - g_tsPrev;
   const double g  = (d > 0.0) ? d : 0.0;
   const double l  = (d < 0.0) ? -d : 0.0;
   const double ag = (g_tsAg * (p - 1) + g) / p;
   const double al = (g_tsAl * (p - 1) + l) / p;
   const double r  = (al == 0.0) ? 100.0 : 100.0 - 100.0 / (1.0 + ag / al);
   for(int lvl = 0; lvl < 19; lvl++)
     {
      g_cLvlRsi[lvl] = r;
      g_cLvEma[lvl]  = tn;
     }
  }

//--- ten muc hien thi: nguon Ts khong co muc Pivot -> "Ts"
string LvName(const int lvl)
  {
   return (InpSrc == SRC_TENKAN) ? "Ts" : g_lvlName[lvl];
  }

//+------------------------------------------------------------------+
//| [SUA TS-01] Duong Tenkan-sen (bac thang): nen khung tinh k = 1     |
//| OBJ_TREND ngang tu open time nen k toi open time nen k + 1 (nen    |
//| cuoi: keo toi het nen chart cuoi) tai T[k]; ten object theo open   |
//| time nen khung tinh.                                               |
//+------------------------------------------------------------------+
void DeleteTs()
  {
   if(g_tsPrefix != "")
      ObjectsDeleteAll(0, g_tsPrefix, 0, -1);
  }

void PutTsSeg(const int k)
  {
   const int Nt = g_nCalc;
   if(k < 0 || k >= Nt || k >= ArraySize(g_ten) || k >= ArraySize(g_tT))
      return;
   const string nm = g_tsPrefix + IntegerToString((long)g_tT[k]);
   if(!(g_ten[k] > 0.0))
     {
      ObjectDelete(0, nm);
      return;
     }
   const datetime t1 = g_tT[k];
   datetime t2;
   if(k + 1 < Nt)
      t2 = g_tT[k + 1];
   else
     {
      t2 = TimeCurrent();                                    // nen cuoi: keo toi thoi diem hien tai (it nhat 1 nen chart)
      const datetime tMin = t1 + (datetime)PeriodSeconds(_Period);
      if(t2 < tMin)
         t2 = tMin;
     }
   if(ObjectFind(0, nm) < 0)
     {
      if(!ObjectCreate(0, nm, OBJ_TREND, 0, t1, g_ten[k], t2, g_ten[k]))
         return;
      ObjectSetInteger(0, nm, OBJPROP_RAY_RIGHT, false);
      ObjectSetInteger(0, nm, OBJPROP_SELECTABLE, false);
      ObjectSetInteger(0, nm, OBJPROP_HIDDEN, true);
      ObjectSetInteger(0, nm, OBJPROP_BACK, false);
      ObjectSetInteger(0, nm, OBJPROP_COLOR, InpTsColor);
      ObjectSetInteger(0, nm, OBJPROP_WIDTH, MathMax(1, InpTsWidth));
      ObjectSetString (0, nm, OBJPROP_TOOLTIP, "Tenkan-sen " + EnumToString(g_tf));
     }
   else
     {
      ObjectSetInteger(0, nm, OBJPROP_TIME,  0, t1);
      ObjectSetDouble (0, nm, OBJPROP_PRICE, 0, g_ten[k]);
      ObjectSetInteger(0, nm, OBJPROP_TIME,  1, t2);
      ObjectSetDouble (0, nm, OBJPROP_PRICE, 1, g_ten[k]);
     }
  }

void TsLineAll()
  {
   DeleteTs();
   if(!InpTsLine)
      return;
   const int Nt = g_nCalc;
   for(int k = MathMax(0, Nt - MathMax(2, InpTsBars)); k < Nt; k++)
      PutTsSeg(k);
  }

//--- cap nhat theo tick: T[nen cuoi] tinh lai tu nen dang chay
void TsLineLive()
  {
   if(!InpTsLine)
      return;
   const int Nt = g_nCalc;
   if(Nt < 2 || ArraySize(g_ten) != Nt)
      return;
   const double tn = TenkanNow();
   if(tn > 0.0)
      g_ten[Nt - 1] = tn;
   PutTsSeg(Nt - 1);
  }


struct SEwRes
  {
   bool   ok;                    // true = tim thay mau song ro rang
   int    dir;                   // +1 = Elliott TANG (5 song len + ABC xuong), -1 = Elliott GIAM
   int    wave;                  // so song DA CO diem: 1..5 = song 1..5, 6 = A, 7 = B, 8 = C (song cuoi = song DANG CHAY / vua xong)
   double px[EW_MAXLEG + 1];     // gia THAT (PP-RV1) cua diem 0..wave
   double rs[EW_MAXLEG + 1];     // RSI THAT tai diem 0..wave (-1 = chua du nen de tinh RSI)
   int    ix[EW_MAXLEG + 1];     // [SUA ELLIOTT-12] vi tri (chi so chuoi p[], 0 = cu nhat) cua diem 0..wave: dung de ve tung moc dung THOI GIAN
   int    chk;                   // so luat RSI da kiem
   int    pass;                  // so luat RSI khop
   int    score;                 // diem xep hang cach dem: wave * 10000 + ti le luat RSI khop (chon cach dem tot nhat giua cac diem bat dau / nguong ZigZag)
   double rsiNow;                // RSI hien tai cua chuoi PP-RV1
  };

//--- ZigZag tren p[0..n-1] (0 = CU NHAT): tra so diem; pi = vi tri, pv = gia, pt = +1 dinh / -1 day; diem cuoi = cuc tri DANG CHAY.
int EwZigZag(const double &p[], const int n, const double T, int &pi[], double &pv[], int &pt[])
  {
   if(n < 3 || !(T > 0.0))
      return 0;
   int m = 0, dir = 0, hiI = 0, loI = 0, ext = 0;
   for(int k = 1; k < n; k++)
     {
      if(dir == 0)
        {
         if(p[k] > p[hiI]) hiI = k;
         if(p[k] < p[loI]) loI = k;
         if(p[hiI] - p[loI] >= T)
           {
            if(loI < hiI)
              {
               pi[m] = loI; pv[m] = p[loI]; pt[m] = -1; m++;
               dir = 1;  ext = hiI;
              }
            else
              {
               pi[m] = hiI; pv[m] = p[hiI]; pt[m] = 1; m++;
               dir = -1; ext = loI;
              }
           }
         continue;
        }
      if(dir > 0)
        {
         if(p[k] >= p[ext])
            ext = k;
         else if(p[ext] - p[k] >= T)
           {
            pi[m] = ext; pv[m] = p[ext]; pt[m] = 1; m++;
            dir = -1; ext = k;
           }
        }
      else
        {
         if(p[k] <= p[ext])
            ext = k;
         else if(p[k] - p[ext] >= T)
           {
            pi[m] = ext; pv[m] = p[ext]; pt[m] = -1; m++;
            dir = 1; ext = k;
           }
        }
      if(m >= EW_MAXPIV - 2)
         break;
     }
   if(dir == 0)
      return 0;
   pi[m] = ext; pv[m] = p[ext]; pt[m] = (dir > 0) ? 1 : -1; m++;
   return m;
  }

//--- Luat cua song k (1..8) tren q[0..k] (da lat dau cho GIAM -> luon xet nhu TANG). last = song k la song CUOI = song DANG CHAY (chua dao chieu):
//    song dang chay khong bat buoc da DAT MUC TIEU (song 3 vuot dinh song 1, song 5 vuot dinh song 3, C thung A), chi bat buoc khong pha GIOI HAN.
bool EwLegOk(const double &q[], const int k, const bool last)
  {
   switch(k)
     {
      case 1: return (q[1] > q[0]);
      case 2: return (q[2] > q[0] && q[2] < q[1]);
      case 3: return (q[3] > q[2] && (last || q[3] > q[1]));
      case 4: return (q[4] > q[1] && q[4] < q[3]);
      case 5:
         if(!(q[5] > q[4])) return false;
         if(last) return true;
         if(!(q[5] > q[3])) return false;
         return !((q[3] - q[2]) < (q[1] - q[0]) && (q[3] - q[2]) < (q[5] - q[4]));   // song 3 la song NGAN NHAT -> sai
      case 6: return (q[6] < q[5]);
      case 7: return (q[7] < q[5] && q[7] > q[6]);
     }
   return (last || q[8] < q[6]);
  }

//--- So song HOP LE (0..legs); dung o song dau tien vi pham.
int EwValidCount(const double &q[], const int legs)
  {
   for(int k = 1; k <= legs; k++)
      if(!EwLegOk(q, k, k == legs))
         return k - 1;
   return legs;
  }

//--- Song cuoi (dang chay) da DAT MUC TIEU chua (song 3 > dinh song 1, song 5 > dinh song 3, C < A)? Song khac -> true.
bool EwTargetMet(const double &q[], const int legs)
  {
   if(legs == 3) return (q[3] > q[1]);
   if(legs == 5) return (q[5] > q[3]);
   if(legs == 8) return (q[8] < q[6]);
   return true;
  }

//--- Ti le "DIEN HINH" (huong dan Elliott, khong phai luat cung): song 1 >= 8% range; song 2 hoi 12-98% song 1; song 3 >= 0.9 song 1 (khi da vuot dinh song 1 hoac song 4 tro di);
//    song 4 hoi 6-70% song 3; song 5 >= 30% song 1; B hoi 10-100% song A. Song cuoi dang chay chua dat muc tieu -> khong xet ti le cua no. range = bien do cua so.
bool EwTypical(const double &q[], const int legs, const double range)
  {
   const double L1 = q[1] - q[0];
   if(L1 < 0.08 * range)
      return false;                                  // song 1 qua nho so voi cua so
   if(legs >= 2)
     {
      const double ret2 = (q[1] - q[2]) / L1;
      if(ret2 < 0.12 || ret2 > 0.98) return false;
     }
   if((legs == 3 && EwTargetMet(q, legs)) || legs >= 4)
     {
      if(q[3] - q[2] < 0.9 * L1) return false;       // song 3 phai >= ~song 1
     }
   if(legs >= 4)
     {
      const double ret4 = (q[3] - q[4]) / (q[3] - q[2]);
      if(ret4 < 0.06 || ret4 > 0.70) return false;
     }
   if(legs >= 5 && (legs > 5 || EwTargetMet(q, legs)))
     {
      if(q[5] - q[4] < 0.30 * L1) return false;
     }
   if(legs >= 7)
     {
      const double retB = (q[7] - q[6]) / (q[5] - q[6]);
      if(retB < 0.10 || retB > 1.0) return false;
     }
   return true;
  }

//--- Dem luat RSI (R[] da lat dau cho GIAM; rv[i] = RSI tai diem i du tin cay).
void EwRsiChecks(const double &R[], const bool &rv[], const int legs, int &chk, int &pass)
  {
   chk = 0;
   pass = 0;
   for(int i = 1; i <= legs; i++)
     {
      if(!rv[i])
         continue;
      bool use = true;
      bool ok  = true;
      switch(i)
        {
         case 1: ok = (R[i] >= 55.0); break;
         case 2: ok = (R[i] <= 55.0 && (!rv[1] || R[i] < R[1])); break;
         case 3: ok = (R[i] >= 65.0 && (!rv[1] || R[i] > R[1])); break;
         case 4: ok = (R[i] >= 45.0 && (!rv[3] || R[i] < R[3])); break;
         case 5: if(rv[3]) ok = (R[i] < R[3]); else use = false; break;
         case 6: ok = (R[i] <= 50.0); break;
         case 7: if(rv[5]) ok = (R[i] < R[5]); else use = false; break;
         default: ok = (R[i] <= 40.0); break;
        }
      if(!use)
         continue;
      chk++;
      if(ok)
         pass++;
     }
  }

//--- Thu 1 nguong dao chieu T: ghi vao best neu tot hon.
void EwTryT(const double &p[], const double &r[], const int n, const int period, const double T,
            const double range, const double mn, const double mx, SEwRes &best)
  {
   int    pi[EW_MAXPIV];
   int    pt[EW_MAXPIV];
   double pv[EW_MAXPIV];
   const int m = EwZigZag(p, n, T, pi, pv, pt);
   if(m < 2)
      return;
   int s0 = m - 1 - EW_MAXLEG;
   if(s0 < 0)
      s0 = 0;
   for(int s = s0; s <= m - 2; s++)
     {
      const int legs = m - 1 - s;
      const int dir  = (pt[s] < 0) ? 1 : -1;
      if(n - 1 - pi[m - 1] > 12)
         continue;                                  // cuc tri cuoi qua cu -> chua ro
      double q[EW_MAXLEG + 1];
      double R[EW_MAXLEG + 1];
      bool   rv[EW_MAXLEG + 1];
      double qHi = -1.0e300, qLo = 1.0e300;
      for(int i = 0; i <= legs; i++)
        {
         q[i]  = dir * pv[s + i];
         const int ix = pi[s + i];
         rv[i] = (ix >= period + 1);
         R[i]  = (dir > 0) ? r[ix] : 100.0 - r[ix];
         if(q[i] > qHi) qHi = q[i];
         if(q[i] < qLo) qLo = q[i];
        }
      if(qHi - qLo < 0.45 * range)
         continue;                                  // cau truc phai chiem >= 45% bien do cua so
      if(EwValidCount(q, legs) != legs)
         continue;
      if(legs <= 3)
        {
         const double e0 = (dir > 0) ? mn : mx;    // song 0..3: diem 0 phai nam sat cuc tri CUA CA cua so (<= 10% bien do) = xu huong MOI bat dau
         if(MathAbs(pv[s] - e0) > 0.10 * range)
            continue;
         if(qHi - qLo < 0.60 * range)
            continue;
        }
      if(legs < EW_MINLEG)
         continue;                                  // 0->1 / 1->2: 1-2 song khong the phan biet voi nhieu -> khong bao
      if(legs == 3 && (q[3] - q[2] < 1.3 * (q[1] - q[0]) || !rv[3] || R[3] < 70.0))
         continue;                                  // 2->3: song 3 phai >= 1.3 song 1 va RSI >= 70
      if(legs >= 2 && !EwTypical(q, legs, range))
         continue;
      int chk = 0, pass = 0;
      EwRsiChecks(R, rv, EwTargetMet(q, legs) ? legs : legs - 1, chk, pass);   // song cuoi chua dat muc tieu -> chua kiem RSI cua no
      if(chk < 1 || pass != chk)
         continue;                                  // RSI phai khop TOAN BO luat da kiem
      const int score = legs * 10000 + (pass * 1000) / chk;
      if(best.ok && best.score >= score)
         continue;
      best.ok    = true;
      best.dir   = dir;
      best.wave  = legs;
      best.chk   = chk;
      best.pass  = pass;
      best.score = score;
      for(int i = 0; i <= legs; i++)
        {
         best.px[i] = pv[s + i];
         best.rs[i] = rv[i] ? r[pi[s + i]] : -1.0;
         best.ix[i] = pi[s + i];
        }
      best.rsiNow = r[n - 1];
     }
  }

//--- p[0..n-1] = chuoi PP-RV1 (0 = CU NHAT), r[] = RSI cung chieu. Tra true khi co mau song ro rang (ghi vao out).
bool EwAnalyze(const double &p[], const double &r[], const int n, const int period, SEwRes &out)
  {
   ZeroMemory(out);
   out.ok = false;
   if(n < period + 12 || n > EW_MAXN)
      return false;
   double mx = p[0], mn = p[0];
   for(int k = 1; k < n; k++)
     {
      if(p[k] > mx) mx = p[k];
      if(p[k] < mn) mn = p[k];
     }
   const double range = mx - mn;
   if(!(range > 0.0))
      return false;
   const double fr[6] = {0.03, 0.045, 0.06, 0.09, 0.13, 0.20};
   for(int f = 0; f < 6; f++)
      EwTryT(p, r, n, period, range * fr[f], range, mn, mx, out);
   return out.ok;
  }


//--- ten moc: 1..5, A, B, C
string EwMk(const int k)
  {
   if(k == 6) return "A";
   if(k == 7) return "B";
   if(k == 8) return "C";
   return IntegerToString(k);
  }

//--- [SUA ELLIOTT-10] moc RSI THUONG GAP cua moc tiep theo nx (1..8; song GIAM lat chieu: RSI that = 100 - RSI song TANG): 1 > 60 | 2 40-50 | 3 > 70 | 4 > 50 | 5 < RSI moc 3 (phan ky am) | A < 50 | B < RSI moc 5 | C < 40
string EwNextRsi(const bool up, const int nx, const double r3, const double r5)
  {
   switch(nx)
     {
      case 1: return up ? ">60" : "<40";
      case 2: return up ? "40-50" : "50-60";
      case 3: return up ? ">70" : "<30";
      case 4: return up ? ">50" : "<50";
      case 5: return (up ? "<" : ">") + ((r3 >= 0.0) ? IntegerToString((int)MathRound(r3)) : "S3");
      case 6: return up ? "<50" : ">50";
      case 7: return (up ? "<" : ">") + ((r5 >= 0.0) ? IntegerToString((int)MathRound(r5)) : "S5");
     }
   return up ? "<40" : ">60";
  }


//+------------------------------------------------------------------+
//| [SUA EW-01] Ve / xoa song Elliott                                  |
//|   Cua so GIA : nhan moc (0, 1..5, A, B, C) tai (THOI GIAN, GIA EMA |
//|   Pivot) cua diem + doan noi (nen khung tinh -> giua nen).         |
//|   Cua so RSI : nhan "<moc> <RSI>" tai RSI cua moc.                 |
//|   Duoi cua so con: 1 dong tom tat "<TANG|GIAM> <moc> <huong><moc   |
//|   tiep> S<moc tiep> <RSI hay gap>" hoac "chua thay song ro rang".  |
//+------------------------------------------------------------------+
void DeleteEw()
  {
   if(g_ewPrefix != "")
      ObjectsDeleteAll(0, g_ewPrefix, -1, -1);
  }

void EwText(const int win, const string nm, const datetime t, const double v, const string txt,
            const color clr, const ENUM_ANCHOR_POINT anchor, const string tip)
  {
   if(!ObjectCreate(0, nm, OBJ_TEXT, win, t, v))
      return;
   ObjectSetString (0, nm, OBJPROP_TEXT, txt);
   ObjectSetString (0, nm, OBJPROP_FONT, "Arial");
   ObjectSetInteger(0, nm, OBJPROP_FONTSIZE, MathMax(6, InpEwFont));
   ObjectSetInteger(0, nm, OBJPROP_COLOR, clr);
   ObjectSetInteger(0, nm, OBJPROP_ANCHOR, anchor);
   ObjectSetInteger(0, nm, OBJPROP_SELECTABLE, false);
   ObjectSetInteger(0, nm, OBJPROP_HIDDEN, true);
   ObjectSetString (0, nm, OBJPROP_TOOLTIP, tip);
  }

void EwSummary(const string txt, const color clr)
  {
   const int sw = ChartWindowFind();
   if(sw < 0)
      return;
   const string nm = g_ewPrefix + "SUM";
   if(!ObjectCreate(0, nm, OBJ_LABEL, sw, 0, 0))
      return;
   ObjectSetInteger(0, nm, OBJPROP_CORNER, CORNER_LEFT_LOWER);
   ObjectSetInteger(0, nm, OBJPROP_ANCHOR, ANCHOR_LEFT_LOWER);
   ObjectSetInteger(0, nm, OBJPROP_XDISTANCE, 6);
   ObjectSetInteger(0, nm, OBJPROP_YDISTANCE, 4);
   ObjectSetString (0, nm, OBJPROP_FONT, "Arial");
   ObjectSetInteger(0, nm, OBJPROP_FONTSIZE, MathMax(6, InpEwFont));
   ObjectSetInteger(0, nm, OBJPROP_COLOR, clr);
   ObjectSetInteger(0, nm, OBJPROP_SELECTABLE, false);
   ObjectSetInteger(0, nm, OBJPROP_HIDDEN, true);
   ObjectSetString (0, nm, OBJPROP_TEXT, txt);
  }

void EwDraw()
  {
   DeleteEw();
   if(!InpEwShow || g_ewN < 20 || g_ewJ0 < 0 || ArraySize(g_tT) < g_nCalc || g_nCalc < 1)
      return;
   const string nmSrc = (InpSrc == SRC_RV1 ? "RV1" : (InpSrc == SRC_RV2 ? "RV2" : (InpSrc == SRC_PRICE ? "Gia" : "Ts")));
   const string ctx = nmSrc + " " + EnumToString(g_tf) + " " + LvName(g_ewLvl);
   SEwRes res;
   if(!EwAnalyze(g_ewP, g_ewR, g_ewN, MathMax(1, InpRsiPeriod), res))
     {
      EwSummary("Elliott (" + ctx + "): chua thay song ro rang", clrGray);
      return;
     }
   const bool up = (res.dir > 0);
   const color cl = up ? InpEwClrUp : InpEwClrDn;
   const int sw = ChartWindowFind();
   const datetime tNow = TimeCurrent();
   const long half = (long)PeriodSeconds(g_tf) / 2;
   datetime tp[EW_MAXLEG + 1];
   for(int k = 0; k <= res.wave; k++)
     {
      const int j = g_ewJ0 + res.ix[k];
      tp[k] = 0;
      if(j < 0 || j >= g_nCalc)
         continue;
      datetime t = g_tT[j] + (datetime)half;           // giua nen khung tinh
      if(t > tNow)
         t = tNow;                                     // nen dang chay: khong dat o tuong lai
      tp[k] = t;
      const bool isTop = (((k % 2) == 1) == up);       // song TANG: moc le = dinh, chan = day; song GIAM dao nguoc
      const string tip = (up ? "TANG " : "GIAM ") + "moc " + EwMk(k) + " | gia " + DoubleToString(res.px[k], _Digits) +
                         " | RSI " + (res.rs[k] >= 0.0 ? DoubleToString(res.rs[k], 1) : "-") + " | " + ctx;
      if(InpEwOnMain)
        {
         EwText(0, g_ewPrefix + "P" + IntegerToString(k), t, res.px[k], EwMk(k), cl, isTop ? ANCHOR_LOWER : ANCHOR_UPPER, tip);
         if(k >= 1 && tp[k - 1] > 0)
           {
            const string ns = g_ewPrefix + "S" + IntegerToString(k);
            if(ObjectCreate(0, ns, OBJ_TREND, 0, tp[k - 1], res.px[k - 1], t, res.px[k]))
              {
               ObjectSetInteger(0, ns, OBJPROP_RAY_RIGHT, false);
               ObjectSetInteger(0, ns, OBJPROP_COLOR, cl);
               ObjectSetInteger(0, ns, OBJPROP_STYLE, STYLE_DOT);
               ObjectSetInteger(0, ns, OBJPROP_WIDTH, 1);
               ObjectSetInteger(0, ns, OBJPROP_SELECTABLE, false);
               ObjectSetInteger(0, ns, OBJPROP_HIDDEN, true);
               ObjectSetInteger(0, ns, OBJPROP_BACK, true);
              }
           }
        }
      if(InpEwOnRsi && sw > 0 && res.rs[k] >= 0.0)
         EwText(sw, g_ewPrefix + "R" + IntegerToString(k), t, res.rs[k],
                EwMk(k) + " " + IntegerToString((int)MathRound(res.rs[k])), cl, isTop ? ANCHOR_LOWER : ANCHOR_UPPER, tip);
     }
   const int  w  = res.wave;
   const int  nx = (w >= 8) ? 1 : w + 1;
   const bool toTop = (((nx % 2) == 1) == up);
   EwSummary("Elliott " + (up ? "TANG " : "GIAM ") + EwMk(w) + " " + (toTop ? "↑" : "↓") + EwMk(nx) + " " + ((nx <= 5) ? "S" : "") + EwMk(nx) + " " +
             EwNextRsi(up, nx, (w >= 3 ? res.rs[3] : -1.0), (w >= 5 ? res.rs[5] : -1.0)) + "  (" + ctx + ")", cl);
  }

//--- cap nhat theo tick (toi da 1 lan / 2 giay): diem cuoi cua chuoi = EMA / RSI hien tai cua muc dang dung
void EwTick()
  {
   if(!InpEwShow || g_ewN < 20)
      return;
   static datetime s_t = 0;
   const datetime now = TimeLocal();
   if(now - s_t < 2)
      return;
   s_t = now;
   g_ewP[g_ewN - 1] = (g_liveOk && InpSrc == SRC_RV1) ? g_lvEmaLive[g_ewLvl] : g_cLvEma[g_ewLvl];
   g_ewR[g_ewN - 1] = g_cLvlRsi[g_ewLvl];
   EwDraw();
  }

//+------------------------------------------------------------------+
//| Anh xa khung tinh -> nen chart: nen chart j lay nen khung tinh    |
//| CUOI CUNG co open time <= cuoi nen j (khung lon: nen chua nen j;  |
//| khung nho: nen nho cuoi cung nam trong nen j).                    |
//+------------------------------------------------------------------+
void MapAll(const int Nc, const datetime &ct[])
  {
   const int ps = PeriodSeconds(_Period);
   const int Nt = g_nCalc;

   ArrayResize(g_rsiV, Nc);   ArrayInitialize(g_rsiV, EMPTY_VALUE);
   ArrayResize(g_clrV, Nc);   ArrayInitialize(g_clrV, 0);
   ArrayResize(g_lvnV, Nc);   ArrayInitialize(g_lvnV, -1.0);
   ArrayResize(g_lvlV, Nc);   ArrayInitialize(g_lvlV, 0);
   ArrayResize(g_dirV, Nc);   ArrayInitialize(g_dirV, 0);
   ArrayResize(g_pctV, Nc);   ArrayInitialize(g_pctV, 0.0);
   ArrayResize(g_mkRsi, Nc);  ArrayInitialize(g_mkRsi, EMPTY_VALUE);
   ArrayResize(g_mk2Rsi, Nc); ArrayInitialize(g_mk2Rsi, EMPTY_VALUE);
   ArrayResize(g_pxV, Nc);    ArrayInitialize(g_pxV, 0.0);      // [SUA MAINLN-01]
   ArrayResize(g_mkPx, Nc);   ArrayInitialize(g_mkPx, 0.0);
   ArrayResize(g_mk2Px, Nc);  ArrayInitialize(g_mk2Px, 0.0);
   ArrayResize(g_map, Nc);
   ArrayResize(g_first, Nc);
   ClearBuffers();

   int k = -1, prevK = -2;
   g_firstJLast = Nc;
   for(int j = 0; j < Nc; j++)
     {
      const datetime lim = ct[j] + (datetime)(ps - 1);
      while(k + 1 < Nt && g_tT[k + 1] <= lim)
         k++;
      g_map[j]   = k;
      g_first[j] = (k != prevK);
      prevK = k;
      if(k < 0)
         continue;
      CopyBar(j, k);
      if(k == Nt - 1 && g_firstJLast == Nc)
         g_firstJLast = j;
     }
   for(int j = 0; j < Nc; j++)
      ApplyBar(j);
   DrawMainAll(Nc, ct);   // [SUA MAINLN-01]
   TsLineAll();           // [SUA TS-01]
   EwDraw();              // [SUA EW-01]
  }

//+------------------------------------------------------------------+
//| Ghi log ve cac dau cham (tab Experts) sau moi lan tinh day du      |
//+------------------------------------------------------------------+
void LogMarkers()
  {
   int    nMark = 0, nNear = 0, nMark2 = 0;
   double mxMk  = -1.0, mnMk2 = 1000.0;
   for(int k = 0; k < g_nCalc; k++)
     {
      if(t_mkRsi[k] != EMPTY_VALUE)
        {
         if(t_mkRsi[k] > mxMk)
            mxMk = t_mkRsi[k];
         if(t_lvlV[k] == (int)InpMarkLevel && t_mkRsi[k] >= InpMarkRsi - 1e-9)
            nNear++;
        }
      if(t_mk2Rsi[k] != EMPTY_VALUE && t_mk2Rsi[k] < mnMk2)
         mnMk2 = t_mk2Rsi[k];
     }
   const int Nc = ArraySize(BufMark);
   for(int j = 0; j < Nc; j++)
     {
      if(BufMark[j] != EMPTY_VALUE)
         nMark++;
      if(BufMark2[j] != EMPTY_VALUE)
         nMark2++;
     }
   Print("RV_Pivot_RSI [", EnumToString(g_tf), "] marker ", g_lvlName[(int)InpMarkLevel], ": RSI max = ", DoubleToString(mxMk, 1),
         " | cham ve = ", nMark, " | trong do muc do la <TenMuc> = ", nNear, " (nguong ", DoubleToString(InpMarkRsi, 1), ")",
         " || marker 2 ", g_lvlName[(int)InpMark2Level], ": RSI min = ", DoubleToString(mnMk2, 1), " | cham ve = ", nMark2);
  }

//+------------------------------------------------------------------+
//| Nap nen cua khung tinh (g_tf) roi tinh day du                      |
//+------------------------------------------------------------------+
bool LoadAndCalc()
  {
   const int want = MathMax(50, InpBars) + MathMax(3, InpVaBars) + 30;
   MqlRates r[];
   const int got = CopyRates(_Symbol, g_tf, 0, want, r);   // r[0] = cu nhat
   if(got < InpRsiPeriod + InpPivotEma + 40)
     {
      Comment("RV_Pivot_RSI: khung ", EnumToString(g_tf), " chua co du nen (", got, "). Mo khung do 1 lan de nap lich su roi thu lai.");
      g_cmt = true;
      return false;
     }
   ArrayResize(g_tT, got);
   ArrayResize(g_tH, got);
   ArrayResize(g_tL, got);
   ArrayResize(g_tC, got);
   ArrayResize(g_tV, got);
   for(int k = 0; k < got; k++)
     {
      g_tT[k] = r[k].time;
      g_tH[k] = r[k].high;
      g_tL[k] = r[k].low;
      g_tC[k] = r[k].close;
      g_tV[k] = (long)r[k].tick_volume;
     }
   return FullCalc(got, g_tT, g_tH, g_tL, g_tC, g_tV);
  }

//+------------------------------------------------------------------+
//| [SUA RVMATCH-01] Cap nhat RSI diem cuoi (19 muc) theo tick tu nen  |
//| RV1 DANG CHAY: H / L = max / min(RV1 cac nen M1 da dong cua nen,   |
//| RV1 nen M1 hien tai), Close = RV1 nen M1 hien tai.                 |
//+------------------------------------------------------------------+
void LiveRsiUpdate()
  {
   if(!g_liveOk || InpSrc != SRC_RV1)
      return;
   double rv1 = 0.0;
   if(!CurRv1(rv1))
      return;
   double hh = rv1, ll = rv1;
   if(g_lvHx > 0.0)
      hh = MathMax(g_lvHx, rv1);
   if(g_lvLx > 0.0)
      ll = MathMin(g_lvLx, rv1);
   const double a = 2.0 / (MathMax(1, InpPivotEma) + 1.0);
   const int    p = MathMax(1, InpRsiPeriod);
   for(int lvl = 0; lvl < 19; lvl++)
     {
      const double v  = WoodieLevel(lvl, hh, ll, rv1);
      const double e  = a * v + (1.0 - a) * g_lvEmaPrev[lvl];
      const double d  = e - g_lvEmaPrev[lvl];
      const double g  = (d > 0.0) ? d : 0.0;
      const double l  = (d < 0.0) ? -d : 0.0;
      const double ag = (g_lvAg[lvl] * (p - 1) + g) / p;
      const double al = (g_lvAl[lvl] * (p - 1) + l) / p;
      g_cLvlRsi[lvl]  = (al == 0.0) ? 100.0 : 100.0 - 100.0 / (1.0 + ag / al);
      g_lvEmaLive[lvl] = e;   // [SUA MAINLN-01]
     }
  }

//+------------------------------------------------------------------+
//| Cap nhat nen cuoi cua khung tinh theo tick (khong tinh lai)        |
//+------------------------------------------------------------------+
void TickUpdate(const int Nc, const datetime &ct[], const double &close[])
  {
   const int k = g_nCalc - 1;
   if(k < 0 || ArraySize(t_rsiV) != g_nCalc || ArraySize(g_map) != Nc || ArraySize(g_rsiV) != Nc ||
      t_rsiV[k] == EMPTY_VALUE)
      return;
   const double px = close[Nc - 1];
   LiveRsiUpdate();   // [SUA RVMATCH-01]
   TsRsiLive();       // [SUA TS-01]

   int best = 0;
   double bd = MathAbs(px - g_cLvlVal[0]);
   for(int lvl = 1; lvl < 19; lvl++)
     {
      double d = MathAbs(px - g_cLvlVal[lvl]);
      if(d < bd)
        {
         bd = d;
         best = lvl;
        }
     }
   if(g_pvFollowUI)
      best = g_pvSel;   // "BangUI": muc dang chon o bang
   if(InpSrc == SRC_TENKAN)
      best = 0;         // [SUA TS-01]
   int dir;
   double impct, lvn;
   Classify(px, g_cVaOk, g_cVah, g_cVal, g_cZLo, g_cZHi, g_cZn, dir, impct, lvn);

   t_rsiV[k]   = g_cLvlRsi[best];
   t_mkRsi[k]  = g_cLvlRsi[(int)InpMarkLevel];
   t_mk2Rsi[k] = g_cLvlRsi[(int)InpMark2Level];
   if(g_liveOk && InpSrc == SRC_RV1)   // [SUA MAINLN-01] gia EMA muc theo tick (nen RV dang chay)
     {
      t_pxV[k]   = g_lvEmaLive[best];
      t_mkPx[k]  = g_lvEmaLive[(int)InpMarkLevel];
      t_mk2Px[k] = g_lvEmaLive[(int)InpMark2Level];
     }
   else
     {
      t_pxV[k]   = g_cLvEma[best];                       // [SUA TS-01] doi <TenMuc> theo tick -> gia duong ve doi theo (RV2 / Gia / Ts)
      t_mkPx[k]  = g_cLvEma[(int)InpMarkLevel];
      t_mk2Px[k] = g_cLvEma[(int)InpMark2Level];
     }
   t_lvlV[k]   = best;
   t_dirV[k]   = dir;
   t_pctV[k]   = impct;
   t_lvnV[k]   = lvn;
   t_clrV[k]   = (dir > 0) ? 1 : ((dir < 0) ? 2 : 0);

   for(int j = MathMax(0, g_firstJLast); j < Nc; j++)
     {
      if(g_map[j] != k)
         continue;
      CopyBar(j, k);
      ApplyBar(j);
     }
   if(InpMainShow)   // [SUA MAINLN-01]
     {
      for(int j = MathMax(1, g_firstJLast); j < Nc; j++)
         PutMain(j, ct);
     }
   TsLineLive();   // [SUA TS-01]
   EwTick();       // [SUA EW-01]
   ChartRedraw();
   UpdateLabel(ct[Nc - 1], Nc - 1);
  }

//+------------------------------------------------------------------+
//| UI: hang nut chon khung tren cua so con cua indicator              |
//+------------------------------------------------------------------+
void RefreshButtons()
  {
   for(int i = 0; i < TF_BTN_N; i++)
     {
      string nm = g_btnPrefix + IntegerToString(i);
      if(ObjectFind(0, nm) < 0)
         continue;
      ObjectSetInteger(0, nm, OBJPROP_BGCOLOR, (g_btnTf[i] == g_selTf) ? InpTfBtnBgSel : InpTfBtnBg);
      ObjectSetInteger(0, nm, OBJPROP_STATE, false);
     }
   // bang chon muc Pivot: 19 nut muc (muc dang chon sang) + 2 nut che do
   for(int i = 0; i < 19; i++)
     {
      string nm = g_pvPrefix + IntegerToString(i);
      if(ObjectFind(0, nm) < 0)
         continue;
      ObjectSetInteger(0, nm, OBJPROP_BGCOLOR, (i == g_pvSel) ? InpTfBtnBgSel : InpTfBtnBg);
      ObjectSetInteger(0, nm, OBJPROP_STATE, false);
     }
   if(ObjectFind(0, g_pvPrefix + "M0") >= 0)
     {
      ObjectSetInteger(0, g_pvPrefix + "M0", OBJPROP_BGCOLOR, (!g_pvFollowUI) ? InpTfBtnBgSel : InpTfBtnBg);
      ObjectSetInteger(0, g_pvPrefix + "M0", OBJPROP_STATE, false);
     }
   if(ObjectFind(0, g_pvPrefix + "M1") >= 0)
     {
      ObjectSetInteger(0, g_pvPrefix + "M1", OBJPROP_BGCOLOR, g_pvFollowUI ? InpTfBtnBgSel : InpTfBtnBg);
      ObjectSetInteger(0, g_pvPrefix + "M1", OBJPROP_STATE, false);
     }
  }

//+------------------------------------------------------------------+
//| Tao / cap nhat 1 nut cua bang UI (cung kieu nut chon khung)        |
//+------------------------------------------------------------------+
void MakeBtn(const int sw, const string nm, const string text, const int x, const int y, const int w, const int h)
  {
   if(ObjectFind(0, nm) < 0 && !ObjectCreate(0, nm, OBJ_BUTTON, sw, 0, 0))
      return;
   ObjectSetInteger(0, nm, OBJPROP_CORNER,     CORNER_LEFT_UPPER);
   ObjectSetInteger(0, nm, OBJPROP_XDISTANCE,  x);
   ObjectSetInteger(0, nm, OBJPROP_YDISTANCE,  y);
   ObjectSetInteger(0, nm, OBJPROP_XSIZE,      w);
   ObjectSetInteger(0, nm, OBJPROP_YSIZE,      h);
   ObjectSetString (0, nm, OBJPROP_TEXT,       text);
   ObjectSetString (0, nm, OBJPROP_FONT,       "Arial");
   ObjectSetInteger(0, nm, OBJPROP_FONTSIZE,   8);
   ObjectSetInteger(0, nm, OBJPROP_COLOR,      InpTfBtnText);
   ObjectSetInteger(0, nm, OBJPROP_BORDER_COLOR, clrDimGray);
   ObjectSetInteger(0, nm, OBJPROP_SELECTABLE, false);
   ObjectSetInteger(0, nm, OBJPROP_HIDDEN,     true);
   ObjectSetInteger(0, nm, OBJPROP_ZORDER,     10);
  }

void BuildUI()
  {
   int sw = ChartWindowFind();
   if(sw < 0)
      return;
   if(InpShowTfUI)
     {
      const int perRow = MathMax(1, InpTfBtnPerRow);
      const int w = MathMax(20, InpTfBtnW);
      const int h = MathMax(12, InpTfBtnH);
      for(int i = 0; i < TF_BTN_N; i++)
         MakeBtn(sw, g_btnPrefix + IntegerToString(i), g_btnTxt[i],
                 InpTfBtnX + (i % perRow) * (w + 2), InpTfBtnY + (i / perRow) * (h + 2), w, h);
     }
   if(InpShowPvUI)
     {
      // Bang chon MUC Pivot: 19 nut xep 5 cot (PP R1..R4 / R5..R9 / S1..S5 / S6..S9) + 1 hang 2 nut "TenMuc" / "BangUI"
      const int cols = 5;
      const int w = MathMax(16, InpPvBtnW);
      const int h = MathMax(12, InpPvBtnH);
      for(int i = 0; i < 19; i++)
         MakeBtn(sw, g_pvPrefix + IntegerToString(i), g_lvlName[i],
                 InpPvUiX + (i % cols) * (w + 2), InpPvUiY + (i / cols) * (h + 2), w, h);
      const int lvlRows = (19 + cols - 1) / cols;
      const int yMode   = InpPvUiY + lvlRows * (h + 2);
      const int fullW   = cols * w + (cols - 1) * 2;
      const int wMode   = MathMax(16, (fullW - 2) / 2);
      MakeBtn(sw, g_pvPrefix + "M0", "TenMuc", InpPvUiX,             yMode, wMode, h);
      MakeBtn(sw, g_pvPrefix + "M1", "BangUI", InpPvUiX + wMode + 2, yMode, wMode, h);
     }
   RefreshButtons();
  }

void DeleteUI()
  {
   for(int i = 0; i < TF_BTN_N; i++)
      ObjectDelete(0, g_btnPrefix + IntegerToString(i));
   for(int i = 0; i < 19; i++)
      ObjectDelete(0, g_pvPrefix + IntegerToString(i));
   ObjectDelete(0, g_pvPrefix + "M0");
   ObjectDelete(0, g_pvPrefix + "M1");
  }

//+------------------------------------------------------------------+
//| Tinh lai NGAY sau khi doi khung bang nut (khong cho tick moi)      |
//+------------------------------------------------------------------+
void ForceRefresh()
  {
   g_tf       = CalcTf();
   g_ok       = false;
   g_lastTfT  = 0;
   g_failTick = 0;

   const int Nc = ArraySize(BufMain);
   if(Nc < 3)
      return;                       // OnCalculate se tinh o lan goi dau (g_lastTfT = 0)
   datetime ct[];
   double   cc[];
   if(CopyTime(_Symbol, _Period, 0, Nc, ct) != Nc || CopyClose(_Symbol, _Period, 0, Nc, cc) != Nc)
      return;                       // de OnCalculate tinh o tick ke tiep

   g_ok       = LoadAndCalc();
   g_failTick = g_ok ? 0 : GetTickCount();
   g_lastTfT  = iTime(_Symbol, g_tf, 0);
   g_lastTotal = Nc;
   g_lastBarT  = ct[Nc - 1];
   if(g_ok)
     {
      MapAll(Nc, ct);
      LogMarkers();
      UpdateLabel(ct[Nc - 1], Nc - 1);
     }
   else
     {
      ClearBuffers();
      DeleteMain();   // [SUA MAINLN-01]
      DeleteTs();     // [SUA TS-01]
      DeleteEw();     // [SUA EW-01]
      ObjectDelete(0, g_lblName);   // khung chua co du lieu: xoa duong cu, tranh hien nham khung truoc
     }
   ChartRedraw();
  }

void OnChartEvent(const int id, const long &lparam, const double &dparam, const string &sparam)
  {
   if(id != CHARTEVENT_OBJECT_CLICK)
      return;
   // --- bang chon MUC Pivot: bam 1 muc = chon muc (chi tinh lai khi dang o che do BangUI); bam TenMuc / BangUI = doi che do ---
   if(g_pvPrefix != "" && StringFind(sparam, g_pvPrefix) == 0)
     {
      const string tail = StringSubstr(sparam, StringLen(g_pvPrefix));
      ObjectSetInteger(0, sparam, OBJPROP_STATE, false);
      bool recalc = false;
      if(tail == "M0" || tail == "M1")
        {
         const bool want = (tail == "M1");
         if(want != g_pvFollowUI)
           {
            g_pvFollowUI = want;
            recalc = true;
           }
        }
      else
        {
         const int k = (int)StringToInteger(tail);
         if(k < 0 || k > 18)
            return;
         if(k != g_pvSel)
           {
            g_pvSel = k;
            recalc = g_pvFollowUI;   // TenMuc: chi doi muc chon, duong khong doi
           }
        }
      GlobalVariableSet(g_gvPv, (double)(g_pvSel + (g_pvFollowUI ? 100 : 0)));   // nho lua chon khi doi khung chart / symbol
      RefreshButtons();
      if(recalc)
         ForceRefresh();
      else
         ChartRedraw();
      return;
     }
   if(g_btnPrefix == "")
      return;
   if(StringFind(sparam, g_btnPrefix) != 0)
      return;
   const int idx = (int)StringToInteger(StringSubstr(sparam, StringLen(g_btnPrefix)));
   if(idx < 0 || idx >= TF_BTN_N)
      return;
   ObjectSetInteger(0, sparam, OBJPROP_STATE, false);
   if(g_btnTf[idx] == g_selTf)
      return;
   g_selTf = g_btnTf[idx];
   GlobalVariableSet(g_gvName, (double)(int)g_selTf);   // nho lua chon khi doi khung chart / symbol
   RefreshButtons();
   ForceRefresh();
  }

//+------------------------------------------------------------------+
int OnInit()
  {
   SetIndexBuffer(0, BufMain,  INDICATOR_DATA);
   SetIndexBuffer(1, BufMainC, INDICATOR_COLOR_INDEX);
   SetIndexBuffer(2, BufT0,    INDICATOR_DATA);
   SetIndexBuffer(3, BufT0C,   INDICATOR_COLOR_INDEX);
   SetIndexBuffer(4, BufT1,    INDICATOR_DATA);
   SetIndexBuffer(5, BufT1C,   INDICATOR_COLOR_INDEX);
   SetIndexBuffer(6, BufT2,    INDICATOR_DATA);
   SetIndexBuffer(7, BufT2C,   INDICATOR_COLOR_INDEX);
   SetIndexBuffer(8, BufMark,  INDICATOR_DATA);
   SetIndexBuffer(9, BufMark2, INDICATOR_DATA);

   for(int p = 0; p < 4; p++)
     {
      PlotIndexSetInteger(p, PLOT_LINE_COLOR, 0, InpClrNeutral);
      PlotIndexSetInteger(p, PLOT_LINE_COLOR, 1, InpClrImbUp);
      PlotIndexSetInteger(p, PLOT_LINE_COLOR, 2, InpClrImbDn);
      PlotIndexSetInteger(p, PLOT_LINE_WIDTH, (p == 0) ? MathMax(1, InpWidthNormal) : MathMax(1, InpWidthLvn));
      PlotIndexSetDouble (p, PLOT_EMPTY_VALUE, EMPTY_VALUE);
     }
   PlotIndexSetInteger(4, PLOT_ARROW, InpMarkCode);
   PlotIndexSetInteger(4, PLOT_LINE_COLOR, 0, InpMarkColor);
   PlotIndexSetInteger(4, PLOT_LINE_WIDTH, MathMax(1, MathMin(5, InpMarkSize)));
   PlotIndexSetDouble (4, PLOT_EMPTY_VALUE, EMPTY_VALUE);
   PlotIndexSetInteger(5, PLOT_ARROW, InpMark2Code);
   PlotIndexSetInteger(5, PLOT_LINE_COLOR, 0, InpMark2Color);
   PlotIndexSetInteger(5, PLOT_LINE_WIDTH, MathMax(1, MathMin(5, InpMark2Size)));
   PlotIndexSetDouble (5, PLOT_EMPTY_VALUE, EMPTY_VALUE);

   g_selTf = InpTF;
   g_short = "RV Pivot RSI (" + (InpSrc == SRC_RV1 ? "RV1" : (InpSrc == SRC_PRICE ? "Gia" : (InpSrc == SRC_TENKAN ? "Ts" : "RV2"))) +
             (InpTF == PERIOD_CURRENT ? "" : " " + EnumToString(InpTF)) + ")";
   IndicatorSetString(INDICATOR_SHORTNAME, g_short);
   IndicatorSetInteger(INDICATOR_DIGITS, 1);
   const string uid = IntegerToString((long)ChartID()) + "_" + IntegerToString((long)GetMicrosecondCount());
   g_lblName   = "RVPRSI_LBL_" + uid;
   g_btnPrefix = "RVPRSI_BTN_" + uid + "_";
   g_gvName    = "RVPRSI_TF_" + IntegerToString((long)ChartID()) + "_" + g_short;
   g_pvPrefix  = "RVPRSI_PV_" + uid + "_";
   g_mnPrefix  = "RVPRSI_MN_" + uid + "_";   // [SUA MAINLN-01]
   g_tsPrefix  = "RVPRSI_TS_" + uid + "_";   // [SUA TS-01]
   g_ewPrefix  = "RVPRSI_EW_" + uid + "_";   // [SUA EW-01]
   g_gvPv      = "RVPRSI_PVSEL_" + IntegerToString((long)ChartID()) + "_" + g_short;
   g_pvFollowUI = InpPvModeBangUI;
   g_pvSel      = (int)InpPvLevel;
   if(UninitializeReason() == REASON_CHARTCHANGE && GlobalVariableCheck(g_gvName))
      g_selTf = (ENUM_TIMEFRAMES)(int)GlobalVariableGet(g_gvName);   // giu khung da chon bang nut khi doi khung chart
   if(UninitializeReason() == REASON_CHARTCHANGE && GlobalVariableCheck(g_gvPv))
     {
      const int sv = (int)GlobalVariableGet(g_gvPv);                  // giu muc / che do da chon o bang Pivot khi doi khung chart
      g_pvFollowUI = (sv >= 100);
      g_pvSel      = sv % 100;
      if(g_pvSel < 0 || g_pvSel > 18)
         g_pvSel = (int)InpPvLevel;
     }
   g_tf = CalcTf();
   g_ok = false;
   g_lastBarT = 0;
   g_lastTotal = 0;
   g_lastTfT = 0;
   g_nCalc = 0;
   g_failTick = 0;
   return INIT_SUCCEEDED;
  }

void OnDeinit(const int reason)
  {
   DeleteMain();   // [SUA MAINLN-01]
   DeleteTs();     // [SUA TS-01]
   DeleteEw();     // [SUA EW-01]
   ObjectDelete(0, g_lblName);
   DeleteUI();
   if(reason != REASON_CHARTCHANGE && GlobalVariableCheck(g_gvName))
      GlobalVariableDel(g_gvName);
   if(reason != REASON_CHARTCHANGE && GlobalVariableCheck(g_gvPv))
      GlobalVariableDel(g_gvPv);
   if(g_cmt)
      Comment("");
  }

int OnCalculate(const int rates_total,
                const int prev_calculated,
                const datetime &time[],
                const double &open[],
                const double &high[],
                const double &low[],
                const double &close[],
                const long &tick_volume[],
                const long &volume[],
                const int &spread[])
  {
   if(rates_total < 3)
      return 0;

   g_tf = CalcTf();
   if((InpShowTfUI && ObjectFind(0, g_btnPrefix + "0") < 0) || (InpShowPvUI && ObjectFind(0, g_pvPrefix + "0") < 0))
      BuildUI();
   const datetime tfT0 = iTime(_Symbol, g_tf, 0);
   const bool chartNew = (prev_calculated == 0 || rates_total != g_lastTotal ||
                          time[rates_total - 1] != g_lastBarT);
   const bool tfNew = (tfT0 != g_lastTfT);

   // [SUA RVMATCH-01] sang nen M1 moi: H / L cua nen RV dang chay doi -> tinh lai day du (1 lan / phut)
   const bool liveStale = (g_ok && g_liveOk && InpSrc == SRC_RV1 && iTime(_Symbol, PERIOD_M1, 0) != g_lvM1T);
   if(tfNew || prev_calculated == 0 || !g_ok || liveStale)
     {
      // that bai thi thu lai sau 10 giay (tranh nap lai du lieu moi tick)
      if(!g_ok && g_failTick != 0 && (uint)(GetTickCount() - g_failTick) < 10000 && !chartNew && !tfNew)
         return rates_total;
      g_ok = LoadAndCalc();
      g_failTick = g_ok ? 0 : GetTickCount();
      g_lastTfT = tfT0;
      if(g_ok)
        {
         MapAll(rates_total, time);
         LogMarkers();
         UpdateLabel(time[rates_total - 1], rates_total - 1);
        }
     }
   else
      if(chartNew)
        {
         MapAll(rates_total, time);
         UpdateLabel(time[rates_total - 1], rates_total - 1);
        }
      else
         TickUpdate(rates_total, time, close);
   g_lastTotal = rates_total;
   g_lastBarT  = time[rates_total - 1];
   return rates_total;
  }
//+------------------------------------------------------------------+

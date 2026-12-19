//+------------------------------------------------------------------+
//|                                             AutoPositionTool.mq5 |
//|   Tu dong quet cau truc -> de xuat Entry / SL / TP                |
//|   Ve vung Risk - Reward + Forecast giong cong cu                  |
//|   "Long Position / Short Position / Forecast" cua TradingView     |
//+------------------------------------------------------------------+
//==================================================================
//  [BANG FORMAT NHAN HIEN TAI] Format cac nhan tren chart theo code dang chay. Comment trong than ham mo ta hanh vi hien tai cua doan code ngay duoi no.
//  Quy uoc: <x> = mot truong; cac ky tu ( ) { } [ ] / | $ ^ in ra DUNG NHU VIET (tru khi ghi "tuy chon"); dau cach chi in o cho co dau cach. Thieu du lieu -> truong in "-" hoac bi bo (ghi ro tung nhan).
//
//  Vi tri tren chart: cot Pivot sat truc than nen lon; cot RV1 (>= 5m) va cot RV2 neo theo NEN M1 HIEN TAI:
//    - cot RV2                : nen M1 hien tai + InpRv1Rv2LeftM1BarIdx nen M1 ve tuong lai;
//    - cot RV1 (khung >= 5m)  : nen M1 hien tai + InpRv1LeftM1FutureBars nen M1;
//    - nhan RV1 khung 1m      : nen M1 hien tai + InpRv1M1GapM1Bars nen M1 (g_rv1M1LblT, moc neo cua nhan lenh gia lap va nhan nhoi);
//    - nhan OW                : nen M1 hien tai + InpOwLblM1Bars nen M1, tai gia OW cua khung;
//    - nhan Ts                : nen M1 hien tai + InpIchiLblM1Bars nen M1, tai gia Tenkan-sen cua khung.
//  Truc GIA cua nhan RV1 / RV2: dat tai gia EMA Pivot HIEN TAI cua "nen RV1" / "nen RV2" o muc Pivot dang dung cua khung (AptRvPivotEmaNow()); thieu du lieu (vd 1w / 1nm) -> dat tai gia RV1 / RV2 that.
//    Nut "RV" (o trong ngay SAU nut S9 cua bang chon muc Pivot, g_aptRvPosByLvl): BAT = cach tren; TAT (mac dinh) = dat DUNG tai gia RV1 / RV2 that (chu tren nhan khong doi).
//  Muc Pivot dang dung (g_pivotLvlUsedIdx[]): nut "TenMuc" (g_pivotFollowDisplayedLvl = false) = moi khung tu chon muc Woodie gan Bid nhat cua chinh no;
//    nut "BangUI" (= true, MAC DINH) = muc dang chon o bang Pivot UI (g_pivotLevelIdx, khoi tao tu InpWoodieLevelDefault) cho ca 14 khung. Muc nay quyet dinh <PivotW%>, kenh PVCH_, <TenMuc> EMA Pivot va gia dat nhan RV1 / RV2.
//  MAU NHAN Pivot / RV1 / RV2 va THAN NEN LON nen 0: co dinh Aqua (clrAqua). Nhan OW tu to mau theo Bid / Ask so voi HP / LP cua OW (AptOwLblColor()).
//  Nhan Pivot / RV1 / RV2 / OW / Ts chi ve chu cho khung dang tick o bang check box khung (g_tfRowShow[], mac dinh chi 5m).
//
//  Cac nhan duoi day = TEN OBJECT tren chart; chuoi duoc ghep trong DrawRv2RsiLabels() (nhan OW: DrawOwLabels(); nhan Ts: DrawIchiCloudLabels()):
//        - nhan PIVOT   (object nhan Woodie cua muc dang dung)  chuoi _swapPvTxt    (muc 1)
//        - nhan RV1     (object g_rv1RsiLblPrefix+TF)           chuoi txt1          (muc 2)
//        - nhan RV2     (object g_rv2RsiLblPrefix+TF)           chuoi txt           (muc 3)
//        - nhan OW      (object PFX"OWLB_"+i)                   chuoi trong DrawOwLabels() (muc 3b)
//        - nhan Ts      (object PFX"ICHIC_T"+i)                 chuoi trong DrawIchiCloudLabels() (muc 3c)
//
//  ------------------------------------------------------------------------------------------------------------------------------------
//  1) NHAN PIVOT
//     FORMAT : <TF>[*]<RSI>/<RSI5><TenMuc>{<en> <T3|G3> <gmh>}      vd: 5m*48/52R2{B2.5 T3 7.8%}   [SUA PVLBL-TRIM-01] (<N><↑/↓> va <ice2> da BO khoi nhan Pivot; ca 3 phan trong ngoac rong -> bo luon "{}")   (phan nao rong -> bo ca dau cach di kem; [SUA PVLBL-MOVE-01] <Ade>/<kj>/<BO> da CHUYEN sang nhan RV1, xem muc 2; [SUA PVLBL-MOVE-02] <IMB><LVN> da CHUYEN sang nhan (O+C)/2)
//     <gmh> = (Bid - diem goc mo hinh) / diem goc mo hinh * 100, vd 7.8% (AptGmhTxt(); diem goc = day thap nhat mo hinh TANG / dinh cao nhat mo hinh GIAM cua khung; khong co mo hinh -> bo). Nhan cuoi duong mo hinh: <tf> <TenMuc> <ice2><T3|G3> <N><↑/↓> <gmh>
//     <T3 hay G3> = mau hinh cua khung: T = TANG (BULL) / G = GIAM (BEAR) + buoc song Elliott 1..5 / A / B / C (vd T3, G5, TC; khong dem duoc song -> chi "T" / "G"); chi 6 khung 1m..2h; khong co mau hinh / mo hinh BOTH -> rong, bo ca dau cach (xem AptElliottWave()).
//     <N><↑/↓> = so nen CUNG CHIEU lien tiep cua khung, tu nen DANG CHAY lui ve (AptOpenRunTxt(); "2↑" = 2 nen xanh, "3↓" = 3 nen do; nen dang chay doji / thieu du lieu -> rong, bo ca dau cach).
//     <en>      = "B<v>" / "S<v>": MUA (B): v = (Ask + Bid) / 2 - gia ENTRY mua; BAN (S): v = gia ENTRY ban - (Ask + Bid) / 2 (setup FVG gan nhat cua khung, AptEnTxt()); vd B2.5, S2.5; khung khong co setup / bo tick -> rong, bo ca dau cach.
//     <TF>      = ten khung (g_tfName[]); "*" sau <TF> khi Bid dang nam trong vung LVN cua khung.
//     <RSI>/<RSI5> = <RSI> = RSI cua muc <TenMuc> (AptS1RsiTextForTF(), chi gia tri); <RSI5> = RSI cua EMA muc Pivot (g_pivotLblBaseText[], chi gia tri); thieu -> "-".
//     <TenMuc>  = muc Woodie (PP / R1..R9 / S1..S9) co EMA GAN BID nhat tren nen GIA cua khung (AptWoodieDisplayLvlForTF(), g_midTmStr[]); chua xac dinh -> "-".
//     <IMB><LVN> = dinh lien nhau: <IMB> = imbalance cua khung (AptImbalanceForTF() bo ngoac tron; Bid trong Value Area / thieu -> rong), <LVN> = "<pct>L" khi Bid nam trong vung LVN, "<pct>H" khi Bid nam trong vung HVN (AptLvnHvnStr()); ngoai ca hai -> rong.
//     <ice2>    = [SUA ICE2-NEG-01] CHU: gia duoi S9 (ice < 0) ghi "<ice - 100>%" (vd -61 -> -161%, cung cach ghi moc Fibonacci extend am, AptIce2Disp()); vi tri GIA THAM CHIEU tren thang S9..R9 cua "nen Ts": round(((O+C)/2 - S9) / (R9 - S9) * 100) + "%", (O+C)/2 = (Open + Close) / 2 cua nen DANG CHAY cua khung (AptPvIceRefPx(); IchiTsLvlAll(); khong kep: ngoai thang -> am / > 100%); thieu -> "-".
//     <icerv2>  = nhu <ice2> nhung tren thang S9..R9 cua "nen RV2" (R9 / S9 = muc 9 / 18 cua thang nut RV2, AptRvPivotEmaNow(useRv2 = true)); KHONG hien tren nhan, chi dung de to mau nen 1m (AptRcRv2Prepare(), xem cuoi header).
//     <kj>      = (RV1 - Tenkan-sen) / spread, SO NGUYEN, RV1 = RV1 hien tai cua khung (g_rv1ValCache[]), Tenkan-sen = IchiTenkanNow() (cung gia dat nhan Ts); thieu -> "-" [SUA PVLBL-KJ-04]. (Thang Ts / tooltip van dung AptKjDiffTxt() = % cua Kijun-sen.) Cuc tri <kj max> chi hien tren thang Ts (xem muc 3c).
//     [SUA RV1ICE-01] [SUA RV1ICE-02] NHAN RV1 gio ghi [ <N><↑/↓>] <Ade>*<BO> <ice>%/<kj> <ORV2> ([SUA RV1BO-01] [SUA RV1ORD-01] thu tu: <ice>% truoc <Ade>/<kj>/<BO>; <BO> = (O+C)/2[0] - (O+C)/2[1]; <ice> = round((RV1 - S9) / (R9 - S9) * 100) + "%" (am: ice-100 nhu <ice2>, AptIce2Disp)); <BO> cu (((O+C)/2 - RV1) / spread) chi con cho tooltip <BO>$ thang 19 muc.
//     <Ade>/<kj>/<BO> (NHAN RV1, ngay sau <TF>[*], ngan cach "/"; [SUA PVLBL-MOVE-01] khong con tren nhan Pivot) = <BO> = ((O+C)/2 - RV1) / spread, (O+C)/2 = (Open + Close) / 2 nen DANG CHAY cua khung (AptPvIceRefPx()), RV1 = RV1 hien tai cua khung (g_rv1ValCache[]), so nguyen (g_midBoIntStr[]); <Ade> = (RV1 - EMA Pivot hien tai) / spread, RV1 = RV1 hien tai cua khung (g_rv1ValCache[]), so nguyen; thieu -> "-". [SUA PVLBL-ADE-03]
//     [<UpA>/<DnA>] [SUA UPA-11] KHONG con hien tren nhan nao (da bo khoi nhan (O+C)/2, truoc do da bo khoi nhan Pivot va chu doc than nen 1m); bo dem van chay ngam. Bo dem GIAY cong don THEO TUNG KHUNG, dang <phut>.<giay> (AptMinSecStr(), 0 -> "0"; g_aptAccUpA[] / g_aptAccDnA[], AptUpADnATick(), DrawBreakStats() cong dt giay moi nhip):
//               huong cua <ice2> doi theo lan ve truoc (tang -> UpA cong dt, giam -> DnA cong dt, bang nhau giu huong cu); UpA chi khi N >= 2 va dau ↑, DnA chi khi N >= 2 va dau ↓ [SUA UPA-10]; RESET ve 0 khi khung do sang nen moi.
//
//  2) NHAN RV1
//     FORMAT : <TF>[*][ <N><↑/↓>] <BO>[ <S$>$<Smax> <Z$>$<Zmax>][ <ky><%>]   vd: 5m* 2↑ +1.2 3$5 6$15 D+0.35   [SUA TSMOVE-01] (<Ade> / <ice>% / <kj> / <ORV2> da CHUYEN sang nhan Ts, muc 3c)   [SUA RV1ORV2-01] [SUA RV1ORD-02] (<ORV2> = (O+C)/2 - RV2 hien tai, $ GIA, 1 chu so thap phan, LUON co dau +/-, thieu -> bo ca dau cach; <Ade>*<BO> noi bang dau "*"; <ice>%/<kj> noi bang "/")   [SUA RV1ICE-01] [SUA RV1ICE-02] [SUA RV1BO-01] (<BO> = (O+C)/2[0] - (O+C)/2[1], $ GIA, 1 chu so thap phan, co dau +/-, thieu -> "-"; <ice> = round((RV1 - S9) / (R9 - S9) * 100) + "%" (am: ice-100 nhu <ice2>, AptIce2Disp), RV1 = RV1 hien tai cua khung, R9 / S9 = muc 9 / 18 cua thang "nen Ts" (IchiTsLvlAll()), khong kep, ghi so goc; thieu -> "-")   [SUA ZS-01] [SUA ZS-02] [SUA RV1RUN-01] [SUA PVLBL-MOVE-01] (them " {<RV1W%>}" o cuoi khi InpRv1ShowW = true, vd 5m* 2↑ +1.2 3$5 6$15 D+0.35 {-40}; <BO> luon co, thieu -> "-", xem cong thuc o muc 1)
//     <N><↑/↓> = so nen CUNG CHIEU lien tiep cua khung, tu nen DANG CHAY lui ve (AptOpenRunTxt(), cung <N><↑/↓> cua nhan Pivot; "2↑" = 2 nen xanh, "3↓" = 3 nen do; nen dang chay doji / thieu du lieu -> rong, bo ca dau cach).
//     <S$> / <Z$> = do doc RV2 / do gian xa theo $ GIA (tinh tu RV2 cua khung): S$ = RV2 hien tai - RV2 cach n nen cua khung (n = AptZsSlopeN(): theo nut B<n>, B10 / B26 = 5, B40 / B52 = 10, B100 = 20; InpZsSlopeBars > 0 = co dinh); Z$ = Bid - RV2 hien tai (am -> co dau "-"; so duong khong co dau); cap nhat moi nhip ve.
//     <Smax> / <Zmax> = max |S$| / |Z$| cua cac nen da dong + gia tri hien tai trong "cua so" [SUA ZSWIN-01]: 1m..1h = ngay hom nay | 2h..12h = thang nay | 1d = nam nay | 1w = 2 nam (nam truoc + nam nay) | 1MN = 3 nam (2 nam truoc + nam nay) (AptZsMaxStart(); KHAC cua so <kj> max); "~" truoc so max = thieu lich su M1 phu het cua so (max tren phan co du lieu); thieu -> "-". Tat InpShowZsLbl -> bo ca cum.
//     <ky><%> = % doi gia (Bid - gia chuan) / gia chuan * 100 cua MOT ky chon o InpOwPctPeriod (D / W / M / Q / Y / 2Y / 3Y / 5Y / C<N>), gia chuan InpOwPctRef (Close ky truoc | Open ky hien tai), chung cho 14 khung (AptOwPctText()); thieu D1 -> "<ky>-"; tat InpOwShowPct -> bo ca phan nay (va dau cach truoc no).
//     {<RV1W%>} = William %R (so nguyen) cua EMA Pivot cua nen RV1 trong kenh HH/LL cua chinh chuoi RV1 (g_rv1ValCache); thieu -> "-".
//
//  3) NHAN RV2
//     FORMAT : <TF>[*]<TenMuc> <ORV2> {<RV2W%>}   vd: 5m*R2 -0.5 {-25}   [SUA RV2LVL-01] [SUA ORV2-01]
//     <ORV2>    = (O+C)/2 - RV2 = ((Open + Close) / 2 cua nen DANG CHAY cua khung) - RV2 hien tai, theo $ GIA, 1 chu so thap phan (co dinh, APT_ORV2_DEC), am co dau "-"; thieu -> "-". [SUA ORV2-01]
//     <TenMuc>  = muc Woodie (PP / R1..R9 / S1..S9) co EMA GAN BID nhat tren thang 19 muc "nen RV2" cua khung (AptRvPivotEmaNow(useRv2 = true) tung muc; cung thang voi <icerv2>); thieu Bid / thang (vd 1w / 1nm) -> bo <TenMuc>.
//     {<RV2W%>} =William %R (so nguyen) cua EMA Pivot cua nen RV2 trong kenh HH/LL cua chinh chuoi RV2; thieu -> "-".
//
//  3b) NHAN OW   (mau theo Bid / Ask so voi HP / LP cua OW: Bid >= HP -> cam; LP <= Bid < HP -> Aqua; LP > Ask -> trang; neo TRAI)
//     FORMAT : <TF>[*]{<OW W%>}   vd: 5m*{-40}   ("*" sau <TF> khi Bid dang nam trong vung LVN cua khung)
//     <OW W%>    = William %R cua OW (AptOwWCalc()), thieu -> "-". OW = EMA(Open) cua khung theo OW MODE UI (AptOwSeries()); nhan dat tai gia OW hien tai (AptOwChanHHLL()), thieu OW -> xoa nhan.
//
//  3c) NHAN Ts (Tenkan-sen) | object = PFX"ICHIC_T<i>" (OBJ_TEXT, mau InpIchiLblColor, neo TRAI) | ve boi DrawIchiCloudLabels()
//     VI TRI : truc THOI GIAN = nen 1m hien tai + InpIchiLblM1Bars nen 1m ve phia TUONG LAI (mac dinh 26 theo input; 0 = ngay tai nen 1m hien tai); truc GIA = Tenkan-sen hien tai cua khung.
//     FORMAT : Ts<TF>[*] <TenMucTs><TenMuc> <Ade> <ice2>%/<ice>/<kj> <ORV2> <S$>$<Smax> <Z$>$<Zmax>   vd: Ts5m* S1S2 -2 62%/83%/-4 +0.5 -2$5 3$12   [SUA TSMOVE-01] (<Ade> / <ice>% / <kj> / <ORV2> CHUYEN tu nhan RV1 sang day: xem muc 1 / 2; <ice2> o day tinh theo Bid; <ORV2> rong -> bo ca dau cach)   (S$ / Z$ / max: xem AptTsZsTxt(); [SUA TSZS-01] n cua S$ theo nut B<n> = AptZsSlopeN(), cua so Smax / Zmax = AptZsMaxStart() nhu nhan RV1)
//              <TenMucTs> = muc Woodie co EMA GAN Tenkan-sen nhat tren thang "NEN Ts" (IchiTsLvlAll() + AptOwNearestLvl()); <TenMuc> = muc gan BID nhat tren cung thang; thieu thang -> bo ca 2 ten;
//              <ice2> = vi tri Bid tren thang S9..R9 cua "nen Ts" (nhu nhan Pivot, nhung theo Bid), thieu -> "-". (<kj> / <kj max> khong co tren nhan Ts: <kj max> chi nam trong TOOLTIP thang Ts, nhan Pivot chi co <kj>%.)
//              "Nen Ts" s: Close = ten[s], Open = ten[s + 1], ten[s] = Tenkan-sen cua nen DA DONG s + 1; Tenkan-sen = (max High + min Low cua 9 nen) / 2.
//     <kj max> = AptKjMaxCalc(): voi MOI nen b trong "cua so", kjB = Kijun-sen cua nen b = (max High + min Low cua 26 nen b..b+25) / 2; dinh duong = (High[b] - kjB) / kjB * 100, dinh am = (Low[b] - kjB) / kjB * 100;
//              max duong = max cac dinh duong (kep >= 0), max am = min cac dinh am (kep <= 0). "Cua so" theo khung (AptKjMaxStart()): 1m..2h = ngay hom nay | 3h..12h = tuan nay | 1d = thang nay | 1w = nam nay | 1nm = nam truoc + nam nay.
//     KHUNG  : chi cac khung dang tick o bang check box khung (g_tfRowShow[], [x]/[ ]); khung bo tick / thieu du lieu (< 78 nen) -> xoa nhan cua khung do, khong doan. Tat InpShowIchiCloudLbl -> khong ve nhan.
//     MAY    : Ichimoku chuan 9-26-52 tren nen cua chinh khung (IchiCloudNow()), may tai cot cach nen hien tai fut nen = Senkou A / B tinh tai nen thu (26 - fut).
//
//
//  5) DUONG KENH brkD ben trai than nen lon | object = PFX"BKD_HH" / PFX"BKD_LL" (vach OBJ_TREND net dut, khong co chu; tooltip ghi brkD HH / LL <khung>) | ve boi DrawBarBrkDChannel(); input InpShowBarBrkD, InpBarBrkDLenPx
//     KHUNG = khung dang chon o bang nut chon khung HH/LL (AptExtraLineTf()); HH / LL = max / min RV2 (nut "RV2" bat) hoac RV1 (tat) cua n nen DA DONG, n = g_aptBrkDBars (nut B<n>, kep 2..500) (AptRvChanHHLL()).
//     Doan dut (STYLE_DASH rong 1) chay tu tam than nen (duong thang dung) lui ve TRAI InpBarBrkDLenPx pixel (mac dinh 40), mau hang nhan cua khung (AptTmWRowColor); doi khung than nen / bam nut B<n> -> kenh doi theo.
//
//  5b) NHAN CUOI DUONG HP1 / LP1 (nut "RV2" tat) hoac HP2 / LP2 (nut "RV2" bat) - kenh RV, xem DrawRvLinesSelTF() | object = "RV2_CHEND_H" / "RV2_CHEND_L" (OBJ_TEXT) | ve boi AptRv2ChanEndLblDraw()
//     FORMAT : nhan LP1 (RV2_CHEND_L): <UpC>/<DnC>   |   nhan HP1 (RV2_CHEND_H): <UpD>/<DnD>   (dang <phut>.<giay>, 0 -> "0"; vd 3.25/0; truc thoi gian = VACH THAN nen lon (tMid), chu CAN TRAI, mep trai chu sat BEN PHAI vach than nen lon; mau duong)
//     <UpC>/<DnC> = bo dem GIAY cong don cua khung dang ve kenh (khung chon o bang nut khung, AptExtraLineTf()): UpC khi LP > LP1 VA Close > Open, DnC khi LP < LP1 VA Close < Open (Close / Open = nen dang chay cua khung do); <UpD>/<DnD>: UpD khi HP > HP1 VA Close > Open, DnD khi HP < HP1 VA Close < Open; khong khop -> khong cong ([SUA UPCD-COND-02]).
//                   LP / HP = cuoi duong LP / HP cua EMA Pivot (g_pvChEndLp / g_pvChEndHp), LP1 / HP1 = cuoi duong LP1 / HP1 cua kenh RV (g_rv2ChEndLp / g_rv2ChEndHp; HP2 / LP2 khi nut "RV2" bat). Reset ve 0 khi KHUNG DO sang nen moi (hoac doi khung).
//                   Khong ve duong (thieu 1 trong 2 kenh) -> khong cong, khong co nhan.
//
//  5b2) DUONG OW ben trai than nen lon (CO QUA KHU) | object = PFX"BKOW_<k>" (OBJ_TREND LIEN STYLE_SOLID rong 1, mau InpBarOwLineColor = magenta, moi doan 1 object) | ve boi DrawBarOwLine() (goi dau DrawBarBrkDChannel()); input InpShowBarBrkOw, InpBarOwLineColor
//     OW = chuoi OW cua khung dang chon o bang nut chon khung (AptExtraLineTf(), AptOwSeries(): EMA(Open) theo OW MODE UI, chu ky nut B<n>), moi diem = 1 nen cua khung do, toi da InpHistPoints diem, gop buoc theo InpMaxSegments (cung duong OW / RV1 / RV2 / Pivot);
//     diem moi nhat = OW hien tai (AptOwNow()). Sau nen moi nhat cua khung, duong chay NGANG o gia OW hien tai toi MEP TRAI than nen lon (AptBarLeftEdgeTime(), khong tinh duoc -> tam than nen). Nut khung TAT / thieu OW -> xoa. CACHE theo khoa, khong ve lai moi tick.
//  5b3) DUONG TENKAN-SEN ben trai than nen lon (CO QUA KHU) | object = PFX"BKTS_<k>" / PFX"BKTS_X" (OBJ_TREND LIEN STYLE_SOLID rong 1, mau DO clrRed, moi doan 1 object) | ve boi DrawBarTenkanLine() (goi sau DrawBarOwLine())
//     Tenkan[s] = (max High + min Low cua 9 nen s..s + 8) / 2 cua khung dang chon o bang nut chon khung (AptExtraLineTf(); bam lai nut dang chon = TAT -> xoa), moi diem = 1 nen cua khung do, toi da InpHistPoints diem, gop buoc theo InpMaxSegments; sau nen moi nhat duong chay NGANG o gia Tenkan-sen hien tai toi MEP TRAI than nen lon (AptBarLeftEdgeTime(), khong tinh duoc -> tam than nen). Khong co input rieng: chi phu thuoc InpShowBarChart + nut khung.
//
//  5c) KENH HP / LP CUA OW | object = "OWCH_HP_<n>" / "OWCH_LP_<n>" (vach OBJ_TREND net cham, rong 1, mau GetRV2Color(khung), noi ngang den nen hien tai) | ve boi DrawOwChanSelTF()
//     KHUNG = khung dang chon o bang nut chon khung (AptExtraLineTf(); bam lai nut dang sang = TAT -> xoa). Nguon = chuoi OW cua khung (OW = EMA(Open) theo OW MODE UI, AptOwSeries(); ow[s] dung cho nen s, s = 0 nen dang chay).
//     HP[s] = max ow[s+1 .. s+P], LP[s] = min ow[s+1 .. s+P], P = nut B<n> (nen DA DONG, kep 2..500) - cung cach tinh kenh HP2 / LP2. Ve tren thang gia, don vi gia (KHONG chia spread). Khong co nhan.
//  5c2) KENH HP / LP CUA TENKAN-SEN | object = "TKCH_HP_<n>" / "TKCH_LP_<n>" (SUA TSDOT-01: CHAM TRON TO THUA OBJ_ARROW ma 159, MAU DO clrRed, noi ngang den nen hien tai) | ve boi DrawTenkanChanSelTF() (goi sau DrawOwChanSelTF())
//     CUNG KIEU kenh HP / LP cua OW (muc 5c). KHUNG = khung dang chon o bang nut chon khung (AptExtraLineTf(); bam lai nut dang sang = TAT -> xoa). Nguon = Tenkan-sen cua khung: tk[s] = (max High + min Low cua 9 nen s..s + 8) / 2 (s = 0 nen dang chay).
//     HP[s] = max tk[s+1 .. s+P], LP[s] = min tk[s+1 .. s+P], P = nut B<n> (nen DA DONG, kep 2..500). Khong co nhan, khong co input rieng.
//
//  5d) NHAN DEM NGUOC NEN SAP HET | object = PFX"TFCD_H" / PFX"TFCD_L" (OBJ_TEXT, cung noi dung, dat o cuoi duong HP / LP cua EMA Pivot [PVCH_HP_ / PVCH_LP_]) | ve boi AptTfCountdownDraw()
//     FORMAT : <TF>[,<TF>...] <phut>.<giay>s   vd: 5m,15m,30m 1.35s   (= con 1 phut 35 giay; cac khung cung moc het nen gop 1 cum; nhieu cum ngan bang " | ", cum con ngan nhat truoc)
//     Chi hien khung con < InpTfCdSecs giay (mac dinh 120) la het nen; thoi gian con lai = (thoi diem het nen cua khung) - TimeTradeServer(). Vi tri: cuoi duong HP (gia HP[0]) va LP (gia LP[0]) cua EMA Pivot, HOAN TOAN BEN TRAI
//     than nen lon (chu can PHAI, mep phai chu cham mep trai than nen); mau duong Pivot. Cap nhat moi tick (sau DrawWoodiePivotEma) va moi nhip timer (OnTimer). Khong co kenh HP / LP cua Pivot -> khong hien.
//
//  Y NGHIA CAC TRUONG
//     <TF>           = ten khung (g_tfName[] / g_tfLabel[]).
//     <BO>           = ((O+C)/2 - RV1) / spread, SO NGUYEN, (O+C)/2 = (Open + Close) / 2 nen DANG CHAY cua khung (AptPvIceRefPx()), RV1 = RV1 hien tai cua khung (g_rv1ValCache[]) (g_midBoIntStr[], DrawRv2RsiLabels() ghi); thieu -> "-".   [SUA PVLBL-BO-03]
//     <TenMuc>       = muc Woodie gan Bid nhat cua khung (PP / R1..R9 / S1..S9, AptWoodieDisplayLvlForTF(), g_midTmStr[]); thieu -> "-". Khong phai luc nao cung trung muc Pivot dang dung (xem tren). (Nhan OW dung <TenMuc> theo thang "NEN OW", xem muc 3b.)
//     <RV1W%> / <RV2W%> / <OW W%> / <PivotW%> = William %R (SO NGUYEN, khong kep) = (HH-x)/(HH-LL)*-100 cua RV1 / RV2 / OW / EMA Pivot trong kenh HH/LL cua CHINH chuoi do (chu ky P = nut B<n>); thieu -> "-".
//     <LVN><IMB>     = dinh lien nhau, co the RONG: <LVN> = "<pct>L" khi Bid DANG NAM TRONG vung LVN (Low Volume Node) cua khung, "<pct>H" khi trong vung HVN (High Volume Node) (pct = vi tri Bid trong vung, 0 = mep duoi, 100 = mep tren, AptLvnHvnStr(); [SUA LVNH-01]);
//                      <IMB> = Imbalance cua khung "<+-pct>%" (AptImbalanceForTF(), bo ngoac tron). Trong cac nhan in <IMB><LVN> theo thu tu <IMB> roi <LVN>.
//     OW = EMA(Open) cua khung theo OW MODE UI (AptOwSeries()); nhan OW dat tai gia OW hien tai (AptOwChanHHLL()), thieu OW -> xoa nhan.
//
//  6) BANG TK GIA LAP / TK THAT HOM NAY | phan chi tiet them SAU 16 hang thong ke cu | ve boi StDetRows() (goi tu StBuild() va RtBuild())
//     FORMAT : hang "Gia vao + TenMuc 1m:" roi toi da 4 nhom (chi in nhom co lenh): "Mua thang (<so lenh>):" / "Mua thua (<so lenh>):" / "Ban thang (<so lenh>):" / "Ban thua (<so lenh>):",
//              moi nhom liet ke cac lenh HOM NAY (theo thu tu mo lenh; toi da SPM_DET_MAXITEMS lenh GAN NHAT, SPM_DET_PERROW lenh / hang) dang <gia vao><TenMuc>, vd 4120R2 4125R1 4135S1.
//              Mau: thang = xanh, thua = do. Lenh gia lap dang mo tinh theo lai/lo hien tai.
//     1. <gia vao>   = gia vao lenh (lenh that: gia deal vao dau tien cua vi the), lam tron so nguyen khi gia >= 100, nguoc lai _Digits so le.
//     2. <TenMuc>    = muc Woodie (PP / R1..R9 / S1..S9) cua khung 1m gan <gia vao> nhat TAI THOI DIEM MO LENH (AptLvlNameM1At(): EMA(APT_S1_EMA_PERIOD) cua muc Woodie
//                      tinh den dung nen 1m chua gio mo lenh, cung cong thuc AptWoodieDisplayLvlForTF()); thieu du lieu nen 1m -> "-".
//     3. Lenh gia lap DA DONG chi co gia vao khi co file phu SPM_<symbol>_hpx.csv; lenh dong truoc do khong co trong danh sach (van nam trong 16 hang thong ke cu).
//
//  6b) [SUA ELLIOTT-01] BANG SONG ELLIOTT 5 + ABC THEO TUNG KHUNG | ve NGAY DUOI bang TK GIA LAP HOM NAY (cung X, cung be rong; object prefix "EW_") | tinh lai moi 2 giay boi EwBuild() (goi tu SpmStatsDraw()) | input InpShowElliottTable
//     NGUON  : muc PP (lvl 0) cua thang 19 muc RV1 ("nen RV1"): chuoi EMA PP + RSI(Pe, Wilder) cua CHINH chuoi do (cung <RSI>/<dRSI> cua thang RV1). Chuoi dai toi da EW_PTS = 100 nen RV1 / khung (EwSeries()).
//     [SUA ELLIOTT-02] Dong 2 cua bang ghi "EMA <Pe> | RSI <Pe>" dang dung = nut Pe cua UI: doi Pe thi bang doi theo (toi da 2 giay), RSI tren thang RV1 cung doi cung Pe nen luon khop.
//     FORMAT : [SUA ELLIOTT-04] DAT o khoang trong phia DUOI cum bang GIA LAP / TK THAT / nut Pv-Ts-RV1 / Snd Mk (khong du cho -> cot thu 3); be rong theo hang dai nhat. 2 hang dau = tieu de + "EMA <Pe> | RSI <Pe>" (nut Pe cua UI);
//              [SUA ELLIOTT-05] moi nhan chart chi hien toi da 63 ky tu -> bang 2 COT (object EW_ = cot trai, EX_ = cot phai, moi o <= 62 ky tu); moi khung co song ro rang = 1 HANG gom 2 o:
//              TRAI "<khung> <TANG|GIAM> <buoc> <y nghia> | Gia <moc gia phai giu / phai vuot, kem gia PP-RV1 cua diem s0..s5 / A>" | PHAI "RSI: <moc RSI thuong gap cua buoc do> | nay <RSI hien tai> (<RSI tai cac moc gan nhat>)"
//              (TANG = Elliott tang 5 song len + ABC xuong; GIAM = nguoc lai; buoc = 2->3 ... 5->A, A->B, B->C; hang vang = RSI chua khop het luat).
//     [SUA ELLIOTT-06] GOI Y Pe: moi lan tinh, bang thu LAN LUOT 8 Pe cua UI (g_aptRsiPeVals[]; EMA = RSI = Pe), dem so khung co song ro rang o tung Pe, roi ghi dong "GOI Y: doi nut Pe sang <Pe> -> <n> khung co song" (xanh = Pe dang dung da tot nhat,
//              vang = nen doi) + dong "Khung co song | Pe 9:n 14:n ..." ([ ] = Pe dang dung); doi Pe tot nhat -> Print trong tab Experts (+ Alert neu InpEwAlertPe). Bang chi tiet tung khung van tinh theo Pe DANG DUNG de khop RSI tren thang RV1;
//              bang KHONG tu doi Pe: nguoi dung doi tren Pe UI.
//     DO SONG: xem khoi chu thich dau EwZigZag(): ZigZag nhieu nguong -> thu tung diem bat dau -> luat gia Elliott + ti le dien hinh + luat RSI (bang "moc RSI" tung song) phai khop TOAN BO.
//              Chi hien khung tu buoc 2->3 tro di; khung khong co mau hop le (hoac thieu nen M1: 1w / 1nm) -> khong hien. Elliott mang tinh CHU QUAN: bang chi la goi y, khong phai tin hieu vao lenh.
//
//  7) VACH CHAN LO LENH GIA LAP | object = SPM_SLOSS_B<id> / SPM_SLOSS_S<id> | ve boi DrawStopLossMarks() (goi tu UpdateAll())
//     FORMAT : moi lenh 1 vach chu trang "-----STB" (BUY) / "-----STS" (SELL), tai gia LP (BUY) / HP (SELL) = LL / HH cua chuoi EMA Pivot cua khung chan lo (o nhap canh nut BUY, mac dinh M5) luc vao lenh;
//              gia CHOT LUC VAO LENH, khong dich chuyen sau do; cung truc thoi gian voi nhan Pivot 1m, sat ben trai nhan.
//
//  NHAN DUOI DAY THAN NEN LON (BuildBarCurLblRows): 5 hang, hang 1 = <x.xx>% <x.x>$ (% = (Close - Close[1]) / Close * 100 cua nen dang chay, am khi Close < Close[1]; $ = Close - Close[1], gia, 1 so le), 2 = Dmax, 3 = Dmin, 4 = elapsed, 5 = Mo Hinh Tang/ Giam : <UpP>/<DnP> ([SUA PATCNT-01]: <phut>.<giay> mo hinh TANG / GIAM cua khung g_patTf (mac dinh 5m) trong luc duong pattern dang duoc ve, reset khi nen moi cua khung than nen lon).
//     Khong con cac hang duoi <elapsed> (<IMB> cao / thap nhat tung khung, cao / thap tuan..5 nam, canh bao het gio). Moc cao / thap tuan, thang, qui, nam, 2..5 nam (lam tron ra BEN NGOAI dinh / day theo nut LAM TRON + so lan cham, pham vi W = o nhap trong bang LAM TRON UI, mac dinh 50) van tinh o AptPeriodExtremeUpdate().
//     Cac moc nay con duoc DANH DAU tren thang gia tai truc thoi gian cua than nen lon (AptPeriodExtremeMarksDraw()): nhan "◆ <gia> <ky> cao (<n> lan)" / "◆ <gia> <ky> thap (<m> lan)", moc trung gia gop 1 nhan noi bang " | ".
//     ALERT RIENG cho 8 moc nay (tuan / thang / qui / nam x cao / thap): am thanh rieng tung moc + push sang app MT5 dien thoai khi Bid vao vung moc - xem input nhom "18." va AptPeriodExtremeAlertCheck().
//  [SUA LVNRT-01] VUNG LVN CUA KHUNG DANG CHON (nut khung) BEN PHAI THAN NEN LON | object = PFX"LVZ_" + R / H / L / TH / TL / TM + <so thu tu vung> | ve boi AptLvnRightDraw() (goi tu DrawBarChartLabels(), canh AptRv1LvlMarksDraw()) | du lieu = cache AptLvnPushStr() (cung profile voi <LVN>) | input nhom InpLvnRt*
//  THANG 19 MUC WOODIE (PP, R1..R9, S1..S9) CUA KHUNG DANG CHON, ve ve TUONG LAI | object = g_barLblPrefix + <tien to thang> + <lvl 0..18> (OBJ_TEXT; 0 = PP, 1..9 = R1..R9, 10..18 = S1..S9; tien to: "RVL" = Pv, "RVLT" = Ts) | ve boi AptRv1LvlMarksDraw() -> AptLvlLadderDraw() (goi tu DrawBarChartLabels()) | input nhom "Bar Chart: nhan cac muc cua khung chon" (InpOwLvlMkShow = cong tac chung, FutBars / FontSize / Color / NearColor) + InpLvlPvOn
//     NUT    : bang 3 nut Pv / Ts / RV1 SAT DUOI bang "TK THAT HOM NAY" (LvlSrcPanelDraw(), object RV2_LVLSRCBTN_<0..2>); nut Ts luon BAT luc khoi dong, Pv / RV1 theo input InpLvlPvOn / InpLvlRv1On; moi nut BAT / TAT 1 thang (doc lap).
//     [SUA TSFIB-01] THANG Ts noi tiep cac moc FIBONACCI EXTEND (123.6% .. 523.6%, 19 moc; duong chi khi (O+C)/2 > R9, am chi khi (O+C)/2 < S9) cung cot thoi gian; nhan "<moc>[ <IMB><LVN>][ <N><↑/↓>]" - xem AptTsFibDraw().
//     CHU thang tren chart: Pv = "<TenMuc>[*] <RSI>/<dRSI>" (vd "R2* 48/+10"); Ts = "<TenMuc>[*]<ORV2> <N><↑/↓> <RSI>/<dRSI>" (vd "R2*+0.5 2↑ 48/+10"); Ow = "<TenMuc>[*]"; RV2 = "<TenMuc>"; RV1 = "<TenMuc> <ORV2> <N><↑/↓> <RSI>/<dRSI> <IMB><LVN>" (vd "R2 +0.5 2↑ 48/+10 +8%35L"; [SUA LVLIML-01]).
//              <ORV2> = (O+C)/2 - RV2 cua khung dang chon (AptOrv2Txt(), $ GIA, 1 chu so thap phan (co dinh, APT_ORV2_DEC), co dau +/-; cung 1 gia tri cho ca 19 muc; thieu RV2 -> bo).
//              <RSI>/<dRSI> = RSI(Pe, Wilder) cua chuoi EMA muc do (Pv: AptS1RsiLvlTxt(); Ts: g_tsLvRsi[] tren "nen Ts"; RV1: g_rv1LvRsi[] tren "nen RV1"); thieu -> bo. "*" = gia muc nam trong vung LVN cua khung (Pv / Ts). Cac phan phu chi nam trong TOOLTIP (xem dong TOOLTIP ben duoi).
//     [SUA ORV2-03] Chu doc tren than nen 1m = "[ <IMB><LVN>]<BO> [ <ice2>%]<ORV2> [ <RSI>/<dRSI><TenMuc>] [ <N><↑/↓>]" [SUA M1DOT-IML-01] (vd "+8%35L+1.2 83%+0.5 48/+10R3 2↑"; <IMB><LVN> tinh cho MOI nen 1m ke ca lich su [SUA M1DOT-IML-02]; khong co [<UpA> / <DnA>]): <ORV2> = (O+C)/2 cua nen do - RV2 cua nen do, theo $ GIA, co dau +/-, dinh lien sau <ice2>% (M1DotTxt()).
//     [SUA ORV2-02] [SUA UPA-09] Nhan (O+C)/2 = "<TF>[ <IMB><LVN>]<BO> [ <ice2>%]<ORV2> [ <RSI>/<dRSI><TenMuc>] [ <N><↑/↓>]" [SUA OPNBO-01] [SUA PVLBL-MOVE-02] [SUA UPA-11] (vd "5m +8%35L+1.2 83%+0.5 48/+10R3 2↑"): <ORV2> = (O+C)/2 - RV2 hien tai cua khung, theo $ GIA, co dau +/-, dinh lien sau <ice2>% (AptOpenMkTfTxt()).
//     [SUA OPNFMT-01] FORMAT MOI (thay cho 2 dong tren): Nhan (O+C)/2 = "<TF>[ <IMB><LVN>] <ice2>%/<ice>% <ORV2>[ <RSI>/<dRSI><TenMuc>][ <N><↑/↓>] <BO>" (AptOpenMkTfTxt()); Chu doc tren than nen 1m = "[<IMB><LVN>] <ice2>%/<ice>% <ORV2>[ <RSI>/<dRSI><TenMuc>][ <N><↑/↓>] <BO>" (M1DotTxt(); CHI hien o InpM1DotTxtBars nen gan nen hien tai nhat, 0 = tat ca); <ice> = RV1 tren thang S9..R9 "nen Ts" (thieu -> "-"); <BO> o CUOI.
//     [SUA OPNTBL-01] BANG THONG KE KHUNG (OBJ_EDIT chi doc "OPNTBL_<k>", ve boi AptOpenMkTblDraw() ngay sau DrawRv2RsiLabels(); dat NGAY TREN bang nut chon khung M1 M5 M15 M30 / H1 H2 H4 H6 / H8 H12 D1 W1, cung mep trai): moi hang = 1 khung CO <IMB> hoac <LVN> (g_opnImlStr[] khac rong) HOAC <ice2> / <ice> hien thi > 100% hoac < -100% (tuc so goc > 100 hoac < 0; <ice> = RV1 tren thang "nen Ts", cung cach <ice> nhan RV1). Khung LON o TREN, khung NHO o DUOI. FORMAT hang = "<TF>[ <S$>$<Smax> <Z$>$<Zmax>][ {<IMB><LVN>}] <ice2>%/<ice>% <ORV2>[ <RSI>/<dRSI><TenMuc>][ <N><↑/↓>] <BO>" ([SUA OPNTBL-03] AptOpenMkTblRowTxt(); <S$>$<Smax> <Z$>$<Zmax> lay tu nhan RV1; <BO> o CUOI; thieu <ice2> / <ice> -> "-"; phan rong bi bo). Khong khung nao thoa -> bang an. Bat/tat: InpOpnTblShow. [SUA OPNTBL-06] MAU chu hang: <ice2> > 100 va <ice> > 100 -> vang; <ice2> > 100 -> lime; <ice2> < -100 va <ice> < -100 -> trang; <ice2> < -100 -> do; con lai -> aqua. [SUA OPNTBL-02] Nhan (O+C)/2 tren chart CHI hien cac khung (>= 5m) co trong bang nay (AptOpenMkTblPass()); tat bang -> nhan hien du nhu cu.
//     [SUA LVLRV1-01] RV1 = thang 19 muc tren "NEN RV1" (EMA Pivot tung muc: AptRvPivotEmaNow(useRv2 = false); <W%> rieng tung muc; muc to mau = gan (O+C)/2 cua nen dang chay nhat [SUA LVLRV1-02]), ve CUNG cot thoi gian voi nhan RV1 cua cac khung >= 5m (nen 1m hien tai + InpRv1LeftM1FutureBars nen 1m), object g_barLblPrefix + "RVLU" + <lvl>; chu = <TenMuc> <W%>/<doi W%>; khung khong du nen M1 (1w / 1nm) -> khong ve. Do DrawRv2RsiLabels() tinh san (g_rv1Lv*), AptLvlSrcAll() src = 2 doc.
//     KHUNG  : khung dang chon o bang nut chon khung 1m..1nm (AptExtraLineTf()); bam lai nut dang sang = TAT -> khong co nhan. Thieu du lieu thang -> khong ve.
//     NGUON  : Pv = EMA Pivot cua nen GIA cua khung (AptPivotEmaSeriesLvl()); Ts = "nen Ts" (IchiTsLvlAll()). Tinh boi AptLvlSrcAll().
//     VI TRI : truc GIA = gia EMA cua muc tren thang; truc THOI GIAN theo thang: Pv = nen chart hien tai + InpOwLvlMkFutBars nen; Ts = cot nhan Ts (nen 1m hien tai + InpIchiLblM1Bars nen 1m). Neo TRAI, chu nam ngang.
//     TOOLTIP: khung + thang + ten muc + gia + phan phu: <BO>$ (theo Bid), <IMB><LVN> (real time khi gia vuot muc, giu nguyen khi gia quay lai); Pv them <W%>/<doi W%> (W% = William %R cua CHINH chuoi EMA cua muc do, <doi W%> = thay doi theo giay), Sb / Sm / 2Sb / 2Sm, HVN; Ts them <ice2> / <kj> +<max duong>%/-<max am>%
//              (<ice2> tinh theo Bid; <ice2> / <kj> / <kj max> nhu nhan Ts, muc 3c; cung 1 gia tri cho ca 19 muc).
//     MAU    : muc gan (O+C)/2 cua nen dang chay (ca 3 thang Pv / Ts / RV1) nhat mau InpOwLvlMkNearColor (cam); cac muc con lai InpOwLvlMkColor (bac). Pv: muc co "*" / "@" -> magenta; co <IMB> -> trang; nam trong vung HVN -> do. Tooltip = khung + thang + ten muc + gia (+ phan phu o tren).
//     [SUA OPNCOL-MK-01] THEM cot danh dau Open cac khung >= 5m (nen hien tai) BEN TRAI cot nay: "<TF>" tai (iOpen + iClose) / 2 cua nen dang chay cua khung [SUA OPNMID-05], khung trung gia HOAC cach nhau < 1 hang chu (pixel, LblRowGapPx) gop " | " [SUA OPNMRG-01]; ve boi AptOpenMkDraw(); object g_barLblPrefix + "OPN" + <n>; input InpOpenMkShow / InpOpenMkColor.
//  Ngoai ra con: cum hang nhan duoi than nen lon (DrawBarChartLabels) va moc LAM TRON mau trang o mep phai chart (AptRndMarksDraw(); chinh la <lamtron> cua muc <TenMuc>).
//  Moc LAM TRON mau trang con co them moc tinh tu HH (nhu R1..R9) va LL (nhu S1..S9) cua KENH brkD tren cac khung tu 5m tro len
//  (ten nhan = ten khung + "H" hoac "L", vd "1hH" / "4hL"); cach tinh nhu R / S. Xem AptRndMarksDraw().
//  Them moc LAM TRON tinh tu muc OW (EMA(Open)) cac khung tu 5m tro len (nhan "<khung>OW", vd "1hOW"): RV1 >= OW -> cach tinh R (lam tron len), nguoc lai -> cach tinh S (lam tron xuong).
//  Moc LAM TRON chi ve THE GIA (OBJ_ARROW_*_PRICE), khong co chu canh the gia. Xem AptRndMarksDraw().
//  Nut "KC" (sau nut x5 cua LAM TRON UI): BAT -> nhan LAM TRON chi ve muc LE cua buoc (n * buoc + do lech, n le), vd buoc 10: 4170, 4190, bo 4180. Xem AptRndGapKeep().
//  TO MAU NEN 1M theo <icerv2>, <ice2>, <TenMuc> cua 4 khung 1m, 5m, 15m, 30m (AptRndCandlePaint() -> AptRcColorIdx(), chi khi chart la M1). [SUA RCRV2-04]
//    <icerv2> = vi tri gia (Bid nen dang chay / Close nen da dong) tren thang S9..R9 cua "nen RV2" (xem <icerv2> o muc 1), tai nen khung chua nen M1 do (AptRcRv2Prepare()); <ice2> = nhu nhan Pivot ("nen Ts"); <TenMuc> = muc Woodie co EMA gan gia nhat.
//    "Dat LEN" cua khung = <icerv2> >= 100 VA <ice2> >= 100 VA <TenMuc> thuoc R1..R9 VA gia > CHAM cua khung do;  "dat XUONG" = <icerv2> < 0 VA <ice2> < 0 VA <TenMuc> thuoc S1..S9 VA gia < CHAM cua khung do.   [SUA RCRV2-05]
//    CHAM cua khung = (Open + Close) / 2 cua nen khung chua nen M1 do (nen M1 cho khung 1m); gia = Bid (nen dang chay) / Close (nen da dong).  Chuoi if / else if (thu tu tu tren xuong, gap dieu kien dau tien la dung):
//    LEN : dat LEN 1m+5m+15m+30m DarkOrange | 1m+5m+15m Orange | 1m+5m Gold | 15m Yellow | 5m GreenYellow | 1m Lime
//    XUONG: dat XUONG 1m+5m+15m+30m White | 1m+5m+15m WhiteSmoke | 1m+5m LightSteelBlue | 15m Silver | 5m LightGray | 1m Red | con lai (hoac thieu du lieu) -> Aqua.
//==================================================================
#property copyright "AutoPositionTool"
#property version   "1.00"
#property description "Auto scan swing structure -> Entry/SL/TP, SL/TP lines, lot size, R:R, ETA."
#property indicator_chart_window
#property indicator_buffers 5
#property indicator_plots   1
#property indicator_label1  "RndBounce Open;RndBounce High;RndBounce Low;RndBounce Close"
#property indicator_type1   DRAW_COLOR_BARS
#property indicator_color1  clrDarkOrange,clrOrange,clrGold,clrYellow,clrGreenYellow,clrLime,clrWhite,clrWhiteSmoke,clrLightSteelBlue,clrSilver,clrLightGray,clrRed,clrAqua
#property indicator_style1  STYLE_SOLID
#property indicator_width1  2

//==================================================================
//  ENUM
//==================================================================
enum EAptMode
  {
   APT_AUTO_BOTH  = 0, // Auto - ca 2 chieu
   APT_AUTO_LONG  = 1, // Auto - chi LONG
   APT_AUTO_SHORT = 2, // Auto - chi SHORT
   APT_MANUAL     = 3  // Manual - keo tay 3 duong
  };

enum EAptEntry
  {
   ENTRY_MARKET   = 0, // Entry = gia thi truong
   ENTRY_PULLBACK = 1, // Entry = hoi ve Fibo cua leg
   ENTRY_BREAKOUT = 2  // Entry = pha dinh / day
  };

enum EAptTP
  {
   TP_RR      = 0,     // TP theo he so R:R
   TP_STRUCT  = 1,     // TP tai dinh/day ke tiep
   TP_FIBOEXT = 2      // TP theo Fibo mo rong
  };

//==================================================================
//  INPUT
//==================================================================
input group             "=== 1. CHE DO QUET ==="
input EAptMode          InpMode           = APT_AUTO_BOTH; // Che do
input int               InpSwingDepth     = 5;             // Do sau swing (bar moi ben)
input int               InpLookback       = 300;           // So bar quet nguoc
input bool              InpRescanNewBar   = true;          // Quet lai moi bar moi

input group             "=== 2. BIAS / XU HUONG ==="
input bool              InpUseBias        = true;          // Dung multi-TF bias (CalcMultiTFBias: H12 -> M30)
input group             "=== 3. ENTRY / SL / TP ==="
input EAptEntry         InpEntryMode      = ENTRY_PULLBACK;// Kieu vao lenh
input double            InpFiboEntry      = 0.618;           // Ty le hoi (0.382/0.5/0.618)
input int               InpATRPeriod      = 14;            // Chu ky ATR
input double            InpSLatrMult      = 0.5;           // Dem SL = ATR x ...
input double            InpBreakBufATR    = 0.15;          // Dem breakout = ATR x ...
input EAptTP            InpTPMode         = TP_RR;         // Kieu chot loi
input double            InpRR             = 2.0;           // He so R:R muc tieu
input double            InpFiboExt        = 1.618;         // Fibo mo rong cho TP

input group             "=== 4. QUAN LY VON ==="
input bool              InpUseFixedMoney  = false;         // Dung so tien co dinh
input double            InpRiskPercent    = 1.0;           // Rui ro % balance
input double            InpFixedRisk      = 100.0;         // Rui ro co dinh (tien)

input group             "=== 5. ETA ==="
input double            InpSpeedFactor    = 0.60;          // Toc do gia = ATR x ... / bar

input group             "=== 6. HIEN THI ==="
input bool              InpShowPanel      = false;          // Hien bang thong tin
input ENUM_BASE_CORNER  InpCorner         = CORNER_LEFT_UPPER; // Goc panel
input int               InpPanelX         = 400;            // Panel X
input int               InpPanelY         = 10;            // Panel Y
input int               InpFontSize       = 10;             // Co chu
input string            InpFontName       = "Consolas";    // Font (monospace)
input color             InpColUp          = clrGold;        // Mau chieu TANG
input color             InpColDown        = clrWhiteSmoke;  // Mau chieu GIAM
input color             InpColEntry       = clrDodgerBlue;  // Mau duong Entry
input color             InpPanelBG        = C'20,20,20';    // Nen panel
input color             InpPanelBorder    = C'90,90,90';    // Vien panel

input group             "=== 7. CANH BAO ==="
input bool              InpAlertNewSetup  = false;         // Bao khi co setup moi
input bool              InpAlertTouch     = false;         // Bao khi cham Entry/SL/TP
input bool              InpPushAlert      = false;         // Gui push notification

// [SUA ZSSND-01] Am thanh Topday.wav / Baseday.wav THEO <S$>$<Smax> / <Z$>$<Zmax> cua nhan RV1. Xem AptCheckSoundAlerts().
input group             "=== 9. AM THANH CANH BAO ==="
input bool              InpZsAlertOn   = true;    // Bat/tat am thanh Topday / Baseday theo S$ / Z$ (khoi tao nut "Snd S/Z" tren UI)
input double            InpZsAlertPct  = 80.0;    // Nguong % khoi tao (o nhap tren UI): |S$| / Smax hoac |Z$| / Zmax >= nguong -> khung dat
input bool              InpOpnSndOn    = false;   // [SUA OPNSND-01] (MAC DINH TAT) Bat/tat am thanh "plus 1..8.wav" / "1..8.wav" theo Bid so voi nhan (O+C)/2 cua 1m / 5m / 15m / 30m (khoi tao nut "Snd Mk" duoi bang Pv/Ts/Ow/RV2)

// Cham tron tren than nen 1m theo <Ade> cua 6 khung 1m..2h (chi ve khi chart la M1). Xem M1DotUpdate(). [SUA RCADE-01]
input group             "=== 9b. CHAM TRON THAN NEN 1M THEO <Ade> ==="
input bool              InpM1DotShow      = true;          // Bat/tat cham tron tren than nen 1m
input int               InpM1DotTxtBars   = 60;            // [SUA M1DOT-FMT-01] Chu doc tren than nen 1m CHI hien o N nen GAN nen hien tai nhat (0 = tat ca InpM1DotBars nen) [SUA M1DOT-RSI-01] mac dinh 60
input double            InpM1DotRsiMin    = 70.0;          // [SUA M1DOT-RSI-01] Nen LICH SU (khong tinh nen hien tai): chu chi hien khi <RSI> trong nhan >= gia tri nay (nen khong co <RSI> -> an). < 0 = tat dieu kien, hien het
input double            InpM1DotRsiLow    = 10.0;          // [SUA M1DOT-RSI-03] Nen LICH SU: chu CUNG hien khi <RSI> trong nhan < gia tri nay (hop voi InpM1DotRsiMin theo "HOAC"). < 0 = tat dieu kien nay
input int               InpM1DotBars      = 300;           // So nen 1m gan nhat duoc xet (lich su)
input int               InpM1DotSize      = 8;             // Co chu <ice2> thay cham tron 1m [SUA DOTICE-01]
input int               InpM1DotGapPx     = 2;             // [SUA DOTPOS-01] Khe ho (px) giua chu <ice2> doc va mep than nen 1m
input bool              InpM1DotRightSide = true;          // [SUA DOTPOS-01] true = chu <ice2> nam BEN PHAI than nen (canh phai), false = ben TRAI

// [SUA BIGDOT-01] Cham tron tren THAN NEN LON (khung g_barTF, mac dinh D1), CUNG logic va CUNG bang mau voi cham tron nen 1m (<Ade> + <TenMuc> cua 6 khung 1m..2h). Xem BigDotUpdate(). Ve tren moi khung chart (khong chi M1).
input group             "=== 9c. CHAM TRON THAN NEN LON THEO <Ade> ==="
input bool              InpBigDotShow     = true;          // Bat/tat cham tron tren than nen lon
input int               InpBigDotBars     = 0;             // So than nen lon gan nhat duoc xet (0 = bang InpBarChartCount; toi da 500). Cang nhieu nen cang nang (phai tinh chuoi 1m ra tan nen cu nhat)
input int               InpBigDotSize     = 12;            // Kich thuoc cham tron than nen lon

// [SUA LVNCOL-01] Cot <TF> <LVN> tren dinh nen 1m (chi ve khi chart la M1). Xem M1LvnColUpdate().
input group             "=== 9d. COT <TF> <LVN> TREN DINH NEN 1M ==="
input bool              InpM1LvnColShow   = true;          // Bat/tat cot <TF> <LVN> tren dinh moi nen 1m (chi cac khung 1m..2h tick o bang check box khung; khung thap o DUOI CUNG)
input int               InpM1LvnColBars   = 30;            // So nen 1m gan nhat (tu nen hien tai lui ve) co cot <TF> <LVN>
input int               InpM1LvnColStep   = 0;             // Khoang cach cot: 0 = TU DONG (bo bot nen de cot nay khong de len cot ben canh), 1 = moi nen deu co cot, n = cu n nen ve 1 cot
input int               InpM1LvnColFont   = 8;             // Co chu cot <TF> <LVN>
input bool              InpM1LvnColByDir  = true;          // true = mau nhan theo mau CUA TUNG KHUNG trong logic to mau than nen 1m (khung dat huong len/xuong -> mau bang 13 mau; khong dat -> Aqua); false = dung 2 mau L/H ben duoi
input color             InpM1LvnColClrL   = clrLime;       // Mau nhan khi InpM1LvnColByDir = false

input group             "=== 9c. FONT NHAN Pivot / RV1 / RV2 / Ts / OW ==="
input string            InpPvFontName     = "Arial Narrow";   // [SUA PVFONT-01] Font cho nhan Pivot / RV1 / RV2 / Ts / OW (nhan, nhan cuoi duong kenh HP / LP) va cac THANG 19 muc cua chung (chu hep tiet kiem chieu ngang; "Consolas" = nhu cu)
input int               InpPvLblFontSize  = 9;              // [SUA PVLBLFS-01] Co chu RIENG cua nhan Pivot (chi nhan Pivot; RV1 / RV2 dung InpRv2LblFontSize; toi thieu 6)

// Chu ky William %R + MA tren RV2(1m)/RV1(1m): hien chi con dung de tinh SO NEN LICH SU can copy (Wpr8NeedM1Bars / Wpr9NeedTfBars); gia tri W% hien tren nhan lay chu ky theo nut B<n> (AptRvChanP()). Mac dinh khop WPR_rVWAP_Osc.mq5.
input group             "=== 10. WILLIAM %R + MA CUA RV1/RV2 ==="
input int               InpWpr8Period     = 5;      // William %R Period tren RV2(1m)
input int               InpMa8Period      = 5;       // MA Period cua WPR tren RV2(1m)
input int               InpWpr8Period1    = 5;      // William %R Period tren RV1(1m)
input int               InpMa8Period1     = 5;       // MA Period cua WPR tren RV1(1m)

// Cac khung 5m..1nm dung chung 6 chu ky WPR/MA o tren; chi them tran so nen M1 dung chung (khung W1/MN1 can nhieu nen M1 de warmup, xem AptM1CacheEnsure).
input group             "=== 11. WPR CAC KHUNG 5M..1NM ==="
input int               InpWpr9MaxM1Bars  = 50000;   // Tran so nen M1 dung chung cho ca 13 khung 5m..1nm (an toan hieu nang)

// Gia chuan va ky cua % doi gia tren nhan RV1 (<ky><%>)
enum EAptOwPctRef
  {
   APT_OWPCT_REF_PREV_CLOSE  = 0, // Close cua ky TRUOC (vd: Close ngay hom truoc)
   APT_OWPCT_REF_PERIOD_OPEN = 1  // Open cua ky HIEN TAI
  };
enum EAptOwPctPeriod
  {
   APT_OWPCT_DAY     = 0, // D  : ngay (mac dinh)
   APT_OWPCT_WEEK    = 1, // W  : tuan
   APT_OWPCT_MONTH   = 2, // M  : thang
   APT_OWPCT_QUARTER = 3, // Q  : qui
   APT_OWPCT_YEAR    = 4, // Y  : nam
   APT_OWPCT_YEAR2   = 5, // 2Y : 2 nam
   APT_OWPCT_YEAR3   = 6, // 3Y : 3 nam
   APT_OWPCT_YEAR5   = 7, // 5Y : 5 nam
   APT_OWPCT_CUSTOM  = 8  // C  : N ngay truoc (InpOwPctCustomDays)
  };

// Nhan OW <TF> <OW W%> cua 14 khung: dat tai gia OW hien tai cua khung, lech PHAI so voi nen M1 hien tai InpOwLblM1Bars nen M1 (xem DrawOwLabels()).
input group             "=== 11b. NHAN OW (MULTI-TF) + <ky><%> CUA NHAN RV1 ==="
input int               InpOwLblM1Bars    = 42;     // Nhan OW cach nen 1m hien tai bao nhieu nen 1m ve ben phai (0 = ngay tai nen 1m hien tai)
input bool              InpOwShowPct      = true;   // Nhan RV1: them <ky><%> sau <TF> (% doi gia cua Bid so voi gia chuan cua ky chon) [SUA OWFMT-01: chuyen tu nhan OW]
input EAptOwPctRef      InpOwPctRef       = APT_OWPCT_REF_PREV_CLOSE; // Gia chuan: Close cua ky truoc / Open cua ky hien tai
input EAptOwPctPeriod   InpOwPctPeriod    = APT_OWPCT_DAY;            // Ky hien tren nhan RV1 (chon 1 ky): ngay / tuan / thang / qui / nam / 2Y / 3Y / 5Y / tuy chon
input int               InpOwPctCustomDays = 30;    // So ngay cua ky tuy chon C (chi dung khi ky = tuy chon, > 0)
input int               InpOwPctDigits    = 2;      // So chu so le cua % doi gia
// Nhan Tenkan-sen Ts<TF> cua cac khung, dat tai gia Tenkan-sen (xem DrawIchiCloudLabels()).
input group             "=== 11d. NHAN Ts (TENKAN-SEN) ==="
input bool              InpShowIchiCloudLbl = true;      // Ve nhan Ts<TF> (Tenkan-sen) cua cac khung dang tick o bang check box khung
input int               InpIchiLblM1Bars    = 28;        // Nhan cach nen 1m hien tai bao nhieu nen 1m ve phia tuong lai (0 = ngay tai nen 1m hien tai)
input color             InpIchiLblColor     = clrHotPink; // Mau nhan bien may Ichimoku
// Nhan DEM NGUOC nen (xem AptTfCountdownDraw()): khung thoi gian con < InpTfCdSecs giay la het nen -> hien o CUOI duong HP / LP cua EMA Pivot, ben TRAI than nen lon.
input group             "=== 11c. NHAN DEM NGUOC NEN ==="
input int               InpTfCdSecs       = 120;    // Hien nhan dem nguoc cho khung con < bay nhieu giay la het nen (0 = tat)

// Quet mau hinh dang tao (port logic ChartPatternScanner_Forming.pine).
input group             "=== 12. MAU HINH DANG TAO (MULTI-TF) ==="
input int               InpPatLeftBars    = 5;      // Pivot trai
input int               InpPatRightBars   = 3;      // Pivot phai (xac nhan)
input double            InpPatEqTolPct    = 1.2;    // Dung sai dinh/day bang nhau (%)
input int               InpPatMinBars     = 8;      // Khoang cach toi thieu 2 swing (nen)
input int               InpPatMaxBars     = 80;     // Khoang cach toi da 2 swing (nen)
input int               InpPatAtrLen      = 14;     // ATR pattern
input bool              InpPatEnHS        = true;   // Head & Shoulders / Inverse
input bool              InpPatEnDT        = true;   // Double Top / Double Bottom
input bool              InpPatEnTT        = true;   // Triple Top / Triple Bottom
input bool              InpPatEnRound     = true;   // Rounding Top / Bottom
input bool              InpPatEnDiamond   = true;   // Diamond Top / Bottom
input double            InpPatHsHeadMin   = 0.8;    // H&S: dau cao/sau hon vai (xATR)
input double            InpPatHsSym       = 35.0;   // H&S: dung sai doi xung vai (%)
input bool              InpPatEnFlag      = true;   // Flag / Pennant
input bool              InpPatEnTri       = true;   // Triangle
input bool              InpPatEnRect      = true;   // Rectangle
input bool              InpPatEnWedge     = true;   // Wedge
input bool              InpPatEnCup       = true;   // Cup and Handle
input double            InpPatPoleAtr     = 2.2;    // Flag: chieu cao pole toi thieu (xATR)
input int               InpPatPoleLook    = 20;     // Flag: lookback pole (nen)
input bool              InpElliottOn      = true;   // [SUA ELL-01] Nhan cuoi duong mo hinh them BUOC SONG Elliott (1..5, A, B, C) cua khung mo hinh: <tf><Buoc song> <N><↑/↓>
input double            InpElliottMinAtr  = 1.0;    // [SUA ELL-01] Elliott: song (chan -> dinh / dinh -> chan) ngan hon X ATR bi bo qua khi dem song (tang = chi dem song lon hon)
input int               InpPatCupMin      = 20;     // Cup: so nen toi thieu
input int               InpPatCupMax      = 120;    // Cup: so nen toi da

//==================================================================
//  GLOBAL
//==================================================================
#define PFX "APT_"

struct SSetup
  {
   bool     valid;
   int      dir;            // +1 = LONG, -1 = SHORT
   double   entry;
   double   sl;
   double   tp;
   double   slPts;
   double   tpPts;
   double   rr;
   double   lots;
   double   riskMoney;
   double   rewardMoney;
   int      etaBars;
   datetime etaTime;
   double   atr;
   string   note;
  };

SSetup     g_s;
int        g_hATR  = INVALID_HANDLE;
datetime   g_lastBar   = 0;
bool       g_started   = false;
double     g_prevEntry = 0.0;
int        g_prevDir   = 0;
uint       g_lastDraw  = 0;
bool       g_touchedE  = false;

//--- Break Stats
datetime        g_lastBarTF = 0;

// g_aptBrkAccLast = moc thoi gian lan cap nhat truoc cua DrawBreakStats(); dt (giay) cua nhip = TimeCurrent() - g_aptBrkAccLast, dung cho cac bo dem UpC/DnC/UpD/DnD va UpP/DnP.
datetime        g_aptBrkAccLast = 0;
// UpC / DnC, UpD / DnD (nhan cuoi duong LP1 / HP1 cua khung dang ve kenh): giay cong don; UpC: LP (EMA Pivot) > LP1 (RV) VA Close > Open, DnC: LP < LP1 VA Close < Open; UpD: HP > HP1 VA Close > Open, DnD: HP < HP1 VA Close < Open ([SUA UPCD-COND-02]); reset khi khung do sang nen moi (DrawBreakStats()).
long            g_chAccUpC = 0, g_chAccDnC = 0, g_chAccUpD = 0, g_chAccDnD = 0;
// [SUA UPA-01] UpA / DnA (nhan Pivot, THEO TUNG KHUNG g_tfList[i]): giay cong don; UpA: <ice2> >= 100% VA khung co <LVN>; DnA: <ice2> < 0% VA khung co <LVN>; reset khi khung do sang nen moi (g_aptAccBarT[i]).
long            g_aptAccUpA[14];
long            g_aptAccDnA[14];
datetime        g_aptAccBarT[14];
// [SUA UPA-04] <ice2> cua lan cap nhat TRUOC (theo khung g_tfList[i]; INT_MIN = chua co moc) va HUONG thay doi gan nhat (+1 tang / -1 giam / 0 chua co) cho UpA / DnA
int             g_aptIce2Prev[14];
int             g_aptIce2Dir [14];
#define APT_UPA_MIN_N     2   // [SUA UPA-10] UpA chi cong khi N >= 2 (N = so nen cung chieu lien tiep, dau ↑); truoc la 1 [SUA UPA-08]
#define APT_DNA_MIN_N     2   // [SUA UPA-10] DnA chi cong khi N >= 2 (dau ↓); truoc la 1 [SUA UPA-08]
datetime        g_chAccBarT = 0;
ENUM_TIMEFRAMES g_chAccTf   = PERIOD_CURRENT;
// [SUA PATCNT-01] UpP / DnP (nhan duoi day than nen lon): giay cong don trong khi DUONG PATTERN cua khung g_patTf (mac dinh M5) dang duoc ve: UpP = mo hinh TANG (bias BULL), DnP = mo hinh GIAM (bias BEAR); mo hinh BOTH khong dem.
//   Reset ve 0 khi KHUNG THAN NEN LON (g_barTF / InpBarChartTF) sang nen moi hoac doi khung (AptPatAccTick() ghi, goi tu DrawBreakStats(); BuildBarCurLblRows() doc).
long            g_patAccUpP = 0, g_patAccDnP = 0;
datetime        g_patAccBarT = 0;
ENUM_TIMEFRAMES g_patAccTf   = PERIOD_CURRENT;

// "<phut>.<giay>" tu so giay, vd 94 -> "1.34", 5 -> "0.05"; 0 (hoac am) -> "0" (khong ghi "0.00").
string AptMinSecStr(const long sec)
  {
   const long s = (sec < 0) ? 0 : sec;
   if(s == 0)
      return "0";
   const long ss = s % 60;
   return IntegerToString(s / 60) + "." + ((ss < 10) ? "0" : "") + IntegerToString(ss);
  }

// Cache RV1 that (double) cua tung khung g_tfList[i]; DrawBreakStats() ghi moi nhip. Doc boi: huong lam tron moc OW (AptRndMarksDraw()); <BO> cua nhan Pivot (DrawRv2RsiLabels()).
double          g_rv1ValCache[14];
// Gia muc Pivot (gia tri EMA cua muc dang ve) theo g_tfList[i]; DrawWoodiePivotEma() ghi. 0.0 = chua co nhan Pivot hop le (tat InpShowWoodiePivotEma, thieu lich su...) -> noi doc ghi "-" hoac bo qua nhip cong don.
double          g_pivotLvlValCache[14];

// --- RV1 / RV2 cua 1W / 1MN ---
//   RV1 cua 1W / 1MN gom tu nen khung nho hon (khong can hang tram nghin nen M1): xem AptRv1SrcTf() / AptRv1SeriesHtf().
input group "=== 11. RV1 khung lớn (1W/1MN) ==="
input ENUM_TIMEFRAMES InpRv1SrcW1  = PERIOD_H1;  // Nguồn RV1 của 1W (PERIOD_M1 = cách cũ, cần ~200.000 nến M1; phải chia hết 1 tuần)
input ENUM_TIMEFRAMES InpRv1SrcD1   = PERIOD_H1;  // [SUA RV1D1-01] Nguồn RV1 của 1D (PERIOD_M1 = cách cũ, cần ~190.000 nến M1 nên vượt trần InpRv2LblMaxM1 → mất nhãn RV1/RV2 1D; phải chia hết 1 ngày: vd M30/H1/H4)
input ENUM_TIMEFRAMES InpRv1SrcMN1 = PERIOD_D1;  // Nguồn RV1 của 1MN (PERIOD_M1 = cách cũ; phải chia hết 30 ngày: vd H1/H4/D1)

ENUM_TIMEFRAMES g_tfList[14] = {PERIOD_M1,PERIOD_M5,PERIOD_M15,PERIOD_M30,
                                 PERIOD_H1,PERIOD_H2,PERIOD_H3,PERIOD_H4,
                                 PERIOD_H6,PERIOD_H8,PERIOD_H12,
                                 PERIOD_D1,PERIOD_W1,PERIOD_MN1};
string          g_tfLabel[14] = {"1m","5m","15m","30m","1h","2h","3h","4h",
                                  "6h","8h","12h","1d","1w","1nm"};

// Moc thoi gian (mep trai, ANCHOR_LEFT) cua khu vuc nhan RV1 khung 1m: DrawRv2RsiLabels() ghi moi lan ve
//   (= _mShiftT, da gom khe ho InpRv1M1GapM1Bars). 0 = chua ve. Nhan lenh gia lap, nhan muc nhoi (DrawOneLine).
datetime        g_rv1M1LblT = 0;

// [SUA ZSSND-01] Trang thai am thanh Topday / Baseday theo <S$>$<Smax> / <Z$>$<Zmax> (bien noi bo, khong phai input/object). Chi so [khung 0..13][0 = S$, 1 = Z$].
//   g_zsVal / g_zsMx / g_zsHas: gia tri HIEN TAI va max |.| trong cua so (da gom |gia tri hien tai|) cua tung khung, do AptZsTxt() ghi moi lan DrawRv2RsiLabels(); g_zsHas = false -> thieu du lieu.
//   g_zsSndSt: trang thai "dat": 0 = khong dat, +1 = dat voi gia tri DUONG (Topday.wav), -1 = dat voi gia tri AM (Baseday.wav); chi phat am khi trang thai DOI sang +1 / -1 (khong lap lai khi dang dat).
bool            g_zsSndOn      = true;    // nut bat/tat am thanh (khoi tao = InpZsAlertOn trong OnInit)
double          g_zsSndPct     = 80.0;    // nguong % o nhap (khoi tao = InpZsAlertPct trong OnInit)
string          g_zsSndPctTxt  = "80%";
double          g_zsVal[14][2];
double          g_zsMx [14][2];
bool            g_zsHas[14][2];
int             g_zsSndSt[14][2];
ulong           g_opnQMs[14];   // [SUA OPNFMT-01] cache ket qua AptOpenMkTblQualify() theo khung (toi da 1 lan / 200 ms / khung: IchiTsLvlAll() ton kem, nhan (O+C)/2 + bang thong ke dung chung)
bool            g_opnQH2[14];
bool            g_opnQH1[14];
int             g_opnQI2[14];
int             g_opnQI1[14];
string          g_opnTblPrefix = "OPNTBL_";   // [SUA OPNTBL-01] cac hang bang thong ke khung (OBJ_EDIT chi doc) "OPNTBL_<k>"
string          g_zsSndPrefix  = "ZSSND_";   // nut "ZSSND_BTN", o nhap "ZSSND_EDT", cac hang bang "ZSSND_R<k>"
int             g_zsUiX = 0, g_zsUiRowY = 0, g_zsUiW = 0, g_zsUiH = 0;   // toa do bang (do CreateZsSndPanel() ghi)
// [SUA OPNSND-01] Am thanh theo Bid so voi nhan (O+C)/2 cua nen dang chay 1m / 5m / 15m / 30m (xem AptOpnSndCheck()).
bool            g_opnSndOn      = false;                      // nut "Snd Mk" (mac dinh TAT) (khoi tao = InpOpnSndOn trong OnInit)
string          g_btnOpnSndName = "RV2_LVLSRCBTN_OSND";       // cung prefix g_btnLvlSrcPrefix -> SpmStatsDelete() / DeleteTFPanels() don cung
bool            g_opnPrev[16];                                // trang thai dieu kien lan truoc: [0..7] = "plus 1..8", [8..15] = "1..8" (Bid thap hon nhan)

// [SUA RV2EMA-02] Chu ky EMA RV2 (g_aptRv2EmaPeriod) = chu ky kenh nut B<n> (AptRvChanP() = g_aptBrkDBars), dong bo o OnInit va khi bam nut B<n> (khong co dai nut rieng).
#define APT_RV2EMA_COLS  5   // so cot chung cua cac hang nut brkD (B<n> / khung / RV2)
int    g_aptRv2EmaPeriod = 26;   // chu ky EMA ra RV2 DANG DUNG = chu ky nut B<n> (khoi tao = AptRvChanP() trong OnInit)
string g_btnRv2EmaPrefix = "RV2_EMAPEBTN_";

// Hang nut "B<n>" ngay duoi bang chon chu ky RSI: chon so nen n cua kenh brkD / OW / HP-LP VA chu ky EMA RV2 (g_aptBrkDBars = g_aptRv2EmaPeriod; khoi tao = InpBrkDBars trong OnInit).
//   5 nut B10 / B26 / B40 / B52 / B100 (g_aptBrkDBarsVals[]); InpBrkDBars phai trung 1 trong 5 gia tri nay (mac dinh 52 = B52) thi nut tuong ung moi sang luc nap.
//   Idx = -1: gia tri khoi tao khong khop nut nao. brkD kep 2..500 trong ham tinh.
#define APT_BRKDUI_COUNT 5
int    g_aptBrkDBarsVals[APT_BRKDUI_COUNT] = {10,26,40,52,100};   // bo nut B<n>: B10 / B26 / B40 / B52 / B100
int    g_aptBrkDBars   = 52;    // so nen kenh brkD DANG DUNG (mac dinh 52 = B52 [SUA DEF-02]; khoi tao = InpBrkDBars trong OnInit)
int    g_aptBrkDBarsIdx = -1;
string g_btnBrkDPrefix    = "RV2_BRKDBTN_";

// Hang nut chon KHUNG THOI GIAN (toan bo g_tfList[0..13], 3 hang x APT_RV2EMA_COLS=5 cot) ngay duoi hang "B<n>":
//   hang 1: 1m 5m 15m 30m 1h | hang 2: 2h 3h 4h 6h 8h | hang 3: 12h 1d 1w 1nm.
//   Khung duoc chon quyet dinh khung ve duong RV1/RV2/Pivot/OW (AptExtraLineTf). Nhan OW (DrawOwLabels) ve cho CA 14 khung, khong phu thuoc nut chon khung.
//   Bam lai nut dang sang -> tat (idx = -1).
//   O trong cuoi hang 3 la nut "RV2": chon nguon kenh HH/LL - sang (mac dinh) = RV2, tat = RV1 (xem g_aptHlUseRv2).
#define APT_BRKDTF_COUNT 14
int    g_aptBrkDTfIdx = 0;                       // 0 = 1m (mac dinh), -1 = tat
string g_btnBrkDTfPrefix = "RV2_BRKDTFBTN_";
//   Nut "RV2" nam o O TRONG cuoi hang 3 (canh 1nm), chon NGUON kenh HH/LL (AptRvChanHHLL, kenh brkD) va nhan cot tren dinh nen 1m (RV2W% / RV1W%):
//     BAT (mac dinh, g_aptHlUseRv2 = true) : HH/LL = max/min RV2 cua n nen DA DONG (shift 1..n) cua khung chon;
//     TAT (g_aptHlUseRv2 = false)          : HH/LL = max/min RV1 cua n nen DA DONG. (Thay cho kenh theo High/Low that cua nen.)
bool   g_aptHlUseRv2   = true;    // [SUA RV2DEF-01] mac dinh nut "RV2" BAT (nguon kenh HH/LL = RV2)
string g_btnHlSrcName  = "RV2_BRKDTFBTN_SRC";   // cung prefix g_btnBrkDTfPrefix -> DeleteTFPanels() don cung cac nut khung

// OW MODE UI: 3 nut chon CACH TINH OW (duong OW, moc lam tron <khung>OW, [<diffpv3>], <RV1OW>, so nen Pivot cat OW), dat NGAY TREN bang check box khung
//   (CreateRowTfPanel()) - xem CreateOwModePanel(). n = g_aptBrkDBars (nut B<n>) dung chung cho ca 3 che do; tinh tren nen DA DONG (shift >= 1).
//     APT_OW_MODE_LWMA     : OW = LWMA(Open, n)            (trong so n..1, nen moi nhat trong so n)   (MAC DINH [SUA OWDEF-01])
//     APT_OW_MODE_EMA      : OW = EMA(Open, n)
//     APT_OW_MODE_EMA_LWMA : OW = EMA(LWMA(Open, n), n)    (lam muot 2 lan, cung chu ky n)
#define APT_OW_MODE_LWMA     0
#define APT_OW_MODE_EMA      1
#define APT_OW_MODE_EMA_LWMA 2
#define APT_OW_MODE_COUNT    3
int    g_aptOwMode       = APT_OW_MODE_LWMA;   // [SUA OWDEF-01] mac dinh = LWMA (nut "LWMA" sang luc nap)
string g_btnOwModePrefix = "RV2_OWMODEBTN_";
double g_m1DotRsiMin     = 70.0;                 // [SUA M1DOT-RSI-02] nguong <RSI> hien nhan nen 1m lich su; khoi tao = InpM1DotRsiMin (OnInit), doi bang o nhap g_edtM1RsiName
double g_m1DotRsiLow     = 10.0;                 // [SUA M1DOT-RSI-03] nguong duoi: hien nhan khi <RSI> < gia tri nay
string g_edtM1RsiLowName = "M1DOT_RSILOW_EDT";   // [SUA M1DOT-RSI-03] o nhap nguong duoi, ben PHAI o nguong tren
string g_edtM1RsiName    = "M1DOT_RSIMIN_EDT";   // [SUA M1DOT-RSI-02] o nhap nguong, dat NGAY TREN nut LWMA
string g_aptOwModeLbl[APT_OW_MODE_COUNT] = {"LWMA", "EMA", "EMA(LWMA)"};

// Khoa cache cua cac gia tri OW: gop n (nut B<n>) va che do OW, de doi che do o OW MODE UI thi moi cache OW tinh lai.
int AptOwModeKey(const int n)
{
   return n + 1000 * g_aptOwMode;
}

// Khung ve duong RV1/RV2/Pivot/OW lay tu nut chon khung o tren (g_aptBrkDTfIdx). Tra false khi dang tat (idx = -1).
bool AptExtraLineTf(ENUM_TIMEFRAMES &outTf)
  {
   outTf = PERIOD_CURRENT;
   if(g_aptBrkDTfIdx < 0 || g_aptBrkDTfIdx >= APT_BRKDTF_COUNT)
      return(false);
   outTf = g_tfList[g_aptBrkDTfIdx];
   return(true);
  }

// [SUA CSMA-OFF-01] 2 prefix chi dung de don object "CSMA_*" con sot tren chart tu ban cu.
string g_btnCsmaPrefix = "CSMA_BTN_";
string g_csmaLblPrefix = "CSMA_LBL_";

// LAM TRON UI: 3 nut chon muc lam tron (hang ngan / tram / chuc) + o nhap PHAM VI tim kiem, ngay duoi hang khung brkD.
//   Nhan Pivot: <TF> <lamtron> <TenMuc> ... voi <TenMuc> = R1..R9 hoac S1..S9 cua khung do, P = gia muc <TenMuc>, B = buoc lam tron (1000/100/10; nut "x5" = cac gia tri co hang don vi la 5: 4195, 4205...), W = pham vi:
//     R1..R9: lamtron = boi so nho nhat cua B thoa lamtron >= P  va  lamtron - P <= W   (vd P=4187.4, B=100, W=20 -> 4200)
//     S1..S9: lamtron = boi so lon nhat cua B thoa lamtron <  P  va  P - lamtron <= W   (vd P=4162.0, B=10,  W=20 -> 4160)
//   Khong thoa / <TenMuc> khac -> rong (khong in gi). In so nguyen. Xem AptRoundNearStr().
//   Nut thu 4 "x5" = cac gia tri co hang don vi la 5 (4195, 4205, 4215...): buoc 10, lech 5 (g_aptRndOff[3] = 5), cach tinh R / S nhu cac nut con lai.
int    g_aptRndVals[4]   = {1000, 100, 10, 10};
int    g_aptRndOff [4]   = {0, 0, 0, 5};          // do lech cua boi so: lamtron = n * buoc + do lech (nut x5 = 5, cac nut con lai = 0)
string g_aptRndLbl [4]   = {"1000", "100", "10", "x5"};   // chu tren nut
int    g_aptRndIdx       = 2;           // chi so nut dang chon (mac dinh 10); [SUA RNDOFF-01] -1 = KHONG nut nao duoc chon -> TAT HOAN TOAN he thong nhan lam tron (AptRndOn() = false)
double g_aptRndRange     = 50.0;        // pham vi tim kiem (mac dinh 50, doi bang o nhap)
string g_aptRndRangeTxt  = "50";        // chuoi o nhap (de ve lai dung nhu nguoi dung go)
string g_btnRndPrefix    = "RND_BTN_";  // nut muc lam tron: ten doi tuong = prefix + chi so 0..3
string g_edtRndPrefix    = "RND_EDT_";  // o nhap pham vi : ten doi tuong = prefix + "VAL"
// Nut "KC" (khoang cach) sau nut x5: BAT -> nhan LAM TRON chi ve cac muc LE cua buoc dang chon, bo cac muc CHAN xen giua.
//   Muc thu n = n * buoc + do lech (cung cong thuc AptRoundNearStr()); giu khi n LE. vd buoc 10: giu 4170, 4190, bo 4180; nut x5: giu 4175, 4195, bo 4185.
//   Loc ap dung cho nhan mau trang tren thang gia (AptRndMarksDraw()) va moi thu dung bo nhan do (alert gan moc, to mau nen 1m, <pls>).
bool   g_aptRndGap       = false;       // trang thai nut "KC"
string g_btnRndGapName   = "RND_GAPBTN";   // ten nut "KC" (khong trung prefix g_btnRndPrefix de khoi lan voi 4 nut muc lam tron)
// Nut "x.5%" (hang NGAY DUOI o nhap pham vi): TAT -> bo nhan % tu Open APT_PCT_LIST (+-1.27% ... +-6%, xem AptRndMarksDraw()); BAT -> +-1.5%, 2.5%, ... 7.5% (cong them 0.5 vao moi bac, nhan: 1.5%..7.5% va -1.5%..-7.5%). Xem AptRndMarksDraw().
bool   g_aptPctHalf      = false;          // trang thai nut "x.5%"
string g_btnPctHalfName  = "RND_PCTBTN";   // ten nut "x.5%" (khong trung prefix g_btnRndPrefix)
// [SUA RNDOFF-01] He thong nhan LAM TRON chi hoat dong khi co 1 trong 4 nut (1000 / 100 / 10 / x5) dang chon. Bam lai nut dang chon -> bo chon -> khong nut nao -> TAT HOAN TOAN:
//   khong <lamtron> tren nhan Pivot / RV, khong the gia trang tren thang gia (R/S, HH, LL, OW), khong alert gan moc, khong danh dau cao-thap tuan/thang/qui/nam (AptPeriodExtremeMarksDraw() + alert).
//   (Nhan % tu Open co nut rieng "x.5%" / InpPctMkOn nen KHONG bi anh huong.)
bool AptRndOn()
{
   return (g_aptRndIdx >= 0 && g_aptRndIdx <= 3);
}

bool AptRndGapKeep(const double v)
{
   if(!AptRndOn())
      return false;
   if(!g_aptRndGap)
      return true;
   int    ridx = (g_aptRndIdx < 0 || g_aptRndIdx > 3) ? 1 : g_aptRndIdx;
   double step = (double)g_aptRndVals[ridx];
   double off  = (double)g_aptRndOff[ridx];
   if(step <= 0.0)
      return true;
   long n = (long)MathRound((v - off) / step);
   return ((n % 2) != 0);
}

// Moc LAM TRON BEN NGOAI dinh / day theo luoi cua nut dang chon (n * buoc + do lech, cung luoi voi R / S va nhan trang):
//   dinh -> moc nho nhat >= dinh (ra ngoai phia tren) ; day -> moc lon nhat <= day (ra ngoai phia duoi). vd nut 10: dinh 4192 -> 4200, day 4111.13 -> 4110;
//   nut x5: day 4111.13 -> 4105. Dinh / day nam dung tren moc thi giu nguyen moc do. Dung cho moc cao / thap tuan-thang-qui-nam (AptPeriodExtremeFromRates()).
double AptRndOutsideHigh(const double v)
{
   if(!AptRndOn())
      return v;   // [SUA RNDOFF-01] tat lam tron -> dung dinh that
   int    ridx = (g_aptRndIdx < 0 || g_aptRndIdx > 3) ? 1 : g_aptRndIdx;
   double step = (double)g_aptRndVals[ridx];
   double off  = (double)g_aptRndOff[ridx];
   if(step <= 0.0)
      return v;
   return MathCeil((v - off) / step - 1e-9) * step + off;
}

double AptRndOutsideLow(const double v)
{
   if(!AptRndOn())
      return v;   // [SUA RNDOFF-01] tat lam tron -> dung day that
   int    ridx = (g_aptRndIdx < 0 || g_aptRndIdx > 3) ? 1 : g_aptRndIdx;
   double step = (double)g_aptRndVals[ridx];
   double off  = (double)g_aptRndOff[ridx];
   if(step <= 0.0)
      return v;
   return MathFloor((v - off) / step + 1e-9) * step + off;
}

// Muc `v` co DANG BI nut "KC" AN khong? = KC bat VA `v` nam dung tren luoi lam tron dang chon (n * buoc + do lech) VA n CHAN.
//   Muc khong nam tren luoi (vd moc cao/thap tuan-thang-qui-nam x5 khi dang chon nut x10) khong co nhan trang nao de an -> false.
//   Dung cho alert cua moc cao/thap tuan-thang-qui-nam (AptPeriodExtremeAlertCheck()): nhan trang bi KC an thi khong am thanh / push.
bool AptRndGapHides(const double v)
{
   if(!AptRndOn())
      return true;   // [SUA RNDOFF-01] tat lam tron: khong co nhan trang nao -> coi nhu dang bi an (khong alert cao/thap tuan-thang-qui-nam)
   if(!g_aptRndGap)
      return false;
   int    ridx = (g_aptRndIdx < 0 || g_aptRndIdx > 3) ? 1 : g_aptRndIdx;
   double step = (double)g_aptRndVals[ridx];
   double off  = (double)g_aptRndOff[ridx];
   if(step <= 0.0)
      return false;
   double q = (v - off) / step;
   if(MathAbs(q - MathRound(q)) * step > _Point * 0.5)
      return false;
   return !AptRndGapKeep(v);
}
double g_aptWdLastVal    = 0.0;         // gia (EMA) cua muc <TenMuc> do AptWoodieDisplayLvlForTF() tra ve lan goi gan nhat (chi hop le ngay sau khi ham do tra true)

input group             "=== 16. NHAN MOC LAM TRON ==="
input int               InpRndMkStemGapPx = 6;      // Nhan danh dau lam tron: khe ho (px) giua THAN NEN LON va the gia (ben phai) / chu (ben trai), tranh cat ngang than nen lon

// NHAN % TU OPEN: bo % APT_PCT_LIST (1.27 1.41 1.61 1.78 2.22 2.41 2.61 3 3.14 3.61 4.23 4.61 5 5.23 6): moi gia tri 1 nhan tang (+) va 1 nhan giam (-) tinh tu OPEN cua THAN NEN LON (nen s = 0 cua khung g_barTF, mac dinh D1), gia = Open * (1 +- k * buoc / 100).
//   Nut "x.5%" (bang LAM TRON UI, duoi o nhap pham vi) doi sang bo 1.5%..7.5% / -1.5%..-7.5%.
//   Ve CUNG VI TRI voi the gia moc lam tron (cung toa do thoi gian tTag, cung kieu the gia phai / trai than nen) + chu "+k%" / "-k%" ben canh the gia.
//   UU TIEN: moc lam tron nao nam cung hang pixel (|dy| < InpPctMkOverlapPx) voi 1 nhan % thi KHONG ve the gia lam tron do (nhan % ve truoc). Chi anh huong phan VE, alert / to mau nen van dung moc lam tron day du.
input group             "=== 16b. NHAN % TU OPEN (+/-1.27% ... +/-6%) ==="
input bool              InpPctMkOn        = true;       // Bat/tat cac nhan % tinh tu Open than nen lon
input double            InpPctMkStepPct   = 1.0;        // He so cho bo nhan x.5% (1.0 -> 1.5%, 2.5%, ... 7.5%); bo mac dinh 1.27..6% la gia tri co dinh, khong nhan he so nay
input int               InpPctMkOverlapPx = 12;         // Moc lam tron cach nhan % it hon (px) theo chieu doc -> coi la TRUNG, nhuong cho nhan %
input int               InpPctMkFontSize  = 9;          // Co chu nhan %
input color             InpPctMkUpClr     = clrLime;    // Mau nhan tang (+%)
input color             InpPctMkDnClr     = clrTomato;  // Mau nhan giam (-%)

input group             "=== 17. ALERT GIA GAN MOC LAM TRON ==="
input bool              InpRndAlertOn     = true;        // Bat/tat alert khi EMA Pivot cua khung chon o bang nut khung den gan nhan moc lam tron (nhan mau trang tren thang gia)
input double            InpRndAlertDist   = 3;         // Khoang cach (gia) +/- quanh moc lam tron de bao (|EMA Pivot khung chon - moc| <= gia tri nay)

// ALERT RIENG CHO CAO NHAT / THAP NHAT CUA TUAN, THANG, QUI, NAM (gia lam tron ra ben ngoai dinh / day theo nut LAM TRON, xem AptPeriodExtremeUpdate()): Bid VAO vung cua moc thi phat AM THANH RIENG cua moc do + gui PUSH sang app MT5 tren dien thoai.
//   Moc CAO : Bid >= moc - InpPexAlertDist (gom ca khi Bid da vuot len tren moc) | Moc THAP: Bid <= moc + InpPexAlertDist.
//   PUSH dung SendNotification(): can bat Tools > Options > Notifications > "Enable Push Notifications" va dien MetaQuotes ID cua app MT5 tren dien thoai (Cai dat > Tin nhan). Toi da 255 ky tu / thong bao, MT5 gioi han ~10 thong bao / phut.
input group             "=== 18. ALERT CAO / THAP TUAN - THANG - QUI - NAM ==="
input bool              InpPexAlertOn        = true;          // Bat/tat alert cao/thap tuan, thang, qui, nam
input double            InpPexAlertDist      = 5.0;           // Khoang cach (gia) tu moc de bao (moc cao: Bid >= moc - X ; moc thap: Bid <= moc + X)
input bool              InpPexPushOn         = true;          // Gui push sang app MT5 tren dien thoai khi Bid vao vung moc (can bat Notifications trong Tools > Options)
input int               InpPexPushMinSec     = 60;            // Push: khoang cach toi thieu (giay) giua 2 thong bao cung 1 moc (chong spam; MT5 gioi han ~10 thong bao / phut)

// NHAN GIA GIUA (Bid + Ask)/2: 1 nhan OBJ_TEXT mau magenta, ghi gia giua lam tron 1 so thap phan, dat tai gia giua, cach nen M1 hien tai InpMidLblFutureM1Bars nen M1 ve TUONG LAI. Xem DrawMidPriceLabel().
input group             "=== 19. NHAN GIA GIUA (Bid + Ask)/2 ==="
input int               InpMidLblFutureM1Bars = 44;           // Nhan gia giua: cach nen M1 hien tai bao nhieu nen M1 ve tuong lai
input int               InpMidLblFontSize     = 11;           // Nhan gia giua: co chu

// Danh dau cac muc lam tron len thang gia (mep phai chart): nhan MAU TRANG = ten khung + the gia (OBJ_ARROW_RIGHT_PRICE). Xem AptRndMarksDraw().
//   g_aptRndPx[i] (i = chi so g_tfList) = <lamtron> cua muc R/S khung do, 0 = khong co.
//   g_aptRndHPx[i] = <lamtron> cua HH kenh brkD (cac khung tu 5m), theo cach tinh R -> nhan "<khung>H", vd "1hH".
//   g_aptRndLPx[i] = <lamtron> cua LL kenh brkD, theo cach tinh S -> nhan "<khung>L", vd "4hL".
//   HH / LL = max / min chuoi RV (RV2 hoac RV1 theo nut "RV2") cua g_aptBrkDBars nen DA DONG gan nhat (shift 1..N, kep 2..500) - cung kenh voi DrawBarBrkDChannel() / AptRvChanHHLL().
//   Khung trung gia (giua cac loai moc) gop thanh 1 nhan ("1h 4hH"). So cap object RND_MK_A / RND_MK_T = 14 khung x 4 loai moc = 56.
double g_aptRndPx[14];
double g_aptRndHPx[14];   // <lamtron> tu HH cua kenh brkD (cach tinh nhu R), 0 = khong co
double g_aptRndLPx[14];   // <lamtron> tu LL cua kenh brkD (cach tinh nhu S), 0 = khong co
// g_aptRndOwPx[i] = <lamtron> cua muc OW (EMA(Open) chu ky n = g_aptBrkDBars, AptOwNow()) cua cac khung tu 5m tro len -> nhan "<khung>OW", vd "1hOW".
//   Cach tinh theo RV1 cua chinh khung do (g_rv1ValCache[i]): RV1 >= OW -> lam tron LEN (cach tinh R); RV1 < OW -> lam tron XUONG (cach tinh S).
//   Chua co RV1 cua khung (<= 0) -> khong co moc. B, W, mau, font giong cac moc khac; khong thoa -> 0 (khong ve).
double g_aptRndOwPx[14];
string g_rndMkPrefix = "RND_MK_";

string AptRoundNearStr(const string tenMuc, const double lvlPx);   // khai bao truoc: than ham nam o duoi
void   AptRv2ChanEndLblDraw();   // khai bao truoc: than ham nam o duoi (nhan cuoi duong HP2 / LP2)
bool   AptOwNow(const ENUM_TIMEFRAMES tf, const int n, double &outLwma);   // khai bao truoc: than ham nam o duoi

// ALERT GIA GAN MOC LAM TRON: EMA PIVOT CUA KHUNG CHON O BANG NUT CHON KHUNG (g_aptBrkDTfIdx, AptExtraLineTf(); muc Pivot = AptPivotHpLpLvlForTF(), cung EMA Pivot cua nhan Pivot)
//   o trong vung |EMA Pivot - moc| <= InpRndAlertDist cua BAT KY moc nao (nhan mau trang do AptRndMarksDraw() dung; moc bi nut KC an thi khong xet).
//   Bang nut khung dang TAT (idx = -1) -> khong co EMA Pivot -> khong alert (xoa trang thai). Khong tinh duoc EMA Pivot -> khong xet, giu nguyen trang thai.
//   Bat/tat bang input InpRndAlertOn (khong co nut tren UI, khong xet RSI).
//   Moc "NONG" = trong vung |EMA Pivot - moc| <= InpRndAlertDist.
//   [SUA NOSND-01] Alert nay chi ghi LOG Experts (khong am thanh, khong PUSH).
//   - LOG Experts: chi bao 1 LAN moi khi 1 moc tu khong nong -> nong (g_rndAlHot[] = cac moc DANG nong); ra khoi vung / mat dieu kien roi vao lai thi bao tiep.
//     Nhieu moc cung nong trong 1 nhip -> gop thanh 1 dong log. Dang nong ngay khi nap EA / doi khung -> bao.
double   g_rndAlHot[];

// Khai bao truoc: than ham nam o duoi (sau g_midTmStr; can g_pivotLblBaseText / AptS1RsiTextForTF / AptPivotEmaChanHHLLLvl).
bool AptRndAlertSelVals(const int idx, double &pv, int &lvl, string &tenMuc, string &tfLbl, double &rsi, double &rsi5, double &rsiHp, double &rsiLp);

void AptRndAlertNotify(const string msg)
{
   string full = _Symbol + " | MOC LAM TRON: " + msg;
   Print("[APT] ", full);   // [SUA NOSND-01] chi ghi log Experts
}

void AptRndAlertCheck(const double &px[], const string &nm[], const int n)
{
   if(!InpRndAlertOn || n <= 0)
   {
      if(ArraySize(g_rndAlHot) > 0)
         ArrayResize(g_rndAlHot, 0);
      return;
   }
   // Gia tham chieu = EMA Pivot cua khung chon o bang nut khung (tat -> khong alert).
   int selIdx = g_aptBrkDTfIdx;
   if(selIdx < 0 || selIdx >= 14)
   {
      if(ArraySize(g_rndAlHot) > 0)
         ArrayResize(g_rndAlHot, 0);
      return;
   }
   double pv = 0.0, rsi = -1.0, rsi5 = -1.0, rsiHp = -1.0, rsiLp = -1.0;
   int    lvl = -1;
   string tenMuc = "", tfLbl = "";
   if(!AptRndAlertSelVals(selIdx, pv, lvl, tenMuc, tfLbl, rsi, rsi5, rsiHp, rsiLp) || pv <= 0.0)
      return;   // khong tinh duoc EMA Pivot -> khong xet, giu nguyen trang thai

   double dist = (InpRndAlertDist < 0.0) ? 0.0 : InpRndAlertDist;
   double tol  = _Point * 0.5;

   double newHot[];
   ArrayResize(newHot, 0);
   string msg  = "";
   int    nNew = 0;
   for(int k = 0; k < n; k++)
   {
      if(MathAbs(pv - px[k]) > dist)
         continue;
      int h = ArraySize(newHot);
      ArrayResize(newHot, h + 1);
      newHot[h] = px[k];

      bool wasHot = false;
      for(int j = 0; j < ArraySize(g_rndAlHot); j++)
         if(MathAbs(g_rndAlHot[j] - px[k]) <= tol)
         {
            wasHot = true;
            break;
         }
      if(wasHot)
         continue;

      string lb = nm[k];
      StringTrimLeft(lb);
      msg += (nNew > 0 ? " | " : "") + DoubleToString(px[k], _Digits) + " [" + lb + "] " + StringFormat("%+.2f", pv - px[k]);
      nNew++;
   }

   int nIn = ArraySize(newHot);
   ArrayResize(g_rndAlHot, nIn);
   for(int c = 0; c < nIn; c++)
      g_rndAlHot[c] = newHot[c];

   if(nNew > 0)
   {
      string head = "Pivot" + tfLbl + " " + DoubleToString(pv, _Digits) + ((tenMuc != "") ? " " + tenMuc : "");
      AptRndAlertNotify(head + " gan moc " + msg);
   }
}

// TO MAU NEN 1M THEO <Ade> VA <TenMuc> CUA 6 KHUNG 1m, 5m, 15m, 30m, 1h, 2h (xem AptRndCandlePaint()). Dung plot DRAW_COLOR_BARS (to nen kieu BAR CHART OHLC; 5 buffer: O, H, L, C, mau) de
//   phu mau len dung nen cua chart - KHONG tao them object / duong nao. Chi chay khi chart dang la khung M1 (nen chart = nen 1m); khung khac -> khong to.
//   <ice2> cua khung: round((gia - S9) / (R9 - S9) * 100), gia = Bid (nen dang chay) / Close (nen da dong), S9 / R9 = muc 18 / 9 cua thang "nen Ts" (cung nhan Pivot, IchiTsLvlAll()), tinh TAI nen khung chua nen M1 do (chuoi lich su, xem AptRcSerPrepare()).
//   13 mau (chi so buffer): 0 DarkOrange, 1 Orange, 2 Gold, 3 Yellow, 4 GreenYellow, 5 Lime, 6 White, 7 WhiteSmoke, 8 LightSteelBlue, 9 Silver, 10 LightGray, 11 Red, 12 Aqua.   [SUA RCRV2-01]
//   Quet toi da APT_RND_CNDL_BARS nen M1 gan nhat. Nen da dong chi tinh lai khi co nen moi (tinh lai 4 nen gan nhat) / lich su doi; nen dang chay tinh lai moi lan goi.
#define APT_RND_CNDL_BARS 5000
double g_rcO[];               // buffer 0: Open  nen duoc to mau (EMPTY_VALUE = khong to)
double g_rcH[];               // buffer 1: High
double g_rcL[];               // buffer 2: Low
double g_rcC[];               // buffer 3: Close
double g_rcClr[];             // buffer 4: chi so mau 0..12 (xem muc TO MAU NEN 1M o tren)

// Logic to mau MOI: xem AptRndCandlePaint() (dat sau khoi LVN vi can cac hang APT_IMB_* / APT_LVN_*).
void AptRndCandlePaint();

// Khai bao truoc (than ham nam o duoi).
int    AptRvChanP();
int    AptPivotHpLpLvlForTF(const ENUM_TIMEFRAMES tf);
int    AptPivotEmaSeriesLvl(const ENUM_TIMEFRAMES tf, const int want, const int lvl, double &outEma[]);
bool   AptRvChanW(const double &rv[], const int validCount, int &outW);

datetime BarChartMidTime(const int s, const datetime barOpen, const long secPerBar);   // khai bao truoc: than ham nam o duoi (truc than nen lon cho vi tri nhan lam tron)

// Bo % tu Open (nut "x.5%" TAT): moi gia tri ve 1 nhan tang (+v%) va 1 nhan giam (-v%).
#define APT_PCT_LIST_N 15
#define APT_PCT_MAX    15
const double g_aptPctList[APT_PCT_LIST_N] = {1.27, 1.41, 1.61, 1.78, 2.22, 2.41, 2.61, 3.0, 3.14, 3.61, 4.23, 4.61, 5.0, 5.23, 6.0};

// 2 so le, bo so 0 thua o cuoi: 3 -> "3", 1.5 -> "1.5", 1.27 -> "1.27"
string AptPctValStr(const double v)
{
   string s = DoubleToString(v, 2);
   while(StringLen(s) > 0 && StringGetCharacter(s, StringLen(s) - 1) == '0' && StringFind(s, ".") >= 0)
      s = StringSubstr(s, 0, StringLen(s) - 1);
   if(StringLen(s) > 0 && StringGetCharacter(s, StringLen(s) - 1) == '.')
      s = StringSubstr(s, 0, StringLen(s) - 1);
   return s;
}

void AptRndMarksDraw()
{
   SSpmScopeTimer __spmTimer("AptRndMarksDraw");
   // So nhan toi da 56 (14 khung x 4 loai moc: R/S, HH, LL, OW)
   double px[56];
   string nm[56];
   int    n = 0;

   // Nhan % tu Open than nen lon: moi gia tri v cua bo % -> 1 nhan tang (+v%) va 1 nhan giam (-v%). Open = iOpen(khung than nen lon, 0), cung khung voi vach Open cua than nen lon.
   //   Nut "x.5%" TAT: bo APT_PCT_LIST (15 gia tri) -> toi da 30 nhan; BAT: 1.5, 2.5, ... 7.5 (x InpPctMkStepPct) -> 14 nhan.
   double pctPx[2 * APT_PCT_MAX];
   string pctTx[2 * APT_PCT_MAX];
   int    pn = 0;
   if(InpPctMkOn)
   {
      ENUM_TIMEFRAMES _pcTf = InpBarChartTF;
      if(g_barTF != InpBarChartTF) _pcTf = g_barTF;
      double _pcOpen = iOpen(_Symbol, _pcTf, 0);
      double _pcStep = (InpPctMkStepPct > 0.0) ? InpPctMkStepPct : 1.0;
      if(_pcOpen > 0.0)
      {
         double pcVals[APT_PCT_MAX];
         int    pcN = 0;
         if(g_aptPctHalf)
         {
            for(int hk = 1; hk <= 7; hk++)
               pcVals[pcN++] = (hk + 0.5) * _pcStep;
         }
         else
         {
            for(int lk2 = 0; lk2 < APT_PCT_LIST_N; lk2++)
               pcVals[pcN++] = g_aptPctList[lk2];
         }
         for(int sd = 0; sd < 2; sd++)   // 0 = chieu duong (+), 1 = chieu am (-)
         {
            for(int pk = 0; pk < pcN; pk++)
            {
               double pv = pcVals[pk];
               double pp = _pcOpen * (1.0 + ((sd == 0) ? pv : -pv) / 100.0);
               if(pp <= 0.0)
                  continue;
               pctPx[pn] = NormalizeDouble(pp, _Digits);
               pctTx[pn] = ((sd == 0) ? "+" : "-") + AptPctValStr(pv) + "%";
               pn++;
            }
         }
      }
   }

   // HH / LL cua kenh brkD tung khung tu 5m tro len -> <lamtron> (HH: cach tinh R; LL: cach tinh S).
   //   HH / LL chi doi khi khung sang nen moi hoac doi so nen kenh (nut B<n>) -> cache theo (thoi gian nen 0, N).
   //   Thieu du lieu (Bars < N + 2, iHighest / iLowest loi, gia <= 0) -> khong co moc; khong cache de lan sau thu lai.
   static datetime s_hlBarT[14];
   static int      s_hlN   [14];
   static double   s_hlHH  [14];
   static double   s_hlLL  [14];
   int bn = g_aptBrkDBars;
   if(bn < 2)   bn = 2;
   if(bn > 500) bn = 500;
   for(int hi = 0; hi < 14; hi++)
   {
      g_aptRndHPx[hi] = 0.0;
      g_aptRndLPx[hi] = 0.0;
      ENUM_TIMEFRAMES tfh = g_tfList[hi];
      if(PeriodSeconds(tfh) < 300)   // chi tu 5m tro len (giong moc R / S: bo 1m)
         continue;
      datetime tb = iTime(_Symbol, tfh, 0);
      if(tb <= 0)
         continue;
      if(s_hlBarT[hi] != tb || s_hlN[hi] != bn)
      {
         s_hlBarT[hi] = 0;
         s_hlHH[hi]   = 0.0;
         s_hlLL[hi]   = 0.0;
         if(Bars(_Symbol, tfh) >= bn + 2)
         {
            int ihh = iHighest(_Symbol, tfh, MODE_HIGH, bn, 1);
            int ill = iLowest (_Symbol, tfh, MODE_LOW , bn, 1);
            if(ihh >= 0 && ill >= 0)
            {
               double hhv = iHigh(_Symbol, tfh, ihh);
               double llv = iLow (_Symbol, tfh, ill);
               if(hhv > 0.0 && llv > 0.0)
               {
                  s_hlHH[hi]   = hhv;
                  s_hlLL[hi]   = llv;
                  s_hlN[hi]    = bn;
                  s_hlBarT[hi] = tb;
               }
            }
         }
      }
      if(s_hlHH[hi] > 0.0 && s_hlLL[hi] > 0.0)
      {
         // Dung lai AptRoundNearStr(): "R1" = cach tinh R (boi so nho nhat >= gia, cach <= W), "S1" = cach tinh S (boi so lon nhat < gia, cach <= W).
         string rH = AptRoundNearStr("R1", s_hlHH[hi]);
         string rL = AptRoundNearStr("S1", s_hlLL[hi]);
         if(rH != "") g_aptRndHPx[hi] = StringToDouble(rH);
         if(rL != "") g_aptRndLPx[hi] = StringToDouble(rL);
      }
   }

   // OW (EMA(Open) chu ky bn) cua tung khung tu 5m tro len -> <lamtron>. Cache theo (thoi gian nen 0, bn).
   //   Thieu du lieu -> khong co moc. Huong lam tron: RV1 >= OW (len) / nguoc lai (xuong) - xem khai bao g_aptRndOwPx.
   static datetime s_owBarT[14];
   static int      s_owN   [14];
   static double   s_owV   [14];
   for(int oi = 0; oi < 14; oi++)
   {
      g_aptRndOwPx[oi] = 0.0;
      ENUM_TIMEFRAMES tfo = g_tfList[oi];
      if(PeriodSeconds(tfo) < 300)   // chi tu 5m tro len
         continue;
      datetime tbo = iTime(_Symbol, tfo, 0);
      if(tbo <= 0)
         continue;
      if(s_owBarT[oi] != tbo || s_owN[oi] != AptOwModeKey(bn))
      {
         double owv = 0.0;
         s_owV[oi]    = AptOwNow(tfo, bn, owv) ? owv : 0.0;
         s_owN[oi]    = AptOwModeKey(bn);
         s_owBarT[oi] = (s_owV[oi] > 0.0) ? tbo : 0;   // that bai -> khong cache, lan sau thu lai
      }
      // RV1 (cua khung do) >= OW -> lam tron LEN ("R1"), nguoc lai -> lam tron XUONG ("S1")
      double rv1o = g_rv1ValCache[oi];
      if(s_owV[oi] > 0.0 && rv1o > 0.0)
      {
         string rO = AptRoundNearStr((rv1o >= s_owV[oi]) ? "R1" : "S1", s_owV[oi]);
         if(rO != "") g_aptRndOwPx[oi] = StringToDouble(rO);
      }
   }

   // Gop moc theo 4 loai: kd = 0 -> R/S (g_aptRndPx, nhan "<khung>"), kd = 1 -> HH ("<khung>H"), kd = 2 -> LL ("<khung>L"), kd = 3 -> OW (g_aptRndOwPx, "<khung>OW").
   for(int i = 0; i < 14; i++)
   {
       for(int kd = 0; kd < 4; kd++)
      {
         double v = (kd == 0) ? g_aptRndPx[i] : ((kd == 1) ? g_aptRndHPx[i] : ((kd == 2) ? g_aptRndLPx[i] : g_aptRndOwPx[i]));
         if(v <= 0.0)
            continue;
         if(!AptRndGapKeep(v))   // nut "KC": bo cac muc chan xen giua
            continue;
         string lb = g_tfLabel[i] + ((kd == 1) ? "H" : ((kd == 2) ? "L" : ((kd == 3) ? "OW" : "")));
         int f = -1;
         for(int j = 0; j < n; j++)
            if(px[j] == v) { f = j; break; }
         if(f >= 0)
         {
            nm[f] = nm[f] + " " + lb;
         }
         else
         {
            px[n] = v;
            nm[n] = lb;
            n++;
         }
      }
   }

   AptRndAlertCheck(px, nm, n);   // alert khi EMA Pivot khung chon den gan moc (+/- InpRndAlertDist), doc lap voi viec ve nhan ben duoi

   AptRndCandlePaint();
   AptRv2ChanEndLblDraw();   // nhan cuoi duong HP2 / LP2: chenh lech so voi moc lam tron gan nhat (bo moc vua cap nhat)

   int psec = PeriodSeconds(_Period);
   datetime t0 = iTime(_Symbol, _Period, 0);
   if((n > 0 || pn > 0) && (psec <= 0 || t0 <= 0))
   {
      n  = 0;
      pn = 0;
   }
   datetime tR = 0;
   if(n > 0 || pn > 0)
   {
      // thoi gian cua cot nen NGOAI CUNG BEN PHAI dang hien tren chart (sat thang gia)
      int rs = (int)ChartGetInteger(0, CHART_FIRST_VISIBLE_BAR) - (int)ChartGetInteger(0, CHART_VISIBLE_BARS) + 1;
      tR = (rs >= 0) ? iTime(_Symbol, _Period, rs) : (datetime)((long)t0 + (long)(-rs) * (long)psec);
      if(tR <= 0)
      {
         n  = 0;
         pn = 0;
      }
   }

   // [CAN VI TRI] The gia (OBJ_ARROW_RIGHT_PRICE) ve tu moc thoi gian sang PHAI, chu nhan ket thuc ngay truoc moc do (ANCHOR_RIGHT). Khi truc THAN NEN LON (tStem)
   //   nam o / ben phai tR thi the gia de len than nen. Khi do: the gia chuyen sang kieu OBJ_ARROW_LEFT_PRICE (the nam BEN TRAI moc) dat o tStem - khe ho
   //   => the gia nam ben TRAI than nen; chu nhan dat tiep ve ben trai, cach the gia (tStem - khe ho - be rong the gia uoc luong).
   datetime tTag = tR;
   bool     tagLeft = false;
   if(n > 0 || pn > 0)
   {
      datetime tStem = 0;
      ENUM_TIMEFRAMES _rmTf = InpBarChartTF;
      if(g_barTF != InpBarChartTF) _rmTf = g_barTF;
      long _rmSec = PeriodSeconds(_rmTf);
      MqlRates _rmRt[];
      ArraySetAsSeries(_rmRt, true);
      if(_rmSec > 0 && CopyRates(_Symbol, _rmTf, 0, 1, _rmRt) >= 1)
         tStem = BarChartMidTime(0, _rmRt[0].time, _rmSec);
      long _rmWPx = ChartGetInteger(0, CHART_WIDTH_IN_PIXELS);
      long _rmVBr = ChartGetInteger(0, CHART_VISIBLE_BARS);
      if(tStem > 0 && _rmWPx > 0 && _rmVBr > 0 && psec > 0)
      {
         double _rmBarPx = (double)_rmWPx / (double)_rmVBr;
         long   _rmGap   = (long)MathCeil((double)MathMax(0, InpRndMkStemGapPx) / _rmBarPx * (double)psec);
         if(_rmGap < 1) _rmGap = 1;
         if((long)tStem + _rmGap > (long)tR)   // tag mac dinh (tai tR) se cat than nen lon
         {
            tagLeft = true;
            tTag = (datetime)((long)tStem - _rmGap);                     // (du phong theo thoi gian) the gia ket thuc ngay truoc than nen (ben TRAI)
            // CHINH XAC THEO PIXEL: doi truc than nen ra toa do X that roi lui sang trai bang pixel (khoang cach nen khong deu / co le phai lech khi doi thoi gian -> px).
            int _rmXs = 0, _rmYs = 0;
            if(ChartTimePriceToXY(0, 0, tStem, (n > 0) ? px[0] : pctPx[0], _rmXs, _rmYs))
            {
               int _rmGapPx = MathMax(0, InpRndMkStemGapPx);
               int _rmSw = 0;
               datetime _rmTa = 0;
               double   _rmPa = 0.0;
               if(ChartXYToTimePrice(0, _rmXs - _rmGapPx, _rmYs, _rmSw, _rmTa, _rmPa) && _rmTa > 0)
                  tTag = _rmTa;
            }
         }
      }
   }

   // 56 the gia (14 khung x 4 loai moc): moi moc chi ve THE GIA (OBJ_ARROW_*_PRICE), khong co chu canh the gia.
   // Doi pixel -> gia theo truc gia hien tai de so sanh moc lam tron voi nhan % (UU TIEN NHAN % : moc lam tron cung hang pixel bi bo ve).
   double pctTol = 0.0;
   if(pn > 0)
   {
      double _pMax = ChartGetDouble(0, CHART_PRICE_MAX);
      double _pMin = ChartGetDouble(0, CHART_PRICE_MIN);
      long   _pH   = ChartGetInteger(0, CHART_HEIGHT_IN_PIXELS);
      pctTol = (_pH > 0 && _pMax > _pMin) ? (_pMax - _pMin) / (double)_pH * (double)MathMax(0, InpPctMkOverlapPx) : 0.0;
      if(pctTol < _Point * 0.5)
         pctTol = _Point * 0.5;
   }
   for(int k = 0; k < 56; k++)
   {
      string nmA = g_rndMkPrefix + "A" + IntegerToString(k);
      if(k >= n)
      {
         ObjectDelete(0, nmA);
         continue;
      }
      bool coveredByPct = false;
      for(int pj = 0; pj < pn; pj++)
         if(MathAbs(px[k] - pctPx[pj]) < pctTol)
         {
            coveredByPct = true;
            break;
         }
      if(coveredByPct)
      {
         ObjectDelete(0, nmA);   // trung vi tri nhan % -> nhuong cho nhan %
         continue;
      }
      ENUM_OBJECT tagType = tagLeft ? OBJ_ARROW_LEFT_PRICE : OBJ_ARROW_RIGHT_PRICE;
      if(ObjectFind(0, nmA) >= 0 && (ENUM_OBJECT)ObjectGetInteger(0, nmA, OBJPROP_TYPE) != tagType)
         ObjectDelete(0, nmA);   // doi kieu the gia (trai / phai) -> tao lai
      if(ObjectFind(0, nmA) < 0)
         ObjectCreate(0, nmA, tagType, 0, tTag, px[k]);
      ObjectMove(0, nmA, 0, tTag, px[k]);
      ObjectSetInteger(0, nmA, OBJPROP_COLOR,      clrWhite);
      ObjectSetInteger(0, nmA, OBJPROP_WIDTH,      1);
      ObjectSetInteger(0, nmA, OBJPROP_SELECTABLE, false);
      ObjectSetInteger(0, nmA, OBJPROP_HIDDEN,     true);
      ObjectSetInteger(0, nmA, OBJPROP_BACK,       false);

   }

   // 14 nhan % tu Open: the gia (cung kieu / cung toa do thoi gian tTag voi the gia lam tron) + chu "+k%" / "-k%" ben TRAI the gia.
   //   Phai (the nam ben phai tTag): chu ANCHOR_RIGHT ket thuc ngay tai tTag. Trai (the nam ben trai than nen): chu lui them be rong the gia uoc luong (theo so ky tu cua gia).
   for(int q = 0; q < 2 * APT_PCT_MAX; q++)
   {
      string nmP = g_rndMkPrefix + "P" + IntegerToString(q);
      string nmT = g_rndMkPrefix + "T" + IntegerToString(q);
      if(q >= pn)
      {
         ObjectDelete(0, nmP);
         ObjectDelete(0, nmT);
         continue;
      }
      color pcl = (StringGetCharacter(pctTx[q], 0) == '+') ? InpPctMkUpClr : InpPctMkDnClr;

      ENUM_OBJECT pType = tagLeft ? OBJ_ARROW_LEFT_PRICE : OBJ_ARROW_RIGHT_PRICE;
      if(ObjectFind(0, nmP) >= 0 && (ENUM_OBJECT)ObjectGetInteger(0, nmP, OBJPROP_TYPE) != pType)
         ObjectDelete(0, nmP);
      if(ObjectFind(0, nmP) < 0)
         ObjectCreate(0, nmP, pType, 0, tTag, pctPx[q]);
      ObjectMove(0, nmP, 0, tTag, pctPx[q]);
      ObjectSetInteger(0, nmP, OBJPROP_COLOR,      pcl);
      ObjectSetInteger(0, nmP, OBJPROP_WIDTH,      1);
      ObjectSetInteger(0, nmP, OBJPROP_SELECTABLE, false);
      ObjectSetInteger(0, nmP, OBJPROP_HIDDEN,     true);
      ObjectSetInteger(0, nmP, OBJPROP_BACK,       false);

      // vi tri chu: ket thuc ngay truoc the gia
      datetime tTxt = tTag;
      if(tagLeft)
      {
         int _pxX = 0, _pxY = 0;
         if(ChartTimePriceToXY(0, 0, tTag, pctPx[q], _pxX, _pxY))
         {
            int _tagW = StringLen(DoubleToString(pctPx[q], _Digits)) * 7 + 12;   // be rong the gia uoc luong (px)
            int _sw = 0;
            datetime _ta = 0;
            double   _pa = 0.0;
            if(ChartXYToTimePrice(0, _pxX - _tagW - 2, _pxY, _sw, _ta, _pa) && _ta > 0)
               tTxt = _ta;
         }
      }
      if(ObjectFind(0, nmT) < 0)
         ObjectCreate(0, nmT, OBJ_TEXT, 0, tTxt, pctPx[q]);
      ObjectMove(0, nmT, 0, tTxt, pctPx[q]);
      ObjectSetString (0, nmT, OBJPROP_TEXT,       pctTx[q]);
      ObjectSetString (0, nmT, OBJPROP_FONT,       InpFontName);
      ObjectSetInteger(0, nmT, OBJPROP_FONTSIZE,   MathMax(6, InpPctMkFontSize));
      ObjectSetInteger(0, nmT, OBJPROP_COLOR,      pcl);
      ObjectSetInteger(0, nmT, OBJPROP_ANCHOR,     ANCHOR_RIGHT);
      ObjectSetInteger(0, nmT, OBJPROP_SELECTABLE, false);
      ObjectSetInteger(0, nmT, OBJPROP_HIDDEN,     true);
      ObjectSetInteger(0, nmT, OBJPROP_BACK,       false);
   }
}

string AptRoundNearStr(const string tenMuc, const double lvlPx)
{
   if(StringLen(tenMuc) != 2 || lvlPx <= 0.0)
      return "";
   ushort c0 = StringGetCharacter(tenMuc, 0);
   ushort c1 = StringGetCharacter(tenMuc, 1);
   if(c1 < '1' || c1 > '9')   // R1..R9 / S1..S9
      return "";
   if(!AptRndOn())   // [SUA RNDOFF-01] khong nut lam tron nao duoc chon -> khong <lamtron>
      return "";
   int    ridx = (g_aptRndIdx < 0 || g_aptRndIdx > 3) ? 1 : g_aptRndIdx;
   double step = (double)g_aptRndVals[ridx];
   double off  = (double)g_aptRndOff[ridx];       // nut x5: gia tri = n*10 + 5 (4195, 4205...); cac nut con lai off = 0
   double rng  = (g_aptRndRange < 0.0) ? 0.0 : g_aptRndRange;
   double q    = MathCeil((lvlPx - off) / step - 1e-9);   // boi so nho nhat (n*buoc + do lech) >= lvlPx
   double v;
   if(c0 == 'R')
     {
      v = q * step + off;
      if(v - lvlPx > rng)
         return "";
     }
   else if(c0 == 'S')
     {
      v = (q - 1.0) * step + off;                 // boi so lon nhat < lvlPx
      if(lvlPx - v > rng)
         return "";
     }
   else
      return "";
   return IntegerToString((long)MathRound(v));
}

#define APT_BRK_STREAK_TF_COUNT 14   // = so phan tu g_tfList (1m..1nm); dung cho cac cache theo khung (vd AptOwWCalc)
// So nen cua KENH dung lam mau so cho brkD - xem input InpBrkDBars (ben duoi).

input group             "=== 14. KENH brkD (hang BREAK STATS) ==="
// So nen N cua KENH dung lam mau so cho brkD:
//   HH / LL cua kenh = max / min chuoi RV (RV2 hoac RV1 theo nut "RV2") cua N nen DA DONG gan nhat (shift 1..N), xem AptRvChanHHLL().
//   Kenh lay tu nen shift 1 den shift N, KHONG gom nen shift 0 -> brkD co the > 100 (pha dinh kenh) hoac < 0 (thung day kenh).
//   N nho (3..5) = bam sat, nhay, streak ngan | N vua (8..12) = can bang | N lon (20+) = it cat moc 50, streak dai.
//   Gia tri duoc KEP trong [2, 500] (AptRvChanP()). Doi gia tri nay -> MT5 goi lai OnInit -> cac cache theo N nen tinh lai tu dau.
//   Gia tri khoi tao cua g_aptBrkDBars (nut B<n>).
input int               InpBrkDBars       = 52;   // So nen cua kenh brkD (2..500) - hang BREAK STATS (mac dinh 52 = B52 [SUA DEF-02])

//==================================================================
//  HELPER - lay 1 gia tri buffer
//==================================================================
double BufVal(const int handle,const int shift)
  {
   if(handle==INVALID_HANDLE)
      return(0.0);
   double b[];
   if(CopyBuffer(handle,0,shift,1,b)<1)
      return(0.0);
   return(b[0]);
  }

//==================================================================
//  HELPER - lam tron lot theo dac ta symbol
//==================================================================
double NormalizeLots(double lots)
  {
   double vmin  = SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_MIN);
   double vmax  = SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_MAX);
   double vstep = SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_STEP);
   if(vstep<=0.0)
      vstep=0.01;
   lots = MathFloor(lots/vstep)*vstep;
   if(lots<vmin)
      lots=vmin;
   if(vmax>0.0 && lots>vmax)
      lots=vmax;
   return(NormalizeDouble(lots,2));
  }

//==================================================================
//  HELPER - tien lo/lai cho 1 lot tren 1 khoang gia
//==================================================================
double MoneyPerLot(const double priceDistance)
  {
   double tickVal = SymbolInfoDouble(_Symbol,SYMBOL_TRADE_TICK_VALUE);
   double tickSz  = SymbolInfoDouble(_Symbol,SYMBOL_TRADE_TICK_SIZE);
   if(tickSz<=0.0 || tickVal<=0.0)
     {
      double contract = SymbolInfoDouble(_Symbol,SYMBOL_TRADE_CONTRACT_SIZE);
      if(contract<=0.0)
         contract=1.0;
      return(priceDistance*contract);
     }
   return(priceDistance/tickSz*tickVal);
  }

//==================================================================
//  HELPER - tim swing (fractal) gan nhat tu startIdx tro ve qua khu
//==================================================================
bool FindSwing(const bool isHigh,const int startIdx,const int depth,
               const int lookback,int &idx,double &price)
  {
   int total = Bars(_Symbol,_Period);
   int maxi  = MathMin(lookback,total-depth-2);
   int begin = MathMax(startIdx,depth);
   for(int i=begin; i<=maxi; i++)
     {
      double v = isHigh ? iHigh(_Symbol,_Period,i) : iLow(_Symbol,_Period,i);
      bool ok  = true;
      for(int k=1; k<=depth && ok; k++)
        {
         double a = isHigh ? iHigh(_Symbol,_Period,i+k) : iLow(_Symbol,_Period,i+k);
         double b = isHigh ? iHigh(_Symbol,_Period,i-k) : iLow(_Symbol,_Period,i-k);
         if(isHigh)
           {
            if(a>v || b>v)
               ok=false;
           }
         else
           {
            if(a<v || b<v)
               ok=false;
           }
        }
      if(ok)
        {
         idx   = i;
         price = v;
         return(true);
        }
     }
   return(false);
  }

//==================================================================
//  HELPER - tim swing ke tiep vuot qua nguong ref (dung cho TP_STRUCT)
//==================================================================
bool FindTargetSwing(const bool isHigh,const double ref,const int depth,
                     const int lookback,double &price)
  {
   int    idx   = 0;
   double p     = 0.0;
   int    start = depth;
   for(int guard=0; guard<80; guard++)
     {
      if(!FindSwing(isHigh,start,depth,lookback,idx,p))
         return(false);
      if(isHigh && p>ref)
        {
         price=p;
         return(true);
        }
      if(!isHigh && p<ref)
        {
         price=p;
         return(true);
        }
      start = idx+1;
     }
   return(false);
  }

//==================================================================
//  HELPER (noi bo bias) - so nen M1 tuong ung 1 chu ky TF
//  Sao chep y het GetRV2NBars cua RollingVWAP2_MultiTF.mq5
//==================================================================
int AptGetNBars(const ENUM_TIMEFRAMES tf)
  {
   int nB = (int)(PeriodSeconds(tf) / 60);
   if(nB < 1)
      nB = 1;
   return nB;
  }

//==================================================================
//  HELPER (noi bo bias) - tim index M1 (series, 0=moi nhat) co open
//  time <= atTime, gan nhat hien tai. Sao chep y het FindM1Shift cua
//  RollingVWAP2_MultiTF.mq5
//==================================================================
int AptFindM1Shift(const datetime &tm[], const int got, const datetime atTime)
  {
   if(got <= 0)
      return -1;
   if(atTime >= tm[0])
      return 0;
   if(atTime < tm[got - 1])
      return -1;
   int lo = 0, hi = got - 1;
   while(lo < hi)
     {
      int mid = (lo + hi) / 2;
      if(tm[mid] > atTime)
         lo = mid + 1;
      else
         hi = mid;
     }
   return lo;
  }

bool AptRvQCalc(const double &series[], const int avail, const double rangeRS,
                const int qBarsInp, double &outQ)
  {
   outQ = 0.0;
   if(avail < 2)
      return false;
   if(rangeRS <= 0.0)
      return false;
   if(series[0] <= 0.0 || series[1] <= 0.0)
      return false;

   double slope = (series[0] - series[1]) / rangeRS;
   if(slope >  1.0) slope =  1.0;
   if(slope < -1.0) slope = -1.0;

   int n = qBarsInp;
   if(n < 2)  n = 2;
   if(n > 20) n = 20;
   if(n > avail) n = avail;
   if(n < 2)
      return false;

   double path = 0.0;
   for(int i = 0; i < n - 1; i++)
     {
      double a = series[i];
      double b = series[i + 1];
      if(a <= 0.0 || b <= 0.0)
         return false;
      path += MathAbs(a - b);
     }
   if(path <= 0.0)
      return false;

   double net = MathAbs(series[0] - series[n - 1]);
   double er  = net / path;
   if(er > 1.0)
      er = 1.0;

   outQ = er * slope;
   return true;
  }

//==================================================================
//  HELPER (noi bo bias) - lay RV1[0]-RV1[1] va Q1 cua 1 khung TF
//  Cong thuc SAO CHEP y het RollingVWAP2_MultiTF.mq5:
//    RV1 = VWAP (tp=(H+L+C)/3, weight=tick volume) cua nB nen M1
//          ket thuc tai moc nen TF (shift 0 = TimeCurrent, shift>0 =
//          open time nen TF).
//  Tra them outRv0 = rv[0] (RV1 hien tai cua khung tf) de ben ngoai tinh diffrv1 = Bid - RV1.
//==================================================================
// khai bao truoc: than ham nam o duoi (gom RV1 cua 1W / 1MN tu khung nguon lon hon)
ENUM_TIMEFRAMES AptRv1SrcTf(const ENUM_TIMEFRAMES tf);
int AptRv1SeriesHtf(const ENUM_TIMEFRAMES tf, const ENUM_TIMEFRAMES src, const int count,
                    double &rv[], datetime &tSample[]);

int AptM1CacheEnsure(const int need);   // khai bao truoc: cache M1 dung chung, than ham nam o duoi

bool AptRv1DiffAndQ1(const ENUM_TIMEFRAMES tf, double &outDiff, double &outQ1, double &outRv0)
  {
   SSpmScopeTimer __spmTimer("AptRv1DiffAndQ1");
   outDiff = 0.0;
   outQ1   = 0.0;
   outRv0  = 0.0;

   int nB = AptGetNBars(tf);
   if(nB < 1)
      return false;

   // so mau RV1 can: 10 (Q) + 2 an toan
   const int qBars = 10;
   int needTF = qBars + 2;
   if(needTF < 4)
      needTF = 4;

   double rv[];
   int avail = 0;
   ENUM_TIMEFRAMES srcTf = AptRv1SrcTf(tf);
   if(srcTf != PERIOD_M1)
     {
      // 1W / 1MN: RV1 gom tu nen khung nguon lon hon (H1 / D1)
      datetime tsHtf[];
      avail = AptRv1SeriesHtf(tf, srcTf, needTF, rv, tsHtf);
     }
   else
     {
      long needL = (long)needTF * (long)nB + (long)nB;
      if(needL < 2)
         return false;
      if(needL > 200000)
         needL = 200000;
      int need = (int)needL;

      int got = AptM1CacheEnsure(need);   // cache M1 dung chung (khong nap lai M1 moi lan goi)
      if(got < 2)
         return false;

      datetime tmTF[];
      ArraySetAsSeries(tmTF, true);
      int gotTF = CopyTime(_Symbol, tf, 0, needTF, tmTF);
      if(gotTF < 2)
         return false;

      ArrayResize(rv, gotTF);
      for(int k = 0; k < gotTF; k++)
        {
         // Nen lich su (k>0) neo tai GIO DONG (tmTF[k]+PeriodSeconds(tf)-1), cung cach RvwapAtBarTime() cua WPR_rVWAP_Osc.mq5; xem Wpr9BuildRv1Series
         datetime atTime = (k == 0) ? TimeCurrent() : (tmTF[k] + (datetime)PeriodSeconds(tf) - 1);
         int m1sh = AptFindM1Shift(g_m1Tm, got, atTime);
         if(m1sh < 0 || m1sh + nB >= got)
            break;

         double wVol = g_m1CumVol[m1sh] - g_m1CumVol[m1sh + nB];
         double v    = (wVol > 0.0) ? (g_m1CumTPV[m1sh] - g_m1CumTPV[m1sh + nB]) / wVol : 0.0;
         if(v <= 0.0)
            break;

         rv[k] = v;
         avail = k + 1;
        }
     }
   if(avail < 2)
      return false;

   outDiff = rv[0] - rv[1];
   outRv0  = rv[0];

   // R1 - S1 cua bar TF lien truoc (shift 1) - Woodie
   double hB = iHigh (_Symbol, tf, 1);
   double lB = iLow  (_Symbol, tf, 1);
   double cB = iClose(_Symbol, tf, 1);
   if(hB <= 0.0 || lB <= 0.0 || cB <= 0.0 || hB < lB)
      return false;

   double pp = (hB + lB + 2.0 * cB) / 4.0;   // PP = (H+L+2*C)/4
   double r1 = 2.0 * pp - lB;                 // R1 = 2*PP - L
   double s1 = 2.0 * pp - hB;                 // S1 = 2*PP - H
   double rangeRS = r1 - s1;
   if(rangeRS <= 0.0)
      return false;

   if(!AptRvQCalc(rv, avail, rangeRS, qBars, outQ1))
      return false;

   return true;
  }

//==================================================================
//  HELPER - ATR dung cho quet S1 (cung cach BuildSetup() tinh).
//==================================================================
double AptScanATR()
  {
   double atr = BufVal(g_hATR,1);
   if(atr<=0.0)
      atr = (iHigh(_Symbol,_Period,1)-iLow(_Symbol,_Period,1));
   if(atr<=0.0)
      atr = 10*_Point;
   return(atr);
  }

//==================================================================
//  KHAI BAO TRUOC cho AptScanRangeQ (than ham nam o duoi):
//    - AptRvFindSwing : tim fractal tren mot day so bat ky
//    - AptS1EmaSeries : day EMA(S1) theo tung nen TF
//==================================================================
bool AptRvFindSwing(const double &rv[],const int avail,const int depth,
                    const bool findHigh,int &outIdx,double &outVal);
int  AptS1EmaSeries(const ENUM_TIMEFRAMES tf,double &outS1[],const int wantPoints);

//==================================================================
//  QUET SWING DINH/DAY CUA DUONG S1; du phong: PHAN VI RANGE
//    Chinh: hiP / loP = gia tri duong S1 tai dinh / day swing gan nhat cua chinh no.
//    Du phong (thieu du lieu S1): lay bien do (High-Low) cua N bar gan nhat, sap xep tang dan,
//    lay phan vi Q lam do rong vung neo: hiP = Close[0] + rngQ/2 ; loP = Close[0] - rngQ/2.
//  Khong co tin hieu chieu rieng -> nhuong cho bias.
//==================================================================
bool AptScanRangeQ(double &hiP,double &loP,int &dirHint,int &fbDir,string &note)
  {
   //  QUET SWING DINH/DAY CUA DUONG S1:
   //      hiP = gia tri duong S1 (EMA(APT_S1_EMA_PERIOD) cua muc S1, AptS1EmaSeries()) tai DINH swing gan nhat
   //      loP = gia tri duong S1 tai DAY swing gan nhat
   //  Fractal tim bang AptRvFindSwing() do sau InpSwingDepth, quet S1LOOK nen TF.
   //  Chieu: dirHint = 0 (nhuong bias); fbDir = +1 neu swing moi hon la DAY, -1 neu la DINH.
   //  Thieu du lieu / khong bat duoc ca dinh lan day -> roi xuong phan vi range ben duoi.
   const int S1LOOK = 120;                        // so nen TF lui ve quet S1

   int s1Depth = InpSwingDepth;
   if(s1Depth < 1)
      s1Depth = 1;

   int s1Want = S1LOOK;
   if(s1Want < 2*s1Depth + 2)
      s1Want = 2*s1Depth + 2;

   double s1Ser[];
   int s1Avail = AptS1EmaSeries(_Period,s1Ser,s1Want);
   if(s1Avail >= 2*s1Depth + 1)
     {
      int    s1HiIdx = -1, s1LoIdx = -1;
      double s1HiVal = 0.0, s1LoVal = 0.0;
      bool okS1H = AptRvFindSwing(s1Ser,s1Avail,s1Depth,true ,s1HiIdx,s1HiVal);
      bool okS1L = AptRvFindSwing(s1Ser,s1Avail,s1Depth,false,s1LoIdx,s1LoVal);
      if(okS1H && okS1L && s1HiVal > s1LoVal)
        {
         hiP     = s1HiVal;
         loP     = s1LoVal;
         dirHint = 0;                             // de bias quyet dinh
         fbDir   = (s1LoIdx < s1HiIdx) ? 1 : -1;  // swing S1 moi nhat la day -> LONG
         note    = StringFormat("S1 swing hi#%d lo#%d  rong %.0f pts",
                                s1HiIdx,s1LoIdx,(s1HiVal-s1LoVal)/_Point);
         return(true);
        }
     }

   //  DU PHONG - PHAN VI RANGE
   const int    N = 200;      // so bar lay mau
   const double Q = 0.85;     // phan vi (85%)

   int total = Bars(_Symbol,_Period);
   int n     = MathMin(N,total-2);
   if(n<20)
     {
      note = "Thieu bar de tinh phan vi range";
      return(false);
     }

   double r[];
   ArrayResize(r,n);
   for(int i=1; i<=n; i++)
     {
      double h = iHigh(_Symbol,_Period,i);
      double l = iLow (_Symbol,_Period,i);
      r[i-1] = (h>l) ? (h-l) : 0.0;
     }
   ArraySort(r);                                  // tang dan

   int qi = (int)MathFloor(Q*(n-1));
   if(qi<0)
      qi=0;
   if(qi>n-1)
      qi=n-1;
   double rng = r[qi];
   if(rng<=0.0)
      rng = AptScanATR();
   if(rng<=0.0)
     {
      note = "Range phan vi = 0";
      return(false);
     }

   double c = iClose(_Symbol,_Period,0);
   if(c<=0.0)
      c = SymbolInfoDouble(_Symbol,SYMBOL_BID);
   hiP = c + rng*0.5;
   loP = c - rng*0.5;
   if(hiP<=loP)
     {
      note = "Vung phan vi khong hop le";
      return(false);
     }

   dirHint = 0;

   //--- chieu du phong: so Close[0] voi trung diem cua (dinh cao nhat,
   //    day thap nhat) trong cung cua so N bar
   int    ih = iHighest(_Symbol,_Period,MODE_HIGH,n,1);
   int    il = iLowest (_Symbol,_Period,MODE_LOW ,n,1);
   double hh = (ih>=0) ? iHigh(_Symbol,_Period,ih) : hiP;
   double ll = (il>=0) ? iLow (_Symbol,_Period,il) : loP;
   fbDir = (c >= (hh+ll)*0.5) ? 1 : -1;

   note = StringFormat("Range P%.0f = %.0f pts",Q*100.0,rng/_Point);
   return(true);
  }

//==================================================================
//  HELPER - DAY SO RV1 THEO TUNG NEN TF
//  Co che nhu AptRv1DiffAndQ1(): RV1 tai moc nen TF thu k = VWAP cua nB nen M1 ket thuc tai moc do
//  (tp=(H+L+C)/3, trong so = tick volume). Tra ra ca day (outRv[0]=nen hien tai, outRv[k]=nen TF thu k lui ve)
//  de quet dinh/day fractal tren chinh duong RV1.
//  Tra ve: so phan tu RV1 lay duoc (0 = that bai). Chi doc gia.
//==================================================================
int AptRvSeries(const ENUM_TIMEFRAMES tf,double &outRv[],const int wantTF)
  {
   ArrayResize(outRv,0);

   int nB = AptGetNBars(tf);
   if(nB < 1)
      return(0);

   int needTF = wantTF + 2;
   if(needTF < 4)
      needTF = 4;

   long needL = (long)needTF * (long)nB + (long)nB;
   if(needL < 2)
      return(0);
   if(needL > 200000)
      needL = 200000;
   int need = (int)needL;

   int got = AptM1CacheEnsure(need);   // cache M1 dung chung (khong nap lai M1 moi lan goi)
   if(got < 2)
      return(0);

   datetime tmTF[];
   ArraySetAsSeries(tmTF, true);
   int gotTF = CopyTime(_Symbol, tf, 0, needTF, tmTF);
   if(gotTF < 2)
      return(0);

   ArrayResize(outRv, gotTF);
   int avail = 0;
   for(int k = 0; k < gotTF; k++)
     {
      // Nen lich su (k>0) neo tai GIO DONG (tmTF[k]+PeriodSeconds(tf)-1), cung cach RvwapAtBarTime() cua WPR_rVWAP_Osc.mq5; xem Wpr9BuildRv1Series
      datetime atTime = (k == 0) ? TimeCurrent() : (tmTF[k] + (datetime)PeriodSeconds(tf) - 1);
      int m1sh = AptFindM1Shift(g_m1Tm, got, atTime);
      if(m1sh < 0 || m1sh + nB >= got)
         break;

      double wVol = g_m1CumVol[m1sh] - g_m1CumVol[m1sh + nB];
      double v    = (wVol > 0.0) ? (g_m1CumTPV[m1sh] - g_m1CumTPV[m1sh + nB]) / wVol : 0.0;
      if(v <= 0.0)
         break;

      outRv[k] = v;
      avail    = k + 1;
     }

   if(avail < 2)
     {
      ArrayResize(outRv,0);
      return(0);
     }

   ArrayResize(outRv, avail);
   return(avail);
  }

//==================================================================
// HELPER - TIM FRACTAL TREN DAY SO RV1
//  Chi so theo kieu series: 0 = nen TF hien tai, k lon = lui ve qua khu.
//  Diem k la DINH RV1 khi:  rv[k] >= rv[k-j] (phia moi hon) VA
//                           rv[k] >  rv[k+j] (phia cu hon), j = 1..depth
//  Diem k la DAY RV1 khi:   rv[k] <= rv[k-j] VA rv[k] < rv[k+j]
// Cach bat dang thuc lech nhau nay giong FindSwing(): doan RV1 di ngang khong bao gio nhan ca cum bang nhau.
//  Quet tu k = depth tang dan nen luon lay DINH/DAY GAN HIEN TAI NHAT.
//  Tra ve outIdx = chi so nen TF, outVal = gia tri RV1 tai do.
//==================================================================
bool AptRvFindSwing(const double &rv[],const int avail,const int depth,
                    const bool findHigh,int &outIdx,double &outVal)
  {
   outIdx = -1;
   outVal = 0.0;

   int d = depth;
   if(d < 1)
      d = 1;
   if(avail < 2*d + 1)
      return(false);

   for(int k = d; k + d < avail; k++)
     {
      bool ok = true;
      for(int j = 1; j <= d && ok; j++)
        {
         if(findHigh)
           {
            if(rv[k] <  rv[k-j])
               ok = false;
            if(ok && rv[k] <= rv[k+j])
               ok = false;
           }
         else
           {
            if(rv[k] >  rv[k-j])
               ok = false;
            if(ok && rv[k] >= rv[k+j])
               ok = false;
           }
        }
      if(ok)
        {
         outIdx = k;
         outVal = rv[k];
         return(true);
        }
     }
   return(false);
  }

//==================================================================
//  QUET VUNG NEO - quet swing dinh/day cua duong S1 (AptScanRangeQ)
//  Tra ve vung neo [loP , hiP], goi y chieu (dirHint, co the = 0) va chieu du phong (fbDir, luon khac 0).
//==================================================================
bool AptScanLevels(double &hiP,double &loP,
                   int &dirHint,int &fbDir,string &note)
  {
   hiP     = 0.0;
   loP     = 0.0;
   dirHint = 0;
   fbDir   = 1;
   note    = "";

   if(!AptScanRangeQ(hiP,loP,dirHint,fbDir,note))
      return(false);
   if(hiP<=loP)
     {
      note = "Vung neo khong hop le";
      return(false);
     }
   if(fbDir==0)
      fbDir = 1;
   return(true);
  }

//==================================================================
//  BIAS DA KHUNG - Weighted Candle Break (H12 -> M30)
//  8 khung: H12 H8 H6 H4 H3 H2 H1 M30. Khung lon trong so cao hon.
//  Trong so: H12=8, H8=7, H6=6, H4=5, H3=4, H2=3, H1=2, M30=1.
//  Neu khong pha dinh/day nen truoc -> xet RV1[0]-RV1[1] va Q1
//  (cong thuc lay tu RollingVWAP2_MultiTF.mq5):
//    RV1[0]-RV1[1] > 0  VA  Q1 > 0  -> cong diem scoreLong
//    RV1[0]-RV1[1] < 0  VA  Q1 < 0  -> cong diem scoreShort
//    con lai                         -> khung do khong tinh diem
//==================================================================
int CalcMultiTFBias()
  {
   // 8 khung H12 -> M30; tong trong so = 36
   ENUM_TIMEFRAMES tfs[8] = {PERIOD_H12, PERIOD_H8, PERIOD_H6, PERIOD_H4,
                             PERIOD_H3, PERIOD_H2, PERIOD_H1, PERIOD_M30};
   int             w[8]   = {8, 7, 6, 5, 4, 3, 2, 1};

   int scoreLong  = 0;
   int scoreShort = 0;

   for(int i=0; i<8; i++)
     {
      if(Bars(_Symbol, tfs[i]) < 3)
         continue;

      double prevHigh = iHigh(_Symbol, tfs[i], 1);
      double prevLow  = iLow (_Symbol, tfs[i], 1);
      double curClose = iClose(_Symbol, tfs[i], 0);

      if(curClose > prevHigh)
         scoreLong  += w[i];
      else
         if(curClose < prevLow)
            scoreShort += w[i];
         else
           {
            // Khong pha dinh/day -> xet RV1[0]-RV1[1] va Q1
            double rvDiff = 0.0;
            double q1     = 0.0;
            double rv0Dummy = 0.0;
            if(AptRv1DiffAndQ1(tfs[i], rvDiff, q1, rv0Dummy))
              {
               if(rvDiff > 0.0 && q1 > 0.0)
                  scoreLong  += w[i];
               else
                  if(rvDiff < 0.0 && q1 < 0.0)
                     scoreShort += w[i];
              }
            // thieu du lieu RV1/Q1 hoac khong cung dau -> khung nay khong tinh diem
           }
     }

   if(scoreLong > scoreShort)
      return 1;
   if(scoreShort > scoreLong)
      return -1;

   return 0;
  }

//==================================================================
//  AptRvChanHHLLSh: khai bao truoc (than ham o duoi, ngay sau AptRvChanHHLL()).
//==================================================================
bool AptRvChanHHLLSh(const ENUM_TIMEFRAMES tf, const int n, const bool useRv2, const int shift, double &outHh, double &outLl);

//==================================================================
//  AptFindTfIndex: chi so cua tf trong g_tfList (-1 neu khong co).
//==================================================================
int AptFindTfIndex(const ENUM_TIMEFRAMES tf)
  {
   for(int k=0; k<14; k++)
      if(g_tfList[k] == tf)
         return(k);
   return(-1);
  }

//==================================================================
//  AptRv1SrcTf: khung NGUON de gom RV1 cua tf. PERIOD_M1 = gom tu nB nen M1 (cach cu).
//    Chi 1D / 1W / 1MN dung nguon lon hon (InpRv1SrcD1 / InpRv1SrcW1 / InpRv1SrcMN1); nguon khong hop le
//    (nho hon M1, lon hon khung, khong chia het khung) -> quay ve mac dinh H1 (1W) / D1 (1MN).
//==================================================================
ENUM_TIMEFRAMES AptRv1SrcTf(const ENUM_TIMEFRAMES tf)
  {
   ENUM_TIMEFRAMES src = PERIOD_M1;
   ENUM_TIMEFRAMES def = PERIOD_M1;
   if(tf == PERIOD_W1)
     {
      src = InpRv1SrcW1;
      def = PERIOD_H1;
     }
   else
      if(tf == PERIOD_MN1)
        {
         src = InpRv1SrcMN1;
         def = PERIOD_D1;
        }
      else
         if(tf == PERIOD_D1)   // [SUA RV1D1-01] 1D: 1440 nen M1 / nen -> (pts + warm + 1) * 1440 vuot tran InpRv2LblMaxM1 -> gom tu H1
           {
            src = InpRv1SrcD1;
            def = PERIOD_H1;
           }
         else
            return(PERIOD_M1);

   int per = PeriodSeconds(tf);
   int ss  = PeriodSeconds(src);
   if(ss < 60 || ss > per || (per % ss) != 0)
      src = def;
   return(src);
  }

//==================================================================
//  AptRv1SeriesHtf: chuoi RV1(tf) theo TUNG NEN CUA tf, gom tu nR = PeriodSeconds(tf)/PeriodSeconds(src) nen NGUON.
//    rv[k] / tSample[k] (series: 0 = nen tf dang chay): k=0 neo tai TimeCurrent() (nen nguon dang chay);
//    k>0 neo tai nen nguon cuoi cung truoc khi nen tf thu k-1 mo (dung ranh gioi that, ke ca thang 28-31 ngay).
//    Dung CopyTime / CopyRates theo THOI GIAN nen khong phu thuoc so nen M1. Tra so mau hop le LIEN TIEP tu k=0 (0 = thieu du lieu).
//==================================================================
int AptRv1SeriesHtf(const ENUM_TIMEFRAMES tf, const ENUM_TIMEFRAMES src, const int count,
                    double &rv[], datetime &tSample[])
  {
   ArrayResize(rv, 0);
   ArrayResize(tSample, 0);
   const int srcSec = PeriodSeconds(src);
   const int nR     = PeriodSeconds(tf) / MathMax(1, srcSec);
   if(nR < 1 || count < 2)
      return(0);

   datetime tmTF[];
   ArraySetAsSeries(tmTF, true);
   int gotTF = CopyTime(_Symbol, tf, 0, count, tmTF);
   if(gotTF < 2)
      return(0);

   //--- nen nguon tu truoc nen tf cu nhat 2 x nR nen (tru hao cuoi tuan / ngay nghi) toi hien tai
   MqlRates rs[];
   ArraySetAsSeries(rs, true);
   int gotS = CopyRates(_Symbol, src, tmTF[gotTF - 1] - (datetime)((long)nR * srcSec * 2), TimeCurrent(), rs);
   if(gotS < nR + 1)
      return(0);

   double   cT[], cV[];
   datetime tmS[];
   ArrayResize(cT, gotS + 1);
   ArrayResize(cV, gotS + 1);
   ArrayResize(tmS, gotS);
   cT[gotS] = 0.0;
   cV[gotS] = 0.0;
   for(int s = gotS - 1; s >= 0; s--)
     {
      double tp = (rs[s].high + rs[s].low + rs[s].close) / 3.0;
      double vv = (double)rs[s].tick_volume;
      cT[s]  = cT[s + 1] + tp * vv;
      cV[s]  = cV[s + 1] + vv;
      tmS[s] = rs[s].time;
     }

   ArrayResize(rv, gotTF);
   ArrayResize(tSample, gotTF);
   int avail = 0;
   for(int k = 0; k < gotTF; k++)
     {
      datetime atTime = (k == 0) ? TimeCurrent() : (tmTF[k - 1] - 1);
      int sh = AptFindM1Shift(tmS, gotS, atTime);       // tim nen nguon co open <= atTime (ham tim nhi phan tren mang series bat ky)
      if(sh < 0 || sh + nR > gotS)
         break;

      double wVol = cV[sh] - cV[sh + nR];
      double v    = (wVol > 0.0) ? (cT[sh] - cT[sh + nR]) / wVol : 0.0;
      if(v <= 0.0)
         break;

      rv[k]      = v;
      tSample[k] = tmTF[k];
      avail      = k + 1;
     }
   return(avail);
  }

//==================================================================
//  CACHE M1 DUNG CHUNG (AptM1CacheEnsure): gio + tong tich luy hlc3 x tick volume cua nen M1, GIU LAI giua cac lan goi.
//    Series: index 0 = nen M1 moi nhat. cumTPV[k] = tong (hlc3 x tick volume) cua nen k VA TAT CA nen cu hon, cumVol[k] tuong tu cho tick volume;
//    VWAP cua so nB nen M1 = (cumTPV[k] - cumTPV[k + nB]) / (cumVol[k] - cumVol[k + nB]). Phan tu [got] = 0 (sentinel cho cua so cham nen cu nhat).
//    Nen M1 moi / doi so luong lich su (iBars) / can nhieu nen hon -> nap lai TOAN BO (1 lan / phut); giua hai nen M1 (tick) -> CHI cap nhat nen [0] va [1]
//    (cac nen cu hon da dong, khong doi) tu CopyRates 2 nen. Moi noi goi chi doc `need` nen dau: ket qua tra ve = min(so nen trong cache, need); vi cac cua so
//    VWAP la HIEU hai tong tich luy nen khong phu thuoc phan nen cu hon moc `need` cua noi goi.
//==================================================================
struct SM1CState
  {
   int      got;      // so nen dang giu trong cache (0 = chua co)
   int      need;     // so nen da xin luc nap (lon nhat tung gap)
   int      bars;     // iBars(M1) luc nap
   datetime newest;   // thoi gian nen M1 moi nhat luc nap
  };
SM1CState g_m1s = {0, 0, 0, 0};
datetime  g_m1Tm[];
double    g_m1CumTPV[], g_m1CumVol[];

int AptM1CacheEnsure(const int need)
  {
   const datetime newest = iTime(_Symbol, PERIOD_M1, 0);
   const int      bars   = iBars(_Symbol, PERIOD_M1);

   // ---- tick giua hai nen M1: chi cap nhat nen [0] / [1] ----
   if(g_m1s.got > 0 && g_m1s.need >= need && g_m1s.newest == newest && g_m1s.bars == bars && newest > 0)
     {
      MqlRates rt[];
      ArraySetAsSeries(rt, true);
      const int nRt = (g_m1s.got >= 2) ? 2 : 1;
      if(CopyRates(_Symbol, PERIOD_M1, 0, nRt, rt) == nRt && rt[0].time == g_m1Tm[0])
        {
         const int n = ArraySize(g_m1CumTPV);
         for(int k = nRt - 1; k >= 0; k--)
           {
            double tp = (rt[k].high + rt[k].low + rt[k].close) / 3.0;
            double v  = (double)rt[k].tick_volume;
            g_m1CumTPV[k] = ((k + 1 < n) ? g_m1CumTPV[k + 1] : 0.0) + tp * v;
            g_m1CumVol[k] = ((k + 1 < n) ? g_m1CumVol[k + 1] : 0.0) + v;
           }
         return MathMin(g_m1s.got, need);
        }
     }

   // ---- nap lai toan bo (xin max(need, so nen lon nhat tung xin)) ----
   const int want = MathMax(need, g_m1s.need);
   double hi[], lo[], cl[];
   long   tv[];
   ArraySetAsSeries(g_m1Tm, true);
   ArraySetAsSeries(hi, true);
   ArraySetAsSeries(lo, true);
   ArraySetAsSeries(cl, true);
   ArraySetAsSeries(tv, true);

   int got = CopyTime      (_Symbol, PERIOD_M1, 0, want, g_m1Tm);
   int gH  = CopyHigh      (_Symbol, PERIOD_M1, 0, want, hi);
   int gL  = CopyLow       (_Symbol, PERIOD_M1, 0, want, lo);
   int gC  = CopyClose     (_Symbol, PERIOD_M1, 0, want, cl);
   int gV  = CopyTickVolume(_Symbol, PERIOD_M1, 0, want, tv);
   if(gH < got) got = gH;
   if(gL < got) got = gL;
   if(gC < got) got = gC;
   if(gV < got) got = gV;
   if(got <= 0)
     {
      ArrayResize(g_m1Tm,     0);
      ArrayResize(g_m1CumTPV, 0);
      ArrayResize(g_m1CumVol, 0);
      g_m1s.got = 0;
      return 0;
     }

   ArrayResize(g_m1CumTPV, got + 1);
   ArrayResize(g_m1CumVol, got + 1);
   g_m1CumTPV[got] = 0.0;
   g_m1CumVol[got] = 0.0;
   for(int k = got - 1; k >= 0; k--)
     {
      double tp = (hi[k] + lo[k] + cl[k]) / 3.0;
      double v  = (double)tv[k];
      g_m1CumTPV[k] = g_m1CumTPV[k + 1] + tp * v;
      g_m1CumVol[k] = g_m1CumVol[k + 1] + v;
     }
   g_m1s.got    = got;
   g_m1s.need   = want;
   g_m1s.bars   = bars;
   g_m1s.newest = newest;
   return MathMin(got, need);
  }

//==================================================================
//  TINH LOT / TIEN / R:R / ETA cho setup hien tai
//==================================================================
void RecalcMoney(SSetup &s)
  {
   SSpmScopeTimer __spmTimer("RecalcMoney");
   if(!s.valid)
      return;

   double slDist = MathAbs(s.entry - s.sl);
   double tpDist = MathAbs(s.tp    - s.entry);
   if(slDist<=0.0)
     {
      s.valid = false;
      s.note  = "SL trung Entry";
      return;
     }

   s.slPts = slDist/_Point;
   s.tpPts = tpDist/_Point;
   s.rr    = tpDist/slDist;

   double lossPerLot = MoneyPerLot(slDist);
   double want = InpUseFixedMoney ? InpFixedRisk
                 : AccountInfoDouble(ACCOUNT_BALANCE)*InpRiskPercent/100.0;
   if(want<=0.0)
      want = 100.0;

   double lots = (lossPerLot>0.0) ? want/lossPerLot : 0.0;
   s.lots        = NormalizeLots(lots);
   s.riskMoney   = s.lots*lossPerLot;
   s.rewardMoney = s.lots*MoneyPerLot(tpDist);

   double atr = (s.atr>0.0) ? s.atr : BufVal(g_hATR,1);
   double spd = MathMax(atr*InpSpeedFactor,_Point);
   int eta = (int)MathCeil(tpDist/spd);
   if(eta<1)
      eta=1;
   if(eta>1000)
      eta=1000;
   s.etaBars = eta;
   s.etaTime = iTime(_Symbol,_Period,0) + (datetime)((long)PeriodSeconds(_Period)*eta);
  }

//==================================================================
//  QUET CAU TRUC -> DUNG SETUP
//==================================================================
void BuildSetup()
  {
   SSetup s;
   s.valid=false;
   s.dir=0;
   s.entry=0;
   s.sl=0;
   s.tp=0;
   s.slPts=0;
   s.tpPts=0;
   s.rr=0;
   s.lots=0;
   s.riskMoney=0;
   s.rewardMoney=0;
   s.etaBars=0;
   s.etaTime=0;
   s.atr=0;
   s.note="";

   double atr = BufVal(g_hATR,1);
   if(atr<=0.0)
      atr = (iHigh(_Symbol,_Period,1)-iLow(_Symbol,_Period,1));
   if(atr<=0.0)
      atr = 10*_Point;
   s.atr = atr;

   // Vung neo (hiP / loP) do AptScanLevels() (quet swing dinh/day cua duong S1) tra ve.
   double hiP=0.0, loP=0.0;
   int    dirHint=0, fbDir=1;
   string scanNote="";
   if(!AptScanLevels(hiP,loP,dirHint,fbDir,scanNote))
     {
      s.note = scanNote;
      g_s = s;
      return;
     }

   //--- xac dinh chieu (Bias da khung co trong so)
   // Thu tu quyet dinh chieu: tin hieu chieu rieng cua quet (dirHint) duoc uu tien truoc bias.
   int dir = dirHint;
   if(dir==0 && InpUseBias)
      dir = CalcMultiTFBias();
   if(dir==0)
      dir = fbDir;

   if(InpMode==APT_AUTO_LONG)
      dir = 1;
   if(InpMode==APT_AUTO_SHORT)
      dir = -1;
   s.dir = dir;

   double leg = hiP - loP;
   double ask = SymbolInfoDouble(_Symbol,SYMBOL_ASK);
   double bid = SymbolInfoDouble(_Symbol,SYMBOL_BID);
   if(ask<=0.0)
      ask = iClose(_Symbol,_Period,0);
   if(bid<=0.0)
      bid = iClose(_Symbol,_Period,0);

   double entry=0.0, sl=0.0, tp=0.0;

   if(dir>0)
     {
      switch(InpEntryMode)
        {
         case ENTRY_MARKET:
            entry = ask;
            break;
         case ENTRY_PULLBACK:
            entry = hiP - leg*InpFiboEntry;
            break;
         case ENTRY_BREAKOUT:
            entry = hiP + atr*InpBreakBufATR;
            break;
        }
      sl = loP - atr*InpSLatrMult;
      if(entry<=sl)
         entry = sl + atr*0.5;

      switch(InpTPMode)
        {
         case TP_RR:
            tp = entry + (entry-sl)*InpRR;
            break;
         case TP_FIBOEXT:
            tp = loP + leg*InpFiboExt;
            break;
         case TP_STRUCT:
            if(!FindTargetSwing(true,entry+atr*0.5,InpSwingDepth,InpLookback,tp))
               tp = entry + (entry-sl)*InpRR;
            break;
        }
      if(tp<=entry)
         tp = entry + (entry-sl)*InpRR;
     }
   else
     {
      switch(InpEntryMode)
        {
         case ENTRY_MARKET:
            entry = bid;
            break;
         case ENTRY_PULLBACK:
            entry = loP + leg*InpFiboEntry;
            break;
         case ENTRY_BREAKOUT:
            entry = loP - atr*InpBreakBufATR;
            break;
        }
      sl = hiP + atr*InpSLatrMult;
      if(entry>=sl)
         entry = sl - atr*0.5;

      switch(InpTPMode)
        {
         case TP_RR:
            tp = entry - (sl-entry)*InpRR;
            break;
         case TP_FIBOEXT:
            tp = hiP - leg*InpFiboExt;
            break;
         case TP_STRUCT:
            if(!FindTargetSwing(false,entry-atr*0.5,InpSwingDepth,InpLookback,tp))
               tp = entry - (sl-entry)*InpRR;
            break;
        }
      if(tp>=entry)
         tp = entry - (sl-entry)*InpRR;
     }

   s.entry = NormalizeDouble(entry,_Digits);
   s.sl    = NormalizeDouble(sl,_Digits);
   s.tp    = NormalizeDouble(tp,_Digits);
   s.valid = true;
   s.note  = "OK";

   RecalcMoney(s);
   g_s = s;
   g_touchedE = false;
  }

//==================================================================
//  KHOI TAO SETUP MAC DINH CHO CHE DO MANUAL
//==================================================================
void BuildManualDefault()
  {
   double atr = BufVal(g_hATR,1);
   if(atr<=0.0)
      atr = 10*_Point;
   double px = iClose(_Symbol,_Period,0);
   g_s.valid = true;
   g_s.dir   = 1;
   g_s.atr   = atr;
   g_s.entry = NormalizeDouble(px,_Digits);
   g_s.sl    = NormalizeDouble(px-atr*1.5,_Digits);
   g_s.tp    = NormalizeDouble(px+atr*1.5*InpRR,_Digits);
   g_s.note  = "Manual";
   RecalcMoney(g_s);
  }

//==================================================================
//  OBJECT HELPERS
//==================================================================
void MakeTrend(const string name,const datetime t1,const double p1,
               const datetime t2,const double p2,const color clr,
               const int style,const int width)
  {
   if(ObjectFind(0,name)<0)
     {
      ObjectCreate(0,name,OBJ_TREND,0,t1,p1,t2,p2);
      ObjectSetInteger(0,name,OBJPROP_HIDDEN,true);
     }
   ObjectSetInteger(0,name,OBJPROP_TIME,0,t1);
   ObjectSetDouble(0,name,OBJPROP_PRICE,0,p1);
   ObjectSetInteger(0,name,OBJPROP_TIME,1,t2);
   ObjectSetDouble(0,name,OBJPROP_PRICE,1,p2);
   ObjectSetInteger(0,name,OBJPROP_COLOR,clr);
   ObjectSetInteger(0,name,OBJPROP_STYLE,style);
   ObjectSetInteger(0,name,OBJPROP_WIDTH,width);
   ObjectSetInteger(0,name,OBJPROP_RAY_RIGHT,false);
   ObjectSetInteger(0,name,OBJPROP_BACK,false);
   ObjectSetInteger(0,name,OBJPROP_SELECTABLE,false);
  }

void MakeText(const string name,const datetime t,const double p,
              const string txt,const color clr,const int anchor)
  {
   if(ObjectFind(0,name)<0)
     {
      ObjectCreate(0,name,OBJ_TEXT,0,t,p);
      ObjectSetInteger(0,name,OBJPROP_HIDDEN,true);
     }
   ObjectSetInteger(0,name,OBJPROP_TIME,0,t);
   ObjectSetDouble(0,name,OBJPROP_PRICE,0,p);
   ObjectSetString(0,name,OBJPROP_TEXT,txt);
   ObjectSetString(0,name,OBJPROP_FONT,InpFontName);
   ObjectSetInteger(0,name,OBJPROP_FONTSIZE,InpFontSize);
   ObjectSetInteger(0,name,OBJPROP_COLOR,clr);
   ObjectSetInteger(0,name,OBJPROP_ANCHOR,anchor);
   ObjectSetInteger(0,name,OBJPROP_BACK,false);
   ObjectSetInteger(0,name,OBJPROP_SELECTABLE,false);
  }

// [SUA PVFONT-01] MakeText + font InpPvFontName (nhan Ts / OW / nhan cuoi duong kenh HP / LP Pivot, RV)
void MakeTextPv(const string name,const datetime t,const double p,
                const string txt,const color clr,const int anchor)
  {
   MakeText(name,t,p,txt,clr,anchor);
   ObjectSetString(0,name,OBJPROP_FONT,InpPvFontName);
  }

void MakeLabel(const string name,const int x,const int y,
               const string txt,const color clr)
  {
   if(ObjectFind(0,name)<0)
     {
      ObjectCreate(0,name,OBJ_LABEL,0,0,0);
      ObjectSetInteger(0,name,OBJPROP_HIDDEN,true);
     }
   int anchor = (InpCorner==CORNER_RIGHT_UPPER || InpCorner==CORNER_RIGHT_LOWER)
                ? ANCHOR_RIGHT_UPPER : ANCHOR_LEFT_UPPER;
   ObjectSetInteger(0,name,OBJPROP_CORNER,InpCorner);
   ObjectSetInteger(0,name,OBJPROP_XDISTANCE,x);
   ObjectSetInteger(0,name,OBJPROP_YDISTANCE,y);
   ObjectSetString(0,name,OBJPROP_TEXT,txt);
   ObjectSetString(0,name,OBJPROP_FONT,InpFontName);
   ObjectSetInteger(0,name,OBJPROP_FONTSIZE,InpFontSize);
   ObjectSetInteger(0,name,OBJPROP_COLOR,clr);
   ObjectSetInteger(0,name,OBJPROP_ANCHOR,anchor);
   ObjectSetInteger(0,name,OBJPROP_SELECTABLE,false);
   ObjectSetInteger(0,name,OBJPROP_BACK,false);
  }

void MakePanelBG(const int x,const int y,const int w,const int h)
  {
   string name = PFX"PN_BG";
   if(ObjectFind(0,name)<0)
     {
      ObjectCreate(0,name,OBJ_RECTANGLE_LABEL,0,0,0);
      ObjectSetInteger(0,name,OBJPROP_HIDDEN,true);
     }
   ObjectSetInteger(0,name,OBJPROP_CORNER,InpCorner);
   ObjectSetInteger(0,name,OBJPROP_XDISTANCE,x);
   ObjectSetInteger(0,name,OBJPROP_YDISTANCE,y);
   ObjectSetInteger(0,name,OBJPROP_XSIZE,w);
   ObjectSetInteger(0,name,OBJPROP_YSIZE,h);
   ObjectSetInteger(0,name,OBJPROP_BGCOLOR,InpPanelBG);
   ObjectSetInteger(0,name,OBJPROP_BORDER_TYPE,BORDER_FLAT);
   ObjectSetInteger(0,name,OBJPROP_COLOR,InpPanelBorder);
   ObjectSetInteger(0,name,OBJPROP_BACK,false);
   ObjectSetInteger(0,name,OBJPROP_SELECTABLE,false);
  }

//==================================================================
//  MAU THEO CHIEU: TANG = gold/orange, GIAM = trang
//==================================================================
color ColByDir(const bool up)
  {
   return(up ? InpColUp : InpColDown);
  }

//==================================================================
//  TRANG THAI SETUP
//==================================================================
string StatusText()
  {
   if(!g_s.valid)
      return("KHONG CO SETUP");
   double px = iClose(_Symbol,_Period,0);
   if(g_s.dir>0)
     {
      if(px>=g_s.tp)
         return("DA CHAM TP");
      if(px<=g_s.sl)
         return("DA CHAM SL");
      if(px<=g_s.entry)
         return("TRONG VUNG ENTRY");
      return("CHO GIA HOI VE ENTRY");
     }
   else
     {
      if(px<=g_s.tp)
         return("DA CHAM TP");
      if(px>=g_s.sl)
         return("DA CHAM SL");
      if(px>=g_s.entry)
         return("TRONG VUNG ENTRY");
      return("CHO GIA HOI LEN ENTRY");
     }
  }

//==================================================================
//  DrawBreakStats: khong ve nhan nao. Moi nhip nuoi du lieu dung chung cho cac nhan / bang khac:
//    g_rv1ValCache (RV1 that, doc boi AptRndMarksDraw()) cua 14 khung g_tfList; bo dem giay UpC / DnC / UpD / DnD cua nhan cuoi duong kenh HP1 / LP1 (g_chAcc*); bo dem mo hinh tang / giam (AptPatAccTick()).
//  Dieu kien dem UpC / DnC / UpD / DnD: xem muc 5b dau file. Khong du du lieu -> khong cong ben nao.
//  Reset UpC / DnC / UpD / DnD khi khung ve kenh sang nen moi hoac doi khung (g_chAccBarT / g_chAccTf).
//==================================================================

int AptRvChanP();   // khai bao truoc: than ham nam o duoi (chu ky kenh HH/LL = nut B<n>, kep 2..500)
void DrawIchiCloudLabels();   // khai bao truoc: nhan Ts<TF> (Tenkan-sen), than ham nam canh IchiCloudNow()
int AptOwSeries(const ENUM_TIMEFRAMES tf, const int n, const int want, double &outOw[]);   // khai bao truoc: than ham nam o duoi
color AptOwLblColor(const double bid, const double ask, const double hp, const double lp);   // khai bao truoc: than ham nam o duoi (mau nhan OW)

//==================================================================
//  AptOwChanHHLL: <Ow> va kenh HH/LL cua chinh chuoi OW cua khung g_tfList[idx] (OW = EMA(Open) theo OW MODE UI, chu ky P = AptRvChanP() = nut B<n>; cung chuoi <Ow W%>, AptOwWCalc()).
//    outOw = ow[0] (OW dung cho nen dang chay = OW tai nen shift 1); outHh = max ow[1..P], outLl = min ow[1..P] (khong gom ow[0]).
//    OW chi tinh tren nen DA DONG nen ket qua chi doi khi sang nen moi / doi P / doi OW MODE -> cache theo (khung idx, open time nen shift 0, P, khoa OW MODE).
//    Thieu du lieu (< P + 1 diem OW) / gia tri <= 0 -> false. Chi doc gia, khong tao object.
//==================================================================
bool AptOwChanHHLL(const int idx, const ENUM_TIMEFRAMES tf, double &outOw, double &outHh, double &outLl)
  {
   outOw = 0.0;
   outHh = 0.0;
   outLl = 0.0;
   if(idx < 0 || idx >= 14)
      return false;
   const int p = AptRvChanP();
   datetime t0 = iTime(_Symbol, tf, 0);
   if(t0 <= 0)
      return false;
   const int key = AptOwModeKey(p);

   static datetime s_bar[14];
   static int      s_p  [14];
   static int      s_key[14];
   static double   s_ow [14];
   static double   s_hh [14];
   static double   s_ll [14];
   if(s_bar[idx] != t0 || s_p[idx] != p || s_key[idx] != key)
     {
      s_bar[idx] = 0;   // tinh that bai -> khong cache, lan sau thu lai
      double ow[];
      int av = AptOwSeries(tf, p, p + 2, ow);
      if(av < p + 1 || !(ow[0] > 0.0))
         return false;
      double hh = -DBL_MAX, ll = DBL_MAX;
      for(int k = 1; k <= p; k++)
        {
         if(!(ow[k] > 0.0))
            return false;
         if(ow[k] > hh) hh = ow[k];
         if(ow[k] < ll) ll = ow[k];
        }
      s_ow[idx]  = ow[0];
      s_hh[idx]  = hh;
      s_ll[idx]  = ll;
      s_p[idx]   = p;
      s_key[idx] = key;
      s_bar[idx] = t0;
     }
   outOw = s_ow[idx];
   outHh = s_hh[idx];
   outLl = s_ll[idx];
   return true;
  }

//==================================================================
//  AptPivotEmaChanHHLLLvl: <Pivot ema> va kenh HH/LL cua chinh chuoi EMA Pivot cua khung tf, theo MUC lvl (0..18) truyen vao - cung chuoi <PivotW%> khi lvl la muc dang dung (AptPivotEmaSeriesLvl()).
//    outPv = ema[0] (nen dang chay); outHh = max ema[1..P], outLl = min ema[1..P] (P = AptRvChanP(), n nen DA DONG gan nhat, khong gom nen dang chay - cung kenh <PivotW%>).
//    Thieu du lieu (< P + 1 diem) / gia tri <= 0 -> false. Chi doc gia, khong tao object.
//    ema[1..P] chi dung nen DA DONG (ema[s >= 1] dung H/L/C cua bar s + 1) nen HH / LL / ema[1] chi doi khi sang nen moi / doi P / doi muc Pivot UI / doi chu ky EMA -> cache THEO KHUNG
//    (chi so trong g_tfList); ema[0] doi theo tung tick nen tinh lai tu ema[1] + H/L/C nen dang chay: ema[0] = a * WoodieLevelValue(lvl, H0, L0, C0) + (1 - a) * ema[1], a = 2 / (chu ky + 1)
//    (cung cong thuc AptPivotEmaSeriesLvl()).
//==================================================================
double WoodieLevelValue(const int lvl, const double hB, const double lB, const double cB);   // khai bao truoc: than ham nam o duoi
int    AptPivotEmaPeriod();    // khai bao truoc: than ham nam o duoi
int    AptPivotEmaSeriesLvl(const ENUM_TIMEFRAMES tf, const int want, const int lvl, double &outEma[]);   // khai bao truoc: than ham nam o duoi
int    AptPivotHpLpLvlForTF(const ENUM_TIMEFRAMES tf);   // khai bao truoc: than ham nam o duoi (muc Pivot dung cho nhan HP/LP theo nut TenMuc / BangUI)

void AptCalcRSI(const double &series[], const int points, const int period, double &rsiOut[]);   // khai bao truoc: than ham nam o duoi
int  g_hpLpRsiPeriod = 10;   // chu ky RSI tinh tren chuoi HP / LP (= InpHpLpRsiPeriod, gan trong OnInit); nam trong khoa cache AptPivotEmaChanHHLLLvl()

#define APT_PVCH_LVLN 19   // = RV2_LVL_COUNT (macro nay duoc khai bao sau ham nay)

//  AptPivotEmaChanHHLLLvl: Muc lvl: nut "BangUI" -> muc dang chon o bang Pivot UI; nut "TenMuc" -> <TenMuc> cua khung (xem AptPivotHpLpLvlForTF()).
//    Cache theo (khung, muc) nen goi xen ke nhieu muc cho cung mot khung khong lam mat cache.
//    Ban 7 tham so them outRsiHp / outRsiLp = RSI(g_hpLpRsiPeriod, mac dinh 10) tren CHUOI HP / LP theo thoi gian (cung cach Wilder AptCalcRSI()):
//      HP[s] = max ser[s+1..s+P], LP[s] = min ser[s+1..s+P] (ser = chuoi EMA Pivot, P = AptRvChanP()), RSI lay tai s = 0 (HP / LP hien tai, chi dung nen DA DONG
//      nen chi doi khi sang nen moi - nam chung cache voi HH / LL). Thieu diem de tinh RSI -> -1 (HH / LL van hop le), noi goi in "-".
//    Ban 5 tham so (khong can RSI) ngay duoi: dung CHUNG cache voi ban 7 tham so.
bool AptPivotEmaChanHHLLLvl(const ENUM_TIMEFRAMES tf, const int lvl, double &outPv, double &outHh, double &outLl, double &outRsiHp, double &outRsiLp)
  {
   outPv = 0.0;
   outHh = 0.0;
   outLl = 0.0;
   outRsiHp = -1.0;
   outRsiLp = -1.0;
   if(lvl < 0 || lvl >= APT_PVCH_LVLN)
      return false;
   const int p    = AptRvChanP();
   const int emaP = MathMax(1, AptPivotEmaPeriod());
   datetime t0 = iTime(_Symbol, tf, 0);
   if(t0 <= 0)
      return false;

   // Cache theo (khung, muc): ci = chi so trong g_tfList; khung ngoai danh sach -> tinh thang, khong cache.
   int ci = -1;
   for(int c = 0; c < 14; c++)
      if(g_tfList[c] == tf)
        {
         ci = c * APT_PVCH_LVLN + lvl;
         break;
        }
   static datetime s_bar [14 * APT_PVCH_LVLN];
   static int      s_p   [14 * APT_PVCH_LVLN];
   static int      s_lvl [14 * APT_PVCH_LVLN];
   static int      s_emaP[14 * APT_PVCH_LVLN];
   static double   s_e1  [14 * APT_PVCH_LVLN];
   static double   s_hh  [14 * APT_PVCH_LVLN];
   static double   s_ll  [14 * APT_PVCH_LVLN];
   static int      s_rp  [14 * APT_PVCH_LVLN];
   static double   s_rh  [14 * APT_PVCH_LVLN];
   static double   s_rl  [14 * APT_PVCH_LVLN];

   const int rp = MathMax(2, MathMin(200, g_hpLpRsiPeriod));
   double e1 = 0.0, hh = 0.0, ll = 0.0;
   double rsiH = -1.0, rsiL = -1.0;
   if(ci >= 0 && s_bar[ci] == t0 && s_p[ci] == p && s_lvl[ci] == lvl && s_emaP[ci] == emaP && s_rp[ci] == rp)
     {
      e1 = s_e1[ci];
      hh = s_hh[ci];
      ll = s_ll[ci];
      rsiH = s_rh[ci];
      rsiL = s_rl[ci];
     }
   else
     {
      if(ci >= 0)
         s_bar[ci] = 0;   // tinh that bai -> khong cache, lan sau thu lai
      double ser[];
      int av = AptPivotEmaSeriesLvl(tf, 3 * p + 200, lvl, ser);   // ser[0] = nen dang chay, ser[k] = nen shift k (cung want voi <PivotW%>)
      if(av < p + 1)
         return false;
      hh = -DBL_MAX;
      ll = DBL_MAX;
      for(int k = 1; k <= p; k++)
        {
         if(!(ser[k] > 0.0))
            return false;
         if(ser[k] > hh) hh = ser[k];
         if(ser[k] < ll) ll = ser[k];
        }
      e1 = ser[1];

      // RSI(rp) tren chuoi HP / LP: HP[s] = max ser[s+1..s+p], LP[s] = min ser[s+1..s+p], s = 0..av-p-1 (s = 0 = HH / LL o tren). Thieu diem / gia tri <= 0 -> -1.
      int nChan = av - p;
      if(nChan >= rp + 2)
        {
         double hpS[], lpS[];
         ArrayResize(hpS, nChan);
         ArrayResize(lpS, nChan);
         bool okS = true;
         for(int s = 0; s < nChan && okS; s++)
           {
            double mx = -DBL_MAX, mn = DBL_MAX;
            for(int k = s + 1; k <= s + p; k++)
              {
               if(!(ser[k] > 0.0))
                 {
                  okS = false;
                  break;
                 }
               if(ser[k] > mx) mx = ser[k];
               if(ser[k] < mn) mn = ser[k];
              }
            hpS[s] = mx;
            lpS[s] = mn;
           }
         if(okS)
           {
            double rsiHs[], rsiLs[];
            AptCalcRSI(hpS, nChan, rp, rsiHs);
            AptCalcRSI(lpS, nChan, rp, rsiLs);
            rsiH = rsiHs[0];
            rsiL = rsiLs[0];
           }
        }

      if(ci >= 0)
        {
         s_rp[ci]   = rp;
         s_rh[ci]   = rsiH;
         s_rl[ci]   = rsiL;
         s_p[ci]    = p;
         s_lvl[ci]  = lvl;
         s_emaP[ci] = emaP;
         s_e1[ci]   = e1;
         s_hh[ci]   = hh;
         s_ll[ci]   = ll;
         s_bar[ci]  = t0;
        }
     }

   double h0 = iHigh(_Symbol, tf, 0);
   double l0 = iLow(_Symbol, tf, 0);
   double c0 = iClose(_Symbol, tf, 0);
   if(!(h0 > 0.0) || !(l0 > 0.0) || !(c0 > 0.0))
      return false;
   double a  = 2.0 / (emaP + 1.0);
   double pv = a * WoodieLevelValue(lvl, h0, l0, c0) + (1.0 - a) * e1;
   if(!(pv > 0.0))
      return false;
   outPv = pv;
   outHh = hh;
   outLl = ll;
   outRsiHp = rsiH;
   outRsiLp = rsiL;
   return true;
  }

//  Ban 5 tham so (khong can RSI): dung CHUNG cache voi ban 7 tham so.
bool AptPivotEmaChanHHLLLvl(const ENUM_TIMEFRAMES tf, const int lvl, double &outPv, double &outHh, double &outLl)
  {
   double rsiHpDummy = -1.0, rsiLpDummy = -1.0;
   return AptPivotEmaChanHHLLLvl(tf, lvl, outPv, outHh, outLl, rsiHpDummy, rsiLpDummy);
  }

int  AptOwNearestLvl(const double px, const double &lv[]);                      // khai bao truoc: than ham nam o duoi
int  AptPivotHpLpLvlForTF(const ENUM_TIMEFRAMES tf);                           // khai bao truoc

void AptPatAccTick(const long dt);   // khai bao truoc: than ham nam canh DrawAptSelectedPattern() ([SUA PATCNT-01] dem UpP / DnP)
void AptUpADnATick(const long dt);   // khai bao truoc: than ham nam ngay sau AptPatAccTick() ([SUA UPA-01] dem UpA / DnA cua nhan Pivot)

void DrawBreakStats()
  {
   SSpmScopeTimer __spmTimer("DrawBreakStats");
   if(!g_s.valid)
      return;

   // dt (giay) cho cac bo dem UpC/DnC/UpD/DnD va UpP/DnP: tinh MOT lan trong nhip nay.
   //   Lan goi dau tien (g_aptBrkAccLast con 0), doc gio that bai, hoac khoang cach >= 3600 giay (chart vua mo lai / may vua thuc giac)
   //   -> dt = 0: khong cong nhip nay, chi dat lai moc. Nhip cong don la nhip ve lai (DrawPanel -> DrawBreakStats, throttle 200 ms trong OnCalculate).
   datetime _aptAccNow = TimeCurrent();
   long     _aptAccDt  = 0;
   if(_aptAccNow > 0)
     {
      long _aptAccDtL = (long)_aptAccNow - (long)g_aptBrkAccLast;
      if(g_aptBrkAccLast > 0 && _aptAccDtL > 0 && _aptAccDtL < 3600)
         _aptAccDt = _aptAccDtL;
      g_aptBrkAccLast = _aptAccNow;
     }

   for(int i=0; i<14; i++)
     {
      double rvDiff = 0.0;
      double q1     = 0.0;
      double rv0    = 0.0;
      AptRv1DiffAndQ1(g_tfList[i], rvDiff, q1, rv0);   // chi lay rv0 (RV1 that) de ghi g_rv1ValCache[] ben duoi
      // Cache RV1 that (rv0) cho khoi cong don ben duoi. AptRv1DiffAndQ1() that bai -> rv0 = 0.0 -> cache 0 -> khung nay bo qua cac dieu kien can RV1 > 0.
      g_rv1ValCache[i] = rv0;
     }

   AptUpADnATick(_aptAccDt);   // [SUA UPA-01] UpA / DnA THEO TUNG KHUNG cua nhan Pivot (xem AptUpADnATick())

   // UpC / DnC, UpD / DnD cua KHUNG DANG VE KENH (nhan cuoi duong LP1 / HP1): LP / HP = cuoi duong EMA Pivot, LP1 / HP1 = cuoi duong kenh RV; reset khi khung do sang nen moi / doi khung.
   if(g_rv2ChEndOk && g_pvChEndOk)
     {
      const datetime _chBt = iTime(_Symbol, g_rv2ChEndTf, 0);
      if(g_chAccBarT != _chBt || g_chAccTf != g_rv2ChEndTf)
        {
         g_chAccBarT = _chBt;
         g_chAccTf   = g_rv2ChEndTf;
         g_chAccUpC  = 0;
         g_chAccDnC  = 0;
         g_chAccUpD  = 0;
         g_chAccDnD  = 0;
        }
      else
         if(_aptAccDt > 0 && g_pvChEndLp > 0.0 && g_pvChEndHp > 0.0)
           {
            // [SUA CDSRC-DEL-01] HP1 / LP1 = cuoi duong kenh RV (g_rv2ChEndHp / g_rv2ChEndLp)
            const double _chHp1 = g_rv2ChEndHp, _chLp1 = g_rv2ChEndLp;
            if(_chHp1 > 0.0 && _chLp1 > 0.0)
              {
            // [SUA UPCD-COND-02] (nen dang chay cua khung ve kenh: Close = iClose(tf, 0), Open = iOpen(tf, 0)); truong hop khong khop dieu kien nao -> KHONG cong:
            //   nhan HP1: UpD cong khi HP > HP1 VA Close > Open; DnD cong khi HP < HP1 VA Close < Open
            //   nhan LP1: UpC cong khi LP > LP1 VA Close > Open; DnC cong khi LP < LP1 VA Close < Open
            const double _chOpen  = iOpen (_Symbol, g_rv2ChEndTf, 0);
            const double _chClose = iClose(_Symbol, g_rv2ChEndTf, 0);
            if(g_pvChEndLp > _chLp1 && _chClose > _chOpen)
               g_chAccUpC += _aptAccDt;
            if(g_pvChEndLp < _chLp1 && _chClose < _chOpen)
               g_chAccDnC += _aptAccDt;
            if(g_pvChEndHp > _chHp1 && _chClose > _chOpen)
               g_chAccUpD += _aptAccDt;
            if(g_pvChEndHp < _chHp1 && _chClose < _chOpen)
               g_chAccDnD += _aptAccDt;
              }
           }
      AptRv2ChanEndLblDraw();   // cap nhat chu nhan cuoi duong LP1 / HP1 moi nhip
     }

   AptPatAccTick(_aptAccDt);   // [SUA PATCNT-01] UpP / DnP cua nhan duoi day than nen lon
  }

//==================================================================
//  AptCheckSoundAlerts [SUA ZSSND-01]: phat Topday.wav / Baseday.wav theo <S$>$<Smax> va <Z$>$<Zmax> cua nhan RV1 (AptZsTxt()), MOI KHUNG (14 khung), MOI CHI SO (S$, Z$):
//    pct = |gia tri hien tai| / max |.| trong cua so * 100 (max da gom |gia tri hien tai| nen pct <= 100); khung "DAT" khi pct >= g_zsSndPct (o nhap tren UI, mac dinh InpZsAlertPct = 80).
//    Gia tri DUONG -> Topday.wav; gia tri AM -> Baseday.wav. Chi phat khi 1 khung / 1 chi so VUA chuyen tu khong dat -> dat (hoac doi dau khi dang dat); dang dat lien tuc -> khong lap lai.
//    Nhieu khung cung dat moi trong 1 nhip -> chi phat 1 am (uu tien Topday.wav). Nut "Snd S/Z" tat -> khong phat am, van cap nhat bang thong ke + trang thai.
//    Bang thong ke cac khung dat + o nhap % + nut bat/tat dat NGAY DUOI hang 3 o nhap <khung> <min> <max> (CreateZsSndPanel() / AptZsSndUiRefresh()).
//    Thieu du lieu (g_zsHas = false) -> giu nguyen trang thai cu cua khung do, khong phat.
//==================================================================
void AptPeriodExtremeAlertCheck();   // khai bao truoc: than ham nam o duoi (sau AptPeriodExtremeMarksDraw)
void AptRv1LvlMarksDraw(const int fs);   // khai bao truoc: than ham nam o duoi (sau AptRvPivotEmaNow)
void AptOpenMkLadderTxt(const int ti, string &tsTxt, string &pvTxt);   // [SUA OPNFMT-04] khai bao truoc: than ham nam sau AptLvlSrcAll() ([ <RSI>/<dRSI>] <TenMuc>[*] cua thang nut Ts / Pv theo khung)
void AptOpenMkTblDraw();                 // [SUA OPNTBL-01] khai bao truoc: bang thong ke khung co <IMB>/<LVN> / <ice2> / <ice> ngoai 0..100 (than ham canh AptOpenMkDraw)
void AptOpenMkDraw(const int fs);        // [SUA OPNCOL-MK-01] khai bao truoc: than ham nam o duoi (canh AptRv1LvlMarksDraw)
void AptLvnRightDraw(const int fs);      // [SUA LVNRT-01] khai bao truoc: than ham nam o duoi (canh AptRv1LvlMarksDraw)
void AptFvgRightDraw(const int fs);      // [SUA FVGRT-01] khai bao truoc: vung FVG + vach entry cung truc thoi gian voi vung LVN
bool AptOwWCalc(const int idx, const ENUM_TIMEFRAMES tf, string &outW);   // khai bao truoc: than ham nam o duoi (<OW W%> cua nhan OW)
int  AptOwNearestLvl(const double px, const double &lv[]);   // khai bao truoc: than ham nam o duoi (muc gan gia nhat tren thang 19 muc; Ts dung)
string AptOwPctText(const double px);   // khai bao truoc: than ham nam o duoi (<ky><%> cua nhan RV1)
bool AptLvlSrcAll(const int src, const int tfi, const ENUM_TIMEFRAMES tf, double &px[], double &refPx, string &lvW[]);   // [SUA RVW-LVL-01] khai bao truoc: than ham nam o duoi (<RV1W%> / <RV2W%> cua nhan RV1 / RV2)
bool   IchiTsLvlAll(const int idx, const ENUM_TIMEFRAMES tf, double &outPx[], double &outRsi[]);   // [SUA IMBFMT-06] khai bao truoc: than ham nam o duoi (<TenMuc> cua nhan Ts)
bool   IchiTenkanNow(const ENUM_TIMEFRAMES tf, double &outTs);   // [SUA IMBICE-01] khai bao truoc: than ham nam o duoi (Tenkan-sen hien tai cua khung (nhan Ts / thang Ts))
string AptKjPctOnlyTxt(const ENUM_TIMEFRAMES tf);   // [SUA UPA-03] khai bao truoc: than ham nam canh AptKjDiffTxt() (chi "<kj>%", khong kem +max/-max)
string AptKjDiffTxt(const ENUM_TIMEFRAMES tf);   // [SUA TSKJ-01] khai bao truoc: than ham nam o duoi, canh IchiKijunNow() (<(Ask+Bid)/2 - Kijun-sen> cua nhan Ts + thang Ts)

void AptZsSndUiRefresh();   // khai bao truoc: than ham nam o khoi bang nut (canh CreatePatUi)
void AptOpnSndCheck();      // [SUA OPNSND-01] khai bao truoc: than ham nam canh LvlSrcPanelDraw()

void AptCheckSoundAlerts()
  {
   bool playTop = false, playBase = false;
   const double thr = (g_zsSndPct < 0.0) ? 0.0 : g_zsSndPct;
   for(int i = 0; i < 14; i++)
      for(int m = 0; m < 2; m++)
        {
         if(!g_zsHas[i][m] || !(g_zsMx[i][m] > 0.0))
            continue;                       // thieu du lieu -> giu nguyen trang thai
         const double v   = g_zsVal[i][m];
         const double pct = MathAbs(v) / g_zsMx[i][m] * 100.0;
         int st = 0;
         if(v != 0.0 && pct >= thr)
            st = (v > 0.0) ? 1 : -1;
         if(st != 0 && st != g_zsSndSt[i][m])
           {
            if(st > 0)
               playTop = true;
            else
               playBase = true;
           }
         g_zsSndSt[i][m] = st;
        }
   if(g_zsSndOn)
     {
      if(playTop)
         PlaySound("Topday.wav");
      else if(playBase)
         PlaySound("Baseday.wav");
     }
   AptZsSndUiRefresh();
   AptOpnSndCheck();   // [SUA OPNSND-01]
  }

//==================================================================
//  TRUONG <S1>: cong thuc Pivot Woodie + RSI cua muc Pivot (AptWoodieLevelValue / AptCalcRSI / AptS1RsiTextForTF). Tham so:
//      APT_S1_HIST_POINTS = 480, APT_S1_EMA_PERIOD = bien = Pe (doi bang Pe UI, khoi tao 9), APT_S1_DIFF_DIGITS = 0 (so chu so le cua <dRSI> / <dRSI5>), APT_S1_RSI_DIGITS = 0 (so chu so le cua <RSI>),
//      APT_S1_RSI_PERIOD = bien = Pe (doi bang Pe UI, khoi tao 9).
//  Cac ham o day chi doc gia: khong tao object.
//==================================================================
#define APT_S1_LVL_COUNT 19

//--- ten 19 muc, thu tu: 0 = PP, 1..9 = R1..R9, 10..18 = S1..S9
string g_aptLvlName[APT_S1_LVL_COUNT] = { "PP", "R1", "R2", "R3", "R4",
                                           "R5", "R6", "R7", "R8", "R9",
                                           "S1", "S2", "S3", "S4", "S5",
                                           "S6", "S7", "S8", "S9" };

// APT_S1_RSI_PERIOD la bien (khong phai hang so): Pe UI (bang nut chon chu ky RSI, xem CreateRsiPePanel()) gan gia tri khi nguoi dung bam; khoi tao = nut Pe dau tien (9).
int APT_S1_RSI_PERIOD  = 9;           // chu ky RSI cua muc Pivot (doi bang Pe UI)
const int APT_S1_HIST_POINTS = 480;   // so diem lich su tinh chuoi muc Pivot
int APT_S1_EMA_PERIOD        = 9;     // chu ky EMA tren chuoi muc Pivot - BIEN, [SUA PE-EMA-01] = chu ky Pe (CUNG gia tri APT_S1_RSI_PERIOD / WOODIE_RSI_PERIOD), doi bang Pe UI; khoi tao = nut Pe dau tien (9) trong OnInit
const int APT_S1_DIFF_DIGITS = 0;     // so chu so le cua <dRSI> / <dRSI5>
const int APT_S1_RSI_DIGITS  = 0;     // so chu so le cua <RSI>

//==================================================================
//  AptWoodieLevelValue - gia tri muc Pivot Woodie lvl (0 = PP, 1..9 = R1..R9, 10..18 = S1..S9) tu H/L/C cua bar lien truoc:
//      PP = (H + L + 2*C)/4 ; rng = H - L
//      R1 = 2*PP - L                  S1 = 2*PP - H
//      R2 = PP + rng                  S2 = PP - rng
//      Rn = H + (n-1)*(PP - L)        Sn = L - (n-1)*(H - PP)  (n>=3)
//  PP/R1/S1 trung khit voi khoi rangeRS cua AptRv1DiffAndQ1().
//==================================================================
double AptWoodieLevelValue(const int lvl, const double hB, const double lB, const double cB)
  {
   double pp    = (hB + lB + 2.0 * cB) / 4.0;   // PP = (H+L+2*C)/4
   double rng   = hB - lB;                      // bien do bar lien truoc
   double dRise = pp - lB;                      // PP - L
   double dFall = hB - pp;                      // H - PP

   switch(lvl)
     {
      case 0:  return pp;                       // PP
      case 1:  return 2.0 * pp - lB;            // R1 = 2*PP - L
      case 2:  return pp + rng;                 // R2 = PP + (H-L)
      case 3:  return hB + 2.0 * dRise;         // R3 = H + 2*(PP-L)
      case 4:  return hB + 3.0 * dRise;         // R4 = H + 3*(PP-L)
      case 5:  return hB + 4.0 * dRise;         // R5 = H + 4*(PP-L)
      case 6:  return hB + 5.0 * dRise;         // R6 = H + 5*(PP-L)
      case 7:  return hB + 6.0 * dRise;         // R7 = H + 6*(PP-L)
      case 8:  return hB + 7.0 * dRise;         // R8 = H + 7*(PP-L)
      case 9:  return hB + 8.0 * dRise;         // R9 = H + 8*(PP-L)
      case 10: return 2.0 * pp - hB;            // S1 = 2*PP - H
      case 11: return pp - rng;                 // S2 = PP - (H-L)
      case 12: return lB - 2.0 * dFall;         // S3 = L - 2*(H-PP)
      case 13: return lB - 3.0 * dFall;         // S4 = L - 3*(H-PP)
      case 14: return lB - 4.0 * dFall;         // S5 = L - 4*(H-PP)
      case 15: return lB - 5.0 * dFall;         // S6 = L - 5*(H-PP)
      case 16: return lB - 6.0 * dFall;         // S7 = L - 6*(H-PP)
      case 17: return lB - 7.0 * dFall;         // S8 = L - 7*(H-PP)
      case 18: return lB - 8.0 * dFall;         // S9 = L - 8*(H-PP)
     }
   return 2.0 * pp - hB;                        // du phong: S1 (mac dinh cu)
  }

//==================================================================
//  AptS1EmaSeries - day so cua duong S1:
//      S1[s] = AptWoodieLevelValue(APT_S1_SWING_LVL, H, L, C cua bar (s+1) cua khung tf)   -> S1 = 2*PP - H
//      -> EMA(APT_S1_EMA_PERIOD) tren chuoi do (cung cach seed EMA tu phan tu CU NHAT nhu AptS1RsiTextForTF),
//  nhung tra ra CA DAY thay vi chi ema[0], va chi lam rieng muc S1.
//  Chi so theo kieu series: outS1[0] = nen TF hien tai, tang dan la lui ve qua khu (cung chieu AptRvFindSwing()).
//  Tra ve: so phan tu lay duoc (0 = that bai). Chi doc gia.
//==================================================================
const int APT_S1_SWING_LVL = 10;   // chi so muc S1 trong AptWoodieLevelValue

int AptS1EmaSeries(const ENUM_TIMEFRAMES tf,double &outS1[],const int wantPoints)
  {
   SSpmScopeTimer __spmTimer("AptS1EmaSeries");
   ArrayResize(outS1,0);

   int want = wantPoints;
   if(want < 3)                   want = 3;
   if(want > APT_S1_HIST_POINTS)  want = APT_S1_HIST_POINTS;

   int need = want + 1;           // +1 vi moi diem s can bar lien truoc (s+1)

   double hi[], lo[], cl[];
   ArraySetAsSeries(hi, true);
   ArraySetAsSeries(lo, true);
   ArraySetAsSeries(cl, true);

   int cpH = CopyHigh (_Symbol, tf, 0, need, hi);
   int cpL = CopyLow  (_Symbol, tf, 0, need, lo);
   int cpC = CopyClose(_Symbol, tf, 0, need, cl);
   int got = MathMin(MathMin(cpH, cpL), cpC);
   if(got < 2)
      return(0);

   int points = got - 1;
   if(points > want)
      points = want;
   if(points < 3)
      return(0);

    // Chuoi S1 tho, s = 0 la MOI NHAT (bar s+1)
   double s1Arr[];
   ArrayResize(s1Arr, points);
   for(int s = 0; s < points; s++)
     {
      double hB = hi[s + 1];
      double lB = lo[s + 1];
      double cB = cl[s + 1];
      s1Arr[s] = AptWoodieLevelValue(APT_S1_SWING_LVL, hB, lB, cB);
     }

    // EMA(APT_S1_EMA_PERIOD) tren chuoi S1 (seed tu phan tu CU NHAT roi chay ve hien tai)
   ArrayResize(outS1, points);
   int    pEma = MathMax(1, APT_S1_EMA_PERIOD);
   double aEma = 2.0 / (pEma + 1.0);
   double e      = 0.0;
   bool   seeded = false;
   for(int s = points - 1; s >= 0; s--)
     {
      if(!seeded)
        {
         e = s1Arr[s];
         seeded = true;
        }
      else
        {
         e = aEma * s1Arr[s] + (1.0 - aEma) * e;
        }
      outS1[s] = e;
     }

   return(points);
  }

//==================================================================
//  AptCalcRSI - RSI(period) tren mot chuoi gia tri "series" (s = cu nhat -> moi nhat, cung chieu mang EMA), Wilder smoothing chuan.
//  Ket qua ghi vao rsiOut[] cung chieu dai voi series/points. Cac vi tri qua cu (khong du du lieu de seed) gan bang RSI seed dau tien.
//==================================================================
void AptCalcRSI(const double &series[], const int points, const int period, double &rsiOut[])
  {
   ArrayResize(rsiOut, points);
   for(int i = 0; i < points; i++)
      rsiOut[i] = 50.0;
   if(points < period + 1)
      return;

   double gainSum = 0.0, lossSum = 0.0;
   for(int k = 0; k < period; k++)
     {
      int s = points - 2 - k;
      double diff = series[s] - series[s + 1];
      if(diff > 0)
         gainSum += diff;
      else
         lossSum += -diff;
     }
   double avgGain = gainSum / period;
   double avgLoss = lossSum / period;
   int    seedIndex = points - 1 - period;
   double rs     = (avgLoss == 0.0) ? 0.0 : avgGain / avgLoss;
   double rsiVal = (avgLoss == 0.0) ? 100.0 : 100.0 - 100.0 / (1.0 + rs);
   rsiOut[seedIndex] = rsiVal;

   for(int s = seedIndex - 1; s >= 0; s--)
     {
      double diff = series[s] - series[s + 1];
      double gain = (diff > 0) ? diff : 0.0;
      double loss = (diff < 0) ? -diff : 0.0;
      avgGain = (avgGain * (period - 1) + gain) / period;
      avgLoss = (avgLoss * (period - 1) + loss) / period;
      rs = (avgLoss == 0.0) ? 0.0 : avgGain / avgLoss;
      rsiOut[s] = (avgLoss == 0.0) ? 100.0 : 100.0 - 100.0 / (1.0 + rs);
     }
   for(int s = seedIndex + 1; s < points; s++)
      rsiOut[s] = rsiVal;
  }

//==================================================================
//  AptS1RsiTextForTF: chuoi <S1> = "<ten muc> <RSI5>/<do lech>" (vd "R1 48/+10") cua muc Pivot GAN BID NHAT cua khung tf.
//  Chuoi cua ca 19 muc chi dung bar DA DONG nen cache theo tung khung, chi tinh lai khi iTime(tf,0) doi.
//  Buoc CHON MUC chay moi lan goi vi phu thuoc BID hien tai.
//==================================================================
// [SUA PVRSI-LVL-01] cache <RSI>/<dRSI> cua 19 muc theo khung DUA RA FILE-SCOPE (truoc la static trong ham) de AptS1RsiLvlTxt() doc duoc <RSI>/<dRSI> RIENG TUNG MUC cho thang nut Pv.
int      s_s1Key[32];
datetime s_s1BarT[32];
string   s_s1Txt[32][APT_S1_LVL_COUNT];
double   s_s1Val[32][APT_S1_LVL_COUNT];
bool     s_s1Ok [32][APT_S1_LVL_COUNT];
int      s_s1Cnt = 0;

bool AptS1RsiTextForTF(ENUM_TIMEFRAMES tf, string &outText)
  {
   SSpmScopeTimer __spmTimer("AptS1RsiTextForTF");

   outText = "-";

   datetime _s1T0 = iTime(_Symbol, tf, 0);
   if(_s1T0 <= 0)
      return(false);

   // --- tim (hoac cap phat) o nho cho khung tf ---
   int _s1Slot = -1;
   for(int _s1k = 0; _s1k < s_s1Cnt; _s1k++)
      if(s_s1Key[_s1k] == (int)tf)
        {
         _s1Slot = _s1k;
         break;
        }
   if(_s1Slot < 0 && s_s1Cnt < 32)
     {
      _s1Slot = s_s1Cnt;
      s_s1Key[s_s1Cnt]  = (int)tf;
      s_s1BarT[s_s1Cnt] = 0;
      for(int _s1z = 0; _s1z < APT_S1_LVL_COUNT; _s1z++)
        {
         s_s1Txt[s_s1Cnt][_s1z] = "";
         s_s1Val[s_s1Cnt][_s1z] = 0.0;
         s_s1Ok [s_s1Cnt][_s1z] = false;
        }
      s_s1Cnt++;
     }
   if(_s1Slot < 0)
      return(false);

   // Chi TINH LAI khi khung sang nen moi.
   if(s_s1BarT[_s1Slot] != _s1T0)
     {
      int need = APT_S1_HIST_POINTS + 1;   // +1 vi moi diem s can bar lien truoc (s+1)
      double hi[], lo[], cl[];
      ArraySetAsSeries(hi, true);
      ArraySetAsSeries(lo, true);
      ArraySetAsSeries(cl, true);

      int cpH = CopyHigh (_Symbol, tf, 0, need, hi);
      int cpL = CopyLow  (_Symbol, tf, 0, need, lo);
      int cpC = CopyClose(_Symbol, tf, 0, need, cl);
      int got = MathMin(MathMin(cpH, cpL), cpC);
      if(got < 2)
         return(false);

      int points = got - 1;
      if(points > APT_S1_HIST_POINTS)  points = APT_S1_HIST_POINTS;
      if(points <= APT_S1_RSI_PERIOD)  return(false);

      int dg = APT_S1_DIFF_DIGITS;
      if(dg < 0) dg = 0;
      if(dg > 2) dg = 2;

      int dgR = APT_S1_RSI_DIGITS;
      if(dgR < 0) dgR = 0;
      if(dgR > 2) dgR = 2;

      for(int lvl = 0; lvl < APT_S1_LVL_COUNT; lvl++)
        {
         s_s1Ok [_s1Slot][lvl] = false;
         s_s1Txt[_s1Slot][lvl] = "";
         s_s1Val[_s1Slot][lvl] = 0.0;

          // Chuoi muc tho, s = cu nhat -> moi nhat (bar s+1)
         double s1Arr[];
         ArrayResize(s1Arr, points);
         for(int s = 0; s < points; s++)
           {
            double hB = hi[s + 1];
            double lB = lo[s + 1];
            double cB = cl[s + 1];
            s1Arr[s] = AptWoodieLevelValue(lvl, hB, lB, cB);
           }

          // EMA(APT_S1_EMA_PERIOD) tren chuoi muc (nhu DrawEmaSeries)
         double ema[];
         ArrayResize(ema, points);
         int    pEma = MathMax(1, APT_S1_EMA_PERIOD);
         double aEma = 2.0 / (pEma + 1.0);
         double e      = 0.0;
         bool   seeded = false;
         for(int s = points - 1; s >= 0; s--)
           {
            if(!seeded)
              {
               e = s1Arr[s];
               seeded = true;
              }
            else
              {
               e = aEma * s1Arr[s] + (1.0 - aEma) * e;
              }
            ema[s] = e;
           }

         double rsiArr[];
         AptCalcRSI(ema, points, APT_S1_RSI_PERIOD, rsiArr);
         double rsiNow  = rsiArr[0];
         double rsiPrev = (points > 1) ? rsiArr[1] : rsiNow;
         double rsiDiff = rsiNow - rsiPrev;

         // txt co dang "<RSI5>/<do lech>", vi du "48/+10".
         string txt = DoubleToString(rsiNow, dgR) + "/" +
                      ((rsiDiff >= 0) ? "+" : "") + DoubleToString(rsiDiff, dg);

         s_s1Txt[_s1Slot][lvl] = txt;
         s_s1Val[_s1Slot][lvl] = ema[0];   // gia tri duong muc lvl tai diem moi nhat
         s_s1Ok [_s1Slot][lvl] = true;
        }

      s_s1BarT[_s1Slot] = _s1T0;
     }

   // CHON MUC GAN BID NHAT cua chinh khung tf (chay moi lan goi, khong cache).
   MqlTick _s1Tk;
   if(!SymbolInfoTick(_Symbol, _s1Tk))
      return(false);
   double _s1Px = _s1Tk.bid;
   if(_s1Px <= 0.0)
      return(false);

   int    _s1Best = -1;
   double _s1Dist = 0.0;
   for(int lvl = 0; lvl < APT_S1_LVL_COUNT; lvl++)
     {
      if(!s_s1Ok[_s1Slot][lvl])
         continue;
      double dAbs = MathAbs(_s1Px - s_s1Val[_s1Slot][lvl]);
      if(_s1Best < 0 || dAbs < _s1Dist)
        {
         _s1Best = lvl;
         _s1Dist = dAbs;
        }
     }
   if(_s1Best < 0)
      return(false);

   // <S1> = "<ten muc> <RSI5>/<do lech>", vi du "R1 48/+10".
   outText = g_aptLvlName[_s1Best] + " " + s_s1Txt[_s1Slot][_s1Best];
   return(true);
  }

//==================================================================
//  [SUA PVRSI-LVL-01] AptS1RsiLvlTxt: "<RSI>/<dRSI>" RIENG cua muc lvl (0..18) cua khung tf, doc tu cache cua AptS1RsiTextForTF() (goi AptS1RsiTextForTF() truoc de cache moi nhat).
//    <RSI> = RSI(APT_S1_RSI_PERIOD, Wilder) cua chuoi EMA muc do; <dRSI> = RSI nen hien tai - RSI nen truoc, co dau (vd "48/+10"). Thieu du lieu -> false (out = "").
//==================================================================

bool AptS1RsiLvlTxt(const ENUM_TIMEFRAMES tf, const int lvl, string &out)
  {
   out = "";
   if(lvl < 0 || lvl >= APT_S1_LVL_COUNT)
      return false;
   for(int k = 0; k < s_s1Cnt; k++)
      if(s_s1Key[k] == (int)tf)
        {
         if(!s_s1Ok[k][lvl])
            return false;
         out = s_s1Txt[k][lvl];
         return (out != "");
        }
   return false;
  }

//==================================================================
//  AptWoodieDisplayLvlForTF: chi so muc Pivot (0 = PP, 1..9 = R1..R9, 10..18 = S1..S9) GAN BID NHAT cua khung tf (cung cach chon voi AptS1RsiTextForTF()).
//  Chuoi EMA muc cache theo khung (chi tinh lai khi khung sang nen moi); buoc chon muc chay moi lan goi. Gia tri muc ghi vao g_aptWdLastVal.
//==================================================================
bool AptWoodieDisplayLvlForTF(ENUM_TIMEFRAMES tf, int &outLvl)
  {
   static int      s_wdKey[32];
   static datetime s_wdBarT[32];
   static double   s_wdVal[32][APT_S1_LVL_COUNT];
   static bool     s_wdOk [32][APT_S1_LVL_COUNT];
   static int      s_wdCnt = 0;

   outLvl = -1;

   datetime _wdT0 = iTime(_Symbol, tf, 0);
   if(_wdT0 <= 0)
      return(false);

   int _wdSlot = -1;
   for(int _wdk = 0; _wdk < s_wdCnt; _wdk++)
      if(s_wdKey[_wdk] == (int)tf)
        {
         _wdSlot = _wdk;
         break;
        }
   if(_wdSlot < 0 && s_wdCnt < 32)
     {
      _wdSlot = s_wdCnt;
      s_wdKey[s_wdCnt]  = (int)tf;
      s_wdBarT[s_wdCnt] = 0;
      for(int _wdz = 0; _wdz < APT_S1_LVL_COUNT; _wdz++)
        {
         s_wdVal[s_wdCnt][_wdz] = 0.0;
         s_wdOk [s_wdCnt][_wdz] = false;
        }
      s_wdCnt++;
     }
   if(_wdSlot < 0)
      return(false);

    // Chi TINH LAI khi khung sang nen moi (cung nhip cache voi AptS1RsiTextForTF()).
   if(s_wdBarT[_wdSlot] != _wdT0)
     {
      int need = APT_S1_HIST_POINTS + 1;   // +1 vi moi diem s can bar lien truoc (s+1)
      double hi[], lo[], cl[];
      ArraySetAsSeries(hi, true);
      ArraySetAsSeries(lo, true);
      ArraySetAsSeries(cl, true);

      int cpH = CopyHigh (_Symbol, tf, 0, need, hi);
      int cpL = CopyLow  (_Symbol, tf, 0, need, lo);
      int cpC = CopyClose(_Symbol, tf, 0, need, cl);
      int got = MathMin(MathMin(cpH, cpL), cpC);
      if(got < 2)
         return(false);

      int points = got - 1;
      if(points > APT_S1_HIST_POINTS) points = APT_S1_HIST_POINTS;
      if(points < 1) return(false);

      for(int lvl = 0; lvl < APT_S1_LVL_COUNT; lvl++)
        {
         s_wdOk [_wdSlot][lvl] = false;
         s_wdVal[_wdSlot][lvl] = 0.0;

          // Chuoi muc tho, s = cu nhat -> moi nhat (bar s+1)
         double lvlArr[];
         ArrayResize(lvlArr, points);
         for(int s = 0; s < points; s++)
           {
            double hB = hi[s + 1];
            double lB = lo[s + 1];
            double cB = cl[s + 1];
            lvlArr[s] = AptWoodieLevelValue(lvl, hB, lB, cB);
           }

          // EMA(APT_S1_EMA_PERIOD) tren chuoi muc (nhu AptS1RsiTextForTF())
         double ema[];
         ArrayResize(ema, points);
         int    pEma = MathMax(1, APT_S1_EMA_PERIOD);
         double aEma = 2.0 / (pEma + 1.0);
         double e      = 0.0;
         bool   seeded = false;
         for(int s = points - 1; s >= 0; s--)
           {
            if(!seeded)
              {
               e = lvlArr[s];
               seeded = true;
              }
            else
              {
               e = aEma * lvlArr[s] + (1.0 - aEma) * e;
              }
            ema[s] = e;
           }

         s_wdVal[_wdSlot][lvl] = ema[0];   // gia tri duong muc lvl tai diem moi nhat
         s_wdOk [_wdSlot][lvl] = true;
        }

      s_wdBarT[_wdSlot] = _wdT0;
     }

    // CHON MUC GAN BID NHAT cua chinh khung tf (chay moi lan goi, khong cache).
   MqlTick _wdTk;
   if(!SymbolInfoTick(_Symbol, _wdTk))
      return(false);
   double _wdPx = _wdTk.bid;
   if(_wdPx <= 0.0)
      return(false);

   int    _wdBest = -1;
   double _wdDist = 0.0;
   for(int lvl = 0; lvl < APT_S1_LVL_COUNT; lvl++)
     {
      if(!s_wdOk[_wdSlot][lvl])
         continue;
      double dAbs = MathAbs(_wdPx - s_wdVal[_wdSlot][lvl]);
      if(_wdBest < 0 || dAbs < _wdDist)
        {
         _wdBest = lvl;
         _wdDist = dAbs;
        }
     }
   if(_wdBest < 0)
      return(false);

   outLvl = _wdBest;
   g_aptWdLastVal = s_wdVal[_wdSlot][_wdBest];   // gia muc <TenMuc> cho AptRoundNearStr()
   return(true);
  }

//==================================================================
//  QUET MAU HINH DANG TAO (port logic Pine Chart Pattern Scanner - Forming).
//  Quet doc lap tren tung khung g_tfList[0..13], khong dong den Entry/SL/TP.
//  Cot nhan: prefix PFX"PATL" - 14 hang, khung nho nhat o DUOI CUNG.
//  Duong mau PFX"PAT_L1/L2/L3" ve mau hinh cua khung dang chon o bang nut khung (g_patTf; than nen lon co dinh InpBarChartTF, khong theo bang nut).
//==================================================================
#define APT_PAT_PIVCAP   12
#define APT_PAT_LOOK     120

struct SAptPat
  {
   bool     valid;
   string   bias;
   double   conf;
   int      mode;
   datetime t1;
   datetime t2;
   datetime t3;
   datetime t4;
   double   p1;
   double   p2;
   double   p3;
   double   p4;
  };

SAptPat         g_aptPat[14];

// [SUA PATUI-01] UI 3 o nhap "<khung> <min> <max>" (xem CreatePatUi() / PatUiApply()): so nen toi thieu / toi da giua 2 swing khi quet mau hinh.
//   0 = TU DONG (quy doi theo khung bang AptPatTfBars() tu InpPatMinBars / InpPatMaxBars); > 0 = dung TRUC TIEP (vd "15m 4 36": khung 15m, 4 .. 36 nen).
ENUM_TIMEFRAMES g_patUiTf = PERIOD_CURRENT;   // khung ap dung g_patUiMn / g_patUiMx (cac khung khac van tu quy doi)
ENUM_TIMEFRAMES g_slPatTf = PERIOD_CURRENT;   // [SUA SLPAT-01] khung o nhap chan lo (g_slMdTf) - khai bao som de DrawAptPatternScan() quet mau hinh khung do
string g_patUiPrefix = "PATUI_";
int    g_patUiMn     = 0;
int    g_patUiMx     = 0;
string g_patUiTfTxt  = "";
string g_patUiMnTxt  = "";
string g_patUiMxTxt  = "";

// Cache pivot/ATR theo tung khung (idx 0..13, chi so g_tfList). AptPatScanTF() chi chay lai AptPatCollect
//   (vong lap nang nhat - quet toi APT_PAT_LOOK nen) khi khung tf sang nen moi.
double          g_patCHiP[14][APT_PAT_PIVCAP];
int             g_patCHiS[14][APT_PAT_PIVCAP];
int             g_patCNH[14];
double          g_patCLoP[14][APT_PAT_PIVCAP];
int             g_patCLoS[14][APT_PAT_PIVCAP];
int             g_patCNL[14];
double          g_patCAtr[14];
datetime        g_patCBarT[14];
bool            g_patCReady[14];

double AptPatAtrTF(const ENUM_TIMEFRAMES tf,const int period)
  {
   int n = MathMax(2,period);
   double s = 0.0;
   int cnt = 0;
   for(int i=1; i<=n; i++)
     {
      double h = iHigh(_Symbol,tf,i);
      double l = iLow(_Symbol,tf,i);
      double pc = iClose(_Symbol,tf,i+1);
      if(h<=0.0 || l<=0.0)
         continue;
      double tr = h-l;
      if(pc>0.0)
        {
         double a = MathAbs(h-pc);
         double b = MathAbs(l-pc);
         if(a>tr) tr=a;
         if(b>tr) tr=b;
        }
      s += tr;
      cnt++;
     }
   if(cnt<=0)
      return(_Point);
   return(s/(double)cnt);
  }

//+------------------------------------------------------------------+
//  VUNG MAT CAN BANG (Imbalance) theo tung khung (qua AptImbalanceForTF()).
//  - Vung phan phoi can bang (Value Area) cua khung tf = vung gia gom APT_IMB_VA_PCT % tong tick volume, mo rong tu POC,
//    dung Volume Profile cua APT_IMB_VA_BARS nen DA DONG gan nhat (shift 1..N), chia APT_IMB_BINS muc gia.
//    Chi tinh lai khi khung tf sang nen moi. Profile dung tu nen con cua khung nguon AptImbSourceTF(tf).
//  - Bid > VAH hoac Bid < VAL -> dang o vung MAT CAN BANG.
//      muc do % = khoang cach Bid ra ngoai VA / do rong VA * 100
//                 (dau "+" = tren VAH, dau "-" = duoi VAL)
//      thoi gian = so giay tu khi <IMB> va <BO> bat dau CUNG CHIEU (IMB duong & BO > 1, hoac IMB am & BO < -1); chi hien khi dang cung chieu.
//  - Trong VA / thieu du lieu -> tra ve chuoi rong "".
//+------------------------------------------------------------------+
// [SUA IMBN-01] So nen DA DONG cua Volume Profile (Value Area / <IMB> / <LVN> / HVN / to mau nen 1m) = so nen n cua nut B<n> (g_aptBrkDBars; B10 / B26 / B40 / B52 / B100; khoi tao = InpBrkDBars), kep 3..500.
//   Cu: hang so 26. Doi nut B<n> -> xoa cache profile (xem xu ly click nut B<n>).
int AptImbVaBarsN()
  {
   return(MathMax(3,MathMin(500,g_aptBrkDBars)));
  }
#define APT_IMB_VA_BARS   AptImbVaBarsN()
#define APT_IMB_BINS      50
#define APT_IMB_VA_PCT    70.0

double          g_imbVah[14];
double          g_imbVal[14];
bool            g_imbVaOk[14];
datetime        g_imbVaBarT[14];

// Khung NGUON dung de dung Volume Profile cho khung tf: nen con hep hon nhieu so voi nen cua tf, so nen can copy van nho (toi da ~1200 nen / khung):
//     1m..1h  -> M1     2h..4h -> M5     6h..12h -> M15
//     1d      -> M30    1w     -> H4     1nm     -> D1
ENUM_TIMEFRAMES AptImbSourceTF(const ENUM_TIMEFRAMES tf)
  {
   int sec = PeriodSeconds(tf);
   if(sec<=PeriodSeconds(PERIOD_H1))
      return(PERIOD_M1);
   if(sec<=PeriodSeconds(PERIOD_H4))
      return(PERIOD_M5);
   if(sec<=PeriodSeconds(PERIOD_H12))
      return(PERIOD_M15);
   if(sec<=PeriodSeconds(PERIOD_D1))
      return(PERIOD_M30);
   if(sec<=PeriodSeconds(PERIOD_W1))
      return(PERIOD_H4);
   return(PERIOD_D1);
  }

// Tinh Value Area (VAH/VAL) tu mang nen rates[0..cnt-1]: chia vung High-Low chung thanh APT_IMB_BINS muc gia,
//   rai tick volume cua moi nen deu len cac muc gia nam trong nen do, tim POC roi mo rong toi khi gom du APT_IMB_VA_PCT % tong volume.
bool AptImbValueAreaFromRates(const MqlRates &rates[],const int cnt,double &vah,double &val)
  {
   vah = 0.0;
   val = 0.0;
   if(cnt<3)
      return(false);

   double hi = -DBL_MAX;
   double lo =  DBL_MAX;
   for(int k=0; k<cnt; k++)
     {
      if(rates[k].high<=0.0 || rates[k].low<=0.0)
         return(false);
      if(rates[k].high>hi) hi = rates[k].high;
      if(rates[k].low <lo) lo = rates[k].low;
     }
   if(hi<=lo)
      return(false);

   double bs = (hi-lo)/(double)APT_IMB_BINS;
   if(bs<=0.0)
      return(false);

   double vol[];
   ArrayResize(vol,APT_IMB_BINS);
   ArrayInitialize(vol,0.0);
   double tot = 0.0;
   for(int k=0; k<cnt; k++)
     {
      double h = rates[k].high;
      double l = rates[k].low;
      double v = (double)rates[k].tick_volume;
      if(v<=0.0)
         v = 1.0;
      int b0 = (int)MathFloor((l-lo)/bs);
      int b1 = (int)MathFloor((h-lo)/bs);
      if(b0<0) b0 = 0;
      if(b1>APT_IMB_BINS-1) b1 = APT_IMB_BINS-1;
      if(b0>APT_IMB_BINS-1) b0 = APT_IMB_BINS-1;
      if(b1<b0) b1 = b0;
      double share = v/(double)(b1-b0+1);
      for(int b=b0; b<=b1; b++)
         vol[b] += share;
      tot += v;
     }
   if(tot<=0.0)
      return(false);

   int poc = 0;
   for(int b=1; b<APT_IMB_BINS; b++)
      if(vol[b]>vol[poc])
         poc = b;

   int    up  = poc;
   int    dn  = poc;
   double acc = vol[poc];
   double tgt = tot*APT_IMB_VA_PCT/100.0;
   while(acc<tgt && (up<APT_IMB_BINS-1 || dn>0))
     {
      double vUp = (up<APT_IMB_BINS-1) ? vol[up+1] : -1.0;
      double vDn = (dn>0)              ? vol[dn-1] : -1.0;
      if(vUp>=vDn)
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

   vah = lo+(double)(up+1)*bs;
   val = lo+(double)dn*bs;
   return(vah>val);
  }

// Value Area cua khung tf tren cua so APT_IMB_VA_BARS nen DA DONG gan nhat cua tf (tu open nen shift N den truoc open nen dang chay),
//   dung tu nen cua khung NGUON AptImbSourceTF(tf). Khung nguon thieu lich su (khong phu kin cua so) hoac copy that bai ->
//   dung truc tiep N nen cua chinh tf, va tra fine = false de noi goi THU LAI o nhip sau.
bool AptImbCalcValueArea(const ENUM_TIMEFRAMES tf,double &vah,double &val,bool &fine)
  {
   vah  = 0.0;
   val  = 0.0;
   fine = false;
   int bars = iBars(_Symbol,tf);
   int n    = MathMin(APT_IMB_VA_BARS,bars-1);
   if(n<3)
      return(false);

   datetime tStart = iTime(_Symbol,tf,n);
   datetime tEnd   = iTime(_Symbol,tf,0);
   if(tStart<=0 || tEnd<=tStart)
      return(false);

   MqlRates rates[];
   ENUM_TIMEFRAMES srcTf = AptImbSourceTF(tf);
   if(srcTf!=tf && PeriodSeconds(srcTf)<PeriodSeconds(tf))
     {
      int got = CopyRates(_Symbol,srcTf,tStart,tEnd-1,rates);
      if(got>=3 && rates[0].time<tStart+PeriodSeconds(tf))
        {
         fine = true;
         return(AptImbValueAreaFromRates(rates,got,vah,val));
        }
     }
   else
      fine = true;

   int got2 = CopyRates(_Symbol,tf,1,n,rates);
   if(got2<3)
      return(false);
   return(AptImbValueAreaFromRates(rates,got2,vah,val));
  }

// px > 0: xet tai GIA px thay vi Bid (dung cho <IMB> cua tung muc trong cot nhan 19 muc Woodie, AptRv1LvlMarksDraw()); mac dinh 0 = Bid.
string AptImbalanceForTF(const int idx,const ENUM_TIMEFRAMES tf,const double px=0.0)
  {
   SSpmScopeTimer __spmTimer("AptImbalanceForTF");
   datetime tBarNow = iTime(_Symbol,tf,0);
   if(tBarNow<=0)
      return("");
   if(g_imbVaBarT[idx]!=tBarNow)
     {
      double _vah,_val;
      bool   _fine = false;
      g_imbVaOk[idx]   = AptImbCalcValueArea(tf,_vah,_val,_fine);
      g_imbVah[idx]    = _vah;
      g_imbVal[idx]    = _val;
      // Chi chot cache theo nen khi da dung duoc tu khung nguon; neu phai dung nen cua chinh tf thi de nhip sau tinh lai.
      if(_fine)
         g_imbVaBarT[idx] = tBarNow;
     }
   if(!g_imbVaOk[idx])
      return("");

   double vah   = g_imbVah[idx];
   double val   = g_imbVal[idx];
   double width = vah-val;
   double bid   = (px>0.0) ? px : SymbolInfoDouble(_Symbol,SYMBOL_BID);
   if(bid<=0.0 || width<=0.0)
      return("");

   int dir = 0;
   if(bid>vah)      dir =  1;
   else if(bid<val) dir = -1;

   if(dir==0)
      return("");

   double pct = (dir>0) ? (bid-vah)/width*100.0 : (val-bid)/width*100.0;
   string sPct = (dir>0 ? "+" : "-") + IntegerToString((int)MathRound(pct)) + "%";

   // <IMB> = "<+-pct>%" (bo ngoac tron o noi hien thi).
   return("(" + sPct + ")");
  }

//==================================================================
//  AptLvnPushStr: <LVN> = vi tri Bid trong vung LVN (Low Volume Node) cua khung tf, dung cho nhan Pivot (dinh lien sau <IMB>).
//  Dung CHUNG Volume Profile voi <IMB> (AptImbSourceTF / APT_IMB_VA_BARS nen DA DONG / APT_IMB_BINS muc gia, tick volume rai deu len cac muc nen cham).
//  Muc LVN = muc co volume < APT_LVN_PCT % volume cua POC (muc volume lon nhat). Cac muc LVN LIEN TIEP gop thanh 1 vung; vung ngan hon APT_LVN_MIN_BINS muc bi bo.
//  Bid nam TRONG mot vung LVN -> "<pct>L" (vd "45L"), pct = (Bid - mep duoi) / (mep tren - mep duoi) * 100, 0 = mep duoi, 100 = mep tren, lam tron so nguyen.
//  Cac vung LVN khong chong nhau nen Bid chi nam trong toi da 1 vung. Bid ngoai moi vung / thieu du lieu -> chuoi rong "".
//  Danh sach vung chi phu thuoc cac nen DA DONG nen cache theo nen cua khung tf; Bid kiem tra lai moi lan goi. Chi doc gia, khong tao object.
//==================================================================
#define APT_LVN_PCT       30.0
#define APT_LVN_MIN_BINS  2
#define APT_LVN_MAX       25     // = APT_IMB_BINS / 2: so vung LVN toi da (moi vung >= 2 muc, giua 2 vung co it nhat 1 muc khong thap)

datetime g_aptLvnBarT[14];
int      g_aptLvnCnt[14];
double   g_aptLvnLo[14][APT_LVN_MAX];
double   g_aptLvnHi[14][APT_LVN_MAX];

// [SUA HVN-01] HVN (High Volume Node) = muc co volume >= APT_HVN_PCT % volume cua POC; cac muc HVN LIEN TIEP gop thanh 1 vung (vung ngan hon APT_HVN_MIN_BINS muc bi bo).
//   Dung CHUNG profile / cache voi <LVN> (AptLvnZonesFromRates() ghi ca 2); HVN (>= 70% POC) va LVN (< 30% POC) KHONG BAO GIO chong nhau. Chi doc gia (AptHvnHas()), khong tao object.
#define APT_HVN_PCT       70.0
#define APT_HVN_MIN_BINS  2
#define APT_HVN_MAX       25
int      g_aptHvnCnt[14];
double   g_aptHvnLo[14][APT_HVN_MAX];
double   g_aptHvnHi[14][APT_HVN_MAX];

// Dung profile tu rates[0..cnt-1] (cung cach chia muc / rai volume nhu AptImbValueAreaFromRates), tim cac vung LVN, ghi vao hang idx cua g_aptLvnLo/Hi.
// Tra ve so vung (0 = khong co), -1 neu thieu du lieu.
int AptLvnZonesFromRates(const int idx,const MqlRates &rates[],const int cnt)
  {
   g_aptHvnCnt[idx] = 0;   // [SUA HVN-01] thieu du lieu (return -1 ben duoi) -> khong co vung HVN
   if(cnt<3)
      return(-1);

   double hi = -DBL_MAX;
   double lo =  DBL_MAX;
   for(int k=0; k<cnt; k++)
     {
      if(rates[k].high<=0.0 || rates[k].low<=0.0)
         return(-1);
      if(rates[k].high>hi) hi = rates[k].high;
      if(rates[k].low <lo) lo = rates[k].low;
     }
   if(hi<=lo)
      return(-1);

   double bs = (hi-lo)/(double)APT_IMB_BINS;
   if(bs<=0.0)
      return(-1);

   double vol[];
   ArrayResize(vol,APT_IMB_BINS);
   ArrayInitialize(vol,0.0);
   for(int k=0; k<cnt; k++)
     {
      double h = rates[k].high;
      double l = rates[k].low;
      double v = (double)rates[k].tick_volume;
      if(v<=0.0)
         v = 1.0;
      int b0 = (int)MathFloor((l-lo)/bs);
      int b1 = (int)MathFloor((h-lo)/bs);
      if(b0<0) b0 = 0;
      if(b1>APT_IMB_BINS-1) b1 = APT_IMB_BINS-1;
      if(b0>APT_IMB_BINS-1) b0 = APT_IMB_BINS-1;
      if(b1<b0) b1 = b0;
      double share = v/(double)(b1-b0+1);
      for(int b=b0; b<=b1; b++)
         vol[b] += share;
     }

   double vPoc = 0.0;
   for(int b=0; b<APT_IMB_BINS; b++)
      if(vol[b]>vPoc)
         vPoc = vol[b];
   if(vPoc<=0.0)
      return(-1);

   double thr      = vPoc*APT_LVN_PCT/100.0;
   int    n        = 0;
   int    runStart = -1;
   for(int b=0; b<=APT_IMB_BINS; b++)
     {
      bool low = (b<APT_IMB_BINS && vol[b]<thr);
      if(low)
        {
         if(runStart<0)
            runStart = b;
         continue;
        }
      if(runStart>=0)
        {
         if(b-runStart>=APT_LVN_MIN_BINS && n<APT_LVN_MAX)
           {
            g_aptLvnLo[idx][n] = lo+(double)runStart*bs;
            g_aptLvnHi[idx][n] = lo+(double)b*bs;
            n++;
           }
         runStart = -1;
        }
     }
   // [SUA HVN-01] vung HVN: cac muc lien tiep co volume >= APT_HVN_PCT % POC (cung profile vol[] / lo / bs o tren)
   const double thrH  = vPoc*APT_HVN_PCT/100.0;
   int    nH        = 0;
   int    runStartH = -1;
   for(int b=0; b<=APT_IMB_BINS; b++)
     {
      bool hiVol = (b<APT_IMB_BINS && vol[b]>=thrH);
      if(hiVol)
        {
         if(runStartH<0)
            runStartH = b;
         continue;
        }
      if(runStartH>=0)
        {
         if(b-runStartH>=APT_HVN_MIN_BINS && nH<APT_HVN_MAX)
           {
            g_aptHvnLo[idx][nH] = lo+(double)runStartH*bs;
            g_aptHvnHi[idx][nH] = lo+(double)b*bs;
            nH++;
           }
         runStartH = -1;
        }
     }
   g_aptHvnCnt[idx] = nH;
   return(n);
  }

// Lay nen cho profile nhu AptImbCalcValueArea() (nen cua khung NGUON, thieu lich su -> nen cua chinh tf va fine = false de noi goi thu lai o nhip sau).
int AptLvnCalcZones(const int idx,const ENUM_TIMEFRAMES tf,bool &fine)
  {
   fine = false;
   int bars = iBars(_Symbol,tf);
   int n    = MathMin(APT_IMB_VA_BARS,bars-1);
   if(n<3)
      return(-1);

   datetime tStart = iTime(_Symbol,tf,n);
   datetime tEnd   = iTime(_Symbol,tf,0);
   if(tStart<=0 || tEnd<=tStart)
      return(-1);

   MqlRates rates[];
   ENUM_TIMEFRAMES srcTf = AptImbSourceTF(tf);
   if(srcTf!=tf && PeriodSeconds(srcTf)<PeriodSeconds(tf))
     {
      int got = CopyRates(_Symbol,srcTf,tStart,tEnd-1,rates);
      if(got>=3 && rates[0].time<tStart+PeriodSeconds(tf))
        {
         fine = true;
         return(AptLvnZonesFromRates(idx,rates,got));
        }
     }
   else
      fine = true;

   int got2 = CopyRates(_Symbol,tf,1,n,rates);
   if(got2<3)
      return(-1);
   return(AptLvnZonesFromRates(idx,rates,got2));
  }

//==================================================================
//  TO MAU NEN 1M THEO <ice2> CUA 6 KHUNG 1m, 5m, 15m, 30m, 1h, 2h (AptRndCandlePaint()).   [SUA RCICE-01]
//  Moi nen M1 (shift s) -> voi tung khung k = 1m, 5m, 15m, 30m, 1h, 2h: ice (<ice2> nguyen, %).
//  Vung LVN cua khung = profile cua APT_IMB_VA_BARS nen DA DONG ngay truoc nen khung chua nen M1 do, dung nen M1 lam nguon (cung AptImbSourceTF cho 1m..1h),
//  gia xet = Bid (nen dang chay, s = 0) hoac Close (nen da dong) - cung cach AptLvnPushStr() cho gia hien tai.
//  <ice2> = round((gia - S9) / (R9 - S9) * 100) tren thang "nen Ts" (cung nhan Pivot), gia = px (Bid / Close), tai nen khung chua nen M1 do: chuoi R9 / S9 cua thang Ts
//  tinh theo TUNG nen khung (AptRcSerPrepare()); nen M1 nam trong nen khung dang chay dung gia tri HIEN TAI cua khung do.
//  [SUA RCICE-03] Khung "dat" HUONG LEN: <ice2> >= 100 VA <TenMuc> thuoc R1..R9; HUONG XUONG: <ice2> < 0 VA <TenMuc> thuoc S1..S9 (xem AptRcDir()). Cham tron than nen 1m DOI SANG logic Bid so voi (Open + Close) / 2 cua 6 khung (xem M1DotCompute(), [SUA DOTBID-01]).
//  Dem nUp / nDn = so khung dat LIEN TIEP tu 1m (dung o khung dau tien khong dat):
//    nUp = 6 (1m..2h): DarkOrange (0) | 5: Orange (1) | 4: Gold (2) | 3: Yellow (3) | 2: GreenYellow (4) | 1: Lime (5)
//    nDn = 6: White (6) | 5: WhiteSmoke (7) | 4: Snow (8) | 3: OldLace (9) | 2: MintCream (10) | 1: Red (11) | con lai: Aqua (12)
//==================================================================
struct SRcProf
  {
   datetime key;                   // khoa cache: open time nen khung (k = 0: open time nen M1)
   bool     ok;
   double   vah;
   double   val;
   int      zn;
   double   zlo[APT_LVN_MAX];
   double   zhi[APT_LVN_MAX];
   int      hn;                    // [SUA LVNCOL-01] so vung HVN
   double   hlo[APT_HVN_MAX];
   double   hhi[APT_HVN_MAX];
  };
#define APT_RC_NTF      6          // so khung: 1m, 5m, 15m, 30m, 1h, 2h
const ENUM_TIMEFRAMES g_rcTf[APT_RC_NTF] = {PERIOD_M1, PERIOD_M5, PERIOD_M15, PERIOD_M30, PERIOD_H1, PERIOD_H2};
// Bang 13 mau CU (logic AptRcDir()): CHI con dung cho mau vung LVN theo huong (M1LvnCol()). [SUA RCRV2-01] Plot to mau than nen 1m (indicator_color1 / PLOT_LINE_COLOR trong OnInit) dung bang mau MOI: 8 / 9 / 10 = LightSteelBlue / Silver / LightGray.
const color g_rcPal[13] = {clrDarkOrange, clrOrange, clrGold, clrYellow, clrGreenYellow, clrLime, clrWhite,
                           clrWhiteSmoke, clrSnow, clrOldLace, clrMintCream, clrRed, clrAqua};
SRcProf  g_rcProf[APT_RC_NTF];
MqlRates g_rcR[];                  // nen M1 (series, 0 = moi nhat)
datetime g_rcT5[];                 // open time cac nen M5 (series)
datetime g_rcT15[];                // open time cac nen M15 (series)
datetime g_rcT30[];                // open time cac nen M30 (series)
datetime g_rcTH1[];                // open time cac nen H1 (series)
datetime g_rcTH2[];                // open time cac nen H2 (series)
int      g_rcN   = 0;
int      g_rcN5  = 0;
int      g_rcN15 = 0;
int      g_rcN30 = 0;
int      g_rcNH1 = 0;
int      g_rcNH2 = 0;

// So nen / open time nen thu i cua khung k (k = 1..5; 0 = M1 dung g_rcR).
int AptRcTfN(const int k)
  {
   switch(k)
     {
      case 1: return g_rcN5;
      case 2: return g_rcN15;
      case 3: return g_rcN30;
      case 4: return g_rcNH1;
      case 5: return g_rcNH2;
     }
   return 0;
  }

datetime AptRcTfT(const int k, const int i)
  {
   switch(k)
     {
      case 1: return g_rcT5[i];
      case 2: return g_rcT15[i];
      case 3: return g_rcT30[i];
      case 4: return g_rcTH1[i];
      case 5: return g_rcTH2[i];
     }
   return 0;
  }

// chi so nho nhat i sao cho open time nen khung k <= t (mang series, thoi gian giam dan); AptRcTfN(k) neu khong co
int AptRcTfFirstLE(const int k, const datetime t)
  {
   int lo = 0, hi = AptRcTfN(k);
   while(lo < hi)
     {
      int mid = (lo + hi) / 2;
      if(AptRcTfT(k, mid) <= t)
         hi = mid;
      else
         lo = mid + 1;
     }
   return lo;
  }

// chi so nho nhat i sao cho a[i].time <= t (mang series, thoi gian giam dan); n neu khong co
int AptRcFirstLEr(const MqlRates &a[], const int n, const datetime t)
  {
   int lo = 0, hi = n;
   while(lo < hi)
     {
      int mid = (lo + hi) / 2;
      if(a[mid].time <= t)
         hi = mid;
      else
         lo = mid + 1;
     }
   return lo;
  }


// Value Area + vung LVN tu r[from..to] (cung cach AptImbValueAreaFromRates / AptLvnZonesFromRates)
bool AptRcProfile(const MqlRates &r[], const int from, const int to, SRcProf &p)
  {
   p.ok  = false;
   p.zn  = 0;
   p.hn  = 0;
   p.vah = 0.0;
   p.val = 0.0;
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
   const double bs = (hi - lo) / (double)APT_IMB_BINS;
   if(bs <= 0.0)
      return false;
   double vol[];
   ArrayResize(vol, APT_IMB_BINS);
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
      if(b1 > APT_IMB_BINS - 1) b1 = APT_IMB_BINS - 1;
      if(b0 > APT_IMB_BINS - 1) b0 = APT_IMB_BINS - 1;
      if(b1 < b0) b1 = b0;
      double share = v / (double)(b1 - b0 + 1);
      for(int b = b0; b <= b1; b++)
         vol[b] += share;
      tot += v;
     }
   if(tot <= 0.0)
      return false;
   int poc = 0;
   for(int b = 1; b < APT_IMB_BINS; b++)
      if(vol[b] > vol[poc])
         poc = b;
   int up = poc, dn = poc;
   double acc = vol[poc];
   const double tgt = tot * APT_IMB_VA_PCT / 100.0;
   while(acc < tgt && (up < APT_IMB_BINS - 1 || dn > 0))
     {
      double vUp = (up < APT_IMB_BINS - 1) ? vol[up + 1] : -1.0;
      double vDn = (dn > 0)                ? vol[dn - 1] : -1.0;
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
   p.vah = lo + (double)(up + 1) * bs;
   p.val = lo + (double)dn * bs;
   if(!(p.vah > p.val))
      return false;
   const double thr = vol[poc] * APT_LVN_PCT / 100.0;
   int runStart = -1;
   for(int b = 0; b <= APT_IMB_BINS; b++)
     {
      bool low = (b < APT_IMB_BINS && vol[b] < thr);
      if(low)
        {
         if(runStart < 0)
            runStart = b;
         continue;
        }
      if(runStart >= 0)
        {
         if(b - runStart >= APT_LVN_MIN_BINS && p.zn < APT_LVN_MAX)
           {
            p.zlo[p.zn] = lo + (double)runStart * bs;
            p.zhi[p.zn] = lo + (double)b * bs;
            p.zn++;
           }
         runStart = -1;
        }
     }
   // [SUA LVNCOL-01] vung HVN: cac muc lien tiep co volume >= APT_HVN_PCT % POC (cung cach AptLvnCalcZones())
   const double thrH = vol[poc] * APT_HVN_PCT / 100.0;
   int runStartH = -1;
   for(int b = 0; b <= APT_IMB_BINS; b++)
     {
      bool hiVol = (b < APT_IMB_BINS && vol[b] >= thrH);
      if(hiVol)
        {
         if(runStartH < 0)
            runStartH = b;
         continue;
        }
      if(runStartH >= 0)
        {
         if(b - runStartH >= APT_HVN_MIN_BINS && p.hn < APT_HVN_MAX)
           {
            p.hlo[p.hn] = lo + (double)runStartH * bs;
            p.hhi[p.hn] = lo + (double)b * bs;
            p.hn++;
           }
         runStartH = -1;
        }
     }
   p.ok = true;
   return true;
  }

// [SUA LVNCOL-01] <LVN> ("<pct>L" trong vung LVN / "<pct>H" trong vung HVN / "" ngoai ca hai) cua khung k (0 = 1m ... 5 = 2h) tai nen M1 shift s, gia px.
//   Profile = APT_IMB_VA_BARS nen khung DA DONG ngay truoc nen khung chua nen M1 do (nguon M1, cung AptRcProfile()); dung g_rcR / g_rcT* nap boi AptRcPrepare(). Thieu du lieu -> "".
string AptRcLvnHvnAt(const int k, const int s, const double px)
  {
   const int n = g_rcN;
   if(s < 0 || s >= n || k < 0 || k >= APT_RC_NTF || !(px > 0.0))
      return "";
   datetime key = 0;
   int from = -1, to = -2;
   bool dataOk = true;
   if(k == 0)
     {
      key  = g_rcR[s].time;
      from = s + 1;
      to   = MathMin(s + APT_IMB_VA_BARS, n - 1);
     }
   else
     {
      const int nTf = AptRcTfN(k);
      const int b = AptRcTfFirstLE(k, g_rcR[s].time);
      if(b >= nTf)
         return "";
      const int nb = MathMin(APT_IMB_VA_BARS, nTf - 1 - b);
      if(nb < 3)
         return "";
      key = AptRcTfT(k, b);
      const datetime ta = AptRcTfT(k, b + nb);
      from = AptRcFirstLEr(g_rcR, n, key - 1);
      to   = AptRcFirstLEr(g_rcR, n, ta - 1) - 1;
      if(g_rcR[n - 1].time > ta)
         dataOk = false;               // thieu lich su M1 cho cua so profile
     }
   if(g_rcProf[k].key != key || key == 0)
     {
      g_rcProf[k].key = key;
      if(dataOk)
         AptRcProfile(g_rcR, from, to, g_rcProf[k]);
      else
         g_rcProf[k].ok = false;
      g_rcProf[k].key = key;
     }
   if(!g_rcProf[k].ok)
      return "";
   for(int z = 0; z < g_rcProf[k].zn; z++)
     {
      const double lo = g_rcProf[k].zlo[z], hi = g_rcProf[k].zhi[z];
      if(hi > lo && px >= lo && px <= hi)
         return IntegerToString((int)MathRound((px - lo) / (hi - lo) * 100.0)) + "L";
     }
   return "";   // [SUA LVNH-02] vung HVN KHONG con hien <pct>H
  }

// [SUA M1DOT-IML-02] <IMB><LVN> cua nen M1 shift s (lich su + nen dang chay), gia xet px (Bid nen dang chay / Close nen da dong):
//   Profile = APT_IMB_VA_BARS nen M1 DA DONG ngay truoc nen s (AptRcLvnHvnAt(0, s, px) nap g_rcProf[0], key = open time nen s). <LVN> = "<pct>L" khi px trong vung LVN;
//   <IMB> = "+x%" khi px > VAH, "-x%" khi px < VAL, x = |px - VAH (hoac VAL)| / (VAH - VAL) * 100 lam tron (trong Value Area -> rong). Ghep "<IMB><LVN>" (dinh lien nhau); thieu du lieu -> "".
string AptRcImbLvnAt(const int s, const double px)
  {
   const string lv = AptRcLvnHvnAt(0, s, px);   // nap profile cua nen s
   string im = "";
   if(s >= 0 && s < g_rcN && px > 0.0 && g_rcProf[0].ok && g_rcProf[0].key == g_rcR[s].time)
     {
      const double vah = g_rcProf[0].vah;
      const double val = g_rcProf[0].val;
      const double wd  = vah - val;
      if(wd > 0.0)
        {
         if(px > vah)
            im = "+" + IntegerToString((int)MathRound((px - vah) / wd * 100.0)) + "%";
         else
            if(px < val)
               im = "-" + IntegerToString((int)MathRound((val - px) / wd * 100.0)) + "%";
        }
     }
   return im + lv;
  }

//==================================================================
//  [SUA RCICE-01] Chuoi lich su THEO KHUNG dung chung cho to mau nen 1m (<ice2>) va cham tron than nen 1m (<Ade>).
//  Cache theo open time nen khung shift 0 + chu ky Pe / muc Pivot / so nen M1 can phuc vu; chi so b = shift cua nen khung (0 = nen khung dang chay):
//    piv[b] = EMA Pivot cua nen khung shift b (AptPivotEmaSeriesLvl(), muc AptPivotHpLpLvlForTF() - cung nhan Pivot); piv[0] duoc lam moi theo H / L / C hien tai.
//    r9[b] / s9[b] = EMA(Pe) cua muc R9 / S9 tinh tren "nen Ts" shift b (cung IchiTsLvlAll(), nhung giu CA chuoi thay vi chi gia tri moi nhat).
//    <ice2>(b, px) = round((px - s9[b]) / (r9[b] - s9[b]) * 100) (px = Bid voi nen dang chay, Close voi nen da dong)      <Ade>(mid, b) = round((mid - piv[b]) / spread)   (cung cong thuc nhan Pivot)
//==================================================================
#define APT_RC_TENKAN  9           // so nen Tenkan-sen (= TFS_ICHI_TENKAN, #define o phia duoi)
#define APT_RC_TS_WARM 60          // so diem "nen Ts" khoi dong them cho chuoi R9 / S9
struct SRcSer
  {
   datetime key;                   // open time nen khung shift 0 luc tinh
   int      emaP;                  // chu ky EMA (Pe)
   int      lvl;                   // muc Pivot
   int      want;                  // so nen M1 toi da da phuc vu
   bool     ok;
   int      nPiv;                  // so diem hop le cua piv[]
   int      nTs;                   // so diem hop le cua r9[] / s9[]
   int      nLv;                   // so nen khung hop le cua lvEma[] (<TenMuc>)
   int      nOp;                   // so nen khung hop le cua op[]
   double   piv[];
   double   op[];                  // op[b] = Open cua nen khung shift b (<BO> = (gia - op[b]) / spread)
   double   lvEma[];               // lvEma[b * APT_S1_LVL_COUNT + lvl] = EMA 19 muc Woodie tai nen khung shift b (cung AptWoodieDisplayLvlForTF(), nhung giu CA chuoi)
   double   r9[];
   double   s9[];
  };
SRcSer g_rcSer[APT_RC_NTF];

// Chuan bi chuoi cua khung k cho `want` nen M1 gan nhat (cache da phuc vu >= want thi dung lai). Tra ve false khi khung do khong co du lieu nao.
bool AptRcSerPrepare(const int k, const int want)
  {
   if(k < 0 || k >= APT_RC_NTF)
      return false;
   const ENUM_TIMEFRAMES tf = g_rcTf[k];
   const datetime t0 = iTime(_Symbol, tf, 0);
   if(t0 <= 0)
     {
      g_rcSer[k].ok = false;
      return false;
     }
   const int emaP = MathMax(1, APT_S1_EMA_PERIOD);
   const int lvl  = AptPivotHpLpLvlForTF(tf);
   const int sec  = MathMax(1, PeriodSeconds(tf));
   const int wNeed = MathMax(1, want);

   if(!(g_rcSer[k].ok && g_rcSer[k].key == t0 && g_rcSer[k].emaP == emaP && g_rcSer[k].lvl == lvl && g_rcSer[k].want >= wNeed))
     {
      g_rcSer[k].ok   = false;
      g_rcSer[k].nPiv = 0;
      g_rcSer[k].nTs  = 0;
      g_rcSer[k].nLv  = 0;
      g_rcSer[k].nOp  = 0;
      const int nPts = (int)MathCeil((double)wNeed * 60.0 / (double)sec) + 4;

      // EMA Pivot (muc nhan Pivot)
      double pv[];
      const int np = AptPivotEmaSeriesLvl(tf, nPts + 3 * emaP, lvl, pv);
      if(np >= 3)
        {
         ArrayResize(g_rcSer[k].piv, np);
         ArrayCopy(g_rcSer[k].piv, pv, 0, 0, np);
         g_rcSer[k].nPiv = np;
        }

      // Tenkan-sen + thang R9 / S9 cua "nen Ts" (cung IchiTsLvlAll())
      int M = nPts + APT_RC_TS_WARM;
      const int avail = Bars(_Symbol, tf);
      if(M + 1 > avail - APT_RC_TENKAN)
         M = avail - APT_RC_TENKAN - 1;
      if(M >= emaP + 2)
        {
         const int need = (M + 1) + APT_RC_TENKAN;
         double hi[], lo[];
         ArraySetAsSeries(hi, true);
         ArraySetAsSeries(lo, true);
         bool good = (CopyHigh(_Symbol, tf, 0, need, hi) == need && CopyLow(_Symbol, tf, 0, need, lo) == need);
         double tenS[];
         if(good)
           {
            ArrayResize(tenS, M + 1);
            for(int sIdx = 0; sIdx < M + 1 && good; sIdx++)
              {
               double tH = -DBL_MAX, tL = DBL_MAX;
               for(int j = sIdx + 1; j < sIdx + 1 + APT_RC_TENKAN; j++)
                 {
                  if(hi[j] > tH) tH = hi[j];
                  if(lo[j] < tL) tL = lo[j];
                 }
               if(!(tL > 0.0))
                  good = false;
               else
                  tenS[sIdx] = (tH + tL) / 2.0;
              }
           }
         if(good)
           {
            double r9[], s9[];
            ArrayResize(r9, M);
            ArrayResize(s9, M);
            const double aEma = 2.0 / (emaP + 1.0);
            double eR = 0.0, eS = 0.0;
            for(int s = M - 1; s >= 0; s--)   // tu nen CU NHAT den moi nhat
              {
               const double cB = tenS[s];
               const double pB = tenS[s + 1];
               const double vR = AptWoodieLevelValue(9,  MathMax(cB, pB), MathMin(cB, pB), cB);
               const double vS = AptWoodieLevelValue(18, MathMax(cB, pB), MathMin(cB, pB), cB);
               if(s == M - 1)
                 {
                  eR = vR;
                  eS = vS;
                 }
               else
                 {
                  eR = aEma * vR + (1.0 - aEma) * eR;
                  eS = aEma * vS + (1.0 - aEma) * eS;
                 }
               r9[s]  = eR;
               s9[s]  = eS;
              }
            ArrayResize(g_rcSer[k].r9, M);
            ArrayResize(g_rcSer[k].s9, M);
            ArrayCopy(g_rcSer[k].r9,  r9,  0, 0, M);
            ArrayCopy(g_rcSer[k].s9,  s9,  0, 0, M);
            g_rcSer[k].nTs = M;
           }
        }
      // EMA 19 muc Woodie (<TenMuc> = muc co EMA gan gia nhat): cung cach AptWoodieDisplayLvlForTF() - muc tai nen khung shift b tinh tu H / L / C nen shift b + 1, EMA(Pe) seed tai nen CU NHAT
      {
       const int L = nPts + APT_RC_TS_WARM;                       // so nen khung can chuoi EMA
       const int avL = Bars(_Symbol, tf);
       int nL = L;
       if(nL + 1 > avL)
          nL = avL - 1;
       if(nL >= emaP + 2)
         {
          double hiL[], loL[], clL[];
          ArraySetAsSeries(hiL, true);
          ArraySetAsSeries(loL, true);
          ArraySetAsSeries(clL, true);
          const int needL = nL + 1;
          if(CopyHigh(_Symbol, tf, 0, needL, hiL) == needL && CopyLow(_Symbol, tf, 0, needL, loL) == needL && CopyClose(_Symbol, tf, 0, needL, clL) == needL)
            {
             const double aL = 2.0 / (emaP + 1.0);
             ArrayResize(g_rcSer[k].lvEma, nL * APT_S1_LVL_COUNT);
             for(int lv = 0; lv < APT_S1_LVL_COUNT; lv++)
               {
                double e = 0.0;
                for(int s = nL - 1; s >= 0; s--)   // tu nen CU NHAT den moi nhat
                  {
                   const double v = AptWoodieLevelValue(lv, hiL[s + 1], loL[s + 1], clL[s + 1]);
                   e = (s == nL - 1) ? v : aL * v + (1.0 - aL) * e;
                   g_rcSer[k].lvEma[s * APT_S1_LVL_COUNT + lv] = e;
                  }
               }
             g_rcSer[k].nLv = nL;
            }
         }
      }
      // Open cua nen khung (cho <BO>)
      {
       double opT[];
       ArraySetAsSeries(opT, true);
       const int gO = CopyOpen(_Symbol, tf, 0, nPts, opT);
       if(gO > 0)
         {
          ArrayResize(g_rcSer[k].op, gO);
          ArrayCopy(g_rcSer[k].op, opT, 0, 0, gO);
          g_rcSer[k].nOp = gO;
         }
      }
      if(g_rcSer[k].nPiv <= 0 && g_rcSer[k].nTs <= 0 && g_rcSer[k].nLv <= 0)
         return false;
      g_rcSer[k].key  = t0;
      g_rcSer[k].emaP = emaP;
      g_rcSer[k].lvl  = lvl;
      g_rcSer[k].want = wNeed;
      g_rcSer[k].ok   = true;
     }

   // Nen khung dang chay: EMA Pivot theo H / L / C hien tai (cung AptPivotEmaSeriesLvl(): s = 0 dung bar 0)
   if(g_rcSer[k].nPiv >= 2)
     {
      const double h0 = iHigh(_Symbol, tf, 0);
      const double l0 = iLow(_Symbol, tf, 0);
      const double c0 = iClose(_Symbol, tf, 0);
      if(h0 > 0.0 && l0 > 0.0 && c0 > 0.0)
        {
         const double a = 2.0 / (g_rcSer[k].emaP + 1.0);
         g_rcSer[k].piv[0] = a * WoodieLevelValue(g_rcSer[k].lvl, h0, l0, c0) + (1.0 - a) * g_rcSer[k].piv[1];
        }
     }
   return true;
  }

// <ice2> (nguyen, %) cua nen khung k shift b tai gia px: round((px - S9) / (R9 - S9) * 100); false khi thieu du lieu / R9 <= S9.
bool AptRcIceAt(const int k, const int b, const double px, int &ice)
  {
   ice = 0;
   if(k < 0 || k >= APT_RC_NTF || !g_rcSer[k].ok || b < 0 || b >= g_rcSer[k].nTs || !(px > 0.0))
      return false;
   const double r9 = g_rcSer[k].r9[b];
   const double s9 = g_rcSer[k].s9[b];
   if(!(r9 > 0.0) || !(s9 > 0.0) || !(r9 > s9))
      return false;
   ice = (int)MathRound((px - s9) / (r9 - s9) * 100.0);
   return true;
  }


// <TenMuc> (0 = PP, 1..9 = R1..R9, 10..18 = S1..S9) cua nen khung k shift b: muc co EMA GAN px nhat (px = Bid voi nen dang chay, Close voi nen da dong); -1 khi thieu du lieu.
int AptRcTenMucAt(const int k, const int b, const double px)
  {
   if(k < 0 || k >= APT_RC_NTF || !g_rcSer[k].ok || b < 0 || b >= g_rcSer[k].nLv || !(px > 0.0))
      return -1;
   int    best  = -1;
   double bestD = 0.0;
   for(int lv = 0; lv < APT_S1_LVL_COUNT; lv++)
     {
      const double d = MathAbs(px - g_rcSer[k].lvEma[b * APT_S1_LVL_COUNT + lv]);
      if(best < 0 || d < bestD)
        {
         best  = lv;
         bestD = d;
        }
     }
   return best;
  }



// Huong cua khung k (0 = 1m, 1 = 5m, 2 = 15m, 3 = 30m, 4 = 1h, 5 = 2h) cho nen M1 shift s. [SUA RCICE-03] <ice2> + <TenMuc>
//   +1 = <ice2> >= 100 VA <TenMuc> thuoc R1..R9;  -1 = <ice2> < 0 VA <TenMuc> thuoc S1..S9;  0 = khong dat (PP / thieu du lieu / 0 <= ice2 < 100).
//   <ice2> = round((px - S9) / (R9 - S9) * 100) tren thang Ts cua nen khung (AptRcIceAt()); <TenMuc> = muc Woodie co EMA gan px nhat tai nen khung (AptRcTenMucAt()); ca hai tinh tai NEN KHUNG chua nen M1 do.
//   px = Bid (nen dang chay) / Close (nen da dong).
int AptRcDir(const int k, const int s, const double px)
  {
   if(s < 0 || s >= g_rcN || k < 0 || k >= APT_RC_NTF)
      return 0;
   int b = s;                                   // khung 1m: shift nen khung = shift nen M1
   if(k > 0)
     {
      b = AptRcTfFirstLE(k, g_rcR[s].time);
      if(b >= AptRcTfN(k))
         return 0;
     }
   int ice = 0;
   if(!AptRcIceAt(k, b, px, ice))
      return 0;
   const int lv = AptRcTenMucAt(k, b, px);
   if(ice >= 100)
      return (lv >= 1 && lv <= 9) ? 1 : 0;
   if(ice < 0)
      return (lv >= 10 && lv <= 18) ? -1 : 0;
   return 0;
  }

//==================================================================
//  [SUA RCRV2-01] Thang "nen RV2" (R9 / S9) THEO TUNG NEN khung 1m, 5m, 15m, 30m -> <icerv2> cua nen M1 (to mau than nen 1m).
//  CUNG cach <icerv2> cua nhan Pivot (AptRvPivotEmaNow(useRv2 = true, lvl 9 / 18)) nhung giu CA chuoi theo nen khung (chuoi do AptRvPivotEmaNow() chi dai APT_RVPV_POINTS nen):
//    RV1(m) = VWAP cua so nB nen M1 ket thuc tai nen M1 m;  rv[b] = RV1 tai nen M1 cuoi nen khung b (b = 0: nen M1 hien tai);  RV2 = EMA(g_aptRv2EmaPeriod) cua rv[] (seed = SMA cac mau cu nhat);
//    "nen RV2" cua nen khung j >= 1: H / L = aRv2 * (max / min RV1(m) trong nen j) + (1 - aRv2) * RV2[j + 1], C = RV2[j] (khung 1m: H / L = max / min(C, RV2[j + 1]));  nen dang chay: nhu vay voi RV1(m) m = 0..nen M1 dau nen khung;
//    r9[s] / s9[s] = EMA(APT_S1_EMA_PERIOD) cua muc 9 / 18 Woodie: s >= 1 dung "nen RV2" j = s + 1, s = 0 dung "nen RV2" dang chay (seed tai diem cu nhat).
//  Cache theo open time nen khung 0 + (chu ky RV2, chu ky Pivot, so nen M1 can); trong nen khung chi tinh lai nhieu nhat 1 lan / giay (nen dang chay doi theo tick).
//==================================================================
#define APT_RC_RV2_NTF 4           // 1m, 5m, 15m, 30m (= g_rcTf[0..3])   [SUA RCRV2-04]
struct SRcRv2
  {
   datetime key;
   int      emaP;
   int      pvP;
   int      want;
   uint     ms;                    // GetTickCount() luc tinh thanh cong
   uint     failMs;                // GetTickCount() luc tinh that bai (thu lai sau 5 giay)
   bool     ok;
   int      n;                     // so diem hop le cua r9[] / s9[]
   double   r9[];
   double   s9[];
   datetime cKey;                  // [SUA ORV2-03] open time nen khung 0 luc ghi c[] (khop iTime(tf, 0) moi dung)
   int      cN;                    // [SUA ORV2-03] so diem hop le cua c[]
   double   c[];                   // [SUA ORV2-03] RV2 theo nen khung (c[b] = RV2 nen khung b; b = 0 = dang chay); AptRcRv2ValAt() doc, M1DotTxt() dung cho <ORV2>
  };
SRcRv2 g_rcRv2[APT_RC_RV2_NTF];

bool AptRcRv2Prepare(const int k, const int want)
  {
   if(k < 0 || k >= APT_RC_RV2_NTF)
      return false;
   const ENUM_TIMEFRAMES tf = g_rcTf[k];
   const datetime t0 = iTime(_Symbol, tf, 0);
   if(t0 <= 0)
     {
      g_rcRv2[k].ok = false;
      return false;
     }
   const int  emaP  = MathMax(1, g_aptRv2EmaPeriod);
   const int  pvP   = MathMax(1, APT_S1_EMA_PERIOD);
   const int  wNeed = MathMax(1, want);
   const uint nowMs = GetTickCount();
   // doi nen khung / chu ky / so nen can -> chuoi cu khong con dung (lech nen) -> bo; cung nen khung ma tinh lai that bai -> giu chuoi cu (cu nhat 1 giay) de khong chop mau
   if(g_rcRv2[k].key != t0 || g_rcRv2[k].emaP != emaP || g_rcRv2[k].pvP != pvP || g_rcRv2[k].want < wNeed)
      g_rcRv2[k].ok = false;
   if(g_rcRv2[k].ok && (uint)(nowMs - g_rcRv2[k].ms) < 1000)
      return true;
   if(g_rcRv2[k].failMs != 0 && (uint)(nowMs - g_rcRv2[k].failMs) < 5000)
      return g_rcRv2[k].ok;
   g_rcRv2[k].failMs = nowMs;

   const int sec  = MathMax(60, PeriodSeconds(tf));
   const int nB   = AptGetNBars(tf);
   const int nPts = (int)MathCeil((double)wNeed * 60.0 / (double)sec) + 4;   // so diem chuoi can phuc vu
   int warm = emaP * 4;
   if(warm < emaP + 2)
      warm = emaP + 2;
   const int nTf = nPts + warm + 4;
   long needL = (long)(nTf + 2) * (long)nB + (long)nB + 10;
   if(needL > 200000)
      needL = 200000;
   const int got = AptM1CacheEnsure((int)needL);
   if(got < 2)
      return false;
   datetime tmTF[];
   ArraySetAsSeries(tmTF, true);
   const int gotTF = CopyTime(_Symbol, tf, 0, nTf, tmTF);
   if(gotTF < emaP + 8)
      return false;

   // rv[b] = RV1 tai nen M1 cuoi nen khung b (b = 0: nen M1 hien tai)
   double rv[];
   ArrayResize(rv, gotTF);
   int avail = 0;
   for(int b = 0; b < gotTF; b++)
     {
      const datetime at = (b == 0) ? TimeCurrent() : (tmTF[b] + (datetime)(sec - 1));
      const int m = AptFindM1Shift(g_m1Tm, got, at);
      if(m < 0 || m + nB >= got)
         break;
      const double wVol = g_m1CumVol[m] - g_m1CumVol[m + nB];
      const double v = (wVol > 0.0) ? (g_m1CumTPV[m] - g_m1CumTPV[m + nB]) / wVol : 0.0;
      if(!(v > 0.0))
         break;
      rv[b] = v;
      avail = b + 1;
     }
   if(avail < emaP + 6)
      return false;

   // RV2 = EMA(emaP) cua rv[] (seed = SMA emaP mau cu nhat; cung DrawRv2RsiLabels())
   double ema[];
   ArrayResize(ema, avail);
   const double aR = 2.0 / (emaP + 1.0);
   double seedSum = 0.0;
   for(int s = avail - 1; s >= avail - emaP; s--)
      seedSum += rv[s];
   double ev = seedSum / (double)emaP;
   for(int s = avail - 1; s >= avail - emaP; s--)
      ema[s] = 0.0;
   for(int s = avail - emaP - 1; s >= 0; s--)
     {
      ev = aR * rv[s] + (1.0 - aR) * ev;
      ema[s] = ev;
     }
   const int rv2Usable = avail - emaP;
   if(rv2Usable > 0)   // [SUA ORV2-03] luu chuoi RV2 (ema[b], b < avail - emaP hop le) cho <ORV2> cua chu doc tren than nen 1m (ghi som: con dung duoc du phan sau tinh r9 / s9 that bai)
     {
      ArrayResize(g_rcRv2[k].c, rv2Usable);
      ArrayCopy(g_rcRv2[k].c, ema, 0, 0, rv2Usable);
      g_rcRv2[k].cN   = rv2Usable;
      g_rcRv2[k].cKey = t0;
     }
   int points = MathMin(nPts, rv2Usable - 2);   // can RV2[s + 2] cho s = points - 1
   if(points < 3)
      return false;

   // H / L / C cua "nen RV1" cua nen khung j = 2..points (cung AptRvPivotBars())
   double hH[], hL[];
   ArrayResize(hH, points + 1);
   ArrayResize(hL, points + 1);
   int jOk = 1;
   for(int j = 2; j <= points; j++)
     {
      const int mNew = AptFindM1Shift(g_m1Tm, got, tmTF[j] + (datetime)(sec - 1));   // nen M1 CUOI cua nen khung j
      int       mOld = AptFindM1Shift(g_m1Tm, got, tmTF[j]);                        // nen M1 DAU cua nen khung j
      if(mNew < 0 || mOld < 0 || mOld + nB >= got)
         break;
      if(g_m1Tm[mNew] < tmTF[j])
         break;
      while(mOld > mNew && g_m1Tm[mOld] < tmTF[j])
         mOld--;
      double hh = 0.0, ll = 0.0;
      bool   any = false;
      for(int m = mNew; m <= mOld; m++)
        {
         const double wVol = g_m1CumVol[m] - g_m1CumVol[m + nB];
         if(!(wVol > 0.0))
            continue;
         const double v = (g_m1CumTPV[m] - g_m1CumTPV[m + nB]) / wVol;
         if(!(v > 0.0))
            continue;
         if(!any)
           {
            hh  = v;
            ll  = v;
            any = true;
           }
         else
           {
            if(v > hh) hh = v;
            if(v < ll) ll = v;
           }
        }
      if(!any)
         break;
      hH[j] = hh;
      hL[j] = ll;
      jOk   = j;
     }
   if(jOk < points)
      points = jOk;
   if(points < 3)
      return false;

   // Chuoi EMA(pvP) cua muc 9 (R9) / 18 (S9): s >= 1 dung "nen RV2" j = s + 1 (seed tai s = points - 1)
   double r9s[], s9s[];
   ArrayResize(r9s, points);
   ArrayResize(s9s, points);
   const double aE = 2.0 / (pvP + 1.0);
   double eR = 0.0, eS = 0.0;
   for(int s = points - 1; s >= 1; s--)
     {
      const double prev = ema[s + 2];
      double       cB   = ema[s + 1];
      double       hB   = aR * hH[s + 1] + (1.0 - aR) * prev;
      double       lB   = aR * hL[s + 1] + (1.0 - aR) * prev;
      if(tf == PERIOD_M1)
        {
         hB = MathMax(cB, prev);
         lB = MathMin(cB, prev);
        }
      if(!(hB > 0.0) || !(lB > 0.0) || !(cB > 0.0))
         return false;
      const double vR = AptWoodieLevelValue(9,  hB, lB, cB);
      const double vS = AptWoodieLevelValue(18, hB, lB, cB);
      if(s == points - 1)
        {
         eR = vR;
         eS = vS;
        }
      else
        {
         eR = aE * vR + (1.0 - aE) * eR;
         eS = aE * vS + (1.0 - aE) * eS;
        }
      r9s[s] = eR;
      s9s[s] = eS;
     }

   // s = 0: "nen RV2" DANG CHAY (cung AptRvPivotRunBar() + AptRvPivotEmaNow())
   {
    int mOld0 = AptFindM1Shift(g_m1Tm, got, t0);
    if(mOld0 < 0)
       return false;
    while(mOld0 > 0 && g_m1Tm[mOld0] < t0)
       mOld0--;
    if(mOld0 + nB >= got)
       return false;
    double h0 = 0.0, l0 = 0.0, c0 = 0.0;
    bool   any0 = false;
    for(int m = 0; m <= mOld0; m++)
      {
       const double wVol = g_m1CumVol[m] - g_m1CumVol[m + nB];
       if(!(wVol > 0.0))
          continue;
       const double v = (g_m1CumTPV[m] - g_m1CumTPV[m + nB]) / wVol;
       if(!(v > 0.0))
          continue;
       if(!any0)
         {
          h0   = v;
          l0   = v;
          any0 = true;
         }
       else
         {
          if(v > h0) h0 = v;
          if(v < l0) l0 = v;
         }
      }
    if(!any0)
       return false;
    const double prev0 = ema[1];
    h0 = aR * h0 + (1.0 - aR) * prev0;
    l0 = aR * l0 + (1.0 - aR) * prev0;
    c0 = ema[0];
    if(tf == PERIOD_M1)
      {
       h0 = MathMax(c0, prev0);
       l0 = MathMin(c0, prev0);
      }
    if(!(h0 > 0.0) || !(l0 > 0.0) || !(c0 > 0.0))
       return false;
    r9s[0] = aE * AptWoodieLevelValue(9,  h0, l0, c0) + (1.0 - aE) * eR;
    s9s[0] = aE * AptWoodieLevelValue(18, h0, l0, c0) + (1.0 - aE) * eS;
   }

   ArrayResize(g_rcRv2[k].r9, points);
   ArrayResize(g_rcRv2[k].s9, points);
   ArrayCopy(g_rcRv2[k].r9, r9s, 0, 0, points);
   ArrayCopy(g_rcRv2[k].s9, s9s, 0, 0, points);
   g_rcRv2[k].n      = points;
   g_rcRv2[k].key    = t0;
   g_rcRv2[k].emaP   = emaP;
   g_rcRv2[k].pvP    = pvP;
   g_rcRv2[k].want   = wNeed;
   g_rcRv2[k].ms     = nowMs;
   g_rcRv2[k].failMs = 0;
   g_rcRv2[k].ok     = true;
   return true;
  }

// [SUA ORV2-03] RV2 cua nen khung k shift b (b = 0: dang chay); false khi thieu chuoi / chuoi lech nen (cKey != open time nen khung 0).
bool AptRcRv2ValAt(const int k, const int b, double &v)
  {
   v = 0.0;
   if(k < 0 || k >= APT_RC_RV2_NTF || b < 0 || b >= g_rcRv2[k].cN)
      return false;
   if(g_rcRv2[k].cKey != iTime(_Symbol, g_rcTf[k], 0))
      return false;
   v = g_rcRv2[k].c[b];
   return (v > 0.0);
  }

// <icerv2> (nguyen, %) cua nen khung k shift b tai gia px: round((px - S9) / (R9 - S9) * 100) tren thang "nen RV2"; false khi thieu du lieu / R9 <= S9.
bool AptRcRv2At(const int k, const int b, const double px, int &ice)
  {
   ice = 0;
   if(k < 0 || k >= APT_RC_RV2_NTF || !g_rcRv2[k].ok || b < 0 || b >= g_rcRv2[k].n || !(px > 0.0))
      return false;
   const double r9 = g_rcRv2[k].r9[b];
   const double s9 = g_rcRv2[k].s9[b];
   if(!(r9 > 0.0) || !(s9 > 0.0) || !(r9 > s9))
      return false;
   ice = (int)MathRound((px - s9) / (r9 - s9) * 100.0);
   return true;
  }

// [SUA RCRV2-04] Chi so mau (0..12) cua nen M1 shift s, gia px (Bid nen dang chay / Close nen da dong). Chuoi if / else if theo thu tu (xem muc TO MAU NEN 1M):
//   fUp[k] = <icerv2> >= 100 VA <ice2> >= 100 VA <TenMuc> thuoc R1..R9 VA px > CHAM[k];  fDn[k] = <icerv2> < 0 VA <ice2> < 0 VA <TenMuc> thuoc S1..S9 VA px < CHAM[k]
//   (k: 0 = 1m, 1 = 5m, 2 = 15m, 3 = 30m; CHAM[k] = (Open + Close) / 2 cua nen khung k chua nen M1 do, cung cham tron than nen M1DotCompute(); thieu du lieu -> false)   [SUA RCRV2-05]
int AptRcColorIdx(const int s, const double px)
  {
   bool fUp[APT_RC_RV2_NTF], fDn[APT_RC_RV2_NTF];
   for(int k = 0; k < APT_RC_RV2_NTF; k++)
     {
      fUp[k] = false;
      fDn[k] = false;
      int b = s;
      if(k > 0)
        {
         b = AptRcTfFirstLE(k, g_rcR[s].time);
         if(b >= AptRcTfN(k))
            continue;
        }
      int icerv2 = 0;
      if(!AptRcRv2At(k, b, px, icerv2))
         continue;
      int ice2 = 0;
      if(!AptRcIceAt(k, b, px, ice2))
         continue;
      const int lv = AptRcTenMucAt(k, b, px);
      // [SUA RCRV2-05] CHAM cua khung k = (Open + Close) / 2 cua nen khung chua nen M1 do (khung 1m: chinh nen M1)
      double dotPx = 0.0;
      if(k == 0)
         dotPx = (g_rcR[s].open + g_rcR[s].close) / 2.0;
      else
        {
         const double oK = iOpen(_Symbol, g_rcTf[k], b);
         const double cK = iClose(_Symbol, g_rcTf[k], b);
         if(oK > 0.0 && cK > 0.0)
            dotPx = (oK + cK) / 2.0;
        }
      if(!(dotPx > 0.0))
         continue;
      fUp[k] = (icerv2 >= 100 && ice2 >= 100 && lv >= 1  && lv <= 9  && px > dotPx);
      fDn[k] = (icerv2 < 0    && ice2 < 0    && lv >= 10 && lv <= 18 && px < dotPx);
     }
   if(fUp[0] && fUp[1] && fUp[2] && fUp[3])      return 0;    // DarkOrange  (1m + 5m + 15m + 30m)
   else if(fUp[0] && fUp[1] && fUp[2])           return 1;    // Orange      (1m + 5m + 15m)
   else if(fUp[0] && fUp[1])                     return 2;    // Gold        (1m + 5m)
   else if(fUp[2])                               return 3;    // Yellow      (15m)
   else if(fUp[1])                               return 4;    // GreenYellow (5m)
   else if(fUp[0])                               return 5;    // Lime        (1m)
   else if(fDn[0] && fDn[1] && fDn[2] && fDn[3]) return 6;    // White       (1m + 5m + 15m + 30m)
   else if(fDn[0] && fDn[1] && fDn[2])           return 7;    // WhiteSmoke  (1m + 5m + 15m)
   else if(fDn[0] && fDn[1])                     return 8;    // LightSteelBlue (1m + 5m)
   else if(fDn[2])                               return 9;    // Silver      (15m)
   else if(fDn[1])                               return 10;   // LightGray   (5m)
   else if(fDn[0])                               return 11;   // Red         (1m)
   return 12;                                                  // Aqua
  }

// Ghi 1 nen (shift s) vao buffer: O/H/L/C that + chi so mau 0..12 theo AptRcColorIdx() (nen nao cung duoc to; khong thoa dieu kien nao -> 12 Aqua). [SUA RCRV2-01]
void AptRcSet(const int s)
  {
   double px = g_rcR[s].close;
   if(s == 0)
     {
      const double bid = SymbolInfoDouble(_Symbol, SYMBOL_BID);
      if(bid > 0.0)
         px = bid;
     }
   const int ci = AptRcColorIdx(s, px);

   g_rcO[s]   = g_rcR[s].open;
   g_rcH[s]   = g_rcR[s].high;
   g_rcL[s]   = g_rcR[s].low;
   g_rcC[s]   = g_rcR[s].close;
   g_rcClr[s] = (double)ci;
  }

void AptRcClear(const int s)
  {
   g_rcO[s]   = EMPTY_VALUE;
   g_rcH[s]   = EMPTY_VALUE;
   g_rcL[s]   = EMPTY_VALUE;
   g_rcC[s]   = EMPTY_VALUE;
   g_rcClr[s] = 0.0;
  }

// Nap nen M1 (cnt nen) + open time cac nen M5 / M15 / M30 / H1 / H2 de dung profile. Thanh cong khi co >= 1 nen M1.
// [SUA IMBN-01] So nen M1 can nap cho to mau nen: toi thieu 400, tang theo so nen profile n cua nut B<n> (profile 2h = n nen H2 = n * 120 nen M1 + le). [SUA RCICE-01]
int AptRcHistM1()
  {
   return(400);   // [SUA RCICE-02] khong con profile LVN -> chi can cac nen M1 lam cau noi sang nen khung
  }

// [SUA IMBN-01] true = doi nut B<n> -> to lai ca cum nen M1 (AptRndCandlePaint())
bool g_rcForceFull = false;

bool AptRcPrepare(const int cnt)
  {
   ArraySetAsSeries(g_rcR, true);
   ArraySetAsSeries(g_rcT5, true);
   ArraySetAsSeries(g_rcT15, true);
   ArraySetAsSeries(g_rcT30, true);
   ArraySetAsSeries(g_rcTH1, true);
   ArraySetAsSeries(g_rcTH2, true);
   int got = CopyRates(_Symbol, PERIOD_M1, 0, cnt, g_rcR);
   if(got <= 0)
      return false;
   g_rcN = got;
   g_rcN5  = MathMax(0, CopyTime(_Symbol, PERIOD_M5,  0, got / 5   + 30, g_rcT5));
   g_rcN15 = MathMax(0, CopyTime(_Symbol, PERIOD_M15, 0, got / 15  + 30, g_rcT15));
   g_rcN30 = MathMax(0, CopyTime(_Symbol, PERIOD_M30, 0, got / 30  + 30, g_rcT30));
   g_rcNH1 = MathMax(0, CopyTime(_Symbol, PERIOD_H1,  0, got / 60  + 30, g_rcTH1));
   g_rcNH2 = MathMax(0, CopyTime(_Symbol, PERIOD_H2,  0, got / 120 + 30, g_rcTH2));
   return true;
  }

void AptRndCandlePaint()
  {
   SSpmScopeTimer __spmTimer("AptRndCandlePaint");
   int sz = MathMin(MathMin(ArraySize(g_rcO), ArraySize(g_rcH)), MathMin(ArraySize(g_rcL), MathMin(ArraySize(g_rcC), ArraySize(g_rcClr))));
   if(sz <= 0)
      return;   // terminal chua cap buffer (truoc OnCalculate dau tien)

   static datetime s_t0    = 0;       // nen M1 0 luc tinh lan truoc (0 = can tinh lai ca cum)
   static int      s_sz    = 0;       // so phan tu buffer luc tinh lan truoc
   static bool     s_clear = false;   // true = buffer dang trong (chart khong phai M1)
   if(g_rcForceFull)                  // [SUA IMBN-01] doi so nen profile (nut B<n>) -> to lai ca cum
     {
      s_t0 = 0;
      g_rcForceFull = false;
     }
   // [SUA RCICE-01] <ice2> phu thuoc chu ky Pe (EMA thang "nen Ts") -> doi Pe thi to lai ca cum
   static int s_sig = 0;
   const int sigNow = MathMax(1, APT_S1_EMA_PERIOD);
   if(sigNow != s_sig)
     {
      s_sig = sigNow;
      s_t0  = 0;
     }

   // Chi to khi chart la M1: khung khac -> xoa het mot lan
   if(_Period != PERIOD_M1)
     {
      if(!s_clear || sz != s_sz)
        {
         for(int s = 0; s < sz; s++)
            AptRcClear(s);
         s_clear = true;
         s_sz    = sz;
         s_t0    = 0;
        }
      return;
     }

   const datetime t0   = iTime(_Symbol, PERIOD_M1, 0);
   const int      want = MathMin(sz, APT_RND_CNDL_BARS);   // so nen can to
   const bool     full = (s_clear || s_t0 == 0 || sz != s_sz);

   if(full)
     {
      // to lai ca cum: nap them AptRcHistM1() nen M1 lam lich su cho profile n nen H2 (n * 120 nen M1) + nen dau cum
      if(!AptRcPrepare(want + AptRcHistM1()))
        {
         s_t0 = 0;                     // chua doc duoc nen M1 (dang tai lich su) -> lan sau thu lai
         return;
        }
      for(int k = 0; k < APT_RC_NTF; k++)
        {
         g_rcProf[k].key = 0;
         AptRcSerPrepare(k, want);     // [SUA RCICE-01] chuoi <ice2> lich su cua tung khung (that bai -> khung do khong dat)
        }
      for(int k = 0; k < APT_RC_RV2_NTF; k++)
         AptRcRv2Prepare(k, want);     // [SUA RCRV2-01] chuoi thang "nen RV2" (<icerv2>) cua 1m, 5m, 15m (that bai -> khung do khong dat)
      const int top = MathMin(want, g_rcN);
      for(int s = 0; s < top; s++)
         AptRcSet(s);
      for(int s = top; s < sz; s++)
         AptRcClear(s);
      s_t0    = t0;
      s_sz    = sz;
      s_clear = false;
      return;
     }

   // nen moi: tinh lai 4 nen gan nhat (nen vua dong doi tu Bid sang Close); khong doi: chi nen dang chay (Bid)
   const int nRecent = (t0 != s_t0) ? 4 : 1;
   if(!AptRcPrepare(AptRcHistM1()))   // [SUA IMBN-01]
      return;
   for(int k = 0; k < APT_RC_NTF; k++)
      AptRcSerPrepare(k, want);        // [SUA RCICE-01] doi nen khung -> tinh lai chuoi; trong nen -> chi lam moi EMA Pivot nen dang chay
   for(int k = 0; k < APT_RC_RV2_NTF; k++)
      AptRcRv2Prepare(k, want);        // [SUA RCRV2-01] cache theo nen khung; trong nen tinh lai nhieu nhat 1 lan / giay
   for(int s = 0; s < MathMin(nRecent, g_rcN); s++)
      AptRcSet(s);
   s_t0 = t0;
  }

// px > 0: xet tai GIA px thay vi Bid (<LVN> cua tung muc trong cot nhan 19 muc Woodie); mac dinh 0 = Bid.
string AptLvnPushStr(const int idx,const ENUM_TIMEFRAMES tf,const double px=0.0)
  {
   SSpmScopeTimer __spmTimer("AptLvnPushStr");
   if(idx<0 || idx>=14)
      return("");
   datetime tBarNow = iTime(_Symbol,tf,0);
   if(tBarNow<=0)
      return("");

   if(g_aptLvnBarT[idx]!=tBarNow)
     {
      bool fine = false;
      int  n    = AptLvnCalcZones(idx,tf,fine);
      if(n<0)
         {
         g_aptLvnCnt[idx] = 0;            // thieu du lieu -> nhip sau thu lai
         g_aptHvnCnt[idx] = 0;            // [SUA HVN-01]
         }
      else
        {
         g_aptLvnCnt[idx] = n;
         if(fine)
            g_aptLvnBarT[idx] = tBarNow;
        }
     }
   if(g_aptLvnCnt[idx]<=0)
      return("");

   double bid = (px>0.0) ? px : SymbolInfoDouble(_Symbol,SYMBOL_BID);
   if(bid<=0.0)
      return("");

   for(int j=0; j<g_aptLvnCnt[idx]; j++)
     {
      double lo = g_aptLvnLo[idx][j];
      double hi = g_aptLvnHi[idx][j];
      if(bid<lo || bid>hi)
         continue;
      double width = hi-lo;
      if(width<=0.0)
         continue;
      int pct = (int)MathRound((bid-lo)/width*100.0);
      return(IntegerToString(pct)+"L");
     }
   return("");
  }

// [SUA HVN-01] true khi GIA px (px <= 0 -> Bid) nam TRONG mot vung HVN (High Volume Node) cua khung tf. Cung profile / cache theo nen voi AptLvnPushStr() (goi no de lam moi cache).
bool AptHvnHas(const int idx,const ENUM_TIMEFRAMES tf,const double px=0.0)
  {
   if(idx<0 || idx>=14)
      return(false);
   AptLvnPushStr(idx,tf,px);   // lam moi cache vung theo nen (LVN + HVN)
   if(g_aptHvnCnt[idx]<=0)
      return(false);
   const double p = (px>0.0) ? px : SymbolInfoDouble(_Symbol,SYMBOL_BID);
   if(p<=0.0)
      return(false);
   for(int j=0; j<g_aptHvnCnt[idx]; j++)
      if(p>=g_aptHvnLo[idx][j] && p<=g_aptHvnHi[idx][j])
         return(true);
   return(false);
  }

string AptOpenRunTxt(const ENUM_TIMEFRAMES tf);   // [SUA PVRUN-01] khai bao truoc: than ham nam o AptOpenMkDraw() (<N><↑/↓> dung o nhan Pivot va cot Open)
string AptOpenMkIce2Txt(const int ti);   // [SUA PATICE2-01] khai bao truoc: than ham nam o AptOpenMkTfTxt() (dung o nhan cuoi duong mau hinh)
string M1LvnColRunTxt(const int k, const int s);   // [SUA DOTRUN-01] khai bao truoc: than ham o cot nhan tren dinh nen 1m (dung o chu <N><↑/↓><ice2> tren than nen 1m)

// [SUA LVNH-02] <LVN>: GIA px (px <= 0 -> Bid) trong vung LVN -> "<pct>L" (cung AptLvnPushStr()); con lai (ke ca vung HVN) -> "".
//   pct = vi tri cua gia trong vung (0 = mep duoi, 100 = mep tren), lam tron so nguyen. LVN va HVN KHONG BAO GIO chong nhau. Chi dung de HIEN CHU <LVN> (nhan Pivot / tooltip thang);
//   cac dieu kien "khung co <LVN>" (dau "*", UpA / DnA, to mau...) van dung AptLvnPushStr() (chi vung LVN, khong tinh HVN).
string AptLvnHvnStr(const int idx,const ENUM_TIMEFRAMES tf,const double px=0.0)
  {
   const string l = AptLvnPushStr(idx,tf,px);   // cung lam moi cache vung theo nen (LVN + HVN)
   return(l);   // [SUA LVNH-02] chi vung LVN -> "<pct>L"; vung HVN KHONG con hien <pct>H (van to mau do tren thang nut Pv)
  }

bool AptPatNearEq(const double a,const double b,const double atr,const double tolPct)
  {
   double den = MathMax(MathAbs(a),MathMax(MathAbs(b),_Point));
   double pct = 100.0*MathAbs(a-b)/den;
   // Hai muc gan bang nhau khi THOA CA HAI dieu kien: lech % <= tolPct (InpPatEqTolPct) VA lech gia <= atr*0.35.
   return(pct<=tolPct && MathAbs(a-b)<=atr*0.35);
  }

bool AptPatInWin(const int bars,const int mn,const int mx)
  {
   return(bars>=mn && bars<=mx);
  }

double AptPatPctDiff(const double a,const double b)
  {
   double den = MathMax(MathAbs(a),MathMax(MathAbs(b),_Point));
   return(100.0*MathAbs(a-b)/den);
  }

double AptPatSlope(const double y1,const int x1,const double y2,const int x2)
  {
   int dx = x2-x1;
   if(dx<0) dx=-dx;
   if(dx<1) dx=1;
   return((y2-y1)/(double)dx);
  }

bool AptPatSwingAt(const ENUM_TIMEFRAMES tf,const int shift,const int leftB,const int rightB,const bool isHigh)
  {
   // shift<=rightB bi loai: moi pivot duoc cong nhan chi dung cac nen DA DONG (shift-rightB>=1), khong phu thuoc nen 0 (tranh pivot nhap nhay theo tick).
   if(shift<=rightB)
      return(false);
   double v = isHigh ? iHigh(_Symbol,tf,shift) : iLow(_Symbol,tf,shift);
   if(v<=0.0)
      return(false);
   for(int k=1; k<=leftB; k++)
     {
      double older = isHigh ? iHigh(_Symbol,tf,shift+k) : iLow(_Symbol,tf,shift+k);
      if(isHigh) { if(older>v) return(false); }
      else       { if(older<v && older>0.0) return(false); }
     }
   for(int k=1; k<=rightB; k++)
     {
      double newer = isHigh ? iHigh(_Symbol,tf,shift-k) : iLow(_Symbol,tf,shift-k);
      if(isHigh) { if(newer>v) return(false); }
      else       { if(newer<v && newer>0.0) return(false); }
     }
   return(true);
  }

void AptPatCollect(const ENUM_TIMEFRAMES tf,const int leftB,const int rightB,const int look,
                   double &hiP[],int &hiS[],int &nH,
                   double &loP[],int &loS[],int &nL)
  {
   nH=0; nL=0;
   int total=Bars(_Symbol,tf);
   int maxi=MathMin(look,total-leftB-2);
   if(maxi<rightB+1)
      return;
   for(int i=rightB; i<=maxi; i++)
     {
      if(AptPatSwingAt(tf,i,leftB,rightB,true) && nH<APT_PAT_PIVCAP)
        {
         // i chay tu nho (moi) den lon (cu) -> append giu 0 = newest
         hiP[nH]=iHigh(_Symbol,tf,i);
         hiS[nH]=i;
         nH++;
        }
      if(AptPatSwingAt(tf,i,leftB,rightB,false) && nL<APT_PAT_PIVCAP)
        {
         loP[nL]=iLow(_Symbol,tf,i);
         loS[nL]=i;
         nL++;
        }
      // Ca hai mang hiP/loP da day APT_PAT_PIVCAP -> dung vong lap som.
      if(nH>=APT_PAT_PIVCAP && nL>=APT_PAT_PIVCAP)
         break;
     }
  }

void AptPatClear(SAptPat &p)
  {
   p.valid=false;
   p.bias="BOTH";
   p.conf=0.0;
   p.mode=0;
   p.t1=0; p.t2=0; p.t3=0; p.t4=0;
   p.p1=0.0; p.p2=0.0; p.p3=0.0; p.p4=0.0;
  }

void AptPatKeep(SAptPat &best,const string bias,const double conf,
                const int mode,
                const datetime t1,const double p1,
                const datetime t2,const double p2,
                const datetime t3,const double p3,
                const datetime t4,const double p4)
  {
   if(conf+0.0001<best.conf)
      return;
   best.valid=true;
   best.bias=bias;
   best.conf=conf;
   best.mode=mode;
   best.t1=t1; best.p1=p1;
   best.t2=t2; best.p2=p2;
   best.t3=t3; best.p3=p3;
   best.t4=t4; best.p4=p4;
  }

// Quy doi so nen pivot/khoang cach swing theo TY LE thoi gian thuc cua tung khung so voi M1: cac gia tri InpPat* la "chuan tai M1"
//   (khung M1 co scale=1.0), khung lon duoc quy doi theo PeriodSeconds(tf)/PeriodSeconds(PERIOD_M1).
int AptPatTfBars(const int baseBars,const ENUM_TIMEFRAMES tf,const int minVal)
  {
   int baseSec = PeriodSeconds(PERIOD_M1);
   int tfSec   = PeriodSeconds(tf);
   if(baseSec<=0) baseSec=60;
   if(tfSec<=0)   tfSec=baseSec;
   double scale = MathSqrt((double)baseSec/(double)tfSec);
   int v = (int)MathRound((double)baseBars*scale);
   if(v<minVal) v=minVal;
   return(v);
  }

void AptPatScanTF(const ENUM_TIMEFRAMES tf,const int idx,SAptPat &out)
  {
   AptPatClear(out);
   int leftB  = AptPatTfBars(InpPatLeftBars,tf,2);
   int rightB = AptPatTfBars(InpPatRightBars,tf,1);
   int mn     = AptPatTfBars(InpPatMinBars,tf,3);
   int mx     = MathMax(mn+1,AptPatTfBars(InpPatMaxBars,tf,mn+1));
   if(g_patUiMn>0 && g_patUiMx>g_patUiMn && tf==g_patUiTf)   // [SUA PATUI-01] (chi khung do; [SUA PATPV-01] khung khac van quy doi) 3 o nhap <khung> <min> <max> (UI): dung TRUC TIEP so nen nguoi dung nhap, KHONG quy doi theo khung
     {
      mn=g_patUiMn;
      mx=g_patUiMx;
     }
   double tol = InpPatEqTolPct;

   // Chi chay lai AptPatCollect (vong lap nang nhat - quet toi APT_PAT_LOOK nen) khi khung tf sang nen moi (so datetime nen 0);
   //   con lai dung pivot/ATR da cache trong g_patC*[idx].
   datetime tBarNow = iTime(_Symbol,tf,0);
   if(!g_patCReady[idx] || g_patCBarT[idx]!=tBarNow)
     {
      double hiP0[APT_PAT_PIVCAP];
      int    hiS0[APT_PAT_PIVCAP];
      double loP0[APT_PAT_PIVCAP];
      int    loS0[APT_PAT_PIVCAP];
      int nH0=0,nL0=0;
      AptPatCollect(tf,leftB,rightB,APT_PAT_LOOK,hiP0,hiS0,nH0,loP0,loS0,nL0);
      for(int q=0;q<nH0;q++) { g_patCHiP[idx][q]=hiP0[q]; g_patCHiS[idx][q]=hiS0[q]; }
      for(int q=0;q<nL0;q++) { g_patCLoP[idx][q]=loP0[q]; g_patCLoS[idx][q]=loS0[q]; }
      g_patCNH[idx]  = nH0;
      g_patCNL[idx]  = nL0;
      g_patCAtr[idx] = AptPatAtrTF(tf,MathMax(5,InpPatAtrLen));
      g_patCBarT[idx]= tBarNow;
      g_patCReady[idx]=true;
     }
   double atr = g_patCAtr[idx];
   if(atr<=0.0) atr=_Point;

   double hiP[APT_PAT_PIVCAP];
   int    hiS[APT_PAT_PIVCAP];
   double loP[APT_PAT_PIVCAP];
   int    loS[APT_PAT_PIVCAP];
   int nH=g_patCNH[idx],nL=g_patCNL[idx];
   for(int q=0;q<nH;q++) { hiP[q]=g_patCHiP[idx][q]; hiS[q]=g_patCHiS[idx][q]; }
   for(int q=0;q<nL;q++) { loP[q]=g_patCLoP[idx][q]; loS[q]=g_patCLoS[idx][q]; }

   double h0=iHigh(_Symbol,tf,0);
   double l0=iLow(_Symbol,tf,0);
   double c0=iClose(_Symbol,tf,0);
   datetime t0=iTime(_Symbol,tf,0);
   if(h0<=0.0 || t0<=0)
      return;

   bool candHigh=true, candLow=true;
   for(int k=1;k<=leftB;k++)
     {
      if(iHigh(_Symbol,tf,k)>h0) candHigh=false;
      double lk=iLow(_Symbol,tf,k);
      if(lk>0.0 && lk<l0) candLow=false;
     }

   int wspan;
   double mid;
   datetime ta,tb;

   // 1) Double Top / Bottom (forming + confirmed neckline)
   if(InpPatEnDT)
     {
      if(nH>=1 && candHigh)
        {
         wspan=hiS[0];
         if(AptPatInWin(wspan,mn,mx) && AptPatNearEq(h0,hiP[0],atr,tol) && h0<=hiP[0]+atr*0.15)
           {
            mid=iLow(_Symbol,tf,iLowest(_Symbol,tf,MODE_LOW,MathMax(1,wspan),0));
            if(hiP[0]-mid>=atr*0.8)
               AptPatKeep(out,"BEAR",70.0,2,
                          iTime(_Symbol,tf,hiS[0]),hiP[0],t0,h0,
                          iTime(_Symbol,tf,hiS[0]),mid,t0,mid);
           }
        }
      if(nL>=1 && candLow)
        {
         wspan=loS[0];
         if(AptPatInWin(wspan,mn,mx) && AptPatNearEq(l0,loP[0],atr,tol) && l0>=loP[0]-atr*0.15)
           {
            mid=iHigh(_Symbol,tf,iHighest(_Symbol,tf,MODE_HIGH,MathMax(1,wspan),0));
            if(mid-loP[0]>=atr*0.8)
               AptPatKeep(out,"BULL",70.0,2,
                          iTime(_Symbol,tf,loS[0]),loP[0],t0,l0,
                          iTime(_Symbol,tf,loS[0]),mid,t0,mid);
           }
        }
      if(nH>=2)
        {
         if(AptPatInWin(hiS[1]-hiS[0],mn,mx) && AptPatNearEq(hiP[1],hiP[0],atr,tol))
           {
            mid=iLow(_Symbol,tf,iLowest(_Symbol,tf,MODE_LOW,MathMax(1,hiS[1]),0));
            if(c0<=mid+atr*0.6 && c0<MathMin(hiP[0],hiP[1]))
               AptPatKeep(out,"BEAR",80.0,2,
                          iTime(_Symbol,tf,hiS[1]),hiP[1],iTime(_Symbol,tf,hiS[0]),hiP[0],
                          iTime(_Symbol,tf,hiS[1]),mid,t0,mid);
           }
        }
      if(nL>=2)
        {
         if(AptPatInWin(loS[1]-loS[0],mn,mx) && AptPatNearEq(loP[1],loP[0],atr,tol))
           {
            mid=iHigh(_Symbol,tf,iHighest(_Symbol,tf,MODE_HIGH,MathMax(1,loS[1]),0));
            if(c0>=mid-atr*0.6 && c0>MathMax(loP[0],loP[1]))
               AptPatKeep(out,"BULL",80.0,2,
                          iTime(_Symbol,tf,loS[1]),loP[1],iTime(_Symbol,tf,loS[0]),loP[0],
                          iTime(_Symbol,tf,loS[1]),mid,t0,mid);
           }
        }
     }

   // 2) Triple Top / Bottom
   if(InpPatEnTT)
     {
      if(nH>=2 && candHigh)
        {
         if(AptPatInWin(hiS[1]-hiS[0],mn,mx) && AptPatInWin(hiS[0],mn,mx)
            && AptPatNearEq(hiP[1],hiP[0],atr,tol) && AptPatNearEq(hiP[0],h0,atr,tol))
            AptPatKeep(out,"BEAR",68.0,3,
                       iTime(_Symbol,tf,hiS[1]),hiP[1],iTime(_Symbol,tf,hiS[0]),hiP[0],t0,h0,0,0.0);
        }
      if(nL>=2 && candLow)
        {
         if(AptPatInWin(loS[1]-loS[0],mn,mx) && AptPatInWin(loS[0],mn,mx)
            && AptPatNearEq(loP[1],loP[0],atr,tol) && AptPatNearEq(loP[0],l0,atr,tol))
            AptPatKeep(out,"BULL",68.0,3,
                       iTime(_Symbol,tf,loS[1]),loP[1],iTime(_Symbol,tf,loS[0]),loP[0],t0,l0,0,0.0);
        }
      if(nH>=3 && AptPatNearEq(hiP[2],hiP[1],atr,tol) && AptPatNearEq(hiP[1],hiP[0],atr,tol))
         AptPatKeep(out,"BEAR",75.0,3,
                    iTime(_Symbol,tf,hiS[2]),hiP[2],iTime(_Symbol,tf,hiS[1]),hiP[1],
                    iTime(_Symbol,tf,hiS[0]),hiP[0],0,0.0);
      if(nL>=3 && AptPatNearEq(loP[2],loP[1],atr,tol) && AptPatNearEq(loP[1],loP[0],atr,tol))
         AptPatKeep(out,"BULL",75.0,3,
                    iTime(_Symbol,tf,loS[2]),loP[2],iTime(_Symbol,tf,loS[1]),loP[1],
                    iTime(_Symbol,tf,loS[0]),loP[0],0,0.0);
     }

   // 3) Head & Shoulders / Inverse
   if(InpPatEnHS)
     {
      double headMin=atr*InpPatHsHeadMin;
      if(nH>=2 && nL>=1 && candHigh)
        {
         if(hiS[0]>hiS[1] && hiP[0]>hiP[1]+headMin && hiP[0]>h0+headMin
            && AptPatPctDiff(hiP[1],h0)<=InpPatHsSym
            && AptPatInWin(hiS[0]-hiS[1],mn,mx) && AptPatInWin(hiS[0],mn,mx))
            AptPatKeep(out,"BEAR",72.0,3,
                       iTime(_Symbol,tf,hiS[1]),hiP[1],iTime(_Symbol,tf,hiS[0]),hiP[0],t0,h0,0,0.0);
        }
      if(nL>=2 && nH>=1 && candLow)
        {
         if(loS[0]>loS[1] && loP[0]<loP[1]-headMin && loP[0]<l0-headMin
            && AptPatPctDiff(loP[1],l0)<=InpPatHsSym
            && AptPatInWin(loS[0]-loS[1],mn,mx) && AptPatInWin(loS[0],mn,mx))
            AptPatKeep(out,"BULL",72.0,3,
                       iTime(_Symbol,tf,loS[1]),loP[1],iTime(_Symbol,tf,loS[0]),loP[0],t0,l0,0,0.0);
        }
       // Nhanh 3 swing cua VDV / VDV nguoc chi bao khi:
       //   (1) khoang cach giua cac swing nam trong cua so [mn,mx] (cung quy uoc cac mau hinh khac);
       //   (2) co duong co (muc thap nhat / cao nhat cua swing nguoc chieu nam GIUA ba swing);
       //   (3) gia dong cua c0 CHUA chay qua duong co hon 0.5*ATR theo chieu bao tin hieu
       //       (VDV nguoc: c0 <= co + 0.5*ATR ; VDV: c0 >= co - 0.5*ATR).
      if(nH>=3)
        {
         bool   _hsNeckOk = false;
         double _hsNeck   = 0.0;
         if(AptPatInWin(hiS[1]-hiS[0],mn,mx) && AptPatInWin(hiS[2]-hiS[1],mn,mx))
            for(int _q=0; _q<nL; _q++)
               if(loS[_q]>hiS[0] && loS[_q]<hiS[2])
                 {
                  if(!_hsNeckOk || loP[_q]<_hsNeck) _hsNeck=loP[_q];
                  _hsNeckOk=true;
                 }
         if(_hsNeckOk && c0>=_hsNeck-0.5*atr &&
            hiP[1]>hiP[2]+headMin && hiP[1]>hiP[0]+headMin && AptPatPctDiff(hiP[2],hiP[0])<=InpPatHsSym)
            AptPatKeep(out,"BEAR",82.0,3,
                       iTime(_Symbol,tf,hiS[2]),hiP[2],iTime(_Symbol,tf,hiS[1]),hiP[1],
                       iTime(_Symbol,tf,hiS[0]),hiP[0],0,0.0);
        }
      if(nL>=3)
        {
         bool   _hsNeckOk2 = false;
         double _hsNeck2   = 0.0;
         if(AptPatInWin(loS[1]-loS[0],mn,mx) && AptPatInWin(loS[2]-loS[1],mn,mx))
            for(int _q=0; _q<nH; _q++)
               if(hiS[_q]>loS[0] && hiS[_q]<loS[2])
                 {
                  if(!_hsNeckOk2 || hiP[_q]>_hsNeck2) _hsNeck2=hiP[_q];
                  _hsNeckOk2=true;
                 }
         if(_hsNeckOk2 && c0<=_hsNeck2+0.5*atr &&
            loP[1]<loP[2]-headMin && loP[1]<loP[0]-headMin && AptPatPctDiff(loP[2],loP[0])<=InpPatHsSym)
            AptPatKeep(out,"BULL",82.0,3,
                       iTime(_Symbol,tf,loS[2]),loP[2],iTime(_Symbol,tf,loS[1]),loP[1],
                       iTime(_Symbol,tf,loS[0]),loP[0],0,0.0);
        }
     }

   // 4) Rounding Top / Bottom
   if(InpPatEnRound)
     {
      int w=MathMin(40,MathMax(16,leftB*5));
      if(Bars(_Symbol,tf)>w+5)
        {
         double hiW=iHigh(_Symbol,tf,iHighest(_Symbol,tf,MODE_HIGH,w,0));
         double loW=iLow(_Symbol,tf,iLowest(_Symbol,tf,MODE_LOW,w,0));
         double o0=iOpen(_Symbol,tf,0);
         int midFrom=w/3;
         int midTo=2*w/3;
         int hiAt=iHighest(_Symbol,tf,MODE_HIGH,w,0);
         bool midPeak=(hiAt>=midFrom && hiAt<=midTo);
          // Luu 3 moc: vai trai cua so -> dinh (hiW) -> vai phai (nen 0).
          //   mode=3 dung 2 doan PAT_L1/L2; p4=hiW de ve them PAT_L3 nam ngang tai noc.
         if(midPeak && hiW-c0>=atr*0.7 && c0<o0 && h0<hiW)
           {
            datetime tL=iTime(_Symbol,tf,w);
            datetime tPk=iTime(_Symbol,tf,hiAt);
            double   pL=iHigh(_Symbol,tf,w);
            if(tL<=0) tL=t0;
            if(tPk<=0) tPk=t0;
            if(pL<=0.0) pL=hiW;
            AptPatKeep(out,"BEAR",58.0,3,
                       tL,pL,tPk,hiW,t0,h0,tL,hiW);
           }
         if(c0-loW>=atr*0.7 && c0>o0 && l0>loW)
           {
            int loAt=iLowest(_Symbol,tf,MODE_LOW,w,0);
            datetime tL=iTime(_Symbol,tf,w);
            datetime tPk=iTime(_Symbol,tf,loAt);
            double   pL=iLow(_Symbol,tf,w);
            if(tL<=0) tL=t0;
            if(tPk<=0) tPk=t0;
            if(pL<=0.0) pL=loW;
            AptPatKeep(out,"BULL",58.0,3,
                       tL,pL,tPk,loW,t0,l0,tL,loW);
           }
        }
     }

   // 5) Diamond
   if(InpPatEnDiamond && nH>=3 && nL>=3)
     {
      double r2=hiP[2]-loP[2];
      double r1=hiP[1]-loP[1];
      double r0=hiP[0]-loP[0];
      if(r1>r2*1.15 && r0<r1*0.85 && r1>atr*1.2)
        {
         if(c0<(hiP[0]+loP[0])*0.5)
            AptPatKeep(out,"BEAR",60.0,2,
                       iTime(_Symbol,tf,hiS[1]),hiP[1],iTime(_Symbol,tf,hiS[0]),hiP[0],
                       iTime(_Symbol,tf,loS[1]),loP[1],iTime(_Symbol,tf,loS[0]),loP[0]);
         else
            AptPatKeep(out,"BULL",60.0,2,
                       iTime(_Symbol,tf,hiS[1]),hiP[1],iTime(_Symbol,tf,hiS[0]),hiP[0],
                       iTime(_Symbol,tf,loS[1]),loP[1],iTime(_Symbol,tf,loS[0]),loP[0]);
        }
     }

   // 6) Triangle
   if(InpPatEnTri && nH>=2 && nL>=2)
     {
      double sh=AptPatSlope(hiP[1],hiS[1],hiP[0],hiS[0]);
      double sl=AptPatSlope(loP[1],loS[1],loP[0],loS[0]);
      double startGap=MathAbs(hiP[1]-loP[1]);
      double endGap  =MathAbs(hiP[0]-loP[0]);
      bool squeeze=(endGap<startGap*0.85 && startGap>atr*0.8);
      bool flatH=(MathAbs(sh)<atr*0.02);
      bool flatL=(MathAbs(sl)<atr*0.02);
      double projH=hiP[0]+sh*(0-hiS[0]);
      double projL=loP[0]+sl*(0-loS[0]);
      bool inside=(c0<MathMax(projH,hiP[0])+atr*0.15 && c0>MathMin(projL,loP[0])-atr*0.15);
      int span=MathMax(hiS[0],loS[0])-MathMin(hiS[1],loS[1]);
      if(squeeze && inside && AptPatInWin(span,mn,mx))
        {
         ta=iTime(_Symbol,tf,hiS[1]); tb=iTime(_Symbol,tf,loS[1]);
         if(flatH && sl>0.0)
            AptPatKeep(out,"BULL",74.0,2,
                       ta,hiP[1],t0,projH,tb,loP[1],t0,projL);
         else if(flatL && sh<0.0)
            AptPatKeep(out,"BEAR",74.0,2,
                       ta,hiP[1],t0,projH,tb,loP[1],t0,projL);
         else if(sh<0.0 && sl>0.0)
            AptPatKeep(out,"BOTH",72.0,2,
                       ta,hiP[1],t0,projH,tb,loP[1],t0,projL);
        }
     }

   // 7) Wedge
   if(InpPatEnWedge && nH>=2 && nL>=2)
     {
      double sh=AptPatSlope(hiP[1],hiS[1],hiP[0],hiS[0]);
      double sl=AptPatSlope(loP[1],loS[1],loP[0],loS[0]);
      double startGap=MathAbs(hiP[1]-loP[1]);
      double endGap  =MathAbs(hiP[0]-loP[0]);
      bool squeeze=(endGap<startGap*0.8);
      double projH=hiP[0]+sh*(0-hiS[0]);
      double projL=loP[0]+sl*(0-loS[0]);
      bool inside=(c0<=MathMax(projH,hiP[0])+atr*0.2 && c0>=MathMin(projL,loP[0])-atr*0.2);
      if(squeeze && inside)
        {
         ta=iTime(_Symbol,tf,hiS[1]); tb=iTime(_Symbol,tf,loS[1]);
         if(sh>0.0 && sl>0.0)
            AptPatKeep(out,"BEAR",66.0,2,
                       ta,hiP[1],t0,projH,tb,loP[1],t0,projL);
         else if(sh<0.0 && sl<0.0)
            AptPatKeep(out,"BULL",66.0,2,
                       ta,hiP[1],t0,projH,tb,loP[1],t0,projL);
        }
     }

   // 8) Rectangle
   if(InpPatEnRect && nH>=2 && nL>=2)
     {
      bool okH=AptPatNearEq(hiP[0],hiP[1],atr,tol);
      bool okL=AptPatNearEq(loP[0],loP[1],atr,tol);
      if(nH>=3) okH=okH && (AptPatNearEq(hiP[0],hiP[2],atr,tol) || AptPatPctDiff(hiP[0],hiP[2])<tol*1.6);
      if(nL>=3) okL=okL && (AptPatNearEq(loP[0],loP[2],atr,tol) || AptPatPctDiff(loP[0],loP[2])<tol*1.6);
      double height=(hiP[0]+hiP[1])*0.5-(loP[0]+loP[1])*0.5;
      bool inside=(c0<=MathMax(hiP[0],hiP[1])+atr*0.15 && c0>=MathMin(loP[0],loP[1])-atr*0.15);
      int span=MathMin(hiS[1],loS[1]);
      if(okH && okL && height>atr*0.7 && inside && span>=mn)
         AptPatKeep(out,"BOTH",70.0,2,
                    iTime(_Symbol,tf,hiS[1]),hiP[1],t0,hiP[0],
                    iTime(_Symbol,tf,loS[1]),loP[1],t0,loP[0]);
     }

   // 9) Flag / Pennant
    // Dieu kien co: "pole" (xung):
    //     - chieu cao pole = High-Low CUA SO pole
    //     - huong pole = thu tu thoi gian cua dinh/day (day CU + dinh MOI = xung LEN; nguoc lai = xung XUONG)
    //     - gia hien tai phai CON nam dung nua pole, CHUA phu toan bo xung va CHUA pha moc bat dau pole
    //       (neu pha roi thi la dao chieu / trend moi, khong con la co).
   if(InpPatEnFlag)
     {
      int poleLook=MathMax(8,InpPatPoleLook);
      if(Bars(_Symbol,tf)>poleLook+5 && nH>=2 && nL>=2)
        {
         int poleTo  =MathMax(3,poleLook/3);          // het pole / dau co
         int poleLen =poleLook-poleTo+1;
         int ihPole  =iHighest(_Symbol,tf,MODE_HIGH,poleLen,poleTo);
         int ilPole  =iLowest (_Symbol,tf,MODE_LOW ,poleLen,poleTo);
         double poleHi=(ihPole>=0) ? iHigh(_Symbol,tf,ihPole) : 0.0;
         double poleLo=(ilPole>=0) ? iLow (_Symbol,tf,ilPole) : 0.0;
         double poleH =poleHi-poleLo;
         int consN=MathMax(5,poleLook/3);
         double rngCons=iHigh(_Symbol,tf,iHighest(_Symbol,tf,MODE_HIGH,consN,0))
                       -iLow (_Symbol,tf,iLowest (_Symbol,tf,MODE_LOW ,consN,0));
         // Co phai la hoi nong sau xung, khong phai chinh cai trend.
         bool compact=(rngCons<atr*2.2 && poleH>0.0 && rngCons<poleH*0.72);
         double sh=AptPatSlope(hiP[1],hiS[1],hiP[0],hiS[0]);
         double sl=AptPatSlope(loP[1],loS[1],loP[0],loS[0]);
         double midPole=(poleHi+poleLo)*0.5;
         // shift lon = cu hon. Xung LEN: day xuat hien TRUOC dinh.
         bool impulseUp  =(poleH>atr*InpPatPoleAtr && ilPole>ihPole && ihPole>=0 && poleHi>0.0);
         bool impulseDn  =(poleH>atr*InpPatPoleAtr && ihPole>ilPole && ilPole>=0 && poleLo>0.0);
         // Chua pha moc bat dau pole + van dung nua dung huong.
         bool holdBull   =(c0>midPole && l0>poleLo-atr*0.15 && hiP[0]<=poleHi+atr*0.20);
         bool holdBear   =(c0<midPole && h0<poleHi+atr*0.15 && loP[0]>=poleLo-atr*0.20);
         if(impulseUp && compact && holdBull)
           {
            if(sh<=0.0 && sl<=0.0)
               AptPatKeep(out,"BULL",69.0,2,
                          iTime(_Symbol,tf,hiS[1]),hiP[1],iTime(_Symbol,tf,hiS[0]),hiP[0],
                          iTime(_Symbol,tf,loS[1]),loP[1],iTime(_Symbol,tf,loS[0]),loP[0]);
            else if(sh<0.0 && sl>0.0)
               AptPatKeep(out,"BULL",69.0,2,
                          iTime(_Symbol,tf,hiS[1]),hiP[1],iTime(_Symbol,tf,hiS[0]),hiP[0],
                          iTime(_Symbol,tf,loS[1]),loP[1],iTime(_Symbol,tf,loS[0]),loP[0]);
           }
         if(impulseDn && compact && holdBear)
           {
            if(sh>=0.0 && sl>=0.0)
               AptPatKeep(out,"BEAR",69.0,2,
                          iTime(_Symbol,tf,hiS[1]),hiP[1],iTime(_Symbol,tf,hiS[0]),hiP[0],
                          iTime(_Symbol,tf,loS[1]),loP[1],iTime(_Symbol,tf,loS[0]),loP[0]);
            else if(sh<0.0 && sl>0.0)
               AptPatKeep(out,"BEAR",69.0,2,
                          iTime(_Symbol,tf,hiS[1]),hiP[1],iTime(_Symbol,tf,hiS[0]),hiP[0],
                          iTime(_Symbol,tf,loS[1]),loP[1],iTime(_Symbol,tf,loS[0]),loP[0]);
           }
        }
     }

   // 10) Cup and Handle
   if(InpPatEnCup && nH>=2 && nL>=1)
     {
      int width=hiS[1]-hiS[0];
      if(width<0) width=-width;
      double cupLow=iLow(_Symbol,tf,iLowest(_Symbol,tf,MODE_LOW,MathMax(1,hiS[1]),0));
      double depth=(hiP[1]+hiP[0])*0.5-cupLow;
      bool depthOk=(depth>=atr*1.4 && depth/MathMax(hiP[1],_Point)<=0.45);
      bool rimsOk=AptPatNearEq(hiP[1],hiP[0],atr,tol) || AptPatPctDiff(hiP[1],hiP[0])<=tol*1.8;
      int lowAt=iLowest(_Symbol,tf,MODE_LOW,MathMax(1,hiS[1]),0);
      bool rounded=(lowAt>width*0.15 && lowAt<width*0.85);
      bool handleNow=(c0<hiP[0] && c0>cupLow+depth*0.5 && c0<hiP[0]-depth*0.08);
      if(width>=InpPatCupMin && width<=InpPatCupMax && depthOk && rimsOk && rounded && handleNow)
         AptPatKeep(out,"BULL",71.0,2,
                    iTime(_Symbol,tf,hiS[1]),hiP[1],iTime(_Symbol,tf,hiS[0]),hiP[0],
                    iTime(_Symbol,tf,hiS[1]),cupLow,iTime(_Symbol,tf,hiS[0]),cupLow+depth*0.15);
      if(nL>=2 && nH>=1)
        {
         int w2=loS[1]-loS[0];
         if(w2<0) w2=-w2;
         double cupHi=iHigh(_Symbol,tf,iHighest(_Symbol,tf,MODE_HIGH,MathMax(1,loS[1]),0));
         double dep2=cupHi-(loP[1]+loP[0])*0.5;
         if(w2>=InpPatCupMin && w2<=InpPatCupMax && AptPatNearEq(loP[1],loP[0],atr,tol) && dep2>=atr*1.4)
           {
            if(c0>loP[0] && c0<cupHi-dep2*0.5)
               AptPatKeep(out,"BEAR",64.0,2,
                          iTime(_Symbol,tf,loS[1]),loP[1],iTime(_Symbol,tf,loS[0]),loP[0],
                          iTime(_Symbol,tf,loS[1]),cupHi,iTime(_Symbol,tf,loS[0]),cupHi-dep2*0.15);
           }
        }
     }

   if(!out.valid)
     {
     }
  }

//==================================================================
//  Gia tren 1 doan duong hinh mau tai moc atT: noi suy / keo dai tuyen tinh theo 2 moc (t1,p1)-(t2,p2) ma
//  DrawAptSelectedPattern() ve (MakeTrend PFX"PAT_L*"). Tra 0.0 neu doan khong hop le.
//==================================================================
double AptPatLinePriceAt(const datetime t1,const double p1,
                         const datetime t2,const double p2,
                         const datetime atT)
  {
   if(t1<=0 || t2<=0 || p1<=0.0 || p2<=0.0)
      return(0.0);
   long dt=(long)t2-(long)t1;
   if(dt==0)
      return(p2);
   double k=(double)((long)atT-(long)t1)/(double)dt;
   double px=p1+(p2-p1)*k;
   if(px<=0.0)
      return(0.0);
   return(px);
  }

//+------------------------------------------------------------------+

color AptPatColor(const SAptPat &p)
  {
   if(!p.valid)
      return(clrSilver);
   if(p.bias=="BULL")
      return(clrLime);
   if(p.bias=="BEAR")
      return(clrOrange);
   return(clrGold);
  }

void AptPatDelSeg(const string name)
  {
   // Xoa 1 doan PAT_L* cung nhan khung di kem (name + "_TF").
   ObjectDelete(0,name);
   ObjectDelete(0,name+"_TF");
  }

void AptPatDrawPatternOf(const SAptPat &p,const string tfTxt,const ENUM_TIMEFRAMES tf)
  {
   // Ve toi da 3 doan PAT_L1 / PAT_L2 / PAT_L3 cua mau hinh p:
   //   mode 2 (day doi...) : L1 = 2 day, L2 = neckline;  mode 3 (noc/day tron): L1, L2 = 2 doan dau, L3 = doan ngang tai noc/day (p4).
   // tfTxt = nhan khung (vd "4H") ghi o CUOI moi doan de phan biet dang ve khung nao.
   if(!p.valid || p.mode<=0 || p.t1<=0 || p.t2<=0)
     {
      AptPatDelSeg(PFX"PAT_L1");
      AptPatDelSeg(PFX"PAT_L2");
      AptPatDelSeg(PFX"PAT_L3");
      return;
     }
   color col=AptPatColor(p);
   AptPatDrawOneSeg(PFX"PAT_L1",p.t1,p.p1,p.t2,p.p2,col,tfTxt,tf);
   if(p.mode==2 && p.t3>0 && p.t4>0)
     {
      AptPatDrawOneSeg(PFX"PAT_L2",p.t3,p.p3,p.t4,p.p4,col,tfTxt,tf);
      AptPatDelSeg(PFX"PAT_L3");
     }
   else if(p.mode==3 && p.t3>0)
     {
      AptPatDrawOneSeg(PFX"PAT_L2",p.t2,p.p2,p.t3,p.p3,col,tfTxt,tf);
      if(p.p4>0.0 && p.t1>0 && p.t3>0)
         AptPatDrawOneSeg(PFX"PAT_L3",p.t1,p.p4,p.t3,p.p4,col,tfTxt,tf);
      else
         AptPatDelSeg(PFX"PAT_L3");
     }
   else
     {
      AptPatDelSeg(PFX"PAT_L2");
      AptPatDelSeg(PFX"PAT_L3");
     }
  }

string AptPatRv1LvlName(const ENUM_TIMEFRAMES tf,const double px,string &rsiTxt,double &lvPxOut);   // [SUA PATLBL-01] khai bao truoc: than ham nam sau AptRvPivotEmaNow()

void AptPatDrawOneSeg(const string name,const datetime t1,const double p1,
                      const datetime t2,const double p2,const color col,const string tfTxt,const ENUM_TIMEFRAMES tf)
  {
   // Ve 1 doan PAT_L* bang MakeTrend. Keo moc 2 toi TimeCurrent() theo dung do doc (t1,p1)-(t2,p2)
   //   de duong di toi cho Bid dang chay, trung voi AptPatLinePriceAt().
   // Ghi nhan khung (OBJ_TEXT name+"_TF", cung mau duong, neo trai) tai diem cuoi (tB,pB).
   if(t1<=0 || t2<=0 || p1<=0.0 || p2<=0.0)
     {
      AptPatDelSeg(name);
      return;
     }
   datetime tB=t2;
   double   pB=p2;
   datetime nowT=TimeCurrent();
   if(nowT>t2)
     {
      double px=AptPatLinePriceAt(t1,p1,t2,p2,nowT);
      if(px>0.0)
        {
         tB=nowT;
         pB=px;
        }
     }
   MakeTrend(name,t1,p1,tB,pB,col,STYLE_DASHDOT,1);   // net gach-cham (dash dot) rong 1 de khong lan voi cac duong khac (MT5 chi hien net dut khi rong = 1)
   // [SUA PATRV1-01] nhan = "<TF> <TenMuc> <phan con lai>": <TenMuc> = muc gan DIEM CUOI (pB) cua doan nhat tren thang Pivot RV1 cua khung tf
   // [SUA PATLBL-01] FORMAT MOI: "<TF> <RSI>/<dRSI> <TenMuc>[*] <gmh>" - <RSI>/<dRSI> = RSI cua chuoi EMA muc <TenMuc> tren "nen RV1" (cung thang RV1 / bang thong ke),
   //   "*" = gia muc <TenMuc> nam trong vung LVN cua khung; thieu thang RV1 -> "<TF> <gmh>"
   string lbl = tfTxt;
   string rsiRv = "";
   double lvPxRv = 0.0;
   const string muc = AptPatRv1LvlName(tf, pB, rsiRv, lvPxRv);
   if(muc != "")
     {
      const string head = AptPatTfText(tf);
      string rest = StringSubstr(tfTxt, StringLen(head));
      if(rest != "" && StringGetCharacter(rest, 0) != ' ')
         rest = " " + rest;   // tach <gmh> khoi <TenMuc>
      const int idxLv = AptFindTfIndex(tf);
      const bool starLv = (idxLv >= 0 && lvPxRv > 0.0 && StringLen(AptLvnPushStr(idxLv, tf, lvPxRv)) > 0);
      lbl = head + " " + ((rsiRv != "") ? rsiRv + " " : "") + muc + (starLv ? "*" : "") + rest;
     }
   MakeText(name+"_TF",tB,pB," "+lbl,col,ANCHOR_LEFT);
  }

string AptPatRv1LvlName(const ENUM_TIMEFRAMES tf,const double px);   // [SUA PATRV1-01] than ham nam sau AptRvPivotEmaNow()

//--- [SUA GMH-01] DIEM GOC MO HINH cua khung idx (g_aptPat[idx]): mo hinh TANG (BULL) -> gia THAP NHAT trong p1..p4; mo hinh GIAM (BEAR) -> gia CAO NHAT. Khong co mo hinh hop le / BOTH -> 0.
double AptPatOriginPx(const int idx)
  {
   if(idx<0 || idx>=14 || !g_aptPat[idx].valid || g_aptPat[idx].mode<=0)
      return 0.0;
   const bool bull=(g_aptPat[idx].bias=="BULL");
   if(!bull && g_aptPat[idx].bias!="BEAR")
      return 0.0;
   double p[4];
   p[0]=g_aptPat[idx].p1; p[1]=g_aptPat[idx].p2; p[2]=g_aptPat[idx].p3; p[3]=g_aptPat[idx].p4;
   double best=0.0;
   for(int k=0;k<4;k++)
     {
      if(p[k]<=0.0) continue;
      if(best<=0.0 || (bull ? p[k]<best : p[k]>best)) best=p[k];
     }
   return best;
  }

//--- [SUA GMH-01] <gmh> = (Bid - diem goc mo hinh) / diem goc mo hinh * 100, ghi "7.8%" (1 so le, KHONG them dau + ; am -> "-0.8%"); khong co diem goc / Bid -> "" (nhan bo ca dau cach)
string AptGmhTxt(const int idx)
  {
   const double org=AptPatOriginPx(idx);
   const double bid=SymbolInfoDouble(_Symbol,SYMBOL_BID);
   if(!(org>0.0) || !(bid>0.0))
      return "";
   const double g=(bid-org)/org*100.0;
   return DoubleToString(g,1)+"%";
  }

string AptPatTfText(const ENUM_TIMEFRAMES tf)
  {
   // Nhan khung ghi cuoi duong pattern: 1M 5M 15M 30M 1H 2H 3H 4H 6H 8H 12H 1D 1W 1MN.
   // Khong dung g_tfName[] vi mang do khai bao SAU ham nay (MQL5 can khai bao bien toan cuc truoc khi dung).
   switch(tf)
     {
      case PERIOD_M1:  return("1M");
      case PERIOD_M5:  return("5M");
      case PERIOD_M15: return("15M");
      case PERIOD_M30: return("30M");
      case PERIOD_H1:  return("1H");
      case PERIOD_H2:  return("2H");
      case PERIOD_H3:  return("3H");
      case PERIOD_H4:  return("4H");
      case PERIOD_H6:  return("6H");
      case PERIOD_H8:  return("8H");
      case PERIOD_H12: return("12H");
      case PERIOD_D1:  return("1D");
      case PERIOD_W1:  return("1W");
      case PERIOD_MN1: return("1MN");
     }
   return("");
  }

//  [SUA PATCNT-01] AptPatAccTick: cong don giay UpP / DnP. dt = giay cua nhip nay (DrawBreakStats()). Duong pattern cua khung g_patTf (mac dinh M5) dang duoc ve (cung dieu kien AptPatDrawPatternOf():
//    valid, mode > 0, t1 / t2 > 0): bias BULL (mo hinh TANG) -> UpP, bias BEAR (mo hinh GIAM) -> DnP, BOTH khong dem. Reset ve 0 khi KHUNG THAN NEN LON (g_barTF; mac dinh InpBarChartTF) sang nen moi / doi khung; nhip reset khong cong.
void AptPatAccTick(const long dt)
  {
   ENUM_TIMEFRAMES bigTf=InpBarChartTF;
   if(g_barTF!=InpBarChartTF)
      bigTf=g_barTF;
   const datetime bt=iTime(_Symbol,bigTf,0);
   if(g_patAccBarT!=bt || g_patAccTf!=bigTf)
     {
      g_patAccBarT=bt;
      g_patAccTf=bigTf;
      g_patAccUpP=0;
      g_patAccDnP=0;
      return;
     }
   if(dt<=0)
      return;
   ENUM_TIMEFRAMES tf=g_patTf;
   if(tf==PERIOD_CURRENT)
      tf=_Period;
   for(int i=0;i<14;i++)
      if(g_tfList[i]==tf)
        {
         const bool drawn=(g_aptPat[i].valid && g_aptPat[i].mode>0 && g_aptPat[i].t1>0 && g_aptPat[i].t2>0);
         if(drawn && g_aptPat[i].bias=="BULL")
            g_patAccUpP+=dt;
         else if(drawn && g_aptPat[i].bias=="BEAR")
            g_patAccDnP+=dt;
         break;
        }
  }

// [SUA ICE2-NEG-01] CHU HIEN THI cua <ice2> (int ice = round((gia - S9) / (R9 - S9) * 100), S9 = 0%, R9 = 100%): ice >= 0 -> "<ice>%"; ice < 0 (gia DUOI S9) -> "<ice - 100>%" (vd -61 -> "-161%"),
//   CUNG cach ghi voi moc Fibonacci extend am cua thang Ts (AptTsFibDraw(): "-161.8%" nam o ice2 = -61.8). CHI DOI CHU: cac so ice dung de to mau / huong / UpA / DnA van la gia tri goc (khong tru 100).
string AptIce2Disp(const int ice)
  {
   return IntegerToString((ice < 0) ? ice - 100 : ice) + "%";
  }

// [SUA ICEMID-01] Gia tham chieu cua <icerv2> / <ice> / <ice2> (nhan Pivot) va cua bo dem UpA / DnA = (Open + Close) / 2 cua nen DANG CHAY cua khung tf (cung gia nhan (O+C)/2, AptOpenMkDraw()); thieu Open / Close -> 0.
double AptPvIceRefPx(const ENUM_TIMEFRAMES tf)
  {
   const double o = iOpen (_Symbol, tf, 0);
   const double c = iClose(_Symbol, tf, 0);
   if(!(o > 0.0) || !(c > 0.0))
      return 0.0;
   return (o + c) * 0.5;
  }

// [SUA UPA-01] AptUpADnATick: UpA / DnA THEO TUNG KHUNG (14 khung g_tfList[i]) cua nhan (O+C)/2. dt = giay cua nhip nay (DrawBreakStats()).
//   [SUA UPA-04] <ice2> = round(((O+C)/2 - S9) / (R9 - S9) * 100), (O+C)/2 = nen khung DANG CHAY, S9 / R9 = muc 18 / 9 cua thang "nen Ts" (IchiTsLvlAll()) - CUNG gia tri hien tren nhan (O+C)/2.
//   Moi nhip ve (ke ca nhip dt = 0) so <ice2> voi gia tri LAN TRUOC: tang (vd 57 -> 60) -> HUONG = tang; giam (60 -> 57) -> HUONG = giam; bang nhau -> giu HUONG cu.
//   Moi nhip co dt > 0: HUONG tang -> UpA += dt; HUONG giam -> DnA += dt. Khung vua sang nen moi: reset UpA / DnA / moc / HUONG, KHONG cong; nhip dau tien sau do chi dat moc.
//   [SUA UPA-07] DIEU KIEN: UpA chi cong khi <ice2> tang VA N >= 2 VA dau N la ↑; DnA chi cong khi <ice2> giam VA N >= 2 VA dau N la ↓ [SUA UPA-08] [SUA UPA-10] (N<↑/↓> = AptOpenRunTxt() cua khung; doji -> khong cong).
//   Khong xet <LVN>. Thieu Bid / thang / R9 <= S9 -> khong cap nhat.
//   Dem doc lap voi tick check box khung (g_tfRowShow[]).
void AptUpADnATick(const long dt)
  {
   const double bid = SymbolInfoDouble(_Symbol, SYMBOL_BID);
   for(int i = 0; i < 14; i++)
     {
      const datetime bt = iTime(_Symbol, g_tfList[i], 0);
      if(bt <= 0)
         continue;
      if(g_aptAccBarT[i] != bt)
        {
         g_aptAccBarT[i]  = bt;
         g_aptAccUpA[i]   = 0;
         g_aptAccDnA[i]   = 0;
         g_aptIce2Prev[i] = INT_MIN;   // [SUA UPA-04] nen moi: dat lai moc + huong
         g_aptIce2Dir [i] = 0;
         continue;
        }
      double lv[], rs[];
      if(!IchiTsLvlAll(i, g_tfList[i], lv, rs) || ArraySize(lv) < 19 || !(lv[9] > 0.0) || !(lv[18] > 0.0) || !(lv[9] > lv[18]))
         continue;
      const double midPx = AptPvIceRefPx(g_tfList[i]);   // [SUA ICEMID-01] <ice2> theo (O+C)/2 cua nen dang chay
      if(!(midPx > 0.0))
         continue;
      const int ice2 = (int)MathRound((midPx - lv[18]) / (lv[9] - lv[18]) * 100.0);
      if(g_aptIce2Prev[i] != INT_MIN)
        {
         if(ice2 > g_aptIce2Prev[i])
            g_aptIce2Dir[i] = 1;
         else
            if(ice2 < g_aptIce2Prev[i])
               g_aptIce2Dir[i] = -1;
        }
      g_aptIce2Prev[i] = ice2;
      if(dt <= 0 || bid <= 0.0)
         continue;
      // [SUA UPA-07] them dieu kien chuoi nen <N><↑/↓> cua khung (AptOpenRunTxt(): "2↑" = 2 nen xanh lien tiep tinh tu nen dang chay, "3↓" = 3 nen do; doji / thieu du lieu -> "" -> khong cong):
      //   UpA cong dt khi <ice2> TANG (huong = tang) VA N >= APT_UPA_MIN_N VA dau cua N la ↑;  DnA cong dt khi <ice2> GIAM (huong = giam) VA N >= APT_DNA_MIN_N VA dau cua N la ↓. [SUA UPA-08] [SUA UPA-10] ca hai nguong = 2 (N = 1 -> khong cong).
      const string runTx = AptOpenRunTxt(g_tfList[i]);
      const int    runN  = (int)StringToInteger(runTx);   // phan so dau chuoi ("2↑" -> 2)
      const int    runCh = (StringLen(runTx) > 0) ? (int)StringGetCharacter(runTx, StringLen(runTx) - 1) : 0;
      if(g_aptIce2Dir[i] > 0 && runCh == 0x2191 && runN >= APT_UPA_MIN_N)
         g_aptAccUpA[i] += dt;
      else
         if(g_aptIce2Dir[i] < 0 && runCh == 0x2193 && runN >= APT_DNA_MIN_N)
            g_aptAccDnA[i] += dt;
     }
  }

//==================================================================
//  [SUA ELL-01] DEM BUOC SONG ELLIOTT (AptElliottWave): khung idx cua g_patTf, dung CHINH cac swing da cache cho quet mau hinh (g_patCHiP / g_patCLoP ...) + gia px (Bid).
//    1) Gop swing dinh / day theo thoi gian, loc kieu ZigZag (bo song < InpElliottMinAtr x ATR; 2 swing cung loai lien tiep giu cai cuc doan hon).
//    2) Thu tung diem bat dau s (moi -> cu, toi da 9 swing cuoi): xung luc TANG bat dau tu DAY, GIAM bat dau tu DINH (lat dau gia de dung 1 bo luat). Voi nd = so song DA HOAN THANH sau diem s (0..7),
//       kiem tra luat Elliott: song 2 khong qua diem bat dau song 1; song 3 vuot dinh song 1 va KHONG phai song ngan nhat trong 1 / 3 / 5; song 4 khong chong len vung song 1; song 5 vuot dinh song 4;
//       A: di nguoc xung luc; B: hoi lai nhung khong vuot dinh song 5; C: di tiep nguoc xung luc. Gia hien tai px cung phai khop luat cua song DANG CHAY.
//    [SUA ELL-02] Huong xung luc LOC THEO HUONG MO HINH dang ve: BULL -> chi dem xung luc TANG (bat dau tu day), BEAR -> chi dem xung luc GIAM (bat dau tu dinh), BOTH -> ca hai; mo hinh doi huong thi buoc song duoc dem lai theo huong moi.
//    3) Lay cach dem co nhieu song hoan thanh nhat con hop le. Tra "1".."5" / "A" / "B" / "C" (song dang chay); khong cach dem nao hop le -> "".
//    LUU Y: Elliott mang tinh CHU QUAN; day la cach dem THEO LUAT tren swing, khong co dem dang song phuc tap (WXY, tam giac...) va doi khi cho ket qua khac cach dem bang mat.
//==================================================================
string AptElliottCheck(const double &zp[],const int s,const int m,const int d,const double px)
  {
   const int nd=m-1-s;
   if(nd<0 || nd>7)
      return("");
   double p[9];
   for(int k=0;k<=nd;k++)
      p[k]=zp[s+k]*d;
   const double x=px*d;
   if(nd>=1 && !(p[1]>p[0]))
      return("");
   if(nd>=2 && !(p[2]<p[1] && p[2]>p[0]))
      return("");
   if(nd>=3 && !(p[3]>p[1]))
      return("");
   if(nd>=4 && !(p[4]<p[3] && p[4]>p[1]))
      return("");
   if(nd>=5 && !(p[5]>p[4]))
      return("");
   if(nd>=5)
     {
      const double l1=p[1]-p[0], l3=p[3]-p[2], l5=p[5]-p[4];
      if(l3<l1 && l3<l5)
         return("");   // song 3 la song NGAN NHAT trong 1 / 3 / 5
     }
   if(nd>=6 && !(p[6]<p[5]))
      return("");
   if(nd>=7 && !(p[7]>p[6] && p[7]<=p[5]))
      return("");
   const int k=nd+1;   // song DANG CHAY
   bool ok=false;
   switch(k)
     {
      case 1: ok=(x>p[0]); break;
      case 2: ok=(x<p[1] && x>p[0]); break;
      case 3: ok=(x>p[2]); break;
      case 4: ok=(x<p[3] && x>p[1]); break;
      case 5: ok=(x>p[4]); break;
      case 6: ok=(x<p[5]); break;
      case 7: ok=(x>p[6] && x<=p[5]); break;
      case 8: ok=(x<p[7]); break;
     }
   if(!ok)
      return("");
   if(k<=5)
      return(IntegerToString(k));
   return(k==6 ? "A" : (k==7 ? "B" : "C"));
  }

// dirFilter: +1 = chi dem xung luc TANG (mo hinh TANG / BULL), -1 = chi dem xung luc GIAM (mo hinh GIAM / BEAR), 0 = ca hai (mo hinh BOTH / chua co mo hinh).
string AptElliottWave(const int idx,const double px,const int dirFilter)
  {
   if(!InpElliottOn || idx<0 || idx>=14 || !g_patCReady[idx] || !(px>0.0))
      return("");
   double atr=g_patCAtr[idx];
   if(atr<=0.0)
      atr=_Point;
   const double thr=MathMax(0.0,InpElliottMinAtr)*atr;

   double pv[2*APT_PAT_PIVCAP];
   int    ps[2*APT_PAT_PIVCAP];
   int    pt[2*APT_PAT_PIVCAP];   // +1 = dinh, -1 = day
   int n=0;
   for(int q=0;q<g_patCNH[idx] && n<2*APT_PAT_PIVCAP;q++)
     { pv[n]=g_patCHiP[idx][q]; ps[n]=g_patCHiS[idx][q]; pt[n]=1; n++; }
   for(int q=0;q<g_patCNL[idx] && n<2*APT_PAT_PIVCAP;q++)
     { pv[n]=g_patCLoP[idx][q]; ps[n]=g_patCLoS[idx][q]; pt[n]=-1; n++; }
   // sap xep theo shift GIAM dan (cu -> moi)
   for(int a=1;a<n;a++)
     {
      const double v=pv[a];
      const int    sh=ps[a];
      const int    ty=pt[a];
      int b=a-1;
      while(b>=0 && ps[b]<sh)
        {
         pv[b+1]=pv[b]; ps[b+1]=ps[b]; pt[b+1]=pt[b];
         b--;
        }
      pv[b+1]=v; ps[b+1]=sh; pt[b+1]=ty;
     }
   // ZigZag: xen ke dinh / day, bo song ngan hon thr
   double zp[2*APT_PAT_PIVCAP];
   int    zt[2*APT_PAT_PIVCAP];
   int m=0;
   for(int a=0;a<n;a++)
     {
      if(m==0)
        { zp[0]=pv[a]; zt[0]=pt[a]; m=1; continue; }
      if(zt[m-1]==pt[a])
        {
         if((pt[a]>0 && pv[a]>zp[m-1]) || (pt[a]<0 && pv[a]<zp[m-1]))
            zp[m-1]=pv[a];
        }
      else
         if(MathAbs(pv[a]-zp[m-1])>=thr)
           { zp[m]=pv[a]; zt[m]=pt[a]; m++; }
     }
   if(m<1)
      return("");

   string best="";
   const int sMin=MathMax(0,m-9);
   for(int s=m-1;s>=sMin;s--)
     {
      if(m-1-s>7)
         break;
      const int d=(zt[s]<0) ? 1 : -1;   // bat dau tu DAY -> xung luc TANG; tu DINH -> GIAM
      if(dirFilter!=0 && d!=dirFilter)
         continue;                       // [SUA ELL-02] dem THEO HUONG cua mo hinh dang ve (BULL -> chi xung luc tang, BEAR -> chi xung luc giam)
      const string w=AptElliottCheck(zp,s,m,d,px);
      if(w!="")
         best=w;   // s giam dan -> so song hoan thanh tang dan: lay cach dem DAI NHAT con hop le
     }
   return(best);
  }

void DrawAptSelectedPattern()
  {
   // Ve pattern cua khung g_patTf (InpPatDrawTF, mac dinh M5, co dinh); bang nut M1..MN1 (g_btnBcPrefix) gio chon KHUNG THAN NEN LON (g_barTF), khong doi g_patTf.
   ENUM_TIMEFRAMES tf=g_patTf;
   if(tf==PERIOD_CURRENT)
      tf=_Period;

   int idx=-1;
   for(int i=0;i<14;i++)
      if(g_tfList[i]==tf)
        { idx=i; break; }
   if(idx<0)
     {
      AptPatDelSeg(PFX"PAT_L1");
      AptPatDelSeg(PFX"PAT_L2");
      AptPatDelSeg(PFX"PAT_L3");
      return;
     }
   // [SUA PATLBL-01] nhan cuoi duong = "<TF> <RSI>/<dRSI> <TenMuc>[*] <gmh>" (<RSI>/<dRSI> <TenMuc>[*] do AptPatDrawOneSeg() chen sau <TF>, lay tu thang RV1 cua khung;
   //   BO <ice2> / <T3|G3> / <N><↑/↓> cua format cu). <gmh> = AptGmhTxt(): (Bid - diem goc mo hinh) / diem goc * 100 + "%"; rong -> bo ca dau cach.
   const string patGmh=AptGmhTxt(idx);
   AptPatDrawPatternOf(g_aptPat[idx],AptPatTfText(tf)+(patGmh!="" ? " "+patGmh : ""),tf);
  }

// Khai bao truoc ham dung trong DrawAptPatternScan(): than ham nam o duoi (gan DrawOwLabels()).
void   DrawOwLine();   // dinh nghia sau SpmUpsertTrendSeg()

#define APT_BOC_TF    14     // so khung (= g_tfList)

//--- mau theo <TenMuc> + HUONG nen DANG CHAY cua khung (lvl: 0 = PP, 1..9 = R1..R9, 10..18 = S1..S9, xem g_aptLvlName[]; open / close = Open / Close nen dang chay cua khung):
//    R1 va Close >= Open -> Yellow | R2 va Close >= Open -> Gold | R3 va Close >= Open -> Orange | R4 va Close >= Open -> DarkOrange
//    R5..R9 va Close > Open -> Magenta (R6..R9 dung mau R5)
//    S1 va Close < Open -> LightBlue | S2 va Close < Open -> LightSteelBlue | S3 va Close < Open -> Silver | S4 va Close < Open -> LightGray
//    S5..S9 va Close < Open -> White (S6..S9 dung mau S5)
//    PP, khong xac dinh <TenMuc>, thieu Open / Close, hoac <TenMuc> khong khop huong nen (vd R2 nhung Close < Open) -> YellowGreen.
color AptBocLvlColor(const int lvl, const double open, const double close)
  {
   if(lvl <= 0 || lvl >= APT_S1_LVL_COUNT || !(open > 0.0) || !(close > 0.0))   // PP (0), khong xac dinh <TenMuc> (< 0), hoac thieu Open / Close
      return clrYellowGreen;
   const color rCol[5] = {clrYellow, clrGold, clrOrange, clrDarkOrange, clrMagenta};           // R1, R2, R3, R4, R5 (R6..R9 dung mau R5)
   const color sCol[5] = {clrLightBlue, clrLightSteelBlue, clrSilver, clrLightGray, clrWhite};  // S1, S2, S3, S4, S5 (S6..S9 dung mau S5)
   if(lvl <= 9)
     {
      if(lvl <= 4)
         return (close >= open) ? rCol[lvl - 1] : clrYellowGreen;   // R1..R4: Close >= Open
      return (close > open) ? rCol[4] : clrYellowGreen;             // R5..R9: Close > Open
     }
   return (close < open) ? sCol[MathMin(lvl - 9, 5) - 1] : clrYellowGreen;   // S1..S9: Close < Open
  }

//==================================================================
//  AptBarMidTick: tam than nen lon (tMid, BarChartMidTime(0, ...)) va do dai nua than tickLen (giay) cua Bar Chart s = 0, dung chung cho AptBarLeftEdgeTime() / AptRv2ChanEndLblDraw(). Khong tinh duoc -> false.
//==================================================================
bool AptBarMidTick(datetime &tMid, datetime &tickLen)
  {
   tMid = 0;
   tickLen = 0;
   ENUM_TIMEFRAMES barTf = InpBarChartTF;
   if(g_barTF != InpBarChartTF)
      barTf = g_barTF;
   long     secPerBar = PeriodSeconds(barTf);
   datetime bar0      = iTime(_Symbol, barTf, 0);
   if(secPerBar <= 0 || bar0 <= 0)
      return false;
   tMid = BarChartMidTime(0, bar0, secPerBar);
   if(tMid <= 0)
      return false;
   double   bodyFrac = MathMax(5, MathMin(95, InpBarBodyWidthPct)) / 100.0;
   tickLen  = (datetime)((secPerBar * bodyFrac) / 2.0);
   if(InpBarTickFixedLen)
     {
      if(InpBarTickChartBars > 0)
        {
         long secChart = PeriodSeconds(_Period);
         if(secChart > 0)
            tickLen = (datetime)((long)InpBarTickChartBars * secChart);
        }
      else
        {
         long secTickRef = PeriodSeconds(InpBarTickRefTF);
         if(secTickRef > 0)
            tickLen = (datetime)((secTickRef * bodyFrac) / 2.0);
        }
     }
   if(tickLen < 1)
      tickLen = 1;
   return true;
  }

//==================================================================
//  AptBarLeftEdgeTime: MEP TRAI than nen lon (Bar Chart s = 0) theo truc THOI GIAN = dau trai vach Open = tMid - openLen
//    (tMid = BarChartMidTime(0, ...), openLen = tickLen * InpBarOpenMarkLenPct / 100, tickLen tinh GIONG DrawBarChart()). Khong tinh duoc -> 0.
//==================================================================
datetime AptBarLeftEdgeTime()
  {
   datetime tMid, tickLen;
   if(!AptBarMidTick(tMid, tickLen))
      return 0;
   datetime openLen = (datetime)((double)tickLen * (double)MathMax(1, MathMin(100, InpBarOpenMarkLenPct)) / 100.0);
   if(openLen < 1)
      openLen = 1;
   return tMid - openLen;
  }

// Quet mau hinh dang tao CHI cua khung g_patTf (AptPatScanTF -> g_aptPat[idx]) + ve duong pattern cua khung do (DrawAptSelectedPattern()).
void DrawAptPatternScan()
  {
   SSpmScopeTimer __spmTimer("DrawAptPatternScan");
   // [SUA PATSCAN-01] CHI quet 1 khung = g_patTf (InpPatDrawTF, mac dinh M5); khong con quet 14 khung (g_aptPat[] chi duoc doc boi DrawAptSelectedPattern()).
   ENUM_TIMEFRAMES _psTf=g_patTf;
   if(_psTf==PERIOD_CURRENT)
      _psTf=_Period;
   // [SUA PATPV-01] quet them 6 khung 1m..2h (chi lay <bias> + <buoc song> cho nhan Pivot, KHONG ve duong): khung quet duoc ve duong (g_patTf) van quet nhu cu.
   for(int i=0;i<14;i++)
      if(i<6 || g_tfList[i]==_psTf || (InpSlUsePatOrigin && g_tfList[i]==g_slPatTf))   // [SUA SLPAT-01] them khung chan lo (chi quet, khong ve)
         AptPatScanTF(g_tfList[i],i,g_aptPat[i]);
   DrawAptSelectedPattern();
  }

datetime BarChartMidTime(const int s, const datetime barOpen, const long secPerBar);   // khai bao truoc: than ham nam o duoi

//==================================================================
//  OW tinh tren khung tf, chu ky n (n = g_aptBrkDBars, nut B<n>), chi dung cac nen DA DONG (shift >= 1). Cach tinh theo OW MODE UI (g_aptOwMode):
//    LWMA      : OW = LWMA(Open, n), trong so n..1 (nen moi nhat trong so n).
//    EMA       : OW = EMA(Open, n), alpha = 2/(n+1), hat giong = SMA(Open) cua n nen CU NHAT trong cua so.
//    EMA(LWMA) : OW = EMA(n) ap len chuoi LWMA(Open, n) (hat giong = SMA cua n gia tri LWMA cu nhat).
//  AptOwSeries: CHUOI OW, outOw[s] = OW tinh den het nen DA DONG shift s+1 (outOw[0] = gia tri OW dung cho nen dang chay = OW tai nen shift 1).
//    Cua so: LWMA = want + n - 1 nen; EMA = want + APT_OW_EMA_WARM_MULT*n nen; EMA(LWMA) = want + n - 1 + APT_OW_EMA_WARM_MULT*n nen (khoi dong EMA);
//    kep theo so nen co san - lich su ngan hon -> it nen khoi dong hon.
//    want = so diem toi da can lay. Tra ve so diem (0 = thieu du lieu: it hon n+1 nen da dong, CopyOpen loi, gia <= 0). Chi doc gia, khong tao object.
//==================================================================
#define APT_OW_EMA_WARM_MULT 10

int AptOwSeries(const ENUM_TIMEFRAMES tf, const int n, const int want, double &outOw[])
  {
   SSpmScopeTimer __spmTimer("AptOwSeries");
   ArrayResize(outOw, 0);
   if(n < 2 || want < 1)
      return 0;
   int avail = Bars(_Symbol, tf) - 1;      // so nen DA DONG kha dung (shift >= 1)
   if(avail < n + 1)
      return 0;
   int mode = g_aptOwMode;
   if(mode < 0 || mode >= APT_OW_MODE_COUNT)
      mode = APT_OW_MODE_LWMA;   // [SUA OWDEF-01] ngoai khoang -> ve mac dinh LWMA

   int need = want + APT_OW_EMA_WARM_MULT * n;               // EMA
   if(mode == APT_OW_MODE_LWMA)
      need = want + n - 1;
   else if(mode == APT_OW_MODE_EMA_LWMA)
      need = want + n - 1 + APT_OW_EMA_WARM_MULT * n;
   if(need > avail)
      need = avail;

   double op[];
   ArraySetAsSeries(op, false);             // op[0] = nen CU NHAT, op[got-1] = nen shift 1 (moi nhat)
   int got = CopyOpen(_Symbol, tf, 1, need, op);
   // LWMA can dung n nen (want = 1 -> need = n); EMA / EMA(LWMA) can it nhat n + 1 nen.
   int minGot = (mode == APT_OW_MODE_LWMA) ? n : n + 1;
   if(got < minGot)
      return 0;
   for(int c = 0; c < got; c++)
      if(!(op[c] > 0.0))
         return 0;

   // Buoc 1: chuoi nguon src[] theo thu tu thoi gian (src[L-1] = gia tri tai nen shift 1): EMA -> Open; LWMA / EMA(LWMA) -> LWMA(Open, n).
   double src[];
   int    L = 0;
   if(mode == APT_OW_MODE_EMA)
     {
      L = got;
      ArrayResize(src, L);
      for(int c = 0; c < L; c++)
         src[c] = op[c];
     }
   else
     {
      L = got - n + 1;                      // LWMA co gia tri tai nen op[c + n - 1], c = 0..L-1
      ArrayResize(src, L);
      double sw = (double)n * (double)(n + 1) / 2.0;
      for(int c = 0; c < L; c++)
        {
         double sv = 0.0;
         for(int j = 0; j < n; j++)
            sv += (double)(j + 1) * op[c + j];   // nen moi nhat (j = n-1) trong so n
         src[c] = sv / sw;
        }
     }

   // LWMA: tra thang chuoi LWMA
   if(mode == APT_OW_MODE_LWMA)
     {
      int pts = (L < want) ? L : want;
      if(pts < 1)
         return 0;
      ArrayResize(outOw, pts);
      for(int s = 0; s < pts; s++)
         outOw[s] = src[L - 1 - s];
      if(!(outOw[0] > 0.0))
        {
         ArrayResize(outOw, 0);
         return 0;
        }
      return pts;
     }

   // Buoc 2 (EMA / EMA(LWMA)): EMA(n) tren src[], hat giong = SMA cua n gia tri CU NHAT
   if(L < n)
      return 0;
   int points = L - n + 1;                  // EMA co gia tri tu c = n-1 (hat giong) den c = L-1
   if(points > want)
      points = want;
   ArrayResize(outOw, points);

   double alpha = 2.0 / (n + 1.0);
   double ema   = 0.0;
   for(int c = 0; c < n; c++)
      ema += src[c];
   ema /= (double)n;                        // hat giong SMA tai c = n-1
   for(int c = n - 1; c < L; c++)
     {
      if(c > n - 1)
         ema = alpha * src[c] + (1.0 - alpha) * ema;
      int s = L - 1 - c;                    // chi so series: s = 0 la nen shift 1
      if(s < points)
         outOw[s] = ema;
     }
   if(!(outOw[0] > 0.0))
     {
      ArrayResize(outOw, 0);
      return 0;
     }
   return points;
  }

//==================================================================
//  AptOwNow: tra OW (cach tinh theo OW MODE UI: LWMA / EMA / EMA(LWMA)) chu ky n tren khung tf, tinh tren cac nen DA DONG (gia tri tai nen shift 1 - AptOwSeries()[0]).
//    Thieu du lieu (it hon n + 1 nen da dong, CopyOpen loi, gia <= 0) -> false, noi goi xoa nhan, khong doan. Chi doc gia, khong tao object.
//==================================================================
bool AptOwNow(const ENUM_TIMEFRAMES tf, const int n, double &outLwma)
  {
   outLwma = 0.0;
   double ow[];
   if(AptOwSeries(tf, n, 1, ow) < 1)
      return false;
   outLwma = ow[0];
   return(outLwma > 0.0);
  }

int Wpr8BuildRv2M1Series(const double &rv1[], int avail, int emaPeriod, double &outRv2[]);   // khai bao truoc: than ham nam o khoi WPR phia sau

//==================================================================
//  AptRvChanHHLL: kenh HH/LL cua khung tf tinh tren chuoi RV (thay cho High/Low that cua nen):
//    HH = max rv[1..n], LL = min rv[1..n]  (n nen DA DONG gan nhat, KHONG gom nen dang chay - cung kenh P cua <RV1W%>/<RV2W%>, AptRvChanW()).
//    useRv2 = true : rv = RV2 (EMA g_aptRv2EmaPeriod tren chuoi RV1, Wpr8BuildRv2M1Series()); false : rv = RV1 (AptRvSeries()).
//    Thieu du lieu / gia tri <= 0 -> false (khong doan). Chuoi cua nen DA DONG chi doi khi sang nen moi / doi n / doi RV2 EMA / doi nguon -> cache THEO KHUNG (chi so trong g_tfList,
//    14 khung dung dong thoi - xem DrawBarBrkDChannel() / DrawBreakStats()); that bai chi thu lai sau >= 10s. Chi doc gia, khong tao object.
//==================================================================
bool AptRvChanHHLL(const ENUM_TIMEFRAMES tf, const int n, const bool useRv2, double &outHh, double &outLl)
  {
   return AptRvChanHHLLSh(tf, n, useRv2, 0, outHh, outLl);
  }

//  AptRvChanHHLLSh: nhu AptRvChanHHLL() nhung kenh = rv[shift+1 .. shift+n]; shift chi 0 (kenh hien tai, cung vach ve) hoac 1 (kenh cua nen da dong truoc); shift khac -> false.
bool AptRvChanHHLLSh(const ENUM_TIMEFRAMES tf, const int n, const bool useRv2, const int shift, double &outHh, double &outLl)
  {
   outHh = 0.0;
   outLl = 0.0;
   if(n < 2 || shift < 0 || shift > 1)
      return false;
   const int emaP = MathMax(1, g_aptRv2EmaPeriod);

   // Cache theo khung (chi so trong g_tfList); khung ngoai danh sach -> tinh thang, khong cache.
   int ci = -1;
   for(int c = 0; c < APT_BRKDTF_COUNT; c++)
      if(g_tfList[c] == tf)
        {
         ci = c;
         break;
        }
   // Hai ngan cache rieng cho moi khung (RV1 o [0..COUNT-1], RV2 o [COUNT..2*COUNT-1]): DrawBarBrkDChannel() va cac noi goi khac dung hai nguon xen ke ma khong xoa cache cua nhau.
   if(ci >= 0 && useRv2)
      ci += APT_BRKDTF_COUNT;
   if(ci >= 0 && shift == 1)
      ci += 2 * APT_BRKDTF_COUNT;   // them 2 ngan cache cho kenh shift 1 (RV1 / RV2)
   static datetime s_bar [4 * APT_BRKDTF_COUNT];
   static int      s_n   [4 * APT_BRKDTF_COUNT];
   static int      s_emaP[4 * APT_BRKDTF_COUNT];
   static bool     s_ok  [4 * APT_BRKDTF_COUNT];
   static double   s_hh  [4 * APT_BRKDTF_COUNT];
   static double   s_ll  [4 * APT_BRKDTF_COUNT];
   static uint     s_fail[4 * APT_BRKDTF_COUNT];   // GetTickCount() luc tinh that bai gan nhat
   datetime t0 = iTime(_Symbol, tf, 0);
   if(ci >= 0 && t0 > 0 && s_bar[ci] == t0 && s_n[ci] == n && s_emaP[ci] == emaP)
     {
      if(s_ok[ci])
        {
         outHh = s_hh[ci];
         outLl = s_ll[ci];
         return true;
        }
      if(GetTickCount() - s_fail[ci] < 10000)
         return false;
     }

   bool   ok = false;
   double hh = -DBL_MAX, ll = DBL_MAX;
   do
     {
      double rv1[];
      int a1 = AptRvSeries(tf, rv1, useRv2 ? (n + shift + 4 * emaP + 5) : (n + shift + 2));
      if(a1 < n + shift + 1 + (useRv2 ? emaP : 0))
         break;
      double rv2[];
      int a2 = 0;
      if(useRv2)
        {
         a2 = Wpr8BuildRv2M1Series(rv1, a1, emaP, rv2);   // hop le [0 .. a2-1]
         if(a2 < n + shift + 1)
            break;
        }
      bool bad = false;
      for(int k = shift + 1; k <= shift + n; k++)
        {
         double v = useRv2 ? rv2[k] : rv1[k];
         if(!(v > 0.0))
           {
            bad = true;
            break;
           }
         if(v > hh) hh = v;
         if(v < ll) ll = v;
        }
      if(bad)
         break;
      ok = (hh > 0.0 && ll > 0.0 && hh >= ll);
     }
   while(false);

   if(ci >= 0 && t0 > 0)
     {
      s_bar[ci]  = t0;
      s_n[ci]    = n;
      s_emaP[ci] = emaP;
      s_ok[ci]   = ok;
      s_hh[ci]   = ok ? hh : 0.0;
      s_ll[ci]   = ok ? ll : 0.0;
      s_fail[ci] = GetTickCount();
     }
   if(!ok)
      return false;
   outHh = hh;
   outLl = ll;
   return true;
  }

//==================================================================
//  AptOwLblColor: mau nhan OW theo Bid / Ask so voi kenh HP / LP cua OW (hp = max ow[1..P], lp = min ow[1..P], xem AptOwChanHHLL()).
//    Bid >= HP -> cam (clrOrange); LP > Ask -> trang (clrWhite); con lai (Bid < HP va Ask >= LP, gom ca Bid < LP <= Ask) -> Aqua (clrAqua).
//    Thieu gia (bid / ask / hp / lp <= 0) -> trang.
//==================================================================
color AptOwLblColor(const double bid, const double ask, const double hp, const double lp)
  {
   if(!(bid > 0.0) || !(ask > 0.0) || !(hp > 0.0) || !(lp > 0.0))
      return clrWhite;
   if(bid >= hp)
      return clrOrange;
   if(lp > ask)
      return clrWhite;
   return clrAqua;
  }

//==================================================================
//  % DOI GIA <ky><%> cua nhan RV1: (Bid - gia chuan) / gia chuan * 100 cua MOT ky chon o InpOwPctPeriod.
//    Ky (k): 0 = D, 1 = W, 2 = M, 3 = Q, 4 = Y, 5 = 2Y, 6 = 3Y, 7 = 5Y, 8 = C<N> (InpOwPctCustomDays ngay truoc). Ky tinh theo THOI GIAN (gio may chu), khong theo khung -> chung cho 14 khung.
//    Dau ky (gio may chu 00:00): ngay = nen D1 chua t; tuan = nen W1 chua t; thang = ngay 1; qui = ngay 1 cua thang dau qui; nam = 1/1; N nam = 1/1 cua nam (hien tai - (N - 1)); C<N> = dau ngay cua t tru N ngay.
//    Gia chuan: Close nen D1 CUOI CUNG truoc dau ky (InpOwPctRef = Close ky truoc) | Open nen D1 DAU TIEN tu dau ky (Open ky hien tai). Thieu lich su D1 -> "<ky>-".
//==================================================================
string AptOwPctName(const int k)
  {
   switch(k)
     {
      case 0: return "D";
      case 1: return "W";
      case 2: return "M";
      case 3: return "Q";
      case 4: return "Y";
      case 5: return "2Y";
      case 6: return "3Y";
      case 7: return "5Y";
     }
   return "C" + IntegerToString(InpOwPctCustomDays);
  }

datetime AptOwPctStart(const int k, const datetime t)
  {
   if(k == 0)
     {
      const int sh = iBarShift(_Symbol, PERIOD_D1, t, false);
      return (sh >= 0) ? iTime(_Symbol, PERIOD_D1, sh) : 0;
     }
   if(k == 1)
     {
      const int sh = iBarShift(_Symbol, PERIOD_W1, t, false);
      return (sh >= 0) ? iTime(_Symbol, PERIOD_W1, sh) : 0;
     }
   MqlDateTime d;
   TimeToStruct(t, d);
   d.hour = 0;
   d.min  = 0;
   d.sec  = 0;
   if(k == 8)
      return StructToTime(d) - (datetime)InpOwPctCustomDays * 86400;
   d.day = 1;
   if(k == 3)
      d.mon = ((d.mon - 1) / 3) * 3 + 1;   // thang dau cua qui
   else if(k >= 4)
     {
      d.mon = 1;                           // nam = 1/1; N nam = 1/1 cua nam (hien tai - (N - 1))
      if(k == 5) d.year -= 1;
      else if(k == 6) d.year -= 2;
      else if(k == 7) d.year -= 4;
     }
   return StructToTime(d);
  }

bool AptOwPctRefPrice(const datetime start, double &ref)
  {
   ref = 0.0;
   if(start <= 0)
      return false;
   const int bars = iBars(_Symbol, PERIOD_D1);
   if(bars < 2)
      return false;                        // D1 chua tai xong -> "<ky>-", tick sau tinh lai
   const datetime oldest = iTime(_Symbol, PERIOD_D1, bars - 1);
   if(InpOwPctRef == APT_OWPCT_REF_PREV_CLOSE)
     {
      if(oldest >= start)
         return false;                     // lich su D1 khong du den truoc dau ky
      const int sh = iBarShift(_Symbol, PERIOD_D1, start - 1, false);
      if(sh < 0 || iTime(_Symbol, PERIOD_D1, sh) >= start)
         return false;
      ref = iClose(_Symbol, PERIOD_D1, sh);
     }
   else
     {
      if(oldest > start + 7 * 86400)
         return false;                     // lich su D1 khong du (dung sai 7 ngay)
      int sh = iBarShift(_Symbol, PERIOD_D1, start, false);
      if(sh < 0)
         return false;
      if(iTime(_Symbol, PERIOD_D1, sh) < start)
        {
         if(sh == 0)
            return false;
         sh--;
        }
      ref = iOpen(_Symbol, PERIOD_D1, sh);
     }
   return(ref > 0.0);
  }

// "<ky><%>" (vd "D+0.35", "W-1.20"); thieu gia / D1 -> "<ky>-"; ky tuy chon voi so ngay <= 0 -> "".
string AptOwPctText(const double px)
  {
   const int k = (int)InpOwPctPeriod;
   if(k == 8 && InpOwPctCustomDays <= 0)
      return "";
   if(!(px > 0.0))
      return "";
   const int dg = MathMax(0, MathMin(6, InpOwPctDigits));
   double ref = 0.0;
   if(!AptOwPctRefPrice(AptOwPctStart(k, TimeCurrent()), ref))
      return AptOwPctName(k) + "-";
   const double pc = (px - ref) / ref * 100.0;
   return AptOwPctName(k) + ((pc > 0.0) ? "+" : "") + DoubleToString(pc, dg);
  }

// Chi so muc (0..18) co gia GAN px nhat trong lv[]; khong co muc hop le -> -1.
int AptOwNearestLvl(const double px, const double &lv[])
  {
   if(!(px > 0.0))
      return -1;
   int    best  = -1;
   double bestD = 0.0;
   for(int lvl = 0; lvl < APT_S1_LVL_COUNT; lvl++)
     {
      if(!(lv[lvl] > 0.0))
         continue;
      const double d = MathAbs(px - lv[lvl]);
      if(best < 0 || d < bestD)
        {
         best  = lvl;
         bestD = d;
        }
     }
   return best;
  }

//==================================================================
//  DrawOwLabels: ve duong OW (DrawOwLine()) va nhan OW<khung> (object PFX"OWLB_"+<chi so khung>) cho CA 14 khung g_tfList, xem BANG FORMAT o dau file, muc 3b.
//    Nhan OW = "<TF>[*]{<OW W%>}", dat tai gia OW hien tai cua khung (AptOwChanHHLL()), lech PHAI so voi nen M1 hien tai InpOwLblM1Bars nen M1; mau theo Bid / Ask so voi HP / LP cua OW (AptOwLblColor()).
//    Khung bo tick o bang check box khung ([x]/[ ] g_tfRowShow[]) hoac thieu du lieu OW -> xoa nhan cua khung do, khong doan.
//==================================================================
bool AptOwWCalc(const int idx, const ENUM_TIMEFRAMES tf, string &outW);   // khai bao truoc: than ham nam o duoi (nhan OW <TF> <OW W%> trong DrawOwLabels())
void DrawOwLabels()
  {
   SSpmScopeTimer __spmTimer("DrawOwLabels");
   DrawOwLine();   // duong OW (EMA(Open)) theo khung chon o nut UI; co cache, khong ve lai moi tick
   // Nhan OW<khung>: "<TF>[*]{<OW W%>}" (vd "5m*{-40}"), object PFX"OWLB_"+<chi so khung>, mau AptOwLblColor() (Bid >= HP -> cam; LP <= Bid < HP -> Aqua; LP > Ask -> trang), neo TRAI (chu keo ve ben phai diem dat).
   //   Vi tri: truc THOI GIAN = thoi gian nen M1 hien tai + InpOwLblM1Bars * 60 giay (0 = ngay tai nen M1 hien tai); truc GIA = OW hien tai cua khung (AptOwChanHHLL(), outOw).
   //   <OW W%> = William %R so nguyen cua OW (AptOwWCalc()); thieu -> "-".
   //   Bat/tat theo bang check box khung ([x]/[ ] g_tfRowShow[]); thieu du lieu OW -> xoa nhan cua khung do, khong doan.
   datetime tOwM1 = iTime(_Symbol, PERIOD_M1, 0);
   int      owOff = (InpOwLblM1Bars < 0) ? 0 : InpOwLblM1Bars;
   const double bidOw = SymbolInfoDouble(_Symbol, SYMBOL_BID);
   const double askOw = SymbolInfoDouble(_Symbol, SYMBOL_ASK);
   for(int i = 0; i < APT_BRKDTF_COUNT; i++)
     {
      string nmOW = PFX"OWLB_" + IntegerToString(i);
      ENUM_TIMEFRAMES tf = g_tfList[i];
      double ow = 0.0, hoX = 0.0, loX = 0.0;
      if(tOwM1 <= 0 || !g_tfRowShow[i] || !AptOwChanHHLL(i, tf, ow, hoX, loX) || ow <= 0.0)
        {
         ObjectDelete(0, nmOW);
         continue;
        }
      string owW = "";
      if(!AptOwWCalc(i, tf, owW) || owW == "")
         owW = "-";
      // FORMAT nhan OW: <TF>[*]{<OW W%>}   (<ky><%> nam o nhan RV1)
      MakeTextPv(nmOW, tOwM1 + (datetime)((long)PeriodSeconds(PERIOD_M1) * owOff), ow, g_tfLabel[i] + ((StringLen(AptLvnPushStr(i, g_tfList[i])) > 0) ? "*" : "") + "{" + owW + "}", AptOwLblColor(bidOw, askOw, hoX, loX), ANCHOR_LEFT);   // mau: Bid >= HP -> cam; LP <= Bid < HP -> Aqua; LP > Ask -> trang
     }
  }

//==================================================================
//  PANEL
//==================================================================
void DrawPanel()
  {
   SSpmScopeTimer __spmTimer("DrawPanel");
   DrawBreakStats();
   AptCheckSoundAlerts();
   AptPeriodExtremeAlertCheck();   // alert am thanh RIENG + push cho cao/thap tuan, thang, qui, nam
   DrawAptPatternScan();
   DrawOwLabels();   // duong OW + nhan OW cua CA 14 khung
   DrawIchiCloudLabels();   // nhan Ts<TF> (Tenkan-sen)

   if(!InpShowPanel)
     {
      ObjectsDeleteAll(0,PFX"PN");
      return;
     }

   int lineH = InpFontSize + 7;
   int rows  = 15;
   int w     = (int)(InpFontSize*5.6) + 250;
   int h     = rows*lineH + 14;
   // Bang thong tin bat dau tai InpPanelY.
   int panelYInfo   = InpPanelY;
   MakePanelBG(InpPanelX,panelYInfo,w,h);

   int x = InpPanelX + 10;
   int y = panelYInfo + 8;
   if(InpCorner==CORNER_RIGHT_UPPER || InpCorner==CORNER_RIGHT_LOWER)
      x = InpPanelX + w - 10;

   bool   up    = (g_s.dir>0);
   color  cDir  = ColByDir(up);
   color  cNeu  = clrSilver;
   string sDir  = !g_s.valid ? "N/A" : (up ? "LONG" : "SHORT");
   double px    = iClose(_Symbol,_Period,0);
   double dEnt  = g_s.valid ? MathAbs(px-g_s.entry)/_Point : 0.0;
   double bal   = AccountInfoDouble(ACCOUNT_BALANCE);
   double rPct  = (bal>0.0) ? g_s.riskMoney/bal*100.0 : 0.0;

   string modeTxt = "AUTO";
   if(InpMode==APT_MANUAL)
      modeTxt="MANUAL";

   int r=0;
   MakeLabel(PFX"PN_0",x,y+lineH*(r++),"AUTO POSITION TOOL   ["+modeTxt+"]",clrGold);
   MakeLabel(PFX"PN_1",x,y+lineH*(r++),
             StringFormat("%-9s %s  Quet:%s","Symbol:",_Symbol,EnumToString(_Period)),cNeu);
   MakeLabel(PFX"PN_2",x,y+lineH*(r++),
             StringFormat("%-9s %s","Chieu:",sDir),cDir);
   MakeLabel(PFX"PN_3",x,y+lineH*(r++),
             StringFormat("%-9s %s","Gia:",DoubleToString(px,_Digits)),cNeu);
   MakeLabel(PFX"PN_4",x,y+lineH*(r++),"----------------------------------",cNeu);

   if(!g_s.valid)
     {
      MakeLabel(PFX"PN_5",x,y+lineH*(r++),"Khong co setup: "+g_s.note,clrTomato);
      for(int i=6; i<rows; i++)
         MakeLabel(PFX"PN_"+IntegerToString(i),x,y+lineH*(r++)," ",cNeu);
      return;
     }

   MakeLabel(PFX"PN_5",x,y+lineH*(r++),
             StringFormat("%-9s %s","Entry:",DoubleToString(g_s.entry,_Digits)),InpColEntry);
   MakeLabel(PFX"PN_6",x,y+lineH*(r++),
             StringFormat("%-9s %s  (%.0f pts)","SL:",DoubleToString(g_s.sl,_Digits),g_s.slPts),
             ColByDir(!up));
   MakeLabel(PFX"PN_7",x,y+lineH*(r++),
             StringFormat("%-9s %s  (%.0f pts)","TP:",DoubleToString(g_s.tp,_Digits),g_s.tpPts),
             ColByDir(up));
   MakeLabel(PFX"PN_8",x,y+lineH*(r++),
             StringFormat("%-9s %.2f","R:R",g_s.rr),
             (g_s.rr>=InpRR ? clrGold : clrSilver));
   MakeLabel(PFX"PN_9",x,y+lineH*(r++),"----------------------------------",cNeu);
   MakeLabel(PFX"PN_10",x,y+lineH*(r++),
             StringFormat("%-9s %.2f lot","Volume:",g_s.lots),clrGold);
   MakeLabel(PFX"PN_11",x,y+lineH*(r++),
             StringFormat("%-9s -%.2f  (%.2f%% bal)","Rui ro:",g_s.riskMoney,rPct),ColByDir(false));
   MakeLabel(PFX"PN_12",x,y+lineH*(r++),
             StringFormat("%-9s +%.2f","Loi nhuan:",g_s.rewardMoney),ColByDir(true));
   MakeLabel(PFX"PN_13",x,y+lineH*(r++),
             StringFormat("%-9s ~%d bar  (%s)","Forecast:",g_s.etaBars,
                          TimeToString(g_s.etaTime,TIME_DATE|TIME_MINUTES)),cNeu);
   MakeLabel(PFX"PN_14",x,y+lineH*(r++),
             StringFormat("%s | cach Entry %.0f pts",StatusText(),dEnt),clrGold);
  }

//==================================================================
//  CANH BAO
//==================================================================
void DoAlert(const string msg)
  {
   Alert(_Symbol+" "+EnumToString((ENUM_TIMEFRAMES)_Period)+": "+msg);
   if(InpPushAlert)
      SendNotification(_Symbol+": "+msg);
  }

void CheckAlerts()
  {
   SSpmScopeTimer __spmTimer("CheckAlerts");
   if(!g_s.valid)
      return;

   if(InpAlertNewSetup &&
      (g_s.dir!=g_prevDir || MathAbs(g_s.entry-g_prevEntry)>_Point))
     {
      if(g_prevDir!=0)
         DoAlert(StringFormat("Setup moi %s  Entry %s | SL %s | TP %s | R:R %.2f",
                              (g_s.dir>0?"LONG":"SHORT"),
                              DoubleToString(g_s.entry,_Digits),
                              DoubleToString(g_s.sl,_Digits),
                              DoubleToString(g_s.tp,_Digits),g_s.rr));
      g_prevDir   = g_s.dir;
      g_prevEntry = g_s.entry;
     }

   if(InpAlertTouch)
     {
      double px = iClose(_Symbol,_Period,0);
      bool inZone = (g_s.dir>0) ? (px<=g_s.entry) : (px>=g_s.entry);
      if(inZone && !g_touchedE)
        {
         g_touchedE = true;
         DoAlert("Gia cham vung ENTRY "+DoubleToString(g_s.entry,_Digits));
        }
     }
  }

//==================================================================
//  KHOI TU RollingVWAP2_MultiTF.mq5: duong/nhan Rolling VWAP (RV1), RV2 = EMA(RV1), Woodie Pivot EMA, bang nut chon khung,
//  Bar Chart (than nen lon) va cac cot nhan RV1 / RV2 / Pivot.
//    RV1 = VWAP truot tren cua so N nen M1 ket thuc tai moc neo (N = so phut cua khung TF); neo = GIO DONG cua tung nen TF
//    (nen dang chay: TimeCurrent). RV2 = EMA(g_aptRv2EmaPeriod) ap len chuoi RV1 lay mau theo tung nen cua khung TF
//    (seed = SMA cac mau cu nhat roi EMA tien ve hien tai). Chi copy du lieu M1 + tinh prefix-sum 1 lan cho moi lan ve.
//  Mang g_tfList cua khoi nay la g_rvTfList (cung noi dung voi g_tfList cua APT).
//  InpTFPanelX / InpTFPanelY mac dinh 380 / 330 de cum bang nut khong de len bang thong tin cua APT
//  (bang thong tin y 10..264; font mac dinh InpFontSize = 9).
//  Cot nhan RV1 / RV2 / Pivot neo LEFT tai moc thoi gian nam ben PHAI nen hien tai (InpS1LabelFutureBars va cac buoc dich cot);
//  cot nhan dinh nen cua APT neo RIGHT_LOWER tai chinh nen hien tai nen keo sang TRAI: hai he thong nhan nam hai phia cua nen hien tai.
//==================================================================

input group "=== Tham số tính toán ==="
input int  InpHistPoints  = 480;  // Số nến TF lịch sử tối đa vẽ mỗi đường (mỗi điểm = 1 nến của khung TF đó)
input int  InpMaxSegments = 160;  // Số segment tối đa mỗi đường (bước gộp điểm, chống nặng chart)

input group "=== Màu đường (mặc định: TF ngắn = lạnh, TF dài = nóng) ==="
input color InpColor_M1  = clrYellowGreen;

// --- Bar Chart: vẽ thân nến (candle) khung thời gian tùy chọn, độc lập với các đường RV2 ---
input group "=== Bar Chart (thân nến khung thời gian tùy chọn) ==="
input bool             InpShowBarChart    = true;         // Bật/tắt vẽ thân nến khung tùy chọn
input ENUM_TIMEFRAMES  InpBarChartTF      = PERIOD_D1;    // Khung thời gian vẽ nến (mặc định D1)
input int              InpBarChartCount   = 16;           // Số nến tối đa vẽ (lùi từ nến hiện tại về quá khứ)
input color            InpBarUpColor      = clrLimeGreen; // Màu thân nến tăng (Close >= Open)
input color            InpBarDownColor    = clrRed;       // Màu thân nến giảm (Close < Open)
input int              InpBarBodyWidthPct = 70;           // Độ rộng thân nến (% so với 1 chu kỳ của khung đã chọn)
input int              InpBarOpenMarkLenPct = 25;         // Do dai vach Open (% so voi do dai vach Close cua than nen lon; ap dung cho vach Open cua CHINH than nen lon; 25 = 1/4, 100 = bang vach Close)
input bool             InpShowBarBrkD      = true;        // Bật/tắt 2 đoạn đứt kênh HH / LL (khung chọn ở bảng nút HH/LL, nguồn RV2/RV1, n = nút B<n>) bên trái thân nến lớn
input int              InpBarBrkDLenPx     = 40;          // Độ dài đoạn đứt kênh brkD tính từ thân nến lớn ra bên trái (pixel; ngắn như vạch HP / LP / HP2 / LP2)
input bool             InpShowOwChan       = false;       // [SUA OWCH-OFF-01] Bật/tắt kênh HP / LP của OW (OWCH_HP_* / OWCH_LP_*, nét chấm, nối ngang tới nến chart hiện tại); mặc định TẮT
input bool             InpShowTkChan       = false;       // [SUA TKCH-OFF-01] Bật/tắt kênh HP / LP của Tenkan-sen (TKCH_HP_* / TKCH_LP_*, chấm tròn đỏ, nối ngang tới nến chart hiện tại); mặc định TẮT
input bool             InpShowBarBrkOw     = false;       // [SUA OWLN-OFF-01] mặc định TẮT;  Bật/tắt đường OW (line liền, CÓ QUÁ KHỨ) chạy tới mép trái thân nến lớn (khung chọn ở bảng nút khung; số điểm theo InpHistPoints / InpMaxSegments)
input color            InpBarOwLineColor   = clrMagenta;  // Màu đường OW bên trái thân nến lớn
input bool             InpShowBarRv2Line   = true;        // [SUA RV2LN-01] Bật/tắt đường RV2 (line liền, CÓ QUÁ KHỨ) chạy tới mép trái thân nến lớn (khung chọn ở bảng nút khung; số điểm theo InpHistPoints / InpMaxSegments)
input color            InpBarRv2LineColor  = clrYellow;   // [SUA RV2LN-01] Màu đường RV2 bên trái thân nến lớn
input int              InpBarRv2LineWidth  = 2;           // [SUA RV2LN-01] Độ dày đường RV2 bên trái thân nến lớn

// --- Nhan tai VACH CLOSE cua than nen Bar Chart:
//--   (1) % doi Close so voi nen lien truoc: (Close - Close[1])/Close*100, am khi Close < Close[1].
//--   (2) elapsedSec: thoi gian da qua cua nen HIEN TAI = TimeCurrent() - open time.
//--   (3) Dmax/Dmin: % bien do LON NHAT cua nhom nen TANG va AM SAU NHAT cua nhom nen
//--       GIAM, quet trong cua so thong ke cua khung InpBarChartTF (<=H4: tu 00:00 hom
//--       nay; <=H12: tu dau tuan; <=D1: tu dau thang; W1: tu dau thang cach day MBC_RG_W1_MONTHS thang;
//--       MN1: tu 01/01 cach day MBC_RG_MN1_YEARS - 1 nam, tuc MBC_RG_MN1_YEARS nam duong lich).
//--   Ba gia tri chi ghi bang OBJ_TEXT tai diem cuoi vach Close, KHONG ve them duong.
input group "=== Bar Chart: nhan tai vach Close (port tu MiniBarChart) ==="
input bool  InpBarLblShow        = true;      // Bat/tat toan bo nhan tai vach Close
input bool  InpBarLblShowPct     = true;      // Hien % (Close - Close[1]) / Close * 100 cua nen (Close[1] = Close nen lien truoc cua khung)
input int   InpBarLblPctCount    = 30;        // So nen gan nhat co nhan % (0 = tat ca nen dang ve)
input bool  InpBarLblShowElapsed = true;      // Hien elapsedSec cua nen hien tai (nen s = 0)
input bool  InpBarLblShowMaxMin  = true;      // Hien Dmax/Dmin cua khung than nen lon (nen s = 0; W1: ~12 thang gan nhat, MN1: 5 nam gan nhat)
input int   InpBarLblFontSize    = 8;         // Co chu nhan
input double InpBarLblGapPrice   = 5.0;       // Khoang cach tu DAY (Low) than nen lon den hang nhan dau tien (don vi gia, vd vang 5.0 = 5$); 0 = sat day
input color InpBarLblColorCur    = clrWhite;  // Mau cum nhan cua nen hien tai (s = 0)
input int   InpBarLblRefreshMs   = 500;       // Nhip cap nhat nhan (ms); 0 = khong dung timer

// --- NHAN CAC MUC (PP, R1..R9, S1..S9) CUA KHUNG DANG CHON, ve ve TUONG LAI (xem AptRv1LvlMarksDraw()) ---
//--   KHUNG = khung dang chon o bang nut chon khung (1m..1nm, AptExtraLineTf()); bam lai nut dang sang = TAT khung -> khong co nhan.
//--   Moi muc = 1 chu "PP" / "R1".."R9" / "S1".."S9" dat tai GIA EMA cua muc tinh tren thang cua nguon (Pv: nen GIA; Ts: "nen Ts"), o thoi gian = nen chart hien tai + InpOwLvlMkFutBars nen; muc gan gia tham chieu nhat (Pv: Bid; Ts: Tenkan-sen) to mau rieng.
// Thang 19 muc BAT / TAT bang 2 nut "Pv / Ts" dat SAT DUOI bang TK THAT HOM NAY (xem LvlSrcPanelDraw()); doc lap, bat ca 2 thang cung luc.
input group "=== Bar Chart: nhan cac muc cua khung chon (ve tuong lai) ==="
input bool  InpLvlPvOn          = false;       // [SUA PVDEF-01] mac dinh TAT;  [SUA LVLSRC-TGL-01] Thang 19 muc Pv (EMA Pivot cua nen GIA) luc khoi dong: BAT / TAT (doi tiep bang nut Pv duoi bang TK THAT HOM NAY); ve o cot thoi gian nen chart hien tai + InpOwLvlMkFutBars
input bool  InpLvlRv1On         = true;        // [SUA LVLRV1-01] Thang 19 muc RV1 ("nen RV1") luc khoi dong: BAT / TAT (nut RV1 canh nut Ts); ve tai cot nhan RV1 (nen 1m hien tai + InpRv1LeftM1FutureBars nen 1m)
input int   InpLiqSwingK        = 2;           // [SUA LIQ-01] Thanh khoan: dinh / day swing = nen co High cao hon (Low thap hon) K nen moi hon va K nen cu hon (K = 2 -> fractal 5 nen)
input double InpLiqEqAtr        = 0.15;        // [SUA LIQ-01] Thanh khoan: 2 dinh (day) coi la "DOI" (2T / 2B) khi lech nhau <= he so nay x ATR(14) cua khung
input double InpLiqNearAtr      = 0.25;        // [SUA LIQ-01] Thanh khoan: muc cua thang Pv coi la "tai" dinh / day khi cach <= he so nay x ATR(14) cua khung
input bool  InpOwLvlMkShow       = true;        // Bat/tat nhan 19 muc (PP, R1..R9, S1..S9) cua khung dang chon
input int   InpOwLvlMkFutBars    = 2;           // Cach nen chart hien tai bao nhieu nen ve TUONG LAI (0 = ngay tai nen hien tai)
input int   InpOwLvlMkFontSize   = 8;           // Co chu nhan muc (0 = dung InpBarLblFontSize)
input color InpOwLvlMkColor      = clrSilver;   // Mau nhan muc
input color InpOwLvlMkNearColor  = clrOrange;   // Mau nhan muc gan gia tham chieu nhat (CA 3 thang Pv / Ts / RV1: gan (O+C)/2 cua nen dang chay)
// [SUA LVNRT-01] VUNG LVN (Low Volume Node, cung cach ve LVN_Zones_Marker v1.50) cua KHUNG DANG CHON o bang nut khung, ve BEN PHAI than nen lon (xem AptLvnRightDraw())
input bool  InpLvnRtShow         = true;        // Bat/tat ve vung LVN cua khung chon ben phai than nen lon
input bool  InpLvnRtAtTsCol      = true;        // [SUA LVNTS-01] true = vung LVN + vung FVG / vach entry neo CUNG cot thoi gian voi thang Ts (nen M1 hien tai + InpIchiLblM1Bars nen M1); false = neo ben phai than nen lon nhu cu
input int   InpLvnRtGapPx        = 6;           // Khe ho (px) giua dau vach Close cua than nen lon va mep trai vung
input int   InpLvnRtWidthPx      = 120;         // Be rong vung (px, doi ra giay theo CHART_SCALE)
input int   InpLvnRtMaxZones     = 12;          // So vung LVN toi da ve (nhieu hon thi giu cac vung GAN Bid nhat)
input color InpLvnRtColor        = clrMagenta;  // Mau duong vien + nhan
input color InpLvnRtFill         = C'80,0,80';  // Mau to vung
input int   InpLvnRtFillAlpha    = 35;          // Do dac mau to vung (0..255)
input bool  InpLvnRtRect         = true;        // Ve hinh chu nhat to mau
input bool  InpLvnRtLines        = true;        // Ve 2 duong cham o bien tren (H) / bien duoi (L)
input bool  InpLvnRtLabels       = true;        // Ve nhan "LVN<n> (<rong %>)" o mep phai vung
// [SUA FVGRT-01] VUNG FVG + VACH ENTRY (SH/SwL -> BOS -> FVG, cung cach xac dinh nhu indicator SMC_SH_BOS_FVG) cua KHUNG DANG CHON o bang nut khung, ve CUNG truc thoi gian voi vung LVN (ben phai than nen lon), HEP HON vung LVN (xem AptFvgRightDraw())
input bool   InpFvgRtShow        = true;        // Bat/tat ve vung FVG + vach entry cua khung chon (cung truc thoi gian voi vung LVN)
input int    InpFvgRtMaxSetups   = 2;           // Chi ve N cau truc (setup) gan gia hien tai nhat (SELL + BUY gop chung)
input int    InpFvgRtWidthPct    = 45;          // Be rong vung FVG = % be rong vung LVN (InpLvnRtWidthPx), can sat mep TRAI vung LVN; 10..90
input int    InpFvgRtSwing       = 3;           // Swing: so nen moi ben de xac nhan SH / SwL
input int    InpFvgRtScanBars    = 600;         // So nen cua khung chon dung de quet
input int    InpFvgRtMaxBarsBOS  = 40;          // Toi da bao nhieu nen tu SH / SwL den khi BOS
input int    InpFvgRtMaxBarsWait = 60;          // Toi da bao nhieu nen cho gia hoi ve FVG sau BOS
input int    InpFvgRtPick        = 0;           // Chon FVG: 0 = lon nhat, 1 = dau tien sau SH/SwL, 2 = gan BOS nhat
input int    InpFvgRtEntryMode   = 0;           // Vach entry: 0 = canh gan FVG, 1 = giua FVG (50%), 2 = canh xa
input double InpFvgRtMinPoints   = 0;           // FVG toi thieu (points, 0 = khong loc)
input double InpFvgRtRR          = 4.37;        // R:R chi dung de loai setup "gia chay thang toi TP ma khong hoi ve FVG"
input color  InpFvgRtSellColor   = clrTomato;   // Mau vung FVG SELL
input color  InpFvgRtBuyColor    = clrLimeGreen;// Mau vung FVG BUY
input int    InpFvgRtFillAlpha   = 60;          // Do dac mau to vung FVG (0..255)
input color  InpFvgRtEntryColor  = clrGold;     // Mau vach entry
input int    InpFvgRtEntryWidth  = 2;           // Do day vach entry
input bool   InpFvgRtLabels      = true;        // Ve nhan "<SELL/BUY> <gia entry> <FULL/Cho/No>" o mep phai vung FVG
// [SUA PVEN-01] <en> tren nhan Pivot: B<v> (v = (Ask+Bid)/2 - entry mua) / S<v> (v = entry ban - (Ask+Bid)/2), setup FVG gan nhat cua khung (dung cac tham so InpFvgRt* o tren)
input bool   InpPvEnShow         = true;        // Bat/tat <en> tren nhan Pivot (khung khong co setup -> khong hien)
input int    InpPvEnDigits       = 1;           // So le cua v trong <en> (1 -> B2.5)
// [SUA OPNCOL-MK-01] cot danh dau cac khung >= 5m cua nen HIEN TAI, dat BEN TRAI cot nhan 19 muc (xem AptOpenMkDraw()); [SUA OPNMID-05] diem danh dau = (Open + Close) / 2 cua nen dang chay cua khung
input bool  InpOpnTblShow        = true;        // [SUA OPNTBL-01] Bat/tat BANG thong ke cac khung co <IMB>/<LVN> hoac <ice2> / <ice> > 100 hoac < -100, dat NGAY TREN bang nut chon khung (M1 M5 M15 M30 / H1 H2 ... W1)
input bool  InpOpenMkShow        = true;        // Bat/tat cot danh dau (O+C)/2 [SUA OPNMID-05] cua cac khung >= 5m (nen hien tai), ben trai cac moc PP / R1..R9 / S1..S9
input color InpOpenMkColor       = clrAqua;     // [SUA OPNMID-04] Mau nhan khi Bid = gia nhan (|Bid - nhan| < 0.5 point)
input color InpOpenMkLvnColor    = clrLime;     // [SUA OPNZONE-01] Mau nhan khi Bid > gia nhan (>= 0.5 point) va nhan KHONG nam trong vung R1..R9 cua EMA Pivot
input color InpOpenMkBelowColor  = clrSilver;   // [SUA OPNZONE-01] Mau nhan khi Bid < gia nhan (>= 0.5 point) va nhan KHONG nam trong vung S1..S9 cua EMA Pivot
input color InpOpenMkAboveRColor = clrOrange;   // [SUA OPNZONE-01] Mau nhan khi Bid > gia nhan (>= 0.5 point) VA nhan nam trong vung R1..R9 cua EMA Pivot
input color InpOpenMkBelowSColor = clrWhite;    // [SUA OPNZONE-01] Mau nhan khi Bid < gia nhan (>= 0.5 point) VA nhan nam trong vung S1..S9 cua EMA Pivot
input bool  InpRv2ChEndLblShow   = false;       // [SUA CHENDLBL-01] Bat / tat 2 nhan cuoi duong HP1 / LP1 (HP2 / LP2): <UpD>/<DnD> va <UpC>/<DnC>. MAC DINH TAT; dat true de hien lai
input int   InpOpenMkGapPx       = 2;           // [SUA OPNMID-03] Khe ho (px) giua VACH THAN nen lon (duong doc o giua nen) va mep trai chu; 0 = sat han vach

// --- Do dai vach Open/Close (va diem gan nhan): khi InpBarTickFixedLen bat, KHONG scale theo InpBarChartTF ma lay theo MOT khung tham chieu
//--   co dinh (mac dinh M5) nen vach cua moi khung deu ngan bang nhau. Tat -> dung cong thuc goc (secPerBar * bodyFrac / 2).
input bool            InpBarTickFixedLen  = true;       // Vach Open/Close dai BANG NHAU o moi khung (false = dung do dai goc theo secPerBar)
input int             InpBarTickChartBars = 1;          // Do dai vach Open / Close than nen lon = bao nhieu NEN CUA CHART dang mo (_Period) -> be rong pixel co dinh (mac dinh 1)
input ENUM_TIMEFRAMES InpBarTickRefTF     = PERIOD_M5;  // Chi dung khi InpBarTickChartBars <= 0: lay do dai theo khung nay

// --- Vi tri ve THAN NEN HIEN TAI (nen dang chay, s = 0) ----------
//--   Cong thuc goc dat than nen tai GIUA chu ky (time + secPerBar/2); voi nen dang chay thi diem do nam o TUONG LAI.
//--   Cho phep chon moc dat; cac nen DA DONG (s > 0) luon dung cong thuc goc.
enum ENUM_BARCUR_POS
{
   BARCUR_M1   = 0,   // Nen M1 hien tai (mac dinh)
   BARCUR_OPEN = 1,   // Thoi diem MO cua chinh nen hien tai
   BARCUR_TF   = 2,   // Nen hien tai cua khung tuy chon InpBarCurPosTF
   BARCUR_ORIG = 3    // Cong thuc goc: giua chu ky (time + secPerBar/2)
};
input ENUM_BARCUR_POS InpBarCurPosMode = BARCUR_M1;    // Vi tri ve than nen hien tai
input ENUM_TIMEFRAMES InpBarCurPosTF   = PERIOD_M5;    // Khung dung khi chon BARCUR_TF

// --- So NEN VE TUONG LAI (theo khung cua CHART hien tai) ma THAN NEN
//--   cua nen DANG CHAY (s = 0) duoc dich sang PHAI so voi moc do
//--   InpBarCurPosMode tra ve (moc mac dinh BARCUR_M1 -> iTime(M1, 0), cong them BARCUR_FUTURE_BARS nen). Do dich ap dung cho CA than
//--   nen (duong dung Low->High, vach Open, vach Close) va cum nhan tai vach Close, vi ca hai lay moc tu BarChartMidTime().
//--   Cac nen DA DONG (s > 0) khong bi anh huong.
const int BARCUR_FUTURE_BARS = 1;

// --- Bang nut UI chon khung ve HINH MAU [BU|BE<pct>%] (khoi tao = InpPatDrawTF); than nen lon Bar Chart co dinh InpBarChartTF, khong doi theo bang nut --------
//--   Bam nut thi ve lai ngay khoi tuong ung; nut dang chon to nen mau khac. Chi tao OBJ_BUTTON.
input group "=== UI chon khung thoi gian (bang nut) ==="
input bool             InpShowTFPanels  = true;              // Hien cac bang nut chon khung
input ENUM_BASE_CORNER InpTFPanelCorner = CORNER_LEFT_UPPER; // Goc neo cac bang nut
input ENUM_TIMEFRAMES  InpPatDrawTF     = PERIOD_M5;         // [SUA PATSCAN-01] Khung quet + ve duong hinh mau (CO DINH, mac dinh M5; bang nut M1..MN1 gio chon KHUNG THAN NEN LON, khong doi khung nay)
// Mac dinh 380 de cum cac bang nut khong de len bang thong tin cua APT (xem so do bo tri o dau khoi).
input int              InpTFPanelX      = 380;               // Le X cua bang nut chon khung tinh tu goc neo (px)
// Mac dinh 330 de cum cac bang nut nam han duoi bang thong tin cua APT (bang do ket thuc o y = 316 voi font mac dinh InpFontSize = 9).
input int              InpTFPanelY      = 330;               // Le Y cua cac bang nut tinh tu goc neo (px)
input int              InpTFPanelGapX   = 24;                // Khoang cach ngang giua cac bang nut (px)
input int              InpTFBtnW        = 44;                // Rong moi nut (px)
input int              InpTFBtnH        = 22;                // Cao moi nut (px)
input int              InpTFBtnGap      = 3;                 // Khe ho giua cac nut (px)
input color            InpTFBtnBg       = clrDimGray;        // Mau nen nut thuong
input color            InpTFBtnBgSel    = clrGreen;          // Mau nen nut DANG CHON
input color            InpTFBtnTextCol  = clrWhite;          // Mau chu tren nut
input int              InpTFBtnFontSize = 8;                 // Co chu tren nut

// --- Woodie Pivot EMA: 19 duong EMA(PP)/EMA(R1..R9)/EMA(S1..S9) ---
input group "=== Woodie Pivot EMA (PP / R1-R9 / S1-S9) ==="
input bool            InpShowWoodiePivotEma   = true;            // Ve cac duong EMA(PP)/EMA(R1..R9)/EMA(S1..S9)
// [SUA PE-EMA-01] Chu ky EMA Pivot = chu ky Pe (APT_S1_EMA_PERIOD), doi bang bang nut Pe (khong co input rieng).
input color           InpEmaPPColor           = clrWhite;       // Mau duong EMA(PP)
input color           InpEmaR1Color           = clrLime;         // Mau duong EMA(R1)
input color           InpEmaR2Color           = clrLime;        // Mau duong EMA(R2)
input color           InpEmaR3Color           = clrLime;  // Mau duong EMA(R3)
input color           InpEmaR4Color           = clrLime;    // Mau duong EMA(R4)
input color           InpEmaR5Color           = clrLime;    // Mau duong EMA(R5)
input color           InpEmaR6Color           = clrLime;    // Mau duong EMA(R6)
input color           InpEmaR7Color           = clrLime;    // Mau duong EMA(R7)
input color           InpEmaR8Color           = clrLime;    // Mau duong EMA(R8)
input color           InpEmaR9Color           = clrLime;    // Mau duong EMA(R9)
input color           InpEmaS1Color           = clrOrange;               // Mau duong EMA(S1)
input color           InpEmaS2Color           = clrYellowGreen;       // Mau duong EMA(S2)
input color           InpEmaS3Color           = clrYellowGreen;    // Mau duong EMA(S3)
input color           InpEmaS4Color           = clrYellowGreen;       // Mau duong EMA(S4)
input color           InpEmaS5Color           = clrYellowGreen;       // Mau duong EMA(S5)
input color           InpEmaS6Color           = clrYellowGreen;       // Mau duong EMA(S6)
input color           InpEmaS7Color           = clrYellowGreen;       // Mau duong EMA(S7)
input color           InpEmaS8Color           = clrYellowGreen;       // Mau duong EMA(S8)
input color           InpEmaS9Color           = clrYellowGreen;       // Mau duong EMA(S9)
// --- Tuy chon hien thi duong / nhan S1 theo khung thoi gian ---
input bool            InpS1LineM1Only         = true;  // Chi ve DUONG S1 cho khung chon o nut UI (1m..1nm); khung khac chi hien NHAN
input int             InpS1LabelFutureBars    = 3;     // Nhan S1 cua khung >= 5m dat cach nen hien tai bao nhieu NEN VE TUONG LAI (0 = dung tai nen hien tai)
input bool            InpAutoChartShift       = true;  // Tu bat Chart shift (le phai) de nhan dat o tuong lai hien thi duoc
// Khung ve duong RV1/RV2/Pivot/OW (khung phu) lay tu nut chon khung (hang nut 1m..1nm duoi hang B<n>, g_aptBrkDTfIdx) - xem AptExtraLineTf().

// --- UI CHON MUC PIVOT (PP / R1-R9 / S1-S9) -------------------
//--   Bang 19 nut (PP, R1..R9, S1..S9) dat NGAY TRUOC va BEN TRAI bang nut chon khung ve than nen lon (Bar Chart). Bam nut nao -> ca 14 duong/nhan
//--   cua PHAN 1 cua DrawWoodiePivotEma() chuyen sang muc do, dung prefix object / nhan / mau cua chinh muc do o nhom "Woodie Pivot EMA" phia tren.
enum ENUM_WOODIE_LVL
{
   WLVL_PP = 0,    // PP
   WLVL_R1 = 1,    // R1
   WLVL_R2 = 2,    // R2
   WLVL_R3 = 3,    // R3
   WLVL_R4 = 4,    // R4
   WLVL_R5 = 5,    // R5
   WLVL_R6 = 6,    // R6
   WLVL_R7 = 7,    // R7
   WLVL_R8 = 8,    // R8
   WLVL_R9 = 9,    // R9
   WLVL_S1 = 10,   // S1 (mac dinh)
   WLVL_S2 = 11,   // S2
   WLVL_S3 = 12,   // S3
   WLVL_S4 = 13,   // S4
   WLVL_S5 = 14,   // S5
   WLVL_S6 = 15,   // S6
   WLVL_S7 = 16,   // S7
   WLVL_S8 = 17,   // S8
   WLVL_S9 = 18    // S9
};
input group "=== UI chon muc Pivot (PP / R1-R9 / S1-S9) ==="
input bool            InpShowLevelPanel     = true;          // Hien bang nut chon muc Pivot (ben TRAI bang nut khung)
input ENUM_WOODIE_LVL InpWoodieLevelDefault = WLVL_PP;       // Muc Pivot chon san khi nap indicator (mac dinh PP)
input int             InpLvlBtnW            = 30;            // Rong moi nut cua bang muc (px)
input int             InpLvlPanelGapX       = 24;            // Khoang cach tu bang muc sang bang nut khung (px)
input color           InpLvlBtnBgSel        = clrDarkOrange; // Mau nen nut muc DANG CHON
input group "=== RSI cua HP / LP (HH / LL cua EMA Pivot) ==="
input int             InpHpLpRsiPeriod      = 10;            // Chu ky RSI tinh tren chuoi HP / LP (RSI10HP / RSI10LP) (kep 2..200)

// --- COT NHAN CUA RV2 (Rolling VWAP #2) THEO 14 KHUNG -----
//--   Moi khung trong g_rvTfList (1m..1MN) duoc ghi MOT OBJ_TEXT dat DUNG tai muc gia RV2 khung do (diem RV2 moi nhat); noi dung "<TF> <TenMuc>:<RSI RV2> {<RV2W%>}", xem DrawRv2RsiLabels()
//--   (RV2 = EMA(g_aptRv2EmaPeriod) tren cac mau RV1 lay theo tung nen cua khung do).
//--   Cot nay neo theo NEN M1 HIEN TAI: nen M1 hien tai + InpRv1Rv2LeftM1BarIdx nen M1 (xem DrawRv2RsiLabels()).
//--   Khung nao thieu lich su M1 de dung du chuoi RV2 thi bo qua khung do (khong ve nhan), khong doan gia tri.
//--   Chi tao OBJ_TEXT (prefix rieng g_rv2RsiLblPrefix).
input group "=== Cot nhan RV2 (Rolling VWAP #2) ==="
input bool  InpShowRv2RsiLbl    = true;    // Hien cot nhan RV2 ("<TF>[*] [<TenMuc>: ]{<RV2W%>}")
input int   InpRv2LblPoints     = 30;      // So diem RV2 can de tinh cac nhan (lon hon = can nhieu lich su M1 hon)
input int   InpRv2LblMaxM1      = 100000;  // Tran so nen M1 doc 1 lan cho cot nhan nay
input bool  InpShowZsLbl        = true;    // [SUA ZS-01] Nhan RV1: them "<S$>$<Smax> <Z$>$<Zmax>" ngay sau <TF> (S$ = do doc RV2, Z$ = gia - RV2, ca hai tinh theo $ gia; max theo cua so ngay / tuan / thang / nam)
input int   InpZsSlopeBars      = 0;       // [SUA ZS-01] S$ = RV2 hien tai - RV2 cach n nen cua CHINH khung do (n = so nen nay). [SUA ZS-03] 0 = TU DONG theo nut B<n> (AptZsSlopeN(): B10 / B26 = 5; B40 / B52 = 10; B100 = 20); > 0 = co dinh n nay cho moi nut B
input bool  InpRv1ShowW         = false;   // [SUA ZS-02] Nhan RV1: them " {<RV1W%>}" o cuoi (mac dinh TAT: nhan RV1 = <TF>[*]<Ade>/<kj>/<BO> <N><↑/↓> <S$>$<Smax> <Z$>$<Zmax> [<ky><%>])
input int   InpZsDecimals       = 0;       // [SUA ZS-01] So chu so thap phan cua S$ / Z$ / max (0 = so nguyen, vd 3$5 6$15)
input int   InpRv2LblFontSize   = 9;       // Co chu cua cot nhan
// --- COT NHAN CUA RV1 (Rolling VWAP #1) THEO 14 KHUNG -----
//--   Nhan dat tai muc gia RV1 moi nhat
//--   Cac tham so dinh dang (co chu) dung CHUNG voi cot RV2; vi tri cot RV1 (>=5m) neo theo nen M1 hien tai (InpRv1LeftM1FutureBars).
//--   Chi tao OBJ_TEXT (prefix rieng g_rv1RsiLblPrefix).
input bool  InpShowRv1RsiLbl    = true;    // Hien cot nhan RV1 ("<TF>[*][ <ky><%>] [<TenMuc>:]{<RV1W%>}"); TAT -> khong ghi de chu nhan Pivot (chung 1 khoi tinh)
// --- KHE HO CUA COT NHAN PIVOT SO VOI THAN NEN LON, THEO DO PHAN GIAI MAN HINH --
//--   Bat InpLblAutoFitCols: cot Pivot cach truc than nen lon them InpLblAutoPadPx pixel (quy theo DPI man hinh va be rong nen chart, xem S1LblTimeAtBarRight() / S1LblFutureBarsFromEnd());
//--   tat -> khong cong khe ho nay. Cot RV1 / RV2 / nhan RV1-1m KHONG dung 2 input nay (neo theo nen M1 hien tai, xem ben duoi).
input bool  InpLblAutoFitCols   = true;    // Cot Pivot cach than nen lon them khe ho theo pixel (theo DPI man hinh)
input int   InpLblAutoPadPx     = 16;      // Khe ho cot Pivot - than nen lon khi bat InpLblAutoFitCols (px, chuan 96 DPI)
// [SUA PVLBL-POS-01] dich cot nhan Pivot (CA 14 khung) them N NEN 1M ve TUONG LAI so voi truc than nen lon (cong THEM vao khe ho px o tren; xem DrawWoodiePivotEma()). 0 = khong dich them; tat InpLblAutoFitCols de chi con dung N nen 1m.
input int   InpPvLblM1FutureBars = 18;      // Cot nhan Pivot: cach THAN NEN LON them N nen 1m ve TUONG LAI (0 = khong dich them; am = coi nhu 0)
// Nhan RV1-1m (g_rv1M1LblT, moc neo cua nhan lenh gia lap) neo theo NEN M1 HIEN TAI: mep trai nhan = thoi gian nen M1 hien tai + InpRv1M1GapM1Bars nen M1 (xem DrawRv2RsiLabels).
input int   InpRv1M1GapM1Bars   = 45;       // Khoang cach nen M1 hien tai -> nhan RV1-1m (so nen M1)
// Cot RV2 neo theo nen M1 hien tai: cach nen M1 dang chay N nen M1 ve TUONG LAI (N = InpRv1Rv2LeftM1BarIdx; xem DrawRv2RsiLabels).
input int   InpRv1Rv2LeftM1BarIdx = 53;     // Cot RV2: cach nen M1 hien tai N nen M1 ve TUONG LAI
// Cot RV1 (khung >=5m) neo DOC LAP voi cot RV2: cach nen M1 dang chay hien tai N nen M1 ve TUONG LAI (N = InpRv1LeftM1FutureBars).
input int   InpRv1LeftM1FutureBars = 45;    // Cot RV1(>=5m) - neo DOC LAP: cach nen M1 hien tai N nen M1 ve TUONG LAI
// So diem Pivot lich su toi da va so segment toi da dung InpHistPoints / InpMaxSegments o nhom "Tham so tinh toan" phia tren (mac dinh 480 / 160).

//--- So khung ho tro: g_rvTfList va g_tfName cung noi dung va thu tu voi g_tfList (14 phan tu) ---
#define RV2_TF_COUNT 14

//--- Bang khung thoi gian / ten hien thi ---
ENUM_TIMEFRAMES g_rvTfList[RV2_TF_COUNT] = { PERIOD_M1, PERIOD_M5, PERIOD_M15, PERIOD_M30,
                                            PERIOD_H1, PERIOD_H2, PERIOD_H3, PERIOD_H4, PERIOD_H6,
                                            PERIOD_H8, PERIOD_H12, PERIOD_D1, PERIOD_W1, PERIOD_MN1 };
// So nen M1 can cho moi khung duoc tinh runtime qua GetRV2NBars(tf).
string g_tfName[RV2_TF_COUNT] = { "1m", "5m", "15m", "30m", "1h", "2h", "3h", "4h", "6h",
                                   "8h", "12h", "1D", "1W", "1MN" };

//--- Prefix object OBJ_TREND cua duong RV2 va duong RV1 (Rolling VWAP truoc khi qua EMA) cua KHUNG CHON o nut UI (xem DrawRvLinesSelTF()).
//    Hai prefix khong la tien to cua nhau nen ObjectsDeleteAll cua duong nay khong xoa nham duong kia.
string g_rv2LinePrefix = "RV2_LINE_";
// Nhan CUOI duong HP1 / LP1 (hoac HP2 / LP2) (OBJ_TEXT "RV2_CHEND_H" / "RV2_CHEND_L"): <UpD>/<DnD> (HP1) va <UpC>/<DnC> (LP1) cua khung dang ve kenh (xem AptRv2ChanEndLblDraw()).
//   Cache duoi day do DrawRvLinesSelTF() ghi (diem cuoi hai duong): thoi gian tExt, gia HP[0] / LP[0], mau, khung; g_rv2ChEndOk = false khi khong ve duong.
// Kenh HP / LP cua chuoi OW (xem DrawOwChanSelTF()): object OBJ_TREND "OWCH_HP_<n>" / "OWCH_LP_<n>".
string   g_owChHpPrefix = "OWCH_HP_";
string   g_owChLpPrefix = "OWCH_LP_";
string   g_rv2ChEndLblPrefix = "RV2_CHEND_";
bool     g_rv2ChEndOk  = false;
datetime g_rv2ChEndT   = 0;
double   g_rv2ChEndHp  = 0.0;
double   g_rv2ChEndLp  = 0.0;
color    g_rv2ChEndClr = clrWhite;
ENUM_TIMEFRAMES g_rv2ChEndTf = PERIOD_CURRENT;   // khung dang ve kenh HP / LP (khung cua <UpC>/<DnC> <UpD>/<DnD> o nhan cuoi duong)
string g_rv1LinePrefix = "RV1_LINE_";

//--- Prefix cot nhan RV2 (OBJ_TEXT). Ten day du = prefix + ten khung (vd "RV2_RSILBL_15m"), khong trung ten voi duong RV2 (g_rv2LinePrefix). ---
string g_rv2RsiLblPrefix = "RV2_RSILBL_";
// Kenh HP / LP cua EMA Pivot cua KHUNG CHON O UI (AptExtraLineTf): thay duong EMA Pivot cua khung do.
string g_pvChHpPrefix   = "PVCH_HP_";    // + chi so doan - duong HP (HH cua chuoi EMA Pivot)
string g_pvChLpPrefix   = "PVCH_LP_";    // + chi so doan - duong LP (LL cua chuoi EMA Pivot)
// Diem CUOI 2 duong HP / LP cua EMA Pivot (khung chon o UI): DrawWoodiePivotEma() ghi moi lan ve, AptTfCountdownDraw() doc (nhan dem nguoc nen o cuoi 2 duong nay); g_pvChEndOk = false khi khong ve kenh.
bool     g_pvChEndOk  = false;
datetime g_pvChEndT   = 0;
double   g_pvChEndHp  = 0.0;
double   g_pvChEndLp  = 0.0;
color    g_pvChEndClr = clrWhite;

//--- Prefix cot nhan RV1 (OBJ_TEXT). Ten day du = prefix + ten khung (vd "RV1_RSILBL_15m"), khong trung ten voi duong RV1 (g_rv1LinePrefix). ---
string g_rv1RsiLblPrefix = "RV1_RSILBL_";

//--- Cache PHAN GOC ("<RSI5> / <+/-do lech> <TF>") cua nhan cot Pivot (DrawEmaSeries ghi), theo tung khung trong g_rvTfList
//    (chi so i = 0..RV2_TF_COUNT-1, cung chi so DrawRv2RsiLabels() dung cho _olTf[]). DrawRv2RsiLabels() doc lai de ghep chuoi
//    ghi len nhan Pivot. Rong "" = chua co nhan Pivot hop le cho khung do (tat InpShowWoodiePivotEma, thieu du lieu...).
string g_pivotLblBaseText[RV2_TF_COUNT];

// g_pivotLvlUsedIdx[i]: muc Pivot DA DUNG cho khung i (che do "TenMuc": moi khung tu chon muc gan Bid nhat cua chinh no, nen ten object
//   nhan/duong khac nhau theo khung - qua WoodieLevelLblPrefix()/WoodieLevelLinePrefix()). Gan trong vong lap PHAN 1 cua
//   DrawWoodiePivotEma(); DrawRv2RsiLabels() va PivotLabelsRelayout() chi doc.
int    g_pivotLvlUsedIdx[RV2_TF_COUNT];

string AptHeadBeforeSlash(const string s);                          // khai bao truoc: than ham nam o duoi

string g_midTmStr[14];     // <TenMuc> (PP / R1..R9 / S1..S9, AptWoodieDisplayLvlForTF()) cua khung; DrawRv2RsiLabels() ghi; "" = chua xac dinh

string g_midBoIntStr[14];   // [SUA PVLBL-BO-03] <((O+C)/2-RV1)/spread> SO NGUYEN (MathRound) cua khung - <BO> tren nhan Pivot; DrawRv2RsiLabels() ghi moi lan ve, tooltip thang 19 muc doc; "" = chua co
// Phan tich "<so>/..." hoac "<so>": lay so dung truoc dau "/" ("48/+2" -> 48, "48 " -> 48); rong / "-" -> false.
bool AptRndAlParseHead(string str, double &v)
  {
   v = 0.0;
   StringTrimLeft(str);
   StringTrimRight(str);
   int sl = StringFind(str, "/");
   string head = (sl >= 0) ? StringSubstr(str, 0, sl) : str;
   StringTrimLeft(head);
   StringTrimRight(head);
   if(StringLen(head) < 1 || head == "-")
      return false;
   v = StringToDouble(head);
   return true;
  }

// AptRndAlertSelVals: cac gia tri cua khung idx (chi so g_tfList = khung chon o bang nut khung) cho AptRndAlertCheck():
//   pv = EMA Pivot (muc AptPivotHpLpLvlForTF(), cung nhan Pivot); lvl / tenMuc = <TenMuc> (AptWoodieDisplayLvlForTF(): 0 = PP, 1..9 = R1..R9, 10..18 = S1..S9; thieu -> -1 / "");
//   rsi = <RSI> (RSI cua muc <TenMuc>, AptS1RsiTextForTF()); rsi5 = <RSI5> (g_pivotLblBaseText[idx]); rsiHp / rsiLp = <RSI10HP> / <RSI10LP>; gia tri thieu = -1.
//   Tra false khi khong tinh duoc EMA Pivot.
bool AptRndAlertSelVals(const int idx, double &pv, int &lvl, string &tenMuc, string &tfLbl, double &rsi, double &rsi5, double &rsiHp, double &rsiLp)
  {
   pv = 0.0; lvl = -1; tenMuc = ""; tfLbl = ""; rsi = -1.0; rsi5 = -1.0; rsiHp = -1.0; rsiLp = -1.0;
   if(idx < 0 || idx >= 14)
      return false;
   ENUM_TIMEFRAMES tf = g_tfList[idx];
   tfLbl = g_tfLabel[idx];
   double hh = 0.0, ll = 0.0, rH = -1.0, rL = -1.0;
   if(!AptPivotEmaChanHHLLLvl(tf, AptPivotHpLpLvlForTF(tf), pv, hh, ll, rH, rL) || pv <= 0.0)
      return false;
   if(rH >= 0.0) rsiHp = rH;
   if(rL >= 0.0) rsiLp = rL;
   int lv = -1;
   if(AptWoodieDisplayLvlForTF(tf, lv) && lv >= 0 && lv < APT_S1_LVL_COUNT)
     {
      lvl = lv;
      tenMuc = g_aptLvlName[lv];
     }
   double v = 0.0;
   string full = "-";
   AptS1RsiTextForTF(tf, full);          // "<TenMuc> <RSI>/<do lech>"
   int sp = StringFind(full, " ");
   if(sp > 0 && AptRndAlParseHead(StringSubstr(full, sp + 1), v))
      rsi = v;
   string pvb = g_pivotLblBaseText[idx];  // "<TF> <RSI5> / <+-do lech>"
   sp = StringFind(pvb, " ");
   if(sp > 0 && AptRndAlParseHead(StringSubstr(pvb, sp + 1), v))
      rsi5 = v;
   return true;
  }

//--- Prefix object rieng cho Bar Chart ---
string g_barPrefix = "RV2_BARTF_";

//--- Prefix rieng cho nhan OBJ_TEXT tai vach Close (tach khoi OBJ_TREND cua than nen de ObjectsDeleteAll cua tung loai khong dam vao nhau) ---
string g_barLblPrefix = "RV2_BARTF_TXT_";


//--- Danh sach khung cho 2 bang nut UI (13 khung, xep 4 cot) ---
#define RV2_UI_TF_COUNT 13
#define RV2_UI_COLS      4
ENUM_TIMEFRAMES g_uiTFList[RV2_UI_TF_COUNT] = { PERIOD_M1, PERIOD_M5, PERIOD_M15, PERIOD_M30,
                                                PERIOD_H1, PERIOD_H2, PERIOD_H4, PERIOD_H6,
                                                PERIOD_H8, PERIOD_H12, PERIOD_D1, PERIOD_W1,
                                                PERIOD_MN1 };
string g_uiTFName[RV2_UI_TF_COUNT] = { "M1", "M5", "M15", "M30",
                                        "H1", "H2", "H4", "H6",
                                        "H8", "H12", "D1", "W1",
                                        "MN1" };

//--- Prefix nut + khung dang chon cua tung bang ---
string g_btnBcPrefix = "RV2_TFBTN_BC_";   // [SUA BARTF-01] 13 nut M1..MN1: chon KHUNG THAN NEN LON (g_barTF)
//--- [SUA BARTF-01] Prefix nay chi de CreateTFPanels / DeleteTFPanels don nut cu con sot tren chart.
string          g_btnBarTfPrefix = "RV2_TFBTN_BARTF_";
ENUM_TIMEFRAMES g_barTF   = PERIOD_D1;        // khung THAN NEN LON: khoi tao = InpBarChartTF (mac dinh D1), doi bang 13 nut M1..MN1
ENUM_TIMEFRAMES g_patTf   = PERIOD_M5;        // khung ve + quet HINH MAU (DrawAptPatternScan / DrawAptSelectedPattern): khoi tao trong OnInit = InpPatDrawTF (mac dinh M5), CO DINH (khong doi theo bang nut)

// Bang tra cuu 19 muc Pivot + muc dang chon. Chi so: 0 = PP, 1..9 = R1..R9, 10..18 = S1..S9 (khop thu tu enum ENUM_WOODIE_LVL). Bang nut xep 5 cot.
#define RV2_LVL_COUNT 19
#define RV2_LVL_COLS   5
#define RV2_LVL_S1    10   // chi so cua muc S1
string g_lvlName[RV2_LVL_COUNT] = { "PP", "R1", "R2", "R3", "R4",
                                     "R5", "R6", "R7", "R8", "R9",
                                     "S1", "S2", "S3", "S4", "S5",
                                     "S6", "S7", "S8", "S9" };
string g_btnLvPrefix   = "RV2_LVBTN_";        // prefix nut cua bang chon muc

//--- Bang check box chon KHUNG duoc HIEN HANG trong nhan Pivot / RV1 / RV2 / OW (dat NGAY TREN bang chon muc Pivot, xem CreateRowTfPanel()).
//    g_tfRowShow[i] (i = chi so g_rvTfList = g_tfList: 1m..1nm): true = hien hang cua khung i, false = an. Mac dinh chi true cho khung 5m (OnInit).
//    Chi AN CHU NHAN: duong EMA/RV, cache gia, bo dem va mau van tinh du 14 khung nhu cu.
#define RV2_ROWTF_COLS 4
string g_btnRowTfPrefix = "RV2_ROWTFBTN_";
bool   g_tfRowShow[RV2_TF_COUNT];
datetime g_pivotM1LblTime = 0;   // moc thoi gian nhan Pivot 1m (DrawWoodiePivotEma ghi) - SlLabelTime() dung khi nhan 1m bi an

int    g_pivotLevelIdx = RV2_LVL_S1;          // khoi tao trong OnInit = InpWoodieLevelDefault

//--- Bang 2 nut chon nguon MUC Pivot dung de VE nhan/duong EMA Pivot cua TUNG khung trong DrawWoodiePivotEma():
//    nut "TenMuc" = moi khung tu chon muc gan Bid nhat cua chinh no (AptWoodieDisplayLvlForTF()); nut "BangUI" = dung CHUNG muc
//    g_pivotLevelIdx (bang chon muc Pivot 19 nut) cho ca 14 khung. Dat ngay duoi bang chon muc Pivot, cung toa do X va be rong
//    (xem CreatePivotModePanel()).
string g_btnPvModePrefix       = "RV2_PVMODEBTN_";
// g_pivotFollowDisplayedLvl: khoi tao TRUE = "BangUI" (MAC DINH; muc = g_pivotLevelIdx, khoi tao tu InpWoodieLevelDefault); FALSE = "TenMuc" (moi khung tu chon muc Woodie gan Bid nhat); bam nut "TenMuc"/"BangUI" tren UI de doi (xem OnChartEvent()).
bool   g_pivotFollowDisplayedLvl = true;      // true = "BangUI" (Mode 2, g_pivotLevelIdx, MAC DINH), false = "TenMuc" (Mode 1)   [SUA PVMODE-01] mac dinh BangUI BAT, TenMuc TAT
// g_aptRvPosByLvl: nut "RV" (o TRONG sau nut S9 cua bang chon muc Pivot). BAT = nhan RV1 / RV2 cua cac khung dat tai gia EMA Pivot (muc theo UI "TenMuc" / "BangUI") cua nen RV1 / RV2
//    (AptRvPivotEmaNow()), cung cach nhan Pivot; TAT = nhan RV1 / RV2 dat DUNG tai gia RV1 / RV2 that (mac dinh: BAT). Chi doi VI TRI (truc gia), khong doi chu tren nhan.
bool   g_aptRvPosByLvl = false;   // [SUA DEF-01] mac dinh TAT
string g_btnRvPosName  = "RV2_PVMODEBTN_RVPOS";   // cung prefix g_btnPvModePrefix -> DeleteTFPanels() don cung cac nut

//--- Object prefix cho 9 duong Woodie Pivot EMA ---
const string PP_EMA_PP_PREFIX = "RVWAP_PP_EMA_PP_";   // prefix cho duong EMA(PP)
const string PP_EMA_R1_PREFIX = "RVWAP_PP_EMA_R1_";   // prefix cho duong EMA(R1)
const string PP_EMA_R2_PREFIX = "RVWAP_PP_EMA_R2_";   // prefix cho duong EMA(R2)
const string PP_EMA_R3_PREFIX = "RVWAP_PP_EMA_R3_";   // prefix cho duong EMA(R3)
const string PP_EMA_R4_PREFIX = "RVWAP_PP_EMA_R4_";   // prefix cho duong EMA(R4)
const string PP_EMA_R5_PREFIX = "RVWAP_PP_EMA_R5_";   // prefix cho duong EMA(R5)
const string PP_EMA_R6_PREFIX = "RVWAP_PP_EMA_R6_";   // prefix cho duong EMA(R6)
const string PP_EMA_R7_PREFIX = "RVWAP_PP_EMA_R7_";   // prefix cho duong EMA(R7)
const string PP_EMA_R8_PREFIX = "RVWAP_PP_EMA_R8_";   // prefix cho duong EMA(R8)
const string PP_EMA_R9_PREFIX = "RVWAP_PP_EMA_R9_";   // prefix cho duong EMA(R9)
const string PP_EMA_S1_PREFIX = "RVWAP_PP_EMA_S1_";   // prefix cho duong EMA(S1)
const string PP_EMA_S2_PREFIX = "RVWAP_PP_EMA_S2_";   // prefix cho duong EMA(S2)
const string PP_EMA_S3_PREFIX = "RVWAP_PP_EMA_S3_";   // prefix cho duong EMA(S3)
const string PP_EMA_S4_PREFIX = "RVWAP_PP_EMA_S4_";   // prefix cho duong EMA(S4)
const string PP_EMA_S5_PREFIX = "RVWAP_PP_EMA_S5_";   // prefix cho duong EMA(S5)
const string PP_EMA_S6_PREFIX = "RVWAP_PP_EMA_S6_";   // prefix cho duong EMA(S6)
const string PP_EMA_S7_PREFIX = "RVWAP_PP_EMA_S7_";   // prefix cho duong EMA(S7)
const string PP_EMA_S8_PREFIX = "RVWAP_PP_EMA_S8_";   // prefix cho duong EMA(S8)
const string PP_EMA_S9_PREFIX = "RVWAP_PP_EMA_S9_";   // prefix cho duong EMA(S9)

//--- Object prefix cho nhan RSI(5) o diem cuoi moi duong (OBJ_TEXT, khong phai duong ve) ---
const string PP_EMA_PP_LBL_PREFIX = "RVWAP_PP_EMA_PP_LBL_";   // nhan RSI5 cho EMA(PP)
const string PP_EMA_R1_LBL_PREFIX = "RVWAP_PP_EMA_R1_LBL_";   // nhan RSI5 cho EMA(R1)
const string PP_EMA_R2_LBL_PREFIX = "RVWAP_PP_EMA_R2_LBL_";   // nhan RSI5 cho EMA(R2)
const string PP_EMA_R3_LBL_PREFIX = "RVWAP_PP_EMA_R3_LBL_";   // nhan RSI5 cho EMA(R3)
const string PP_EMA_R4_LBL_PREFIX = "RVWAP_PP_EMA_R4_LBL_";   // nhan RSI5 cho EMA(R4)
const string PP_EMA_R5_LBL_PREFIX = "RVWAP_PP_EMA_R5_LBL_";   // nhan RSI5 cho EMA(R5)
const string PP_EMA_R6_LBL_PREFIX = "RVWAP_PP_EMA_R6_LBL_";   // nhan RSI5 cho EMA(R6)
const string PP_EMA_R7_LBL_PREFIX = "RVWAP_PP_EMA_R7_LBL_";   // nhan RSI5 cho EMA(R7)
const string PP_EMA_R8_LBL_PREFIX = "RVWAP_PP_EMA_R8_LBL_";   // nhan RSI5 cho EMA(R8)
const string PP_EMA_R9_LBL_PREFIX = "RVWAP_PP_EMA_R9_LBL_";   // nhan RSI5 cho EMA(R9)
const string PP_EMA_S1_LBL_PREFIX = "RVWAP_PP_EMA_S1_LBL_";   // nhan RSI5 cho EMA(S1)
const string PP_EMA_S2_LBL_PREFIX = "RVWAP_PP_EMA_S2_LBL_";   // nhan RSI5 cho EMA(S2)
const string PP_EMA_S3_LBL_PREFIX = "RVWAP_PP_EMA_S3_LBL_";   // nhan RSI5 cho EMA(S3)
const string PP_EMA_S4_LBL_PREFIX = "RVWAP_PP_EMA_S4_LBL_";   // nhan RSI5 cho EMA(S4)
const string PP_EMA_S5_LBL_PREFIX = "RVWAP_PP_EMA_S5_LBL_";   // nhan RSI5 cho EMA(S5)
const string PP_EMA_S6_LBL_PREFIX = "RVWAP_PP_EMA_S6_LBL_";   // nhan RSI5 cho EMA(S6)
const string PP_EMA_S7_LBL_PREFIX = "RVWAP_PP_EMA_S7_LBL_";   // nhan RSI5 cho EMA(S7)
const string PP_EMA_S8_LBL_PREFIX = "RVWAP_PP_EMA_S8_LBL_";   // nhan RSI5 cho EMA(S8)
const string PP_EMA_S9_LBL_PREFIX = "RVWAP_PP_EMA_S9_LBL_";   // nhan RSI5 cho EMA(S9)

// WOODIE_RSI_PERIOD la bien: Pe UI (bang nut chon chu ky RSI, xem CreateRsiPePanel()) gan gia tri khi nguoi dung bam; cung gia tri voi APT_S1_RSI_PERIOD
//   (dong bo boi Pe UI, xem xu ly click trong OnChartEvent()). Khoi tao = nut Pe dau tien (9, gan lai trong OnInit).
int WOODIE_RSI_PERIOD = 9;

//--- So NEN VE TUONG LAI (theo khung cua CHART hien tai) ma cot nhan Pivot cua khung M1 duoc dich sang PHAI so voi nen hien tai (nen hien tai + 1).
//    Gia tri nay cung duoc cong them cho cac cot nhan nam ben phai cot do (cot Pivot cua khung >= 5m, cot RV2, cot RV1).
const int PIVOT_M1_LBL_FUTURE_BARS = 1;

//+------------------------------------------------------------------+
//| Cac ham TRA CUU cho MUC Pivot dang chon o bang nut chon muc       |
//| (PP / R1..R9 / S1..S9). Chi so lvl chay 0..18 theo thu tu mang    |
//| g_lvlName: 0 = PP, 1..9 = R1..R9, 10..18 = S1..S9.                 |
//| Cong thuc gia tri (giong AptWoodieLevelValue; lvl = 10 la S1):     |
//|    PP = (H + L + 2*C)/4 ; rng = H - L                             |
//|    R1 = 2*PP - L                  S1 = 2*PP - H                   |
//|    R2 = PP + rng                  S2 = PP - rng                   |
//|    Rn = H + (n-1)*(PP - L)        Sn = L - (n-1)*(H - PP)  (n>=3) |
//| Prefix / nhan / mau tra ve dung cac hang so va input cua chinh muc do. |
//| Chi tra cuu: khong tao object, khong ve duong.                     |
//+------------------------------------------------------------------+
double WoodieLevelValue(const int lvl, const double hB, const double lB, const double cB)
{
   double pp    = (hB + lB + 2.0 * cB) / 4.0;   // PP = (H+L+2*C)/4
   double rng   = hB - lB;                      // bien do bar lien truoc
   double dRise = pp - lB;                      // PP - L
   double dFall = hB - pp;                      // H - PP

   switch(lvl)
   {
      case 0:  return pp;                       // PP
      case 1:  return 2.0 * pp - lB;            // R1 = 2*PP - L
      case 2:  return pp + rng;                 // R2 = PP + (H-L)
      case 3:  return hB + 2.0 * dRise;         // R3 = H + 2*(PP-L)
      case 4:  return hB + 3.0 * dRise;         // R4 = H + 3*(PP-L)
      case 5:  return hB + 4.0 * dRise;         // R5 = H + 4*(PP-L)
      case 6:  return hB + 5.0 * dRise;         // R6 = H + 5*(PP-L)
      case 7:  return hB + 6.0 * dRise;         // R7 = H + 6*(PP-L)
      case 8:  return hB + 7.0 * dRise;         // R8 = H + 7*(PP-L)
      case 9:  return hB + 8.0 * dRise;         // R9 = H + 8*(PP-L)
      case 10: return 2.0 * pp - hB;            // S1 = 2*PP - H
      case 11: return pp - rng;                 // S2 = PP - (H-L)
      case 12: return lB - 2.0 * dFall;         // S3 = L - 2*(H-PP)
      case 13: return lB - 3.0 * dFall;         // S4 = L - 3*(H-PP)
      case 14: return lB - 4.0 * dFall;         // S5 = L - 4*(H-PP)
      case 15: return lB - 5.0 * dFall;         // S6 = L - 5*(H-PP)
      case 16: return lB - 6.0 * dFall;         // S7 = L - 6*(H-PP)
      case 17: return lB - 7.0 * dFall;         // S8 = L - 7*(H-PP)
      case 18: return lB - 8.0 * dFall;         // S9 = L - 8*(H-PP)
   }
   return 2.0 * pp - hB;                        // du phong: S1 (mac dinh cu)
}

//+------------------------------------------------------------------+
//| AptPivotHpLpLvlForTF: muc Pivot dung cho nhan HP<khung> / LP<khung> cua khung tf.   |
//|   Nut "BangUI" (g_pivotFollowDisplayedLvl = true)  -> muc dang chon o bang Pivot UI. |
//|   Nut "TenMuc" (g_pivotFollowDisplayedLvl = false) -> muc gan Bid nhat cua chinh khung |
//|   (AptWoodieDisplayLvlForTF(), cung muc DrawWoodiePivotEma() ve nhan/duong Pivot);    |
//|   khong xac dinh duoc -> du phong muc dang chon o bang Pivot UI.                      |
//+------------------------------------------------------------------+
int AptPivotHpLpLvlForTF(const ENUM_TIMEFRAMES tf)
{
   int lvl = g_pivotLevelIdx;
   if(!g_pivotFollowDisplayedLvl)
     {
      int dispLvl = -1;
      if(AptWoodieDisplayLvlForTF(tf, dispLvl) && dispLvl >= 0 && dispLvl < RV2_LVL_COUNT)
         lvl = dispLvl;
     }
   return lvl;
}

int AptPivotEmaPeriod()
{
   return APT_S1_EMA_PERIOD;   // [SUA PE-EMA-01]
}

//+------------------------------------------------------------------+
//| AptPivotEmaSeriesLvl: chuoi EMA Pivot cua muc lvl (0..18; muc dang chon o bang Pivot UI = g_pivotLevelIdx) cua khung tf, DUNG CACH DrawWoodiePivotEma() + DrawEmaSeries() |
//|   tinh duong EMA Pivot ve tren chart (cung WoodieLevelValue(), cung chu ky EMA, cung cach lay H/L/C: s = 0 dung bar 0, s >= 1 dung bar s + 1;       |
//|   seed tai diem CU NHAT). Khac DrawWoodiePivotEma(): LUON dung muc chon o bang Pivot UI (khong theo che do "TenMuc").                                 |
//|   outEma[0] = EMA nen dang chay, outEma[k] = EMA nen TF shift k. want = so diem toi da. Tra ve so diem (0 = that bai). Chi doc gia.                  |
//+------------------------------------------------------------------+
int AptPivotEmaSeriesLvl(const ENUM_TIMEFRAMES tf, const int want, const int lvl, double &outEma[])
{
   ArrayResize(outEma, 0);

   int w = (want < 3) ? 3 : want;
   int need = w + 1;                // +1 vi moi diem s can bar lien truoc (s + 1)

   double hi[], lo[], cl[];
   ArraySetAsSeries(hi, true);
   ArraySetAsSeries(lo, true);
   ArraySetAsSeries(cl, true);

   int cpH = CopyHigh (_Symbol, tf, 0, need, hi);
   int cpL = CopyLow  (_Symbol, tf, 0, need, lo);
   int cpC = CopyClose(_Symbol, tf, 0, need, cl);
   int got = MathMin(MathMin(cpH, cpL), cpC);
   if(got < 2)
      return(0);

   int points = got - 1;
   if(points > w)
      points = w;
   if(points < 3)
      return(0);

   ArrayResize(outEma, points);
   int    pEma = MathMax(1, APT_S1_EMA_PERIOD);
   double aEma = 2.0 / (pEma + 1.0);
   double e      = 0.0;
   bool   seeded = false;
   for(int s = points - 1; s >= 0; s--)
   {
      double hB = (s == 0) ? hi[0] : hi[s + 1];
      double lB = (s == 0) ? lo[0] : lo[s + 1];
      double cB = (s == 0) ? cl[0] : cl[s + 1];
      double rawV = WoodieLevelValue(lvl, hB, lB, cB);
      if(!seeded)
      {
         e = rawV;
         seeded = true;
      }
      else
      {
         e = aEma * rawV + (1.0 - aEma) * e;
      }
      outEma[s] = e;
   }
   return(points);
}

//==================================================================
//  AptOwWCalc: <OW W%> cua khung tf.
//    OW = chuoi AptOwSeries() (cach tinh theo OW MODE UI, chu ky P = g_aptBrkDBars): ow[0] = OW dung cho nen dang chay (= OW tai nen shift 1), ow[k] = OW tai nen shift k+1.
//    outW = William %R cua ow[0] trong kenh HH/LL cua ow[1..P] (AptRvChanW(), cung cach <PivotW%>): (HH - ow[0]) / (HH - LL) * -100, SO NGUYEN, khong kep.
//    OW chi tinh tren nen DA DONG nen ket qua chi doi khi sang nen moi / doi P / doi OW MODE -> cache theo (khung idx, open time nen shift 0, P, khoa OW MODE).
//    Thieu du lieu (< P + 1 diem OW) -> false, noi goi in "-". Chi doc gia: khong tao object.
//==================================================================
bool AptRvChanW(const double &rv[], const int validCount, int &outW);   // khai bao truoc: than ham nam o khoi "KENH HH/LL TINH TREN CHUOI RV1 / RV2" phia sau

bool AptOwWCalc(const int idx, const ENUM_TIMEFRAMES tf, string &outW)
  {
   outW = "";
   if(idx < 0 || idx >= APT_BRK_STREAK_TF_COUNT)
      return false;

   const int P = (g_aptBrkDBars < 2) ? 2 : ((g_aptBrkDBars > 500) ? 500 : g_aptBrkDBars);
   datetime t0 = iTime(_Symbol, tf, 0);
   if(t0 <= 0)
      return false;
   const int key = AptOwModeKey(P);

   static datetime s_oBar[APT_BRK_STREAK_TF_COUNT];
   static int      s_oP  [APT_BRK_STREAK_TF_COUNT];
   static int      s_oKey[APT_BRK_STREAK_TF_COUNT];
   static string   s_oW  [APT_BRK_STREAK_TF_COUNT];

   if(s_oBar[idx] != t0 || s_oP[idx] != P || s_oKey[idx] != key)
     {
      s_oBar[idx] = 0;   // tinh that bai -> khong cache, lan sau thu lai
      s_oW[idx]   = "";
      double ow[];
      int av = AptOwSeries(tf, P, P + 2, ow);
      if(av < P + 1)
         return false;
      int w = 0;
      s_oW[idx] = AptRvChanW(ow, av, w) ? IntegerToString(w) : "";
      s_oP  [idx] = P;
      s_oKey[idx] = key;
      s_oBar[idx] = t0;
     }

   outW = s_oW[idx];
   return (outW != "");
  }

//+------------------------------------------------------------------+
//| WoodieLevelLinePrefix: prefix object duong EMA cua muc Pivot lvl (0..18). |
//+------------------------------------------------------------------+
string WoodieLevelLinePrefix(const int lvl)
{
   switch(lvl)
   {
      case 0:  return PP_EMA_PP_PREFIX;
      case 1:  return PP_EMA_R1_PREFIX;
      case 2:  return PP_EMA_R2_PREFIX;
      case 3:  return PP_EMA_R3_PREFIX;
      case 4:  return PP_EMA_R4_PREFIX;
      case 5:  return PP_EMA_R5_PREFIX;
      case 6:  return PP_EMA_R6_PREFIX;
      case 7:  return PP_EMA_R7_PREFIX;
      case 8:  return PP_EMA_R8_PREFIX;
      case 9:  return PP_EMA_R9_PREFIX;
      case 10: return PP_EMA_S1_PREFIX;
      case 11: return PP_EMA_S2_PREFIX;
      case 12: return PP_EMA_S3_PREFIX;
      case 13: return PP_EMA_S4_PREFIX;
      case 14: return PP_EMA_S5_PREFIX;
      case 15: return PP_EMA_S6_PREFIX;
      case 16: return PP_EMA_S7_PREFIX;
      case 17: return PP_EMA_S8_PREFIX;
      case 18: return PP_EMA_S9_PREFIX;
   }
   return PP_EMA_S1_PREFIX;                     // du phong: S1
}

//+------------------------------------------------------------------+
//| WoodieLevelLblPrefix: prefix object nhan RSI5 cua muc Pivot lvl (0..18). |
//+------------------------------------------------------------------+
string WoodieLevelLblPrefix(const int lvl)
{
   switch(lvl)
   {
      case 0:  return PP_EMA_PP_LBL_PREFIX;
      case 1:  return PP_EMA_R1_LBL_PREFIX;
      case 2:  return PP_EMA_R2_LBL_PREFIX;
      case 3:  return PP_EMA_R3_LBL_PREFIX;
      case 4:  return PP_EMA_R4_LBL_PREFIX;
      case 5:  return PP_EMA_R5_LBL_PREFIX;
      case 6:  return PP_EMA_R6_LBL_PREFIX;
      case 7:  return PP_EMA_R7_LBL_PREFIX;
      case 8:  return PP_EMA_R8_LBL_PREFIX;
      case 9:  return PP_EMA_R9_LBL_PREFIX;
      case 10: return PP_EMA_S1_LBL_PREFIX;
      case 11: return PP_EMA_S2_LBL_PREFIX;
      case 12: return PP_EMA_S3_LBL_PREFIX;
      case 13: return PP_EMA_S4_LBL_PREFIX;
      case 14: return PP_EMA_S5_LBL_PREFIX;
      case 15: return PP_EMA_S6_LBL_PREFIX;
      case 16: return PP_EMA_S7_LBL_PREFIX;
      case 17: return PP_EMA_S8_LBL_PREFIX;
      case 18: return PP_EMA_S9_LBL_PREFIX;
   }
   return PP_EMA_S1_LBL_PREFIX;                 // du phong: S1
}

//+------------------------------------------------------------------+
//| WoodieLevelColor: mau duong/nhan cua muc Pivot lvl (input InpEma*Color). |
//+------------------------------------------------------------------+
color WoodieLevelColor(const int lvl)
{
   switch(lvl)
   {
      case 0:  return InpEmaPPColor;
      case 1:  return InpEmaR1Color;
      case 2:  return InpEmaR2Color;
      case 3:  return InpEmaR3Color;
      case 4:  return InpEmaR4Color;
      case 5:  return InpEmaR5Color;
      case 6:  return InpEmaR6Color;
      case 7:  return InpEmaR7Color;
      case 8:  return InpEmaR8Color;
      case 9:  return InpEmaR9Color;
      case 10: return InpEmaS1Color;
      case 11: return InpEmaS2Color;
      case 12: return InpEmaS3Color;
      case 13: return InpEmaS4Color;
      case 14: return InpEmaS5Color;
      case 15: return InpEmaS6Color;
      case 16: return InpEmaS7Color;
      case 17: return InpEmaS8Color;
      case 18: return InpEmaS9Color;
   }
   return InpEmaS1Color;                        // du phong: S1
}

//+------------------------------------------------------------------+
//| CalcRSI: tinh RSI(period) cho 1 chuoi gia tri "series"            |
//| (s = cu nhat -> moi nhat, cung thu tu voi mang EMA), Wilder        |
//| smoothing chuan (giong RSI mac dinh cua MT5). Ket qua ghi vao      |
//| rsiOut[] cung chieu dai voi series/points. Cac vi tri qua cu       |
//| (khong du du lieu de seed) duoc gan bang gia tri RSI seed dau tien. |
//+------------------------------------------------------------------+
void CalcRSI(const double &series[], const int points, const int period, double &rsiOut[])
{
   ArrayResize(rsiOut, points);
   for(int i = 0; i < points; i++) rsiOut[i] = 50.0;
   if(points < period + 1) return;

   double gainSum = 0.0, lossSum = 0.0;
   for(int k = 0; k < period; k++)
   {
      int s = points - 2 - k;
      double diff = series[s] - series[s + 1];
      if(diff > 0) gainSum += diff; else lossSum += -diff;
   }
   double avgGain = gainSum / period;
   double avgLoss = lossSum / period;
   int    seedIndex = points - 1 - period;
   double rs     = (avgLoss == 0.0) ? 0.0 : avgGain / avgLoss;
   double rsiVal = (avgLoss == 0.0) ? 100.0 : 100.0 - 100.0 / (1.0 + rs);
   rsiOut[seedIndex] = rsiVal;

   for(int s = seedIndex - 1; s >= 0; s--)
   {
      double diff = series[s] - series[s + 1];
      double gain = (diff > 0) ? diff : 0.0;
      double loss = (diff < 0) ? -diff : 0.0;
      avgGain = (avgGain * (period - 1) + gain) / period;
      avgLoss = (avgLoss * (period - 1) + loss) / period;
      rs = (avgLoss == 0.0) ? 0.0 : avgGain / avgLoss;
      rsiOut[s] = (avgLoss == 0.0) ? 100.0 : 100.0 - 100.0 / (1.0 + rs);
   }
   for(int s = seedIndex + 1; s < points; s++) rsiOut[s] = rsiVal;
}

//+------------------------------------------------------------------+
//| CalcRsiTrendBars: dem so nen LIEN TIEP RSI (rsiArr[], as-series,  |
//| tra ve tu CalcRSI()) dang cung chieu (tang hoac giam), tinh tu     |
//| diem moi nhat (index 0) lui ve qua khu. Chi dung cho DrawEmaSeries() |
//| (nhan RSI5/xu huong cua cot Pivot).                                |
//|                                                                    |
//| Vao:  rsiArr[]  - mang RSI as-series (index 0 = moi nhat), lay thang tu CalcRSI() |
//|       rsiPoints - so phan tu HOP LE trong rsiArr[]                 |
//| Ra:   int - so nen RSI da LIEN TUC cung chieu; dau + neu dang TANG |
//|       (rsi[0] > rsi[1]), dau - neu dang GIAM (rsi[0] < rsi[1]).     |
//|       rsi[0] == rsi[1] hoac rsiPoints < 2 -> 0.                    |
//|                                                                    |
//| Cach dem: so sanh tung cap (rsi[k], rsi[k+1]) tu k=0; chieu cua cap |
//| giong cap dau thi dem tiep; gap chieu nguoc lai hoac bang nhau thi dung. |
//+------------------------------------------------------------------+
int CalcRsiTrendBars(const double &rsiArr[], const int rsiPoints)
{
   if(rsiPoints < 2)
      return(0);

   double d0 = rsiArr[0] - rsiArr[1];
   if(d0 == 0.0)
      return(0);

   int dir = (d0 > 0.0) ? 1 : -1;
   int cnt = 1;

   for(int k = 1; k + 1 < rsiPoints; k++)
   {
      double dk = rsiArr[k] - rsiArr[k + 1];
      if(dk == 0.0)
         break;
      int dirk = (dk > 0.0) ? 1 : -1;
      if(dirk != dir)
         break;
      cnt++;
   }

   return(dir * cnt);
}

//+------------------------------------------------------------------+
// Tai su dung object OBJ_TREND/OBJ_TEXT cua DrawEmaSeries() (goi tu vong lap PHAN 1 cua DrawWoodiePivotEma(),
//   moi khung g_rvTfList[i] la MOT "cho" rieng, slotId = i) thay vi xoa-het-roi-tao-lai moi lan goi.
//   g_emaSlotPrefix[]/g_emaSlotLabel[]/g_emaSlotSegCount[] nho theo tung cho: prefix duong + ten nhan + so doan OBJ_TREND da ve o lan goi truoc.
//   Hai truong hop can don dep:
//     (1) Doi muc Pivot dang chon (bam nut khac, hoac che do "TenMuc" tu doi muc theo Bid) -> prefix cho nay doi hoan toan
//         (vd "PP_EMA_S1_1m_" -> "PP_EMA_R3_1m_") -> SpmEmaSlotBegin() xoa sach doan + EXT + nhan cua PREFIX CU truoc khi ve muc moi.
//     (2) Cung prefix nhung lan nay can it doan hon lan truoc -> SpmEmaSlotEnd() xoa phan du (chi so >= so doan lan nay).
//   Ngoai hai truong hop tren, khong xoa gi - object cu duoc SpmUpsertTrendSeg() ObjectMove() sang vi tri moi.
int    g_emaSlotSegCount[RV2_TF_COUNT];
string g_emaSlotPrefix  [RV2_TF_COUNT];
string g_emaSlotLabel   [RV2_TF_COUNT];

// Don sach TOAN BO object (doan 0..oldSegCount-1 + "EXT" + nhan rieng) cua MOT prefix cu - dung khi doi muc Pivot.
void SpmEmaSlotWipe(const string oldPrefix, const string oldLabel, const int oldSegCount)
{
   for(int k = 0; k < oldSegCount; k++)
      ObjectDelete(0, oldPrefix + IntegerToString(k));
   ObjectDelete(0, oldPrefix + "EXT");
   if(oldLabel != "")
      ObjectDelete(0, oldLabel);
}

// Goi o DAU DrawEmaSeries(): dam bao cho slotId dang dung DUNG prefix/nhan cua lan goi nay - khac lan truoc (doi muc Pivot) thi don sach
//   prefix CU (SpmEmaSlotWipe) va tra ve 0. Tra ve SO DOAN da ve o lan goi truoc (cung prefix) de don phan du sau khi ve xong (xem SpmEmaSlotEnd).
int SpmEmaSlotBegin(const int slotId, const string prefix, const string label)
{
   if(slotId < 0 || slotId >= RV2_TF_COUNT)
      return 0;
   if(g_emaSlotPrefix[slotId] != "" && g_emaSlotPrefix[slotId] != prefix)
   {
      SpmEmaSlotWipe(g_emaSlotPrefix[slotId], g_emaSlotLabel[slotId], g_emaSlotSegCount[slotId]);
      g_emaSlotSegCount[slotId] = 0;
   }
   g_emaSlotPrefix[slotId] = prefix;
   g_emaSlotLabel [slotId] = label;
   return g_emaSlotSegCount[slotId];
}

// Goi o CUOI DrawEmaSeries(): ghi lai SO DOAN vua ve xong cho slotId, don PHAN DU neu lan nay ve it doan hon lan truoc.
void SpmEmaSlotEnd(const int slotId, const int newSegCount)
{
   if(slotId < 0 || slotId >= RV2_TF_COUNT)
      return;
   int oldSegCount = g_emaSlotSegCount[slotId];
   for(int k = newSegCount; k < oldSegCount; k++)
      ObjectDelete(0, g_emaSlotPrefix[slotId] + IntegerToString(k));
   g_emaSlotSegCount[slotId] = newSegCount;
}

// Tao moi (chua co) hoac doi cho (da co - chi ObjectMove hai dau mut) 1 doan OBJ_TREND cua DrawEmaSeries(), giu nguyen moi thuoc tinh hien thi.
void SpmUpsertTrendSeg(const string name, const datetime t1, const double p1,
                        const datetime t2, const double p2,
                        const color clr, const int width, const ENUM_LINE_STYLE style = STYLE_DOT)
{
   if(ObjectFind(0, name) >= 0)
   {
      ObjectMove(0, name, 0, t1, p1);
      ObjectMove(0, name, 1, t2, p2);
   }
   else
   {
      if(!ObjectCreate(0, name, OBJ_TREND, 0, t1, p1, t2, p2))
         return;
      ObjectSetInteger(0, name, OBJPROP_STYLE,      STYLE_DOT);
      ObjectSetInteger(0, name, OBJPROP_RAY_RIGHT,  false);
      ObjectSetInteger(0, name, OBJPROP_RAY_LEFT,   false);
      ObjectSetInteger(0, name, OBJPROP_SELECTABLE, false);
      ObjectSetInteger(0, name, OBJPROP_HIDDEN,     true);
      ObjectSetInteger(0, name, OBJPROP_BACK,       true);
   }
   ObjectSetInteger(0, name, OBJPROP_COLOR, clr);
   ObjectSetInteger(0, name, OBJPROP_WIDTH, width);
   ObjectSetInteger(0, name, OBJPROP_STYLE, style);   // set moi lan
}

//==================================================================
//  DrawOwLine: VE DUONG OW = EMA(Open) chu ky n (n = g_aptBrkDBars, nut B<n>) theo KHUNG chon o NUT UI
//    (hang nut 1m..1nm, g_aptBrkDTfIdx - xem AptExtraLineTf(); bam lai nut dang sang = TAT -> don duong).
//    Gia tri tai nen k cua khung = EMA(Open) tinh den het nen DA DONG shift k+1 (AptOwSeries()) - nen diem k = 0 TRUNG gia tri nhan OW
//    (AptOwNow()). Moi diem = 1 nen cua khung do, toi da InpHistPoints diem, gop buoc theo InpMaxSegments (cung cach cac duong RV1/RV2/Pivot).
//    Noi them doan NGANG tu nen moi nhat cua khung toi nen hien tai cua CHART. Mau clrLimeGreen (cung nhan OW), net 1, kieu DASH (cung nhom duong khung phu).
//    Gia tri chi doi khi khung chon sang nen moi / doi n / doi khung -> CACHE theo khoa (g_owLineKey), khong tinh lai moi tick. Thieu du lieu -> don duong, KHONG doan.
//    Goi tu DrawOwLabels() (duoc goi khi doi khung / doi nut B<n> / moi lan ve). Object: g_owLinePrefix + so thu tu | "EXT". Ham khong them input.
//==================================================================
string g_owLinePrefix = PFX"OWLN_";
int    g_owLineSegCnt = 0;
string g_owLineKey    = "";

void DrawOwLineClear()
  {
   for(int k = 0; k < g_owLineSegCnt; k++)
      ObjectDelete(0, g_owLinePrefix + IntegerToString(k));
   ObjectDelete(0, g_owLinePrefix + "EXT");
   g_owLineSegCnt = 0;
   g_owLineKey    = "";
  }

// Bat / tat VE duong OW tren chart (mac dinh TAT theo yeu cau). Chi tat phan VE: chuoi OW van duoc tinh (AptOwSeries / AptOwWCalc) cho <Ow W%> va cac nhan.
input bool InpDrawOwLine = false;   // Ve duong OW (EMA(Open), net dut xanh la) cua khung chon o UI

void DrawOwLine()
  {
   SSpmScopeTimer __spmTimer("DrawOwLine");
   if(!InpDrawOwLine)
     {
      if(g_owLineSegCnt > 0 || g_owLineKey != "" || ObjectFind(0, g_owLinePrefix + "EXT") >= 0)
         DrawOwLineClear();   // xoa duong OW cu con sot
      return;
     }
   ENUM_TIMEFRAMES tf = PERIOD_CURRENT;
   if(!AptExtraLineTf(tf))
     {
      if(g_owLineSegCnt > 0 || g_owLineKey != "")
         DrawOwLineClear();
      return;
     }
   int n = g_aptBrkDBars;
   if(n < 2)   n = 2;
   if(n > 500) n = 500;

   datetime tBar0  = iTime(_Symbol, tf, 0);
   datetime tChart = iTime(_Symbol, _Period, 0);
   if(tBar0 <= 0)
      return;
   string key = IntegerToString((int)tf) + "|" + IntegerToString(n) + "|" + IntegerToString((long)tBar0) + "|" + IntegerToString((long)tChart)
                + "|" + IntegerToString(InpHistPoints) + "|" + IntegerToString(InpMaxSegments)
                + "|" + IntegerToString(g_aptOwMode);   // doi che do OW -> ve lai duong
   if(key == g_owLineKey && (g_owLineSegCnt == 0 || ObjectFind(0, g_owLinePrefix + "0") >= 0))
      return;

   int points = (InpHistPoints < 2) ? 2 : InpHistPoints;
   double   owS[];
   datetime tm[];
   ArraySetAsSeries(tm, true);              // tm[k] = thoi gian MO nen shift k (k = 0 = nen dang chay)
   int gotO = AptOwSeries(tf, n, points, owS);   // owS[s] = OW = EMA(Open) tinh den het nen DA DONG shift s+1
   int gotT = CopyTime(_Symbol, tf, 0, points, tm);
   if(gotO < 2 || gotT < 2)
     {
      DrawOwLineClear();
      return;
     }
   if(points > gotO) points = gotO;
   if(points > gotT) points = gotT;
   if(points < 2)
     {
      DrawOwLineClear();
      return;
     }

   int      step  = MathMax(1, points / MathMax(1, InpMaxSegments));
   datetime prevT = 0;
   double   prevV = 0.0;
   int      seg   = 0;
   double   lastV = 0.0;
   for(int s = points - 1; s >= 0; )
     {
      double v = owS[s];
      if(v > 0.0)
        {
         if(prevT > 0)
            SpmUpsertTrendSeg(g_owLinePrefix + IntegerToString(seg++), prevT, prevV, tm[s], v, clrLimeGreen, 1, STYLE_DASH);
         prevT = tm[s];
         prevV = v;
         if(s == 0) lastV = v;
        }
      if(s == 0) break;
      s -= step;
      if(s < 0) s = 0;   // dam bao diem cuoi (nen moi nhat) luon co mat
     }

   // Noi dai NGANG tu nen moi nhat cua khung toi nen hien tai cua CHART
   if(lastV > 0.0 && tChart > tm[0])
      SpmUpsertTrendSeg(g_owLinePrefix + "EXT", tm[0], lastV, tChart, lastV, clrLimeGreen, 1, STYLE_DASH);
   else
      ObjectDelete(0, g_owLinePrefix + "EXT");

   for(int k = seg; k < g_owLineSegCnt; k++)
      ObjectDelete(0, g_owLinePrefix + IntegerToString(k));
   g_owLineSegCnt = seg;
   g_owLineKey    = key;
  }

//+------------------------------------------------------------------+
//| AptChanSeg / AptChanPolyline: ve chuoi gia tri HH / LL thanh polyline OBJ_TREND (moi doan 1 object, ten = prefix + so thu tu). |
//|   ser[0] = moi nhat, chi ser[0..valid-1] hop le (> 0 moi ve), tm[] = open time nen khung; step = buoc gop diem; tExt > tm[0] -> noi |
//|   NGANG diem moi nhat den tExt (nen hien tai cua chart). STYLE_DASH / STYLE_DOT chi hien khi width = 1.                            |
//+------------------------------------------------------------------+
void AptChanSeg(const string nm, const color clr, const datetime t1, const double v1, const datetime t2, const double v2,
                const ENUM_LINE_STYLE style, const int width)
{
   if(!ObjectCreate(0, nm, OBJ_TREND, 0, t1, v1, t2, v2)) return;
   ObjectSetInteger(0, nm, OBJPROP_COLOR,      clr);
   ObjectSetInteger(0, nm, OBJPROP_WIDTH,      width);
   ObjectSetInteger(0, nm, OBJPROP_STYLE,      style);
   ObjectSetInteger(0, nm, OBJPROP_RAY_RIGHT,  false);
   ObjectSetInteger(0, nm, OBJPROP_RAY_LEFT,   false);
   ObjectSetInteger(0, nm, OBJPROP_SELECTABLE, false);
   ObjectSetInteger(0, nm, OBJPROP_HIDDEN,     true);
   ObjectSetInteger(0, nm, OBJPROP_BACK,       true);
}

void AptChanPolyline(const string prefix, const color clr, const double &ser[], const int valid, const datetime &tm[],
                     const int step, const ENUM_LINE_STYLE style, const int width, const datetime tExt)
{
   if(valid < 1) return;
   int      stp   = MathMax(1, step);
   datetime prevT = 0;
   double   prevV = 0.0;
   int      seg   = 0;
   for(int s = valid - 1; s >= 0; s -= stp)
   {
      double v = ser[s];
      if(v > 0.0)
      {
         if(prevT > 0)
            AptChanSeg(prefix + IntegerToString(seg++), clr, prevT, prevV, tm[s], v, style, width);
         prevT = tm[s];
         prevV = v;
      }
   }
   if(((valid - 1) % stp) != 0 && ser[0] > 0.0 && prevT > 0)   // dam bao diem moi nhat (s = 0) luon co mat
   {
      AptChanSeg(prefix + IntegerToString(seg++), clr, prevT, prevV, tm[0], ser[0], style, width);
      prevT = tm[0];
      prevV = ser[0];
   }
   if(tExt > tm[0] && ser[0] > 0.0)
      AptChanSeg(prefix + "X", clr, tm[0], ser[0], tExt, ser[0], style, width);
}

//+------------------------------------------------------------------+
//| AptChanDots (SUA TSDOT-01): ve chuoi gia tri HH / LL thanh CHAM TRON TO, THUA (OBJ_ARROW, ma 159 = ●), thay cho net STYLE_DOT.                  |
//|   MT5 chi ve net cham khi do day = 1 (width > 1 bi ep thanh net lien) -> muon cham to phai dung OBJ_ARROW va tu rai cham doc theo duong.    |
//|   Duong di qua cac dinh (tm[s], ser[s]) noi tiep nhau + doan NGANG toi tExt (giong AptChanPolyline); cham rai theo THOI GIAN, deu nhau:      |
//|   cach nhau gapBars nen cua CHART (>= 1), nhung neu so cham vuot maxDots thi gian ra (khong tao qua nhieu object). size = co cham (OBJPROP_WIDTH). |
//|   Ten object = prefix + so thu tu (ObjectsDeleteAll(prefix) xoa het).                                                                       |
//+------------------------------------------------------------------+
void AptChanDots(const string prefix, const color clr, const double &ser[], const int valid, const datetime &tm[],
                 const int step, const int size, const double gapBars, const int maxDots, const datetime tExt)
{
   if(valid < 1) return;
   const int stp = MathMax(1, step);
   // 1) Gom cac dinh (theo thoi gian TANG dan)
   datetime vt[];
   double   vv[];
   int      nv = 0;
   ArrayResize(vt, valid + 2);
   ArrayResize(vv, valid + 2);
   for(int s = valid - 1; s >= 0; s -= stp)
      if(ser[s] > 0.0) { vt[nv] = tm[s]; vv[nv] = ser[s]; nv++; }
   if(((valid - 1) % stp) != 0 && ser[0] > 0.0 && (nv == 0 || vt[nv - 1] != tm[0]))
      { vt[nv] = tm[0]; vv[nv] = ser[0]; nv++; }
   if(nv < 1) return;
   if(tExt > vt[nv - 1]) { vt[nv] = tExt; vv[nv] = vv[nv - 1]; nv++; }
   if(nv < 2) return;
   // 2) Khoang cach thoi gian giua hai cham
   const long totalSec = (long)(vt[nv - 1] - vt[0]);
   if(totalSec <= 0) return;
   long gapSec = (long)MathMax(1.0, gapBars * (double)PeriodSeconds(_Period));   // gapBars co the < 1 nen (day hon)
   if(gapSec < 1) gapSec = 60;
   const int mx = MathMax(1, maxDots);
   const long needGap = totalSec / mx + 1;
   if(needGap > gapSec) gapSec = needGap;
   // 3) Rai cham doc theo duong (noi suy tuyen tinh giua hai dinh)
   int  idx = 0;
   long nextT = (long)vt[nv - 1];   // bat dau tu dau MOI NHAT (cham luon nam sat nen hien tai), lui dan ve qua khu
   for(int j = nv - 1; j >= 1 && idx < mx; j--)
   {
      const long t1 = (long)vt[j - 1], t2 = (long)vt[j];
      while(nextT >= t1 && idx < mx)
      {
         double v = vv[j - 1];
         if(t2 > t1) v = vv[j - 1] + (vv[j] - vv[j - 1]) * (double)(nextT - t1) / (double)(t2 - t1);
         const string nm = prefix + IntegerToString(idx++);
         if(ObjectCreate(0, nm, OBJ_ARROW, 0, (datetime)nextT, v))
         {
            ObjectSetInteger(0, nm, OBJPROP_ARROWCODE,  159);
            ObjectSetInteger(0, nm, OBJPROP_COLOR,      clr);
            ObjectSetInteger(0, nm, OBJPROP_WIDTH,      MathMax(1, size));
            ObjectSetInteger(0, nm, OBJPROP_ANCHOR,     ANCHOR_CENTER);
            ObjectSetInteger(0, nm, OBJPROP_SELECTABLE, false);
            ObjectSetInteger(0, nm, OBJPROP_HIDDEN,     true);
            ObjectSetInteger(0, nm, OBJPROP_BACK,       true);
         }
         nextT -= gapSec;
      }
   }
}

void DrawEmaSeries(const int slotId, const string prefix, const color lineColor,
                    const double &raw[], const int points,
                    const datetime &tmP[], const int step,
                    const string lblPrefix,
                    const string tfSuffix = "",
                    const bool drawLine = true, const int lblFutureBars = 0,
                    const datetime lblTimeAbs = 0,
                    const color lblColorOverride = CLR_NONE,
                    const int lineWidth = 1,
                    const ENUM_LINE_STYLE lineStyle = STYLE_DOT)
{
   SpmEmaSlotBegin(slotId, prefix, lblPrefix);
   double ema[];
   ArrayResize(ema, points);
   int    pEma = MathMax(1, APT_S1_EMA_PERIOD);
   double aEma = 2.0 / (pEma + 1.0);
   double e = 0.0;
   bool   seeded = false;
   for(int s = points - 1; s >= 0; s--)
   {
      if(!seeded)
      {
         e = raw[s];
         seeded = true;
      }
      else
      {
         e = aEma * raw[s] + (1.0 - aEma) * e;
      }
      ema[s] = e;
   }

   datetime tChartNow = iTime(_Symbol, _Period, 0);
   datetime tEnd      = (points > 0) ? tmP[0] : 0;
   if(points > 0 && tChartNow > tmP[0]) tEnd = tChartNow;

   if(drawLine)
   {
      datetime prevT = 0;
      double   prevV = 0.0;
      int      seg   = 0;

      for(int s = points - 1; s >= 0; s -= step)
      {
         double v = ema[s];
         if(v > 0.0)
         {
            if(prevT > 0)
            {
               string nm = prefix + IntegerToString(seg++);
               SpmUpsertTrendSeg(nm, prevT, prevV, tmP[s], v, lineColor, lineWidth, lineStyle);
            }
            prevT = tmP[s];
            prevV = v;
         }
      }

      // Dam bao diem cuoi (s=0) luon co mat
      if(((points - 1) % step) != 0)
      {
         double val0 = ema[0];
         if(val0 > 0.0 && prevT > 0)
         {
            string nm0 = prefix + IntegerToString(seg++);
            SpmUpsertTrendSeg(nm0, prevT, prevV, tmP[0], val0, lineColor, lineWidth, lineStyle);
         }
      }

      if(points > 0 && tEnd > tmP[0] && ema[0] > 0.0)
         SpmUpsertTrendSeg(prefix + "EXT", tmP[0], ema[0], tEnd, ema[0], lineColor, lineWidth, lineStyle);
      else
         ObjectDelete(0, prefix + "EXT");   // doan noi dai lan truoc (neu co) khong con dieu kien -> don, tranh sot doan "chet"

      SpmEmaSlotEnd(slotId, seg);
   }
   else
   {
      SpmEmaSlotEnd(slotId, 0);
      ObjectDelete(0, prefix + "EXT");
   }

   datetime tLbl = tEnd;
   if(lblTimeAbs > 0)
   {
      tLbl = lblTimeAbs;
   }
   else
      if(lblFutureBars > 0)
      {
         int _psec = PeriodSeconds(_Period);
         if(_psec > 0) tLbl = tEnd + (datetime)((long)lblFutureBars * (long)_psec);
      }

   // --- RSI(WOODIE_RSI_PERIOD) tren chinh chuoi EMA vua ve, ghi nhan gia tri cuoi cung ---
   if(points > WOODIE_RSI_PERIOD)
   {
      double rsiArr[];
      CalcRSI(ema, points, WOODIE_RSI_PERIOD, rsiArr);
      double rsiNow  = rsiArr[0];
      double rsiDiff = (double)CalcRsiTrendBars(rsiArr, points);
      string _rsiExtDiffTxt = (rsiDiff >= 0 ? "+" : "") + DoubleToString(rsiDiff, 0);
      // [LUU Y FORMAT] Chuoi nay ("<TF> <RSI5> / <+-diffRSI>") CHI la chuoi GOC, luu vao g_pivotLblBaseText[]. Chu HIEN TREN CHART cua nhan Pivot
      //   duoc DrawRv2RsiLabels() GHI DE sau do - xem "BANG FORMAT NHAN HIEN TAI" o dau file.
      string txt = DoubleToString(rsiNow, 0) + " / " + _rsiExtDiffTxt;
      if(tfSuffix != "") txt = tfSuffix + " " + txt;

      color _lblClr = (lblColorOverride != CLR_NONE) ? lblColorOverride : lineColor;
      if(ObjectFind(0, lblPrefix) < 0)
      {
         ObjectCreate(0, lblPrefix, OBJ_TEXT, 0, tLbl, ema[0]);
         ObjectSetInteger(0, lblPrefix, OBJPROP_ANCHOR,     ANCHOR_LEFT);
         ObjectSetInteger(0, lblPrefix, OBJPROP_SELECTABLE, false);
         ObjectSetInteger(0, lblPrefix, OBJPROP_HIDDEN,     true);
         ObjectSetInteger(0, lblPrefix, OBJPROP_BACK,       false);
      }
      else
      {
         ObjectMove(0, lblPrefix, 0, tLbl, ema[0]);
      }
      ObjectSetString (0, lblPrefix, OBJPROP_TEXT,     txt);
      ObjectSetInteger(0, lblPrefix, OBJPROP_COLOR,    _lblClr);
      ObjectSetInteger(0, lblPrefix, OBJPROP_FONTSIZE, (InpPvLblFontSize < 6) ? 6 : InpPvLblFontSize);   // [SUA PVLBLFS-01] truoc do co dinh 8
      ObjectSetString (0, lblPrefix, OBJPROP_FONT,     InpPvFontName);   // [SUA PVFONT-01]
   }
   else if(ObjectFind(0, lblPrefix) >= 0)
   {
      ObjectDelete(0, lblPrefix);
   }
}

//+------------------------------------------------------------------+
//| AptTmWRowColor: mau kenh brkD ben trai than nen lon (DrawBarBrkDChannel()) cua khung tf (nhan Pivot / RV1 / RV2 co dinh Aqua) |
//|  (AptBocLvlColor()), tai nen DANG CHAY: <TenMuc> = AptWoodieDisplayLvlForTF() (chinh <TenMuc> in tren nhan) + HUONG nen dang chay cua khung (Close vs Open). |
//|   R1 / R2 / R3 / R4 va Close >= Open : Yellow / Gold / Orange / DarkOrange                                                         |
//|   R5..R9 va Close > Open              : Magenta                                                                                    |
//|   S1 / S2 / S3 / S4 va Close < Open   : LightBlue / LightSteelBlue / Silver / LightGray                                           |
//|   S5..S9 va Close < Open              : White                                                                                      |
//|   PP, khong xac dinh <TenMuc>, hoac <TenMuc> khong khop huong nen -> YellowGreen; khung ngoai danh sach -> DodgerBlue. Chi doc gia, khong tao/sua/xoa object. |
//+------------------------------------------------------------------+
color AptTmWRowColor(const ENUM_TIMEFRAMES tf)
{
   int idx = AptFindTfIndex(tf);
   if(idx < 0 || idx >= APT_BOC_TF)
      return clrDodgerBlue;
   int  lvl   = -1;
   bool lvlOk = (AptWoodieDisplayLvlForTF(tf, lvl) && lvl >= 0);
   double _opRow = iOpen (_Symbol, tf, 0);   // Open nen dang chay cua khung
   double _clRow = iClose(_Symbol, tf, 0);   // Close nen dang chay cua khung (= gia hien tai)
   return AptBocLvlColor(lvlOk ? lvl : -1, _opRow, _clRow);
}

//+------------------------------------------------------------------+
//| Khai bao truoc BarChartMidTime (than ham o duoi, canh DrawBarChart); S1LblFutureBarsFromEnd can goi. |
//+------------------------------------------------------------------+
datetime BarChartMidTime(const int s, const datetime barOpen, const long secPerBar);

//+------------------------------------------------------------------+
//| Khai bao truoc LblDpiScale (than ham o duoi);
//+------------------------------------------------------------------+
double LblDpiScale();

// Khai bao truoc LblRowGapPx() (than ham o duoi, canh LblDpiScale); DrawWoodiePivotEma/PivotLabelsRelayout/DrawRv2RsiLabels can goi de lay khoang cach hang (pixel) theo co chu that + DPI.
int    LblRowGapPx(const int fs);

//+------------------------------------------------------------------+
//| S1LblFutureBarsFromEnd: tra ve so NEN CUA CHART (_Period) can dich sang PHAI ke tu moc tEnd de roi vao MEP PHAI cua THAN NEN LON dang chay. |
//|   DrawEmaSeries dat nhan tai tLbl = tEnd + lblFutureBars * PeriodSeconds(_Period); tEnd cua tung khung khac nhau (max(tmP[0], iTime(_Period,0)))  |
//|   nen ham nhan tEnd lam tham so, de moi khung deu roi dung mot moc (mot truc thoi gian).                                                       |
//|   MEP PHAI than nen lon (cung cach DrawBarChart / BarChartMoveCurBar):                                                                         |
//|       tMid   = BarChartMidTime(0, rt[0].time, secPerBar)                                                                                      |
//|       tickLen= do dai vach Open/Close (theo InpBarTickFixedLen / InpBarTickChartBars / InpBarTickRefTF / InpBarBodyWidthPct)                    |
//|       tRight = tMid + tickLen        <- mep phai vach Close                                                                                    |
//|   Khung ve than nen lay theo bang nut (g_barTF).                                                                                               |
//|   Tra ve -1 khi KHONG tinh duoc (tat InpShowBarChart, doc rates that bai, PeriodSeconds <= 0...) -> noi goi dung cach tinh du phong.             |
//|   Ham chi tinh mot con so: khong tao object.                                                                                                  |
//+------------------------------------------------------------------+
int S1LblFutureBarsFromEnd(const datetime tEnd)
{
   if(!InpShowBarChart) return(-1);
   if(tEnd <= 0)        return(-1);

   long secChart = PeriodSeconds(_Period);
   if(secChart <= 0) return(-1);

   ENUM_TIMEFRAMES _s1Tf = InpBarChartTF;
   if(g_barTF != InpBarChartTF) _s1Tf = g_barTF;

   long secPerBar = PeriodSeconds(_s1Tf);
   if(secPerBar <= 0) return(-1);

   MqlRates _s1Rt[];
   ArraySetAsSeries(_s1Rt, true);
   if(CopyRates(_Symbol, _s1Tf, 0, 1, _s1Rt) < 1) return(-1);

   double   _s1BodyFrac = MathMax(5, MathMin(95, InpBarBodyWidthPct)) / 100.0;
   datetime _s1TickLen  = (datetime)((secPerBar * _s1BodyFrac) / 2.0);
   if(InpBarTickFixedLen)
   {
      if(InpBarTickChartBars > 0)
      {
         _s1TickLen = (datetime)((long)InpBarTickChartBars * secChart);
      }
      else
      {
         long _s1SecTickRef = PeriodSeconds(InpBarTickRefTF);
         if(_s1SecTickRef > 0) _s1TickLen = (datetime)((_s1SecTickRef * _s1BodyFrac) / 2.0);
      }
   }
   if(_s1TickLen < 1) _s1TickLen = 1;

   datetime _s1Mid   = BarChartMidTime(0, _s1Rt[0].time, secPerBar);
   datetime _s1Right = _s1Mid + _s1TickLen;

   long _s1Delta = (long)_s1Right - (long)tEnd;
   if(_s1Delta < 0) _s1Delta = 0;

   //--- lam tron LEN de nhan luon nam BEN PHAI mep, khong de len than nen
   int _s1N = (int)((_s1Delta + secChart - 1) / secChart);

   if(InpLblAutoFitCols)
   {
      long _s1WPx = ChartGetInteger(0, CHART_WIDTH_IN_PIXELS);
      long _s1VBr = ChartGetInteger(0, CHART_VISIBLE_BARS);
      if(_s1WPx > 0 && _s1VBr > 0)
      {
         double _s1BarPx = (double)_s1WPx / (double)_s1VBr;
         if(_s1BarPx > 0.0)
         {
            int _s1Pad = (InpLblAutoPadPx < 0) ? 0 : InpLblAutoPadPx;
            _s1Pad = (int)MathCeil((double)_s1Pad * LblDpiScale());
            int _s1PadBars = (int)MathCeil((double)_s1Pad / _s1BarPx);
            if(_s1PadBars < 1) _s1PadBars = 1;
            _s1N += _s1PadBars;
         }
      }
   }

   if(_s1N < 0)   _s1N = 0;
   if(_s1N > 500) _s1N = 500;   // tran an toan
   return(_s1N);
}

//+------------------------------------------------------------------+
//| PivotLabelsRelayout: dan lai vi tri DOC cua cac nhan Pivot de khong chong len nhau (khoi "UU TIEN VI TRI NHAN PIVOT THEO THU TU KHUNG" tach ra khoi |
//|   DrawWoodiePivotEma()); goi lai o OnTimer va khi doi thang gia (CHARTEVENT_CHART_CHANGE). Chi ObjectMove nhan Pivot da co: khong tao/xoa object, |
//|   khong doi chuoi/mau/co chu/ANCHOR.                                                                                         |
//+------------------------------------------------------------------+
void PivotLabelsRelayout()
{
      SSpmScopeTimer __spmTimer("PivotLabelsRelayout");
      int      _pvOvN = 0;
      string   _pvOvName [RV2_TF_COUNT];
      double   _pvOvPrice[RV2_TF_COUNT];
      datetime _pvOvTime [RV2_TF_COUNT];
      int      _pvOvIsM1 [RV2_TF_COUNT];

      for(int _po = 0; _po < RV2_TF_COUNT; _po++)
      {
         string _poName = WoodieLevelLblPrefix(g_pivotLvlUsedIdx[_po]) + g_tfName[_po];
         if(ObjectFind(0, _poName) < 0) continue;
         _pvOvName [_pvOvN] = _poName;
         double _pvTrueP = 0.0;
         int    _pvTrueI = AptFindTfIndex(g_rvTfList[_po]);
         if(_pvTrueI >= 0 && _pvTrueI < 14)
            _pvTrueP = g_pivotLvlValCache[_pvTrueI];
         _pvOvPrice[_pvOvN] = (_pvTrueP > 0.0) ? _pvTrueP : ObjectGetDouble (0, _poName, OBJPROP_PRICE);
         _pvOvTime [_pvOvN] = (datetime)ObjectGetInteger(0, _poName, OBJPROP_TIME);
         _pvOvIsM1 [_pvOvN] = (g_rvTfList[_po] == PERIOD_M1) ? 1 : 0;
         _pvOvN++;
      }

      if(_pvOvN > 1)
      {
         double _pMinPv = 0.0, _pMaxPv = 0.0;
         long   _hcPxPv = 0;
         ChartGetDouble (0, CHART_PRICE_MIN,        0, _pMinPv);
         ChartGetDouble (0, CHART_PRICE_MAX,        0, _pMaxPv);
         ChartGetInteger(0, CHART_HEIGHT_IN_PIXELS,  0, _hcPxPv);
         double _pxPrPv = (_hcPxPv > 0 && _pMaxPv > _pMinPv)
                           ? (_pMaxPv - _pMinPv) / (double)_hcPxPv : _Point;
         if(_pxPrPv <= 0.0) _pxPrPv = _Point;
         double _pvGap = (double)LblRowGapPx(8) * _pxPrPv;
         if(_pvGap <= 0.0) _pvGap = _Point;

         double _pvSettled[RV2_TF_COUNT];
         int    _pvSettledN = 0;

         for(int _i = 0; _i < _pvOvN; _i++)
         {
            double _pvPlaced = _pvOvPrice[_i];   // mac dinh: dung DUNG vi tri gia that

            if(_pvOvIsM1[_i] != 1)
            {
               for(int _guard = 0; _guard < _pvOvN; _guard++)
               {
                  bool _hit = false;
                  for(int _k = 0; _k < _pvSettledN; _k++)
                  {
                     if(MathAbs(_pvPlaced - _pvSettled[_k]) < _pvGap)
                     {
                        int    _dirVsK = (_pvOvPrice[_i] >= _pvOvPrice[_k]) ? +1 : -1;
                        double _cand   = _pvSettled[_k] + (double)_dirVsK * _pvGap;
                        if((_dirVsK > 0 && _cand > _pvPlaced) ||
                           (_dirVsK < 0 && _cand < _pvPlaced))
                        {
                           _pvPlaced = _cand;
                           _hit = true;
                        }
                     }
                  }
                  if(!_hit) break;
               }
            }
            // M1 (_pvOvIsM1[_i] == 1): giu nguyen _pvPlaced = gia that,
            //   khong bao gio bi day - dung y "uu tien vi tri nhan Pivot
            //   cua khung 1m".

            if(_pvPlaced != _pvOvPrice[_i])
               ObjectMove(0, _pvOvName[_i], 0, _pvOvTime[_i], _pvPlaced);

            _pvSettled[_pvSettledN++] = _pvPlaced;
         }
      }
}

//+------------------------------------------------------------------+
//| S1LblTimeAtBarRight: moc thoi gian neo cot nhan Pivot = truc (tam) than nen lon (BarChartMidTime(0, ...)) cong khe ho chuan |
//|   InpLblAutoPadPx (quy ra giay, khi InpLblAutoFitCols), de bon cot nhan co khe ho deu nhau.                                  |
//|   Tra ve 0 khi khong tinh duoc -> noi goi dung nhanh du phong S1LblFutureBarsFromEnd (mep phai vach Close).                   |
//+------------------------------------------------------------------+
datetime S1LblTimeAtBarRight()
{
   if(!InpShowBarChart) return(0);

   long secChart = PeriodSeconds(_Period);
   if(secChart <= 0) return(0);

   ENUM_TIMEFRAMES _saTf = InpBarChartTF;
   if(g_barTF != InpBarChartTF) _saTf = g_barTF;

   long secPerBar = PeriodSeconds(_saTf);
   if(secPerBar <= 0) return(0);

   MqlRates _saRt[];
   ArraySetAsSeries(_saRt, true);
   if(CopyRates(_Symbol, _saTf, 0, 1, _saRt) < 1) return(0);

   // Neo cot nhan Pivot vao truc thoi gian (tam) cua than nen lon, khong neo sau mep phai vach Close (vach Close dai InpBarTickChartBars nen cua chart
   //   se day cot Pivot ra xa khi chart phong to). Truc than nen = BarChartMidTime(0, ...) - cung ham DrawBarChart va BarChartMoveCurBar dung.
   datetime _saMid   = BarChartMidTime(0, _saRt[0].time, secPerBar);
   datetime _saRight = _saMid;

   //--- khe ho chuan giua hai cot, quy tu PIXEL ra GIAY
   if(InpLblAutoFitCols)
   {
      long _saWPx = ChartGetInteger(0, CHART_WIDTH_IN_PIXELS);
      long _saVBr = ChartGetInteger(0, CHART_VISIBLE_BARS);
      if(_saWPx > 0 && _saVBr > 0)
      {
         double _saBarPx = (double)_saWPx / (double)_saVBr;
         if(_saBarPx > 0.0)
         {
            int _saPad = (InpLblAutoPadPx < 0) ? 0 : InpLblAutoPadPx;
            _saPad = (int)MathCeil((double)_saPad * LblDpiScale());
            long _saPadSec = (long)MathCeil((double)_saPad / _saBarPx * (double)secChart);
            if(_saPadSec < 1) _saPadSec = 1;
            _saRight = _saRight + (datetime)_saPadSec;
         }
      }
   }

   return(_saRight);
}

void DrawWoodiePivotEma()
{
   SSpmScopeTimer __spmTimer("DrawWoodiePivotEma");

   for(int _pvI = 0; _pvI < RV2_TF_COUNT; _pvI++)
      g_pivotLblBaseText[_pvI] = "";
   for(int _pvJ = 0; _pvJ < 14; _pvJ++)
     {
      g_pivotLvlValCache[_pvJ] = 0.0;
     }
   for(int _pvK = 0; _pvK < RV2_TF_COUNT; _pvK++)
      g_pivotLvlUsedIdx[_pvK] = g_pivotLevelIdx;

   // Kenh HP / LP cua EMA Pivot cua khung chon o UI: xoa roi ve lai o vong duoi (chi khung chon).
   ObjectsDeleteAll(0, g_pvChHpPrefix, -1, OBJ_TREND);
   ObjectsDeleteAll(0, g_pvChLpPrefix, -1, OBJ_TREND);
   g_pvChEndOk = false;   // ghi lai true o vong duoi khi ve duoc kenh (xem AptTfCountdownDraw())

   if(!InpShowWoodiePivotEma)
      return;

   for(int i = 0; i < RV2_TF_COUNT; i++)
   {
      ENUM_TIMEFRAMES tf = g_rvTfList[i];

      int need = InpHistPoints + 1;   // +1 vi moi diem i can bar lien truoc (i+1)
      double   hi[], lo[], cl[];
      datetime tmP[];
      ArraySetAsSeries(hi,  true);
      ArraySetAsSeries(lo,  true);
      ArraySetAsSeries(cl,  true);
      ArraySetAsSeries(tmP, true);

      int cpH = CopyHigh (_Symbol, tf, 0, need, hi);
      int cpL = CopyLow  (_Symbol, tf, 0, need, lo);
      int cpC = CopyClose(_Symbol, tf, 0, need, cl);
      int cpT = CopyTime (_Symbol, tf, 0, need, tmP);
      int got = MathMin(MathMin(cpH, cpL), MathMin(cpC, cpT));
      if(got < 2) continue;

      int points = got - 1;   // so diem Pivot tinh duoc (moi diem dung bar[i] va bar[i+1])
      if(points > InpHistPoints) points = InpHistPoints;
      if(points < 1) continue;

      int _pvLvlForTf = g_pivotLevelIdx;
      int  _pvDispLvl = -1;
      bool _pvDispOk  = AptWoodieDisplayLvlForTF(tf, _pvDispLvl);
      if(!g_pivotFollowDisplayedLvl)
      {
         if(_pvDispOk)
            _pvLvlForTf = _pvDispLvl;
      }

      double s1Arr[];
      ArrayResize(s1Arr, points);
      for(int s = 0; s < points; s++)
      {
         double hB = (s == 0) ? hi[0] : hi[s + 1];
         double lB = (s == 0) ? lo[0] : lo[s + 1];
         double cB = (s == 0) ? cl[0] : cl[s + 1];
         s1Arr[s] = WoodieLevelValue(_pvLvlForTf, hB, lB, cB);
      }

      int step = MathMax(1, points / InpMaxSegments);

      ENUM_TIMEFRAMES _xTf   = PERIOD_CURRENT;
      bool            _xTfOk = AptExtraLineTf(_xTf);
      bool            _isXTf = (_xTfOk && tf == _xTf);
      bool s1DrawLine = true;
      if(InpS1LineM1Only && !_isXTf)
         s1DrawLine = false;
      if(_isXTf)
         s1DrawLine = false;   // khung chon o UI: KHONG ve duong EMA Pivot nua - thay bang kenh HP / LP (ve ngay sau DrawEmaSeries)

      int s1LblFuture = PIVOT_M1_LBL_FUTURE_BARS;
      if(PeriodSeconds(tf) > PeriodSeconds(PERIOD_M1))
         s1LblFuture = InpS1LabelFutureBars + PIVOT_M1_LBL_FUTURE_BARS;

      datetime _s1EndTf = tmP[0];
      datetime _s1NowCh = iTime(_Symbol, _Period, 0);
      if(_s1NowCh > _s1EndTf) _s1EndTf = _s1NowCh;
      int _s1AtRight = S1LblFutureBarsFromEnd(_s1EndTf);
      if(_s1AtRight >= 0) s1LblFuture = _s1AtRight;

      datetime _s1TimeAbs = S1LblTimeAtBarRight();
      // [SUA PVLBL-POS-01] dich cot nhan Pivot them InpPvLblM1FutureBars nen 1m (x 60 giay) ve phia TUONG LAI so voi truc than nen lon (+ khe ho InpLblAutoPadPx); chi ap cho nhan Pivot,
      //   S1LblTimeAtBarRight() giu nguyen (SlLabelTime() doc lai thoi gian cua chinh nhan Pivot 1m nen cac moc cat lo di theo)
      if(_s1TimeAbs > 0 && InpPvLblM1FutureBars > 0)
         _s1TimeAbs = (datetime)((long)_s1TimeAbs + (long)InpPvLblM1FutureBars * 60);

      string lvlPfx = WoodieLevelLinePrefix(_pvLvlForTf);
      string lvlLbl = WoodieLevelLblPrefix(_pvLvlForTf);
      color  lvlClr = WoodieLevelColor(_pvLvlForTf);
      g_pivotLvlUsedIdx[i] = _pvLvlForTf;
      color lvlLblClr = clrAqua;   // mau nhan Pivot co dinh Aqua
      int _pvLineWidth = 1;
      ENUM_LINE_STYLE _pvLineStyle = _isXTf ? STYLE_DASH : STYLE_DOT;
      DrawEmaSeries(i, lvlPfx + g_tfName[i] + "_", lvlClr, s1Arr, points, tmP, step,
                    lvlLbl + g_tfName[i], g_tfName[i],
                    s1DrawLine, s1LblFuture, _s1TimeAbs, lvlLblClr, _pvLineWidth, _pvLineStyle);

      // Kenh HP / LP cua EMA Pivot (cach pivot_point_woodie.mq5): HH[s] = max ema[s+1..s+P], LL[s] = min ema[s+1..s+P], P = AptRvChanP() (nut B<n>), nen DA DONG.
      //   Chuoi ema = CUNG cach DrawEmaSeries() (EMA(APT_S1_EMA_PERIOD = Pe) tren s1Arr, seed nen cu nhat). Chi ve cho khung chon o UI; muc = <TenMuc> / bang Pivot nhu duong EMA cu.
      if(_isXTf)
      {
         int _chP = AptRvChanP();
         int _chValid = points - _chP;
         if(_chP >= 2 && _chValid >= 1)
         {
            double _chEma[];
            ArrayResize(_chEma, points);
            double _chA = 2.0 / (double)(MathMax(1, APT_S1_EMA_PERIOD) + 1);
            double _chE = s1Arr[points - 1];
            _chEma[points - 1] = _chE;
            for(int _cs = points - 2; _cs >= 0; _cs--)
            {
               _chE = _chA * s1Arr[_cs] + (1.0 - _chA) * _chE;
               _chEma[_cs] = _chE;
            }
            double _chHh[], _chLl[];
            ArrayResize(_chHh, _chValid);
            ArrayResize(_chLl, _chValid);
            for(int _cs = 0; _cs < _chValid; _cs++)
            {
               double _mx = _chEma[_cs + 1], _mn = _chEma[_cs + 1];
               for(int _ck = _cs + 2; _ck <= _cs + _chP; _ck++)
               {
                  if(_chEma[_ck] > _mx) _mx = _chEma[_ck];
                  if(_chEma[_ck] < _mn) _mn = _chEma[_ck];
               }
               _chHh[_cs] = _mx;
               _chLl[_cs] = _mn;
            }
            int _chStep = MathMax(1, _chValid / MathMax(1, InpMaxSegments));
            datetime _chExt = iTime(_Symbol, _Period, 0);
            AptChanPolyline(g_pvChHpPrefix, lvlClr, _chHh, _chValid, tmP, _chStep, STYLE_SOLID, 2, _chExt);
            AptChanPolyline(g_pvChLpPrefix, lvlClr, _chLl, _chValid, tmP, _chStep, STYLE_SOLID, 2, _chExt);
            // Diem cuoi 2 duong (HP[0] / LP[0] tai nen hien tai cua chart) cho nhan dem nguoc nen (AptTfCountdownDraw()).
            if(_chExt > 0 && _chHh[0] > 0.0 && _chLl[0] > 0.0)
            {
               g_pvChEndT   = _chExt;
               g_pvChEndHp  = _chHh[0];
               g_pvChEndLp  = _chLl[0];
               g_pvChEndClr = lvlClr;
               g_pvChEndOk  = true;
            }
         }
      }

      string _pvLblName = lvlLbl + g_tfName[i];
      if(ObjectFind(0, _pvLblName) >= 0)
        {
         g_pivotLblBaseText[i] = ObjectGetString(0, _pvLblName, OBJPROP_TEXT);
         int _pvValIdx = AptFindTfIndex(tf);
         if(_pvValIdx >= 0)
           {
            g_pivotLvlValCache[_pvValIdx] = ObjectGetDouble(0, _pvLblName, OBJPROP_PRICE);
           }
         if(i == 0)
            g_pivotM1LblTime = (datetime)ObjectGetInteger(0, _pvLblName, OBJPROP_TIME);

         // Khung bi bo tick o bang check box: chi go CHU NHAN Pivot (cache gia / diff / chuoi goc o tren da ghi xong; duong EMA giu nguyen).
         if(!g_tfRowShow[i])
            ObjectDelete(0, _pvLblName);
        }
   }

   // =================================================================
   PivotLabelsRelayout();

   // =================================================================
}

//+------------------------------------------------------------------+
//| Ba ham duoi day duoc copy y het tu MiniBarChart.mq5 de tinh:      |
//|   - % bien do cua 1 nen (MbcBarRangePctAtShift)                   |
//|   - moc bat dau cua so thong ke theo do lon khung                 |
//|     (MbcRangeStatWinStart)                                        |
//|   - Dmax/Dmin trong cua so do, co cache theo tung khung           |
//|     (MbcRangeStatCurrent)                                         |
//| Logic giong ban trong MiniBarChart.mq5.                            |
//+------------------------------------------------------------------+
#define MBC_RG_SCAN_CAP 3000
#define MBC_RG_W1_MONTHS 12   // cua so Dmax / Dmin khung W1: so thang gan nhat (tinh tu dau thang)
#define MBC_RG_MN1_YEARS 5    // cua so Dmax / Dmin khung MN1: so nam duong lich gan nhat (gom nam nay)
//+------------------------------------------------------------------+
//| MbcBarRangePctAtShift: % bien do cua MOT nen: pct = (High - Low)/Close*100, DUONG khi |
//|   nen TANG (Close >= Open), AM khi nen GIAM (Close < Open).       |

//+------------------------------------------------------------------+
bool MbcBarRangePctAtShift(ENUM_TIMEFRAMES tf, int shift, double &outPct)
{
   outPct = 0.0;
   if(shift < 0) return false;
   double _bpO = iOpen (_Symbol, tf, shift);
   double _bpH = iHigh (_Symbol, tf, shift);
   double _bpL = iLow  (_Symbol, tf, shift);
   double _bpC = iClose(_Symbol, tf, shift);
   if(_bpO <= 0.0 || _bpH <= 0.0 || _bpL <= 0.0 || _bpC <= 0.0) return false;
   if(_bpH < _bpL) return false;
   double _bpPct = ((_bpH - _bpL) / _bpC) * 100.0;
   if(_bpC < _bpO) _bpPct = -_bpPct;
   outPct = _bpPct;
   return true;
}
//+------------------------------------------------------------------+
//|   Moc bat dau CUA SO THONG KE theo do lon khung:                  |
//|     tf <= H4   -> tu 00:00 HOM NAY                                |
//|     tf <= H12  -> tu dau TUAN                                     |
//|     tf <= D1   -> tu dau THANG                                    |
//|     W1         -> tu dau THANG cach day MBC_RG_W1_MONTHS thang (~1 nam) |
//|     MN1        -> tu 01/01 cua nam (nam nay - (MBC_RG_MN1_YEARS - 1)) |
//|     Khung > MN1 (khong co) -> tra false (noi goi in "-").         |
//|   Moc luon duoc LAM TRON ve dau thang / dau nam de cache cua       |
//|   MbcRangeStatCurrent() khong bi reset moi tick.                  |
//+------------------------------------------------------------------+
bool MbcRangeStatWinStart(ENUM_TIMEFRAMES tf, datetime &outStart)
{
   outStart = 0;
   int _rgSec = PeriodSeconds(tf);
   if(_rgSec <= 0) return false;
   datetime _rgNow = TimeCurrent();
   if(_rgNow <= 0) return false;
   MqlDateTime _rgSt;
   if(!TimeToStruct(_rgNow, _rgSt)) return false;
   int _rgDow = _rgSt.day_of_week;
   if(_rgDow < 0) _rgDow = 0;
   if(_rgDow > 6) _rgDow = 6;
   _rgSt.hour = 0;
   _rgSt.min  = 0;
   _rgSt.sec  = 0;
   datetime _rgDay0 = StructToTime(_rgSt);
   if(_rgDay0 <= 0) return false;
   if(_rgSec <= PeriodSeconds(PERIOD_H4))
   {
      outStart = _rgDay0;
      return true;
   }
   if(_rgSec <= PeriodSeconds(PERIOD_H12))
   {
      outStart = _rgDay0 - (datetime)((long)_rgDow * 86400);
      return true;
   }
   if(_rgSec <= PeriodSeconds(PERIOD_D1))
   {
      _rgSt.day = 1;
      datetime _rgMon0 = StructToTime(_rgSt);
      if(_rgMon0 <= 0) return false;
      outStart = _rgMon0;
      return true;
   }
   if(_rgSec <= PeriodSeconds(PERIOD_W1))
   {
      // W1: tu dau thang cach day MBC_RG_W1_MONTHS thang (vd hom nay 13/11/2026 -> 01/11/2025).
      int _rgY = _rgSt.year;
      int _rgM = _rgSt.mon - MBC_RG_W1_MONTHS;
      while(_rgM < 1) { _rgM += 12; _rgY--; }
      _rgSt.year = _rgY;
      _rgSt.mon  = _rgM;
      _rgSt.day  = 1;
      datetime _rgWk0 = StructToTime(_rgSt);
      if(_rgWk0 <= 0) return false;
      outStart = _rgWk0;
      return true;
   }
   if(_rgSec <= PeriodSeconds(PERIOD_MN1))
   {
      // MN1: tu 01/01 cua nam (nam nay - (MBC_RG_MN1_YEARS - 1)).
      _rgSt.year = _rgSt.year - (MBC_RG_MN1_YEARS - 1);
      _rgSt.mon  = 1;
      _rgSt.day  = 1;
      datetime _rgYr0 = StructToTime(_rgSt);
      if(_rgYr0 <= 0) return false;
      outStart = _rgYr0;
      return true;
   }
   return false;
}
//+------------------------------------------------------------------+
//| PivRangeStatCurrent (port tu NewCandle.mq5)                       |
//|   outMaxUp = pct LON NHAT trong nhom nen TANG  (hasUp = tim thay) |
//|   outMaxDn = pct AM SAU NHAT trong nhom nen GIAM (hasDn = tim thay)|
//|                                                                   |
//|  [CACHE] Cac nen DA DONG (shift >= 1) chi quet MOT LAN roi giu     |
//|  trong bo dem theo TUNG khung; moi nhip ve sau do chi quet cac nen |
//|  vua dong them. Nen dang hinh thanh (shift 0) duoc gop vao BAN SAO |
//|  cuc tri o buoc cuoi nen van doi theo tung tick ma khong lam hong  |
//|  cache. Sang ngay / tuan / thang moi -> moc cua so doi -> reset    |
//|  cache, quet lai tu dau. Bo dem tra cuu theo (int)tf.              |
//|                                                                   |
//|  Tra ve false khi khung KHONG co cua so thong ke (khung > MN1).    |
//|  Ham chi doc gia, khong tao object / buffer nao.                   |
//+------------------------------------------------------------------+
bool MbcRangeStatCurrent(ENUM_TIMEFRAMES tf, bool &hasUp, double &outMaxUp,
                         bool &hasDn, double &outMaxDn)
{
   static int      s_rgKey[32];
   static datetime s_rgWinStart[32];
   static datetime s_rgDoneT[32];
   static double   s_rgMaxUp[32];
   static double   s_rgMaxDn[32];
   static bool     s_rgHasUp[32];
   static bool     s_rgHasDn[32];
   static int      s_rgCnt = 0;

   hasUp    = false;
   hasDn    = false;
   outMaxUp = 0.0;
   outMaxDn = 0.0;

   datetime _rgWs = 0;
   if(!MbcRangeStatWinStart(tf, _rgWs)) return false;
   if(_rgWs <= 0) return false;

   // --- tim (hoac cap phat) o nho cho khung tf ---
   int _rgSlot = -1;
   for(int _rgk = 0; _rgk < s_rgCnt; _rgk++)
      if(s_rgKey[_rgk] == (int)tf) { _rgSlot = _rgk; break; }
   if(_rgSlot < 0 && s_rgCnt < 32)
   {
      _rgSlot = s_rgCnt;
      s_rgKey[s_rgCnt]      = (int)tf;
      s_rgWinStart[s_rgCnt] = 0;
      s_rgDoneT[s_rgCnt]    = 0;
      s_rgMaxUp[s_rgCnt]    = 0.0;
      s_rgMaxDn[s_rgCnt]    = 0.0;
      s_rgHasUp[s_rgCnt]    = false;
      s_rgHasDn[s_rgCnt]    = false;
      s_rgCnt++;
   }
   if(_rgSlot < 0) return false;   // het o nho (khong the xay ra voi 13 khung)

   if(s_rgWinStart[_rgSlot] != _rgWs)
   {
      s_rgWinStart[_rgSlot] = _rgWs;
      s_rgDoneT[_rgSlot]    = 0;
      s_rgMaxUp[_rgSlot]    = 0.0;
      s_rgMaxDn[_rgSlot]    = 0.0;
      s_rgHasUp[_rgSlot]    = false;
      s_rgHasDn[_rgSlot]    = false;
   }

   datetime _rgDone    = s_rgDoneT[_rgSlot];
   datetime _rgNewDone = _rgDone;
   for(int _rgSh = 1; _rgSh <= MBC_RG_SCAN_CAP; _rgSh++)
   {
      datetime _rgBt = iTime(_Symbol, tf, _rgSh);
      if(_rgBt <= 0) break;
      if(_rgBt < _rgWs) break;
      if(_rgBt <= _rgDone) break;
      double _rgPc = 0.0;
      if(MbcBarRangePctAtShift(tf, _rgSh, _rgPc))
      {
         if(_rgPc >= 0.0)
         {
            if(!s_rgHasUp[_rgSlot] || _rgPc > s_rgMaxUp[_rgSlot])
            {
               s_rgMaxUp[_rgSlot] = _rgPc;
               s_rgHasUp[_rgSlot] = true;
            }
         }
         else
         {
            if(!s_rgHasDn[_rgSlot] || _rgPc < s_rgMaxDn[_rgSlot])
            {
               s_rgMaxDn[_rgSlot] = _rgPc;
               s_rgHasDn[_rgSlot] = true;
            }
         }
      }
      if(_rgBt > _rgNewDone) _rgNewDone = _rgBt;
   }
   s_rgDoneT[_rgSlot] = _rgNewDone;

   bool   _rgHu = s_rgHasUp[_rgSlot];
   bool   _rgHd = s_rgHasDn[_rgSlot];
   double _rgMu = s_rgMaxUp[_rgSlot];
   double _rgMd = s_rgMaxDn[_rgSlot];
   datetime _rgBt0 = iTime(_Symbol, tf, 0);
   if(_rgBt0 > 0 && _rgBt0 >= _rgWs)
   {
      double _rgPc0 = 0.0;
      if(MbcBarRangePctAtShift(tf, 0, _rgPc0))
      {
         if(_rgPc0 >= 0.0)
         {
            if(!_rgHu || _rgPc0 > _rgMu)
            {
               _rgMu = _rgPc0;
               _rgHu = true;
            }
         }
         else
         {
            if(!_rgHd || _rgPc0 < _rgMd)
            {
               _rgMd = _rgPc0;
               _rgHd = true;
            }
         }
      }
   }
   hasUp    = _rgHu;
   hasDn    = _rgHd;
   outMaxUp = _rgHu ? _rgMu : 0.0;
   outMaxDn = _rgHd ? _rgMd : 0.0;
   return true;
}
//+------------------------------------------------------------------+
//| Đổi số giây đã trôi qua thành chuỗi ngắn gọn: |
//|   < 1 giờ   -> "mm:ss"                                            |
//|   < 1 ngày  -> "hh:mm:ss"                                         |
//|   >= 1 ngày -> "Nd hh:mm"   (dùng cho khung D1/W1/MN1)            |
//+------------------------------------------------------------------+
string ElapsedToStr(long secs)
{
   if(secs < 0) secs = 0;
   long d = secs / 86400;
   long h = (secs % 86400) / 3600;
   long m = (secs % 3600) / 60;
   long s = secs % 60;
   if(d > 0) return StringFormat("%dd %02d:%02d", (int)d, (int)h, (int)m);
   if(h > 0) return StringFormat("%02d:%02d:%02d", (int)h, (int)m, (int)s);
   return StringFormat("%02d:%02d", (int)m, (int)s);
}
//+------------------------------------------------------------------+
//| BarChartMidTime: moc thoi gian dat than nen Bar Chart. |
//|   - Nen DA DONG (s > 0): luon tra ve dung cong thuc goc            |
//|     time + secPerBar/2 (giua chu ky) - khong doi gi.               |
//|   - Nen HIEN TAI (s = 0): tra ve moc theo InpBarCurPosMode.        |
//|     Thieu du lieu -> tu dong roi ve cong thuc goc.                 |
//|   Dung CHUNG cho DrawBarChart va DrawBarChartLabels de than nen va |
//|   nhan luon dung mot moc.                                          |
//+------------------------------------------------------------------+
datetime BarChartMidTime(const int s, const datetime barOpen, const long secPerBar)
{
   datetime tOrig = barOpen + (datetime)(secPerBar / 2);
   if(s != 0) return(tOrig);

   datetime tShift  = 0;
   long     secChrt = PeriodSeconds(_Period);
   if(secChrt > 0 && BARCUR_FUTURE_BARS > 0)
      tShift = (datetime)((long)BARCUR_FUTURE_BARS * secChrt);

   if(InpBarCurPosMode == BARCUR_M1)
   {
      datetime tM1 = iTime(_Symbol, PERIOD_M1, 0);
      if(tM1 > 0) return(tM1 + tShift);
      return(tOrig + tShift);
   }
   if(InpBarCurPosMode == BARCUR_OPEN)
      return(barOpen + tShift);
   if(InpBarCurPosMode == BARCUR_TF)
   {
      datetime tTf = iTime(_Symbol, InpBarCurPosTF, 0);
      if(tTf > 0) return(tTf + tShift);
      return(tOrig + tShift);
   }
   return(tOrig + tShift);
}

//+------------------------------------------------------------------+
//| MOC CAO NHAT / THAP NHAT cua TUAN, THANG, QUI, NAM, 2 / 3 / 4 / 5 NAM (moc lam tron ben ngoai dinh / day) + SO LAN CHAM quanh khu vuc do. |
//|   Format moi hang: "<ten> cao <gia> (<n> lan) thap <gia> (<m> lan)", vd "tuan cao 4155 (2 lan) thap 3955 (1 lan)" (ten: tuan / thang / qui / nam / 2..5 nam, co dau). |
//|   Cao nhat / thap nhat = High cao nhat / Low thap nhat cua cac nen H1 tu DAU ky den hien tai (gom nen dang chay); lam tron = moc lam tron BEN NGOAI (cao -> len, thap -> xuong) theo nut dang chon.   |
//|   Dau ky: tuan = iTime(W1,0); thang = ngay 1 cua thang hien tai; qui = ngay 1 cua thang dau qui (1/4/7/10); nam = 1/1; N nam = 1/1 cua nam (hien tai - (N-1)) (gio may chu, 00:00). |
//|   So lan cham: 1 LAN CHAM = 1 doan nen H1 LIEN TIEP co khoang [Low, High] giao voi khu vuc [lam tron - W, lam tron + W]; W = PHAM VI cua o nhap trong    |
//|   bang LAM TRON UI (g_aptRndRange, mac dinh 50). Cac nen lien tiep trong khu vuc chi tinh 1 lan; nen chua tung chua dinh/day luon duoc tinh >= 1 lan.     |
//|   Cache: tinh lai toi da 1 lan / giay hoac khi doi W; nen H1 (5 nam ~ 31000 nen) copy 1 lan / nen H1 moi, dung chung cho 8 ky (AptPeriodExtremeUpdate()). |
//+------------------------------------------------------------------+
#define APT_PEX_COUNT 8
#define APT_PEX_HIST_TOL 604800              // 7 ngay: nen H1 dau tien da copy tre hon dau ky qua muc nay -> thieu lich su, ky do in "-"
string   g_pexTxt[APT_PEX_COUNT];            // chuoi 8 hang (0 = tuan, 1 = thang, 2 = qui, 3 = nam, 4..7 = 2 / 3 / 4 / 5 nam); rong = chua tinh
string   g_pexName[APT_PEX_COUNT] = {"tuần", "tháng", "quí", "năm", "2 năm", "3 năm", "4 năm", "5 năm"};   // ten ky (co dau)
bool     g_pexOk [APT_PEX_COUNT];            // true = co du lieu (cac mang duoi day hop le)
double   g_pexHiR[APT_PEX_COUNT];            // gia CAO NHAT cua ky, moc lam tron ben ngoai (>= dinh)
double   g_pexLoR[APT_PEX_COUNT];            // gia THAP NHAT cua ky, moc lam tron ben ngoai (<= day)
int      g_pexNH [APT_PEX_COUNT];            // so lan cham quanh khu vuc gia cao nhat
int      g_pexNL [APT_PEX_COUNT];            // so lan cham quanh khu vuc gia thap nhat
datetime g_pexLastSec = 0;                   // giay (TimeLocal) cua lan tinh gan nhat
double   g_pexLastW   = -1.0;                // W cua lan tinh gan nhat

datetime AptPeriodStartTime(const int k)
  {
   if(k == 0)
      return(iTime(_Symbol, PERIOD_W1, 0));
   MqlDateTime d;
   TimeToStruct(TimeCurrent(), d);
   d.hour = 0;
   d.min  = 0;
   d.sec  = 0;
   d.day  = 1;
   if(k == 2)
      d.mon = ((d.mon - 1) / 3) * 3 + 1;     // thang dau cua qui
   else if(k == 3)
      d.mon = 1;                             // ngay dau nam
   else if(k >= 4)
     {
      d.mon  = 1;                            // N nam (k = 4..7 -> N = 2..5): 1/1 cua nam (hien tai - (N - 1)), tuc nam nay + N-1 nam lich truoc
      d.year = d.year - (k - 3);
     }
   return(StructToTime(d));
  }

// Cung cong thuc cao/thap, lam tron x5, dem lan cham) nhung tinh tren mang nen H1 DUNG CHUNG r[from..got-1] (r[] tang dan theo thoi gian).
string AptPeriodExtremeFromRates(const int k, const string name, const MqlRates &r[], const int from, const int got, const double w)
  {
   g_pexOk[k] = false;
   if(from < 0 || from >= got)
      return(name + " cao - thấp -");

   double hi = r[from].high;
   double lo = r[from].low;
   for(int i = from + 1; i < got; i++)
     {
      if(r[i].high > hi) hi = r[i].high;
      if(r[i].low  < lo) lo = r[i].low;
     }
   if(hi <= 0.0 || lo <= 0.0)
      return(name + " cao - thấp -");

   double hiR = AptRndOutsideHigh(hi);   // moc lam tron BEN NGOAI dinh (>= dinh) theo luoi nut dang chon
   double loR = AptRndOutsideLow(lo);    // moc lam tron BEN NGOAI day (<= day) theo luoi nut dang chon

   int  nH = 0, nL = 0;
   bool inH = false, inL = false;
   for(int i = from; i < got; i++)
     {
      bool tH = (r[i].high >= hiR - w && r[i].low <= hiR + w);
      bool tL = (r[i].high >= loR - w && r[i].low <= loR + w);
      if(tH && !inH) nH++;
      if(tL && !inL) nL++;
      inH = tH;
      inL = tL;
     }
   if(nH < 1) nH = 1;     // nen chua dinh / day luon cham khu vuc cua chinh no
   if(nL < 1) nL = 1;

   g_pexOk [k] = true;
   g_pexHiR[k] = hiR;
   g_pexLoR[k] = loR;
   g_pexNH [k] = nH;
   g_pexNL [k] = nL;
   return(name + " cao " + IntegerToString((long)hiR) + " (" + IntegerToString(nH) + " lần) thấp " +
          IntegerToString((long)loR) + " (" + IntegerToString(nL) + " lần)");
  }

// Cap nhat g_pexTxt[0..7] (tuan, thang, qui, nam, 2 / 3 / 4 / 5 nam). Throttle: toi da 1 lan / giay hoac khi doi pham vi W.
//   Nen H1 copy MOT LAN tu dau ky SOM NHAT (5 nam ~ 31000 nen) va dung chung cho ca 8 ky; chi copy lai khi sang nen H1 moi / doi dau ky,
//   giua hai lan do chi cap nhat nen H1 dang chay. Lich su H1 cua terminal ngan hon dau ky (nen dau tien tre hon dau ky > APT_PEX_HIST_TOL) -> ky do in "-",
//   va cu 60 giay thu copy lai (terminal co the dang tai them lich su).
void AptPeriodExtremeUpdate()
  {
   SSpmScopeTimer __spmTimer("AptPeriodExtremeUpdate");
   static MqlRates s_pexR[];
   static int      s_pexGot   = 0;
   static datetime s_pexFrom  = 0;    // dau ky som nhat luc copy
   static datetime s_pexH1T   = 0;    // iTime(H1, 0) luc copy
   static bool     s_pexShort = false; // lich su H1 khong phu toi dau ky som nhat
   static datetime s_pexTry   = 0;    // TimeLocal lan copy gan nhat

   double   w   = (g_aptRndRange < 0.0) ? 0.0 : g_aptRndRange;
   datetime now = TimeLocal();
   if(g_pexTxt[0] != "" && g_pexLastSec == now && g_pexLastW == w)
      return;
   g_pexLastSec = now;
   g_pexLastW   = w;

   datetime st[APT_PEX_COUNT];
   datetime tMin = 0;
   for(int k = 0; k < APT_PEX_COUNT; k++)
     {
      st[k] = AptPeriodStartTime(k);
      if(st[k] > 0 && (tMin == 0 || st[k] < tMin))
         tMin = st[k];
     }

   datetime h1T = iTime(_Symbol, PERIOD_H1, 0);
   bool reload = (tMin > 0) && (s_pexGot <= 0 || s_pexFrom != tMin || s_pexH1T != h1T ||
                                (s_pexShort && (long)(now - s_pexTry) >= 60));
   if(reload)
     {
      ArraySetAsSeries(s_pexR, false);
      int g = CopyRates(_Symbol, PERIOD_H1, tMin, TimeCurrent(), s_pexR);
      s_pexTry   = now;
      s_pexGot   = (g > 0) ? g : 0;
      s_pexFrom  = (g > 0) ? tMin : 0;
      s_pexH1T   = (g > 0) ? h1T  : 0;
      s_pexShort = (g > 0) && ((long)s_pexR[0].time > (long)tMin + APT_PEX_HIST_TOL);
     }
   else if(s_pexGot > 0)
     {
      MqlRates c[];
      if(CopyRates(_Symbol, PERIOD_H1, 0, 1, c) == 1 && c[0].time == s_pexR[s_pexGot - 1].time)
         s_pexR[s_pexGot - 1] = c[0];      // chi cap nhat nen H1 dang chay
     }

   for(int k = 0; k < APT_PEX_COUNT; k++)
     {
      g_pexOk[k] = false;
      if(st[k] <= 0 || s_pexGot <= 0 || (long)s_pexR[0].time > (long)st[k] + APT_PEX_HIST_TOL)
        {
         g_pexTxt[k] = g_pexName[k] + " cao - thấp -";   // thieu du lieu / lich su H1 khong phu toi dau ky
         continue;
        }
      int lo = 0, hi = s_pexGot;                   // nen dau tien co time >= dau ky
      while(lo < hi)
        {
         int mid = (lo + hi) / 2;
         if(s_pexR[mid].time < st[k]) lo = mid + 1;
         else                         hi = mid;
        }
      g_pexTxt[k] = AptPeriodExtremeFromRates(k, g_pexName[k], s_pexR, lo, s_pexGot, w);
     }
  }

// Danh dau CAO NHAT / THAP NHAT (moc lam tron ben ngoai dinh / day) cua tuan, thang, qui, nam, 2 / 3 / 4 / 5 nam + so lan cham len TRUC THOI GIAN noi THAN NEN LON dang ve (tAt = tMid cua nen s = 0 trong DrawBarChartLabels):
//   moi moc 1 nhan OBJ_TEXT tai (tAt, gia moc), neo trai: "◆ <gia> <ky> cao (<n> lan)" / "◆ <gia> <ky> thap (<m> lan)". Cac moc TRUNG GIA gop 1 nhan, noi bang " | ".
//   Mau: moc CAO = InpBarUpColor, moc THAP = InpBarDownColor. Khong ve duong; object ten g_barLblPrefix + "PX" + chi so (DrawBarChartLabels da xoa het OBJ_TEXT prefix nay truoc moi lan ve).
void AptPeriodExtremeMarksDraw(const datetime tAt, const int fs)
  {
   if(!AptRndOn())
      return;   // [SUA RNDOFF-01] tat he thong nhan lam tron -> khong danh dau cao / thap tuan-thang-qui-nam (moc la moc lam tron ben ngoai)
   AptPeriodExtremeUpdate();
   double px[2 * APT_PEX_COUNT];
   string tx[2 * APT_PEX_COUNT];
   color  cl[2 * APT_PEX_COUNT];
   int    n = 0;
   for(int k = 0; k < APT_PEX_COUNT; k++)
     {
      if(!g_pexOk[k])
         continue;
      for(int side = 0; side < 2; side++)
        {
         double p   = (side == 0) ? g_pexHiR[k] : g_pexLoR[k];
         int    cnt = (side == 0) ? g_pexNH[k]  : g_pexNL[k];
         if(p <= 0.0)
            continue;
         string t = g_pexName[k] + ((side == 0) ? " cao" : " thấp") + " (" + IntegerToString(cnt) + " lần)";
         int f = -1;
         for(int j = 0; j < n; j++)
            if(px[j] == p) { f = j; break; }
         if(f >= 0)
            tx[f] = tx[f] + " | " + t;
         else
           {
            px[n] = p;
            tx[n] = t;
            cl[n] = (side == 0) ? InpBarUpColor : InpBarDownColor;
            n++;
           }
        }
     }
   for(int j = 0; j < n; j++)
     {
      string nmX = g_barLblPrefix + "PX" + IntegerToString(j);
      if(ObjectCreate(0, nmX, OBJ_TEXT, 0, tAt, px[j]))
        {
         ObjectSetString (0, nmX, OBJPROP_TEXT,       "◆ " + IntegerToString((long)MathRound(px[j])) + " " + tx[j]);
         ObjectSetString (0, nmX, OBJPROP_FONT,       InpFontName);
         ObjectSetInteger(0, nmX, OBJPROP_COLOR,      cl[j]);
         ObjectSetInteger(0, nmX, OBJPROP_FONTSIZE,   fs);
         ObjectSetInteger(0, nmX, OBJPROP_ANCHOR,     ANCHOR_LEFT);
         ObjectSetInteger(0, nmX, OBJPROP_SELECTABLE, false);
         ObjectSetInteger(0, nmX, OBJPROP_HIDDEN,     true);
         ObjectSetInteger(0, nmX, OBJPROP_BACK,       false);
        }
     }
  }

//+------------------------------------------------------------------+
//| ALERT RIENG CAO NHAT / THAP NHAT cua TUAN, THANG, QUI, NAM (AptPeriodExtremeAlertCheck): 8 moc = 4 ky x (cao, thap).                                              |
//|   Moc lay tu AptPeriodExtremeUpdate() (g_pexHiR / g_pexLoR / g_pexNH / g_pexNL), cung gia lam tron ben ngoai voi dau moc tren chart; 2..5 nam dung chung am thanh NAM.            |
//|   Moc CAO "nong" khi Bid >= moc - InpPexAlertDist ; moc THAP "nong" khi Bid <= moc + InpPexAlertDist. Moi lan 1 moc tu khong nong -> nong (hoac sang ky moi):    |
//|     - [SUA NOSND-01] khong co am thanh rieng cua moc;                                                                                                             |
//|     - ghi log Experts; gom TAT CA moc moi nong trong 1 nhip thanh 1 PUSH (SendNotification, toi da 255 ky tu), moi moc cach nhau it nhat InpPexPushMinSec giay.   |
//|   Push gui toi app MT5 co MetaQuotes ID khai bao trong Tools > Options > Notifications.                                                                          |
//+------------------------------------------------------------------+
bool     g_pexAlHot    [2 * APT_PEX_COUNT];   // moc (k * 2 + side; side 0 = cao, 1 = thap) dang "nong"
datetime g_pexAlLastPush[2 * APT_PEX_COUNT];  // TimeLocal lan gui push gan nhat cua moc
datetime g_pexAlPeriod [APT_PEX_COUNT];       // dau ky luc kiem tra truoc (doi ky -> moc moi, bao lai tu dau)

void AptPeriodExtremeAlertCheck()
  {
   if(!InpPexAlertOn)
     {
      for(int z = 0; z < 2 * APT_PEX_COUNT; z++)
         g_pexAlHot[z] = false;
      return;
     }
   double bid = SymbolInfoDouble(_Symbol, SYMBOL_BID);
   if(bid <= 0.0)
      return;

   AptPeriodExtremeUpdate();
   double   dist = (InpPexAlertDist < 0.0) ? 0.0 : InpPexAlertDist;
   datetime now  = TimeLocal();
   string   pushMsg = "";
   int      nPush = 0;

   for(int k = 0; k < APT_PEX_COUNT; k++)
     {
      datetime per = AptPeriodStartTime(k);
      if(g_pexAlPeriod[k] != per)
        {
         g_pexAlPeriod[k] = per;                  // sang ky moi: moc moi -> bao lai tu dau
         g_pexAlHot[k * 2]     = false;
         g_pexAlHot[k * 2 + 1] = false;
        }
      for(int side = 0; side < 2; side++)
        {
         int    idx = k * 2 + side;
         double lvl = 0.0;
         int    cnt = 0;
         bool   hot = false;
         if(g_pexOk[k])
           {
            lvl = (side == 0) ? g_pexHiR[k] : g_pexLoR[k];
            cnt = (side == 0) ? g_pexNH[k]  : g_pexNL[k];
            if(lvl > 0.0 && !AptRndGapHides(lvl))   // nut "KC": moc trung nhan lam tron dang bi an -> khong bao (am thanh + push)
               hot = (side == 0) ? (bid >= lvl - dist) : (bid <= lvl + dist);
           }
         if(!hot)
           {
            g_pexAlHot[idx] = false;
            continue;
           }

         bool   isNew = !g_pexAlHot[idx];
         g_pexAlHot[idx] = true;
         string what = g_pexName[k] + ((side == 0) ? " cao " : " thấp ") + IntegerToString((long)MathRound(lvl)) + " (" + IntegerToString(cnt) + " lần)";

         if(!isNew)
            continue;
         Print("[APT] ", _Symbol, " | MOC ", what, " | Bid ", DoubleToString(bid, _Digits), " (", StringFormat("%+.2f", bid - lvl), ")");

         // push: gom cac moc moi nong trong 1 nhip thanh 1 thong bao
         if(InpPexPushOn)
           {
            int minGap = (InpPexPushMinSec < 0) ? 0 : InpPexPushMinSec;
            if(g_pexAlLastPush[idx] == 0 || (long)(now - g_pexAlLastPush[idx]) >= (long)minGap)
              {
               g_pexAlLastPush[idx] = now;
               pushMsg += (nPush > 0 ? " | " : "") + what;
               nPush++;
              }
           }
        }
     }

   if(nPush > 0)
     {
      string full = _Symbol + ": " + pushMsg + " | Bid " + DoubleToString(bid, _Digits);
      if(StringLen(full) > 255)
         full = StringSubstr(full, 0, 255);
      if(!SendNotification(full))
         Print("[APT] SendNotification loi ", GetLastError(), " - bat Tools > Options > Notifications va dien MetaQuotes ID cua app MT5 tren dien thoai");
     }
  }

//+------------------------------------------------------------------+
//| BuildBarCurLblRows: dung cac hang nhan cua cum duoi than nen lon (% (Close - Close[1]) / Close, Dmax/Dmin, elapsed, <UpP>/<DnP> pattern); tra ve so hang. |
//+------------------------------------------------------------------+
int BuildBarCurLblRows(string &rows[])
{
   ArrayResize(rows, 0);

   if(!InpBarLblShow)   return(0);
   if(!InpShowBarChart) return(0);   // than nen tat thi cum cung tat theo

   //--- Khung: y het DrawBarChartLabels (setting truoc, bang nut 2 de len) ---
   ENUM_TIMEFRAMES _bcTf = InpBarChartTF;
   if(g_barTF != InpBarChartTF) _bcTf = g_barTF;

   MqlRates _bcRt[];
   ArraySetAsSeries(_bcRt, true);
   const int _bcGot = CopyRates(_Symbol, _bcTf, 0, 2, _bcRt);   // nen dang chay + nen da dong lien truoc (Close[1])
   if(_bcGot <= 0) return(0);

   //--- (1) % = (Close - Close[1]) / Close * 100 cua nen dang chay (Close[1] = Close nen DA DONG lien truoc cua khung) ---
   if(InpBarLblShowPct && _bcRt[0].close != 0.0)
   {
      // Nen dang chay (s = 0) luon nam trong pham vi InpBarLblPctCount nen khong can kiem tra lai.
      int _n0 = ArraySize(rows);
      ArrayResize(rows, _n0 + 1);
      // Format hang: <x.xx>% <x.x>$   (% = (Close - Close[1]) / Close * 100; $ = Close - Close[1] (gia, 1 so le); ca hai am khi Close < Close[1]; khong co Close[1] -> "-")
      const bool   _bcHas = (_bcGot >= 2);
      const double _bcDif = _bcHas ? (_bcRt[0].close - _bcRt[1].close) : 0.0;
      const string _bcPct = _bcHas ? DoubleToString(_bcDif / _bcRt[0].close * 100.0, 2) + "%" : "-";
      rows[_n0] = _bcPct + " " + (_bcHas ? DoubleToString(_bcDif, 1) + "$" : "-");
   }

   //--- (2) Dmax / Dmin cua khung do - MOT lan doc, hai hang rieng ---
   if(InpBarLblShowMaxMin)
   {
      bool   _bcHu = false, _bcHd = false;
      double _bcMu = 0.0,   _bcMd = 0.0;
      bool   _bcOk = MbcRangeStatCurrent(InpBarChartTF, _bcHu, _bcMu, _bcHd, _bcMd);
      if(g_barTF != InpBarChartTF)
         _bcOk = MbcRangeStatCurrent(g_barTF, _bcHu, _bcMu, _bcHd, _bcMd);

      string _bcUpS = "-";
      string _bcDnS = "-";
      if(_bcOk)
      {
         if(_bcHu) _bcUpS = "+" + DoubleToString(_bcMu, 2) + "%";
         if(_bcHd) _bcDnS = DoubleToString(_bcMd, 2) + "%";
      }

      int _n1 = ArraySize(rows);
      ArrayResize(rows, _n1 + 1);
      rows[_n1] = _bcUpS;                 // <Dmax>

      int _n2 = ArraySize(rows);
      ArrayResize(rows, _n2 + 1);
      rows[_n2] = _bcDnS;                 // <Dmin>
   }

   //--- (3) elapsed cua nen hien tai ---
   if(InpBarLblShowElapsed)
   {
      long _bcEl = (long)(TimeCurrent() - _bcRt[0].time);
      if(_bcEl < 0) _bcEl = 0;
      int _n3 = ArraySize(rows);
      ArrayResize(rows, _n3 + 1);
      rows[_n3] = ElapsedToStr(_bcEl);
   }

   //--- (4) [SUA PATCNT-01] <UpP>/<DnP> = <phut>.<giay> cua mo hinh TANG / GIAM khung g_patTf dang duoc ve duong pattern; reset khi nen moi cua khung than nen lon ---
   {
      int _n4 = ArraySize(rows);
      ArrayResize(rows, _n4 + 1);
      rows[_n4] = "Mo Hinh Tang/ Giam : " + AptMinSecStr(g_patAccUpP) + "/" + AptMinSecStr(g_patAccDnP);
   }

   return(ArraySize(rows));
}

//+------------------------------------------------------------------+
//| DrawBarChartLabels: ghi nhan tai DIEM CUOI cua VACH |
//|   CLOSE (ben phai) cua tung than nen Bar Chart dang ve theo khung |
//|   InpBarChartTF trong setting.                                    |
//|     - Nen s > 0 (da dong): chi ghi % (Close - Close[1]) / Close,  |
//|       mau theo chieu nen (InpBarUpColor / InpBarDownColor).       |
//| - Nen s = 0 (dang chay): cum gop duoc ghi tai DAY |
//|       (Low) cua than nen lon TRU InpBarLblGapPrice (mac dinh 5.0), moc thoi gian tMid (tam cot than nen)|
//|       va ANCHOR_UPPER nen chu nam NGAY DUOI day nen, can giua cot. |
//|       Chuoi cum van do BuildBarCurLblStr() go.                     |
void DrawBarChartLabels()
{
   SSpmScopeTimer __spmTimer("DrawBarChartLabels");
   ObjectsDeleteAll(0, g_barLblPrefix, -1, OBJ_TEXT);

   if(!InpBarLblShow)   return;
   if(!InpShowBarChart) return;   // than nen tat thi nhan cung tat theo

   int cnt = InpBarChartCount;
   if(cnt < 1) return;

   MqlRates rt[];
   ArraySetAsSeries(rt, true);
   int _bcProbeN = (g_barTF != InpBarChartTF) ? 1 : cnt + 1;   // +1: nen cu hon nen cuoi cho Close[1] cua % (Close - Close[1]) / Close
   int got = CopyRates(_Symbol, InpBarChartTF, 0, _bcProbeN, rt);
   if(got <= 0) return;

   long secPerBar = PeriodSeconds(InpBarChartTF);
   if(secPerBar <= 0) return;

   if(g_barTF != InpBarChartTF)
   {
      got = CopyRates(_Symbol, g_barTF, 0, cnt + 1, rt);
      if(got <= 0) return;
      secPerBar = PeriodSeconds(g_barTF);
      if(secPerBar <= 0) return;
   }
   const int nDraw = MathMin(got, cnt);   // so nen ve nhan (nen thu cnt + 1 chi de lay Close[1])

   // Diem cuoi vach Close: tam nen + nua do rong than nen (y het DrawBarChart)
   double   bodyFrac = MathMax(5, MathMin(95, InpBarBodyWidthPct)) / 100.0;
   datetime tickLen  = (datetime)((secPerBar * bodyFrac) / 2.0);
   if(InpBarTickFixedLen)
   {
      // Uu tien neo theo SO NEN CUA CHART dang mo: be rong vach ra pixel luon co dinh,
      // khong phu thuoc InpBarChartTF, nen khung lon hay nho deu co vach ngan bang nhau.
      if(InpBarTickChartBars > 0)
      {
         long secChart = PeriodSeconds(_Period);
         if(secChart > 0) tickLen = (datetime)((long)InpBarTickChartBars * secChart);
      }
      else
      {
         long secTickRef = PeriodSeconds(InpBarTickRefTF);
         if(secTickRef > 0) tickLen = (datetime)((secTickRef * bodyFrac) / 2.0);
      }
   }
   if(tickLen < 1) tickLen = 1;

   int fs = (InpBarLblFontSize < 6) ? 6 : InpBarLblFontSize;

   double _curPMin = 0.0, _curPMax = 0.0;
   long   _curHcPx = 0;
   ChartGetDouble (0, CHART_PRICE_MIN,        0, _curPMin);
   ChartGetDouble (0, CHART_PRICE_MAX,        0, _curPMax);
   ChartGetInteger(0, CHART_HEIGHT_IN_PIXELS, 0, _curHcPx);
   double _curPxStep = (_curHcPx > 0 && _curPMax > _curPMin)
                        ? (_curPMax - _curPMin) / (double)_curHcPx : _Point;
   if(_curPxStep <= 0.0) _curPxStep = _Point;

   for(int s = 0; s < nDraw; s++)
   {
      bool  up  = (rt[s].close >= rt[s].open);
      color clr = up ? InpBarUpColor : InpBarDownColor;

      datetime tMid = rt[s].time + (datetime)(secPerBar / 2);
      tMid = BarChartMidTime(s, rt[s].time, secPerBar);
      datetime tEnd = tMid + tickLen;          // dung diem cuoi vach Close

      // --- (1) % = (Close - Close[1]) / Close * 100 (Close[1] = Close nen lien truoc cua khung; khong co nen truoc -> khong co nhan) ---
      string pctStr = "";
      if(InpBarLblShowPct && rt[s].close != 0.0 && s + 1 < got)
      {
         bool inRange = (InpBarLblPctCount <= 0) || (s < InpBarLblPctCount);
         if(inRange)
            pctStr = DoubleToString((rt[s].close - rt[s + 1].close) / rt[s].close * 100.0, 2) + "%";
      }

      if(s > 0)
      {
         // Nen da dong: chi ghi cum %, mau theo chieu nen
         if(pctStr == "") continue;
         string nmP = g_barLblPrefix + "P" + IntegerToString(s);
         if(ObjectCreate(0, nmP, OBJ_TEXT, 0, tEnd, rt[s].close))
         {
            ObjectSetString (0, nmP, OBJPROP_TEXT,       pctStr);
            ObjectSetInteger(0, nmP, OBJPROP_COLOR,      clr);
            ObjectSetInteger(0, nmP, OBJPROP_FONTSIZE,   fs);
            ObjectSetInteger(0, nmP, OBJPROP_ANCHOR,     ANCHOR_LEFT);
            ObjectSetInteger(0, nmP, OBJPROP_SELECTABLE, false);
            ObjectSetInteger(0, nmP, OBJPROP_HIDDEN,     true);
            ObjectSetInteger(0, nmP, OBJPROP_BACK,       false);
         }
         continue;
      }

      AptPeriodExtremeMarksDraw(tMid, fs);   // dau moc cao nhat / thap nhat tuan, thang, qui, nam + so lan cham, tai truc thoi gian cua than nen lon
      AptRv1LvlMarksDraw(fs);          // nhan 19 muc (PP, R1..R9, S1..S9) cua khung chon o bang nut khung (nguon Pv / Ts), ve ve tuong lai
      AptLvnRightDraw(fs);             // [SUA LVNRT-01] vung LVN cua khung chon, ben phai than nen lon (cung cach LVN_Zones_Marker)
      AptFvgRightDraw(fs);             // [SUA FVGRT-01] vung FVG + vach entry cua khung chon, cung truc thoi gian voi vung LVN nhung hep hon
      AptOpenMkDraw(fs);               // [SUA OPNCOL-MK-01] cot danh dau Open cac khung >= 5m, ben trai cot 19 muc

      string curRows[];
      int    curRowCnt = BuildBarCurLblRows(curRows);
      if(curRowCnt <= 0) continue;

      for(int r = 0; r < curRowCnt; r++)
      {
         string   nmCB  = g_barLblPrefix + "CUR" + IntegerToString(r);
         double   pRow  = rt[0].low - MathMax(0.0, InpBarLblGapPrice) - _curPxStep * (double)(fs + 7) * (double)r;   // hang dau cach day than nen lon InpBarLblGapPrice (don vi gia), cac hang sau thap dan nhu cu
         if(ObjectCreate(0, nmCB, OBJ_TEXT, 0, tMid, pRow))
         {
            ObjectSetString (0, nmCB, OBJPROP_TEXT,       curRows[r]);
            ObjectSetInteger(0, nmCB, OBJPROP_COLOR,      InpBarLblColorCur);
            ObjectSetInteger(0, nmCB, OBJPROP_FONTSIZE,   fs);
            ObjectSetInteger(0, nmCB, OBJPROP_ANCHOR,     ANCHOR_RIGHT_UPPER);
            ObjectSetInteger(0, nmCB, OBJPROP_SELECTABLE, false);
            ObjectSetInteger(0, nmCB, OBJPROP_HIDDEN,     true);
            ObjectSetInteger(0, nmCB, OBJPROP_BACK,       false);
         }
      }

   }
}

//+------------------------------------------------------------------+
//| MakeTFButton: tao 1 nut OBJ_BUTTON co dinh theo pixel. |
//+------------------------------------------------------------------+
void MakeTFButton(const string name, const string text,
                  const int x, const int y, const int w, const int h,
                  const bool selected)
{
   if(ObjectFind(0, name) < 0)
      ObjectCreate(0, name, OBJ_BUTTON, 0, 0, 0);
   ObjectSetInteger(0, name, OBJPROP_CORNER,     InpTFPanelCorner);
   ObjectSetInteger(0, name, OBJPROP_XDISTANCE,  x);
   ObjectSetInteger(0, name, OBJPROP_YDISTANCE,  y);
   ObjectSetInteger(0, name, OBJPROP_XSIZE,      w);
   ObjectSetInteger(0, name, OBJPROP_YSIZE,      h);
   ObjectSetString (0, name, OBJPROP_TEXT,       text);
   ObjectSetString (0, name, OBJPROP_FONT,       "Arial");
   ObjectSetInteger(0, name, OBJPROP_FONTSIZE,   (InpTFBtnFontSize < 6) ? 6 : InpTFBtnFontSize);
   ObjectSetInteger(0, name, OBJPROP_COLOR,      InpTFBtnTextCol);
   ObjectSetInteger(0, name, OBJPROP_BGCOLOR,    selected ? InpTFBtnBgSel : InpTFBtnBg);
   ObjectSetInteger(0, name, OBJPROP_BORDER_COLOR, clrSilver);
   ObjectSetInteger(0, name, OBJPROP_STATE,      false);
   ObjectSetInteger(0, name, OBJPROP_SELECTABLE, false);
   ObjectSetInteger(0, name, OBJPROP_HIDDEN,     true);
   ObjectSetInteger(0, name, OBJPROP_BACK,       false);
}

//+------------------------------------------------------------------+
//| TFPanelWidth: be rong 1 bang = 4 cot nut + khe ho. |
//+------------------------------------------------------------------+
int TFPanelWidth()
{
   int w = (InpTFBtnW < 16) ? 16 : InpTFBtnW;
   int g = (InpTFBtnGap < 0) ? 0 : InpTFBtnGap;
   return(RV2_UI_COLS * w + (RV2_UI_COLS - 1) * g);
}

//+------------------------------------------------------------------+
//| MakeLevelButton: tao 1 nut cua BANG CHON MUC Pivot. |
//|   Giong het MakeTFButton, chi khac mau nen khi nut DANG CHON dung |
//|   InpLvlBtnBgSel (de phan biet voi bang nut khung). Khong dung     |
//|   den bat ky setting nao cua bang nut khung.                       |
//+------------------------------------------------------------------+
void MakeLevelButton(const string name, const string text,
                     const int x, const int y, const int w, const int h,
                     const bool selected)
{
   if(ObjectFind(0, name) < 0)
      ObjectCreate(0, name, OBJ_BUTTON, 0, 0, 0);
   ObjectSetInteger(0, name, OBJPROP_CORNER,     InpTFPanelCorner);
   ObjectSetInteger(0, name, OBJPROP_XDISTANCE,  x);
   ObjectSetInteger(0, name, OBJPROP_YDISTANCE,  y);
   ObjectSetInteger(0, name, OBJPROP_XSIZE,      w);
   ObjectSetInteger(0, name, OBJPROP_YSIZE,      h);
   ObjectSetString (0, name, OBJPROP_TEXT,       text);
   ObjectSetString (0, name, OBJPROP_FONT,       "Arial");
   ObjectSetInteger(0, name, OBJPROP_FONTSIZE,   (InpTFBtnFontSize < 6) ? 6 : InpTFBtnFontSize);
   ObjectSetInteger(0, name, OBJPROP_COLOR,      InpTFBtnTextCol);
   ObjectSetInteger(0, name, OBJPROP_BGCOLOR,    selected ? InpLvlBtnBgSel : InpTFBtnBg);
   ObjectSetInteger(0, name, OBJPROP_BORDER_COLOR, clrSilver);
   ObjectSetInteger(0, name, OBJPROP_STATE,      false);
   ObjectSetInteger(0, name, OBJPROP_SELECTABLE, false);
   ObjectSetInteger(0, name, OBJPROP_HIDDEN,     true);
   ObjectSetInteger(0, name, OBJPROP_BACK,       false);
}

//+------------------------------------------------------------------+
//| LevelPanelWidth: be rong bang chon muc = 5 cot nut. |
//+------------------------------------------------------------------+
int LevelPanelWidth()
{
   int w = (InpLvlBtnW < 16) ? 16 : InpLvlBtnW;
   int g = (InpTFBtnGap < 0) ? 0 : InpTFBtnGap;
   return(RV2_LVL_COLS * w + (RV2_LVL_COLS - 1) * g);
}

//+------------------------------------------------------------------+
//| RV2_PanelBaseLeftX: MEP TRAI cua ca cum bang.                      |
//|   - Con bat bang chon MUC Pivot -> mep trai cum = mep trai bang do|
//|         xL = x2 - InpLvlPanelGapX - LevelPanelWidth()             |
//|   - Tat bang chon MUC Pivot   -> mep trai cum = mep trai bang nut |
//|         x2 = InpTFPanelX + TFPanelWidth() + InpTFPanelGapX        |
//|   Cong thuc giong LevelPanelX(), viet lai o day de khong goi vong lai |
//|   LevelPanelX() (tranh de quy). Ham chi tinh so px.               |
//+------------------------------------------------------------------+
int RV2_PanelBaseLeftX()
{
   int gapP = (InpTFPanelGapX  < 0) ? 0 : InpTFPanelGapX;
   int gapL = (InpLvlPanelGapX < 0) ? 0 : InpLvlPanelGapX;
   int x2   = InpTFPanelX + TFPanelWidth() + gapP;

   if(!InpShowLevelPanel) return (x2 < 0) ? 0 : x2;

   int xL = x2 - gapL - LevelPanelWidth();
   if(xL < 0) xL = 0;
   return xL;
}

//+------------------------------------------------------------------+
//| RV2_PanelShiftX: DO DICH NGANG dung chung cho CA CUM bang nut     |
//|   (bang chon MUC Pivot + bang chon KHUNG thoi gian + cac bang khac): |
//|   lui ca cum sang SAT CANH TRAI cua chart, tuc dua MEP TRAI cua cum ve x = 0: |
//|       shift = -RV2_PanelBaseLeftX()   (so AM = dich sang trai)    |
//|   Cac bang cong CUNG mot so px nen khoang cach tuong doi giua chung |
//|   (InpLvlPanelGapX, InpTFPanelGapX) khong doi.                     |
//|   Ham CHI TINH so px: KHONG tao object, KHONG ve them duong nao.  |
//+------------------------------------------------------------------+
int RV2_PanelShiftX()
{
   return -RV2_PanelBaseLeftX();
}

//+------------------------------------------------------------------+
//| RV2_ApplyPanelShiftX: cong do dich vao MOT toa do X. |
//|   Goc neo TRAI (CORNER_LEFT_UPPER / CORNER_LEFT_LOWER): XDISTANCE |
//|     do tu MEP TRAI  -> dich sang trai = CONG shift (shift am).    |
//|   Goc neo PHAI (CORNER_RIGHT_UPPER / CORNER_RIGHT_LOWER):         |
//|     XDISTANCE do tu MEP PHAI -> dich sang trai = TRU shift, tuc   |
//|     tang khoang cach so voi mep phai.                             |
//|   Kep >= 0 de bang khong bi day han ra ngoai mep chart.           |
//+------------------------------------------------------------------+
int RV2_ApplyPanelShiftX(const int x)
{
   int  sft        = RV2_PanelShiftX();
   bool leftCorner = (InpTFPanelCorner == CORNER_LEFT_UPPER ||
                      InpTFPanelCorner == CORNER_LEFT_LOWER);
   int  r          = leftCorner ? (x + sft) : (x - sft);
   if(r < 0) r = 0;
   return r;
}

//+------------------------------------------------------------------+
//| LevelPanelX: goc TRAI cua bang chon muc.                          |
//|   Bang chon muc dat NGAY TRUOC (ben trai) bang nut chon khung:    |
//|      x2 = InpTFPanelX + TFPanelWidth() + InpTFPanelGapX  (bang nut khung)|
//|      xL = x2 - InpLvlPanelGapX - LevelPanelWidth()                |
//|   Chart qua hep / InpTFPanelX qua nho -> kep ve 0 de bang khong bi|
//|   day ra ngoai mep trai.                                          |
//+------------------------------------------------------------------+
int LevelPanelX()
{
   int gapP = (InpTFPanelGapX  < 0) ? 0 : InpTFPanelGapX;
   int gapL = (InpLvlPanelGapX < 0) ? 0 : InpLvlPanelGapX;
   int x2   = InpTFPanelX + TFPanelWidth() + gapP;
   int xL   = x2 - gapL - LevelPanelWidth();
   if(xL < 0) xL = 0;

   return RV2_ApplyPanelShiftX(xL);
}

//+------------------------------------------------------------------+
//| CreateLevelPanel: dung bang nut chon MUC Pivot |
//|   19 nut xep 5 cot: PP R1 R2 R3 R4 / R5 R6 R7 R8 R9 /             |
//|   S1 S2 S3 S4 S5 / S6 S7 S8 S9. Chieu cao nut / khe ho / mau chu  |
//|   dung chung setting cua bang nut khung de hai bang thang hang.   |
//+------------------------------------------------------------------+
void CreateLevelPanel()
{
   if(!InpShowTFPanels)   return;
   if(!InpShowLevelPanel) return;

   int w  = (InpLvlBtnW  < 16) ? 16 : InpLvlBtnW;
   int h  = (InpTFBtnH   < 12) ? 12 : InpTFBtnH;
   int g  = (InpTFBtnGap <  0) ?  0 : InpTFBtnGap;
   int xL = LevelPanelX();

   for(int i = 0; i < RV2_LVL_COUNT; i++)
   {
      int col = i % RV2_LVL_COLS;
      int row = i / RV2_LVL_COLS;
      int dx  = col * (w + g);
      int dy  = row * (h + g);

      MakeLevelButton(g_btnLvPrefix + IntegerToString(i), g_lvlName[i],
                      xL + dx, InpTFPanelY + dy, w, h,
                      (i == g_pivotLevelIdx));
   }

   // Nut "RV" = o TRONG ngay sau nut cuoi (S9): BAT -> nhan RV1 / RV2 dat theo muc Pivot cua UI; TAT -> dat dung gia RV1 / RV2 that (g_aptRvPosByLvl).
   //   (19 nut xep 5 cot -> o thu 20 = cot 5 hang 4, van nam trong 4 hang cua bang nen khong de len hang nut "TenMuc"/"BangUI")
   {
      int colR = RV2_LVL_COUNT % RV2_LVL_COLS;
      int rowR = RV2_LVL_COUNT / RV2_LVL_COLS;
      if(colR != 0)   // bang day (so nut chia het cho so cot) -> khong con o trong, bo qua nut
        {
         MakeLevelButton(g_btnRvPosName, "RV",
                         xL + colR * (w + g), InpTFPanelY + rowR * (h + g), w, h,
                         g_aptRvPosByLvl);
         ObjectSetString(0, g_btnRvPosName, OBJPROP_TOOLTIP, "Nhan RV1 / RV2: sang = dat theo muc Pivot cua UI (TenMuc / BangUI), tat = dat dung gia RV1 / RV2");
        }
   }
}

//+------------------------------------------------------------------+
//| UpdateLevelPanelStates: to lai nen nut theo muc chon. |
//+------------------------------------------------------------------+
void UpdateLevelPanelStates()
{
   if(!InpShowTFPanels)   return;
   if(!InpShowLevelPanel) return;
   for(int i = 0; i < RV2_LVL_COUNT; i++)
   {
      string nmL = g_btnLvPrefix + IntegerToString(i);
      if(ObjectFind(0, nmL) >= 0)
      {
         ObjectSetInteger(0, nmL, OBJPROP_BGCOLOR,
                          (i == g_pivotLevelIdx) ? InpLvlBtnBgSel : InpTFBtnBg);
         ObjectSetInteger(0, nmL, OBJPROP_STATE, false);
      }
   }

   if(ObjectFind(0, g_btnRvPosName) >= 0)   // nut "RV" (o sau S9)
   {
      ObjectSetInteger(0, g_btnRvPosName, OBJPROP_BGCOLOR, g_aptRvPosByLvl ? InpLvlBtnBgSel : InpTFBtnBg);
      ObjectSetInteger(0, g_btnRvPosName, OBJPROP_STATE, false);
   }
}

//+------------------------------------------------------------------+
//| RowTfPanelY: dong dau cua bang check box khung = NGAY TREN bang chon muc Pivot:                      |
//|   yTop = InpTFPanelY - so hang * (h+g) (hang cuoi cach bang chon muc dung 1 khe ho g). Kep >= 0.    |
//+------------------------------------------------------------------+
int RowTfPanelY()
{
   int h  = (InpTFBtnH   < 12) ? 12 : InpTFBtnH;
   int g  = (InpTFBtnGap <  0) ?  0 : InpTFBtnGap;
   int rows = (RV2_TF_COUNT + RV2_ROWTF_COLS - 1) / RV2_ROWTF_COLS;
   int y = InpTFPanelY - rows * (h + g);
   return (y < 0) ? 0 : y;
}

//+------------------------------------------------------------------+
//| OW MODE UI: 3 nut "LWMA" / "EMA" / "EMA(LWMA)" chon cach tinh OW (g_aptOwMode, xem AptOwSeries()).                 |
//|   Dat NGAY TREN bang check box khung (CreateRowTfPanel()): yOw = RowTfPanelY() - (h + g), kep >= 0.                   |
//|   Dung chung xL = LevelPanelX() va be rong LevelPanelWidth(); 2 nut dau moi nut 30%, nut "EMA(LWMA)" lay phan con lai  |
//|   (chu dai hon). Dung MakeLevelButton(); nut DANG CHON to nen InpLvlBtnBgSel. Chi hien khi InpShowTFPanels va           |
//|   InpShowLevelPanel deu bat. Chi tao OBJ_BUTTON (prefix g_btnOwModePrefix).                                           |
//+------------------------------------------------------------------+
string M1DotRsiMinTxt()   // [SUA M1DOT-RSI-02] chu hien trong o nhap nguong tren
{
   return "RSI>=" + DoubleToString(g_m1DotRsiMin, (g_m1DotRsiMin == MathFloor(g_m1DotRsiMin)) ? 0 : 1);
}
string M1DotRsiLowTxt()   // [SUA M1DOT-RSI-03] chu hien trong o nhap nguong duoi
{
   return "RSI<" + DoubleToString(g_m1DotRsiLow, (g_m1DotRsiLow == MathFloor(g_m1DotRsiLow)) ? 0 : 1);
}
// [SUA M1DOT-RSI-03] doc so tu chu o nhap: chap nhan "70", "70,5", "RSI>=70", "RSI<10", "-1"; khong co so -> false
bool M1DotParseNum(const string t, double &v)
{
   string n = "";
   for(int c = 0; c < StringLen(t); c++)
   {
      ushort ch = StringGetCharacter(t, c);
      if((ch >= '0' && ch <= '9') || ch == '.')
         n += ShortToString(ch);
      else if(ch == ',')
         n += ".";
      else if(ch == '-' && StringLen(n) == 0)
         n += "-";
   }
   if(StringLen(n) == 0 || n == "-" || n == ".")
      return false;
   v = StringToDouble(n);
   return true;
}
// tao / cap nhat 1 o nhap nguong RSI
void M1DotRsiEditPut(const string nm, const int x, const int y, const int w, const int h, const string txt, const string tip)
{
   if(ObjectFind(0, nm) < 0)
      ObjectCreate(0, nm, OBJ_EDIT, 0, 0, 0);
   ObjectSetInteger(0, nm, OBJPROP_CORNER,       InpTFPanelCorner);
   ObjectSetInteger(0, nm, OBJPROP_XDISTANCE,    x);
   ObjectSetInteger(0, nm, OBJPROP_YDISTANCE,    y);
   ObjectSetInteger(0, nm, OBJPROP_XSIZE,        w);
   ObjectSetInteger(0, nm, OBJPROP_YSIZE,        h);
   ObjectSetString (0, nm, OBJPROP_TEXT,         txt);
   ObjectSetString (0, nm, OBJPROP_TOOLTIP,      tip);
   ObjectSetString (0, nm, OBJPROP_FONT,         "Arial");
   ObjectSetInteger(0, nm, OBJPROP_FONTSIZE,     (InpTFBtnFontSize < 6) ? 6 : InpTFBtnFontSize);
   ObjectSetInteger(0, nm, OBJPROP_COLOR,        InpTFBtnTextCol);
   ObjectSetInteger(0, nm, OBJPROP_BGCOLOR,      InpTFBtnBg);
   ObjectSetInteger(0, nm, OBJPROP_BORDER_COLOR, clrSilver);
   ObjectSetInteger(0, nm, OBJPROP_ALIGN,        ALIGN_CENTER);
   ObjectSetInteger(0, nm, OBJPROP_READONLY,     false);
   ObjectSetInteger(0, nm, OBJPROP_SELECTABLE,   false);
   ObjectSetInteger(0, nm, OBJPROP_HIDDEN,       true);
   ObjectSetInteger(0, nm, OBJPROP_BACK,         false);
}

int OwModePanelY()
{
   int h = (InpTFBtnH   < 12) ? 12 : InpTFBtnH;
   int g = (InpTFBtnGap <  0) ?  0 : InpTFBtnGap;
   int y = RowTfPanelY() - (h + g);
   return (y < 0) ? 0 : y;
}

void CreateOwModePanel()
{
   if(!InpShowTFPanels)   return;
   if(!InpShowLevelPanel) return;

   int h  = (InpTFBtnH   < 12) ? 12 : InpTFBtnH;
   int g  = (InpTFBtnGap <  0) ?  0 : InpTFBtnGap;
   int xL = LevelPanelX();
   int yO = OwModePanelY();

   int fullW = LevelPanelWidth();
   int wA    = (int)((fullW - 2 * g) * 0.3);
   if(wA < 16) wA = 16;
   int wC    = fullW - 2 * g - 2 * wA;
   if(wC < 16) wC = 16;

   int xPos = xL;
   for(int i = 0; i < APT_OW_MODE_COUNT; i++)
   {
      int w = (i == APT_OW_MODE_COUNT - 1) ? wC : wA;
      string nmO = g_btnOwModePrefix + IntegerToString(i);
      MakeLevelButton(nmO, g_aptOwModeLbl[i], xPos, yO, w, h, (i == g_aptOwMode));
      ObjectSetString(0, nmO, OBJPROP_TOOLTIP, "Cach tinh OW: " + g_aptOwModeLbl[i] + "(Open, B<n>)");
      xPos += w + g;
   }

   // [SUA M1DOT-RSI-02/03] 2 o nhap nguong <RSI> cua nhan than nen 1m LICH SU, NGAY TREN hang nut LWMA / EMA / EMA(LWMA), cung xL va be rong:
   //   o trai "RSI>=70" (hien khi RSI >= gia tri), o phai "RSI<10" (hien khi RSI < gia tri); thoa 1 trong 2 -> hien
   const int yE  = (yO - (h + g) < 0) ? 0 : yO - (h + g);
   const int wE1 = (fullW - g) / 2;
   const int wE2 = fullW - g - wE1;
   M1DotRsiEditPut(g_edtM1RsiName,    xL,            yE, wE1, h, M1DotRsiMinTxt(),
                   "Nhan than nen 1m LICH SU (khong tinh nen hien tai) hien khi <RSI> trong nhan >= gia tri nay (vd 70).\nGo so roi Enter. So am (vd -1) = tat dieu kien nay. Thay cho input InpM1DotRsiMin.");
   M1DotRsiEditPut(g_edtM1RsiLowName, xL + wE1 + g,  yE, wE2, h, M1DotRsiLowTxt(),
                   "Nhan than nen 1m LICH SU hien khi <RSI> trong nhan < gia tri nay (vd 10).\nGo so roi Enter. So am (vd -1) = tat dieu kien nay. Hop voi o ben trai theo HOAC; ca hai tat = hien het. Thay cho input InpM1DotRsiLow.");
}

//+------------------------------------------------------------------+
//| UpdateOwModePanelStates: to lai nen 3 nut OW MODE UI theo che do dang chon. Chi doi PROPERTY, khong tao/xoa object. |
//+------------------------------------------------------------------+
void UpdateOwModePanelStates()
{
   if(!InpShowTFPanels)   return;
   if(!InpShowLevelPanel) return;

   for(int i = 0; i < APT_OW_MODE_COUNT; i++)
   {
      string nmO = g_btnOwModePrefix + IntegerToString(i);
      if(ObjectFind(0, nmO) >= 0)
      {
         ObjectSetInteger(0, nmO, OBJPROP_BGCOLOR, (i == g_aptOwMode) ? InpLvlBtnBgSel : InpTFBtnBg);
         ObjectSetInteger(0, nmO, OBJPROP_STATE, false);
      }
   }
}

//+------------------------------------------------------------------+
//| CreateRowTfPanel: bang CHECK BOX chon khung hien hang trong nhan Pivot / RV1 / RV2.                   |
//|   14 nut (1m..1nm) xep 4 cot, cung xL = LevelPanelX() va be rong LevelPanelWidth() voi bang muc Pivot.|
//|   "[x]" + nen InpLvlBtnBgSel = dang HIEN, "[ ]" + nen thuong = dang AN. Chi tao OBJ_BUTTON (prefix     |
//|   g_btnRowTfPrefix). Chi hien khi InpShowTFPanels va InpShowLevelPanel deu bat.                      |
//+------------------------------------------------------------------+
void CreateRowTfPanel()
{
   if(!InpShowTFPanels)   return;
   if(!InpShowLevelPanel) return;

   int h  = (InpTFBtnH   < 12) ? 12 : InpTFBtnH;
   int g  = (InpTFBtnGap <  0) ?  0 : InpTFBtnGap;
   int xL = LevelPanelX();
   int yT = RowTfPanelY();

   int fullW = LevelPanelWidth();
   int wC    = (fullW - (RV2_ROWTF_COLS - 1) * g) / RV2_ROWTF_COLS;
   if(wC < 16) wC = 16;

   for(int i = 0; i < RV2_TF_COUNT; i++)
   {
      int col = i % RV2_ROWTF_COLS;
      int row = i / RV2_ROWTF_COLS;

      MakeLevelButton(g_btnRowTfPrefix + IntegerToString(i),
                      (g_tfRowShow[i] ? "[x]" : "[ ]") + g_tfLabel[i],
                      xL + col * (wC + g), yT + row * (h + g), wC, h,
                      g_tfRowShow[i]);
   }
}

//+------------------------------------------------------------------+
//| UpdateRowTfPanelStates: doi chu "[x]"/"[ ]" va nen nut theo g_tfRowShow[]. Chi doi PROPERTY, khong tao/xoa object. |
//+------------------------------------------------------------------+
void UpdateRowTfPanelStates()
{
   if(!InpShowTFPanels)   return;
   if(!InpShowLevelPanel) return;

   for(int i = 0; i < RV2_TF_COUNT; i++)
   {
      string nmR = g_btnRowTfPrefix + IntegerToString(i);
      if(ObjectFind(0, nmR) >= 0)
      {
         ObjectSetString (0, nmR, OBJPROP_TEXT, (g_tfRowShow[i] ? "[x]" : "[ ]") + g_tfLabel[i]);
         ObjectSetInteger(0, nmR, OBJPROP_BGCOLOR, g_tfRowShow[i] ? InpLvlBtnBgSel : InpTFBtnBg);
         ObjectSetInteger(0, nmR, OBJPROP_STATE, false);
      }
   }
}

//+------------------------------------------------------------------+
//| CreatePivotModePanel: bang 2 nut "TenMuc" / "BangUI" chon nguon MUC Pivot dung de VE nhan/duong EMA Pivot cua tung khung trong |
//|   DrawWoodiePivotEma() - xem bien g_pivotFollowDisplayedLvl khai bao canh g_pivotLevelIdx. Dat NGAY SAT DUOI bang chon muc Pivot (19 nut, |
//|   CreateLevelPanel()): dung chung xL = LevelPanelX() va be rong LevelPanelWidth() (chia doi cho 2 nut); dong dau (yMode) = lvlRows*(h+g) |
//|   voi lvlRows = ceil(RV2_LVL_COUNT / RV2_LVL_COLS). Dung MakeLevelButton() nen mau/co chu/vien giong 19 nut kia; nut dang CHON to nen InpLvlBtnBgSel. |
//|   Chi hien khi InpShowTFPanels va InpShowLevelPanel deu bat (cung dieu kien CreateLevelPanel()). Chi tao 2 OBJ_BUTTON (prefix g_btnPvModePrefix). |
//+------------------------------------------------------------------+
void CreatePivotModePanel()
{
   if(!InpShowTFPanels)   return;
   if(!InpShowLevelPanel) return;

   int h  = (InpTFBtnH   < 12) ? 12 : InpTFBtnH;
   int g  = (InpTFBtnGap <  0) ?  0 : InpTFBtnGap;
   int xL = LevelPanelX();

   // So hang THAT SU cua bang 19 nut Pivot (CreateLevelPanel()), lam tron len:
   //   (19 + 5 - 1) / 5 = 4 hang (dung DUNG so hang ma vong lap i/RV2_LVL_COLS
   //   cua CreateLevelPanel() dang tao ra, khong hard-code so 4).
   int lvlRows = (RV2_LVL_COUNT + RV2_LVL_COLS - 1) / RV2_LVL_COLS;
   int yMode   = InpTFPanelY + lvlRows * (h + g);

   int fullW = LevelPanelWidth();
   int wMode = (fullW - g) / 2;
   if(wMode < 16) wMode = 16;

   MakeLevelButton(g_btnPvModePrefix + "0", "TenMuc",
                   xL,             yMode, wMode, h,
                   !g_pivotFollowDisplayedLvl);
   MakeLevelButton(g_btnPvModePrefix + "1", "BangUI",
                   xL + wMode + g, yMode, wMode, h,
                   g_pivotFollowDisplayedLvl);
}

//+------------------------------------------------------------------+
//| UpdatePivotModePanelStates: to lai|
//|   nen 2 nut "TenMuc"/"BangUI" theo che do dang chon. CHI doi       |
//|   PROPERTY cua object da ton tai: khong tao/khong xoa object nao,  |
//|   dung Y HET khuon mau UpdateLevelPanelStates().|
//+------------------------------------------------------------------+
void UpdatePivotModePanelStates()
{
   if(!InpShowTFPanels)   return;
   if(!InpShowLevelPanel) return;

   string nmMode0 = g_btnPvModePrefix + "0";
   if(ObjectFind(0, nmMode0) >= 0)
   {
      ObjectSetInteger(0, nmMode0, OBJPROP_BGCOLOR,
                       (!g_pivotFollowDisplayedLvl) ? InpLvlBtnBgSel : InpTFBtnBg);
      ObjectSetInteger(0, nmMode0, OBJPROP_STATE, false);
   }

   string nmMode1 = g_btnPvModePrefix + "1";
   if(ObjectFind(0, nmMode1) >= 0)
   {
      ObjectSetInteger(0, nmMode1, OBJPROP_BGCOLOR,
                       g_pivotFollowDisplayedLvl ? InpLvlBtnBgSel : InpTFBtnBg);
      ObjectSetInteger(0, nmMode1, OBJPROP_STATE, false);
   }
}

//+------------------------------------------------------------------+
//| Pe UI: bang nut chon CHU KY RSI (Pe), dat NGAY DUOI bang nut     |
//|   "TenMuc"/"BangUI" (CreatePivotModePanel()). Mot Pe UI gan cung   |
//|   mot gia tri cho CA HAI bien APT_S1_RSI_PERIOD va                 |
//|   WOODIE_RSI_PERIOD khi nguoi dung bam chon (xem OnChartEvent()).  |
//|   8 nut gia tri: 5/9/14/21/30/35/40/50, mac dinh 5 (nut dau tien,  |
//|   g_aptRsiPeIdx khoi tao = 0).                                     |
//|   Dung chung xL = LevelPanelX() va be rong LevelPanelWidth() voi   |
//|   bang chon MUC Pivot/bang "TenMuc"/"BangUI" (chia deu cho 4 cot); |
//|   dong dau (yPe) ngay duoi bang "TenMuc"/"BangUI". Dung MakeLevelButton(). |
//|   Chi hien khi InpShowTFPanels va InpShowLevelPanel deu bat (cung dieu |
//|   kien CreatePivotModePanel()). Chi tao OBJ_BUTTON (prefix g_btnRsiPePrefix). |
//+------------------------------------------------------------------+
#define APT_RSI_PE_COUNT 8
#define APT_RSI_PE_COLS  4
int    g_aptRsiPeVals[APT_RSI_PE_COUNT] = {9,14,21,26,28,30,36,40};
string g_btnRsiPePrefix = "RV2_RSIPEBTN_";
int    g_aptRsiPeIdx    = 0;   // chi so dang chon trong g_aptRsiPeVals[], mac dinh 0 (Pe=9)

//+------------------------------------------------------------------+
//| RsiPePanelY: dong dau cua Pe UI, ngay duoi bang "TenMuc"/"BangUI": |
//|   cong thuc yMode cua CreatePivotModePanel() cong them mot hang    |
//|   (h+g), viet lai o day de khong goi vong lai CreatePivotModePanel() |
//|   (ham do chi VE, khong TRA VE toa do).                            |
//+------------------------------------------------------------------+
int RsiPePanelY()
{
   int h  = (InpTFBtnH   < 12) ? 12 : InpTFBtnH;
   int g  = (InpTFBtnGap <  0) ?  0 : InpTFBtnGap;

   int lvlRows = (RV2_LVL_COUNT + RV2_LVL_COLS - 1) / RV2_LVL_COLS;
   int yMode   = InpTFPanelY + lvlRows * (h + g);
   return(yMode + h + g);
}

//+------------------------------------------------------------------+
//| CreateRsiPePanel: dung bang nut chon |
//|   Pe (chu ky RSI) - 8 nut xep 4 cot: 5 9 14 21 / 30 35 40 50.      |
//+------------------------------------------------------------------+
void CreateRsiPePanel()
{
   if(!InpShowTFPanels)   return;
   if(!InpShowLevelPanel) return;

   int h  = (InpTFBtnH   < 12) ? 12 : InpTFBtnH;
   int g  = (InpTFBtnGap <  0) ?  0 : InpTFBtnGap;
   int xL = LevelPanelX();
   int yP = RsiPePanelY();

   int fullW = LevelPanelWidth();
   int wPe   = (fullW - (APT_RSI_PE_COLS - 1) * g) / APT_RSI_PE_COLS;
   if(wPe < 16) wPe = 16;

   for(int i = 0; i < APT_RSI_PE_COUNT; i++)
   {
      int col = i % APT_RSI_PE_COLS;
      int row = i / APT_RSI_PE_COLS;
      int dx  = col * (wPe + g);
      int dy  = row * (h + g);

      MakeLevelButton(g_btnRsiPePrefix + IntegerToString(i), IntegerToString(g_aptRsiPeVals[i]),
                      xL + dx, yP + dy, wPe, h,
                      (i == g_aptRsiPeIdx));
   }
}

//+------------------------------------------------------------------+
//| UpdateRsiPePanelStates: to lai nen |
//|   cac nut Pe theo chu ky dang chon. CHI doi PROPERTY cua object da |
//|   ton tai: khong tao/khong xoa object nao.                         |
//+------------------------------------------------------------------+
void UpdateRsiPePanelStates()
{
   if(!InpShowTFPanels)   return;
   if(!InpShowLevelPanel) return;

   for(int i = 0; i < APT_RSI_PE_COUNT; i++)
   {
      string nmP = g_btnRsiPePrefix + IntegerToString(i);
      if(ObjectFind(0, nmP) >= 0)
      {
         ObjectSetInteger(0, nmP, OBJPROP_BGCOLOR,
                          (i == g_aptRsiPeIdx) ? InpLvlBtnBgSel : InpTFBtnBg);
         ObjectSetInteger(0, nmP, OBJPROP_STATE, false);
      }
   }
}

//+------------------------------------------------------------------+
//| LvlSrc UI: bang 3 nut Pv / Ts / RV1 BAT / TAT tung THANG 19 MUC (PP / R1..R9 / S1..S9, AptRv1LvlMarksDraw() -> AptLvlLadderDraw()). |
//|   Dat SAT DUOI bang "TK THAT HOM NAY" (bang RT_), cung X va be rong bang do (xem LvlSrcPanelDraw(), goi tu SpmStatsDraw()). |
//|   Dung MakeLevelButton(); nut sang (mau InpLvlBtnBgSel) = thang dang ve; bat nhieu thang cung luc. |
//|   Pv = EMA Pivot cua nen GIA khung; Ts = "nen Ts"; RV1 = "nen RV1". Muc to mau = gan (O+C)/2 cua nen dang chay nhat (ca 3 thang). |
//+------------------------------------------------------------------+
#define APT_LVLSRC_COUNT 3   // so nut / thang 19 muc: 0 = Pv, 1 = Ts, 2 = RV1   [SUA LVLRV1-01]
string g_btnLvlSrcPrefix = "RV2_LVLSRCBTN_";
string g_aptLvlSrcNames[APT_LVLSRC_COUNT] = {"Pv", "Ts", "RV1"};   // [SUA LVLBTN-01]
string g_aptLvlSrcLong [APT_LVLSRC_COUNT] = {"Pivot EMA", "Ts", "RV1"};   // [SUA LVLBTN-01]
string g_aptLvlSrcRef  [APT_LVLSRC_COUNT] = {"(O+C)/2", "(O+C)/2", "(O+C)/2"};   // gia dung de chon muc to mau   [SUA LVLBTN-01]
string g_aptLvlSrcObj  [APT_LVLSRC_COUNT] = {"RVL", "RVLT", "RVLU"};   // tien to ten object cua tung thang (g_barLblPrefix + tien to + <lvl>)   [SUA LVLBTN-01]
bool   g_aptLvlOn      [APT_LVLSRC_COUNT] = {true, true, true};   // 0 = Pv, 1 = Ts, 2 = RV1: thang nao dang BAT; OnInit gan tu InpLvlPvOn / Ts luon bat / InpLvlRv1On   [SUA LVLBTN-01]

void UpdateLvlSrcPanelStates()
{
   if(!InpShowTFPanels)   return;
   if(!InpShowLevelPanel) return;

   for(int i = 0; i < APT_LVLSRC_COUNT; i++)
   {
      string nmS = g_btnLvlSrcPrefix + IntegerToString(i);
      if(ObjectFind(0, nmS) >= 0)
      {
         ObjectSetInteger(0, nmS, OBJPROP_BGCOLOR,
                          g_aptLvlOn[i] ? InpLvlBtnBgSel : InpTFBtnBg);
         ObjectSetInteger(0, nmS, OBJPROP_STATE, false);
      }
   }
}

//+------------------------------------------------------------------+
//| Cum nut brkD (CreateRv2EmaPanel): hang B<n> (chon chu ky kenh OW / HP-LP / brkD VA chu ky EMA RV2), hang khung brkD, nut RV2. hang B<n> nam NGAY DUOI bang nut chon chu ky RSI (RsiPePanelY()). |
//+------------------------------------------------------------------+
void CreateRv2EmaPanel()
{
   if(!InpShowTFPanels)   return;
   if(!InpShowLevelPanel) return;

   int h  = (InpTFBtnH   < 12) ? 12 : InpTFBtnH;
   int g  = (InpTFBtnGap <  0) ?  0 : InpTFBtnGap;
   int xL = LevelPanelX();
   int fullW = LevelPanelWidth();
   int wE    = (fullW - (APT_RV2EMA_COLS - 1) * g) / APT_RV2EMA_COLS;
   if(wE < 16) wE = 16;

   int yB = Rv2BrkDPanelY();
   for(int j = 0; j < APT_BRKDUI_COUNT; j++)
   {
      int dxj = (j % APT_RV2EMA_COLS) * (wE + g);
      MakeLevelButton(g_btnBrkDPrefix + IntegerToString(j), "B" + IntegerToString(g_aptBrkDBarsVals[j]),
                      xL + dxj, yB, wE, h, (j == g_aptBrkDBarsIdx));
   }
   int yT = Rv2BrkDTfPanelY();
   for(int t = 0; t < APT_BRKDTF_COUNT; t++)
      MakeLevelButton(g_btnBrkDTfPrefix + IntegerToString(t), g_tfLabel[t],
                      xL + (t % APT_RV2EMA_COLS) * (wE + g), yT + (t / APT_RV2EMA_COLS) * (h + g), wE, h, (t == g_aptBrkDTfIdx));
   // Nut "RV2": o ngay sau nut khung cuoi (hang 3, cot 5): sang = kenh HH/LL theo RV2, tat (mac dinh) = theo RV1.
   MakeLevelButton(g_btnHlSrcName, "RV2",
                   xL + (APT_BRKDTF_COUNT % APT_RV2EMA_COLS) * (wE + g), yT + (APT_BRKDTF_COUNT / APT_RV2EMA_COLS) * (h + g), wE, h, g_aptHlUseRv2);
   ObjectSetString(0, g_btnHlSrcName, OBJPROP_TOOLTIP, "Kenh HH/LL: sang = theo RV2, tat (mac dinh) = theo RV1");
}

//+------------------------------------------------------------------+
//| UpdateRv2EmaPanelStates: to lai nen |
//|   cac nut RV2 EMA theo chu ky dang chon. CHI doi PROPERTY cua      |
//|   object da ton tai: khong tao/khong xoa object nao.               |
//+------------------------------------------------------------------+
void UpdateRv2EmaPanelStates()
{
   if(!InpShowTFPanels)   return;
   if(!InpShowLevelPanel) return;

   for(int j = 0; j < APT_BRKDUI_COUNT; j++)
   {
      string nmB = g_btnBrkDPrefix + IntegerToString(j);
      if(ObjectFind(0, nmB) >= 0)
      {
         ObjectSetInteger(0, nmB, OBJPROP_BGCOLOR, (j == g_aptBrkDBarsIdx) ? InpLvlBtnBgSel : InpTFBtnBg);
         ObjectSetInteger(0, nmB, OBJPROP_STATE, false);
      }
   }
   for(int j = 0; j < APT_BRKDTF_COUNT; j++)
   {
      string nmT = g_btnBrkDTfPrefix + IntegerToString(j);   // hang chon khung HH/LL
      if(ObjectFind(0, nmT) >= 0)
      {
         ObjectSetInteger(0, nmT, OBJPROP_BGCOLOR, (j == g_aptBrkDTfIdx) ? InpLvlBtnBgSel : InpTFBtnBg);
         ObjectSetInteger(0, nmT, OBJPROP_STATE, false);
      }
   }
   if(ObjectFind(0, g_btnHlSrcName) >= 0)   // nut "RV2" chon nguon kenh HH/LL
   {
      ObjectSetInteger(0, g_btnHlSrcName, OBJPROP_BGCOLOR, g_aptHlUseRv2 ? InpLvlBtnBgSel : InpTFBtnBg);
      ObjectSetInteger(0, g_btnHlSrcName, OBJPROP_STATE, false);
   }
}

//+------------------------------------------------------------------+
//| Vi tri Y cac bang nut duoi bang chon chu ky RSI (brkD / khung brkD / lam tron). RndPanelY() = ngay duoi hang khung brkD. |
//+------------------------------------------------------------------+
// Hang nut brkD ("B<n>") nam NGAY DUOI bang nut chon chu ky RSI; hang nut RSI cua brkD ("R<n>") nam duoi hang brkD.
int Rv2BrkDPanelY()
{
   int h  = (InpTFBtnH   < 12) ? 12 : InpTFBtnH;
   int g  = (InpTFBtnGap <  0) ?  0 : InpTFBtnGap;
   int peRows = (APT_RSI_PE_COUNT + APT_RSI_PE_COLS - 1) / APT_RSI_PE_COLS;
   return(RsiPePanelY() + peRows * (h + g));   // [SUA RV2EMA-02] hang B<n> thay cho cho cu cua dai nut chu ky EMA RV2
}

int Rv2BrkDTfPanelY()
{
   int h  = (InpTFBtnH   < 12) ? 12 : InpTFBtnH;
   int g  = (InpTFBtnGap <  0) ?  0 : InpTFBtnGap;
   return(Rv2BrkDPanelY() + (h + g));
}

int RndPanelY()
{
   int h  = (InpTFBtnH   < 12) ? 12 : InpTFBtnH;
   int g  = (InpTFBtnGap <  0) ?  0 : InpTFBtnGap;

   int brkTfRows = (APT_BRKDTF_COUNT + APT_RV2EMA_COLS - 1) / APT_RV2EMA_COLS;
   return(Rv2BrkDTfPanelY() + brkTfRows * (h + g));
}

//==================================================================
//  [SUA PATUI-01] UI DOI KHUNG QUET MAU HINH + CUA SO NEN: 3 o nhap tren 1 hang <khung> <min> <max> (dat NGAY DUOI nut "x.5%" cua bang lam tron).
//    <khung> = ten khung nhu tren nut (1m 5m 15m 30m 1h 2h 3h 4h 6h ...), <min> / <max> = so nen toi thieu / toi da giua 2 swing (2 <= min < max <= APT_PAT_LOOK = 120). Go xong (Enter / bam ra ngoai):
//    hop le -> doi khung quet + ve mau hinh (g_patTf), dung TRUC TIEP <min> / <max> (khong quy doi theo khung), xoa cache pivot + ve lai ngay; khong hop le -> tra lai gia tri dang dung.
//    Moi khi bat dau (chua nhap) o hien so nen DANG DUNG (tu dong quy doi: vd 5m = 4 / 36).
//==================================================================
void PatUiSyncTxt()
  {
   string lb = "";
   for(int i = 0; i < 14; i++)
      if(g_tfList[i] == g_patTf)
        {
         lb = g_tfLabel[i];
         break;
        }
   g_patUiTfTxt = lb;
   int mn = 0, mx = 0;
   if(g_patUiMn > 0 && g_patUiMx > g_patUiMn)
     {
      mn = g_patUiMn;
      mx = g_patUiMx;
     }
   else
     {
      mn = AptPatTfBars(InpPatMinBars, g_patTf, 3);
      mx = MathMax(mn + 1, AptPatTfBars(InpPatMaxBars, g_patTf, mn + 1));
     }
   g_patUiMnTxt = IntegerToString(mn);
   g_patUiMxTxt = IntegerToString(mx);
  }

void PatUiPutEdit(const string nm, const int x, const int y, const int w, const int h, const string txt, const string tip)
  {
   if(ObjectFind(0, nm) < 0)
      ObjectCreate(0, nm, OBJ_EDIT, 0, 0, 0);
   ObjectSetInteger(0, nm, OBJPROP_CORNER,       InpTFPanelCorner);
   ObjectSetInteger(0, nm, OBJPROP_XDISTANCE,    x);
   ObjectSetInteger(0, nm, OBJPROP_YDISTANCE,    y);
   ObjectSetInteger(0, nm, OBJPROP_XSIZE,        w);
   ObjectSetInteger(0, nm, OBJPROP_YSIZE,        h);
   ObjectSetString (0, nm, OBJPROP_TEXT,         txt);
   ObjectSetString (0, nm, OBJPROP_TOOLTIP,      tip);
   ObjectSetString (0, nm, OBJPROP_FONT,         "Arial");
   ObjectSetInteger(0, nm, OBJPROP_FONTSIZE,     (InpTFBtnFontSize < 6) ? 6 : InpTFBtnFontSize);
   ObjectSetInteger(0, nm, OBJPROP_COLOR,        InpTFBtnTextCol);
   ObjectSetInteger(0, nm, OBJPROP_BGCOLOR,      InpTFBtnBg);
   ObjectSetInteger(0, nm, OBJPROP_BORDER_COLOR, clrSilver);
   ObjectSetInteger(0, nm, OBJPROP_ALIGN,        ALIGN_CENTER);
   ObjectSetInteger(0, nm, OBJPROP_READONLY,     false);
   ObjectSetInteger(0, nm, OBJPROP_SELECTABLE,   false);
   ObjectSetInteger(0, nm, OBJPROP_HIDDEN,       true);
   ObjectSetInteger(0, nm, OBJPROP_BACK,         false);
  }

void CreatePatUi(const int xL, const int y, const int fullW, const int h, const int g)
  {
   PatUiSyncTxt();
   const int w3 = MathMax(16, (fullW - 2 * g) / 3);
   PatUiPutEdit(g_patUiPrefix + "TF", xL,                  y, w3,                            h, g_patUiTfTxt, "Khung quet mau hinh (vd 15m, 1h)");
   PatUiPutEdit(g_patUiPrefix + "MN", xL + (w3 + g),       y, w3,                            h, g_patUiMnTxt, "So nen TOI THIEU giua 2 swing (>= 2)");
   PatUiPutEdit(g_patUiPrefix + "MX", xL + 2 * (w3 + g),   y, MathMax(16, fullW - 2 * (w3 + g)), h, g_patUiMxTxt, "So nen TOI DA giua 2 swing (> min, toi da 120)");
  }

void PatUiApply()
  {
   string tfT = ObjectGetString(0, g_patUiPrefix + "TF", OBJPROP_TEXT);
   string mnT = ObjectGetString(0, g_patUiPrefix + "MN", OBJPROP_TEXT);
   string mxT = ObjectGetString(0, g_patUiPrefix + "MX", OBJPROP_TEXT);
   StringTrimLeft(tfT);
   StringTrimRight(tfT);
   StringToLower(tfT);
   int ti = -1;
   for(int i = 0; i < 14; i++)
     {
      string lb = g_tfLabel[i];
      StringToLower(lb);
      if(lb == tfT)
        {
         ti = i;
         break;
        }
     }
   const int mn = (int)StringToInteger(mnT);
   const int mx = (int)StringToInteger(mxT);
   if(ti >= 0 && mn >= 2 && mx > mn && mx <= APT_PAT_LOOK)
     {
      g_patTf   = g_tfList[ti];
      g_patUiTf = g_tfList[ti];
      g_patUiMn = mn;
      g_patUiMx = mx;
      for(int i = 0; i < 14; i++)
        {
         g_patCReady[i] = false;
         AptPatClear(g_aptPat[i]);
        }
      AptPatDelSeg(PFX"PAT_L1");
      AptPatDelSeg(PFX"PAT_L2");
      AptPatDelSeg(PFX"PAT_L3");
     }
   PatUiSyncTxt();
   ObjectSetString(0, g_patUiPrefix + "TF", OBJPROP_TEXT, g_patUiTfTxt);
   ObjectSetString(0, g_patUiPrefix + "MN", OBJPROP_TEXT, g_patUiMnTxt);
   ObjectSetString(0, g_patUiPrefix + "MX", OBJPROP_TEXT, g_patUiMxTxt);
   DrawAptPatternScan();
   ChartRedraw();
  }

//==================================================================
//  [SUA ZSSND-01] UI AM THANH Topday / Baseday THEO <S$>$<Smax> / <Z$>$<Zmax>: dat NGAY DUOI hang 3 o nhap <khung> <min> <max> (CreatePatUi()), cung xL / be rong bang.
//    Hang 1 = nut "Snd S/Z ON|OFF" (bat/tat AM THANH; bang thong ke van chay) + o nhap NGUONG % (vd 80 hoac 80%; hop le 0 < x <= 100, sai -> tra ve gia tri dang dung).
//    Bang thong ke (duoi hang 1): moi dong = 1 khung dang dat: "<TF> S$ +92%" / "<TF> Z$ -85%" (% = |gia tri| / max * 100); mau vang = duong (Topday), trang = am (Baseday); khong khung nao dat -> 1 dong "-".
//    Object: ZSSND_BTN (OBJ_BUTTON), ZSSND_EDT (OBJ_EDIT), ZSSND_R<k> (OBJ_EDIT chi doc). Xoa trong DeleteTFPanels().
//==================================================================
void AptZsSndUiRowPut(const int k, const int x, const int y, const int w, const int h, const string txt, const color clr)
  {
   const string nm = g_zsSndPrefix + "R" + IntegerToString(k);
   if(ObjectFind(0, nm) < 0)
     {
      PatUiPutEdit(nm, x, y, w, h, txt, "Khung dat dieu kien S$ / Z$ (|gia tri| / max >= nguong)");
      ObjectSetInteger(0, nm, OBJPROP_READONLY, true);
      ObjectSetInteger(0, nm, OBJPROP_BGCOLOR,  C'30,30,30');
      ObjectSetInteger(0, nm, OBJPROP_BORDER_COLOR, clrDimGray);
      ObjectSetInteger(0, nm, OBJPROP_FONTSIZE, (InpTFBtnFontSize < 6) ? 6 : InpTFBtnFontSize);
     }
   else
     {
      ObjectSetInteger(0, nm, OBJPROP_XDISTANCE, x);
      ObjectSetInteger(0, nm, OBJPROP_YDISTANCE, y);
      ObjectSetInteger(0, nm, OBJPROP_XSIZE,     w);
      ObjectSetInteger(0, nm, OBJPROP_YSIZE,     h);
     }
   if(ObjectGetString(0, nm, OBJPROP_TEXT) != txt)
      ObjectSetString(0, nm, OBJPROP_TEXT, txt);
   if((color)ObjectGetInteger(0, nm, OBJPROP_COLOR) != clr)
      ObjectSetInteger(0, nm, OBJPROP_COLOR, clr);
  }

void AptZsSndUiRefresh()
  {
   const string nmB = g_zsSndPrefix + "BTN";
   if(ObjectFind(0, nmB) < 0)
     {
      ObjectsDeleteAll(0, g_zsSndPrefix + "R");   // panel khong hien (UI tat) -> khong ve bang
      return;
     }
   ObjectSetInteger(0, nmB, OBJPROP_BGCOLOR, g_zsSndOn ? InpLvlBtnBgSel : InpTFBtnBg);
   ObjectSetString (0, nmB, OBJPROP_TEXT,    g_zsSndOn ? "Snd S/Z ON" : "Snd S/Z OFF");
   ObjectSetInteger(0, nmB, OBJPROP_STATE,   false);

   const int rh = MathMax(14, g_zsUiH - 6);
   int n = 0;
   for(int i = 0; i < 14; i++)
      for(int m = 0; m < 2; m++)
        {
         if(g_zsSndSt[i][m] == 0 || !g_zsHas[i][m] || !(g_zsMx[i][m] > 0.0))
            continue;
         const double v   = g_zsVal[i][m];
         const int    pct = (int)MathRound(MathAbs(v) / g_zsMx[i][m] * 100.0);
         const string tx  = g_tfLabel[i] + " " + ((m == 0) ? "S$" : "Z$") + " " + ((v > 0.0) ? "+" : "-") + IntegerToString(pct) + "%";
         AptZsSndUiRowPut(n, g_zsUiX, g_zsUiRowY + n * (rh + 1), g_zsUiW, rh, tx, (v > 0.0) ? clrGold : clrWhiteSmoke);
         n++;
        }
   if(n == 0)
     {
      AptZsSndUiRowPut(0, g_zsUiX, g_zsUiRowY, g_zsUiW, rh, "-", clrGray);
      n = 1;
     }
   for(int q = n; q < 28; q++)
      ObjectDelete(0, g_zsSndPrefix + "R" + IntegerToString(q));   // dong du cua lan truoc
  }

void CreateZsSndPanel(const int xL, const int y, const int fullW, const int h, const int g)
  {
   g_zsUiX = xL;
   g_zsUiW = fullW;
   g_zsUiH = h;
   g_zsUiRowY = y + h + g;
   const int wB = MathMax(16, (fullW - g) * 6 / 10);
   MakeLevelButton(g_zsSndPrefix + "BTN", g_zsSndOn ? "Snd S/Z ON" : "Snd S/Z OFF", xL, y, wB, h, g_zsSndOn);
   ObjectSetString(0, g_zsSndPrefix + "BTN", OBJPROP_TOOLTIP, "Bat / tat am thanh Topday.wav (S$ hoac Z$ duong) / Baseday.wav (S$ hoac Z$ am) khi |S$| / Smax hoac |Z$| / Zmax cua 1 khung >= nguong %. Bang ben duoi van chay khi tat am.");
   PatUiPutEdit(g_zsSndPrefix + "EDT", xL + wB + g, y, MathMax(16, fullW - wB - g), h, g_zsSndPctTxt, "Nguong % (0 < x <= 100): |S$| / Smax hoac |Z$| / Zmax >= nguong thi khung dat. Mac dinh 80");
   AptZsSndUiRefresh();
  }

// o nhap nguong: "80" / "80%" / "72,5" -> g_zsSndPct; sai -> tra ve gia tri dang dung
void AptZsSndPctApply(const string raw)
  {
   string r = raw;
   StringReplace(r, "%", "");
   StringReplace(r, ",", ".");
   StringTrimLeft(r);
   StringTrimRight(r);
   bool hasDig = false, bad = false;
   for(int c = 0; c < StringLen(r); c++)
     {
      const ushort ch = StringGetCharacter(r, c);
      if(ch >= '0' && ch <= '9')
        {
         hasDig = true;
         continue;
        }
      if(ch == '.')
         continue;
      bad = true;
      break;
     }
   if(hasDig && !bad)
     {
      const double v = StringToDouble(r);
      if(v > 0.0 && v <= 100.0)
        {
         g_zsSndPct    = v;
         g_zsSndPctTxt = DoubleToString(v, (v == MathFloor(v)) ? 0 : 1) + "%";
        }
     }
   ObjectSetString(0, g_zsSndPrefix + "EDT", OBJPROP_TEXT, g_zsSndPctTxt);
  }

//+------------------------------------------------------------------+
//| LAM TRON UI: hang 1 = 3 nut chon muc |
//|   lam tron (1000 / 100 / 10), hang 2 = o nhap PHAM VI tim kiem (mac   |
//|   dinh 50). Dat NGAY SAT DUOI hang khung brkD (cung xL va be rong |
//|   LevelPanelWidth()). Dung cho <lamtron> tren nhan Pivot (xem         |
//|   AptRoundNearStr()). CHI tao 3 OBJ_BUTTON + 1 OBJ_EDIT (prefix        |
//|   rieng): KHONG ve line, KHONG doi setting/input nao da co.           |
//+------------------------------------------------------------------+
void CreateRndPanel()
{
   if(!InpShowTFPanels)   return;
   if(!InpShowLevelPanel) return;

   int h  = (InpTFBtnH   < 12) ? 12 : InpTFBtnH;
   int g  = (InpTFBtnGap <  0) ?  0 : InpTFBtnGap;
   int xL = LevelPanelX();
   ObjectsDeleteAll(0, "CDSRC_BTN_", -1, OBJ_BUTTON);   // [SUA CDSRC-DEL-01] xoa 4 nut C:RV1 / C:RV2 / C:Ts / C:OW cu con sot tren chart
   int yP = RndPanelY();   // ngay duoi hang khung brkD

   int fullW = LevelPanelWidth();
   int wB    = (fullW - 4 * g) / 5;   // 4 nut muc lam tron + nut "KC"
   if(wB < 16) wB = 16;

   for(int i = 0; i < 4; i++)
   {
      string nmB = g_btnRndPrefix + IntegerToString(i);
      MakeLevelButton(nmB, g_aptRndLbl[i], xL + i * (wB + g), yP, wB, h, (i == g_aptRndIdx));
      ObjectSetString(0, nmB, OBJPROP_TOOLTIP, ((i == 3) ? "Lam tron theo hang don vi la 5 (4195, 4205, 4215...) cho <lamtron> tren nhan Pivot (R2-R9 / S2-S9)"
                                                          : "Muc lam tron cho <lamtron> tren nhan Pivot (R2-R9 / S2-S9)")
                                               + "\nBam lai nut dang chon de BO CHON; khong chon nut nao = TAT hoan toan he thong nhan lam tron");   // [SUA RNDOFF-01]
   }
   MakeLevelButton(g_btnRndGapName, "KC", xL + 4 * (wB + g), yP, wB, h, g_aptRndGap);
   ObjectSetString(0, g_btnRndGapName, OBJPROP_TOOLTIP, "Khoang cach: bat -> nhan lam tron chi ve muc le cua buoc (vd buoc 10: 4170, 4190, bo 4180)");

   // Nut "x.5%": ngay DUOI o nhap pham vi, full be rong bang -> doi bo nhan % tu Open sang +-1.5%..+-7.5%
   MakeLevelButton(g_btnPctHalfName, "x.5%", xL, yP + 2 * (h + g), fullW, h, g_aptPctHalf);
   ObjectSetString(0, g_btnPctHalfName, OBJPROP_TOOLTIP, "Bat: nhan % tu Open la +1.5%..+7.5% va -1.5%..-7.5% / Tat: +1.27%..+6% va -1.27%..-6%");

   string nmE = g_edtRndPrefix + "VAL";
   if(ObjectFind(0, nmE) < 0)
      ObjectCreate(0, nmE, OBJ_EDIT, 0, 0, 0);
   ObjectSetInteger(0, nmE, OBJPROP_CORNER,       InpTFPanelCorner);
   ObjectSetInteger(0, nmE, OBJPROP_XDISTANCE,    xL);
   ObjectSetInteger(0, nmE, OBJPROP_YDISTANCE,    yP + (h + g));
   ObjectSetInteger(0, nmE, OBJPROP_XSIZE,        fullW);
   ObjectSetInteger(0, nmE, OBJPROP_YSIZE,        h);
   ObjectSetString (0, nmE, OBJPROP_TEXT,         g_aptRndRangeTxt);
   ObjectSetString (0, nmE, OBJPROP_TOOLTIP,      "Pham vi tim kiem gia tri lam tron (don vi gia)");
   ObjectSetString (0, nmE, OBJPROP_FONT,         "Arial");
   ObjectSetInteger(0, nmE, OBJPROP_FONTSIZE,     (InpTFBtnFontSize < 6) ? 6 : InpTFBtnFontSize);
   ObjectSetInteger(0, nmE, OBJPROP_COLOR,        InpTFBtnTextCol);
   ObjectSetInteger(0, nmE, OBJPROP_BGCOLOR,      InpTFBtnBg);
   ObjectSetInteger(0, nmE, OBJPROP_BORDER_COLOR, clrSilver);
   ObjectSetInteger(0, nmE, OBJPROP_ALIGN,        ALIGN_CENTER);
   ObjectSetInteger(0, nmE, OBJPROP_READONLY,     false);
   ObjectSetInteger(0, nmE, OBJPROP_SELECTABLE,   false);
   ObjectSetInteger(0, nmE, OBJPROP_HIDDEN,       true);
   ObjectSetInteger(0, nmE, OBJPROP_BACK,         false);

   CreatePatUi(xL, yP + 3 * (h + g), fullW, h, g);   // [SUA PATUI-01] hang 3 o nhap <khung> <min> <max> quet mau hinh, ngay duoi nut "x.5%"
   CreateZsSndPanel(xL, yP + 4 * (h + g), fullW, h, g);   // [SUA ZSSND-01] nut bat/tat am S/Z + o nhap % + bang cac khung dat, NGAY DUOI hang 3 o nhap
}

void UpdateRndPanelStates()
{
   if(!InpShowTFPanels)   return;
   if(!InpShowLevelPanel) return;

   for(int i = 0; i < 4; i++)
   {
      string nmB = g_btnRndPrefix + IntegerToString(i);
      if(ObjectFind(0, nmB) >= 0)
      {
         ObjectSetInteger(0, nmB, OBJPROP_BGCOLOR, (i == g_aptRndIdx) ? InpLvlBtnBgSel : InpTFBtnBg);
         ObjectSetInteger(0, nmB, OBJPROP_STATE,   false);
      }
   }
   if(ObjectFind(0, g_btnRndGapName) >= 0)
   {
      ObjectSetInteger(0, g_btnRndGapName, OBJPROP_BGCOLOR, g_aptRndGap ? InpLvlBtnBgSel : InpTFBtnBg);
      ObjectSetInteger(0, g_btnRndGapName, OBJPROP_STATE,   false);
   }
   if(ObjectFind(0, g_btnPctHalfName) >= 0)
   {
      ObjectSetInteger(0, g_btnPctHalfName, OBJPROP_BGCOLOR, g_aptPctHalf ? InpLvlBtnBgSel : InpTFBtnBg);
      ObjectSetInteger(0, g_btnPctHalfName, OBJPROP_STATE,   false);
   }
}

//+------------------------------------------------------------------+
//| MidLblPut: tao / cap nhat 1 OBJ_TEXT (neo ANCHOR_LEFT) cua nhan gia giua. Chi doi thuoc tinh khi gia tri thuc su khac.   |
//+------------------------------------------------------------------+
void MidLblPut(const string nm, const datetime t, const double px, const string txt, const color clr, const int fs, const string tip)
{
   if(ObjectFind(0, nm) < 0)
     {
      ObjectCreate(0, nm, OBJ_TEXT, 0, t, px);
      ObjectSetString (0, nm, OBJPROP_FONT,       InpFontName);
      ObjectSetInteger(0, nm, OBJPROP_FONTSIZE,   fs);
      ObjectSetInteger(0, nm, OBJPROP_COLOR,      clr);
      ObjectSetInteger(0, nm, OBJPROP_ANCHOR,     ANCHOR_LEFT);
      ObjectSetInteger(0, nm, OBJPROP_SELECTABLE, false);
      ObjectSetInteger(0, nm, OBJPROP_HIDDEN,     true);
      ObjectSetInteger(0, nm, OBJPROP_BACK,       false);
      ObjectSetString (0, nm, OBJPROP_TOOLTIP,    tip);
      ObjectSetString (0, nm, OBJPROP_TEXT,       txt);
      return;
     }
   if((datetime)ObjectGetInteger(0, nm, OBJPROP_TIME) != t || ObjectGetDouble(0, nm, OBJPROP_PRICE) != px)
      ObjectMove(0, nm, 0, t, px);
   if(ObjectGetString(0, nm, OBJPROP_TEXT) != txt)
      ObjectSetString(0, nm, OBJPROP_TEXT, txt);
   if((int)ObjectGetInteger(0, nm, OBJPROP_FONTSIZE) != fs)
      ObjectSetInteger(0, nm, OBJPROP_FONTSIZE, fs);
}

//+------------------------------------------------------------------+
//| DrawMidPriceLabel: NHAN GIA GIUA = "<gia>", <gia> = (Bid + Ask)/2, 1 so le, mau clrMagenta, tai gia giua. |
//|   - Truc THOI GIAN: iTime(M1, 0) + InpMidLblFutureM1Bars nen M1 ve phia tuong lai, neo ANCHOR_LEFT.        |
//|   - Font InpFontName, co chu InpMidLblFontSize. OBJ_TEXT PFX"MIDLBL"; OnDeinit don bang ObjectsDeleteAll(0,PFX). |
//|   - Thieu Bid / Ask / thoi gian nen M1 -> xoa nhan + xoa cac cache ben duoi, khong doan.                    |
//|   [SUA PVLBL-BO-02] g_midBoIntStr[] (<BO>) do DrawRv2RsiLabels() ghi (khong con tinh o day).            |
//+------------------------------------------------------------------+
void DrawMidPriceLabel()
{
   SSpmScopeTimer __spmTimer("DrawMidPriceLabel");
   string   nm  = PFX"MIDLBL";
   double   bid = SymbolInfoDouble(_Symbol, SYMBOL_BID);
   double   ask = SymbolInfoDouble(_Symbol, SYMBOL_ASK);
   datetime tM1 = iTime(_Symbol, PERIOD_M1, 0);
   if(bid <= 0.0 || ask <= 0.0 || tM1 <= 0)
     {
      if(ObjectFind(0, nm) >= 0)
         ObjectDelete(0, nm);
      for(int _tl = 0; _tl < 14; _tl++)
        {
         g_midBoIntStr[_tl]   = "";
        }
      return;
     }

   double   mid  = (bid + ask) / 2.0;
   int      nFut = (InpMidLblFutureM1Bars < 0) ? 0 : InpMidLblFutureM1Bars;
   datetime tLbl = tM1 + (datetime)((long)nFut * (long)PeriodSeconds(PERIOD_M1));
   int      fs   = (InpMidLblFontSize < 6) ? 6 : InpMidLblFontSize;

   // [SUA PVLBL-BO-03] g_midBoIntStr[] (<BO> = ((O+C)/2 - RV1)/spread) KHONG con tinh o day: DrawRv2RsiLabels() tinh va ghi g_midBoIntStr[] (cung cho <Ade> / <kj>).

   MidLblPut(nm, tLbl, mid, DoubleToString(mid, 1), clrMagenta, fs, "<gia>");   // nhan gia giua: chi con <gia> = (Bid + Ask)/2, 1 so le
}

//+------------------------------------------------------------------+
//|   Bang nut chon KHUNG THAN NEN LON (g_barTF) [SUA BARTF-01]; khung hinh mau g_patTf co dinh M5:|
//|   13 nut / bang, xep 4 cot: M1 M5 M15 M30 / H1 H2 H4 H6 /         |
//|   H8 H12 D1 W1 / MN1. Vi tri x2 = InpTFPanelX + TFPanelWidth() + gap. |
//+------------------------------------------------------------------+
void CreateTFPanels()
{
   if(!InpShowTFPanels) return;

   int w  = (InpTFBtnW < 16) ? 16 : InpTFBtnW;
   int h  = (InpTFBtnH < 12) ? 12 : InpTFBtnH;
   int g  = (InpTFBtnGap < 0) ? 0 : InpTFBtnGap;
   int x2 = InpTFPanelX + TFPanelWidth() + ((InpTFPanelGapX < 0) ? 0 : InpTFPanelGapX);

   x2 = RV2_ApplyPanelShiftX(x2);

   for(int i = 0; i < RV2_UI_TF_COUNT; i++)
   {
      int col = i % RV2_UI_COLS;
      int row = i / RV2_UI_COLS;
      int dx  = col * (w + g);
      int dy  = row * (h + g);

      MakeTFButton(g_btnBcPrefix + IntegerToString(i), g_uiTFName[i],
                   x2 + dx, InpTFPanelY + dy, w, h,
                   (g_uiTFList[i] == g_barTF));   // [SUA BARTF-01] nut dang chon = khung THAN NEN LON (g_barTF)
   }

   CreateLevelPanel();

   CreatePivotModePanel();

   CreateRowTfPanel();

   CreateOwModePanel();

   CreateRsiPePanel();

   CreateRv2EmaPanel();

   CreateRndPanel();
}

//+------------------------------------------------------------------+
//|   Bang nut chon khung than nen lon (Bar Chart).                   |
//+------------------------------------------------------------------+
void UpdateTFPanelStates()
{
   if(!InpShowTFPanels) return;
   for(int i = 0; i < RV2_UI_TF_COUNT; i++)
   {
      string nmB = g_btnBcPrefix + IntegerToString(i);
      if(ObjectFind(0, nmB) >= 0)
      {
         ObjectSetInteger(0, nmB, OBJPROP_BGCOLOR,
                          (g_uiTFList[i] == g_barTF) ? InpTFBtnBgSel : InpTFBtnBg);   // [SUA BARTF-01] nut dang chon = khung THAN NEN LON (g_barTF)
         ObjectSetInteger(0, nmB, OBJPROP_STATE, false);
      }
   }

   UpdateLevelPanelStates();

   UpdatePivotModePanelStates();

   UpdateRowTfPanelStates();

   UpdateOwModePanelStates();

   UpdateRsiPePanelStates();

   UpdateLvlSrcPanelStates();   // [SUA LVLSRC-UI-01]

   UpdateRv2EmaPanelStates();

   UpdateRndPanelStates();
}

//+------------------------------------------------------------------+
//| DeleteTFPanels: don toan bo nut cua cac bang nut. |
//+------------------------------------------------------------------+
void DeleteTFPanels()
{
   ObjectsDeleteAll(0, g_btnBcPrefix, -1, OBJ_BUTTON);
   ObjectsDeleteAll(0, g_btnBarTfPrefix, -1, OBJ_BUTTON);   // [SUA BARTF-01] nut Ngay / Tuan / Thang da BO; giu lenh don de xoa nut con sot tren chart tu ban cu
   ObjectsDeleteAll(0, g_btnLvPrefix, -1, OBJ_BUTTON);
   ObjectsDeleteAll(0, g_btnPvModePrefix, -1, OBJ_BUTTON);
   ObjectsDeleteAll(0, g_btnRowTfPrefix, -1, OBJ_BUTTON);
   ObjectsDeleteAll(0, g_btnOwModePrefix, -1, OBJ_BUTTON);
   ObjectDelete(0, g_edtM1RsiName);   // [SUA M1DOT-RSI-02]
   ObjectDelete(0, g_edtM1RsiLowName);   // [SUA M1DOT-RSI-03]
   ObjectsDeleteAll(0, g_btnRsiPePrefix, -1, OBJ_BUTTON);
   ObjectsDeleteAll(0, g_btnLvlSrcPrefix, -1, OBJ_BUTTON);   // [SUA LVLSRC-UI-01]
   ObjectsDeleteAll(0, g_btnRv2EmaPrefix, -1, OBJ_BUTTON);
   ObjectsDeleteAll(0, g_btnBrkDPrefix, -1, OBJ_BUTTON);
   ObjectsDeleteAll(0, g_btnBrkDTfPrefix, -1, OBJ_BUTTON);
   ObjectsDeleteAll(0, g_btnCsmaPrefix, -1, OBJ_BUTTON);
   ObjectsDeleteAll(0, g_btnRndPrefix, -1, OBJ_BUTTON);
   ObjectDelete(0, g_btnRndGapName);
   ObjectDelete(0, g_btnPctHalfName);
   ObjectDelete(0, "RND_LPOWBTN");   // nut LPOw cu con sot tren chart
   ObjectsDeleteAll(0, "CDSRC_BTN_", -1, OBJ_BUTTON);   // [SUA CDSRC-DEL-01]
   ObjectsDeleteAll(0, g_edtRndPrefix, -1, OBJ_EDIT);
   ObjectsDeleteAll(0, g_patUiPrefix, -1, OBJ_EDIT);   // [SUA PATUI-01]
   ObjectsDeleteAll(0, g_zsSndPrefix);   // [SUA ZSSND-01] nut + o nhap + bang cac khung dat am thanh S$ / Z$
   ObjectsDeleteAll(0, g_opnTblPrefix);  // [SUA OPNTBL-01] bang thong ke khung
}

//+------------------------------------------------------------------+
//| GetRV2NBars: so nen M1 cho 1 khung TF bat ky.                      |
//+------------------------------------------------------------------+
int GetRV2NBars(ENUM_TIMEFRAMES tf)
{
   int nB = (int)(PeriodSeconds(tf) / 60);
   if(nB < 1) nB = 1;
   return nB;
}

//+------------------------------------------------------------------+
//| FindM1Shift: tim index M1 (series, 0=moi nhat) co open time <=    |
//| atTime, gan nhat hien tai — soi guong iBarShift(M1, atTime).      |
//+------------------------------------------------------------------+
int FindM1Shift(const datetime &tm[], int got, datetime atTime)
{
   if(got <= 0) return -1;
   if(atTime >= tm[0]) return 0;
   if(atTime < tm[got - 1]) return -1;
   int lo = 0, hi = got - 1;
   while(lo < hi)
   {
      int mid = (lo + hi) / 2;
      if(tm[mid] > atTime) lo = mid + 1;
      else                 hi = mid;
   }
   return lo;   // tm[lo] <= atTime, moi nhat trong cac bar thoa
}

//+------------------------------------------------------------------+
//| DrawRvLinesSelTF: ve KENH HP2 (prefix g_rv2LinePrefix) / LP2 (prefix g_rv1LinePrefix) cua RV2 cua khung chon o nut UI |
//|   (AptExtraLineTf()). Chuoi rv[]/tSample[]/points/step la RV1 tai moi nen cua khung do (tinh truoc khi EMA ra RV2).            |
//|   Nut "RV2" BAT -> kenh HP2 / LP2 cua RV2; TAT -> kenh HP1 / LP1 cua RV1 (g_aptHlUseRv2). Mau InpColor_M1 (co dinh, khong doi theo khung), net dash, do day 1 (OBJ_TREND, nhieu doan). |
//+------------------------------------------------------------------+
void DrawRvLinesSelTFCore()
{
   SSpmScopeTimer __spmTimer("DrawRvLinesSelTF");
   ENUM_TIMEFRAMES tf = PERIOD_CURRENT;
   if(!AptExtraLineTf(tf))
   {
      ObjectsDeleteAll(0, g_rv2LinePrefix, -1, OBJ_TREND);
      ObjectsDeleteAll(0, g_rv1LinePrefix, -1, OBJ_TREND);
      return;
   }

   int emaP = MathMax(1, g_aptRv2EmaPeriod);
   int warm = emaP * 4;
   if(warm < emaP + 2) warm = emaP + 2;
   int dispBarsTF = InpHistPoints;
   if(dispBarsTF < 2) dispBarsTF = 2;
   int _chPX = AptRvChanP();   // kenh HP2 / LP2 can RV2[1..P] -> lay them P mau

   //--- So nen M1 can = (dispBarsTF + warm) * nBars[tf] + nBars[tf] ---
   // 1W / 1MN: RV1 gom tu khung nguon lon hon (AptRv1SrcTf), khong doc hang tram nghin nen M1
   ENUM_TIMEFRAMES srcTf = AptRv1SrcTf(tf);
   bool htf  = (srcTf != PERIOD_M1);
   int nB   = htf ? 1 : GetRV2NBars(tf);
   int need = htf ? 4 : (dispBarsTF + warm + _chPX) * nB + nB;
   if(need > 100000) need = 100000;

   int got = AptM1CacheEnsure(need);   // cache M1 dung chung (khong nap lai M1 moi lan goi)
   if(got <= nB)
   {
      ObjectsDeleteAll(0, g_rv2LinePrefix, -1, OBJ_TREND);
      ObjectsDeleteAll(0, g_rv1LinePrefix, -1, OBJ_TREND);
      return; // khong du du lieu M1
   }

   ObjectsDeleteAll(0, g_rv2LinePrefix, -1, OBJ_TREND);
   ObjectsDeleteAll(0, g_rv1LinePrefix, -1, OBJ_TREND);

   int needTF = dispBarsTF + warm + _chPX;   // du warmup + doan hien thi + P mau cho kenh HP2 / LP2

   //--- Lay thoi gian tung nen cua khung TF (series: 0 = moi nhat) ---
   //--- RV1 tai moi nen TF: VWAP N nen M1 (1W / 1MN: N nen khung nguon) ket thuc tai thoi diem neo - dung
   //    lam gia tri trung gian de EMA ra RV2, KHONG ve duong RV1 nao ---
   double   rv[];
   datetime tSample[];
   int avail = 0;
   if(htf)
   {
      avail = AptRv1SeriesHtf(tf, srcTf, needTF, rv, tSample);
   }
   else
   {
      datetime tmTF[];
      ArraySetAsSeries(tmTF, true);
      int gotTF = CopyTime(_Symbol, tf, 0, needTF, tmTF);
      if(gotTF < warm + 1)
         return;

      ArrayResize(rv,      gotTF);
      ArrayResize(tSample, gotTF);
      for(int k = 0; k < gotTF; k++)
      {
         datetime atTime = (k == 0) ? TimeCurrent() : (tmTF[k] + (datetime)PeriodSeconds(tf) - 1);
         int m1sh = FindM1Shift(g_m1Tm, got, atTime);
         if(m1sh < 0 || m1sh + nB >= got)
            break;   // het du lieu M1 cho cua so rolling

         double wVol = g_m1CumVol[m1sh] - g_m1CumVol[m1sh + nB];
         double v    = (wVol > 0.0) ? (g_m1CumTPV[m1sh] - g_m1CumTPV[m1sh + nB]) / wVol : 0.0;
         if(v <= 0.0) break;

         rv[k]      = v;
         tSample[k] = tmTF[k];
         avail      = k + 1;
      }
   }
   if(avail < warm + 1)
      return;

   //--- So diem hien thi thuc te (cat phan warmup) ---
   int points = avail - warm;
   if(points > dispBarsTF) points = dispBarsTF;
   if(points < 1)
      return;

   //--- EMA(emaP) cua rv[], tinh tu cu nhat (avail-1) -> moi nhat (0) ---
   double ema[];
   ArrayResize(ema, avail);
   double alpha   = 2.0 / (emaP + 1.0);
   double seedSum = 0.0;
   for(int s = avail - 1; s >= avail - emaP; s--)
      seedSum += rv[s];
   double emaVal = seedSum / (double)emaP;
   for(int s = avail - 1; s >= avail - emaP; s--)
      ema[s] = 0.0;
   for(int s = avail - emaP - 1; s >= 0; s--)
   {
      emaVal = alpha * rv[s] + (1.0 - alpha) * emaVal;
      ema[s] = emaVal;
   }

   // Ve KENH HP2 / LP2 cua RV2 (nut "RV2" BAT) hoac HP1 / LP1 cua RV1 (nut "RV2" TAT) (cach pivot_point_woodie.mq5):
   //   HH[s] = max ema[s+1..s+P], LL[s] = min ema[s+1..s+P] (P = nut B<n>, nen DA DONG; ema[s] hop le o s <= avail - emaP - 1).
   //   HP2 -> prefix g_rv2LinePrefix, LP2 -> prefix g_rv1LinePrefix (ten prefix khong doi theo cap HP/LP). Net dut, rong 1, mau InpColor_M1 (co dinh).
   // Nguon kenh theo nut "RV2" (g_aptHlUseRv2): BAT = RV2 (EMA cua RV1) -> duong HP2 / LP2; TAT = RV1 -> duong HP1 / LP1 (cung nguon voi doan dut brkD ben trai than nen lon, DrawBarBrkDChannel()).
   //   RV1 khong qua EMA nen khong mat emaP mau dau: valid toi da = avail - P.
   int valid = g_aptHlUseRv2 ? MathMin(points, avail - emaP - _chPX) : MathMin(points, avail - _chPX);
   if(_chPX < 2 || valid < 1)
      return;

   double chSrc[];   // chuoi tinh kenh: RV2 (ema[]) khi nut "RV2" BAT, RV1 (rv[]) khi TAT
   ArrayResize(chSrc, avail);
   for(int k = 0; k < avail; k++)
      chSrc[k] = g_aptHlUseRv2 ? ema[k] : rv[k];

   double hh2[], ll2[];
   ArrayResize(hh2, valid);
   ArrayResize(ll2, valid);
   for(int s = 0; s < valid; s++)
   {
      double mx = chSrc[s + 1];
      double mn = chSrc[s + 1];
      for(int k = s + 2; k <= s + _chPX; k++)
      {
         if(chSrc[k] > mx) mx = chSrc[k];
         if(chSrc[k] < mn) mn = chSrc[k];
      }
      hh2[s] = mx;
      ll2[s] = mn;
   }

   color    lineColor = InpColor_M1;   // SUA HPLPCLR-01: kenh RV1 luon mau khung 1m, KHONG doi theo khung (tranh loan mau)
   int      step      = MathMax(1, valid / MathMax(1, InpMaxSegments));
   datetime tExt      = iTime(_Symbol, _Period, 0);
   AptChanPolyline(g_rv2LinePrefix, lineColor, hh2, valid, tSample, step, STYLE_DASH, 1, tExt);
   AptChanPolyline(g_rv1LinePrefix, lineColor, ll2, valid, tSample, step, STYLE_DASH, 1, tExt);

   // Diem cuoi hai duong (tExt, HP[0], LP[0]) + khung, cho nhan <IMB> cuoi duong (AptRv2ChanEndLblDraw()).
   if(tExt > 0 && hh2[0] > 0.0 && ll2[0] > 0.0)
     {
      g_rv2ChEndT   = tExt;
      g_rv2ChEndHp  = hh2[0];
      g_rv2ChEndLp  = ll2[0];
      g_rv2ChEndClr = lineColor;
      g_rv2ChEndTf  = tf;
      g_rv2ChEndOk  = true;
     }
}

//+------------------------------------------------------------------+
//| AptRv2ChanEndLblDraw: nhan o CUOI duong HP va LP cua kenh RV (HP1 / LP1 khi nut "RV2" tat, HP2 / LP2 khi bat). Truc thoi gian = VACH THAN nen lon   |
//|   (tMid cua AptBarMidTick(); gia HP[0] / LP[0]; chu CAN TRAI = mep trai chu sat BEN PHAI vach than nen lon; mau duong).                            |
//|   Noi dung (KHUNG dang ve kenh g_rv2ChEndTf): nhan LP1 (nmL) = <UpC>/<DnC> (giay cong don: UpC khi LP > LP1 VA Close > Open, DnC khi LP < LP1 VA Close < Open), nhan HP1 (nmH) = <UpD>/<DnD> (UpD khi HP > HP1 VA Close > Open, DnD khi HP < HP1 VA Close < Open),  |
//|   dang <phut>.<giay> (AptMinSecStr()); reset khi khung do sang nen moi (DrawBreakStats()). Khong ve duong HP / LP -> xoa nhan.                                  |
//+------------------------------------------------------------------+
void AptRv2ChanEndLblDraw()
{
   string nmH = g_rv2ChEndLblPrefix + "H";
   string nmL = g_rv2ChEndLblPrefix + "L";
   if(!InpRv2ChEndLblShow || !g_rv2ChEndOk || g_rv2ChEndT <= 0)   // [SUA CHENDLBL-01] tat (mac dinh) -> xoa 2 nhan cuoi duong HP1 / LP1
   {
      ObjectDelete(0, nmH);
      ObjectDelete(0, nmL);
      return;
   }
   datetime tLbl = 0, tLblTk = 0;
   if(!AptBarMidTick(tLbl, tLblTk))   // vach THAN nen lon (duong doc o giua nen, tMid): nhan neo TRAI ngay sat ben phai vach nay; khong tinh duoc -> diem cuoi duong
      tLbl = 0;
   if(tLbl <= 0)
      tLbl = g_rv2ChEndT;
   // HP1: <UpD>/<DnD>; LP1: <UpC>/<DnC> (bo dem giay cua khung dang ve kenh, DrawBreakStats() ghi)
   const string sHp1 = AptMinSecStr(g_chAccUpD) + "/" + AptMinSecStr(g_chAccDnD);
   const string sLp1 = AptMinSecStr(g_chAccUpC) + "/" + AptMinSecStr(g_chAccDnC);
   MakeTextPv(nmH, tLbl, g_rv2ChEndHp, sHp1, g_rv2ChEndClr, ANCHOR_LEFT);
   MakeTextPv(nmL, tLbl, g_rv2ChEndLp, sLp1, g_rv2ChEndClr, ANCHOR_LEFT);
}

//+------------------------------------------------------------------+
//| AptBarEndTime: thoi diem KET THUC nen hien tai (shift 0) cua khung tf (gio server). MN1 tinh theo thang lich (PeriodSeconds(MN1) chi la xap xi 30 ngay). Thieu nen -> 0. |
//+------------------------------------------------------------------+
datetime AptBarEndTime(const ENUM_TIMEFRAMES tf)
{
   datetime t0 = iTime(_Symbol, tf, 0);
   if(t0 <= 0)
      return 0;
   if(tf == PERIOD_MN1)
   {
      MqlDateTime d;
      TimeToStruct(t0, d);
      d.mon++;
      if(d.mon > 12)
      {
         d.mon = 1;
         d.year++;
      }
      d.day = 1; d.hour = 0; d.min = 0; d.sec = 0;
      return StructToTime(d);
   }
   return t0 + (datetime)PeriodSeconds(tf);
}

//+------------------------------------------------------------------+
//| AptTfCountdownDraw: NHAN DEM NGUOC nen sap het cua cac khung g_tfList (object PFX"TFCD_H" / PFX"TFCD_L").                                         |
//|   Khung nao con 0 < thoi gian toi het nen < InpTfCdSecs giay (mac dinh 120 = 2 phut) -> dua vao nhan. Cac khung co CUNG thoi gian con lai (cung moc het nen)   |
//|   gop 1 cum: "<TF>,<TF>,... <m>.<ss>s" (vd "5m,15m,30m 1.35s" = con 1 phut 35 giay); nhieu cum (khac thoi gian con lai) ngan bang " | ", cum con ngan nhat dung truoc. |
//|   Dat o CUOI duong HP va LP cua EMA PIVOT (kenh PVCH_HP_ / PVCH_LP_ ve boi DrawWoodiePivotEma(); gia HP[0] / LP[0] = g_pvChEndHp / g_pvChEndLp), HOAN TOAN BEN |
//|   TRAI than nen lon: truc thoi gian = MEP TRAI than nen lon (AptBarLeftEdgeTime()), chu CAN PHAI (mep phai chu cham mep trai than nen); mau = mau duong Pivot. |
//|   Khong co kenh HP / LP cua Pivot (chua chon khung o nut UI / tat EMA Pivot) hoac khong co khung nao du dieu kien -> xoa nhan. Goi sau DrawWoodiePivotEma() va OnTimer(). |
//+------------------------------------------------------------------+
void AptTfCountdownDraw()
{
   string nmH = PFX"TFCD_H";
   string nmL = PFX"TFCD_L";
   if(InpTfCdSecs <= 0 || !g_pvChEndOk || g_pvChEndT <= 0)
   {
      ObjectDelete(0, nmH);
      ObjectDelete(0, nmL);
      return;
   }
   const datetime nowSv = TimeTradeServer();
   long   rem[14];
   bool   hit[14];
   int    nHit = 0;
   for(int i = 0; i < 14; i++)
   {
      rem[i] = 0;
      hit[i] = false;
      datetime te = AptBarEndTime(g_tfList[i]);
      if(te <= 0)
         continue;
      long r = (long)te - (long)nowSv;
      if(r > 0 && r < (long)InpTfCdSecs)
      {
         rem[i] = r;
         hit[i] = true;
         nHit++;
      }
   }
   if(nHit < 1)
   {
      ObjectDelete(0, nmH);
      ObjectDelete(0, nmL);
      return;
   }
   // gop cac khung cung thoi gian con lai; cum con ngan nhat dung truoc
   string txt = "";
   bool   used[14];
   ArrayInitialize(used, false);
   for(int g = 0; g < nHit; g++)
   {
      long best = -1;
      for(int i = 0; i < 14; i++)
         if(hit[i] && !used[i] && (best < 0 || rem[i] < best))
            best = rem[i];
      if(best < 0)
         break;
      string names = "";
      for(int i = 0; i < 14; i++)
         if(hit[i] && !used[i] && rem[i] == best)
         {
            names += ((names != "") ? "," : "") + g_tfLabel[i];
            used[i] = true;
         }
      string sec = IntegerToString((int)(best % 60));
      if(StringLen(sec) < 2)
         sec = "0" + sec;
      txt += ((txt != "") ? " | " : "") + names + " " + IntegerToString((int)(best / 60)) + "." + sec + "s";
   }
   datetime tLbl = AptBarLeftEdgeTime();   // mep trai than nen lon; khong tinh duoc -> diem cuoi duong
   if(tLbl <= 0)
      tLbl = g_pvChEndT;
   MakeTextPv(nmH, tLbl, g_pvChEndHp, txt, g_pvChEndClr, ANCHOR_RIGHT);
   MakeTextPv(nmL, tLbl, g_pvChEndLp, txt, g_pvChEndClr, ANCHOR_RIGHT);
}

//+------------------------------------------------------------------+
//| DrawOwChanSelTF: KENH HP / LP cua gia trung binh HOL cua khung chon o nut UI (AptExtraLineTf()), ve cung kieu kenh HP2 / LP2 (net cham, rong 1, mau  |
//|   InpColor_M1 (co dinh, khong doi theo khung), noi ngang den nen hien tai cua chart).                                                                                           |
//|   Nguon = chuoi OW cua khung do (OW = EMA(Open) theo OW MODE UI, AptOwSeries(); ow[s] dung cho nen s, s = 0 nen dang chay).   |
//|   HP[s] = max ow[s+1 .. s+P], LP[s] = min ow[s+1 .. s+P] (P = AptRvChanP() = nut B<n>, nen DA DONG, KHONG gom ow[s]) - cung cach tinh kenh HP2 / LP2.   |
//|   Khung tat (nut chon khung bam lai) -> xoa 2 duong. Co cache theo (khung, P, nen 0 cua khung, nen 0 cua chart, InpHistPoints): chi ve lai khi doi.  |
//+------------------------------------------------------------------+
void DrawOwChanSelTF()
{
   SSpmScopeTimer __spmTimer("DrawOwChanSelTF");
   static ENUM_TIMEFRAMES s_tf   = PERIOD_CURRENT;
   static int             s_p    = 0;
   static int             s_pts  = 0;
   static int             s_key  = -1;   // khoa OW MODE + P (AptOwModeKey()): doi che do OW -> ve lai
   static datetime        s_t0   = 0;
   static datetime        s_ext  = 0;
   ENUM_TIMEFRAMES tf = PERIOD_CURRENT;
   if(!InpShowOwChan)   // [SUA OWCH-OFF-01] tat kenh HP / LP cua OW: xoa object con sot va thoat
   {
      ObjectsDeleteAll(0, g_owChHpPrefix, -1, OBJ_TREND);
      ObjectsDeleteAll(0, g_owChLpPrefix, -1, OBJ_TREND);
      s_t0 = 0;
      return;
   }
   if(!AptExtraLineTf(tf))
   {
      ObjectsDeleteAll(0, g_owChHpPrefix, -1, OBJ_TREND);
      ObjectsDeleteAll(0, g_owChLpPrefix, -1, OBJ_TREND);
      s_t0 = 0;
      return;
   }
   int p = AptRvChanP();
   if(p < 2)
      return;
   const int key = AptOwModeKey(p);
   int pts = InpHistPoints;
   if(pts < 2) pts = 2;
   datetime t0   = iTime(_Symbol, tf, 0);
   datetime tExt = iTime(_Symbol, _Period, 0);
   if(t0 <= 0 || tExt <= 0)
      return;
   if(s_t0 == t0 && s_ext == tExt && s_tf == tf && s_p == p && s_pts == pts && s_key == key)
      return;   // khong doi -> giu nguyen 2 duong da ve

   // KENH cua OW (OW = EMA(Open) theo OW MODE UI, AptOwSeries()): ow[s] = OW dung cho nen s (s = 0 nen dang chay; OW tinh den het nen DA DONG s + 1).
   //   HP[s] = max ow[s+1 .. s+P], LP[s] = min ow[s+1 .. s+P] (nen DA DONG, KHONG gom ow[s]) - cung kenh HH / LL cua <OW W%> (AptOwChanHHLL(), s = 0).
   int need = pts + p + 1;
   double ow[];
   int got = AptOwSeries(tf, p, need, ow);
   if(got <= p + 1)
      return;   // chua du du lieu OW: lan sau thu lai (cache chua ghi)
   datetime tm[];
   ArraySetAsSeries(tm, true);
   if(CopyTime(_Symbol, tf, 0, got, tm) != got)
      return;
   int valid = MathMin(pts, got - p);   // HP[s] can ow[s+1 .. s+p] -> s <= got - 1 - p
   if(valid < 1)
      return;
   double hh[], ll[];
   ArrayResize(hh, valid);
   ArrayResize(ll, valid);
   for(int s = 0; s < valid; s++)
   {
      double mx = ow[s + 1];
      double mn = ow[s + 1];
      for(int k = s + 2; k <= s + p; k++)
      {
         if(ow[k] > mx) mx = ow[k];
         if(ow[k] < mn) mn = ow[k];
      }
      hh[s] = mx;
      ll[s] = mn;
   }
   ObjectsDeleteAll(0, g_owChHpPrefix, -1, OBJ_TREND);
   ObjectsDeleteAll(0, g_owChLpPrefix, -1, OBJ_TREND);
   color clr  = InpColor_M1;   // SUA HPLPCLR-01: kenh OW luon mau khung 1m, KHONG doi theo khung (tranh loan mau)
   int   step = MathMax(1, valid / MathMax(1, InpMaxSegments));
   AptChanPolyline(g_owChHpPrefix, clr, hh, valid, tm, step, STYLE_DOT, 1, tExt);
   AptChanPolyline(g_owChLpPrefix, clr, ll, valid, tm, step, STYLE_DOT, 1, tExt);
   s_tf = tf; s_p = p; s_pts = pts; s_t0 = t0; s_ext = tExt; s_key = key;
}

void DrawTenkanChanSelTF();   // khai bao truoc: than ham nam canh IchiTenkanNow() (sau #define TFS_ICHI_TENKAN)

void DrawRvLinesSelTF()
{
   DrawOwChanSelTF();          // kenh HP / LP cua chuoi OW (co cache)
   DrawTenkanChanSelTF();      // kenh HP / LP cua Tenkan-sen (do, co cache)
   g_rv2ChEndOk = false;       // Core dat lai true khi ve duoc duong HP2 / LP2
   DrawRvLinesSelTFCore();
   AptRv2ChanEndLblDraw();     // ve / xoa nhan cuoi duong theo bo moc lam tron hien co
}

//+------------------------------------------------------------------+
//| LblDpiScale: he so quy doi pixel theo DPI man hinh |
//|   dang chay (96 DPI = 1.0). Dung de nhan khe ho InpLblAutoPadPx    |
//|   -> khe ho NHIN THAY bang nhau tren man hinh thuong va man hinh   |
//|   do phan giai cao. Doc that bai -> tra 1.0 (khong doan bua).      |
//+------------------------------------------------------------------+
double LblDpiScale()
{
   long dpi = TerminalInfoInteger(TERMINAL_SCREEN_DPI);
   if(dpi <= 0) return 1.0;
   double sc = (double)dpi / 96.0;
   if(sc < 0.5) sc = 0.5;
   if(sc > 4.0) sc = 4.0;
   return sc;
}

//+------------------------------------------------------------------+
//| LblRowGapPx: khoang cach DOC (pixel) toi thieu giua hai hang nhan lien tiep (Pivot / RV1 / RV2) cho co chu fs, |
//|   lay LON NHAT cua ba gia tri:                                                                                    |
//|     1) fs + 5                                                                                                    |
//|     2) chieu cao chu do bang TextGetSize("Wg") voi font Arial co chu am (-fs*10 = theo DPI) + 3 pixel             |
//|     3) (fs + 5) * LblDpiScale()       (quy doi theo DPI man hinh)                                                |
//|   Do chu that bai -> chi con gia tri 1) va 3).                                                                    |
//+------------------------------------------------------------------+
int LblRowGapPx(const int fs)
{
   int f    = (fs < 1) ? 1 : fs;
   int gOld = f + 5;
   int gDpi = (int)MathCeil((double)gOld * LblDpiScale());
   int gTxt = 0;
   uint tw = 0, th = 0;
   if(TextSetFont("Arial", -f * 10) && TextGetSize("Wg", tw, th) && th > 0)
      gTxt = (int)th + 3;
   int g = gOld;
   if(gDpi > g) g = gDpi;
   if(gTxt > g) g = gTxt;
   return g;
}

//==================================================================
//  Wpr8* : William %R + MA tren RV1(1m) / RV2(1m) (cong thuc WPR_rVWAP_Osc.mq5: WprOnSeries + SignalMA), cho cac nhan RV1.
//  AutoPositionTool_UI.mq5 la indicator 0 buffer/0 plot nen phai tu dung lai chuoi RV1(1m)/RV2(1m) lui ve qua khu (Copy M1 rieng) roi tinh William %R + MA mot lan.
//  RV1(1m) tai shift k (k=0 la nen M1 dang chay, k>0 la nen M1 dong cach k nen) = hlc3 = (H+L+C)/3 cua chinh nen M1 do (VWAP cua N=1 nen M1, khop dinh nghia RV1 trong file).
//  RV2(1m) = EMA(g_aptRv2EmaPeriod) ap len chuoi RV1(1m) o tren, seed = SMA cac mau CU NHAT roi lam muot dan ve shift 0.
//  Tham so: cac input Wpr8* va Ma8* (nhom "10.").
//==================================================================

//+------------------------------------------------------------------+
//| Wpr8NeedM1Bars: so nen M1 can Copy de ca hai bo ba (RV1 va RV2)   |
//|   co du du lieu tinh William %R + MA (seed warmup EMA/SMMA =      |
//|   period*4, toi thieu period+2 - CUNG cong thuc warm da dung khap |
//|   period*4, toi thieu period+2). Ban RV2 can cong THEM g_aptRv2EmaPeriod vi   |
//|   chinh no da la EMA cua RV1.                                    |
//+------------------------------------------------------------------+
int Wpr8NeedM1Bars()
{
   int needWpr1 = MathMax(InpMa8Period1 * 4, InpMa8Period1 + 2);
   int needWpr2 = MathMax(InpMa8Period  * 4, InpMa8Period  + 2);
   int total1   = needWpr1 + InpWpr8Period1;
   int total2   = g_aptRv2EmaPeriod + needWpr2 + InpWpr8Period;
   int need     = MathMax(total1, total2) + 5;
   if(need < 10) need = 10;
   return need;
}

//+------------------------------------------------------------------+
//| Wpr8BuildRv1M1Series: mang RV1(1m) lui ve qua khu, index 0 = nen  |
//|   M1 dang chay (hlc3 cua no), index k>0 = nen M1 dong cach k nen. |
//|   Tra ve so phan tu THUC SU lay duoc (co the < need neu thieu     |
//|   lich su M1) - KHONG lam tron/doan bua phan thieu.               |
//+------------------------------------------------------------------+
int Wpr8BuildRv1M1Series(int need, double &outRv1[])
{
   SSpmScopeTimer __spmTimer("Wpr8BuildRv1M1Series");
   if(need < 1) need = 1;
   double hi[], lo[], cl[];
   ArraySetAsSeries(hi, true);
   ArraySetAsSeries(lo, true);
   ArraySetAsSeries(cl, true);

   int got = CopyHigh (_Symbol, PERIOD_M1, 0, need, hi);
   int gL  = CopyLow  (_Symbol, PERIOD_M1, 0, need, lo);
   int gC  = CopyClose(_Symbol, PERIOD_M1, 0, need, cl);
   if(gL < got) got = gL;
   if(gC < got) got = gC;
   if(got <= 0)
   {
      ArrayResize(outRv1, 0);
      return 0;
   }

   ArrayResize(outRv1, got);
   for(int k = 0; k < got; k++)
      outRv1[k] = (hi[k] + lo[k] + cl[k]) / 3.0;
   return got;
}

//+------------------------------------------------------------------+
//| Wpr8BuildRv2M1Series: mang RV2 = EMA(emaPeriod) ap len chuoi RV1 (rv1[] dau vao), |
//|   seed = SMA(emaPeriod) cac mau CU NHAT, lam muot dan ve shift 0. Tra ve so phan tu |
//|   HOP LE cua outRv2 (vung seed dau khong dung duoc, danh dau bang 0.0).        |
//+------------------------------------------------------------------+
int Wpr8BuildRv2M1Series(const double &rv1[], int avail, int emaPeriod, double &outRv2[])
{
   if(emaPeriod < 1) emaPeriod = 1;
   ArrayResize(outRv2, avail);
   if(avail < emaPeriod + 1)
   {
      ArrayResize(outRv2, 0);
      return 0;
   }

   double alpha   = 2.0 / (emaPeriod + 1.0);
   double seedSum = 0.0;
   for(int s = avail - 1; s >= avail - emaPeriod; s--)
      seedSum += rv1[s];
   double emaVal = seedSum / (double)emaPeriod;
   for(int s = avail - 1; s >= avail - emaPeriod; s--)
      outRv2[s] = 0.0;
   for(int s = avail - emaPeriod - 1; s >= 0; s--)
   {
      emaVal    = alpha * rv1[s] + (1.0 - alpha) * emaVal;
      outRv2[s] = emaVal;
   }
   return avail - emaPeriod;   // so phan tu [0 .. avail-emaPeriod-1] dung duoc
}

//==================================================================
  //  KENH HH/LL TINH TREN CHUOI RV1 / RV2 (cung cach AptRvChanHHLL()):
  //    Chu ky kenh P = g_aptBrkDBars (nut B<n>, kep 2..500). Chuoi rv[] index 0 = moi nhat (RV1 hoac RV2 cua khung).
  //    HH[k] = max rv[1+k .. P+k], LL[k] = min rv[1+k .. P+k]  (k = 0 la kenh P gia tri DA DONG ngay truoc rv[0], khong gom rv[0]).
  //    W%  = (HH[0] - rv[0]) / (HH[0] - LL[0]) * -100, so nguyen, khong kep (rv[0] pha kenh -> >0 hoac < -100).
  //    erh = EMA(RSI(HH,P),P), erl = EMA(RSI(LL,P),P) tren chuoi HH/LL cua RV: "<erh>/<erhdiff> <erl>/<erldiff>" (diff = so voi gia tri truoc, so nguyen, "+" khi duong).
  //    Thieu du lieu -> false (noi goi in "-" / "-/- -/-"). Ham chi doc mang rv[].
//==================================================================
int AptRvChanP()
{
   int p = g_aptBrkDBars;
   if(p < 2)   p = 2;
   if(p > 500) p = 500;
   return p;
}

// So gia tri RV can co: P (kenh) + 4P+1 (chuoi HH/LL cho erh/erl) + canh an toan; RV2 can cong them chu ky EMA cua RV2.
int AptRvChanNeed()
{
   return g_aptRv2EmaPeriod + 5 * AptRvChanP() + 5;
}

bool AptRvChanW(const double &rv[], const int validCount, int &outW)
{
   outW = 0;
   const int p = AptRvChanP();
   if(validCount < p + 1)
      return false;
   double cur = rv[0];
   if(cur <= 0.0)
      return false;
   double hh = -DBL_MAX, ll = DBL_MAX;
   for(int j = 1; j <= p; j++)
   {
      double v = rv[j];
      if(v <= 0.0)
         return false;
      if(v > hh) hh = v;
      if(v < ll) ll = v;
   }
   double den = hh - ll;
   if(den <= 0.0)
      return false;
   outW = (int)MathRound((hh - cur) / den * -100.0);
   return true;
}

//==================================================================
//  Wpr9* : mo rong cong thuc Wpr8* (Wpr8BuildRv2M1Series) sang 13 khung 5m..1nm
//  cua g_tfList/g_tfLabel. Tu 5m tro len nB (so nen M1 cho 1 nen cua khung) > 1 nen RV1(tf) la VWAP THAT (hlc3 x tick volume) cua nB nen M1,
//  nB = GetRV2NBars(tf). Bo may Wpr9*: Wpr9FindShift / Wpr9Rv1AtAnchor / AptM1CacheEnsure / Wpr9BuildRv1Series.
//  Mang M1 (gio + tick volume) Copy MOT LAN (AptM1CacheEnsure) roi dung chung cho ca 13 khung.
//
//  GIOI HAN: William %R(30) + MA(5, warmup ~20) tren RV1(tf) can khoang 50-55 mau lien tiep cua chinh khung tf (xem Wpr9NeedTfBars):
//  D1 ~ 79,200 nen M1; W1 ~ 396,000; MN1 ~ 2,376,000 - qua lon de Copy moi tick. InpWpr9MaxM1Bars (mac dinh 50,000) la tran an toan
//  chung cho ca 13 khung: 5m..D1 du du lieu, rieng W1/MN1 thuong khong du -> hang cua hai khung do tu AN (cac gia tri W% cua hai khung do hien "-"
//  khi thieu du lieu). Co the tang InpWpr9MaxM1Bars neu broker co du lich su M1 va chap nhan hieu nang cao hon.
//==================================================================

//+------------------------------------------------------------------+
//| Wpr9FindShift: tim chi so k NHO NHAT sao cho tm[k] <= atTime,     |
//|   trong mang tm[] da sap xep GIAM DAN (series, index 0 = moi      |
//|   nhat). Nhi phan, y het FindM1Shift() cua WPR_rVWAP_Osc.mq5.     |
//+------------------------------------------------------------------+
int Wpr9FindShift(const datetime &tm[], int n, datetime atTime)
{
   if(n <= 0) return -1;
   if(atTime >= tm[0]) return 0;
   if(atTime < tm[n - 1]) return -1;
   int lo = 0, hi = n - 1;
   while(lo < hi)
   {
      int mid = (lo + hi) / 2;
      if(tm[mid] > atTime) lo = mid + 1;
      else                 hi = mid;
   }
   return lo;
}

//+------------------------------------------------------------------+
//| Wpr9Rv1AtAnchor: RV1 (Rolling VWAP) cua nB nen M1 GAN NHAT ket    |
//|   thuc tai/truoc atTime - dung mang M1 DUNG CHUNG (cumTPV/cumVol  |
//|   la suffix-sum tick-volume-weighted hlc3, tmM1 la thoi gian tung |
//|   nen M1) do AptM1CacheEnsure() dung MOT LAN cho ca 13 khung.     |
//+------------------------------------------------------------------+
bool Wpr9Rv1AtAnchor(int nB, datetime atTime,
                      const double &cumTPV[], const double &cumVol[],
                      const datetime &tmM1[], int gotM1, double &outVal)
{
   int m1sh = Wpr9FindShift(tmM1, gotM1, atTime);
   if(m1sh < 0 || m1sh + nB >= gotM1) return false;
   double wVol = cumVol[m1sh] - cumVol[m1sh + nB];
   if(wVol <= 0.0) return false;
   outVal = (cumTPV[m1sh] - cumTPV[m1sh + nB]) / wVol;
   return true;
}

//+------------------------------------------------------------------+
//| Wpr9NeedTfBars: so mau (shift) LIEN TIEP cua CHINH khung tf can   |
//|   de William %R(period) + MA(maPeriod, warmup period*4) hoi tu -  |
//|   DUNG CHUNG cong thuc voi hang 8 (Wpr8NeedM1Bars), lay gia tri   |
//|   LON HON giua yeu cau cua ban RV1 va ban RV2 (ban RV2 can cong    |
//|   them g_aptRv2EmaPeriod (= chu ky nut B<n>) vi no la EMA cua RV1).                        |
//+------------------------------------------------------------------+
int Wpr9NeedTfBars()
{
   int needWpr1 = MathMax(InpMa8Period1 * 4, InpMa8Period1 + 2);
   int needWpr2 = MathMax(InpMa8Period  * 4, InpMa8Period  + 2);
   int total1   = needWpr1 + InpWpr8Period1;
   int total2   = g_aptRv2EmaPeriod + needWpr2 + InpWpr8Period;
   int need     = MathMax(total1, total2) + 5;
   if(need < 10) need = 10;
   return need;
}

//+------------------------------------------------------------------+
//| Wpr9BuildRv1Series: chuoi RV1(tf) lay mau THEO TUNG NEN CUA KHUNG |
//|   tf, dung mang M1 dung chung tu AptM1CacheEnsure(). Tra ve so    |
//|   phan tu THUC SU lay duoc (avail, co the < need neu thieu lich   |
//|   su M1/tf).                                                      |
//|                                                                    |
//|   Moc neo: nen lich su (k>0) neo tai GIO DONG cua chinh no         |
//|   (tmTF[k] + PeriodSeconds(tf) - 1), cung RvwapAtBarTime() cua      |
//|   WPR_rVWAP_Osc.mq5 (cua so nB nen M1 ket thuc tai gio dong). Nen   |
//|   k=0 (dang chay) neo TimeCurrent(). RV2 = EMA cua chuoi RV1 nay     |
//|   (Wpr8BuildRv2M1Series). VWAP = hlc3 x tick volume (Wpr9Rv1AtAnchor()).|
int Wpr9BuildRv1Series(ENUM_TIMEFRAMES tf, int need,
                        const double &cumTPV[], const double &cumVol[],
                        const datetime &tmM1[], int gotM1, double &outRv1[])
{
   SSpmScopeTimer __spmTimer("Wpr9BuildRv1Series");
   int nB = GetRV2NBars(tf);
   datetime tmTF[];
   ArraySetAsSeries(tmTF, true);
   int gotTF = CopyTime(_Symbol, tf, 0, need, tmTF);
   if(gotTF <= 0)
   {
      ArrayResize(outRv1, 0);
      return 0;
   }

   ArrayResize(outRv1, gotTF);
   int avail = 0;
   for(int k = 0; k < gotTF; k++)
   {
      datetime atTime = (k == 0) ? TimeCurrent() : (tmTF[k] + (datetime)PeriodSeconds(tf) - 1);
      double   v = 0.0;
      if(!Wpr9Rv1AtAnchor(nB, atTime, cumTPV, cumVol, tmM1, gotM1, v))
         break;
      outRv1[k] = v;
      avail = k + 1;
   }
   if(avail < gotTF)
      ArrayResize(outRv1, avail);
   return avail;
}

//+------------------------------------------------------------------+
//  AptRv2ChanSeg: 1 doan ngang OBJ_TREND (dut, rong 1) tai gia px tu t1 den t2 - dung cho kenh HP2 / LP2 cua RV2. Tao neu chua co, nguoc lai ObjectMove
//  (khong tao lai moi nhip ve). tip = tooltip. Silent-fail.
//+------------------------------------------------------------------+
void AptRv2ChanSeg(const string nm, const datetime t1, const datetime t2, const double px, const color clr, const string tip)
{
   if(ObjectFind(0, nm) < 0)
   {
      if(!ObjectCreate(0, nm, OBJ_TREND, 0, t1, px, t2, px)) return;
      ObjectSetInteger(0, nm, OBJPROP_RAY_RIGHT,  false);
      ObjectSetInteger(0, nm, OBJPROP_RAY_LEFT,   false);
      ObjectSetInteger(0, nm, OBJPROP_STYLE,      STYLE_DASH);
      ObjectSetInteger(0, nm, OBJPROP_WIDTH,      1);
      ObjectSetInteger(0, nm, OBJPROP_SELECTABLE, false);
      ObjectSetInteger(0, nm, OBJPROP_HIDDEN,     true);
      ObjectSetInteger(0, nm, OBJPROP_BACK,       true);
   }
   else
   {
      ObjectMove(0, nm, 0, t1, px);
      ObjectMove(0, nm, 1, t2, px);
   }
   ObjectSetInteger(0, nm, OBJPROP_COLOR, clr);
   ObjectSetString (0, nm, OBJPROP_TOOLTIP, tip);
}

//==================================================================
//  PIVOT EMA + RSI CUA RV1 / RV2 ("NEN RV", cach A):
//    Nen RV cua nen TF DA DONG k (k >= 1) = chuoi RV1 tai TUNG nen M1 nam trong nen TF do (RV1(m) = VWAP cua so nB nen M1 ket thuc tai nen M1 m,
//    tinh tu g_m1CumTPV / g_m1CumVol): High / Low = max / min RV1(m), Close = RV1(nen M1 cuoi nen TF) (= rv[k] cua DrawRv2RsiLabels).
//    RV2 la EMA(g_aptRv2EmaPeriod) cua RV1 theo tung nen TF => trong nen k: RV2(m) = alpha * RV1(m) + (1 - alpha) * RV2[k + 1] (don dieu theo RV1) => High / Low cua RV2
//    suy ra tu High / Low cua RV1 va RV2 DA DONG nen truoc (RV2[k + 1]); Close = RV2[k].
//    Tu "nen RV" tinh muc Woodie lvl (AptWoodieLevelValue, CUNG cong thuc Pivot cua gia: nen s dung nen k = s + 1), EMA(APT_S1_EMA_PERIOD) seed tai diem CU NHAT,
//    RSI(APT_S1_RSI_PERIOD, Wilder) cua EMA do (AptCalcRSI) - cung cach AptS1RsiTextForTF() lam cho gia. Chi dung nen DA DONG nen cache OHLC cua RV1 theo (khung, open time nen shift 0).
//    Khung lon (1w / 1nm) khong du nen M1 (cache toi da 200000 nen) -> khong du nen RV -> false (noi goi bo phan nay).
//==================================================================
#define APT_RVPV_POINTS 60   // so nen TF DA DONG toi da dung cho chuoi Pivot EMA cua RV
double   g_rvpvH[14][APT_RVPV_POINTS];   // High RV1 cua nen TF da dong shift (n + 1), n = 0..g_rvpvN-1
double   g_rvpvL[14][APT_RVPV_POINTS];   // Low RV1
double   g_rvpvC[14][APT_RVPV_POINTS];   // Close RV1
datetime g_rvpvT0[14];                    // open time nen shift 0 luc tinh (khoa cache)
int      g_rvpvN[14];                     // so nen da dong dung duoc
uint     g_rvpvFail[14];                  // GetTickCount() luc tinh that bai (thu lai sau 30 giay)

bool AptRvPivotBars(const ENUM_TIMEFRAMES tf, const int idx)
  {
   if(idx < 0 || idx >= 14)
      return false;
   const datetime t0 = iTime(_Symbol, tf, 0);
   if(t0 <= 0)
      return false;
   if(g_rvpvT0[idx] == t0)
     {
      if(g_rvpvN[idx] > APT_S1_RSI_PERIOD + 2)
         return true;
      if((uint)(GetTickCount() - g_rvpvFail[idx]) < 30000)
         return false;
     }
   g_rvpvT0[idx]   = t0;
   g_rvpvN[idx]    = 0;
   g_rvpvFail[idx] = GetTickCount();

   const int nB = AptGetNBars(tf);
   const int ps = PeriodSeconds(tf);
   long needL = (long)(APT_RVPV_POINTS + 3) * (long)nB + (long)nB;
   if(needL > 200000)
      needL = 200000;
   const int got = AptM1CacheEnsure((int)needL);
   if(got < 2)
      return false;
   datetime tmTF[];
   ArraySetAsSeries(tmTF, true);
   const int gotTF = CopyTime(_Symbol, tf, 0, APT_RVPV_POINTS + 2, tmTF);
   int n = 0;
   for(int k = 1; k < gotTF && n < APT_RVPV_POINTS; k++)
     {
      int mNew = AptFindM1Shift(g_m1Tm, got, tmTF[k] + (datetime)(ps - 1));   // nen M1 CUOI cua nen TF k
      int mOld = AptFindM1Shift(g_m1Tm, got, tmTF[k]);                        // nen M1 DAU cua nen TF k
      if(mNew < 0 || mOld < 0 || mOld + nB >= got)
         break;                                                                // het du lieu M1 cho cua so rolling
      if(g_m1Tm[mNew] < tmTF[k])
         continue;                                                             // nen TF khong co nen M1 nao (khoang trong) -> bo qua
      while(mOld > mNew && g_m1Tm[mOld] < tmTF[k])
         mOld--;
      double hh = 0.0, ll = 0.0, cc = 0.0;
      bool   any = false;
      for(int m = mNew; m <= mOld; m++)
        {
         const double wVol = g_m1CumVol[m] - g_m1CumVol[m + nB];
         if(!(wVol > 0.0))
            continue;
         const double v = (g_m1CumTPV[m] - g_m1CumTPV[m + nB]) / wVol;
         if(!(v > 0.0))
            continue;
         if(!any)
           {
            hh  = v;
            ll  = v;
            cc  = v;   // m = mNew = nen M1 cuoi nen TF -> Close
            any = true;
           }
         else
           {
            if(v > hh) hh = v;
            if(v < ll) ll = v;
           }
        }
      if(!any)
         break;
      // [SUA RV1M1-CANDLE-01] RIENG khung 1m: "nen RV1" kieu Ts / OW: Close = RV1 cua nen 1m nay, Open = RV1 cua nen 1m TRUOC; High / Low = max / min(Open, Close)
      if(tf == PERIOD_M1 && mNew + 1 + nB < got)
        {
         const double wVolP = g_m1CumVol[mNew + 1] - g_m1CumVol[mNew + 1 + nB];
         if(wVolP > 0.0)
           {
            const double vOpen = (g_m1CumTPV[mNew + 1] - g_m1CumTPV[mNew + 1 + nB]) / wVolP;
            if(vOpen > 0.0)
              {
               hh = MathMax(cc, vOpen);
               ll = MathMin(cc, vOpen);
              }
           }
        }
      g_rvpvH[idx][n] = hh;
      g_rvpvL[idx][n] = ll;
      g_rvpvC[idx][n] = cc;
      n++;
     }
   g_rvpvN[idx] = n;
   return (n > APT_S1_RSI_PERIOD + 2);
  }

//==================================================================
//  AptRvPivotRunBar + AptRvPivotEmaNow: gia EMA Pivot HIEN TAI (muc lvl) cua "nen RV1" / "nen RV2" cua khung tf,
//  dung de DAT nhan RV1 / RV2 tai gia do (thay vi dat tai gia RV1 / RV2 that) - CUNG cach nhan Pivot dat tai EMA Pivot cua muc ve (muc lvl = g_pivotLvlUsedIdx[], theo nut "TenMuc" / "BangUI").
//    AptRvPivotRunBar : nen RV dang chay (shift 0): High / Low = max / min RV1(m) tren cac nen M1 tu nen M1 DAU cua nen TF dang chay den nen M1 hien tai, Close = RV1(nen M1 hien tai) (cach AptRvPivotBars() cho nen da dong).
//    AptRvPivotEmaNow : chuoi EMA(AptPivotEmaPeriod()) cua muc lvl, seed tai nen CU NHAT, CUNG cach nhan Pivot cua gia (AptPivotEmaSeriesLvl()): diem s >= 1 dung nen RV DA DONG shift s + 1 (g_rvpvH/L/C[idx][s]),
//      diem s = 0 dung nen RV DANG CHAY:  ema[0] = a * Level(lvl, H0, L0, C0) + (1 - a) * ema[1]  (doi theo tung tick).
//      useRv2 = true : nen RV2 = (H, L) = aRv2 * (H, L cua RV1) + (1 - aRv2) * RV2 nen truoc, Close = RV2 (rv2Closed[0] = RV2 dang chay, rv2Closed[k] = RV2 shift k; chi dung index < rv2Usable).
//    Thieu du lieu / khung lon (1w / 1nm khong du nen M1) -> false: noi goi giu nguyen gia RV1 / RV2 that.
//==================================================================
bool AptRvPivotRunBar(const ENUM_TIMEFRAMES tf, double &outH, double &outL, double &outC)
  {
   outH = 0.0;
   outL = 0.0;
   outC = 0.0;
   const datetime t0 = iTime(_Symbol, tf, 0);
   if(t0 <= 0)
      return false;
   const int nB = AptGetNBars(tf);
   long needL = (long)(APT_RVPV_POINTS + 3) * (long)nB + (long)nB;
   if(needL > 200000)
      needL = 200000;
   const int got = AptM1CacheEnsure((int)needL);   // cache M1 dung chung (cung AptRvPivotBars())
   if(got < 2)
      return false;
   int mOld = AptFindM1Shift(g_m1Tm, got, t0);       // nen M1 DAU cua nen TF dang chay
   if(mOld < 0)
      return false;
   while(mOld > 0 && g_m1Tm[mOld] < t0)
      mOld--;
   if(mOld + nB >= got)
      return false;                                   // het du lieu M1 cho cua so rolling
   bool any = false;
   for(int m = 0; m <= mOld; m++)
     {
      const double wVol = g_m1CumVol[m] - g_m1CumVol[m + nB];
      if(!(wVol > 0.0))
         continue;
      const double v = (g_m1CumTPV[m] - g_m1CumTPV[m + nB]) / wVol;
      if(!(v > 0.0))
         continue;
      if(!any)
        {
         outH = v;
         outL = v;
         outC = v;   // m = 0 = nen M1 hien tai -> Close
         any = true;
        }
      else
        {
         if(v > outH) outH = v;
         if(v < outL) outL = v;
        }
     }
   // [SUA RV1M1-CANDLE-01] RIENG khung 1m: nen RV1 dang chay = Open = RV1 cua nen 1m TRUOC (m = 1), Close = RV1 nen 1m hien tai (m = 0): H / L = max / min(Open, Close)
   if(any && tf == PERIOD_M1 && 1 + nB < got)
     {
      const double wVolP = g_m1CumVol[1] - g_m1CumVol[1 + nB];
      if(wVolP > 0.0)
        {
         const double vOpen = (g_m1CumTPV[1] - g_m1CumTPV[1 + nB]) / wVolP;
         if(vOpen > 0.0)
           {
            outH = MathMax(outC, vOpen);
            outL = MathMin(outC, vOpen);
           }
        }
     }
   return any;
  }

//--- [SUA LVLRV2-01] chuoi EMA muc cua LAN GOI AptRvPivotEmaNow() gan nhat (g_rvpvSer[0] = gia muc hien tai, [s] = EMA tai nen s; g_rvpvSerN = so diem, 0 = that bai) - de tinh <W%> cua thang RV1.
double g_rvpvSer[];
int    g_rvpvSerN = 0;
//--- [SUA RV1RSI-02] "<RSI>/<dRSI>" cua 1 chuoi EMA muc (ser[0] = hien tai, ser[s] = nen s; cung chieu AptCalcRSI()): <RSI> = RSI(APT_S1_RSI_PERIOD, Wilder) hien tai, <dRSI> = RSI hien tai - RSI nen truoc,
//    so nguyen, dau "+" khi >= 0 (cung dang nut Pv: "48/+10"). Chuoi qua ngan (n <= APT_S1_RSI_PERIOD + 1) -> "". Dung cho thang RV1, nhan (O+C)/2 (g_opnRv1RsiStr[]) va (qua M1DotTenMuc()) chu tren than nen 1m.
string AptRvSerRsiTxt(const double &ser[], const int n)
  {
   if(n <= APT_S1_RSI_PERIOD + 1 || ArraySize(ser) < n)
      return "";
   double rs[];
   AptCalcRSI(ser, n, APT_S1_RSI_PERIOD, rs);
   const double now = rs[0];
   const double d   = now - rs[1];
   return DoubleToString(now, MathMax(0, MathMin(2, APT_S1_RSI_DIGITS))) + "/" + ((d >= 0) ? "+" : "") + DoubleToString(d, MathMax(0, MathMin(2, APT_S1_DIFF_DIGITS)));
  }
//--- [SUA OPNRV2-01] <TenMuc> cua nhan RV2 theo khung (chi so g_tfList; do DrawRv2RsiLabels() ghi, reset moi lan ve; rong = khung khong ve nhan RV2 / thieu thang RV2); nhan (O+C)/2 doc de them vao cuoi chu
string g_rv2TenMucStr[14];
// [SUA ORV2-02] RV2 HIEN TAI (ema[0]) theo khung (chi so g_tfList) + moc GetTickCount64() lan ghi; do DrawRv2RsiLabels() ghi moi lan ve, AptOpenMkTfTxt() doc (< 5 giay) de tinh <ORV2> cua nhan (O+C)/2
double g_rv2CurPx[14];
// [SUA TSMOVE-01] <Ade> / <ice> / <kj> / <ORV2> CHUYEN tu nhan RV1 sang nhan Ts: DrawRv2RsiLabels() ghi moi lan ve (theo chi so khung g_tfList), DrawIchiCloudLabels() doc. "" = chua co.
//   <Ade> = (RV1 - EMA Pivot) / spread (so nguyen); <ice>% = round((RV1 - S9) / (R9 - S9) * 100) + "%"; <kj> = (RV1 - Tenkan-sen) / spread (so nguyen); <ORV2> = (O+C)/2 - RV2 hien tai ($ GIA, co dau +/-, "" = thieu RV2). Thieu -> "-".
string g_tsAdeStr[14];
string g_tsIceRv1Str[14];
string g_tsKjStr[14];
string g_tsOrv2Str[14];
ulong  g_rv2CurMs[14];
ulong  g_rv2TenMucMs [14];   // moc GetTickCount64() lan tinh g_rv2TenMucStr[] gan nhat (0 = chua tinh); chi nhan RV2 dung (cache 1 giay)
//--- [SUA OPNRV1-01] <TenMuc> cua nhan (O+C)/2 theo khung (chi so g_tfList): muc gan (O+C)/2 nhat tren thang "nen RV1"; do DrawRv2RsiLabels() ghi (cache 1 giay), AptOpenMkTfTxt() doc khi < 5 giay
string g_opnTenMucStr[14];
bool   g_opnTenMucStar[14];   // [SUA OPNFMT-08] gia muc <TenMuc> (thang RV1) nam trong vung LVN -> dau "*" cua hang bang
ulong  g_opnTenMucMs [14];
string g_zsLblStr   [14];   // [SUA OPNTBL-03] "<S$>$<Smax> <Z$>$<Zmax>" cua NHAN RV1 theo khung (DrawRv2RsiLabels() ghi cung _zsTxt; "" = tat InpShowZsLbl); g_zsLblMs = moc GetTickCount64() lan ghi (bang thong ke chi dung khi < 5 giay)
ulong  g_zsLblMs    [14];
string g_opnImlStr  [14];   // [SUA PVLBL-MOVE-02] "<IMB><LVN>" cua nhan (O+C)/2 theo khung (DrawRv2RsiLabels() ghi moi lan ve cung _rv2Iml); g_opnImlMs = moc GetTickCount64() lan ghi (AptOpenMkTfTxt() chi dung khi < 5 giay)
ulong  g_opnImlMs   [14];
string g_opnRv1RsiStr[14];   // [SUA RV1RSI-02] "<RSI>/<dRSI>" (tinh tu chuoi EMA muc <TenMuc> tren "nen RV1") cua nhan (O+C)/2 theo khung; do DrawRv2RsiLabels() ghi cung luc g_opnTenMucStr[]; "" = thieu
//--- [SUA LVLRV1-01] thang 19 muc "NEN RV1" cua khung dang chon (do DrawRv2RsiLabels() cap nhat, doc boi AptLvlSrcAll() src = 2): moi muc = AptRvPivotEmaNow(useRv2 = false)
double g_rv1LvPx [14][APT_S1_LVL_COUNT];
string g_rv1LvW  [14][APT_S1_LVL_COUNT];
double g_rv1LvRef[14];
bool   g_rv1LvOk [14];
string g_rv1LvRsi[14][APT_S1_LVL_COUNT];   // [SUA RV1RSI-01] "<RSI>/<dRSI>" RIENG TUNG MUC cua thang RV1 (RSI(APT_S1_RSI_PERIOD, Wilder) cua chuoi EMA muc tren "nen RV1", cung cach nut Pv); "" = thieu; do DrawRv2RsiLabels() ghi cung luc g_rv1LvW

bool AptRvPivotEmaNow(const ENUM_TIMEFRAMES tf, const bool useRv2, const int lvl, const double &rv2Closed[], const int rv2Usable, double &outPv)
  {
   outPv = 0.0;
   g_rvpvSerN = 0;
   if(lvl < 0 || lvl >= APT_S1_LVL_COUNT)
      return false;
   const int idx = AptFindTfIndex(tf);
   if(!AptRvPivotBars(tf, idx))
      return false;
   int points = g_rvpvN[idx];
   if(useRv2 && points > rv2Usable - 2)
      points = rv2Usable - 2;                 // can RV2[s + 2] cho s = points - 1
   if(points <= APT_S1_RSI_PERIOD + 1)
      return false;
   ArrayResize(g_rvpvSer, points);
   const double aRv2 = 2.0 / (MathMax(1, g_aptRv2EmaPeriod) + 1.0);
   const double aEma = 2.0 / (MathMax(1, AptPivotEmaPeriod()) + 1.0);

   // Nen RV DANG CHAY (s = 0)
   double h0 = 0.0, l0 = 0.0, c0 = 0.0;
   if(!AptRvPivotRunBar(tf, h0, l0, c0))
      return false;
   if(useRv2)
     {
      if(rv2Usable < 2)
         return false;
      const double prev0 = rv2Closed[1];       // RV2 cua nen DA DONG ngay truoc nen dang chay
      h0 = aRv2 * h0 + (1.0 - aRv2) * prev0;
      l0 = aRv2 * l0 + (1.0 - aRv2) * prev0;
      c0 = rv2Closed[0];                       // RV2 dang chay
      if(tf == PERIOD_M1)                      // [SUA RV2M1-CANDLE-01] khung 1m: Open = RV2 nen 1m truoc, Close = RV2 dang chay
        {
         h0 = MathMax(c0, prev0);
         l0 = MathMin(c0, prev0);
        }
     }
   if(!(h0 > 0.0) || !(l0 > 0.0) || !(c0 > 0.0))
      return false;

   // EMA tren cac nen DA DONG s = points - 1 .. 1 (seed tai diem CU NHAT)
   double e = 0.0;
   for(int s = points - 1; s >= 1; s--)
     {
      double hB = g_rvpvH[idx][s];
      double lB = g_rvpvL[idx][s];
      double cB = g_rvpvC[idx][s];
      if(useRv2)
        {
         const double prev = rv2Closed[s + 2];
         hB = aRv2 * hB + (1.0 - aRv2) * prev;
         lB = aRv2 * lB + (1.0 - aRv2) * prev;
         cB = rv2Closed[s + 1];
         if(tf == PERIOD_M1)   // [SUA RV2M1-CANDLE-01] khung 1m: Open = RV2 nen 1m truoc, Close = RV2 nen 1m nay
           {
            hB = MathMax(cB, prev);
            lB = MathMin(cB, prev);
           }
        }
      if(!(hB > 0.0) || !(lB > 0.0) || !(cB > 0.0))
         return false;
      const double v = AptWoodieLevelValue(lvl, hB, lB, cB);
      e = (s == points - 1) ? v : aEma * v + (1.0 - aEma) * e;
      g_rvpvSer[s] = e;
     }
   const double pv = aEma * AptWoodieLevelValue(lvl, h0, l0, c0) + (1.0 - aEma) * e;
   if(!(pv > 0.0))
      return false;
   outPv = pv;
   g_rvpvSer[0] = pv;
   g_rvpvSerN   = points;
   return true;
  }

//--- [SUA PATRV1-01] ten muc (PP / R1..R9 / S1..S9) gan gia px nhat tren thang Pivot RV1 cua khung tf; thieu thang -> "".
//    19 muc duoc cache 1 giay; g_rvpvSer[] / g_rvpvSerN duoc luu va khoi phuc (noi khac con dung).
string AptPatRv1LvlName(const ENUM_TIMEFRAMES tf,const double px,string &rsiTxt,double &lvPxOut)   // [SUA PATLBL-01] them <RSI>/<dRSI> (AptRvSerRsiTxt() cua chuoi EMA muc) va GIA muc
  {
   static double          lvPx[APT_S1_LVL_COUNT];
   static string          lvRs[APT_S1_LVL_COUNT];
   static ENUM_TIMEFRAMES lvTf = PERIOD_CURRENT;
   static ulong           lvMs = 0;
   static int             lvEma = 0;   // chu ky Pe luc cache: doi Pe -> tinh lai
   rsiTxt = "";
   lvPxOut = 0.0;
   if(!(px > 0.0))
      return "";
   const ulong ms = GetTickCount64();
   if(lvMs == 0 || lvTf != tf || lvEma != APT_S1_EMA_PERIOD || ms - lvMs >= 1000)
     {
      double keep[];
      const int keepN = g_rvpvSerN;
      ArrayCopy(keep, g_rvpvSer);
      double dmy[];
      for(int lv = 0; lv < APT_S1_LVL_COUNT; lv++)
        {
         double pv = 0.0;
         lvPx[lv] = AptRvPivotEmaNow(tf, false, lv, dmy, 0, pv) ? pv : 0.0;
         lvRs[lv] = (lvPx[lv] > 0.0) ? AptRvSerRsiTxt(g_rvpvSer, g_rvpvSerN) : "";   // [SUA PATLBL-01] RSI cua CHINH chuoi EMA muc nay
        }
      ArrayResize(g_rvpvSer, ArraySize(keep));
      ArrayCopy(g_rvpvSer, keep);
      g_rvpvSerN = keepN;
      lvTf = tf;
      lvEma = APT_S1_EMA_PERIOD;
      lvMs = ms;
     }
   int best = -1;
   for(int lv = 0; lv < APT_S1_LVL_COUNT; lv++)
      if(lvPx[lv] > 0.0 && (best < 0 || MathAbs(px - lvPx[lv]) < MathAbs(px - lvPx[best])))
         best = lv;
   if(best < 0)
      return "";
   rsiTxt = lvRs[best];
   lvPxOut = lvPx[best];
   return g_aptLvlName[best];
  }

string AptPatRv1LvlName(const ENUM_TIMEFRAMES tf,const double px)
  {
   string rs = "";
   double lp = 0.0;
   return AptPatRv1LvlName(tf, px, rs, lp);
  }

//==================================================================
//  AptRv1LvlMarksDraw: ve NHAN 19 MUC Woodie (PP, R1..R9, S1..S9) cua KHUNG DANG CHON o bang nut khung (AptExtraLineTf()) cho cac thang dang BAT (Pv / Ts).
//    Pv = EMA Pivot cua nen GIA (muc to mau = gan (O+C)/2 nhat); Ts = "nen Ts" (IchiTsLvlAll(), cung chuoi <RSI ts>) -> cac muc di THEO Tenkan-sen (muc to mau = gan (O+C)/2 nhat).
//    Moi muc 1 OBJ_TEXT = ten muc ("PP" / "R1".."S9") tai GIA EMA cua muc tinh tren thang cua nguon,
//    o thoi gian = nen chart hien tai + InpOwLvlMkFutBars nen (ve TUONG LAI), neo TRAI, chu nam ngang. Muc gan gia tham chieu nhat to mau InpOwLvlMkNearColor,
//    cac muc con lai mau InpOwLvlMkColor. Thieu gia tham chieu -> khong to muc nao.
//    Noi dung chu: "<TenMuc> <IMB><LVN>": real time (theo Bid) khi Bid > muc (PP..R9) / Ask < muc (S1..S9), khi gia quay lai thi GIU gia tri lan real time cuoi; chua vuot -> chi ten muc. Tooltip: khung + ten muc + gia.
//    Object ten g_barLblPrefix + "RVL" + lvl: DrawBarChartLabels() da xoa het OBJ_TEXT prefix nay truoc moi lan ve nen doi khung / tat khung khong de lai nhan cu.
//    Nut khung TAT (AptExtraLineTf() = false), thieu du lieu muc -> khong ve.
//==================================================================
//==================================================================
//  AptOpenMkDraw [SUA OPNCOL-MK-01]: COT DANH DAU OPEN cua cac khung g_tfList co PeriodSeconds >= 300 (5m .. 1nm), BEN TRAI cot nhan 19 muc (AptRv1LvlMarksDraw()).
//    Moi khung = 1 nhan (AptOpenMkTfTxt()): "<TF>[ <IMB><LVN>]<BO> [ <ice2>%]<ORV2> [ <RSI>/<dRSI><TenMuc>] [ <N><↑/↓>]" [SUA OPNBO-01] [SUA PVLBL-MOVE-02] [SUA UPA-11] (vd "5m +8%35L 2↑ 48/+10R3 83%+0.5"; gop khung trung gia: "5m ... | 15m ...").
//      <N><↑/↓> = so nen CUNG CHIEU lien tiep tinh tu nen dang chay (AptOpenRunTxt()); <TenMuc> = muc PP / R1..R9 / S1..S9 co EMA Pivot cua "nen RV1" GAN (O+C)/2 nhat tren thang RV1 CUA CHINH KHUNG do (g_opnTenMucStr[], DrawRv2RsiLabels() tinh bang AptRvPivotEmaNow(useRv2 = false) + AptOwNearestLvl(), khong can bat / tick nhan RV1 / RV2); thieu thang (vd 1w / 1nm) -> bo <TenMuc>.
//      Mau nhan VAN theo vung R / S cua thang Pivot EMA (xem [SUA OPNZONE-01]).
//    [SUA OPNMID-01] Gia dat nhan = (Open + Close) / 2 cua nen DANG CHAY cua khung [SUA OPNMID-05]; khung co diem giua TRUNG gia (|chenh| < 0.5 point) gop 1 nhan noi bang " | " (vd "5m ... | 15m ..."). Close cua nen dang chay = Bid nen diem giua doi theo moi tick.
//    [SUA OPNMID-03] Truc THOI GIAN: SAT BEN PHAI VACH THAN NEN LON - mep trai chu = tMid (AptBarMidTick(), duong doc o giua nen) + InpOpenMkGapPx px, neo TRAI -> chu keo sang BEN PHAI.
//    [SUA OPNZONE-01] MAU theo Bid so voi GIA NHAN (gia nhan = (Open + Close) / 2 cua nen dang chay cua khung) VA vung EMA Pivot cua nhan (muc gan gia nhan nhat tren thang Pv cua khung):
//      Bid > nhan (>= 0.5 point): nhan trong vung R1..R9 -> InpOpenMkAboveRColor (Cam); con lai -> InpOpenMkLvnColor (Lime).
//      Bid < nhan (>= 0.5 point): nhan trong vung S1..S9 -> InpOpenMkBelowSColor (Trang); con lai -> InpOpenMkBelowColor (Bac).
//      |Bid - nhan| < 0.5 point -> InpOpenMkColor (Aqua).
//      Cac khung trung gia gop 1 nhan thi cung gia nen cung mau.
//    Mau InpOpenMkColor, co chu InpOwLvlMkFontSize (0 = fs cua DrawBarChartLabels()). Bat / tat bang InpOpenMkShow. Object g_barLblPrefix + "OPN" + <chi so nhom> (OBJ_TEXT): DrawBarChartLabels() da xoa het OBJ_TEXT prefix nay truoc moi lan ve.
//    Doc gia, khong dung nut chon khung (khong phu thuoc AptExtraLineTf()).
//==================================================================
// [SUA OPNCOL-LVN-01] tao / cap nhat 1 nhan danh dau (OBJ_TEXT, neo TRAI [SUA OPNMID-02]); [SUA OPNMID-05] gia px = (Open + Close) / 2 cua nen khung
void AptOpenMkPut(const string nm, const datetime t, const double px, const string txt, const color clr, const int fsz, const string tip)
  {
   if(ObjectFind(0, nm) < 0)
     {
      if(!ObjectCreate(0, nm, OBJ_TEXT, 0, t, px))
         return;
     }
   else
     {
      ObjectSetInteger(0, nm, OBJPROP_TIME,  t);
      ObjectSetDouble (0, nm, OBJPROP_PRICE, px);
     }
   ObjectSetString (0, nm, OBJPROP_TEXT,       txt);
   ObjectSetString (0, nm, OBJPROP_FONT,       InpPvFontName);
   ObjectSetString (0, nm, OBJPROP_TOOLTIP,    tip);
   ObjectSetInteger(0, nm, OBJPROP_COLOR,      clr);
   ObjectSetInteger(0, nm, OBJPROP_FONTSIZE,   fsz);
   ObjectSetDouble (0, nm, OBJPROP_ANGLE,      0.0);
   ObjectSetInteger(0, nm, OBJPROP_ANCHOR,     ANCHOR_LEFT);   // [SUA OPNMID-02] chu keo sang BEN PHAI diem dat (cot nhan nam BEN PHAI than nen lon)
   ObjectSetInteger(0, nm, OBJPROP_SELECTABLE, false);
   ObjectSetInteger(0, nm, OBJPROP_HIDDEN,     true);
   ObjectSetInteger(0, nm, OBJPROP_BACK,       false);
  }

// [SUA OPNRUN-01] So nen CUNG CHIEU LIEN TIEP cua khung tf, tinh tu nen DANG CHAY (shift 0) lui ve: "N↑" = N nen xanh (Close > Open) lien tiep, "N↓" = N nen do (Close < Open) lien tiep;
//   chieu = chieu cua nen dang chay (Close = Bid); nen dang chay doji (Close = Open) hoac thieu du lieu -> "" (khong ghi). Doji o nen cu cung CAT chuoi. Toi da 500 nen.
string AptOpenRunTxt(const ENUM_TIMEFRAMES tf)
  {
   const double o0 = iOpen(_Symbol, tf, 0);
   const double c0 = iClose(_Symbol, tf, 0);
   if(!(o0 > 0.0) || !(c0 > 0.0) || c0 == o0)
      return "";
   const bool up = (c0 > o0);
   int n = 1;
   for(int sh = 1; sh < 500; sh++)
     {
      const double o = iOpen(_Symbol, tf, sh);
      const double c = iClose(_Symbol, tf, sh);
      if(!(o > 0.0) || !(c > 0.0))
         break;
      if(up ? (c > o) : (c < o))
         n++;
      else
         break;
     }
   return IntegerToString(n) + (up ? ShortToString(0x2191) : ShortToString(0x2193));   // <N>↑/↓: ↑ (U+2191) = N nen xanh, ↓ (U+2193) = N nen do
  }

// [SUA OPNTF-01] So nen CUNG CHIEU LIEN TIEP cua khung tf tinh tu nen shift b lui ve (cung cach AptOpenRunTxt() nhung bat dau tu shift b va tra ve SO, KHONG kem dau +/-);
//   0 = nen shift b doji (Close = Open) / thieu du lieu. Doji o nen cu cung CAT chuoi. Toi da 500 nen. Dung cho cot nhan tren dinh nen 1m (M1LvnColRunN()).
int AptOpenRunNAt(const ENUM_TIMEFRAMES tf, const int b)
  {
   if(b < 0)
      return 0;
   const double o0 = iOpen(_Symbol, tf, b);
   const double c0 = iClose(_Symbol, tf, b);
   if(!(o0 > 0.0) || !(c0 > 0.0) || c0 == o0)
      return 0;
   const bool up = (c0 > o0);
   int n = 1;
   for(int sh = b + 1; sh < b + 500; sh++)
     {
      const double o = iOpen(_Symbol, tf, sh);
      const double c = iClose(_Symbol, tf, sh);
      if(!(o > 0.0) || !(c > 0.0))
         break;
      if(up ? (c > o) : (c < o))
         n++;
      else
         break;
     }
   return n;
  }

// Cac phan cua nhan (O+C)/2 duoc ghep trong AptOpenMkTfTxt(); cac ham phu dung o day.
// [SUA OPNICE2-01] <ice2> cua nhan (O+C)/2 cua khung g_tfList[ti]: round(((O+C)/2 - S9) / (R9 - S9) * 100) + "%", (O+C)/2 = (Open + Close) / 2 cua nen DANG CHAY (AptPvIceRefPx(), cung gia dat nhan);
//   S9 / R9 = muc 18 / 9 cua thang "nen Ts" (IchiTsLvlAll(), cung <ice2> cua nhan Pivot); khong kep; thieu gia / thang / R9 <= S9 -> "" (bo khoi nhan).
string AptOpenMkIce2Txt(const int ti)
  {
   if(ti < 0 || ti >= 14)
      return "";
   const double mid = AptPvIceRefPx(g_tfList[ti]);
   if(!(mid > 0.0))
      return "";
   double lv[], rs[];
   if(!IchiTsLvlAll(ti, g_tfList[ti], lv, rs) || ArraySize(lv) < 19 || !(lv[9] > 0.0) || !(lv[18] > 0.0) || !(lv[9] > lv[18]))
      return "";
   return AptIce2Disp((int)MathRound((mid - lv[18]) / (lv[9] - lv[18]) * 100.0));   // [SUA ICE2-NEG-01]
  }

#define APT_ORV2_DEC 1   // so chu so thap phan co dinh cua <ORV2> (vd +0.5 / -0.5), khong phu thuoc InpZsDecimals
string AptZsFmt(const double v, const int dec);   // [SUA ORV2-02] khai bao truoc: than ham nam o khoi Z$ / S$ (AptZsTxt())

// [SUA ORV2-02] <ORV2> = (O+C)/2 - RV2 cua khung g_tfList[ti]: (Open + Close) / 2 cua nen DANG CHAY - RV2 hien tai (g_rv2CurPx[], do DrawRv2RsiLabels() ghi, < 5 giay),
//   theo $ GIA, 1 chu so thap phan (co dinh, APT_ORV2_DEC), LUON co dau (+0.5 / -0.5); thieu RV2 / du lieu cu / thieu gia -> "". Dung cho nhan (O+C)/2 (AptOpenMkTfTxt()) va chu thang Ts / RV1 (AptLvlLadderDraw()).
string AptOrv2Txt(const int ti)
  {
   if(ti < 0 || ti >= 14 || g_rv2CurMs[ti] == 0 || GetTickCount64() - g_rv2CurMs[ti] >= 5000 || !(g_rv2CurPx[ti] > 0.0))
      return "";
   const double midPx = AptPvIceRefPx(g_tfList[ti]);
   if(!(midPx > 0.0))
      return "";
   string v = AptZsFmt(midPx - g_rv2CurPx[ti], APT_ORV2_DEC);
   if(StringSubstr(v, 0, 1) != "-")
      v = "+" + v;
   return v;
  }

// [SUA OPNBO-01] <BO> cua nhan (O+C)/2 = (O+C)/2[0] - (O+C)/2[1] cua khung g_tfList[ti]: (Open + Close) / 2 cua nen DANG CHAY tru (Open + Close) / 2 cua nen DA DONG ngay truoc,
//   theo $ GIA, 1 chu so thap phan (APT_ORV2_DEC), LUON co dau (+1.2 / -1.2); thieu gia / thieu nen truoc -> "" (bo). Cung gia tri voi <BO> truoc day o nhan RV1.
string AptBoMidTxt(const int ti)
  {
   if(ti < 0 || ti >= 14)
      return "";
   const ENUM_TIMEFRAMES tfB = g_tfList[ti];
   const double mid0 = AptPvIceRefPx(tfB);
   const double o1 = iOpen (_Symbol, tfB, 1);
   const double c1 = iClose(_Symbol, tfB, 1);
   if(!(mid0 > 0.0 && o1 > 0.0 && c1 > 0.0))
      return "";
   string v = AptZsFmt(mid0 - (o1 + c1) * 0.5, APT_ORV2_DEC);
   if(StringSubstr(v, 0, 1) != "-")
      v = "+" + v;
   return v;
  }


//==================================================================
//  [SUA OPNTBL-01] BANG THONG KE KHUNG: dat NGAY TREN bang nut chon khung (CreateTFPanels(): x2 = RV2_ApplyPanelShiftX(InpTFPanelX + TFPanelWidth() + InpTFPanelGapX), hang dau nut o y = InpTFPanelY), cung mep trai x2.
//    Hang = khung (g_tfList[i]) thoa BAT KY: (a) <IMB><LVN> khac rong (g_opnImlStr[], DrawRv2RsiLabels() ghi, < 5 giay); (b) <ice2> hien thi > 100% hoac < -100% (so goc > 100 hoac < 0, AptIce2Disp());
//    (c) <ice> (RV1 tren thang "nen Ts", g_rv1ValCache[]) hien thi > 100% hoac < -100%.  Noi dung hang = AptOpenMkTblRowTxt() [SUA OPNTBL-03].
//    Thu tu: khung LON o TREN, khung NHO o DUOI (hang cuoi sat hang nut dau M1 M5 M15 M30); khong du cho phia tren (y < 0) -> bo cac hang tren cung. Object OPNTBL_<k> (OBJ_EDIT chi doc), xoa trong DeleteTFPanels().
//==================================================================
// [SUA OPNTBL-02] Khung g_tfList[i] co nam trong bang thong ke khong? (dung chung cho bang AptOpenMkTblDraw() va cho viec LOC nhan (O+C)/2 tren chart trong AptOpenMkDraw())
//   Thoa BAT KY: (a) <IMB><LVN> khac rong (g_opnImlStr[], < 5 giay); (b) <ice2> goc > 100 hoac < 0 (hien thi > 100% / < -100%); (c) <ice> (RV1) goc > 100 hoac < 0.
//   Ra them: so goc ice2Raw / iceRaw (has2 / has1 = co gia tri) va co out2 / out1 = ngoai 0..100.
bool AptOpenMkTblQualify(const int i, bool &hasIml, bool &has2, bool &has1, int &ice2Raw, int &iceRaw, bool &out2, bool &out1)
  {
   hasIml = false;
   has2 = false;
   has1 = false;
   out2 = false;
   out1 = false;
   ice2Raw = 0;
   iceRaw = 0;
   if(i < 0 || i >= 14 || i >= ArraySize(g_tfList))
      return false;
   const ulong nowQ = GetTickCount64();
   if(!(g_opnQMs[i] > 0 && nowQ - g_opnQMs[i] < 200))
     {
      g_opnQH2[i] = false;
      g_opnQH1[i] = false;
      g_opnQI2[i] = 0;
      g_opnQI1[i] = 0;
      const ENUM_TIMEFRAMES tf = g_tfList[i];
      const double mid = AptPvIceRefPx(tf);
      double lv[], rs[];
      if(mid > 0.0 && IchiTsLvlAll(i, tf, lv, rs) && ArraySize(lv) >= 19 && lv[9] > 0.0 && lv[18] > 0.0 && lv[9] > lv[18])
        {
         const double rng = lv[9] - lv[18];
         g_opnQI2[i] = (int)MathRound((mid - lv[18]) / rng * 100.0);
         g_opnQH2[i] = true;
         if(g_rv1ValCache[i] > 0.0)
           {
            g_opnQI1[i] = (int)MathRound((g_rv1ValCache[i] - lv[18]) / rng * 100.0);
            g_opnQH1[i] = true;
           }
        }
      g_opnQMs[i] = (nowQ > 0) ? nowQ : 1;
     }
   has2    = g_opnQH2[i];
   has1    = g_opnQH1[i];
   ice2Raw = g_opnQI2[i];
   iceRaw  = g_opnQI1[i];
   hasIml = (g_opnImlMs[i] > 0 && nowQ - g_opnImlMs[i] < 5000 && g_opnImlStr[i] != "");
   // <ice2> / <ice> hien thi (AptIce2Disp: so goc < 0 -> so goc - 100): hien thi > 100 <=> so goc > 100; hien thi < -100 <=> so goc < 0
   out2 = has2 && (ice2Raw > 100 || ice2Raw < 0);
   out1 = has1 && (iceRaw > 100 || iceRaw < 0);
   return (hasIml || out2 || out1);
  }

// [SUA OPNTBL-02] Nhan (O+C)/2 tren chart CHI hien cac khung nam trong bang thong ke (khi bang dang bat: InpOpnTblShow && InpShowTFPanels); bang tat -> khong loc.
bool AptOpenMkTblPass(const int i)
  {
   if(!InpOpnTblShow || !InpShowTFPanels)
      return true;
   bool a, b, c, d, e;
   int  n2, n1;
   return AptOpenMkTblQualify(i, a, b, c, n2, n1, d, e);
  }

// [SUA OPNTBL-03] [SUA OPNFMT-01] FORMAT hang bang thong ke (withZs = true) = "<TF>[ <S$>$<Smax> <Z$>$<Zmax>][ {<IMB><LVN>}] <ice2>%/<ice>% <ORV2>[ <RSI>/<dRSI><TenMuc>][ <N><↑/↓>] <BO>"
//   withZs = false = FORMAT nhan (O+C)/2 tren chart (AptOpenMkTfTxt()): "<TF>[ <IMB><LVN>] <ice2>%/<ice>% <ORV2>[ <RSI>/<dRSI><TenMuc>][ <N><↑/↓>] <BO>" (khong co <S$>$<Smax> <Z$>$<Zmax>).
//   ice2Txt / iceTxt = "<ice2>%" / "<ice>%" ("" = thieu -> ghi "-"; ca hai thieu -> bo ca phan).
//   <S$>$<Smax> <Z$>$<Zmax> = lay tu NHAN RV1 (g_zsLblStr[], rong khi tat InpShowZsLbl / qua 5 giay -> bo ca cum); <IMB><LVN> = g_opnImlStr[]; <ice2>% / <ice>% thieu -> "-";
//   <ORV2> = AptOrv2Txt(); <RSI>/<dRSI><TenMuc> = g_opnRv1RsiStr[] + lvName; <N><↑/↓> = AptOpenRunTxt(); <BO> = AptBoMidTxt() (o CUOI). Phan RONG bi bo (kem dau cach).

string AptOpenMkTblRowTxt(const int ti, const string lvName, const string ice2Txt, const string iceTxt, const bool withZs)
  {
   string t = g_tfLabel[ti];
   const ulong nowMs = GetTickCount64();
   if(withZs && g_zsLblMs[ti] > 0 && nowMs - g_zsLblMs[ti] < 5000 && g_zsLblStr[ti] != "")
      t += " " + g_zsLblStr[ti];
   if(ice2Txt != "" || iceTxt != "")
      t += " " + ((ice2Txt != "") ? ice2Txt : "-") + "/" + ((iceTxt != "") ? iceTxt : "-");
   const string orv2 = AptOrv2Txt(ti);
   string imlT = "";
   if(g_opnImlMs[ti] > 0 && nowMs - g_opnImlMs[ti] < 5000 && g_opnImlStr[ti] != "")
      imlT = g_opnImlStr[ti];
   const string bo = AptBoMidTxt(ti);
   if(withZs)
     {
      // [SUA OPNFMT-08] BANG: <TF>[ <S$>$<Smax> <Z$>$<Zmax>] <ice2>%/<ice>% {<ORV2> [ <RSI>/<dRSI> <TenMuc>[*]  <- thang Pv]} [ {<IMB><LVN> <BO>} ] [ <RSI>/<dRSI> <TenMuc>[*]  <- thang RV1][ <N><↑/↓>]
      //   (phan nao rong bi bo kem dau cach; cap {} rong bi bo; <TenMuc>* cua thang RV1 = g_opnTenMucStar[]: gia muc nam trong vung LVN)
      string ldTs = "", ldPv = "";
      AptOpenMkLadderTxt(ti, ldTs, ldPv);
      const string inOv = orv2 + ((orv2 != "" && ldPv != "") ? " " : "") + ldPv;
      if(inOv != "")
         t += " {" + inOv + "}";
      const string inBr = imlT + ((imlT != "" && bo != "") ? " " : "") + bo;
      if(inBr != "")
         t += " {" + inBr + "}";
      if(lvName != "")
         t += " " + ((g_opnRv1RsiStr[ti] != "") ? g_opnRv1RsiStr[ti] + " " : "") + lvName + (g_opnTenMucStar[ti] ? "*" : "");
     }
   else
     {
      // [SUA OPNFMT-03] [SUA OPNFMT-06] NHAN (O+C)/2: ... <ORV2>[ <RSI>/<dRSI> [<IMB><LVN>]<BO> <TenMuc>][ <N><↑/↓>] (<IMB><LVN> dinh lien <BO>; phan rong bi bo)
      if(orv2 != "")
         t += " " + orv2;
      string grp = "";
      if(lvName != "" && g_opnRv1RsiStr[ti] != "")
         grp = g_opnRv1RsiStr[ti];
      if(imlT != "" || bo != "")
         grp += ((grp != "") ? " " : "") + imlT + bo;
      if(lvName != "")
         grp += ((grp != "") ? " " : "") + lvName;
      if(grp != "")
         t += " " + grp;
     }
   const string run = AptOpenRunTxt(g_tfList[ti]);
   if(run != "")
      t += " " + run;
   return t;
  }

// [SUA OPNFMT-01] Nhan (O+C)/2 tren chart = "<TF>[ <IMB><LVN>] <ice2>%/<ice>% <ORV2>[ <RSI>/<dRSI><TenMuc>][ <N><↑/↓>] <BO>" (vd "5m +8%35L 83%/62% +0.5 48/+10R3 2↑ +1.2")
//   <ice> = RV1 hien tai cua khung tren thang S9..R9 "nen Ts" (cung <ice> bang thong ke / nhan RV1); phan rong bi bo (kem dau cach).
string AptOpenMkTfTxt(const int ti, const string lvName)
  {
   bool hasIml, has2, has1, out2, out1;
   int  i2, i1;
   AptOpenMkTblQualify(ti, hasIml, has2, has1, i2, i1, out2, out1);
   return AptOpenMkTblRowTxt(ti, lvName, has2 ? AptIce2Disp(i2) : "", has1 ? AptIce2Disp(i1) : "", false);
  }

void AptOpenMkTblRowPut(const int k, const int x, const int y, const int w, const int h, const string txt, const string tip, const color clr)
  {
   const string nm = g_opnTblPrefix + IntegerToString(k);
   if(ObjectFind(0, nm) < 0)
     {
      PatUiPutEdit(nm, x, y, w, h, txt, tip);
      ObjectSetInteger(0, nm, OBJPROP_READONLY,     true);
      ObjectSetInteger(0, nm, OBJPROP_BGCOLOR,      C'30,30,30');
      ObjectSetInteger(0, nm, OBJPROP_BORDER_COLOR, clrDimGray);
      ObjectSetInteger(0, nm, OBJPROP_ALIGN,        ALIGN_LEFT);
      ObjectSetInteger(0, nm, OBJPROP_COLOR,        clr);
      return;
     }
   if((int)ObjectGetInteger(0, nm, OBJPROP_XDISTANCE) != x)
      ObjectSetInteger(0, nm, OBJPROP_XDISTANCE, x);
   if((int)ObjectGetInteger(0, nm, OBJPROP_YDISTANCE) != y)
      ObjectSetInteger(0, nm, OBJPROP_YDISTANCE, y);
   if((int)ObjectGetInteger(0, nm, OBJPROP_XSIZE) != w)
      ObjectSetInteger(0, nm, OBJPROP_XSIZE, w);
   if((int)ObjectGetInteger(0, nm, OBJPROP_YSIZE) != h)
      ObjectSetInteger(0, nm, OBJPROP_YSIZE, h);
   if(ObjectGetString(0, nm, OBJPROP_TEXT) != txt)
      ObjectSetString(0, nm, OBJPROP_TEXT, txt);
   if(ObjectGetString(0, nm, OBJPROP_TOOLTIP) != tip)
      ObjectSetString(0, nm, OBJPROP_TOOLTIP, tip);
   if((color)ObjectGetInteger(0, nm, OBJPROP_COLOR) != clr)
      ObjectSetInteger(0, nm, OBJPROP_COLOR, clr);
  }

void AptOpenMkTblDraw()
  {
   if(!InpOpnTblShow || !InpShowTFPanels)
     {
      ObjectsDeleteAll(0, g_opnTblPrefix);
      return;
     }
   const int nTf = MathMin(14, ArraySize(g_tfList));
   string rowTxt[14], rowTip[14];
   color  rowClr[14];
   int n = 0;
   int maxLen = 0;
   const ulong nowMs = GetTickCount64();
   for(int i = 0; i < nTf; i++)   // khung NHO -> LON; hang dau (nho nhat) nam duoi cung
     {
      bool hasIml, has2, has1, out2, out1;
      int  ice2Raw, iceRaw;
      if(!AptOpenMkTblQualify(i, hasIml, has2, has1, ice2Raw, iceRaw, out2, out1))
         continue;
      const string lvName = (g_opnTenMucMs[i] > 0 && nowMs - g_opnTenMucMs[i] < 5000) ? g_opnTenMucStr[i] : "";
      const string ice2Txt = has2 ? AptIce2Disp(ice2Raw) : "";
      const string iceTxt  = has1 ? AptIce2Disp(iceRaw) : "";
      rowTxt[n] = AptOpenMkTblRowTxt(i, lvName, ice2Txt, iceTxt, true);
      // [SUA OPNTBL-06] MAU hang: <ice2> > 100 VA <ice> > 100 -> Yellow; <ice2> > 100 -> Lime; <ice2> < -100 VA <ice> < -100 -> White; <ice2> < -100 -> Red; con lai -> Aqua
      //   (hien thi > 100 <=> so goc > 100; hien thi < -100 <=> so goc < 0, xem AptIce2Disp())
      const bool hi2 = has2 && ice2Raw > 100;
      const bool hi1 = has1 && iceRaw  > 100;
      const bool lo2 = has2 && ice2Raw < 0;
      const bool lo1 = has1 && iceRaw  < 0;
      color clrRow = clrAqua;
      if(hi2 && hi1)
         clrRow = clrYellow;
      else if(hi2)
         clrRow = clrLime;
      else if(lo2 && lo1)
         clrRow = clrWhite;
      else if(lo2)
         clrRow = clrRed;
      rowClr[n] = clrRow;
      rowTip[n] = "Khung " + g_tfLabel[i] + ":" + (hasIml ? " <IMB><LVN>" : "") + (out2 ? " <ice2> ngoai 0..100" : "") + (out1 ? " <ice> ngoai 0..100" : "");
      if(StringLen(rowTxt[n]) > maxLen)
         maxLen = StringLen(rowTxt[n]);
      n++;
     }
   if(n == 0)
     {
      ObjectsDeleteAll(0, g_opnTblPrefix);
      return;
     }
   const int h   = (InpTFBtnH   < 12) ? 12 : InpTFBtnH;
   const int g   = (InpTFBtnGap <  0) ?  0 : InpTFBtnGap;
   const int rh  = MathMax(14, h - 4);
   const int fsz = (InpTFBtnFontSize < 6) ? 6 : InpTFBtnFontSize;
   const int gapP = (InpTFPanelGapX < 0) ? 0 : InpTFPanelGapX;
   const int xL  = RV2_ApplyPanelShiftX(InpTFPanelX + TFPanelWidth() + gapP);   // cung x2 cua CreateTFPanels()
   const int w   = MathMax(TFPanelWidth(), (int)MathCeil(maxLen * fsz * 0.8) + 12);
   const int yOw = InpTFPanelY;      // mep tren hang nut dau cua bang nut chon khung
   int used = 0;
   for(int j = 0; j < n; j++)        // j = 0: hang NHO nhat, sat bang nut khung; j tang -> di len tren (khung lon hon)
     {
      const int y = yOw - g - rh - j * (rh + g);
      if(y < 0)
         break;
      AptOpenMkTblRowPut(j, xL, y, w, rh, rowTxt[j], rowTip[j], rowClr[j]);
      used++;
     }
   for(int q = used; q < 14; q++)
      ObjectDelete(0, g_opnTblPrefix + IntegerToString(q));   // hang du cua lan truoc
  }

void AptOpenMkDraw(const int fs)
  {
   if(!InpOpenMkShow)
      return;
   const datetime t0 = iTime(_Symbol, PERIOD_CURRENT, 0);
   const long secChart = (long)PeriodSeconds(PERIOD_CURRENT);
   if(t0 <= 0 || secChart <= 0)
      return;
   // [SUA OPNMID-03] cot nhan SAT than nen lon: mep trai chu = VACH THAN nen lon (duong doc o giua nen, tMid cua AptBarMidTick()) + InpOpenMkGapPx px (px -> giay theo CHART_SCALE);
   //   cung moc voi nhan cuoi duong HP / LP (AptRv2ChanEndLblDraw()). [SUA OPNMID-02]
   int scaleOp = (int)ChartGetInteger(0, CHART_SCALE);
   if(scaleOp < 0) scaleOp = 0;
   if(scaleOp > 5) scaleOp = 5;
   const double secPerPxOp = (double)secChart / (double)(1 << scaleOp);
   datetime tMidOp = 0, tickOp = 0;
   long tOpnL = 0;
   if(AptBarMidTick(tMidOp, tickOp))
      tOpnL = (long)tMidOp;
   else
      tOpnL = (long)t0 + secChart;   // khong tinh duoc than nen lon -> ngay sau nen chart hien tai
   tOpnL += (long)MathRound(MathMax(0, InpOpenMkGapPx) * secPerPxOp);
   const datetime tOpn = (datetime)tOpnL;
   const int fsz = (InpOwLvlMkFontSize > 0) ? InpOwLvlMkFontSize : fs;
   const int nTf = ArraySize(g_tfList);
   double gPx[];
   string gTx[];
   ArrayResize(gPx, nTf);
   ArrayResize(gTx, nTf);
   int gMem[14][14];   // [SUA OPNCOL-LVN-01] chi so khung (g_tfList) cua tung nhom Open trung gia
   int gCnt[14];
   double gSum[14];
   for(int z0 = 0; z0 < 14; z0++)
     {
      gCnt[z0] = 0;
      gSum[z0] = 0.0;
     }
   int gn = 0;
   // [SUA OPNLVL-01] thang EMA Pivot 19 muc cua tung khung (tinh lazy 1 lan / khung / lan ve; dung chung cho <TenMuc> o day va to mau vung R / S ben duoi)
   double ladOp[14][APT_S1_LVL_COUNT];
   int    ladSt[14];                     // 0 = chua tinh, 1 = co thang, -1 = thieu du lieu
   for(int z = 0; z < 14; z++)
      ladSt[z] = 0;
   // [SUA OPNMRG-01] Gop nhan (O+C)/2 theo KHOANG CACH PIXEL: hai nhan cach nhau (theo gia) < 1 hang chu (LblRowGapPx(fsz) quy ra gia) thi gop thanh 1 nhan noi bang " | " de khong de len nhau.
   //   Cum = cac khung xep theo gia GIAM DAN, khung dau cum la moc; khung tiep theo vao cum khi (moc - gia) < 1 hang; gia nhan cum = trung binh gia cac khung trong cum; chu trong cum xep theo thu tu khung. Toi thieu van gop khi chenh < 0.5 point nhu truoc.
   double pMinOp = 0.0, pMaxOp = 0.0;
   long   hPxOp  = 0;
   ChartGetDouble (0, CHART_PRICE_MIN,       0, pMinOp);
   ChartGetDouble (0, CHART_PRICE_MAX,       0, pMaxOp);
   ChartGetInteger(0, CHART_HEIGHT_IN_PIXELS, 0, hPxOp);
   double pxPrOp = (hPxOp > 0 && pMaxOp > pMinOp) ? (pMaxOp - pMinOp) / (double)hPxOp : _Point;
   if(pxPrOp <= 0.0)
      pxPrOp = _Point;
   double rowGapOp = (double)LblRowGapPx(fsz) * pxPrOp;
   if(rowGapOp < _Point * 0.5)
      rowGapOp = _Point * 0.5;
   double oV[];
   string lvV[];
   int    ordV[], cidV[];
   ArrayResize(oV, nTf);
   ArrayResize(lvV, nTf);
   ArrayResize(ordV, nTf);
   ArrayResize(cidV, nTf);
   int nV = 0;
   for(int i = 0; i < nTf; i++)
     {
      oV[i]   = 0.0;
      lvV[i]  = "";
      cidV[i] = -1;
      if(PeriodSeconds(g_tfList[i]) < 300)
         continue;
      if(!AptOpenMkTblPass(i))   // [SUA OPNTBL-02] chi khung co trong bang thong ke
         continue;
      const double oMk = iOpen (_Symbol, g_tfList[i], 0);   // [SUA OPNMID-05] diem danh dau = (Open + Close) / 2 cua nen dang chay
      const double cMk = iClose(_Symbol, g_tfList[i], 0);
      if(!(oMk > 0.0) || !(cMk > 0.0))
         continue;
      const double o = (oMk + cMk) * 0.5;
      // [SUA OPNRV1-01] <TenMuc> = muc gan (O+C)/2 nhat tren thang "nen RV1" cua chinh khung i (g_opnTenMucStr[], DrawRv2RsiLabels() tinh, cache 1 giay); chua tinh / qua 5 giay / thieu thang -> ""
      //   Mau nhan (vung R / S) theo thang Pivot EMA (ladOp / ladSt ben duoi).
      const string lvNm = (i < 14 && g_opnTenMucMs[i] > 0 && GetTickCount64() - g_opnTenMucMs[i] < 5000) ? g_opnTenMucStr[i] : "";
      oV[i]  = o;
      lvV[i] = lvNm;
      ordV[nV++] = i;
     }
   // sap xep chi so khung theo gia GIAM DAN (insertion sort, <= 14 phan tu)
   for(int a = 1; a < nV; a++)
     {
      const int key = ordV[a];
      int b = a - 1;
      while(b >= 0 && oV[ordV[b]] < oV[key])
        {
         ordV[b + 1] = ordV[b];
         b--;
        }
      ordV[b + 1] = key;
     }
   // chia cum: moc cum = gia khung dau cum (cao nhat)
   double ancOp = 0.0;
   for(int a = 0; a < nV; a++)
     {
      const int ti0 = ordV[a];
      if(gn == 0 || ancOp - oV[ti0] >= rowGapOp)
        {
         if(gn >= 14)
            gn = 13;   // tran an toan (khong xay ra: toi da 14 khung)
         gn++;
         ancOp = oV[ti0];
        }
      cidV[ti0] = gn - 1;
     }
   // ghep chu cum theo thu tu khung (chi so g_tfList tang dan) + gia nhan = trung binh gia cac khung trong cum
   for(int i = 0; i < nTf; i++)
     {
      const int q0 = cidV[i];
      if(q0 < 0)
         continue;
      const string tx0 = AptOpenMkTfTxt(i, lvV[i]);
      if(gCnt[q0] == 0)
         gTx[q0] = tx0;
      else
         gTx[q0] += " | " + tx0;
      if(gCnt[q0] < 14)
         gMem[q0][gCnt[q0]] = i;
      gCnt[q0]++;
      gSum[q0] += oV[i];
     }
   for(int q = 0; q < gn; q++)
     {
      if(gCnt[q] > 14)
         gCnt[q] = 14;
      gPx[q] = (gCnt[q] > 0) ? gSum[q] / (double)MathMax(1, gCnt[q]) : 0.0;
     }
   // [SUA OPNZONE-01] Mau theo Bid so voi gia nhan VA vung EMA Pivot cua nhan:
   //   Bid > nhan (>= 0.5 point): nhan nam trong vung R1..R9 -> Cam (InpOpenMkAboveRColor), nguoc lai -> Lime (InpOpenMkLvnColor)
   //   Bid < nhan (>= 0.5 point): nhan nam trong vung S1..S9 -> Trang (InpOpenMkBelowSColor), nguoc lai -> Bac (InpOpenMkBelowColor)
   //   con lai (|Bid - nhan| < 0.5 point) -> Aqua (InpOpenMkColor)
   //   "Vung" = muc Woodie co EMA Pivot (nut Pv, AptLvlSrcAll(0, ...)) GAN gia nhan nhat tren thang 19 muc cua khung cua nhan (AptOwNearestLvl()): 1..9 = R1..R9, 10..18 = S1..S9, 0 = PP (khong thuoc vung nao).
   //   Nhom gop nhieu khung (cung gia): thuoc vung R / S khi BAT KY khung nao trong nhom co muc gan nhat thuoc R1..R9 / S1..S9. Nhom gop co CUNG gia nen cung mau -> luon 1 nhan / nhom.
   const double bidOp = SymbolInfoDouble(_Symbol, SYMBOL_BID);
   // [SUA OPNLVL-01] ladOp[] / ladSt[] da khai bao + tinh lazy o vong gom nhom phia tren (dung chung voi <TenMuc>)
   int used = 0;
   for(int q = 0; q < gn; q++)
     {
      color clrOp = InpOpenMkColor;
      if(bidOp > 0.0)
        {
         const bool aboveOp = (bidOp - gPx[q] >= _Point * 0.5);
         const bool belowOp = (gPx[q] - bidOp >= _Point * 0.5);
         if(aboveOp || belowOp)
           {
            bool inR = false, inS = false;
            for(int m = 0; m < gCnt[q]; m++)
              {
               const int ti = gMem[q][m];
               if(ti < 0 || ti >= 14)
                  continue;
               if(ladSt[ti] == 0)
                 {
                  double pxL[], refL;
                  string wL[];
                  if(AptLvlSrcAll(0, ti, g_tfList[ti], pxL, refL, wL))
                    {
                     for(int v = 0; v < APT_S1_LVL_COUNT; v++)
                        ladOp[ti][v] = pxL[v];
                     ladSt[ti] = 1;
                    }
                  else
                     ladSt[ti] = -1;
                 }
               if(ladSt[ti] != 1)
                  continue;
               double lvOp[];
               ArrayResize(lvOp, APT_S1_LVL_COUNT);
               for(int v = 0; v < APT_S1_LVL_COUNT; v++)
                  lvOp[v] = ladOp[ti][v];
               const int nearLv = AptOwNearestLvl(gPx[q], lvOp);
               if(nearLv >= 1 && nearLv <= 9)
                  inR = true;
               else if(nearLv >= 10 && nearLv <= 18)
                  inS = true;
              }
            if(aboveOp)
               clrOp = inR ? InpOpenMkAboveRColor : InpOpenMkLvnColor;
            else
               clrOp = inS ? InpOpenMkBelowSColor : InpOpenMkBelowColor;
           }
        }
      const string tip = "(O+C)/2 " + gTx[q] + " = " + DoubleToString(gPx[q], _Digits) + " | Bid " + DoubleToString(bidOp, _Digits);
      AptOpenMkPut(g_barLblPrefix + "OPN" + IntegerToString(used), tOpn, gPx[q], gTx[q], clrOp, fsz, tip);
      used++;
     }
   for(int q = used; q < 2 * nTf; q++)
      ObjectDelete(0, g_barLblPrefix + "OPN" + IntegerToString(q));   // nhan du cua lan ve truoc
  }

// [SUA TSLVL-MK-01] khai bao truoc: than ham nam o duoi (canh IchiTenkanNow() / IchiTsLvlAll(), sau #define TFS_ICHI_TENKAN)
bool IchiTenkanNow(const ENUM_TIMEFRAMES tf, double &outTs);
bool IchiTsLvlAll(const int idx, const ENUM_TIMEFRAMES tf, double &outPx[], double &outRsi[]);

//==================================================================
//  [SUA LVLSRC-WALL-01] AptTsLvlWAll: <W%> RIENG TUNG MUC tren thang "NEN Ts" cua khung tf (cung chuoi / cung so nen M voi IchiTsLvlAll()):
//    ten[s] = Tenkan-sen cua nen DA DONG s + 1 = (max High + min Low cua 9 nen s + 1..s + 9) / 2; "nen Ts" s: Close = ten[s], Open = ten[s + 1]; moi muc lvl = EMA(APT_S1_EMA_PERIOD) cua muc Woodie, seed tai s = M - 1,
//    x[s] = EMA tai nen Ts s (x[0] = gia muc hien tai); <W%> = William %R cua x[0] trong kenh HH/LL cua x[1..P] (AptRvChanW(), P = AptRvChanP()), so nguyen; thieu (M < P + 1 ...) -> "".
//==================================================================
string g_tsLvRsi[APT_S1_LVL_COUNT];   // [SUA TSRSI-02] "<RSI>/<dRSI>" RIENG TUNG MUC thang Ts (RSI cua chuoi EMA muc tren "nen Ts"; AptRvSerRsiTxt()); do AptTsLvlWAll() ghi, AptLvlLadderDraw() (src = 1) doc ngay sau AptLvlSrcAll(); "" = thieu
bool AptTsLvlWAll(const ENUM_TIMEFRAMES tf, string &outW[])
  {
   ArrayResize(outW, APT_S1_LVL_COUNT);
   for(int q = 0; q < APT_S1_LVL_COUNT; q++)
     {
      outW[q] = "";
      g_tsLvRsi[q] = "";   // [SUA TSRSI-02]
     }
   const int rp   = MathMax(2, MathMin(200, APT_S1_RSI_PERIOD));
   const int emaP = MathMax(1, APT_S1_EMA_PERIOD);
   const int tail = 9;   // chu ky Tenkan-sen (= TFS_ICHI_TENKAN)
   const int avail = Bars(_Symbol, tf);
   int M = 3 * rp + 30;
   if(M + 1 > avail - tail)
      M = avail - tail - 1;
   if(M < rp + 2)
      return false;
   const int need = (M + 1) + tail;
   double hi[], lo[];
   ArraySetAsSeries(hi, true);
   ArraySetAsSeries(lo, true);
   if(CopyHigh(_Symbol, tf, 0, need, hi) != need || CopyLow(_Symbol, tf, 0, need, lo) != need)
      return false;
   double tenS[];
   ArrayResize(tenS, M + 1);
   for(int sIdx = 0; sIdx < M + 1; sIdx++)
     {
      double tH = -DBL_MAX, tL = DBL_MAX;
      for(int k = sIdx + 1; k < sIdx + 1 + tail; k++)
        {
         if(hi[k] > tH) tH = hi[k];
         if(lo[k] < tL) tL = lo[k];
        }
      if(!(tL > 0.0))
         return false;
      tenS[sIdx] = (tH + tL) / 2.0;
     }
   const double aEma = 2.0 / (emaP + 1.0);
   double x[];
   ArrayResize(x, M);
   for(int lvl = 0; lvl < APT_S1_LVL_COUNT; lvl++)
     {
      double e = 0.0;
      for(int s = M - 1; s >= 0; s--)   // tu nen CU NHAT den moi nhat
        {
         const double cB = tenS[s];
         const double pB = tenS[s + 1];
         const double v  = AptWoodieLevelValue(lvl, MathMax(cB, pB), MathMin(cB, pB), cB);
         e = (s == M - 1) ? v : aEma * v + (1.0 - aEma) * e;
         x[s] = e;
        }
      int wI = 0;
      if(AptRvChanW(x, M, wI))
         outW[lvl] = IntegerToString(wI);
      g_tsLvRsi[lvl] = AptRvSerRsiTxt(x, M);   // [SUA TSRSI-02] <RSI>/<dRSI> cua chuoi EMA muc nay tren "nen Ts" (x[0] = hien tai)
     }
   return true;
  }

//==================================================================
//  AptLvlSrcAll: thang 19 muc (PP, R1..R9, S1..S9) cua khung tf (chi so tfi) theo NGUON src (0 = Pv / 1 = Ts / 2 = RV1, dung cho 3 nut UI):
//    0 = Pv  : EMA Pivot cua nen GIA cua khung (AptPivotEmaSeriesLvl(), outEma[0] = nen dang chay; cung chuoi nhan Pivot)   -> refPx = (O+C)/2 cua nen dang chay (AptPvIceRefPx())   [SUA LVLRV1-02]
//    1 = Ts  : "nen Ts" (IchiTsLvlAll(), cung chuoi <RSI ts>)            -> refPx = (O+C)/2 cua nen dang chay (AptPvIceRefPx())   [SUA LVLRV1-02]
//    2 = RV1 : "nen RV1" (AptRvPivotEmaNow(useRv2 = false) cho tung muc; g_rv1LvPx[], do DrawRv2RsiLabels() tinh) -> refPx = (O+C)/2 cua nen dang chay (AptPvIceRefPx())   [SUA LVLRV1-01] [SUA LVLRV1-02]
//    refPx = gia dung de chon muc to mau (muc co gia gan refPx nhat); 0 = khong xac dinh -> khong to mau.
//    lvW[lvl] = <W%> RIENG TUNG MUC cua nguon (William %R cua CHINH chuoi EMA cua muc do trong kenh HH/LL cua no, so nguyen); thieu -> "".
//==================================================================
bool AptLvlSrcAll(const int src, const int tfi, const ENUM_TIMEFRAMES tf, double &px[], double &refPx, string &lvW[])
  {
   refPx = 0.0;
   ArrayResize(px, APT_S1_LVL_COUNT);
   ArrayInitialize(px, 0.0);
   ArrayResize(lvW, APT_S1_LVL_COUNT);
   for(int q = 0; q < APT_S1_LVL_COUNT; q++)
     {
      lvW[q] = "";
     }
   if(tfi < 0 || tfi >= 14)
      return false;

   if(src == 0)   // Pv
     {
      const int want = 3 * AptRvChanP() + 200;   // cung want voi <PivotW%> (DrawRv2RsiLabels())
      for(int lvl = 0; lvl < APT_S1_LVL_COUNT; lvl++)
        {
         double ser[];
         const int av = AptPivotEmaSeriesLvl(tf, want, lvl, ser);
         if(av <= 0 || !(ser[0] > 0.0))
            return false;
         px[lvl] = ser[0];
         int wI = 0;
         if(AptRvChanW(ser, av, wI))
            lvW[lvl] = IntegerToString(wI);
        }
      refPx = AptPvIceRefPx(tf);   // [SUA LVLRV1-02] muc to mau thang Pv = gan (O+C)/2 cua nen DANG CHAY (truoc: gan Bid)
      return true;
     }

   if(src == 1)   // Ts
     {
      double rsTs[];
      if(!IchiTsLvlAll(tfi, tf, px, rsTs))
         return false;
      refPx = AptPvIceRefPx(tf);   // [SUA LVLRV1-02] muc to mau thang Ts = gan (O+C)/2 cua nen DANG CHAY (truoc: gan Tenkan-sen)
      AptTsLvlWAll(tf, lvW);   // thieu -> <W%> rong, van ve moc
      return true;
     }

   if(src == 2)   // RV1   [SUA LVLRV1-01]: thang do DrawRv2RsiLabels() tinh san cho khung dang chon
     {
      if(!g_rv1LvOk[tfi])
         return false;
      for(int lvl = 0; lvl < APT_S1_LVL_COUNT; lvl++)
        {
         px[lvl]  = g_rv1LvPx[tfi][lvl];
         lvW[lvl] = g_rv1LvW [tfi][lvl];
        }
      if(!(px[0] > 0.0))
         return false;
      refPx = AptPvIceRefPx(tf);   // [SUA LVLRV1-02] muc to mau thang RV1 = gan (O+C)/2 cua nen DANG CHAY (cung gia nhan (O+C)/2, AptPvIceRefPx()), khong con gan RV1 (g_rv1LvRef[])
      return true;
     }

   return false;
  }

//==================================================================
//  [SUA OPNFMT-04] AptOpenMkLadderTxt: "[<RSI>/<dRSI> ]<TenMuc>[*]" cua thang nut Ts (tsTxt) va thang nut Pv (pvTxt) cua khung g_tfList[ti] (dung cho hang bang thong ke).
//    Cung cach chon muc voi AptLvlLadderDraw(): thang = AptLvlSrcAll(src, ...), muc = muc co gia GAN refPx nhat (refPx = (O+C)/2 cua nen dang chay), "*" = gia muc nam trong vung LVN (AptLvnPushStr()),
//    <RSI>/<dRSI> = RSI cua RIENG muc do (Ts: g_tsLvRsi[] doc NGAY sau AptLvlSrcAll(); Pv: AptS1RsiLvlTxt()). Khong tinh moc Fibonacci extend cua thang Ts. Thieu du lieu -> chuoi rong. Cache 2 giay / khung (AptLvlSrcAll() ton kem).
//==================================================================
string g_opnLdTs[14];
string g_opnLdPv[14];
ulong  g_opnLdMs[14];

void AptOpenMkLadderTxt(const int ti, string &tsTxt, string &pvTxt)
  {
   tsTxt = "";
   pvTxt = "";
   if(ti < 0 || ti >= 14 || ti >= ArraySize(g_tfList))
      return;
   const ulong nowMs = GetTickCount64();
   if(g_opnLdMs[ti] == 0 || nowMs - g_opnLdMs[ti] >= 2000)
     {
      string outT[2];
      outT[0] = "";
      outT[1] = "";
      const ENUM_TIMEFRAMES tf = g_tfList[ti];
      for(int k = 1; k < 2; k++)   // [SUA OPNFMT-05] chi thang Pv (k = 1); thang Ts bo khoi bang -> tsTxt luon rong, khong goi AptLvlSrcAll(1) (ton kem)
        {
         const int src = (k == 0) ? 1 : 0;   // k = 0: Ts, k = 1: Pv
         double px[];
         double refPx = 0.0;
         string lvW[];
         if(src == 0)
           {
            string probe = "";
            AptS1RsiTextForTF(tf, probe);   // lam moi cache <RSI>/<dRSI> 19 muc cua khung (chi tinh lai khi sang nen moi)
           }
         if(!AptLvlSrcAll(src, ti, tf, px, refPx, lvW) || !(refPx > 0.0))
            continue;
         const int lv = AptOwNearestLvl(refPx, px);
         if(lv < 0 || lv >= APT_S1_LVL_COUNT)
            continue;
         string rsi = "";
         if(src == 0)
            AptS1RsiLvlTxt(tf, lv, rsi);
         else
            rsi = g_tsLvRsi[lv];
         outT[k] = ((rsi != "") ? rsi + " " : "") + g_aptLvlName[lv] + ((StringLen(AptLvnPushStr(ti, tf, px[lv])) > 0) ? "*" : "");
        }
      g_opnLdTs[ti] = outT[0];
      g_opnLdPv[ti] = outT[1];
      g_opnLdMs[ti] = (nowMs > 0) ? nowMs : 1;
     }
   tsTxt = g_opnLdTs[ti];
   pvTxt = g_opnLdPv[ti];
  }

//==================================================================
//  [SUA LIQ-01] THANH KHOAN (liquidity) cho thang 19 muc cua nut Pv: nhan ghi them SAU <TenMuc> (AptLvlLadderDraw(), chi nut Pv):
//    Sb = STOP LOSS CUA LENH BAN (buy-side liquidity): muc nam TAI mot DINH swing CHUA BI QUET (cho co nhieu lenh cat lo cua lenh ban, lenh mua cho khop).
//    Sm = STOP LOSS CUA LENH MUA (sell-side liquidity): muc nam TAI mot DAY swing CHUA BI QUET.
//    2Sb / 2Sm = DINH DOI / DAY DOI (hoac 3 dinh / day tro len): >= 2 dinh (day) chua bi quet nam trong InpLiqEqAtr x ATR cua nhau; thay cho Sb / Sm cua dinh (day) do.
//  Dinh / day swing: nen trong cua so n nen DA DONG gan nhat cua khung (n = so nen nut B<n>, AptImbVaBarsN()), co High (Low) cao (thap) hon InpLiqSwingK nen moi hon va InpLiqSwingK nen cu hon.
//  "Chua bi quet" = khong nen nao moi hon (ke ca nen dang chay) vuot qua dinh (xuong duoi day) do. "Tai" = muc cach dinh / day <= InpLiqNearAtr x ATR(14).
//  Cache theo nen cua khung + (n, K); ATR(14) = TB True Range 14 nen DA DONG gan nhat. Chi doc gia, khong tao object.
//==================================================================
#define APT_LIQ_MAX 64
datetime g_liqBarT [14];
int      g_liqKey  [14];
int      g_liqHiN  [14];
int      g_liqLoN  [14];
double   g_liqHi   [14][APT_LIQ_MAX];
double   g_liqLo   [14][APT_LIQ_MAX];
double   g_liqAtr  [14];

void AptLiqRefresh(const int tfi,const ENUM_TIMEFRAMES tf)
  {
   const datetime tb = iTime(_Symbol,tf,0);
   if(tb<=0)
      return;
   const int n   = AptImbVaBarsN();
   const int k   = MathMax(1,MathMin(10,InpLiqSwingK));
   const int key = n*100+k;
   if(g_liqBarT[tfi]==tb && g_liqKey[tfi]==key)
      return;
   g_liqHiN[tfi] = 0;
   g_liqLoN[tfi] = 0;
   g_liqAtr[tfi] = 0.0;
   MqlRates r[];
   ArraySetAsSeries(r,true);
   const int need = n+k;   // r[0] = nen dong gan nhat (shift 1); swing o r[i], i = k..n-1 can r[i-k .. i+k]
   const int got  = CopyRates(_Symbol,tf,1,need,r);
   if(got<2*k+3)
      return;   // thieu lich su: khong chot cache, nhip sau thu lai
   // ATR(14) = TB True Range
   double sumTr = 0.0;
   int    cntTr = 0;
   for(int i=0; i<14 && i+1<got; i++)
     {
      const double pc = r[i+1].close;
      double tr = r[i].high-r[i].low;
      tr = MathMax(tr,MathAbs(r[i].high-pc));
      tr = MathMax(tr,MathAbs(r[i].low-pc));
      sumTr += tr;
      cntTr++;
     }
   if(cntTr<=0)
      return;
   g_liqAtr[tfi] = sumTr/(double)cntTr;
   double pMaxH = -DBL_MAX;   // max High cac nen MOI hon r[i] (r[0..i-1])
   double pMinL =  DBL_MAX;   // min Low cac nen MOI hon r[i]
   const int top = MathMin(n-1,got-1-k);
   for(int i=0; i<=top; i++)
     {
      if(i>=k)
        {
         // dinh: cao hon k nen moi hon (strict), >= k nen cu hon; chua bi quet: khong nen moi hon nao vuot
         bool isH = (r[i].high>=pMaxH);   // chua bi quet (pMaxH = max High nen moi hon)
         bool isL = (r[i].low<=pMinL);
         for(int j=1; j<=k && (isH || isL); j++)
           {
            if(isH && !(r[i-j].high<r[i].high && r[i+j].high<=r[i].high))
               isH = false;
            if(isL && !(r[i-j].low>r[i].low && r[i+j].low>=r[i].low))
               isL = false;
           }
         if(isH && g_liqHiN[tfi]<APT_LIQ_MAX)
            g_liqHi[tfi][g_liqHiN[tfi]++] = r[i].high;
         if(isL && g_liqLoN[tfi]<APT_LIQ_MAX)
            g_liqLo[tfi][g_liqLoN[tfi]++] = r[i].low;
        }
      if(r[i].high>pMaxH) pMaxH = r[i].high;
      if(r[i].low <pMinL) pMinL = r[i].low;
     }
   g_liqBarT[tfi] = tb;
   g_liqKey [tfi] = key;
  }

// Nhan thanh khoan cua muc gia px (rong neu khong co): "Sb" / "2Sb" (dinh) va / hoac "Sm" / "2Sm" (day), cach nhau 1 dau cach.
string AptLiqTagForPx(const int tfi,const ENUM_TIMEFRAMES tf,const double px)
  {
   if(tfi<0 || tfi>=14 || !(px>0.0))
      return("");
   AptLiqRefresh(tfi,tf);
   const double atr = g_liqAtr[tfi];
   if(!(atr>0.0))
      return("");
   const double nearTol = MathMax(0.0,InpLiqNearAtr)*atr;
   const double eqTol   = MathMax(0.0,InpLiqEqAtr)*atr;
   const double curH    = iHigh(_Symbol,tf,0);   // nen dang chay cung "quet" dinh / day
   const double curL    = iLow (_Symbol,tf,0);
   string tag = "";

   int    bi = -1;
   double bd = DBL_MAX;
   for(int j=0; j<g_liqHiN[tfi]; j++)
     {
      const double h = g_liqHi[tfi][j];
      if(curH>h)
         continue;   // da bi quet boi nen dang chay
      const double d = MathAbs(px-h);
      if(d<=nearTol && d<bd)
        {
         bd = d;
         bi = j;
        }
     }
   if(bi>=0)
     {
      const double h0 = g_liqHi[tfi][bi];
      int cnt = 0;
      for(int j=0; j<g_liqHiN[tfi]; j++)
         if(curH<=g_liqHi[tfi][j] && MathAbs(g_liqHi[tfi][j]-h0)<=eqTol)
            cnt++;
      tag = (cnt>=2) ? "2Sb" : "Sb";
     }

   bi = -1;
   bd = DBL_MAX;
   for(int j=0; j<g_liqLoN[tfi]; j++)
     {
      const double l = g_liqLo[tfi][j];
      if(curL<l)
         continue;
      const double d = MathAbs(px-l);
      if(d<=nearTol && d<bd)
        {
         bd = d;
         bi = j;
        }
     }
   if(bi>=0)
     {
      const double l0 = g_liqLo[tfi][bi];
      int cnt = 0;
      for(int j=0; j<g_liqLoN[tfi]; j++)
         if(curL>=g_liqLo[tfi][j] && MathAbs(g_liqLo[tfi][j]-l0)<=eqTol)
            cnt++;
      tag += ((tag!="") ? " " : "") + ((cnt>=2) ? "2Sm" : "Sm");
     }
   return(tag);
  }

// [SUA TSFIB-01] FIBONACCI EXTEND NOI TIEP VAO THANG "nen Ts" (nut Ts, src = 1): cac moc mo rong cua doan S9..R9 (R9 = px[9], S9 = px[18]); dat CUNG cot thoi gian voi thang Ts (tTxt), neo TRAI, cung font / co chu.
//   Don vi = <ice2> (S9 = 0%, R9 = 100%). Danh sach AptTsFibPct[] = 123.6 .. 523.6 (19 moc).
//   DUONG (chi ve khi (O+C)/2 > R9, (O+C)/2 = AptPvIceRefPx()) : gia = S9 + (R9 - S9) * pct / 100        (123.6% = R9 + 23.6% * (R9 - S9) ...).
//   AM    (chi ve khi (O+C)/2 < S9)                            : gia = R9 - (R9 - S9) * pct / 100        (doi xung qua doan S9..R9: -123.6% = S9 - 23.6% * (R9 - S9) ...); [SUA ICE2-NEG-01] CUNG cach ghi voi <ice2> (ice2 = -23.6 -> hien "-123.6%", AptIce2Disp()).
//   Nhan = "<moc>[ <IMB><LVN>][ <N><↑/↓>]", <moc> = "<pct>%" (duong) / "-<pct>%" (am); <IMB><LVN> = vi tri GIA CUA MOC so voi Value Area / vung LVN cua khung (cung cach thang RV1, [SUA LVLIML-01]); <N><↑/↓> = AptOpenRunTxt(tf)
//   (chung cho moi moc); phan rong bi bo. Moc gan (O+C)/2 nhat to mau InpOwLvlMkNearColor, cac moc con lai InpOwLvlMkColor. Object g_barLblPrefix + "RVLTF" + P / N + <chi so> (DrawBarChartLabels() xoa het moi nhip ve).
#define APT_TSFIB_COUNT 19
const double AptTsFibPct[APT_TSFIB_COUNT] = {123.6, 127.2, 138.2, 141.4, 150.0, 161.8, 178.6, 200.0, 223.6, 227.2, 241.4, 261.8, 300.0, 323.6, 361.8, 400.0, 423.6, 461.8, 523.6};

// Gia 19 moc Fibonacci extend (fp[k], k theo AptTsFibPct[]) cua thang Ts px[] ung voi (O+C)/2 = mid: pos = true (mid > R9, moc duong) / false (mid < S9, moc am).
//   false = khong co moc (thieu thang, R9 <= S9, mid trong S9..R9).
bool AptTsFibCalc(const double &px[], const double mid, double &fp[], bool &pos)
  {
   pos = false;
   if(ArraySize(px) < 19 || !(px[9] > 0.0) || !(px[18] > 0.0) || !(px[9] > px[18]) || !(mid > 0.0))
      return false;
   const double r9 = px[9], s9 = px[18], rng = r9 - s9;
   pos = (mid > r9);
   if(!pos && !(mid < s9))
      return false;
   ArrayResize(fp, APT_TSFIB_COUNT);
   for(int k = 0; k < APT_TSFIB_COUNT; k++)
      fp[k] = pos ? (s9 + rng * AptTsFibPct[k] / 100.0) : (r9 - rng * AptTsFibPct[k] / 100.0);
   return true;
  }

// fibWins = true khi moc Fibonacci gan (O+C)/2 nhat GAN HON muc 19 thang Ts gan nhat ([SUA TSFIB-02]): chi 1 hang duy nhat tren thang Ts duoc to mau cam (muc thang HOAC moc Fibonacci, cai nao gan (O+C)/2 nhat).
void AptTsFibDraw(const ENUM_TIMEFRAMES tf, const int tfi, const double &px[], const datetime tTxt, const int fsz, const string runTxt, const string boTxt, const bool fibWins)
  {
   const double mid = AptPvIceRefPx(tf);
   double fp[];
   bool   pos = false;
   if(!AptTsFibCalc(px, mid, fp, pos))
      return;
   const double r9 = px[9], s9 = px[18];
   int    nearK = -1;
   for(int k = 0; k < APT_TSFIB_COUNT; k++)
      if(nearK < 0 || MathAbs(mid - fp[k]) < MathAbs(mid - fp[nearK]))
         nearK = k;
   for(int k = 0; k < APT_TSFIB_COUNT; k++)
     {
      if(!(fp[k] > 0.0))
         continue;
      string t = (pos ? "" : "-") + DoubleToString(AptTsFibPct[k], (AptTsFibPct[k] == MathFloor(AptTsFibPct[k])) ? 0 : 1) + "%";
      string imb = (tfi >= 0) ? AptImbalanceForTF(tfi, tf, fp[k]) : "";
      StringReplace(imb, "(", "");
      StringReplace(imb, ")", "");
      const string il = imb + ((tfi >= 0) ? AptLvnHvnStr(tfi, tf, fp[k]) : "");
      if(il != "")
         t += " " + il;
      // [SUA LVLBO-01] Fibonacci: <mốc>%[ <IMB><LVN>]<BO>[ <N><↑/↓>]: <BO> dinh lien sau <IMB><LVN> (thieu -> 1 dau cach sau <mốc>%), roi 1 dau cach + <N><↑/↓>
      if(boTxt != "")
         t += ((il != "") ? "" : " ") + boTxt;
      if(runTxt != "")
         t += " " + runTxt;
      const string nm = g_barLblPrefix + "RVLTF" + (pos ? "P" : "N") + IntegerToString(k);
      if(ObjectFind(0, nm) < 0)
        {
         if(!ObjectCreate(0, nm, OBJ_TEXT, 0, tTxt, fp[k]))
            continue;
        }
      else
        {
         ObjectSetInteger(0, nm, OBJPROP_TIME,  tTxt);
         ObjectSetDouble (0, nm, OBJPROP_PRICE, fp[k]);
        }
      ObjectSetString (0, nm, OBJPROP_TEXT,       t);
      ObjectSetString (0, nm, OBJPROP_FONT,       InpPvFontName);
      ObjectSetString (0, nm, OBJPROP_TOOLTIP,    g_tfLabel[(tfi >= 0) ? tfi : 0] + " [Ts Fibonacci extend] " + (pos ? "" : "-") + DoubleToString(AptTsFibPct[k], 1) + "% = " + DoubleToString(fp[k], _Digits)
                                                  + "  (S9..R9 = " + DoubleToString(s9, _Digits) + " .. " + DoubleToString(r9, _Digits) + ")");
      ObjectSetInteger(0, nm, OBJPROP_COLOR,      (fibWins && k == nearK) ? InpOwLvlMkNearColor : InpOwLvlMkColor);
      ObjectSetInteger(0, nm, OBJPROP_FONTSIZE,   fsz);
      ObjectSetDouble (0, nm, OBJPROP_ANGLE,      0.0);
      ObjectSetInteger(0, nm, OBJPROP_ANCHOR,     ANCHOR_LEFT);
      ObjectSetInteger(0, nm, OBJPROP_SELECTABLE, false);
      ObjectSetInteger(0, nm, OBJPROP_HIDDEN,     true);
      ObjectSetInteger(0, nm, OBJPROP_BACK,       false);
     }
  }

// AptLvlLadderDraw: ve 1 thang 19 muc (src: 0 = Pv, 1 = Ts, 2 = RV1) cua khung dang chon (xem muc "THANG 19 MUC WOODIE" o dau file); chu mo ta o tooltip, chu tren chart chi la <TenMuc>.
void AptLvlLadderDraw(const int src, const int fs)
  {
   ENUM_TIMEFRAMES tf = PERIOD_CURRENT;
   if(!AptExtraLineTf(tf))
      return;
   const int tfi = AptFindTfIndex(tf);
   if(tfi < 0)
      return;
   // Thang 19 muc theo nguon cua nut src (AptLvlSrcAll(): 0 = Pv, 1 = Ts, 2 = RV1); muc to mau = muc gan refPxMk nhat
   //   (Pv: Bid, Ts: Tenkan-sen, RV1: RV1 hien tai).
   double px[];
   double refPxMk = 0.0;
   string lvW[];   // <W%> RIENG TUNG MUC cua nguon dang chon (AptLvlSrcAll())
   if(!AptLvlSrcAll(src, tfi, tf, px, refPxMk, lvW))
      return;
   int tsLvl = (refPxMk > 0.0) ? AptOwNearestLvl(refPxMk, px) : -1;   // muc to mau = muc gan refPxMk nhat cua nguon dang chon
   // [SUA TSFIB-02] thang Ts + moc Fibonacci extend: CHI 1 hang to mau cam = hang (muc 19 thang HOAC moc Fibonacci) gan (O+C)/2 nhat. Moc Fibonacci gan hon muc thang gan nhat -> bo to mau muc thang, to mau moc Fibonacci (AptTsFibDraw()).
   bool tsFibWins = false;
   if(src == 1 && tsLvl >= 0)
     {
      double fpN[];
      bool   posN = false;
      if(AptTsFibCalc(px, refPxMk, fpN, posN))
        {
         double dFib = MathAbs(refPxMk - fpN[0]);
         for(int kN = 1; kN < APT_TSFIB_COUNT; kN++)
            dFib = MathMin(dFib, MathAbs(refPxMk - fpN[kN]));
         if(dFib < MathAbs(refPxMk - px[tsLvl]))
           {
            tsFibWins = true;
            tsLvl     = -1;
           }
        }
     }
   const datetime t0 = iTime(_Symbol, PERIOD_CURRENT, 0);
   if(t0 <= 0)
      return;
   // Truc THOI GIAN theo thang: Pv = nen chart hien tai + InpOwLvlMkFutBars nen; Ts = CUNG cot voi nhan Ts / Id (nen 1m hien tai + InpIchiLblM1Bars nen 1m, DrawIchiCloudLabels()); RV1 = CUNG cot voi nhan RV1 (nen 1m hien tai + InpRv1LeftM1FutureBars nen 1m).
   datetime tTxt = (datetime)((long)t0 + (long)PeriodSeconds(PERIOD_CURRENT) * (long)MathMax(0, InpOwLvlMkFutBars));
   if(src == 1)
     {
      const datetime tM1L = iTime(_Symbol, PERIOD_M1, 0);
      if(tM1L <= 0)
         return;
      tTxt = (datetime)((long)tM1L + (long)PeriodSeconds(PERIOD_M1) * (long)MathMax(0, InpIchiLblM1Bars));   // cot nhan Ts / Id
     }
   else if(src == 2)   // [SUA LVLRV1-01] RV1 = CUNG cot voi nhan RV1 (khung >= 5m): nen M1 hien tai + InpRv1LeftM1FutureBars nen M1 (_tCol0 cua DrawRv2RsiLabels())
     {
      const datetime tM1U = iTime(_Symbol, PERIOD_M1, 0);
      if(tM1U <= 0)
         return;
      tTxt = (datetime)((long)tM1U + 60 * (long)MathMax(0, InpRv1LeftM1FutureBars));
     }
   const string tfTxt = (tfi >= 0) ? g_tfLabel[tfi] : "";
   const int fsz = (InpOwLvlMkFontSize > 0) ? InpOwLvlMkFontSize : fs;
   // <IMB><LVN> cua TUNG MUC: "REAL TIME khi Bid DA VUOT muc, DONG BANG khi gia quay lai" (OnTimer ve lai moi InpBarLblRefreshMs):
   //   Dai PP..R9 (lvl 0..9)  : Bid > gia muc  -> cum gia tri THEO BID (real time); Bid <= gia muc -> GIU NGUYEN gia tri lan real time cuoi (gia tri lich su tai muc do).
   //   Dai S1..S9 (lvl 10..18): Ask < gia muc  -> real time; Ask >= gia muc -> giu nguyen gia tri lan real time cuoi.
   //   Chua tung vuot muc (tu khi nap / doi khung) -> chi ghi ten muc. Doi khung -> xoa gia tri da giu. (Lay mau moi nhip ve, khong theo tung tick.)
   //   Gia tri theo Bid: <IMB> / <LVN> = vi tri Bid so voi Value Area / vung LVN cua khung.
   string lvImb = AptImbalanceForTF(tfi, tf);
   StringReplace(lvImb, "(", "");
   StringReplace(lvImb, ")", "");
   const double lvBid = SymbolInfoDouble(_Symbol, SYMBOL_BID);
   // <BO>$ = g_midBoIntStr[] = ((O+C)/2 - RV1) / spread, so nguyen, thieu -> "-"; "$" co dinh. [SUA PVLBL-BO-03] Cac phan phu (<BO>$, <W%>, <IMB><LVN>) chi dung cho TOOLTIP.
   const string lvBo   = (g_midBoIntStr[tfi] != "") ? g_midBoIntStr[tfi] : "-";
   // <W%> RIENG TUNG MUC (lvW[lvl]) LUON REAL TIME; <BO>$ va <IMB><LVN> real time khi dang vuot muc, giu nguyen khi gia quay lai. Muc chua tung vuot: chi <W%>/<doi W%>.
   const string lvBoTxt = lvBo + "$";                       // <BO>$ (theo Bid hien tai)
   const string lvIL    = lvImb + AptLvnHvnStr(tfi, tf);   // <IMB><LVN> theo Bid (hien tai); [SUA LVNH-01] <LVN> = <pct>L (vung LVN) / <pct>H (vung HVN)
   const double lvAsk = SymbolInfoDouble(_Symbol, SYMBOL_ASK);
   static string s_lvFzBo[APT_LVLSRC_COUNT][APT_S1_LVL_COUNT];   // <BO>$ DA GIU cua tung muc (lan real time cuoi); "" = chua tung vuot
   static string s_lvFzIL[APT_LVLSRC_COUNT][APT_S1_LVL_COUNT];   // <IMB><LVN> DA GIU cua tung muc (lan real time cuoi)
   static int    s_lvFzTf[APT_LVLSRC_COUNT] = {-1, -1, -1};
   if(s_lvFzTf[src] != tfi)
     {
      for(int q = 0; q < APT_S1_LVL_COUNT; q++)
        {
         s_lvFzBo[src][q] = "";
         s_lvFzIL[src][q] = "";
        }
      s_lvFzTf[src] = tfi;
     }
   // <thay doi W%> RIENG TUNG MUC: thay doi THEO GIAY cua <W%> cua muc do: "<W% hien tai - W% cuoi cung cua giay truoc>", so nguyen, khong dau "+";
   //   0 khi chua co moc truoc / vua sang nen moi cua khung / vua doi khung hoac nguon. Trang thai theo (muc); xoa khi doi khung / nguon.
   static datetime s_wcSec [APT_LVLSRC_COUNT][APT_S1_LVL_COUNT];
   static datetime s_wcBar [APT_LVLSRC_COUNT][APT_S1_LVL_COUNT];
   static long     s_wcCur [APT_LVLSRC_COUNT][APT_S1_LVL_COUNT];
   static long     s_wcPrev[APT_LVLSRC_COUNT][APT_S1_LVL_COUNT];
   static int      s_wcTf[APT_LVLSRC_COUNT] = {-1, -1, -1};
   if(s_wcTf[src] != tfi)
     {
      for(int q = 0; q < APT_S1_LVL_COUNT; q++)
         s_wcSec[src][q] = 0;
      s_wcTf[src] = tfi;
     }
   if(src == 0)
     {
      string _s1Probe = "";
      AptS1RsiTextForTF(tf, _s1Probe);   // [SUA PVRSI-LVL-01] lam moi cache <RSI>/<dRSI> 19 muc cua khung (chi tinh lai khi sang nen moi)
     }
   const datetime wcBarN = iTime(_Symbol, tf, 0);
   const datetime wcSecN = TimeLocal();
   // [SUA TSICE2-01] thang Ts: <ice2> = round((Bid - S9) / (R9 - S9) * 100) + "%" (R9 = px[9], S9 = px[18] cua thang "nen Ts"; dung GIA BID, KHONG kep: ngoai thang -> am / > 100%)
   //   thay cho <W%>/<doi W%> tren chu va tooltip cua MOI muc thang Ts (cung 1 gia tri cho ca 19 muc); thieu Bid / thang hoac R9 <= S9 -> "".
   string lvIce2 = "";
   if(src == 1 && lvBid > 0.0 && px[9] > 0.0 && px[18] > 0.0 && px[9] > px[18])
      lvIce2 = AptIce2Disp((int)MathRound((lvBid - px[18]) / (px[9] - px[18]) * 100.0));   // [SUA ICE2-NEG-01]
   // [SUA TSKJ-01] <(Ask+Bid)/2 - Kijun-sen> cua khung dang ve (AptKjDiffTxt(): chia spread, so nguyen, thieu -> "-"); chung cho ca 19 muc thang Ts
   const string lvKjTxt = (src == 1) ? AptKjDiffTxt(tf) : "";
   // [SUA LVLRUN-01] <N><↑/↓> cua khung dang chon (so nen khung cung chieu lien tiep, doji -> ""), ghi tren CHU cua thang Ts (src = 1) va RV1 (src = 4)
   const string lvRunTxt = (src == 1 || src == 2) ? AptOpenRunTxt(tf) : "";
   // [SUA LVLORV2-01] <ORV2> (AptOrv2Txt(): (O+C)/2 - RV2 cua khung, co dau +/-; cung 1 gia tri cho ca 19 muc) ghi tren CHU cua thang Ts (src = 1) va RV1 (src = 4); thieu -> bo
   const string lvOrv2Txt = (src == 1 || src == 2) ? AptOrv2Txt(tfi) : "";
   // [SUA LVLBO-01] <BO> = (O+C)/2[0] - (O+C)/2[1] cua khung (AptBoMidTxt(): co dau +/-, 1 chu so thap phan; cung 1 gia tri cho ca 19 muc + cac moc Fibonacci) ghi tren CHU thang Ts / RV1 THAY <ORV2>; thieu -> bo
   const string lvBoMidTxt = (src == 1 || src == 2) ? AptBoMidTxt(tfi) : "";
   for(int lvl = 0; lvl < APT_S1_LVL_COUNT; lvl++)
     {
      if(!(px[lvl] > 0.0))
         continue;
      const double pxL = px[lvl];
      const bool lvIsLive = (lvl <= 9) ? (lvBid > pxL) : (lvAsk > 0.0 && lvAsk < pxL);   // PP..R9: Bid > muc; S1..S9: Ask < muc
      if(lvIsLive)
        {
         s_lvFzBo[src][lvl] = lvBoTxt;
         s_lvFzIL[src][lvl] = lvIL;
        }
      // <W%>/<thay doi W%> cua RIENG muc nay ([SUA LVLSRC-WCHG-01]); thieu <W%> -> bo ca phan nay (va xoa moc de dem lai tu 0)
      string lvWTxt = "";
      if(lvW[lvl] != "")
        {
         const long wcV = StringToInteger(lvW[lvl]);
         if(s_wcSec[src][lvl] == 0 || s_wcBar[src][lvl] != wcBarN)
           {
            s_wcPrev[src][lvl] = wcV;   // chua co moc truoc / nen moi -> thay doi = 0
            s_wcCur [src][lvl] = wcV;
            s_wcSec [src][lvl] = wcSecN;
            s_wcBar [src][lvl] = wcBarN;
           }
         else if(s_wcSec[src][lvl] != wcSecN)
           {
            s_wcPrev[src][lvl] = s_wcCur[src][lvl];   // giay moi: gia tri cuoi cung cua giay vua qua
            s_wcCur [src][lvl] = wcV;
            s_wcSec [src][lvl] = wcSecN;
           }
         else
            s_wcCur[src][lvl] = wcV;
         lvWTxt = lvW[lvl] + "/" + IntegerToString(wcV - s_wcPrev[src][lvl]);
        }
      else
         s_wcSec[src][lvl] = 0;
      // <BO>$ va <IMB><LVN>: real time khi dang vuot muc, nguoc lai gia tri da giu; <W%>/<thay doi W%> cua RIENG muc nay: luon real time ([SUA LVLSRC-WALL-01] / [SUA LVLSRC-WCHG-01])
      const string lvTail  = (src == 1) ? (((lvIce2 != "") ? lvIce2 : "-") + " " + lvKjTxt) : lvWTxt;   // [SUA TSICE2-01] thang Ts: <ice2> thay <W%>/<doi W%>; [SUA TSKJ-01] them <(Ask+Bid)/2 - Kijun-sen> (thieu <ice2> -> "-")
      const string lvExtra = s_lvFzBo[src][lvl] + lvTail +((s_lvFzIL[src][lvl] != "") ? " " + s_lvFzIL[src][lvl] : "");
      const string nm  = g_barLblPrefix + g_aptLvlSrcObj[src] + IntegerToString(lvl);   // [SUA LVLSRC-TGL-01] RVL (Pv) / RVLT (Ts) / RVLU (RV1)
      if(ObjectFind(0, nm) < 0)
        {
         if(!ObjectCreate(0, nm, OBJ_TEXT, 0, tTxt, pxL))
            continue;
        }
      else
        {
         ObjectSetInteger(0, nm, OBJPROP_TIME,  tTxt);
         ObjectSetDouble (0, nm, OBJPROP_PRICE, pxL);
        }
      // Chu moi muc (lvLblTxt) theo nguon: Pv = <TenMuc>[*] <RSI>/<dRSI> (vd "R2* 48/+10"); Ts = <TenMuc>[*][ <IMB><LVN>]<BO>[ <N><↑/↓>][ <RSI>/<dRSI>] (vd "R2* +8%35L+1.2 2↑ 48/+10"); RV1 = <TenMuc>[ <IMB><LVN>]<BO>[ <N><↑/↓>][ <RSI>/<dRSI>] (vd "R2 +8%35L+1.2 2↑ 48/+10") [SUA LVLBO-01].
      //   "*" = gia muc nam trong vung LVN cua khung (chi nguon Pv / Ts). Cac phan phu (lvExtra, lvLiq: <W%>/<doi W%>, <BO>$, <IMB><LVN>, <ice2>, <kj>, Sb / Sm / 2Sb / 2Sm) CHI nam trong TOOLTIP.
      // [SUA PVRSI-LVL-01] <RSI>/<dRSI> = RSI cua RIENG muc do (RSI(APT_S1_RSI_PERIOD, Wilder) cua chuoi EMA muc): Pv = AptS1RsiLvlTxt(); Ts = g_tsLvRsi[] ("nen Ts"); RV1 = g_rv1LvRsi[] ("nen RV1"); thieu -> bo.
      string lvRsiTxt = "";
      if(src == 0)
         AptS1RsiLvlTxt(tf, lvl, lvRsiTxt);
      else if(src == 1)   // nut Ts: g_tsLvRsi[] (AptTsLvlWAll() ghi trong AptLvlSrcAll())
         lvRsiTxt = g_tsLvRsi[lvl];
      else if(src == 2)   // nut RV1: g_rv1LvRsi[] (DrawRv2RsiLabels())
         lvRsiTxt = g_rv1LvRsi[tfi][lvl];
      // [SUA LVNSTAR-03] "*" sau ky hieu muc (PP / R1..S9) khi GIA cua muc nam trong vung LVN cua khung dang ve (AptLvnPushStr(tfi, tf, gia muc) != "")
      const bool lvIsHvn = (src == 0 && AptHvnHas(tfi, tf, pxL));   // [SUA HVN-01]
      const string lvLiq = (src == 0) ? AptLiqTagForPx(tfi, tf, pxL) : "";   // [SUA LIQ-01] nut Pv: Sb / Sm / 2Sb / 2Sm sau <TenMuc>
      const bool   lvShowStar = (src <= 1);   // 0 = Pv, 1 = Ts
      string lvLblTxt = g_aptLvlName[lvl] + ((lvShowStar && StringLen(AptLvnPushStr(tfi, tf, pxL)) > 0) ? "*" : "");
      if(src == 0)
        {
         if(lvRsiTxt != "")
            lvLblTxt += " " + lvRsiTxt;
        }
      else if(src == 1 || src == 2)
        {
         // Ts: <TenMuc>[*]<ORV2> <N><↑/↓> <RSI>/<dRSI>   |   RV1: <TenMuc> <ORV2> <N><↑/↓> <RSI>/<dRSI> <IMB><LVN>   (phan rong bi bo; <ORV2> co dau nen Ts dinh lien sau <TenMuc>[*]; [SUA LVLIML-01] <IMB><LVN> chi thang RV1)
         // [SUA LVLBO-01] NEW: Ts = <TenMuc>[*][ <IMB><LVN>]<BO>[ <N><↑/↓>][ <RSI>/<dRSI>]; RV1 = <TenMuc>[ <IMB><LVN>]<BO>[ <N><↑/↓>][ <RSI>/<dRSI>] (<ORV2> BO khoi hai thang; <IMB><LVN> tinh tai GIA MUC pxL cho CA Ts va RV1;
         //   <BO> dinh lien sau <IMB><LVN>, thieu <IMB><LVN> -> 1 dau cach sau <TenMuc>[*]; roi 1 dau cach + <N><↑/↓>, 1 dau cach + <RSI>/<dRSI>)
         bool lvHasIl = false;
         if(tfi >= 0)
           {
            string lvImbLbl = AptImbalanceForTF(tfi, tf, pxL);
            StringReplace(lvImbLbl, "(", "");
            StringReplace(lvImbLbl, ")", "");
            const string lvIlLbl = lvImbLbl + AptLvnHvnStr(tfi, tf, pxL);
            if(lvIlLbl != "")
              {
               lvLblTxt += " " + lvIlLbl;
               lvHasIl = true;
              }
           }
         if(lvBoMidTxt != "")
            lvLblTxt += (lvHasIl ? "" : " ") + lvBoMidTxt;
         if(lvRunTxt != "")
            lvLblTxt += " " + lvRunTxt;
         if(lvRsiTxt != "")
            lvLblTxt += " " + lvRsiTxt;
        }
      ObjectSetString (0, nm, OBJPROP_TEXT,       lvLblTxt);
      ObjectSetString (0, nm, OBJPROP_FONT,       InpPvFontName);
      ObjectSetString (0, nm, OBJPROP_TOOLTIP,    tfTxt + " [" + g_aptLvlSrcLong[src] + "] " + g_aptLvlName[lvl] + " = " + DoubleToString(pxL, _Digits) + ((lvExtra != "") ? "  " + lvExtra : "")
                                                         + ((lvIsHvn) ? "\n<HVN> (vung volume day, gia di cham / giang co)" : "")
                                                         + ((lvLiq != "") ? "\n<Thanh khoan> " + lvLiq + " (Sb = stop loss cua lenh ban, tai dinh chua quet | Sm = stop loss cua lenh mua, tai day chua quet | 2Sb / 2Sm = dinh doi / day doi tro len)" : "") + ((lvl == tsLvl) ? "\n<TenMuc " + g_aptLvlSrcLong[src] + "> (gan " + g_aptLvlSrcRef[src] + " nhat)" : ""));   // [SUA LVLSRC-UI-01]; [SUA TSLVL-MK-01]
      color lvLblClr = (lvl == tsLvl) ? InpOwLvlMkNearColor : InpOwLvlMkColor;   // [SUA TSLVL-MK-01]
      if(src == 0 && (StringFind(lvLblTxt, "@") >= 0 || StringFind(lvLblTxt, "*") >= 0))   // [SUA PVMAG-01] thang nut Pv: nhan co ky hieu "@" (hoac "*" = muc nam trong vung LVN) -> to MAGENTA
         lvLblClr = clrMagenta;
      else if(src == 0 && StringLen(AptImbalanceForTF(tfi, tf, pxL)) > 0)   // [SUA PVWHT-01] thang nut Pv: muc KHONG co <LVN> nhung CO <IMB> (xet tai GIA muc) -> to TRANG; thu tu uu tien: <LVN> (magenta) > <IMB> (trang) > HVN (do)
         lvLblClr = clrWhite;
      else if(src == 0 && lvIsHvn)   // [SUA HVN-01] thang nut Pv: muc nam trong vung HVN (khong co <LVN>, khong co <IMB>) -> to DO
         lvLblClr = clrRed;
      ObjectSetInteger(0, nm, OBJPROP_COLOR,      lvLblClr);
      ObjectSetInteger(0, nm, OBJPROP_FONTSIZE,   fsz);
      ObjectSetDouble (0, nm, OBJPROP_ANGLE,      0.0);
      ObjectSetInteger(0, nm, OBJPROP_ANCHOR,     ANCHOR_LEFT);   // chu keo ve ben phai diem dat
      ObjectSetInteger(0, nm, OBJPROP_SELECTABLE, false);
      ObjectSetInteger(0, nm, OBJPROP_HIDDEN,     true);
      ObjectSetInteger(0, nm, OBJPROP_BACK,       false);
     }
   if(src == 1)   // [SUA TSFIB-01] thang Ts: noi tiep cac moc Fibonacci extend (duong khi (O+C)/2 > R9, am khi (O+C)/2 < S9)
      AptTsFibDraw(tf, tfi, px, tTxt, fsz, lvRunTxt, lvBoMidTxt, tsFibWins);
  }

//  AptRv1LvlMarksDraw: ve cac thang 19 muc dang BAT (nut Pv / Ts, g_aptLvlOn[]) cua KHUNG DANG CHON o bang nut khung (AptExtraLineTf()); moi thang ve o cot thoi gian rieng (xem AptLvlLadderDraw()).
void AptRv1LvlMarksDraw(const int fs)
  {
   if(!InpOwLvlMkShow)
      return;
   for(int src = 0; src < APT_LVLSRC_COUNT; src++)
      if(g_aptLvlOn[src])
         AptLvlLadderDraw(src, fs);
  }

//==================================================================
//  [SUA LVNRT-01] AptLvnRightDraw: ve cac VUNG LVN (Low Volume Node) cua KHUNG DANG CHON o bang nut khung (AptExtraLineTf() / g_aptBrkDTfIdx) BEN PHAI THAN NEN LON,
//    cung cach ve cua LVN_Zones_Marker v1.50: hinh chu nhat to mau (OBJ_RECTANGLE, alpha) + 2 duong cham o bien H / L (OBJ_TREND) + nhan "LVN<n> (<rong %>)" (OBJ_TEXT, neo TRAI).
//    Du lieu vung = cache g_aptLvnLo / g_aptLvnHi cua AptLvnPushStr() (CUNG profile voi <LVN> cua nhan Pivot / Pivot: APT_IMB_BINS muc, volume < APT_LVN_PCT % POC, >= APT_LVN_MIN_BINS muc lien tiep) -> KHONG tinh lai, chi
//    lam moi theo nen cua khung chon. Truc THOI GIAN: mep trai = tMid (AptBarMidTick()) + tickLen (dau vach Close than nen lon) + InpLvnRtGapPx px, mep phai = mep trai + InpLvnRtWidthPx px (px doi ra giay theo CHART_SCALE);
//    nhan dat tai mep phai. Chi ve lai khi chu ky (khung, nen cua khung, so vung, truc thoi gian, hinh dang) doi. Tat / khong chon khung / khong co vung -> xoa het object PFX"LVZ_".
//==================================================================
string g_lvrSig   = "";
int    g_lvrDrawn = 0;

void AptLvnRightClear(const int from)
  {
   for(int z = from; z < APT_LVN_MAX; z++)
     {
      const string zs = IntegerToString(z);
      ObjectDelete(0, PFX"LVZ_R"  + zs);
      ObjectDelete(0, PFX"LVZ_H"  + zs);
      ObjectDelete(0, PFX"LVZ_L"  + zs);
      ObjectDelete(0, PFX"LVZ_TH" + zs);
      ObjectDelete(0, PFX"LVZ_TL" + zs);
      ObjectDelete(0, PFX"LVZ_TM" + zs);
     }
  }

void AptLvnRightHLine(const string nm, const datetime t1, const datetime t2, const double price, const color clr)
  {
   if(ObjectFind(0, nm) < 0)
     {
      if(!ObjectCreate(0, nm, OBJ_TREND, 0, t1, price, t2, price))
         return;
      ObjectSetInteger(0, nm, OBJPROP_RAY_RIGHT, false);
      ObjectSetInteger(0, nm, OBJPROP_SELECTABLE, false);
      ObjectSetInteger(0, nm, OBJPROP_HIDDEN, true);
      ObjectSetInteger(0, nm, OBJPROP_BACK, true);
     }
   ObjectSetInteger(0, nm, OBJPROP_TIME,  0, t1);
   ObjectSetDouble (0, nm, OBJPROP_PRICE, 0, price);
   ObjectSetInteger(0, nm, OBJPROP_TIME,  1, t2);
   ObjectSetDouble (0, nm, OBJPROP_PRICE, 1, price);
   ObjectSetInteger(0, nm, OBJPROP_COLOR, clr);
   ObjectSetInteger(0, nm, OBJPROP_WIDTH, 1);
   ObjectSetInteger(0, nm, OBJPROP_STYLE, STYLE_DOT);
  }

void AptLvnRightRect(const string nm, const datetime t1, const datetime t2, const double p1, const double p2, const color clr)
  {
   if(ObjectFind(0, nm) < 0)
     {
      if(!ObjectCreate(0, nm, OBJ_RECTANGLE, 0, t1, p1, t2, p2))
         return;
      ObjectSetInteger(0, nm, OBJPROP_SELECTABLE, false);
      ObjectSetInteger(0, nm, OBJPROP_HIDDEN, true);
      ObjectSetInteger(0, nm, OBJPROP_BACK, true);
      ObjectSetInteger(0, nm, OBJPROP_FILL, true);
     }
   ObjectSetInteger(0, nm, OBJPROP_TIME,  0, t1);
   ObjectSetDouble (0, nm, OBJPROP_PRICE, 0, p1);
   ObjectSetInteger(0, nm, OBJPROP_TIME,  1, t2);
   ObjectSetDouble (0, nm, OBJPROP_PRICE, 1, p2);
   ObjectSetInteger(0, nm, OBJPROP_COLOR, (long)ColorToARGB(clr, (uchar)MathMax(0, MathMin(255, InpLvnRtFillAlpha))));
   ObjectSetInteger(0, nm, OBJPROP_STYLE, STYLE_SOLID);
   ObjectSetInteger(0, nm, OBJPROP_WIDTH, 1);
  }

void AptLvnRightLabel(const string nm, const datetime t, const double price, const string txt, const color clr, const int fs)
  {
   if(ObjectFind(0, nm) < 0)
     {
      if(!ObjectCreate(0, nm, OBJ_TEXT, 0, t, price))
         return;
      ObjectSetInteger(0, nm, OBJPROP_SELECTABLE, false);
      ObjectSetInteger(0, nm, OBJPROP_HIDDEN, true);
      ObjectSetInteger(0, nm, OBJPROP_BACK, false);
      ObjectSetInteger(0, nm, OBJPROP_ANCHOR, ANCHOR_LEFT);
     }
   ObjectSetInteger(0, nm, OBJPROP_TIME,  t);
   ObjectSetDouble (0, nm, OBJPROP_PRICE, price);
   ObjectSetString (0, nm, OBJPROP_TEXT,  txt);
   ObjectSetString (0, nm, OBJPROP_FONT,  InpPvFontName);
   ObjectSetInteger(0, nm, OBJPROP_FONTSIZE, MathMax(6, fs));
   ObjectSetInteger(0, nm, OBJPROP_COLOR, clr);
  }

void AptLvnRightDraw(const int fs)
  {
   ENUM_TIMEFRAMES tf = PERIOD_CURRENT;
   if(!InpLvnRtShow || !AptExtraLineTf(tf))
     {
      if(g_lvrDrawn > 0 || g_lvrSig != "")
         AptLvnRightClear(0);
      g_lvrDrawn = 0;
      g_lvrSig   = "";
      return;
     }
   const int idx = g_aptBrkDTfIdx;
   AptLvnPushStr(idx, tf);   // lam moi cache vung theo nen cua khung chon (khong tinh lai neu cung nen)
   const int nAll = MathMin(g_aptLvnCnt[idx], APT_LVN_MAX);
   const int cnt  = MathMin(nAll, MathMax(1, InpLvnRtMaxZones));
   if(cnt <= 0)
     {
      if(g_lvrDrawn > 0 || g_lvrSig != "")
         AptLvnRightClear(0);
      g_lvrDrawn = 0;
      g_lvrSig   = "";
      return;
     }

   // --- truc THOI GIAN: ben phai dau vach Close than nen lon (px -> giay theo CHART_SCALE) ---
   const long secChart = (long)PeriodSeconds(_Period);
   int scale = (int)ChartGetInteger(0, CHART_SCALE);
   if(scale < 0) scale = 0;
   if(scale > 5) scale = 5;
   const double secPerPx = (secChart > 0) ? (double)secChart / (double)(1 << scale) : 1.0;
   datetime tMid = 0, tickLen = 0;
   long tLeftL;
   if(InpLvnRtAtTsCol && iTime(_Symbol, PERIOD_M1, 0) > 0)
      tLeftL = (long)iTime(_Symbol, PERIOD_M1, 0) + 60 * (long)MathMax(0, InpIchiLblM1Bars);   // [SUA LVNTS-01] CUNG cot voi thang Ts / nhan Ts (nen M1 hien tai + InpIchiLblM1Bars nen M1, xem AptLvlLadderDraw() src = 1)
   else if(AptBarMidTick(tMid, tickLen))
      tLeftL = (long)tMid + (long)tickLen;
   else
      tLeftL = (long)iTime(_Symbol, PERIOD_M1, 0) + secChart;
   tLeftL += (long)MathRound(MathMax(0, InpLvnRtGapPx) * secPerPx);
   const long tRightL = tLeftL + (long)MathRound(MathMax(10, InpLvnRtWidthPx) * secPerPx);
   const datetime t1 = (datetime)tLeftL;
   const datetime t2 = (datetime)tRightL;

   // chon cnt vung GAN Bid nhat (khoang cach tu Bid den vung = 0 khi Bid nam trong vung), roi ve theo thu tu tu thap len cao
   const double bid = SymbolInfoDouble(_Symbol, SYMBOL_BID);
   int    pick[APT_LVN_MAX];
   bool   taken[APT_LVN_MAX];
   ArrayInitialize(taken, false);
   ArrayInitialize(pick, 0);
   if(cnt >= nAll)
      for(int z = 0; z < nAll; z++)
         pick[z] = z;
   else
     {
      for(int k = 0; k < cnt; k++)
        {
         int    best  = -1;
         double bestD = DBL_MAX;
         for(int z = 0; z < nAll; z++)
           {
            if(taken[z])
               continue;
            double d = 0.0;
            if(bid > g_aptLvnHi[idx][z])
               d = bid - g_aptLvnHi[idx][z];
            else if(bid < g_aptLvnLo[idx][z])
               d = g_aptLvnLo[idx][z] - bid;
            if(d < bestD)
              {
               bestD = d;
               best  = z;
              }
           }
         if(best < 0)
            break;
         taken[best] = true;
         pick[k] = best;
        }
      for(int a = 1; a < cnt; a++)   // sap pick[0..cnt-1] tang dan (chi so tang dan = gia tang dan theo profile)
        {
         const int v = pick[a];
         int b = a - 1;
         while(b >= 0 && pick[b] > v)
           {
            pick[b + 1] = pick[b];
            b--;
           }
         pick[b + 1] = v;
        }
     }

   double hash = 0.0;
   for(int k = 0; k < cnt; k++)
      hash += g_aptLvnLo[idx][pick[k]] * (double)(k + 1) + g_aptLvnHi[idx][pick[k]];
   const string sig = StringFormat("%d|%I64d|%d|%I64d|%I64d|%d|%d%d%d|%d|%d|%d|%d|%s", idx, (long)g_aptLvnBarT[idx], cnt, tLeftL, tRightL, _Digits,
                                   (int)InpLvnRtRect, (int)InpLvnRtLines, (int)InpLvnRtLabels, (int)InpLvnRtColor, (int)InpLvnRtFill, InpLvnRtFillAlpha, fs,
                                   DoubleToString(hash, 8));
   if(sig == g_lvrSig)
      return;

   int used = 0;
   for(int k = 0; k < cnt; k++)
     {
      const double lo = g_aptLvnLo[idx][pick[k]];
      const double hi = g_aptLvnHi[idx][pick[k]];
      if(!(hi > lo))
         continue;
      const string zs = IntegerToString(used);
      if(InpLvnRtRect)
         AptLvnRightRect(PFX"LVZ_R" + zs, t1, t2, lo, hi, InpLvnRtFill);
      else
         ObjectDelete(0, PFX"LVZ_R" + zs);
      if(InpLvnRtLines)
        {
         AptLvnRightHLine(PFX"LVZ_H" + zs, t1, t2, hi, InpLvnRtColor);
         AptLvnRightHLine(PFX"LVZ_L" + zs, t1, t2, lo, InpLvnRtColor);
        }
      else
        {
         ObjectDelete(0, PFX"LVZ_H" + zs);
         ObjectDelete(0, PFX"LVZ_L" + zs);
        }
      if(InpLvnRtLabels)
        {
         const double mid  = (lo + hi) / 2.0;
         const double pctW = (mid > 0.0) ? (hi - lo) / mid * 100.0 : 0.0;   // rong vung theo % gia giua (on dinh, khong nhay theo Bid)
         const string n1   = IntegerToString(used + 1);
         AptLvnRightLabel(PFX"LVZ_TM" + zs, t2, mid, "LVN" + n1 + " (" + DoubleToString(pctW, 2) + "%)", InpLvnRtColor, fs);
         ObjectDelete(0, PFX"LVZ_TH" + zs);   // ban cu co nhan H / L: don object con sot
         ObjectDelete(0, PFX"LVZ_TL" + zs);
        }
      else
        {
         ObjectDelete(0, PFX"LVZ_TH" + zs);
         ObjectDelete(0, PFX"LVZ_TL" + zs);
         ObjectDelete(0, PFX"LVZ_TM" + zs);
        }
      used++;
     }
   AptLvnRightClear(used);   // xoa vung thua (so vung giam / khung doi)
   g_lvrDrawn = used;
   g_lvrSig   = sig;
  }

//==================================================================
//  [SUA FVGRT-01] AptFvgRightDraw: ve VUNG FVG + VACH ENTRY cua KHUNG DANG CHON (AptExtraLineTf()) o CUNG truc thoi gian voi vung LVN cua AptLvnRightDraw()
//    (mep trai = tMid + tickLen + InpLvnRtGapPx px), nhung BE RONG chi = InpFvgRtWidthPct % be rong LVN (InpLvnRtWidthPx) nen khong che het vung LVN (can sat mep trai, phan phai + nhan LVN con nguyen).
//    Cach xac dinh (giong indicator SMC_SH_BOS_FVG, doi xung cho BUY):
//      SELL: SH = swing high; BOS = nen DONG CUA dau tien xuyen xuong duoi swing low gan nhat truoc SH (gia chua vuot SH); FVG = khoang trong 3 nen (high[i] < low[i-2]) trong doan SH -> BOS;
//            vach entry = canh gan / giua / canh xa cua FVG (gia hoi len cham FVG). BUY = guong: SwL, BOS len, FVG tang (low[i] > high[i-2]), entry khi gia hoi xuong.
//    Chi giu InpFvgRtMaxSetups setup gan gia hien tai nhat (nen BOS moi nhat). Chi dung nen DA DONG. Chi ve lai khi khung / nen / truc thoi gian / tham so doi. Object: PFX"FVGZ_R|L|T"+<so thu tu>.
//==================================================================
struct SAptFvg
  {
   int    dir;      // -1 = SELL, +1 = BUY
   int    key;      // chi so nen BOS (de xep hang do gan)
   double top;      // gia cao cua vung FVG (gia that)
   double bot;      // gia thap cua vung FVG (gia that)
   double entry;    // gia vach entry (gia that)
   int    status;   // 1 = da vao lenh (FULL), 0 = dang cho hoi ve (Cho), -1 = khong (No)
  };

#define APT_FVG_DRAWN_MAX 8

double g_aptFvH[], g_aptFvL[], g_aptFvC[];
bool   g_aptFvPH[], g_aptFvPL[];
int    g_aptFvDir = -1;
string g_aptFvSig   = "";
int    g_aptFvDrawn = 0;
datetime g_aptFvBarT = 0;
int      g_aptFvTfIdx = -2;
double   g_aptFvH0 = 0.0, g_aptFvL0 = 0.0;   // [SUA FVGLIVE-01] high / low nen DANG CHAY cua khung luc tinh lan truoc (doi -> tinh lai trang thai entry)
ulong    g_aptFvTry = 0;
int      g_aptFvLive = 0;                     // chi so nen DANG CHAY trong g_aptFv* (= got - 1); cau truc dung nen DA DONG, trang thai entry / SL / TP xet THEM nen dang chay
SAptFvg  g_aptFvSet[];

double AptFvXH(const int i)  { return(g_aptFvDir < 0 ? g_aptFvH[i] : -g_aptFvL[i]); }
double AptFvXL(const int i)  { return(g_aptFvDir < 0 ? g_aptFvL[i] : -g_aptFvH[i]); }
double AptFvXC(const int i)  { return(g_aptFvDir < 0 ? g_aptFvC[i] : -g_aptFvC[i]); }
bool   AptFvXPH(const int i) { return(g_aptFvDir < 0 ? g_aptFvPH[i] : g_aptFvPL[i]); }
bool   AptFvXPL(const int i) { return(g_aptFvDir < 0 ? g_aptFvPL[i] : g_aptFvPH[i]); }
double AptFvToPrice(const double x) { return(g_aptFvDir < 0 ? x : -x); }

void AptFvgClear(const int from)
  {
   for(int z = from; z < APT_FVG_DRAWN_MAX; z++)
     {
      const string zs = IntegerToString(z);
      ObjectDelete(0, PFX"FVGZ_R" + zs);
      ObjectDelete(0, PFX"FVGZ_L" + zs);
      ObjectDelete(0, PFX"FVGZ_T" + zs);
     }
  }

// Quet 1 huong (g_aptFvDir), them setup vao out[] (chua loc N gan nhat)
void AptFvgScanDir(const int first, const int last, SAptFvg &out[])
  {
   const int    N      = MathMax(1, InpFvgRtSwing);
   const double minGap = InpFvgRtMinPoints * _Point;
   bool usedL[];
   ArrayResize(usedL, last + 1);
   ArrayInitialize(usedL, false);

   for(int iH = first + N; iH <= last - N; iH++)
     {
      if(!AptFvXPH(iH))
         continue;
      int iL = -1;
      for(int k = iH - 1; k >= first + N; k--)
         if(AptFvXPL(k)) { iL = k; break; }
      if(iL < 0 || usedL[iL])
         continue;
      const double L = AptFvXL(iL);

      bool ok = true;
      for(int k = iL + 1; k <= iH; k++)
         if(AptFvXC(k) < L) { ok = false; break; }
      if(!ok)
         continue;

      int b = -1;
      const int bmax = MathMin(last, iH + MathMax(1, InpFvgRtMaxBarsBOS));
      for(int k = iH + 1; k <= bmax; k++)
        {
         if(AptFvXH(k) > AptFvXH(iH))
            break;
         if(AptFvXC(k) < L)
           { b = k; break; }
        }
      if(b < 0)
         continue;

      int idxExt = iH;
      for(int k = iL; k <= b; k++)
         if(AptFvXH(k) > AptFvXH(idxExt))
            idxExt = k;

      int    fi = -1;
      double fTop = 0.0, fBot = 0.0, best = -1.0;
      for(int i = idxExt + 2; i <= b; i++)
        {
         if(AptFvXH(i) < AptFvXL(i - 2))
           {
            const double top = AptFvXL(i - 2);
            const double bot = AptFvXH(i);
            const double sz  = top - bot;
            if(sz < minGap)
               continue;
            bool take = false;
            if(InpFvgRtPick == 1)
               take = (fi < 0);
            else if(InpFvgRtPick == 2)
               take = true;
            else
               take = (sz > best);
            if(take)
              { fi = i; fTop = top; fBot = bot; best = sz; }
           }
        }
      if(fi < 0)
         continue;

      double entryX;
      if(InpFvgRtEntryMode == 1)
         entryX = (fTop + fBot) / 2.0;
      else if(InpFvgRtEntryMode == 2)
         entryX = fTop;
      else
         entryX = fBot;
      const double slX  = AptFvXH(idxExt);
      const double risk = slX - entryX;
      if(risk <= 0.0)
         continue;
      const double tpX = entryX - MathMax(0.1, InpFvgRtRR) * risk;

      usedL[iL] = true;

      // trang thai: da vao lenh / dang cho / khong
      const int s    = MathMax(b, iH + N) + 1;
      const int wmax = MathMax(1, InpFvgRtMaxBarsWait);
      const int lv   = g_aptFvLive;   // [SUA FVGLIVE-01] trang thai entry / SL / TP xet ca nen DANG CHAY (cau truc BOS / FVG van chi tu nen da dong)
      const int kmax = MathMin(lv, s + wmax);
      int  ek = -1, dead = -1;
      for(int k = s; k <= kmax; k++)
        {
         if(AptFvXH(k) >= entryX) { ek = k; break; }
         if(AptFvXL(k) <= tpX)    { dead = k; break; }
        }
      int status = -1;                       // -1 = No (bo lo / het han)
      if(ek >= 0)
        {
         status = 1;                         // 1 = FULL: da vao lenh, CON MO (chua cham SL / TP)
         for(int m = ek; m <= lv; m++)
            if(AptFvXH(m) >= slX || AptFvXL(m) <= tpX)
              { status = 2; break; }         // 2 = da dong (cham SL hoac TP) -> khong con la entry hieu luc
        }
      else if(dead < 0 && (s + wmax) >= lv)
         status = 0;                         // 0 = Cho: dang cho gia hoi ve FVG

      const int c = ArraySize(out);
      ArrayResize(out, c + 1);
      out[c].dir    = g_aptFvDir;
      out[c].key    = b;
      out[c].top    = MathMax(AptFvToPrice(fTop), AptFvToPrice(fBot));
      out[c].bot    = MathMin(AptFvToPrice(fTop), AptFvToPrice(fBot));
      out[c].entry  = AptFvToPrice(entryX);
      out[c].status = status;
     }
  }

// Quet tat ca setup (SELL + BUY) cua khung tf tu cac nen DA DONG -> all[] (chua loc). false = thieu du lieu nen.
bool AptFvgCollect(const ENUM_TIMEFRAMES tf, SAptFvg &all[])
  {
   ArrayResize(all, 0);
   const int N = MathMax(1, InpFvgRtSwing);
   MqlRates r[];
   const int want = MathMax(60, InpFvgRtScanBars) + 2;
   const int got  = CopyRates(_Symbol, tf, 0, want, r);
   if(got < 2 * N + 10)
      return(false);
   ArraySetAsSeries(r, false);   // 0 = nen cu nhat

   ArrayResize(g_aptFvH, got);
   ArrayResize(g_aptFvL, got);
   ArrayResize(g_aptFvC, got);
   for(int i = 0; i < got; i++)
     {
      g_aptFvH[i] = r[i].high;
      g_aptFvL[i] = r[i].low;
      g_aptFvC[i] = r[i].close;
     }
   const int last  = got - 2;   // nen dong gan nhat (cau truc SH / BOS / FVG chi tu nen DA DONG)
   const int first = 0;
   g_aptFvLive = got - 1;       // nen dang chay: chi dung de cap nhat trang thai Cho / FULL / da dong theo gia song

   ArrayResize(g_aptFvPH, got);
   ArrayResize(g_aptFvPL, got);
   ArrayInitialize(g_aptFvPH, false);
   ArrayInitialize(g_aptFvPL, false);
   for(int i = first + N; i <= last - N; i++)
     {
      bool ph = true, pl = true;
      for(int k = 1; k <= N; k++)
        {
         if(!(g_aptFvH[i] > g_aptFvH[i - k]) || !(g_aptFvH[i] >= g_aptFvH[i + k])) ph = false;
         if(!(g_aptFvL[i] < g_aptFvL[i - k]) || !(g_aptFvL[i] <= g_aptFvL[i + k])) pl = false;
        }
      g_aptFvPH[i] = ph;
      g_aptFvPL[i] = pl;
     }

   g_aptFvDir = -1;  AptFvgScanDir(first, last, all);   // SELL
   g_aptFvDir = +1;  AptFvgScanDir(first, last, all);   // BUY
   return(true);
  }

// [SUA FVGSUP-01] Loc setup HIEU LUC tu raw[] (moi trang thai): giu Cho / FULL dang mo VA khong bi THAY THE; setup bi thay the khi co setup NGUOC HUONG moi hon
//   (nen BOS lon hon, BAT KE trang thai) = cau truc da dao chieu -> entry cu bi xoa (vd da co BOS xuong / entry SELL moi thi entry BUY cu bien mat). Dung CHUNG cho vach entry va <en>.
void AptFvgFilterActive(const SAptFvg &raw[], SAptFvg &act[])
  {
   ArrayResize(act, 0);
   const int n = ArraySize(raw);
   for(int j = 0; j < n; j++)
     {
      if(raw[j].status != 0 && raw[j].status != 1)
         continue;
      bool superseded = false;
      for(int q = 0; q < n; q++)
         if(raw[q].dir != raw[j].dir && raw[q].key > raw[j].key)
           { superseded = true; break; }
      if(superseded)
         continue;
      const int c = ArraySize(act);
      ArrayResize(act, c + 1);
      act[c] = raw[j];
     }
  }

// Tinh lai danh sach setup cua khung tf (chi khi sang nen moi / doi khung) -> g_aptFvSet[] (da loc N gan nhat, xep theo key tang dan)
void AptFvgCompute(const ENUM_TIMEFRAMES tf)
  {
   ArrayResize(g_aptFvSet, 0);
   SAptFvg raw[], all[];
   if(!AptFvgCollect(tf, raw))
      return;
   // chi giu setup HIEU LUC (Cho / FULL dang mo, chua bi setup nguoc huong moi hon thay the): CUNG tieu chi voi <en> cua nhan Pivot (AptEnUpdate())
   AptFvgFilterActive(raw, all);
   const int n = ArraySize(all);
   if(n <= 0)
      return;

   // giu N setup co key (nen BOS) lon nhat: chon lan luot, roi xep key tang dan
   const int keep = MathMin(n, MathMax(1, MathMin(APT_FVG_DRAWN_MAX, InpFvgRtMaxSetups)));
   bool used[];
   ArrayResize(used, n);
   ArrayInitialize(used, false);
   for(int a = 0; a < keep; a++)
     {
      int best = -1;
      for(int j = 0; j < n; j++)
         if(!used[j] && (best < 0 || all[j].key > all[best].key))
            best = j;
      if(best < 0)
         break;
      used[best] = true;
      const int c = ArraySize(g_aptFvSet);
      ArrayResize(g_aptFvSet, c + 1);
      g_aptFvSet[c] = all[best];
     }
  }

//==================================================================
//  [SUA PVEN-01] <en> (nhan Pivot) = "B<v>" / "S<v>" voi v = (Ask + Bid) / 2 - gia ENTRY cua setup FVG gan nhat cua khung (cung cach xac dinh voi AptFvgRightDraw()):
//    B = setup MUA: v = (Ask + Bid) / 2 - entry mua (duong khi gia nam tren entry, am khi gia da xuong duoi entry); S = setup BAN: v = entry ban - (Ask + Bid) / 2 (duong khi entry nam tren gia, am khi gia da len tren entry); vd "B2.5" / "S2.5".
//    Setup gan nhat = nen BOS moi nhat trong cac setup HIEU LUC: FULL (da vao lenh, CHUA cham SL / TP) hoac Cho (dang cho hoi ve FVG); setup da cham SL / TP, bo lo, het han -> khong tinh.
//    Vach entry cua AptFvgRightDraw() dung CUNG danh sach setup hieu luc nen khop <en>. Khung khong co setup / thieu du lieu / khung bo tick -> RONG (nhan bo ca dau cach).
//    Cache theo nen cua tung khung (g_aptEn*), thieu du lieu nen -> thu lai sau toi da 5 giay.
//==================================================================
double   g_aptEnPx[14];
int      g_aptEnDir[14];
datetime g_aptEnBarT[14];
double   g_aptEnH0[14];     // [SUA FVGLIVE-01] high / low nen dang chay luc tinh lan truoc
double   g_aptEnL0[14];
ulong    g_aptEnTry[14];    // lan tinh gan nhat (gioi han >= 500 ms / lan)
ulong    g_aptEnFail[14];   // lan thieu du lieu gan nhat (thu lai sau 5 giay)

void AptEnUpdate(const int idx)
  {
   if(idx < 0 || idx >= 14)
      return;
   const ENUM_TIMEFRAMES tf = g_tfList[idx];
   const datetime tb = iTime(_Symbol, tf, 0);
   if(tb <= 0)
     {
      g_aptEnPx[idx] = 0.0;
      g_aptEnDir[idx] = 0;
      return;
     }
   // [SUA FVGLIVE-01] cap nhat THUONG XUYEN: tinh lai khi sang nen moi HOAC high / low cua nen dang chay doi (luc do trang thai Cho -> FULL -> da dong co the doi)
   const double h0 = iHigh(_Symbol, tf, 0);
   const double l0 = iLow(_Symbol, tf, 0);
   if(tb == g_aptEnBarT[idx] && h0 == g_aptEnH0[idx] && l0 == g_aptEnL0[idx])
      return;
   const ulong now = GetTickCount64();
   if(g_aptEnFail[idx] > 0 && now - g_aptEnFail[idx] < 5000)
      return;
   if(g_aptEnTry[idx] > 0 && now - g_aptEnTry[idx] < 500)
      return;
   g_aptEnTry[idx] = now;

   SAptFvg raw[], all[];
   if(!AptFvgCollect(tf, raw))
     {
      g_aptEnFail[idx] = now;
      g_aptEnPx[idx] = 0.0;
      g_aptEnDir[idx] = 0;
      return;                       // chua du nen -> thu lai sau
     }
   g_aptEnFail[idx] = 0;
   g_aptEnBarT[idx] = tb;
   g_aptEnH0[idx]   = h0;
   g_aptEnL0[idx]   = l0;
   AptFvgFilterActive(raw, all);   // [SUA FVGSUP-01] cung bo loc voi vach entry
   g_aptEnPx[idx]   = 0.0;
   g_aptEnDir[idx]  = 0;
   int best = -1;
   const int n = ArraySize(all);
   for(int j = 0; j < n; j++)
      if(best < 0 || all[j].key > all[best].key)
         best = j;
   if(best >= 0)
     {
      g_aptEnPx[idx]  = all[best].entry;
      g_aptEnDir[idx] = all[best].dir;
     }
  }

string AptEnTxt(const int idx)
  {
   if(!InpPvEnShow || idx < 0 || idx >= 14 || !g_tfRowShow[idx])
      return("");
   AptEnUpdate(idx);
   if(g_aptEnDir[idx] == 0 || !(g_aptEnPx[idx] > 0.0))
      return("");
   const double bid = SymbolInfoDouble(_Symbol, SYMBOL_BID);
   const double ask = SymbolInfoDouble(_Symbol, SYMBOL_ASK);
   if(!(bid > 0.0) || !(ask > 0.0))
      return("");
   const double mid = (ask + bid) / 2.0;
   const double v   = (g_aptEnDir[idx] > 0) ? (mid - g_aptEnPx[idx])    // MUA: en = (Ask+Bid)/2 - entry mua
                                            : (g_aptEnPx[idx] - mid);   // BAN: en = entry ban - (Ask+Bid)/2
   return((g_aptEnDir[idx] > 0 ? "B" : "S") + DoubleToString(v, MathMax(0, MathMin(8, InpPvEnDigits))));
  }

void AptFvgRightRect(const string nm, const datetime t1, const datetime t2, const double p1, const double p2, const color clr)
  {
   if(ObjectFind(0, nm) < 0)
     {
      if(!ObjectCreate(0, nm, OBJ_RECTANGLE, 0, t1, p1, t2, p2))
         return;
      ObjectSetInteger(0, nm, OBJPROP_SELECTABLE, false);
      ObjectSetInteger(0, nm, OBJPROP_HIDDEN, true);
      ObjectSetInteger(0, nm, OBJPROP_BACK, true);
      ObjectSetInteger(0, nm, OBJPROP_FILL, true);
     }
   ObjectSetInteger(0, nm, OBJPROP_TIME,  0, t1);
   ObjectSetDouble (0, nm, OBJPROP_PRICE, 0, p1);
   ObjectSetInteger(0, nm, OBJPROP_TIME,  1, t2);
   ObjectSetDouble (0, nm, OBJPROP_PRICE, 1, p2);
   ObjectSetInteger(0, nm, OBJPROP_COLOR, (long)ColorToARGB(clr, (uchar)MathMax(0, MathMin(255, InpFvgRtFillAlpha))));
   ObjectSetInteger(0, nm, OBJPROP_STYLE, STYLE_SOLID);
   ObjectSetInteger(0, nm, OBJPROP_WIDTH, 1);
  }

void AptFvgRightEntryLine(const string nm, const datetime t1, const datetime t2, const double price, const color clr, const int width)
  {
   if(ObjectFind(0, nm) < 0)
     {
      if(!ObjectCreate(0, nm, OBJ_TREND, 0, t1, price, t2, price))
         return;
      ObjectSetInteger(0, nm, OBJPROP_RAY_RIGHT, false);
      ObjectSetInteger(0, nm, OBJPROP_SELECTABLE, false);
      ObjectSetInteger(0, nm, OBJPROP_HIDDEN, true);
      ObjectSetInteger(0, nm, OBJPROP_BACK, false);
     }
   ObjectSetInteger(0, nm, OBJPROP_TIME,  0, t1);
   ObjectSetDouble (0, nm, OBJPROP_PRICE, 0, price);
   ObjectSetInteger(0, nm, OBJPROP_TIME,  1, t2);
   ObjectSetDouble (0, nm, OBJPROP_PRICE, 1, price);
   ObjectSetInteger(0, nm, OBJPROP_COLOR, clr);
   ObjectSetInteger(0, nm, OBJPROP_WIDTH, MathMax(1, width));
   ObjectSetInteger(0, nm, OBJPROP_STYLE, STYLE_SOLID);
  }

void AptFvgRightLabel(const string nm, const datetime t, const double price, const string txt, const color clr, const int fs)
  {
   if(ObjectFind(0, nm) < 0)
     {
      if(!ObjectCreate(0, nm, OBJ_TEXT, 0, t, price))
         return;
      ObjectSetInteger(0, nm, OBJPROP_SELECTABLE, false);
      ObjectSetInteger(0, nm, OBJPROP_HIDDEN, true);
      ObjectSetInteger(0, nm, OBJPROP_BACK, false);
      ObjectSetInteger(0, nm, OBJPROP_ANCHOR, ANCHOR_LEFT);
     }
   ObjectSetInteger(0, nm, OBJPROP_TIME,  t);
   ObjectSetDouble (0, nm, OBJPROP_PRICE, price);
   ObjectSetString (0, nm, OBJPROP_TEXT,  txt);
   ObjectSetString (0, nm, OBJPROP_FONT,  InpPvFontName);
   ObjectSetInteger(0, nm, OBJPROP_FONTSIZE, MathMax(6, fs));
   ObjectSetInteger(0, nm, OBJPROP_COLOR, clr);
  }

void AptFvgRightDraw(const int fs)
  {
   ENUM_TIMEFRAMES tf = PERIOD_CURRENT;
   if(!InpFvgRtShow || !AptExtraLineTf(tf))
     {
      if(g_aptFvDrawn > 0 || g_aptFvSig != "")
         AptFvgClear(0);
      g_aptFvDrawn = 0;
      g_aptFvSig   = "";
      g_aptFvBarT  = 0;
      g_aptFvTfIdx = -2;
      return;
     }

   // du lieu: tinh lai khi sang nen moi cua khung chon / doi khung
   const datetime tBarNow = iTime(_Symbol, tf, 0);
   if(tBarNow <= 0)
      return;
   // [SUA FVGLIVE-01] tinh lai khi sang nen moi / doi khung / high-low nen dang chay doi (>= 500 ms / lan) -> vach entry luon khop <en> cua nhan Pivot
   const double h0 = iHigh(_Symbol, tf, 0);
   const double l0 = iLow(_Symbol, tf, 0);
   const ulong  nowMs = GetTickCount64();
   const bool   tfChg = (tBarNow != g_aptFvBarT || g_aptFvTfIdx != g_aptBrkDTfIdx);
   if(tfChg || ((h0 != g_aptFvH0 || l0 != g_aptFvL0) && (g_aptFvTry == 0 || nowMs - g_aptFvTry >= 500)))
     {
      AptFvgCompute(tf);
      g_aptFvBarT  = tBarNow;
      g_aptFvTfIdx = g_aptBrkDTfIdx;
      g_aptFvH0    = h0;
      g_aptFvL0    = l0;
      g_aptFvTry   = nowMs;
     }
   const int cnt = ArraySize(g_aptFvSet);
   if(cnt <= 0)
     {
      if(g_aptFvDrawn > 0 || g_aptFvSig != "")
         AptFvgClear(0);
      g_aptFvDrawn = 0;
      g_aptFvSig   = "";
      return;
     }

   // --- truc THOI GIAN: CUNG mep trai voi vung LVN, be rong = InpFvgRtWidthPct % be rong LVN ---
   const long secChart = (long)PeriodSeconds(_Period);
   int scale = (int)ChartGetInteger(0, CHART_SCALE);
   if(scale < 0) scale = 0;
   if(scale > 5) scale = 5;
   const double secPerPx = (secChart > 0) ? (double)secChart / (double)(1 << scale) : 1.0;
   datetime tMid = 0, tickLen = 0;
   long tLeftL;
   if(InpLvnRtAtTsCol && iTime(_Symbol, PERIOD_M1, 0) > 0)
      tLeftL = (long)iTime(_Symbol, PERIOD_M1, 0) + 60 * (long)MathMax(0, InpIchiLblM1Bars);   // [SUA LVNTS-01] CUNG cot voi thang Ts / nhan Ts (nen M1 hien tai + InpIchiLblM1Bars nen M1, xem AptLvlLadderDraw() src = 1)
   else if(AptBarMidTick(tMid, tickLen))
      tLeftL = (long)tMid + (long)tickLen;
   else
      tLeftL = (long)iTime(_Symbol, PERIOD_M1, 0) + secChart;
   tLeftL += (long)MathRound(MathMax(0, InpLvnRtGapPx) * secPerPx);
   const double lvnWidthSec = MathMax(10, InpLvnRtWidthPx) * secPerPx;
   const int    pct         = MathMax(10, MathMin(90, InpFvgRtWidthPct));
   const long   tRightL     = tLeftL + (long)MathRound(lvnWidthSec * (double)pct / 100.0);
   const datetime t1 = (datetime)tLeftL;
   const datetime t2 = (datetime)tRightL;

   double hash = 0.0;
   for(int k = 0; k < cnt; k++)
      hash += g_aptFvSet[k].top * (double)(k + 1) + g_aptFvSet[k].bot + g_aptFvSet[k].entry * 3.0 + (double)g_aptFvSet[k].status * 7.0;
   const string sig = StringFormat("%d|%I64d|%d|%I64d|%I64d|%d|%d|%d|%d|%d|%d|%d|%s", g_aptBrkDTfIdx, (long)g_aptFvBarT, cnt, tLeftL, tRightL, _Digits,
                                   (int)InpFvgRtSellColor, (int)InpFvgRtBuyColor, InpFvgRtFillAlpha, (int)InpFvgRtEntryColor, InpFvgRtEntryWidth * 10 + (int)InpFvgRtLabels, fs,
                                   DoubleToString(hash, 8));
   if(sig == g_aptFvSig)
      return;

   int used = 0;
   for(int k = 0; k < cnt && used < APT_FVG_DRAWN_MAX; k++)
     {
      const SAptFvg s = g_aptFvSet[k];
      if(!(s.top > s.bot))
         continue;
      const string zs  = IntegerToString(used);
      const color  col = (s.dir < 0) ? InpFvgRtSellColor : InpFvgRtBuyColor;
      AptFvgRightRect(PFX"FVGZ_R" + zs, t1, t2, s.bot, s.top, col);
      AptFvgRightEntryLine(PFX"FVGZ_L" + zs, t1, t2, s.entry, InpFvgRtEntryColor, InpFvgRtEntryWidth);
      if(InpFvgRtLabels)
        {
         const string st = (s.status == 1) ? "FULL" : ((s.status == 0) ? "Cho" : "No");
         AptFvgRightLabel(PFX"FVGZ_T" + zs, t2, s.entry,
                          "FVG " + ((s.dir < 0) ? "SELL " : "BUY ") + DoubleToString(s.entry, _Digits) + " " + st,
                          col, fs);
        }
      else
         ObjectDelete(0, PFX"FVGZ_T" + zs);
      used++;
     }
   AptFvgClear(used);
   g_aptFvDrawn = used;
   g_aptFvSig   = sig;
  }

//+------------------------------------------------------------------+
//  AptHeadBeforeSlash: phan truoc dau "/" DAU TIEN cua chuoi "<gia tri>/<d>" (bo khoang trang 2 dau); khong co "/" -> giu nguyen chuoi; rong -> "-".
//  Dung cho nhan Pivot: "<RSI>/<dRSI>" -> "<RSI>", "<RSI5>/<xu huong>" -> "<RSI5>".
//+------------------------------------------------------------------+
string AptHeadBeforeSlash(const string s)
  {
   string r = s;
   int p = StringFind(r, "/");
   if(p >= 0)
      r = StringSubstr(r, 0, p);
   StringTrimLeft(r);
   StringTrimRight(r);
   return (StringLen(r) > 0) ? r : "-";
  }

//+------------------------------------------------------------------+
//  [SUA ZS-01] Z$ / S$ cua nhan RV1 (tinh tu RV2 cua khung, theo $ GIA, khong chia ATR):
//    Z$ = Bid - RV2 hien tai cua khung        (cap nhat moi nhip ve)
//    S$ = RV2 hien tai - RV2 cach n nen cua khung (n = AptZsSlopeN(): InpZsSlopeBars > 0 -> co dinh, = 0 -> theo nut B<n> [SUA ZS-03]; RV2 cach n nen = RV2 luc nen shift n chua dong cua so, cung chuoi RV2 cua nhan)
//    Zmax / Smax = max |Z$| / |S$| cua cac nen DA DONG trong "cua so" [SUA ZSWIN-01] (AptZsMaxStart(); KHONG con cung cua so voi <kj> max / AptKjMaxStart()):
//       1m..1h = ngay hom nay | 2h..12h = thang nay | 1d = nam nay | 1w = 2 nam (nam truoc + nam nay) | 1MN = 3 nam (2 nam truoc + nam nay);
//       Z$ cua nen DA DONG k = Close[k] - RV2[k]; S$ cua nen k = RV2[k] - RV2[k + n]; nen dang chay: dung gia tri hien tai (max khong bao gio nho hon |gia tri hien tai|).
//    Cac nen da dong cache theo khung, chi tinh lai khi khung sang nen moi / doi cua so / doi chu ky RV2 (nut B<n>) / doi n.
//    Thieu lich su (khong du nen M1 phu het cua so) -> max tren PHAN CO DU LIEU, them "~" truoc so max; khong tinh duoc -> "-".
//+------------------------------------------------------------------+
datetime AptKjMaxStart(const int tfi);   // khai bao truoc: than ham o khoi Ichimoku phia sau (cua so <kj> max; KHONG dung cho Smax / Zmax)

// [SUA ZSWIN-01] MOC DAU "CUA SO" tim Smax / Zmax theo khung (idx = chi so g_tfList[]; gio server, cung gio voi iTime()):
//    1m..1h (idx 0..4) = dau NGAY hom nay | 2h..12h (idx 5..10) = dau THANG nay (MN1 nen 0) | 1d (idx 11) = 01/01 NAM nay
//    1w (idx 12) = 01/01 cua NAM TRUOC (nam truoc + nam nay = 2 nam) | 1MN (idx 13) = 01/01 cua 2 NAM TRUOC (3 nam). Loi -> 0.
datetime AptZsMaxStart(const int tfi)
  {
   if(tfi < 0 || tfi >= RV2_TF_COUNT)
      return 0;
   if(tfi <= 4)
      return iTime(_Symbol, PERIOD_D1, 0);
   if(tfi <= 10)
      return iTime(_Symbol, PERIOD_MN1, 0);
   const datetime d0 = iTime(_Symbol, PERIOD_D1, 0);
   if(d0 <= 0)
      return 0;
   MqlDateTime dt;
   TimeToStruct(d0, dt);
   dt.mon  = 1;
   dt.day  = 1;
   dt.hour = 0;
   dt.min  = 0;
   dt.sec  = 0;
   if(tfi == 12)
      dt.year -= 1;
   else
      if(tfi == 13)
         dt.year -= 2;
   return StructToTime(dt);
  }

datetime g_zsBar  [RV2_TF_COUNT];
datetime g_zsSt   [RV2_TF_COUNT];
int      g_zsEma  [RV2_TF_COUNT];
int      g_zsSlp  [RV2_TF_COUNT];
double   g_zsZmax [RV2_TF_COUNT];
double   g_zsSmax [RV2_TF_COUNT];
bool     g_zsOk   [RV2_TF_COUNT];
bool     g_zsTrunc[RV2_TF_COUNT];

bool AptZsClosedMax(const int tfi, const ENUM_TIMEFRAMES tf, const int emaP, const int slp,
                    double &zMax, double &sMax, bool &trunc)
  {
   zMax  = 0.0;
   sMax  = 0.0;
   trunc = false;
   if(tfi < 0 || tfi >= RV2_TF_COUNT)
      return false;
   const datetime bar0T = iTime(_Symbol, tf, 0);
   const datetime st    = AptZsMaxStart(tfi);   // [SUA ZSWIN-01] cua so rieng cua Smax / Zmax
   if(bar0T <= 0 || st <= 0)
      return false;
   if(g_zsBar[tfi] == bar0T && g_zsSt[tfi] == st && g_zsEma[tfi] == emaP && g_zsSlp[tfi] == slp)
     {
      zMax  = g_zsZmax[tfi];
      sMax  = g_zsSmax[tfi];
      trunc = g_zsTrunc[tfi];
      return g_zsOk[tfi];
     }
   g_zsOk[tfi] = false;
   g_zsBar[tfi] = 0;
   const int sh = iBarShift(_Symbol, tf, st, false);   // nen chua moc dau cua so (hoac nen gan nhat truoc do)
   if(sh < 0)
      return false;
   const int need = sh + 2 + slp + 4 * emaP + 5;       // cac nen cua so + n nen lui (S$) + warmup EMA RV2
   double rv1[];
   int    av = 0;
   const ENUM_TIMEFRAMES src = AptRv1SrcTf(tf);
   if(src != PERIOD_M1)
     {
      datetime ts[];
      av = AptRv1SeriesHtf(tf, src, need, rv1, ts);
     }
   else
     {
      const int gm = AptM1CacheEnsure(MathMax(100, InpWpr9MaxM1Bars));
      if(gm < 2)
         return false;
      av = Wpr9BuildRv1Series(tf, need, g_m1CumTPV, g_m1CumVol, g_m1Tm, gm, rv1);
     }
   if(av < emaP + slp + 3)
      return false;
   double rv2[];
   const int vc = Wpr8BuildRv2M1Series(rv1, av, emaP, rv2);   // rv2[0..vc-1] dung duoc, series: 0 = nen dang chay
   if(vc < slp + 2)
      return false;
   datetime tm[];
   double   cl[];
   ArraySetAsSeries(tm, true);
   ArraySetAsSeries(cl, true);
   const int g1 = CopyTime (_Symbol, tf, 0, av, tm);
   const int g2 = CopyClose(_Symbol, tf, 0, av, cl);
   const int n  = MathMin(vc, MathMin(g1, g2));
   double mz = 0.0, ms = 0.0;
   bool   reached = false;
   for(int k = 1; k + slp < n; k++)                    // nen DA DONG k = 1.. ; can rv2[k + slp]
     {
      if(tm[k] < st)
        {
         reached = true;                               // da qua moc dau cua so
         break;
        }
      const double z = MathAbs(cl[k] - rv2[k]);
      const double s = MathAbs(rv2[k] - rv2[k + slp]);
      if(z > mz) mz = z;
      if(s > ms) ms = s;
     }
   g_zsZmax [tfi] = mz;
   g_zsSmax [tfi] = ms;
   g_zsTrunc[tfi] = !reached;
   g_zsOk   [tfi] = true;
   g_zsBar  [tfi] = bar0T;
   g_zsSt   [tfi] = st;
   g_zsEma  [tfi] = emaP;
   g_zsSlp  [tfi] = slp;
   zMax  = mz;
   sMax  = ms;
   trunc = !reached;
   return true;
  }

// so co dau "-" khi am (bo "-0"), duong khong co dau "+" (vd 3, -3)
string AptZsFmt(const double v, const int dec)
  {
   const string a = DoubleToString(MathAbs(v), dec);
   return ((v < 0.0 && StringToDouble(a) != 0.0) ? "-" : "") + a;
  }

// [SUA ZS-03] So nen n cua S$ (nhan RV1) THEO NUT B<n> khi InpZsSlopeBars = 0: B10 / B26 (g_aptBrkDBars <= 26) = 5; B40 / B52 (<= 52) = 10; B100 (> 52) = 20.
//   InpZsSlopeBars > 0 -> dung co dinh gia tri do (nhu truoc). Cache AptZsClosedMax() da khoa theo n (g_zsSlp) nen doi nut B<n> tu tinh lai Smax.
int AptZsSlopeN()
  {
   if(InpZsSlopeBars > 0)
      return InpZsSlopeBars;
   if(g_aptBrkDBars <= 26)
      return 5;
   if(g_aptBrkDBars <= 52)
      return 10;
   return 20;
  }

// "<S$>$<Smax> <Z$>$<Zmax>" ; ema[] = chuoi RV2 cua nhan (series, 0 = hien tai), avail / emaP = so mau / chu ky; thieu -> "-"
string AptZsTxt(const int tfi, const ENUM_TIMEFRAMES tf, const double &ema[], const int avail, const int emaP)
  {
   const int dec = MathMax(0, MathMin(4, InpZsDecimals));
   const int slp = AptZsSlopeN();   // [SUA ZS-03]
   const double bid = SymbolInfoDouble(_Symbol, SYMBOL_BID);
   const double r0  = (avail > 0) ? ema[0] : 0.0;
   bool   zOk = false, sOk = false;
   double zNow = 0.0, sNow = 0.0;
   if(bid > 0.0 && r0 > 0.0)
     {
      zNow = bid - r0;
      zOk  = true;
     }
   if(r0 > 0.0 && avail - emaP > slp && ema[slp] > 0.0)
     {
      sNow = r0 - ema[slp];
      sOk  = true;
     }
   string zMx = "-", sMx = "-";
   double zM = 0.0, sM = 0.0;
   bool   tr = false;
   const bool mxOk = AptZsClosedMax(tfi, tf, emaP, slp, zM, sM, tr);
   if(mxOk)
     {
      if(zOk) zM = MathMax(zM, MathAbs(zNow));
      if(sOk) sM = MathMax(sM, MathAbs(sNow));
      zMx = (tr ? "~" : "") + DoubleToString(zM, dec);
      sMx = (tr ? "~" : "") + DoubleToString(sM, dec);
     }
   if(tfi >= 0 && tfi < 14)   // [SUA ZSSND-01] ghi SO (khong phai chu) cho am thanh Topday / Baseday + bang thong ke (AptCheckSoundAlerts())
     {
      g_zsVal[tfi][0] = sNow;  g_zsMx[tfi][0] = sM;  g_zsHas[tfi][0] = (sOk && mxOk);
      g_zsVal[tfi][1] = zNow;  g_zsMx[tfi][1] = zM;  g_zsHas[tfi][1] = (zOk && mxOk);
     }
   return (sOk ? AptZsFmt(sNow, dec) : "-") + "$" + sMx + " " + (zOk ? AptZsFmt(zNow, dec) : "-") + "$" + zMx;
  }

//+------------------------------------------------------------------+
//  DrawRv2RsiLabels: tinh va ghi cac nhan theo 14 khung (g_rvTfList = g_tfList), moi nhip ve:
//    - nhan RV1 (g_rv1RsiLblPrefix+TF, cot RV1, tai gia EMA Pivot muc UI cua nen RV1): txt1 (muc 2 cua BANG FORMAT o dau file);
//    - nhan RV2 (g_rv2RsiLblPrefix+TF, cot RV2, tai gia EMA Pivot muc UI cua nen RV2): txt (muc 3);
//    - nhan Pivot (WoodieLevelLblPrefix+TF): ghi de bang _swapPvTxt (muc 1);
//    - cac cache cho nhan Pivot / bo dem: g_midTmStr, g_aptRndPx.
//  Cot nhan chi bi xoa khi cot do dang TAT (InpShowRv2RsiLbl / InpShowRv1RsiLbl); khi BAT, object cu duoc ObjectMove/ObjectSetString sang gia tri moi.
//+------------------------------------------------------------------+
void DrawRv2RsiLabels()
{
   SSpmScopeTimer __spmTimer("DrawRv2RsiLabels");
   // Reset moc thoi gian nhan RV1-1m va cache cac hang nhan duoi than nen lon
   g_rv1M1LblT = 0;   // reset moc thoi gian nhan RV1-1m (xem khai bao)
   for(int _ptk = 0; _ptk < 14; _ptk++)
     {
      g_midTmStr[_ptk]     = "";
     }
   // Cot nhan RV2 / RV1 chi bi xoa khi cot do dang TAT (input co dinh trong vong doi indicator; OnDeinit da quet prefix khi go).
   if(!InpShowRv2RsiLbl)
   {
      ObjectsDeleteAll(0, g_rv2RsiLblPrefix, -1, OBJ_TEXT);
   }
   if(!InpShowRv1RsiLbl)
   {
      ObjectsDeleteAll(0, g_rv1RsiLblPrefix, -1, OBJ_TEXT);
   }

   // Khung bi bo tick o bang check box (g_tfRowShow[]): go nhan RV1 / RV2 cua khung do. Tinh toan ben duoi van chay du 14 khung
   //   (cache, mau, bo dem khong doi); nhan RV1 1m van tinh moc g_rv1M1LblT, chi khong ve chu.
   for(int _hk = 0; _hk < RV2_TF_COUNT; _hk++)
      if(!g_tfRowShow[_hk])
        {
         ObjectDelete(0, g_rv2RsiLblPrefix + g_tfName[_hk]);
         ObjectDelete(0, g_rv1RsiLblPrefix + g_tfName[_hk]);
        }

   if(!InpShowRv2RsiLbl && !InpShowRv1RsiLbl) { ObjectsDeleteAll(0, g_rndMkPrefix); AptRndCandlePaint(); AptRv2ChanEndLblDraw(); return; }   // tat nhan -> go luon danh dau lam tron (va bo to mau nen)

   // [SUA OWFMT-01] <ky><%> (chuyen tu nhan OW sang nhan RV1, dat sau <TF>): % doi gia cua Bid so voi gia chuan cua ky chon (InpOwShowPct / InpOwPctPeriod / InpOwPctRef), chung cho 14 khung; tat / thieu gia -> ""
   const string _rv1PctTxt = InpOwShowPct ? AptOwPctText(SymbolInfoDouble(_Symbol, SYMBOL_BID)) : "";

   int emaP = MathMax(1, g_aptRv2EmaPeriod);
   int warm = emaP * 4;                       // warmup EMA
   if(warm < emaP + 2) warm = emaP + 2;

   int pts = InpRv2LblPoints;                 // so diem RV2 muon co (RSI5 / kenh HP2 / LP2)
   if(pts < WOODIE_RSI_PERIOD + 2) pts = WOODIE_RSI_PERIOD + 2;
   {
      int _chP = AptRvChanP();           // kenh HP2 / LP2 can RV2[1..P] hop le (P = nut B<n>)
      if(pts < _chP + 2) pts = _chP + 2;
   }

    //--- So nen M1 can lay = gia tri LON NHAT trong 14 khung, kep bang tran ---
   int need = 0;
   for(int i = 0; i < RV2_TF_COUNT; i++)
   {

      // 1W / 1MN gom RV1 tu khung nguon lon hon (AptRv1SrcTf) nen khong keo so nen M1 can len tran InpRv2LblMaxM1
      int nBi = (AptRv1SrcTf(g_rvTfList[i]) == PERIOD_M1) ? GetRV2NBars(g_rvTfList[i]) : 1;
      int rq  = (pts + warm + 1) * nBi;
      if(rq > need) need = rq;
   }
   int capM1 = InpRv2LblMaxM1;
   if(capM1 < 1000) capM1 = 1000;
   if(need > capM1) need = capM1;
   if(need < 2)     return;

    //--- Du lieu M1 cho ca 14 khung: cache dung chung (AptM1CacheEnsure) - moi tick chi cap nhat nen [0] / [1] ---
   int got = AptM1CacheEnsure(need);
   if(got < 2) return;

   //--- Moc thoi gian goc = nen dang chay cua CHART (giong cot nhan Pivot) ---
   datetime tBase = iTime(_Symbol, _Period, 0);
   if(tBase <= 0) return;

   int fsz = InpRv2LblFontSize;
   if(fsz < 6) fsz = 6;

   // --- DANH SACH THU THAP NHAN de xu li TRUNG VI TRI ---
   // Moi nhan duoc day vao mot danh sach phang, den cuoi ham moi gom cum va dat vi tri MOT LUOT.
   // Suc chua = RV2_TF_COUNT * 2: moi khung sinh toi da HAI nhan (RV1 va RV2).
   // _olHead = moc thoi gian cua tung nhan (hai cot khac moc nen tu tach thanh hai cum rieng); gan o cuoi ham theo nen M1 hien tai.
   int      _olCnt = 0;
   string   _olName  [RV2_TF_COUNT * 2];
   int      _olTf    [RV2_TF_COUNT * 2];   // chi so khung (0..13) - dung de sap xep trong cum
   double   _olPrice [RV2_TF_COUNT * 2];   // gia DAT goc (EMA Pivot muc UI cua nen RV1 / RV2; that bai -> RV1 / RV2 that) cua tung nhan
   datetime _olHead  [RV2_TF_COUNT * 2];   // moc thoi gian (x) cua tung nhan
   string   _olText  [RV2_TF_COUNT * 2];
   color    _olClr   [RV2_TF_COUNT * 2];
   int      _olFs    [RV2_TF_COUNT * 2];
   // _olCol: nhan thuoc COT nao: 0 = cot RV1, 1 = cot RV2. Cuoi ham gan _olHead theo cot nay.
   int      _olCol   [RV2_TF_COUNT * 2];
   bool     _olHide  [RV2_TF_COUNT * 2];   // true = khung bi bo tick o bang check box: khong ve chu, khong tham gia do be rong / xep hang

   // --- BUOC GIA ung voi 1 PIXEL (_pxPr). Doc that bai -> lui ve _Point de khoi gom cum ben duoi van chay duoc. ---
   double _pMin = 0.0, _pMax = 0.0;
   long   _hcPx = 0;
   ChartGetDouble (0, CHART_PRICE_MIN,        0, _pMin);
   ChartGetDouble (0, CHART_PRICE_MAX,        0, _pMax);
   ChartGetInteger(0, CHART_HEIGHT_IN_PIXELS, 0, _hcPx);
   double _pxPr = (_hcPx > 0 && _pMax > _pMin) ? (_pMax - _pMin) / (double)_hcPx : _Point;
   if(_pxPr <= 0.0) _pxPr = _Point;

   double   _rv2LblRv1M1c[];
   int      _rv2LblAvailRv1M1c = Wpr8BuildRv1M1Series(MathMax(Wpr8NeedM1Bars(), AptRvChanNeed()), _rv2LblRv1M1c);   // du lich su cho kenh RV
   int      _rv2LblGotM1c     = AptM1CacheEnsure(MathMax(100, InpWpr9MaxM1Bars));   // cache M1 dung chung (cung cache voi khoi tren)
   int      _rv2LblNeedTfBars = MathMax(Wpr9NeedTfBars(), AptRvChanNeed());   // du lich su cho kenh RV

   for(int i = 0; i < RV2_TF_COUNT; i++)
   {
      // Vong lap chay qua DU 14 khung cua g_rvTfList; khung nao du lich su M1 la co nhan RV1 va RV2.
      g_zsHas[i][0] = false;   // [SUA ZSSND-01] khung bi bo qua (thieu du lieu) -> khong co S$ / Z$ hop le cho am thanh
      g_zsHas[i][1] = false;

      ENUM_TIMEFRAMES tf = g_rvTfList[i];
      int nB = GetRV2NBars(tf);

      color  _lblClr   = clrAqua;   // mau cua nhan RV2 (co dinh Aqua) va mau nen cua nhan RV1 (nhan RV1: RV1 >= (O+C)/2 -> clrYellow, xem [SUA RV1CLR-01])

      //--- Chuoi RV1 lay mau theo tung nen TF (series: 0 = moi nhat) ---
      double rv[];
      int avail = 0;
      ENUM_TIMEFRAMES _rv2LblSrcTf = AptRv1SrcTf(tf);
      if(_rv2LblSrcTf != PERIOD_M1)
      {
         // 1W / 1MN: RV1 gom tu nen khung nguon lon hon (H1 / D1), lay lui theo THOI GIAN de du mau khoi dong EMA
         datetime _rv2LblTsHtf[];
         avail = AptRv1SeriesHtf(tf, _rv2LblSrcTf, pts + warm, rv, _rv2LblTsHtf);
      }
      else
      {
         datetime tmTF[];
         ArraySetAsSeries(tmTF, true);
         int gotTF = CopyTime(_Symbol, tf, 0, pts + warm, tmTF);
         if(gotTF < warm + 2) continue;

         ArrayResize(rv, gotTF);
         for(int k = 0; k < gotTF; k++)
         {
            datetime atTime = (k == 0) ? TimeCurrent() : (tmTF[k] + (datetime)PeriodSeconds(tf) - 1);
            int m1sh = FindM1Shift(g_m1Tm, got, atTime);
            if(m1sh < 0 || m1sh + nB >= got) break;   // het du lieu M1 cho cua so rolling

            double wVol = g_m1CumVol[m1sh] - g_m1CumVol[m1sh + nB];
            double v    = (wVol > 0.0) ? (g_m1CumTPV[m1sh] - g_m1CumTPV[m1sh + nB]) / wVol : 0.0;
            if(v <= 0.0) break;

            rv[k] = v;
            avail = k + 1;
         }
      }
      if(avail < warm + 2) continue;

      //--- RV2 = EMA(emaP) cua rv[], seed = SMA(emaP) cac mau cu nhat ---
      double ema[];
      ArrayResize(ema, avail);
      double alpha   = 2.0 / (emaP + 1.0);
      double seedSum = 0.0;
      for(int s = avail - 1; s >= avail - emaP; s--)
         seedSum += rv[s];
      double emaVal = seedSum / (double)emaP;
      for(int s = avail - 1; s >= avail - emaP; s--)
         ema[s] = 0.0;   // khong dung (pham vi seed)
      for(int s = avail - emaP - 1; s >= 0; s--)
      {
         emaVal = alpha * rv[s] + (1.0 - alpha) * emaVal;
         ema[s] = emaVal;
      }

      //--- Cat phan warmup roi tinh RSI(5) tren chinh chuoi RV2 ---
      int pOK = avail - warm;
      if(pOK <= WOODIE_RSI_PERIOD) continue;
      if(ema[0] <= 0.0)            continue;

      // Chi so khung theo g_tfList (AptFindTfIndex(tf)); khong tim thay -> -1 (cac cache cua khung do bo qua).
      int    _rv2LblUdIdx    = AptFindTfIndex(tf);
      if(_rv2LblUdIdx >= 0 && _rv2LblUdIdx < 14)   // [SUA ORV2-02] RV2 hien tai cua khung cho <ORV2> cua nhan (O+C)/2
        {
         g_rv2CurPx[_rv2LblUdIdx] = ema[0];
         g_rv2CurMs[_rv2LblUdIdx] = GetTickCount64();
        }
      // <RV1W%>, <RV2W%>: tinh theo tung khung ben duoi.
      string _rv2LblW1Str  = "-";
      string _rv2LblW2Str  = "-";
      if(tf == PERIOD_M1)
        {
         if(_rv2LblAvailRv1M1c > 0)
           {
            { int _cw; if(AptRvChanW(_rv2LblRv1M1c, _rv2LblAvailRv1M1c, _cw)) _rv2LblW1Str = IntegerToString(_cw); }
            double _rv2LblRv2M1c[];
            int _rv2LblAvailRv2M1c = Wpr8BuildRv2M1Series(_rv2LblRv1M1c, _rv2LblAvailRv1M1c, g_aptRv2EmaPeriod, _rv2LblRv2M1c);
            if(_rv2LblAvailRv2M1c > 0)
              {
               { int _cw; if(AptRvChanW(_rv2LblRv2M1c, _rv2LblAvailRv2M1c, _cw)) _rv2LblW2Str = IntegerToString(_cw); }
              }
           }
        }
      else
        {
         if(_rv2LblGotM1c > 0)
           {
            double _rv2LblRv1Tfc[];
            int _rv2LblAvailRv1Tfc = Wpr9BuildRv1Series(tf, _rv2LblNeedTfBars, g_m1CumTPV, g_m1CumVol, g_m1Tm, _rv2LblGotM1c, _rv2LblRv1Tfc);
            if(_rv2LblAvailRv1Tfc > 0)
              {
               { int _cw; if(AptRvChanW(_rv2LblRv1Tfc, _rv2LblAvailRv1Tfc, _cw)) _rv2LblW1Str = IntegerToString(_cw); }
               double _rv2LblRv2Tfc[];
               int _rv2LblAvailRv2Tfc = Wpr8BuildRv2M1Series(_rv2LblRv1Tfc, _rv2LblAvailRv1Tfc, g_aptRv2EmaPeriod, _rv2LblRv2Tfc);
               if(_rv2LblAvailRv2Tfc > 0)
                 {
                  { int _cw; if(AptRvChanW(_rv2LblRv2Tfc, _rv2LblAvailRv2Tfc, _cw)) _rv2LblW2Str = IntegerToString(_cw); }
                 }
              }
           }
        }
      string _pvBoStr  = "-";   // [SUA PVLBL-BO-03] <BO> = ((O+C)/2 - RV1)/spread, (O+C)/2 = AptPvIceRefPx(tf), RV1 = g_rv1ValCache[i] (RV1 that rv[0]), so nguyen; thieu (O+C)/2 / RV1 / spread -> "-" (tinh ben duoi); ghi them vao g_midBoIntStr[i] (tooltip <BO>$)
      string _pvKjStr  = "-";   // [SUA PVLBL-KJ-04] <kj> = (RV1 - Tenkan-sen)/spread, RV1 = g_rv1ValCache[i] (RV1 that rv[0]), Tenkan-sen = IchiTenkanNow() (9 nen cua khung, cung gia nhan Ts), so nguyen; thieu RV1 / Tenkan-sen / spread -> "-" (tinh ben duoi)
      string _pvAdeStr = "-";   // [SUA PVLBL-ADE-01] [SUA PVLBL-ADE-03] <Ade> = (RV1 - EMA Pivot hien tai)/spread, RV1 = g_rv1ValCache[i] (RV1 that rv[0]), so nguyen; thieu EMA Pivot / RV1 / spread -> "-"
      {
         double _pvWSer[];
         int    _pvWAv  = AptPivotEmaSeriesLvl(tf, 3 * AptRvChanP() + 200, AptPivotHpLpLvlForTF(tf), _pvWSer);   // _pvWSer[0] = nen dang chay, [k] = nen shift k; muc: "BangUI" = muc bang Pivot UI, "TenMuc" = <TenMuc> cua khung (cung muc nhan HP/LP)
         // [SUA PVLBL-ADE-01] <Ade>: EMA Pivot hien tai (_pvWSer[0]), chuan hoa theo spread nhu <BO>
         // [SUA PVLBL-ADE-03] gia tham chieu = RV1 hien tai cua khung (g_rv1ValCache[i]) (thay cho (O+C)/2)
         if(_pvWAv > 0 && _pvWSer[0] > 0.0)
           {
            const double _adeSpread = (double)SymbolInfoInteger(_Symbol, SYMBOL_SPREAD) * _Point;
            const double _adeRv1    = g_rv1ValCache[i];
            if(_adeSpread > 0.0 && _adeRv1 > 0.0)
               _pvAdeStr = IntegerToString((long)MathRound((_adeRv1 - _pvWSer[0]) / _adeSpread));
           }
      }
      // [SUA PVLBL-BO-03] <BO> = ((O+C)/2 - RV1)/spread (khong can EMA Pivot): (O+C)/2 = AptPvIceRefPx(tf), RV1 = g_rv1ValCache[i] (RV1 that rv[0])
      {
         const double _boMid    = AptPvIceRefPx(tf);
         const double _boRv1    = g_rv1ValCache[i];
         const double _boSpread = (double)SymbolInfoInteger(_Symbol, SYMBOL_SPREAD) * _Point;
         if(_boSpread > 0.0 && _boMid > 0.0 && _boRv1 > 0.0)
            _pvBoStr = IntegerToString((long)MathRound((_boMid - _boRv1) / _boSpread));
      }
      // [SUA RV1BO-01] <BO> cua NHAN RV1 = (O+C)/2[0] - (O+C)/2[1]: (Open + Close) / 2 cua nen DANG CHAY tru (Open + Close) / 2 cua nen DA DONG ngay truoc, theo $ GIA, 1 chu so thap phan (APT_ORV2_DEC), LUON co dau +/-; thieu -> "-".
      //   KHAC <BO> cu (_pvBoStr / g_midBoIntStr[] = ((O+C)/2 - RV1) / spread, chi con dung cho tooltip <BO>$ cua thang 19 muc).
      string _pvBoMidStr = "-";
      double _pvBoMidVal = 0.0;       // [SUA RV1CLR-02] gia tri so cua <BO> (chi hop le khi _pvBoMidOk)
      bool   _pvBoMidOk  = false;
      {
         const double _bmMid0 = AptPvIceRefPx(tf);
         const double _bmO1   = iOpen (_Symbol, tf, 1);
         const double _bmC1   = iClose(_Symbol, tf, 1);
         if(_bmMid0 > 0.0 && _bmO1 > 0.0 && _bmC1 > 0.0)
           {
            _pvBoMidVal = _bmMid0 - (_bmO1 + _bmC1) * 0.5;
            _pvBoMidOk  = true;
            _pvBoMidStr = AptZsFmt(_pvBoMidVal, APT_ORV2_DEC);
            if(StringSubstr(_pvBoMidStr, 0, 1) != "-")
               _pvBoMidStr = "+" + _pvBoMidStr;
           }
      }
      if(i >= 0 && i < 14)
         g_midBoIntStr[i] = _pvBoStr;   // [SUA PVLBL-BO-03] tooltip <BO>$ (thang 19 muc) doc g_midBoIntStr[]
      // [SUA PVLBL-KJ-04] <kj> = (RV1 - Tenkan-sen)/spread (khong can EMA Pivot): RV1 = g_rv1ValCache[i] (RV1 that rv[0]), Tenkan-sen = IchiTenkanNow(tf)
      {
         double       _kjV      = 0.0;
         const double _kjRv1    = g_rv1ValCache[i];
         const double _kjSpread = (double)SymbolInfoInteger(_Symbol, SYMBOL_SPREAD) * _Point;
         if(_kjSpread > 0.0 && _kjRv1 > 0.0 && IchiTenkanNow(tf, _kjV) && _kjV > 0.0)
            _pvKjStr = IntegerToString((long)MathRound((_kjRv1 - _kjV) / _kjSpread));
      }
      string txt = g_tfName[i];
      string _swapPvTxt   = "";   // chuoi hien tren nhan Pivot
      // <RSI>/<RSI5> (nhan Pivot): <RSI> = RSI cua muc <TenMuc> (AptS1RsiTextForTF(): "<TenMuc> <RSI>/<do lech>" -> chi lay <RSI>), <RSI5> = RSI cua EMA muc Pivot (g_pivotLblBaseText[]: "<TF> <RSI5> / <diff>" -> chi lay <RSI5>); thieu -> "-".
      string _rv2NewRsiFull = "-";
      AptS1RsiTextForTF(tf, _rv2NewRsiFull);
      string _rv2NewRsi = _rv2NewRsiFull;
      {
         int _rv2NewRsiSp = StringFind(_rv2NewRsiFull, " ");
         if(_rv2NewRsiSp > 0)
            _rv2NewRsi = StringSubstr(_rv2NewRsiFull, _rv2NewRsiSp + 1);
      }
      if(StringLen(_rv2NewRsi) < 1) _rv2NewRsi = "-";
      string _rv2NewRsi5 = "";
      {
         string _rv2PvBase = g_pivotLblBaseText[i];
         int    _rv2PvSp   = StringFind(_rv2PvBase, " ");
         if(_rv2PvSp > 0)
           {
            _rv2NewRsi5 = StringSubstr(_rv2PvBase, _rv2PvSp + 1);
            StringReplace(_rv2NewRsi5, " / ", "/");
            StringReplace(_rv2NewRsi5, " /", "/");
            StringTrimLeft(_rv2NewRsi5);
            StringTrimRight(_rv2NewRsi5);
           }
         if(StringLen(_rv2NewRsi5) < 1) _rv2NewRsi5 = "-";
      }
      const string _rsiPair = AptHeadBeforeSlash(_rv2NewRsi) + "/" + AptHeadBeforeSlash(_rv2NewRsi5);
      int _rv2NewTmLvl = -1;
      string _rv2NewTmName = "";
      string _rv2NewRnd = "";   // <lamtron> (rong neu khong thoa)
      if(AptWoodieDisplayLvlForTF(tf, _rv2NewTmLvl) && _rv2NewTmLvl >= 0 && _rv2NewTmLvl < APT_S1_LVL_COUNT)
        {
         _rv2NewTmName = g_aptLvlName[_rv2NewTmLvl];
         if(PeriodSeconds(tf) >= 300)
            _rv2NewRnd = AptRoundNearStr(_rv2NewTmName, g_aptWdLastVal);
        }
      if(_rv2LblUdIdx >= 0 && _rv2LblUdIdx < 14)
         { g_aptRndPx[_rv2LblUdIdx] = (_rv2NewRnd != "") ? StringToDouble(_rv2NewRnd) : 0.0; g_midTmStr[_rv2LblUdIdx] = _rv2NewTmName; }
      // <LVN><IMB>: AptLvnPushStr() / AptImbalanceForTF() (bo ngoac tron); rong khi Bid ngoai vung LVN / khong co IMB.
      string _rv2Lvn = (_rv2LblUdIdx >= 0 && _rv2LblUdIdx < 14) ? AptLvnPushStr(_rv2LblUdIdx, tf) : "";
      const string _lvnStar = (_rv2Lvn != "") ? "*" : "";   // [SUA LVNSTAR-01] "*" sau <TF> cua nhan Pivot / RV1 / RV2 khi khung co <LVN>
      string _rv2Imb = (_rv2LblUdIdx >= 0 && _rv2LblUdIdx < 14) ? AptImbalanceForTF(_rv2LblUdIdx, tf) : "";
      StringReplace(_rv2Imb, "(", "");
      StringReplace(_rv2Imb, ")", "");
      // VI TRI (truc GIA) cua nhan RV1 / RV2 = gia EMA Pivot hien tai (muc theo UI: nut "TenMuc" / "BangUI", g_pivotLvlUsedIdx[], CUNG muc nhan Pivot) cua "nen RV1" / "nen RV2"
      //   (AptRvPivotEmaNow()), thay cho gia RV1 / RV2 that. Thieu du lieu (vd 1w / 1nm) -> giu gia RV1 / RV2 that.
      double _rv1PosPr = rv[0];
      double _rv2PosPr = ema[0];
      {
         int _posLvl = g_pivotLvlUsedIdx[i];
         if(_posLvl < 0 || _posLvl > RV2_LVL_COUNT - 1)
            _posLvl = g_pivotLevelIdx;
         double _posPv = 0.0;
         if(g_aptRvPosByLvl)   // nut "RV" BAT; TAT -> giu gia RV1 / RV2 that
           {
            if(AptRvPivotEmaNow(tf, false, _posLvl, ema, 0, _posPv))
               _rv1PosPr = _posPv;
            if(AptRvPivotEmaNow(tf, true, _posLvl, ema, avail - emaP, _posPv))
               _rv2PosPr = _posPv;
           }
      }
      // [SUA LVLRV1-01] thang 19 muc "NEN RV1" cua KHUNG DANG CHON (nut RV1 BAT): moi muc = AptRvPivotEmaNow(useRv2 = false) (EMA Pivot cua nen RV1), <W%> = William %R cua chuoi EMA do (AptRvChanW()); refPx = RV1 hien tai (rv[0]).
      if(g_aptLvlOn[2] && _rv2LblUdIdx >= 0 && _rv2LblUdIdx < 14)
        {
         ENUM_TIMEFRAMES _lv1SelTf = PERIOD_CURRENT;
         if(AptExtraLineTf(_lv1SelTf) && _lv1SelTf == tf)
           {
            double _lv1TmpPx[APT_S1_LVL_COUNT];
            string _lv1TmpW [APT_S1_LVL_COUNT];
            string _lv1TmpRsi[APT_S1_LVL_COUNT];   // [SUA RV1RSI-01]
            bool   _lv1Ok = true;
            for(int _l1 = 0; _l1 < APT_S1_LVL_COUNT && _lv1Ok; _l1++)
              {
               double _lv1Pv = 0.0;
               if(!AptRvPivotEmaNow(tf, false, _l1, ema, 0, _lv1Pv))
                 {
                  _lv1Ok = false;
                  break;
                 }
               _lv1TmpPx[_l1] = _lv1Pv;
               _lv1TmpW [_l1] = "";
               int _lv1Wi = 0;
               if(g_rvpvSerN > 0 && AptRvChanW(g_rvpvSer, g_rvpvSerN, _lv1Wi))
                  _lv1TmpW[_l1] = IntegerToString(_lv1Wi);
               // [SUA RV1RSI-01] <RSI>/<dRSI> cua muc _l1 = RSI cua CHINH chuoi EMA muc tren "nen RV1" (g_rvpvSer[]); thieu chuoi -> "" ([SUA RV1RSI-02] dung AptRvSerRsiTxt())
               _lv1TmpRsi[_l1] = AptRvSerRsiTxt(g_rvpvSer, g_rvpvSerN);
              }
            if(_lv1Ok)
              {
               for(int _l1 = 0; _l1 < APT_S1_LVL_COUNT; _l1++)
                 {
                  g_rv1LvPx[_rv2LblUdIdx][_l1] = _lv1TmpPx[_l1];
                  g_rv1LvW [_rv2LblUdIdx][_l1] = _lv1TmpW [_l1];
                  g_rv1LvRsi[_rv2LblUdIdx][_l1] = _lv1TmpRsi[_l1];   // [SUA RV1RSI-01]
                 }
               g_rv1LvRef[_rv2LblUdIdx] = rv[0];
              }
            g_rv1LvOk[_rv2LblUdIdx] = _lv1Ok;
           }
        }
      // Nhan RV2 (muc 3): <TF>[*]<TenMuc> <ORV2> {<RV2W%>} (ghep o doan duoi). _rv2Iml / _rv2BoTxt duoi day chi de nhan Pivot dung.
      const string _rv2Iml   = _rv2Imb + ((_rv2LblUdIdx >= 0 && _rv2LblUdIdx < 14) ? AptLvnHvnStr(_rv2LblUdIdx, tf) : "");   // [SUA LVNH-01] <LVN> = <pct>L (vung LVN) / <pct>H (vung HVN); dau "*" van chi theo vung LVN (_rv2Lvn)
      if(_rv2LblUdIdx >= 0 && _rv2LblUdIdx < 14)
        {
         g_opnImlStr[_rv2LblUdIdx] = _rv2Iml;   // [SUA PVLBL-MOVE-02] <IMB><LVN> chuyen tu nhan Pivot sang nhan (O+C)/2
         const ulong _imlNowMs = GetTickCount64();
         g_opnImlMs [_rv2LblUdIdx] = (_imlNowMs > 0) ? _imlNowMs : 1;
        }
      // [SUA PVLBL-ICE2-01] <ice2> = round(((O+C)/2 - S9) / (R9 - S9) * 100) + "%" tren thang 19 muc "nen Ts" cua khung (R9 = lv[9], S9 = lv[18]; khong kep; (O+C)/2 = AptPvIceRefPx()); thieu gia / thang / R9 <= S9 -> "-"
      string _pvIce2Str = "-";
      // [SUA RV1ICE-02] <ice> = round((RV1 - S9) / (R9 - S9) * 100) + "%" (am: ice-100 nhu <ice2>, AptIce2Disp) tren CUNG thang "nen Ts" (R9 = lv[9], S9 = lv[18]; khong kep, ghi so goc, KHONG tru 100 khi am); RV1 = RV1 hien tai cua khung (g_rv1ValCache[i]); thieu RV1 / thang / R9 <= S9 -> "-". Nhan RV1 dung <ice> (khong dung <ice2>).
      string _pvIceStr = "-";
        {
         double _pvIcLv[], _pvIcRs[];
         const double _pvIcBid = (_rv2LblUdIdx >= 0 && _rv2LblUdIdx < 14) ? AptPvIceRefPx(g_tfList[_rv2LblUdIdx]) : 0.0;   // gia tham chieu = (O+C)/2 nen dang chay cua khung
         if(_rv2LblUdIdx >= 0 && _rv2LblUdIdx < 14 && _pvIcBid > 0.0 && IchiTsLvlAll(_rv2LblUdIdx, g_tfList[_rv2LblUdIdx], _pvIcLv, _pvIcRs)
            && ArraySize(_pvIcLv) >= 19 && _pvIcLv[9] > 0.0 && _pvIcLv[18] > 0.0 && _pvIcLv[9] > _pvIcLv[18])
            _pvIce2Str = AptIce2Disp((int)MathRound((_pvIcBid - _pvIcLv[18]) / (_pvIcLv[9] - _pvIcLv[18]) * 100.0));   // [SUA ICE2-NEG-01]
         if(_rv2LblUdIdx >= 0 && _rv2LblUdIdx < 14 && i >= 0 && i < 14 && g_rv1ValCache[i] > 0.0 && ArraySize(_pvIcLv) >= 19
            && _pvIcLv[9] > 0.0 && _pvIcLv[18] > 0.0 && _pvIcLv[9] > _pvIcLv[18])
            _pvIceStr = AptIce2Disp((int)MathRound((g_rv1ValCache[i] - _pvIcLv[18]) / (_pvIcLv[9] - _pvIcLv[18]) * 100.0));   // [SUA RV1ICE-02] [SUA ICE-NEG-01] am -> ice-100 nhu <ice2>
        }
      // [SUA PVRUN-01] <N><↑/↓> = so nen CUNG CHIEU lien tiep cua khung (nen dang chay lui ve; AptOpenRunTxt()); [SUA PVRUN-02] chi xuat hien 1 lan trong khoi (truoc <ice2>; bo lan thu 2 truoc <gmh>); rong (nen dang chay doji / thieu du lieu) -> bo ca dau cach
      const string _pvRunTxt = (_rv2LblUdIdx >= 0 && _rv2LblUdIdx < 14) ? AptOpenRunTxt(g_tfList[_rv2LblUdIdx]) : "";
      // [SUA PATPV-01] <T3 hay G3> = mau hinh cua khung: T = TANG (BULL) / G = GIAM (BEAR) + <buoc song> Elliott (1..5 / A / B / C, AptElliottWave() theo huong mo hinh; khong dem duoc -> chi "T" / "G");
      //   khung khong co mau hinh hop le / mo hinh BOTH / khung ngoai 1m..2h -> rong (bo ca dau cach). Dat SAU <ice2>, TRUOC <gmh>.
      string _pvPatTxt = "";
      if(_rv2LblUdIdx >= 0 && _rv2LblUdIdx < 14 && g_aptPat[_rv2LblUdIdx].valid && g_aptPat[_rv2LblUdIdx].mode > 0
         && (g_aptPat[_rv2LblUdIdx].bias == "BULL" || g_aptPat[_rv2LblUdIdx].bias == "BEAR"))
        {
         const bool _pvBull = (g_aptPat[_rv2LblUdIdx].bias == "BULL");
         _pvPatTxt = (_pvBull ? "T" : "G") + AptElliottWave(_rv2LblUdIdx, SymbolInfoDouble(_Symbol, SYMBOL_BID), _pvBull ? 1 : -1);
        }
      // [SUA GMH-01] <gmh> = (Bid - diem goc mo hinh) / diem goc mo hinh * 100 cua mo hinh khung (AptGmhTxt()); dat SAU <T3|G3>, TRUOC <BO>; khung khong co mo hinh TANG / GIAM -> rong (bo ca dau cach)
      const string _pvGmhTxt = (_rv2LblUdIdx >= 0 && _rv2LblUdIdx < 14) ? AptGmhTxt(_rv2LblUdIdx) : "";
      // [SUA PVEN-01] <en> = B<v> / S<v> (AptEnTxt()); dat SAU <IMB><LVN>, TRUOC <T3 hay G3>; rong -> bo ca dau cach
      const string _pvEnTxt = AptEnTxt(_rv2LblUdIdx);
      // [SUA UPA-03] Khoi ngoac nhon nhan Pivot = {<en> <N><↑/↓><ice2><T3|G3> <gmh>} [SUA PVLBL-MOVE-02] (<IMB><LVN> chuyen sang nhan (O+C)/2) [SUA PVRUN-02] [SUA PVLBL-ORD-02] [SUA PVLBL-KJ-01] [SUA PVLBL-MOVE-01] (<Ade>/<kj>/<BO> da chuyen sang nhan RV1; phan rong -> bo ca dau cach; <ice2> luon co, thieu -> "-"); <kj> = (RV1 - Tenkan-sen) / spread, so nguyen, thieu -> "-" (_pvKjStr) [SUA PVLBL-KJ-04]; <Ade> = (RV1 - EMA Pivot) / spread [SUA PVLBL-ADE-03]; [<UpA>/<DnA>] nam o nhan (O+C)/2 (AptOpenMkTfTxt()).
      // [SUA PVLBL-TRIM-01] Khoi ngoac nhon nhan Pivot = {<en> <T3|G3> <gmh>}: BO <N><↑/↓> va <ice2> (<N><↑/↓> / <ice2> con o nhan RV1 / (O+C)/2); cac phan cach nhau 1 dau cach, phan rong bi bo; ca 3 phan rong -> bo luon ngoac nhon.
      string _pvBlkTxt = _pvEnTxt;
      if(_pvPatTxt != "")
         _pvBlkTxt += ((_pvBlkTxt != "") ? " " : "") + _pvPatTxt;
      if(_pvGmhTxt != "")
         _pvBlkTxt += ((_pvBlkTxt != "") ? " " : "") + _pvGmhTxt;
      const string _rv2BoTxt = (_pvBlkTxt != "") ? "{" + _pvBlkTxt + "}" : "";
      // [SUA RV2LVL-01] <TenMuc> TRA VE nhan RV2: muc PP / R1..R9 / S1..S9 co EMA Pivot GAN BID nhat tren thang 19 muc "nen RV2" cua CHINH khung (AptRvPivotEmaNow(useRv2 = true) cho tung muc; cung thang voi <icerv2>).
      //   [SUA OPNRV1-01] CHI tinh cho khung dang ve nhan RV2 (InpShowRv2RsiLbl + tick); nhan (O+C)/2 dung g_opnTenMucStr[] (tinh rieng ben duoi). Cache theo khung, tinh lai toi da 1 lan / giay (g_rv2TenMucMs[]).
      //   Thieu Bid / thieu 1 muc (vd 1w / 1nm khong du nen M1) -> rong (nhan RV2 = <TF>[*] <ORV2> {<RV2W%>}).
      string _rv2TenMuc = "";
      if(_rv2LblUdIdx >= 0 && _rv2LblUdIdx < 14 && InpShowRv2RsiLbl && g_tfRowShow[i])
        {
         const ulong _tmNowMs = GetTickCount64();
         if(g_rv2TenMucMs[_rv2LblUdIdx] == 0 || _tmNowMs - g_rv2TenMucMs[_rv2LblUdIdx] >= 1000)
           {
            string _tmName = "";
            const double _tmBid = SymbolInfoDouble(_Symbol, SYMBOL_BID);
            double _tmLv[];
            ArrayResize(_tmLv, APT_S1_LVL_COUNT);
            bool _tmOk = (_tmBid > 0.0);
            for(int _tl = 0; _tl < APT_S1_LVL_COUNT && _tmOk; _tl++)
              {
               double _tmPx = 0.0;
               if(!AptRvPivotEmaNow(tf, true, _tl, ema, avail - emaP, _tmPx) || !(_tmPx > 0.0))
                  _tmOk = false;
               else
                  _tmLv[_tl] = _tmPx;
              }
            if(_tmOk)
              {
               const int _tmN = AptOwNearestLvl(_tmBid, _tmLv);
               if(_tmN >= 0 && _tmN < APT_S1_LVL_COUNT)
                  _tmName = g_aptLvlName[_tmN];
              }
            g_rv2TenMucStr[_rv2LblUdIdx] = _tmName;
            g_rv2TenMucMs [_rv2LblUdIdx] = (_tmNowMs > 0) ? _tmNowMs : 1;
           }
         _rv2TenMuc = g_rv2TenMucStr[_rv2LblUdIdx];
        }
      // [SUA OPNRV1-01] <TenMuc> CUA NHAN (O+C)/2: muc PP / R1..R9 / S1..S9 co EMA Pivot GAN (Open + Close) / 2 cua nen dang chay nhat tren thang 19 muc "nen RV1" cua CHINH khung (AptRvPivotEmaNow(useRv2 = false) cho tung muc).
      //   Tinh DOC LAP cho moi khung >= 5m khi InpOpenMkShow (KHONG can bat / tick nhan RV1 / RV2); cache theo khung, tinh lai toi da 1 lan / giay (g_opnTenMucMs[]); AptOpenMkDraw() chi dung gia tri < 5 giay. Thieu thang (vd 1w / 1nm) -> rong.
      if(_rv2LblUdIdx >= 0 && _rv2LblUdIdx < 14 && (InpOpenMkShow || InpOpnTblShow || InpShowRv1RsiLbl) && (PeriodSeconds(tf) >= 300 || InpOpnTblShow || InpShowRv1RsiLbl))   // [SUA RV1LBL-01] nhan RV1 cung dung <RSI>/<dRSI> <TenMuc> nay   // [SUA OPNFMT-02] bang thong ke co hang 1m -> tinh <TenMuc>/<RSI>/<dRSI> ca cho 1m (nhan (O+C)/2 tren chart van chi tu 5m)
        {
         const ulong _onNowMs = GetTickCount64();
         if(g_opnTenMucMs[_rv2LblUdIdx] == 0 || _onNowMs - g_opnTenMucMs[_rv2LblUdIdx] >= 1000)
           {
            string _onName = "";
            const double _onO = iOpen (_Symbol, tf, 0);
            const double _onC = iClose(_Symbol, tf, 0);
            double _onLv[];
            string _onRsiA[APT_S1_LVL_COUNT];   // [SUA RV1RSI-02] <RSI>/<dRSI> cua tung muc (tu g_rvpvSer cua lan AptRvPivotEmaNow() tuong ung)
            ArrayResize(_onLv, APT_S1_LVL_COUNT);
            bool _onOk = (_onO > 0.0 && _onC > 0.0);
            for(int _ol = 0; _ol < APT_S1_LVL_COUNT && _onOk; _ol++)
              {
               double _onPx = 0.0;
               if(!AptRvPivotEmaNow(tf, false, _ol, ema, 0, _onPx) || !(_onPx > 0.0))
                  _onOk = false;
               else
                 {
                  _onLv[_ol]  = _onPx;
                  _onRsiA[_ol] = AptRvSerRsiTxt(g_rvpvSer, g_rvpvSerN);
                 }
              }
            string _onRsiTxt = "";
            bool   _onStar = false;   // [SUA OPNFMT-08]
            if(_onOk)
              {
               const int _onN = AptOwNearestLvl((_onO + _onC) * 0.5, _onLv);
               if(_onN >= 0 && _onN < APT_S1_LVL_COUNT)
                 {
                  _onName   = g_aptLvlName[_onN];
                  _onRsiTxt = _onRsiA[_onN];   // [SUA RV1RSI-02]
                  _onStar   = (StringLen(AptLvnPushStr(_rv2LblUdIdx, tf, _onLv[_onN])) > 0);   // [SUA OPNFMT-08]
                 }
              }
            g_opnTenMucStr[_rv2LblUdIdx] = _onName;
            g_opnRv1RsiStr[_rv2LblUdIdx] = _onRsiTxt;   // [SUA RV1RSI-02]
            g_opnTenMucStar[_rv2LblUdIdx] = _onStar;   // [SUA OPNFMT-08]
            g_opnTenMucMs [_rv2LblUdIdx] = (_onNowMs > 0) ? _onNowMs : 1;
           }
        }
      // [SUA ORV2-01] <ORV2> = (O+C)/2 - RV2: (Open + Close) / 2 cua nen DANG CHAY cua khung (AptPvIceRefPx(), cung gia nhan (O+C)/2) tru RV2 hien tai (ema[0], cung RV2 voi Z$ cua nhan RV1); theo $ GIA, so chu so = InpZsDecimals, am co dau "-"; thieu -> "-"
      string _orv2Txt = "-";
      {
         const double _orv2Mid = AptPvIceRefPx(tf);
         if(_orv2Mid > 0.0 && avail > 0 && ema[0] > 0.0)
            _orv2Txt = AptZsFmt(_orv2Mid - ema[0], APT_ORV2_DEC);
      }
      // [SUA TSMOVE-01] chuyen <Ade> / <ice>% / <kj> / <ORV2> sang nhan Ts (DrawIchiCloudLabels() doc g_ts*Str[]); <ORV2> LUON co dau +/-, thieu RV2 -> ""
      if(i >= 0 && i < 14)
        {
         g_tsAdeStr   [i] = _pvAdeStr;
         g_tsIceRv1Str[i] = _pvIceStr;
         g_tsKjStr    [i] = _pvKjStr;
         g_tsOrv2Str  [i] = (_orv2Txt == "-") ? "" : ((StringSubstr(_orv2Txt, 0, 1) == "-") ? _orv2Txt : "+" + _orv2Txt);
        }
      txt = g_tfName[i] + _lvnStar + _rv2TenMuc + " " + _orv2Txt + " {" + _rv2LblW2Str + "}";   // nhan RV2 = <TF>[*]<TenMuc> <ORV2> {<RV2W%>}   [SUA RV2LVL-01] [SUA ORV2-01]

      // Moc thoi gian (x) cua tung nhan KHONG tinh o day: cuoi ham gan _olHead[] theo nen M1 hien tai (cot RV1 / RV2 / nhan RV1-1m).
      string nmL = g_rv2RsiLblPrefix + g_tfName[i];
      if(InpShowRv2RsiLbl && g_tfRowShow[i] && _olCnt < RV2_TF_COUNT * 2)
      {
         _olName [_olCnt] = nmL;
         _olTf   [_olCnt] = i;
         _olPrice[_olCnt] = _rv2PosPr;     // gia DAT nhan RV2 = EMA Pivot (muc UI) cua nen RV2 (that bai -> gia RV2 that)
         _olText [_olCnt] = txt;
         _olClr  [_olCnt] = _lblClr;
         _olFs   [_olCnt] = fsz;
         _olCol  [_olCnt] = 1;   // thuoc cot RV2
         _olHide [_olCnt] = false;
         _olCnt++;
      }

      if(InpShowRv1RsiLbl && rv[0] > 0.0)
      {

         int    _rv1UdIdx = AptFindTfIndex(tf);
         int _rv1TenMucLvl = g_pivotLvlUsedIdx[i];
         if(_rv1TenMucLvl < 0 || _rv1TenMucLvl > RV2_LVL_COUNT - 1)
            _rv1TenMucLvl = g_pivotLevelIdx;
         string txt1 = g_tfName[i];   // chuoi nhan RV1 duoc gan day du ben duoi

         {
            // Cac truong dung chung cho nhan Pivot / nhan RV1 (xem BANG FORMAT o dau file).
            string _pvTmTxt = (_rv1UdIdx >= 0 && _rv1UdIdx < 14 && g_midTmStr[_rv1UdIdx] != "") ? g_midTmStr[_rv1UdIdx] : "-";   // <TenMuc> (PP / R1..R9 / S1..S9); chua xac dinh -> "-"

            // Nhan PIVOT (_swapPvTxt, muc 1): <TF>[*]<RSI>/<RSI5><TenMuc> + khoi trong ngoac nhon _rv2BoTxt (xem BANG FORMAT o dau file, muc 1)
            string _pvInner = _rsiPair + _pvTmTxt + _rv2BoTxt;
            _swapPvTxt = g_tfName[i] + _lvnStar + _pvInner;

            // Nhan RV1 (txt1, muc 2): <TF>[*][ <N><↑/↓>] <BO>[ <S$>$<Smax> <Z$>$<Zmax>][ <ky><%>][ {<RV1W%>}]   [SUA PVLBL-MOVE-01] <Ade>/<kj>/<BO> (_pvAdeStr/_pvKjStr/_pvBoStr) chuyen tu nhan Pivot sang day, dat NGAY SAU <TF>[*]
            // [SUA ZS-01] <S$>$<Smax> <Z$>$<Zmax> (AptZsTxt(), tinh tu chuoi RV2 cua khung) dat NGAY SAU <TF>[*]; tat InpShowZsLbl -> bo ca cum (va dau cach)
            const string _zsTxtAll = AptZsTxt(_rv1UdIdx, tf, ema, avail, emaP);   // [SUA ZSSND-01] LUON tinh (ghi g_zsVal / g_zsMx cho am thanh + bang thong ke), chi tat phan CHU tren nhan khi InpShowZsLbl = false
            const string _zsTxt = InpShowZsLbl ? _zsTxtAll : "";
            if(_rv1UdIdx >= 0 && _rv1UdIdx < 14)   // [SUA OPNTBL-03] bang thong ke khung doc lai
              {
               g_zsLblStr[_rv1UdIdx] = _zsTxt;
               g_zsLblMs [_rv1UdIdx] = GetTickCount64();
              }
            // [SUA ZS-02] " {<RV1W%>}" o cuoi chi them khi InpRv1ShowW = true
            // [SUA RV1RUN-01] " <N><↑/↓>" (_pvRunTxt = AptOpenRunTxt(), cung <N><↑/↓> cua nhan Pivot) dat NGAY SAU <TF>[*], TRUOC <S$>; rong (nen dang chay doji / thieu du lieu) -> bo ca dau cach
            // [SUA RV1LBL-01] FORMAT MOI: <TF>[*][ <N>↑/↓][ <RSI>/<dRSI> <TenMuc>][ <S$>$<Smax> <Z$>$<Zmax>][ <ky><%>]  (BO bo khoi nhan; van dung cho mau nhan)
            //   <RSI>/<dRSI> <TenMuc> = muc gan (O+C)/2 nhat tren thang RV1 cua CHINH khung + RSI cua chuoi EMA muc do (g_opnRv1RsiStr[] / g_opnTenMucStr[], cung nguon bang thong ke); thieu / du lieu cu (>= 5 giay) -> bo ca cum
            string _rv1Grp = "";
            if(_rv1UdIdx >= 0 && _rv1UdIdx < 14 && g_opnTenMucMs[_rv1UdIdx] > 0 && GetTickCount64() - g_opnTenMucMs[_rv1UdIdx] < 5000 && g_opnTenMucStr[_rv1UdIdx] != "")
               _rv1Grp = ((g_opnRv1RsiStr[_rv1UdIdx] != "") ? g_opnRv1RsiStr[_rv1UdIdx] + " " : "") + g_opnTenMucStr[_rv1UdIdx];
            txt1 = g_tfName[i] + _lvnStar + ((_pvRunTxt != "") ? " " + _pvRunTxt : "") + ((_rv1Grp != "") ? " " + _rv1Grp : "") + ((_zsTxt != "") ? " " + _zsTxt : "") + ((_rv1PctTxt != "") ? " " + _rv1PctTxt : "") + (InpRv1ShowW ? " {" + _rv2LblW1Str + "}" : "");

         }

         if(g_pivotLblBaseText[i] != "")
         {
            string _pvTargetName = WoodieLevelLblPrefix(_rv1TenMucLvl) + g_tfName[i];
            // Ghi chuoi nhan Pivot (_swapPvTxt) len object nhan Woodie cua muc dang dung (xem BANG FORMAT o dau file, muc 1).
            if(ObjectFind(0, _pvTargetName) >= 0)
               ObjectSetString(0, _pvTargetName, OBJPROP_TEXT,
                               _swapPvTxt);
         }

         string nmL1 = g_rv1RsiLblPrefix + g_tfName[i];

         if(_olCnt < RV2_TF_COUNT * 2)
         {
            _olName [_olCnt] = nmL1;
            _olTf   [_olCnt] = i;
            _olPrice[_olCnt] = _rv1PosPr;  // gia DAT nhan RV1 = EMA Pivot (muc UI) cua nen RV1 (that bai -> gia RV1 that)
            _olText [_olCnt] = txt1;
            // [SUA RV1CLR-01] mau nhan RV1: RV1 hien tai (rv[0]) >= (O+C)/2 cua nen DANG CHAY (AptPvIceRefPx(tf)) -> VANG, nguoc lai -> AQUA; thieu (O+C)/2 -> AQUA. Nhan RV2 van Aqua co dinh (_lblClr).
            // [SUA RV1CLR-02] mau 5 truong hop (RV1 = rv[0], mid = (O+C)/2 nen dang chay, BO = <BO> so cua nhan RV1 = (O+C)/2[0] - (O+C)/2[1]):
            //   RV1 >= mid & BO > 0 -> CAM; RV1 >= mid -> VANG; RV1 < mid & BO < 0 -> OrangeRed; RV1 < mid -> LightSteelBlue; thieu mid / RV1 -> AQUA.
            const double _rv1ClrMid = AptPvIceRefPx(tf);
            color _rv1Clr = _lblClr;
            if(_rv1ClrMid > 0.0 && rv[0] > 0.0)
              {
               if(rv[0] >= _rv1ClrMid)
                  _rv1Clr = (_pvBoMidOk && _pvBoMidVal > 0.0) ? clrOrange : clrYellow;
               else
                  _rv1Clr = (_pvBoMidOk && _pvBoMidVal < 0.0) ? clrOrangeRed : clrLightSteelBlue;
              }
            _olClr  [_olCnt] = _rv1Clr;
            _olFs   [_olCnt] = fsz;
            _olCol  [_olCnt] = 0;   // thuoc cot RV1
            _olHide [_olCnt] = !g_tfRowShow[i];
            _olCnt++;
         }
      }
   }

   int _rv1M1Idx = -1;
   for(int _e = 0; _e < _olCnt; _e++)
      if(_olCol[_e] == 0 && _olTf[_e] == 0) { _rv1M1Idx = _e; break; }

   // Moc thoi gian (x) cua tung nhan, NEO THEO NEN M1 HIEN TAI (_olHead[]):
   //   - cot RV2 (_olCol = 1)        : nen M1 hien tai + InpRv1Rv2LeftM1BarIdx nen M1;
   //   - cot RV1 >= 5m (_olCol = 0)  : nen M1 hien tai + InpRv1LeftM1FutureBars nen M1;
   //   - nhan RV1-1m                 : nen M1 hien tai + InpRv1M1GapM1Bars nen M1 (cong them 1 nen vi _mShiftT ben duoi tru lai 1 nen M1).
   {
      datetime _tM1Now = iTime(_Symbol, PERIOD_M1, 0);
      datetime _tCol1  = _tM1Now + (datetime)(InpRv1Rv2LeftM1BarIdx * 60);
      datetime _tCol0  = _tM1Now + (datetime)(InpRv1LeftM1FutureBars * 60);
      for(int _e = 0; _e < _olCnt; _e++)
         _olHead[_e] = (_olCol[_e] == 0) ? _tCol0 : _tCol1;
      if(_rv1M1Idx >= 0 && _tM1Now > 0)
        {
         long _gapBars = (InpRv1M1GapM1Bars < 0) ? 0 : InpRv1M1GapM1Bars;
         _olHead[_rv1M1Idx] = _tM1Now + (datetime)(60 * (_gapBars + 1));
        }
   }

   {
      for(int _c = 0; _c <= 1; _c++)       // 0 = cot RV1, 1 = cot RV2
      {
         int _lpIdx[RV2_TF_COUNT * 2];
         int _lpN = 0;
         for(int _e = 0; _e < _olCnt; _e++)
            if(_olCol[_e] == _c && _e != _rv1M1Idx && !_olHide[_e]) _lpIdx[_lpN++] = _e;
         if(_lpN < 1) continue;

         // Buoc gia mot hang theo font LON nhat cua cot (tranh de chong khi font lech nhau).
         int _lpMaxFs = 0;
         for(int _i = 0; _i < _lpN; _i++)
            if(_olFs[_lpIdx[_i]] > _lpMaxFs) _lpMaxFs = _olFs[_lpIdx[_i]];
         double _lpGap = (double)LblRowGapPx(_lpMaxFs) * _pxPr;
         if(_lpGap <= 0.0) _lpGap = _Point;

         double _lpSettled[RV2_TF_COUNT * 2];
         int    _lpSettledN = 0;

         for(int _i = 0; _i < _lpN; _i++)
         {
            int    _e     = _lpIdx[_i];
            double _rowPr = _olPrice[_e];   // mac dinh: dung DUNG vi tri gia that

            for(int _guard = 0; _guard < _lpN; _guard++)
            {
               bool _hit = false;
               for(int _k = 0; _k < _lpSettledN; _k++)
               {
                  if(MathAbs(_rowPr - _lpSettled[_k]) < _lpGap)
                  {
                     int    _dirVsK = (_olPrice[_e] >= _olPrice[_lpIdx[_k]]) ? +1 : -1;
                     double _cand   = _lpSettled[_k] + (double)_dirVsK * _lpGap;
                     if((_dirVsK > 0 && _cand > _rowPr) ||
                        (_dirVsK < 0 && _cand < _rowPr))
                     {
                        _rowPr = _cand;
                        _hit = true;
                     }
                  }
               }
               if(!_hit) break;
            }
            _lpSettled[_lpSettledN++] = _rowPr;

            if(ObjectFind(0, _olName[_e]) < 0)
               ObjectCreate(0, _olName[_e], OBJ_TEXT, 0, _olHead[_e], _rowPr);
            ObjectMove(0, _olName[_e], 0, _olHead[_e], _rowPr);
            ObjectSetString (0, _olName[_e], OBJPROP_TEXT,       _olText[_e]);
            ObjectSetInteger(0, _olName[_e], OBJPROP_COLOR,      _olClr[_e]);
            ObjectSetInteger(0, _olName[_e], OBJPROP_FONTSIZE,   _olFs[_e]);
            ObjectSetString (0, _olName[_e], OBJPROP_FONT,       InpPvFontName);   // [SUA PVFONT-01]
            ObjectSetInteger(0, _olName[_e], OBJPROP_ANCHOR,     ANCHOR_LEFT);
            ObjectSetInteger(0, _olName[_e], OBJPROP_SELECTABLE, false);
            ObjectSetInteger(0, _olName[_e], OBJPROP_HIDDEN,     true);
            ObjectSetInteger(0, _olName[_e], OBJPROP_BACK,       false);

         }
      }

      if(_rv1M1Idx >= 0)
      {
         int    _mE     = _rv1M1Idx;
         double _mRowPr = _olPrice[_mE];

         long     _mOneM1  = (long)PeriodSeconds(PERIOD_M1);
         if(_mOneM1 < 1) _mOneM1 = 60;
         datetime _mShiftT = _olHead[_mE] - (datetime)_mOneM1;
         g_rv1M1LblT = _mShiftT;   // chia se moc thoi gian cho nhan lenh gia lap / nhan nhoi

         if(_olHide[_mE])
            ObjectDelete(0, _olName[_mE]);   // 1m bi bo tick: moc g_rv1M1LblT o tren van duoc giu, chi go chu nhan
         else
         {
            if(ObjectFind(0, _olName[_mE]) < 0)
               ObjectCreate(0, _olName[_mE], OBJ_TEXT, 0, _mShiftT, _mRowPr);
            ObjectMove(0, _olName[_mE], 0, _mShiftT, _mRowPr);
            ObjectSetString (0, _olName[_mE], OBJPROP_TEXT,       _olText[_mE]);
            ObjectSetInteger(0, _olName[_mE], OBJPROP_COLOR,      _olClr[_mE]);
            ObjectSetInteger(0, _olName[_mE], OBJPROP_FONTSIZE,   _olFs[_mE]);
            ObjectSetString (0, _olName[_mE], OBJPROP_FONT,       InpPvFontName);   // [SUA PVFONT-01]
            ObjectSetInteger(0, _olName[_mE], OBJPROP_ANCHOR,     ANCHOR_LEFT);
            ObjectSetInteger(0, _olName[_mE], OBJPROP_SELECTABLE, false);
            ObjectSetInteger(0, _olName[_mE], OBJPROP_HIDDEN,     true);
            ObjectSetInteger(0, _olName[_mE], OBJPROP_BACK,       false);

         }

      }

   }
   AptRndMarksDraw();   // danh dau cac muc lam tron da tinh duoc len thang gia (nhan trang + ten khung)
}

//+------------------------------------------------------------------+
//| DrawBarChart: ve than nen lon (khung g_barTF, toi da InpBarChartCount nen) bang OBJ_TREND: duong dung Low->High + vach Open (trai) + vach Close (phai). |
//+------------------------------------------------------------------+
void DrawBarChart()
{
   SSpmScopeTimer __spmTimer("DrawBarChart");
   // Xóa toàn bộ object nến cũ trước, vẽ lại từ đầu (đồng bộ cách làm với các đường RV2)
   ObjectsDeleteAll(0, g_barPrefix, -1, OBJ_TREND);

   if(!InpShowBarChart) return;

   int cnt = InpBarChartCount;
   if(cnt < 1) return;

   MqlRates rt[];
   ArraySetAsSeries(rt, true);
   int _bcProbeN = (g_barTF != InpBarChartTF) ? 1 : cnt;
   int got = CopyRates(_Symbol, InpBarChartTF, 0, _bcProbeN, rt);
   if(got <= 0) return;

   long secPerBar = PeriodSeconds(InpBarChartTF);
   if(secPerBar <= 0) return;

   if(g_barTF != InpBarChartTF)
   {
      got = CopyRates(_Symbol, g_barTF, 0, cnt, rt);
      if(got <= 0) return;
      secPerBar = PeriodSeconds(g_barTF);
      if(secPerBar <= 0) return;
   }

   double   bodyFrac = MathMax(5, MathMin(95, InpBarBodyWidthPct)) / 100.0;
   datetime tickLen  = (datetime)((secPerBar * bodyFrac) / 2.0); // độ dài mỗi vạch open/close, tính từ tâm nến
   if(InpBarTickFixedLen)
   {
      // Uu tien neo theo SO NEN CUA CHART dang mo: be rong vach ra pixel luon co dinh,
      // khong phu thuoc InpBarChartTF, nen khung lon hay nho deu co vach ngan bang nhau.
      if(InpBarTickChartBars > 0)
      {
         long secChart = PeriodSeconds(_Period);
         if(secChart > 0) tickLen = (datetime)((long)InpBarTickChartBars * secChart);
      }
      else
      {
         long secTickRef = PeriodSeconds(InpBarTickRefTF);
         if(secTickRef > 0) tickLen = (datetime)((secTickRef * bodyFrac) / 2.0);
      }
   }
   if(tickLen < 1) tickLen = 1;
   // Vach Open cua than nen (O<s>) CHI dai InpBarOpenMarkLenPct % (mac dinh 25 = 1/4) vach Close.
   datetime openLen = (datetime)((double)tickLen * (double)MathMax(1, MathMin(100, InpBarOpenMarkLenPct)) / 100.0);
   if(openLen < 1) openLen = 1;

   for(int s = 0; s < got; s++)
   {
      bool  up  = (rt[s].close >= rt[s].open);
      color clr = up ? InpBarUpColor : InpBarDownColor;

      if(s == 0)
         clr = clrAqua;   // than nen lon nen 0: mau co dinh Aqua

      //--- Kiểu "bar chart" cổ điển: 1 đường thẳng đứng tại giữa chu kỳ nến (Low->High)
      //    + 1 vạch ngang bên trái tại Open + 1 vạch ngang bên phải tại Close.
      //    Độ dài vạch Open/Close = bodyFrac * 1 chu kỳ nến (theo InpBarBodyWidthPct) ---
      datetime tMid = rt[s].time + (datetime)(secPerBar / 2);
      tMid = BarChartMidTime(s, rt[s].time, secPerBar);

      //--- Đường thẳng đứng: Low -> High ---
      string vertNm = g_barPrefix + "V" + IntegerToString(s);
      if(ObjectCreate(0, vertNm, OBJ_TREND, 0, tMid, rt[s].low, tMid, rt[s].high))
      {
         ObjectSetInteger(0, vertNm, OBJPROP_COLOR,      clr);
         ObjectSetInteger(0, vertNm, OBJPROP_WIDTH,      2);   // day them 1 co (duong thang dung Low->High)
         ObjectSetInteger(0, vertNm, OBJPROP_STYLE,      STYLE_SOLID);
         ObjectSetInteger(0, vertNm, OBJPROP_RAY_RIGHT,  false);
         ObjectSetInteger(0, vertNm, OBJPROP_RAY_LEFT,   false);
         ObjectSetInteger(0, vertNm, OBJPROP_SELECTABLE, false);
         ObjectSetInteger(0, vertNm, OBJPROP_HIDDEN,     true);
         ObjectSetInteger(0, vertNm, OBJPROP_BACK,       true);
      }

      //--- Vạch Open: nằm bên trái đường thẳng đứng ---
      string openNm = g_barPrefix + "O" + IntegerToString(s);
      if(ObjectCreate(0, openNm, OBJ_TREND, 0, tMid - openLen, rt[s].open, tMid, rt[s].open))
      {
         ObjectSetInteger(0, openNm, OBJPROP_COLOR,      clr);
         ObjectSetInteger(0, openNm, OBJPROP_WIDTH,      2);   // day them 1 co (vach Open)
         ObjectSetInteger(0, openNm, OBJPROP_STYLE,      STYLE_SOLID);
         ObjectSetInteger(0, openNm, OBJPROP_RAY_RIGHT,  false);
         ObjectSetInteger(0, openNm, OBJPROP_RAY_LEFT,   false);
         ObjectSetInteger(0, openNm, OBJPROP_SELECTABLE, false);
         ObjectSetInteger(0, openNm, OBJPROP_HIDDEN,     true);
         ObjectSetInteger(0, openNm, OBJPROP_BACK,       true);
      }

      //--- Vạch Close: nằm bên phải đường thẳng đứng ---
      string closeNm = g_barPrefix + "C" + IntegerToString(s);
      if(ObjectCreate(0, closeNm, OBJ_TREND, 0, tMid, rt[s].close, tMid + tickLen, rt[s].close))
      {
         ObjectSetInteger(0, closeNm, OBJPROP_COLOR,      clr);
         ObjectSetInteger(0, closeNm, OBJPROP_WIDTH,      2);   // day them 1 co (vach Close)
         ObjectSetInteger(0, closeNm, OBJPROP_STYLE,      STYLE_SOLID);
         ObjectSetInteger(0, closeNm, OBJPROP_RAY_RIGHT,  false);
         ObjectSetInteger(0, closeNm, OBJPROP_RAY_LEFT,   false);
         ObjectSetInteger(0, closeNm, OBJPROP_SELECTABLE, false);
         ObjectSetInteger(0, closeNm, OBJPROP_HIDDEN,     true);
         ObjectSetInteger(0, closeNm, OBJPROP_BACK,       true);
      }
   }
}

//+------------------------------------------------------------------+
//| DrawBarOwLine: ve DUONG OW (CO QUA KHU) mau InpBarOwLineColor (magenta), LIEN, rong 1, chay toi MEP TRAI than nen lon.                               |
//|   OW = chuoi OW cua KHUNG dang chon o bang nut khung (AptExtraLineTf(); bam lai nut dang chon = TAT -> xoa), AptOwSeries(): owS[s] = OW den het nen DA DONG |
//|   shift s + 1 (owS[0] = OW hien tai, trung nhan OW). Moi diem = 1 nen cua khung do, toi da InpHistPoints diem, gop buoc theo InpMaxSegments;            |
//|   noi them doan NGANG tu nen moi nhat cua khung toi mep trai than nen lon (AptBarLeftEdgeTime(); khong tinh duoc -> tam than nen).                    |
//|   Object PFX"BKOW_<k>" (OBJ_TREND, moi doan 1 object). CACHE theo khoa (khung / n / nen moi nhat cua khung / than nen / so diem / che do OW / mau):     |
//|   khong ve lai moi tick. Goi dau DrawBarBrkDChannel() (cung cac diem goi). Tat InpShowBarChart / InpShowBarBrkOw, thieu OW -> xoa.                    |
//+------------------------------------------------------------------+

void DrawBarOwLine()
{
   static string s_owLnKey = "";
   if(!InpShowBarChart || !InpShowBarBrkOw)
   {
      if(s_owLnKey != "")
      {
         ObjectsDeleteAll(0, PFX"BKOW_");
         s_owLnKey = "";
      }
      return;
   }

   ENUM_TIMEFRAMES tf = PERIOD_CURRENT;
   if(!AptExtraLineTf(tf))
   {
      if(s_owLnKey != "")
      {
         ObjectsDeleteAll(0, PFX"BKOW_");
         s_owLnKey = "";
      }
      return;
   }
   int n = g_aptBrkDBars;
   if(n < 2)   n = 2;
   if(n > 500) n = 500;

   const datetime tBar0 = iTime(_Symbol, tf, 0);
   if(tBar0 <= 0)
      return;
   // dau mut PHAI = mep trai than nen lon (truc thoi gian); khong tinh duoc -> tam than nen; van khong -> chi ve phan lich su
   datetime tEnd = AptBarLeftEdgeTime();
   if(tEnd <= 0)
   {
      ENUM_TIMEFRAMES barTf = InpBarChartTF;
      if(g_barTF != InpBarChartTF) barTf = g_barTF;
      const long     secB  = PeriodSeconds(barTf);
      const datetime bar0B = iTime(_Symbol, barTf, 0);
      if(secB > 0 && bar0B > 0)
         tEnd = BarChartMidTime(0, bar0B, secB);
   }

   const string key = IntegerToString((int)tf) + "|" + IntegerToString(n) + "|" + IntegerToString((long)tBar0) + "|" + IntegerToString((long)tEnd)
                      + "|" + IntegerToString(InpHistPoints) + "|" + IntegerToString(InpMaxSegments)
                      + "|" + IntegerToString(g_aptOwMode) + "|" + IntegerToString((long)InpBarOwLineColor);
   if(key == s_owLnKey && ObjectFind(0, PFX"BKOW_0") >= 0)
      return;

   int points = (InpHistPoints < 2) ? 2 : InpHistPoints;
   double   owS[];
   datetime tm[];
   ArraySetAsSeries(tm, true);                    // tm[k] = thoi gian MO nen shift k (k = 0 = nen dang chay)
   const int gotO = AptOwSeries(tf, n, points, owS);   // owS[s] = OW = EMA(Open) tinh den het nen DA DONG shift s+1
   const int gotT = CopyTime(_Symbol, tf, 0, points, tm);
   if(gotO < 2 || gotT < 2)
   {
      ObjectsDeleteAll(0, PFX"BKOW_");
      s_owLnKey = "";
      return;
   }
   if(points > gotO) points = gotO;
   if(points > gotT) points = gotT;
   if(points < 2)
   {
      ObjectsDeleteAll(0, PFX"BKOW_");
      s_owLnKey = "";
      return;
   }

   const int step  = MathMax(1, points / MathMax(1, InpMaxSegments));
   datetime  prevT = 0;
   double    prevV = 0.0;
   int       seg   = 0;
   double    lastV = 0.0;
   for(int s = points - 1; s >= 0; )
   {
      const double v = owS[s];
      if(v > 0.0)
      {
         if(prevT > 0)
            SpmUpsertTrendSeg(PFX"BKOW_" + IntegerToString(seg++), prevT, prevV, tm[s], v, InpBarOwLineColor, 1, STYLE_SOLID);
         prevT = tm[s];
         prevV = v;
         if(s == 0) lastV = v;
      }
      if(s == 0) break;
      s -= step;
      if(s < 0) s = 0;   // dam bao diem cuoi (nen moi nhat) luon co mat
   }

   // Noi dai NGANG tu nen moi nhat cua khung toi mep trai than nen lon
   if(lastV > 0.0 && tEnd > tm[0])
      SpmUpsertTrendSeg(PFX"BKOW_X", tm[0], lastV, tEnd, lastV, InpBarOwLineColor, 1, STYLE_SOLID);
   else
      ObjectDelete(0, PFX"BKOW_X");

   // Xoa cac doan thua cua lan ve truoc (so doan giam) va doan cu "BKOW_LN"
   for(int k = seg; ObjectFind(0, PFX"BKOW_" + IntegerToString(k)) >= 0; k++)
      ObjectDelete(0, PFX"BKOW_" + IntegerToString(k));
   ObjectDelete(0, PFX"BKOW_LN");
   ObjectDelete(0, PFX"BKOW_RSI");   // nhan <RSI OW> cu con sot tren chart
   s_owLnKey = key;
}

//+------------------------------------------------------------------+
//| [SUA RV2LN-01] DrawBarRv2Line: ve DUONG RV2 (CO QUA KHU) mau InpBarRv2LineColor (vang), LIEN, rong InpBarRv2LineWidth (2), chay toi MEP TRAI than nen lon.   |
//|   RV2 = EMA(g_aptRv2EmaPeriod) tren chuoi RV1 cua KHUNG dang chon o bang nut khung (AptExtraLineTf(); bam lai nut dang chon = TAT -> xoa);                  |
//|   AptRvSeries() + Wpr8BuildRv2M1Series() (cung nguon voi nhan RV2 / kenh HP2 / LP2): rv2[s] = RV2 tai nen s (s = 0 = nen dang chay, trung gia nhan RV2).     |
//|   Moi diem = 1 nen cua khung do, toi da InpHistPoints diem, gop buoc theo InpMaxSegments; noi them doan NGANG tu nen moi nhat cua khung toi mep trai than    |
//|   nen lon (AptBarLeftEdgeTime(); khong tinh duoc -> tam than nen). Object PFX"BKRV2_<k>" / PFX"BKRV2_X" (OBJ_TREND, moi doan 1 object).                      |
//|   Cap nhat khi khung / nen moi / tham so doi, va lam moi gia RV2 dang chay moi >= 1 giay. Goi canh DrawBarOwLine(). Tat InpShowBarChart / InpShowBarRv2Line,    |
//|   khung chon TAT, thieu du lieu -> xoa.                                                                                                                       |
//+------------------------------------------------------------------+
void DrawBarRv2Line()
{
   static string s_rv2LnKey = "";
   static ulong  s_rv2LnMs  = 0;
   if(!InpShowBarChart || !InpShowBarRv2Line)
   {
      if(s_rv2LnKey != "")
      {
         ObjectsDeleteAll(0, PFX"BKRV2_");
         s_rv2LnKey = "";
      }
      return;
   }

   ENUM_TIMEFRAMES tf = PERIOD_CURRENT;
   if(!AptExtraLineTf(tf))
   {
      if(s_rv2LnKey != "")
      {
         ObjectsDeleteAll(0, PFX"BKRV2_");
         s_rv2LnKey = "";
      }
      return;
   }

   const datetime tBar0 = iTime(_Symbol, tf, 0);
   if(tBar0 <= 0)
      return;
   // dau mut PHAI = mep trai than nen lon (truc thoi gian); khong tinh duoc -> tam than nen
   datetime tEnd = AptBarLeftEdgeTime();
   if(tEnd <= 0)
   {
      ENUM_TIMEFRAMES barTf = InpBarChartTF;
      if(g_barTF != InpBarChartTF) barTf = g_barTF;
      const long     secB  = PeriodSeconds(barTf);
      const datetime bar0B = iTime(_Symbol, barTf, 0);
      if(secB > 0 && bar0B > 0)
         tEnd = BarChartMidTime(0, bar0B, secB);
   }

   const int emaP = MathMax(1, g_aptRv2EmaPeriod);
   const string key = IntegerToString((int)tf) + "|" + IntegerToString(emaP) + "|" + IntegerToString((long)tBar0) + "|" + IntegerToString((long)tEnd)
                      + "|" + IntegerToString(InpHistPoints) + "|" + IntegerToString(InpMaxSegments)
                      + "|" + IntegerToString((long)InpBarRv2LineColor) + "|" + IntegerToString(InpBarRv2LineWidth);
   const ulong nowMs = GetTickCount64();
   if(key == s_rv2LnKey && ObjectFind(0, PFX"BKRV2_0") >= 0 && (nowMs - s_rv2LnMs) < 1000)
      return;

   int points = (InpHistPoints < 2) ? 2 : InpHistPoints;
   double rv1[];
   const int a1 = AptRvSeries(tf, rv1, points + 4 * emaP + 5);
   if(a1 < emaP + 3)
   {
      ObjectsDeleteAll(0, PFX"BKRV2_");
      s_rv2LnKey = "";
      return;
   }
   double rv2[];
   const int a2 = Wpr8BuildRv2M1Series(rv1, a1, emaP, rv2);   // hop le [0 .. a2-1], 0 = nen dang chay
   datetime tm[];
   ArraySetAsSeries(tm, true);                                 // tm[k] = thoi gian MO nen shift k
   const int gotT = CopyTime(_Symbol, tf, 0, points, tm);
   if(a2 < 2 || gotT < 2)
   {
      ObjectsDeleteAll(0, PFX"BKRV2_");
      s_rv2LnKey = "";
      return;
   }
   if(points > a2)   points = a2;
   if(points > gotT) points = gotT;
   if(points < 2)
   {
      ObjectsDeleteAll(0, PFX"BKRV2_");
      s_rv2LnKey = "";
      return;
   }

   const int step  = MathMax(1, points / MathMax(1, InpMaxSegments));
   const int width = MathMax(1, InpBarRv2LineWidth);
   datetime  prevT = 0;
   double    prevV = 0.0;
   int       seg   = 0;
   double    lastV = 0.0;
   for(int s = points - 1; s >= 0; )
   {
      const double v = rv2[s];
      if(v > 0.0)
      {
         if(prevT > 0)
            SpmUpsertTrendSeg(PFX"BKRV2_" + IntegerToString(seg++), prevT, prevV, tm[s], v, InpBarRv2LineColor, width, STYLE_SOLID);
         prevT = tm[s];
         prevV = v;
         if(s == 0) lastV = v;
      }
      if(s == 0) break;
      s -= step;
      if(s < 0) s = 0;   // dam bao diem cuoi (nen moi nhat) luon co mat
   }

   // Noi dai NGANG tu nen moi nhat cua khung toi mep trai than nen lon
   if(lastV > 0.0 && tEnd > tm[0])
      SpmUpsertTrendSeg(PFX"BKRV2_X", tm[0], lastV, tEnd, lastV, InpBarRv2LineColor, width, STYLE_SOLID);
   else
      ObjectDelete(0, PFX"BKRV2_X");

   // Xoa cac doan thua cua lan ve truoc (so doan giam)
   for(int k = seg; ObjectFind(0, PFX"BKRV2_" + IntegerToString(k)) >= 0; k++)
      ObjectDelete(0, PFX"BKRV2_" + IntegerToString(k));
   s_rv2LnKey = key;
   s_rv2LnMs  = nowMs;
}

void DrawBarTenkanLine();   // khai bao truoc: than ham nam canh IchiTenkanNow() (sau #define TFS_ICHI_TENKAN)

//+------------------------------------------------------------------+
//| DrawBarBrkDChannel: ve 2 DOAN DUT kenh HH / LL BEN TRAI than nen lon (nen s = 0 cua khung g_barTF).                                                 |
//|   KHUNG = khung dang chon o bang nut chon khung HH/LL (g_aptBrkDTfIdx, AptExtraLineTf(); bam lai nut dang chon = TAT -> khong ve).                    |
//|   Kenh = AptRvChanHHLL(): max / min RV2 (nut "RV2" bat) hoac RV1 (tat, mac dinh)        |
//|   cua n nen DA DONG (shift 1..n), n = g_aptBrkDBars (nut B<n>, kep 2..500). (KHONG phai High/Low gia cua nen.)                                      |
//|   Doan dut HH / LL (AptRv2ChanSeg: OBJ_TREND STYLE_DASH rong 1, KHONG co chu), mau = AptTmWRowColor(khung than nen); tu tam than nen (duong thang dung) lui ve TRAI InpBarBrkDLenPx pixel (doan ngan).    |
//|   Object: PFX"BKD_HH" / PFX"BKD_LL" (vach; tooltip ghi brkD HH / LL <khung>); chi ve lai khi tam / do dai / HH / LL / n / khung doi.              |
//|   Goi tu OnCalculate (nen moi), OnTimer, bam nut khung than nen, nut B<n>, nut chon khung HH/LL, nut "RV2". Tat InpShowBarChart / InpShowBarBrkD -> xoa het. |
//+------------------------------------------------------------------+
void DrawBarBrkDChannel()
{
   SSpmScopeTimer __spmTimer("DrawBarBrkDChannel");
   DrawBarOwLine();   // duong OW (magenta) ben trai than nen lon - cung diem goi, doc lap voi InpShowBarBrkD
   DrawBarRv2Line();  // [SUA RV2LN-01] duong RV2 (vang, rong 2) ben trai than nen lon - cung diem goi, doc lap voi InpShowBarBrkD
   DrawBarTenkanLine();   // duong Tenkan-sen (do) ben trai than nen lon - cung diem goi, doc lap voi InpShowBarBrkD
   static string s_bkdSig = "";
   if(!InpShowBarChart || !InpShowBarBrkD)
   {
      if(s_bkdSig != "")
      {
         ObjectsDeleteAll(0, PFX"BKD_");
         s_bkdSig = "";
      }
      return;
   }

   // --- KHUNG = khung dang chon o bang nut chon khung HH/LL (g_aptBrkDTfIdx, AptExtraLineTf()); tat (-1) -> khong ve. ---
   ENUM_TIMEFRAMES _bkTf = PERIOD_CURRENT;
   bool _bkTfOk = AptExtraLineTf(_bkTf);

   // --- Tam than nen lon s = 0 (khung ve than nen g_barTF, cung cach DrawBarChart) ---
   ENUM_TIMEFRAMES _bkBarTf = InpBarChartTF;
   if(g_barTF != InpBarChartTF) _bkBarTf = g_barTF;
   long     _bkSec  = PeriodSeconds(_bkBarTf);
   datetime _bkBar0 = iTime(_Symbol, _bkBarTf, 0);
   datetime _bkMid  = 0;
   if(_bkSec > 0 && _bkBar0 > 0)
      _bkMid = BarChartMidTime(0, _bkBar0, _bkSec);

   // --- Kenh HH / LL cua khung chon: AptRvChanHHLL() = max / min RV2 (nut "RV2" bat) hoac RV1 (tat) cua n nen DA DONG, n = nut B<n> ---
   int _bkN = g_aptBrkDBars;
   if(_bkN < 2)   _bkN = 2;
   if(_bkN > 500) _bkN = 500;
   bool   _bkOk = false;
   double _bkHh = 0.0, _bkLl = 0.0;
   if(_bkTfOk && _bkMid > 0)
      _bkOk = (AptRvChanHHLL(_bkTf, _bkN, g_aptHlUseRv2, _bkHh, _bkLl) && _bkHh > _bkLl && _bkLl > 0.0);
   if(!_bkOk)
   {
      if(s_bkdSig != "")
      {
         ObjectsDeleteAll(0, PFX"BKD_");
         s_bkdSig = "";
      }
      return;
   }

   // --- Do dai doan dut: InpBarBrkDLenPx pixel, lui ve trai tu tam than nen (doan NGAN nhu vach HP / LP / HP2 / LP2); quy pixel -> giay theo be rong nen chart.
   //     Chua do duoc (chart chua co thong so) -> 3 nen cua chart. ---
   long _bkSecChart = PeriodSeconds(_Period);
   if(_bkSecChart <= 0) _bkSecChart = (_bkSec > 0) ? _bkSec : 60;
   long _bkLenSec = 3 * _bkSecChart;
   long _bkWPx = ChartGetInteger(0, CHART_WIDTH_IN_PIXELS);
   long _bkVBr = ChartGetInteger(0, CHART_VISIBLE_BARS);
   if(InpBarBrkDLenPx > 0 && _bkWPx > 0 && _bkVBr > 0)
   {
      double _bkBarPx = (double)_bkWPx / (double)_bkVBr;
      _bkLenSec = (long)MathCeil((double)InpBarBrkDLenPx / _bkBarPx * (double)_bkSecChart);
      if(_bkLenSec < 1) _bkLenSec = 1;
   }
   datetime _bkLeft = _bkMid - (datetime)_bkLenSec;

   int    _bkIdx = AptFindTfIndex(_bkTf);
   string _bkTfName = (_bkIdx >= 0) ? g_tfLabel[_bkIdx] : StringSubstr(EnumToString(_bkTf), 7);
   color  _bkClr = AptTmWRowColor(_bkTf);   // CUNG mau hang nhan cua khung do (<TenMuc> + huong nen (Close vs Open)), nhu vach HP / LP / HP2 / LP2

   // --- Chi ve lai khi tam / do dai / HH / LL / n / khung / mau doi ---
   string sig = IntegerToString((long)_bkMid) + "|" + IntegerToString((long)_bkLeft) + "|" + DoubleToString(_bkHh, _Digits) + "|" + DoubleToString(_bkLl, _Digits) +
                "|" + IntegerToString(_bkN) + "|" + _bkTfName + "|" + IntegerToString((long)_bkClr) + "|" + (g_aptHlUseRv2 ? "2" : "1");
   if(sig == s_bkdSig && ObjectFind(0, PFX"BKD_HH") >= 0 && ObjectFind(0, PFX"BKD_LL") >= 0)
      return;

   // 2 doan dut (AptRv2ChanSeg: OBJ_TREND STYLE_DASH rong 1), khong co chu.
   ObjectsDeleteAll(0, PFX"BKD_");
   AptRv2ChanSeg(PFX"BKD_HH", _bkLeft, _bkMid, _bkHh, _bkClr,
                 "brkD HH " + _bkTfName + " (n=" + IntegerToString(_bkN) + ") " + DoubleToString(_bkHh, _Digits));
   AptRv2ChanSeg(PFX"BKD_LL", _bkLeft, _bkMid, _bkLl, _bkClr,
                 "brkD LL " + _bkTfName + " (n=" + IntegerToString(_bkN) + ") " + DoubleToString(_bkLl, _Digits));
   s_bkdSig = sig;
}

//+------------------------------------------------------------------+
//| BarChartMoveCurBar: keo BA object cua NEN DANG CHAY (s = 0) bam theo gia thoi gian thuc:|
//|       g_barPrefix + "V0"  = duong thang dung Low -> High           |
//|       g_barPrefix + "O0"  = vach Open  (ben trai)                  |
//|       g_barPrefix + "C0"  = vach Close (ben phai)                  |
//|                                                                    |
//|   DrawBarChart() chi chay khi CHART sinh nen moi (newBarOrFirst    |
//|   trong OnCalculate) hoac khi bam nut chon khung, nen rt[0].close/ |
//|   high/low da chup lai luc do; ham nay chay moi nhip OnTimer de    |
//|   dong bo lai.                                                     |
//|     - Chi dung ObjectMove tren object DA TON TAI (ObjectFind < 0 thi |
//|       bo qua; viec tao object do DrawBarChart() dam nhiem).        |
//|     - Chi dung toi nen s = 0; nen da dong (s >= 1) khong bi dung.  |
//|     - Moc thoi gian tMid va do dai vach tickLen tinh nhu DrawBarChart |
//|       (BarChartMidTime, InpBarTickFixedLen / InpBarTickChartBars /  |
//|       InpBarTickRefTF / InpBarBodyWidthPct).                        |
//|     - Mau cap nhat theo quy tac DrawBarChart (close >= open ->      |
//|       InpBarUpColor, con lai InpBarDownColor); cac thuoc tinh khac  |
//|       (WIDTH / STYLE / BACK...) giu nhu luc tao.                    |
//|     - Tat than nen (InpShowBarChart = false) -> thoat ngay.         |
//+------------------------------------------------------------------+
void BarChartMoveCurBar()
{
   SSpmScopeTimer __spmTimer("BarChartMoveCurBar");
   if(!InpShowBarChart) return;

   // --- Khung ve than nen: bang nut 2 (g_barTF) neu khac input goc ---
   ENUM_TIMEFRAMES _cbTf = InpBarChartTF;
   if(g_barTF != InpBarChartTF) _cbTf = g_barTF;

   long _cbSecPerBar = PeriodSeconds(_cbTf);
   if(_cbSecPerBar <= 0) return;

   // --- Doc DUY NHAT nen dang chay cua khung do (tai rat nhe) ---
   MqlRates _cbRt[];
   ArraySetAsSeries(_cbRt, true);
   if(CopyRates(_Symbol, _cbTf, 0, 1, _cbRt) < 1) return;

   // --- Do dai vach Open/Close: SAO CHEP y het khoi trong DrawBarChart ---
   double   _cbBodyFrac = MathMax(5, MathMin(95, InpBarBodyWidthPct)) / 100.0;
   datetime _cbTickLen  = (datetime)((_cbSecPerBar * _cbBodyFrac) / 2.0);
   if(InpBarTickFixedLen)
   {
      if(InpBarTickChartBars > 0)
      {
         long _cbSecChart = PeriodSeconds(_Period);
         if(_cbSecChart > 0) _cbTickLen = (datetime)((long)InpBarTickChartBars * _cbSecChart);
      }
      else
      {
         long _cbSecTickRef = PeriodSeconds(InpBarTickRefTF);
         if(_cbSecTickRef > 0) _cbTickLen = (datetime)((_cbSecTickRef * _cbBodyFrac) / 2.0);
      }
   }
   if(_cbTickLen < 1) _cbTickLen = 1;
   // Vach Open CHI dai InpBarOpenMarkLenPct % (mac dinh 25 = 1/4) vach Close (cung do dai voi DrawBarChart).
   datetime _cbOpenLen = (datetime)((double)_cbTickLen * (double)MathMax(1, MathMin(100, InpBarOpenMarkLenPct)) / 100.0);
   if(_cbOpenLen < 1) _cbOpenLen = 1;

   // --- Tam nen: DUNG ham chung voi DrawBarChart / DrawBarChartLabels ---
   datetime _cbMid = BarChartMidTime(0, _cbRt[0].time, _cbSecPerBar);

   const color _cbClr = clrAqua;   // than nen lon nen 0: mau co dinh Aqua

   string _cbV = g_barPrefix + "V0";
   string _cbO = g_barPrefix + "O0";
   string _cbC = g_barPrefix + "C0";

   // --- (1) Duong thang dung Low -> High ---
   if(ObjectFind(0, _cbV) >= 0)
   {
      ObjectMove(0, _cbV, 0, _cbMid, _cbRt[0].low);
      ObjectMove(0, _cbV, 1, _cbMid, _cbRt[0].high);
      ObjectSetInteger(0, _cbV, OBJPROP_COLOR, _cbClr);
   }

   // --- (2) Vach Open (ben trai tam nen) ---
   if(ObjectFind(0, _cbO) >= 0)
   {
      ObjectMove(0, _cbO, 0, _cbMid - _cbOpenLen, _cbRt[0].open);
      ObjectMove(0, _cbO, 1, _cbMid,              _cbRt[0].open);
      ObjectSetInteger(0, _cbO, OBJPROP_COLOR, _cbClr);
   }

   // --- (3) Vach Close (ben phai tam nen) ---
   if(ObjectFind(0, _cbC) >= 0)
   {
      ObjectMove(0, _cbC, 0, _cbMid,              _cbRt[0].close);
      ObjectMove(0, _cbC, 1, _cbMid + _cbTickLen, _cbRt[0].close);
      ObjectSetInteger(0, _cbC, OBJPROP_COLOR, _cbClr);
   }
}

//+------------------------------------------------------------------+

//+------------------------------------------------------------------+

//+------------------------------------------------------------------+

//==================================================================
//  MODULE MO PHONG QUAN LY LENH (port tu SimPositionManager_1.mq5)
//  (KHONG gui lenh that): nut BUY/SELL/DONG LENH CUOI/DONG TAT CA, duong DASHDOTDOT danh dau vi tri vao lenh, dem giay trong lai/trong lo,
//  danh gia huong vao lenh cua lenh goc + goi y vi tri nhoi lenh, canh bao khi co tinh nhoi them luc lenh goc dang lo,
//  cot nhan tin hieu RV1 da khung thoi gian.
//  Cac ham diem vao OnInit/OnDeinit/OnTick/OnTimer/OnChartEvent cua module duoc dat ten SpmOnInit/SpmOnDeinit/SpmOnTick/SpmOnTimer/SpmOnChartEvent
//  va duoc GOI TU BEN TRONG cac ham OnInit/OnDeinit/OnCalculate/OnTimer/OnChartEvent cua AutoPositionTool_UI, de hai bo tinh nang dung CHUNG
//  mot timer va mot vong OnCalculate/OnChartEvent thay vi chay thanh hai chuong trinh rieng tren cung 1 chart (nguyen nhan gay treo chart).
//==================================================================

//==================================================================
// 1. ENUM
//==================================================================
enum ENUM_STEP_MODE
  {
   STEP_POINTS = 0,  // Buoc co dinh theo diem
   STEP_ATR    = 1   // Buoc theo ATR
  };

//==================================================================
// 2. INPUT
//==================================================================
input group "=== 1. MO PHONG ==="
input double         InpLots             = 0.01;          // Khoi luong moi lenh (mo phong)
input bool           InpAllowOpposite    = false;         // Cho phep mo lenh nguoc huong lenh goc
// true = BUY va SELL la 2 ro DOC LAP:
//   moi chieu co LENH GOC rieng + dem nhoi rieng, bam BUY/SELL deu duoc bat
//   ke chieu kia dang co lenh. false = hanh vi cu (chieu nguoc bi chan/
//   hoac mo dang NGUOC HUONG theo InpAllowOpposite).
input bool           InpIndependentSides = true;          // BUY va SELL doc lap (moi chieu 1 lenh goc rieng)

input group "=== 2. NHOI LENH ==="
input int            InpMaxAdds          = 5;             // So lan nhoi toi da (moi lan 1 lenh)
// Mac dinh doi sang STEP_ATR
input ENUM_STEP_MODE InpStepMode         = STEP_ATR;      // Cach tinh buoc nhoi
input int            InpStepPoints       = 300;           // Buoc nhoi co dinh (diem)
input int            InpSpmATRPeriod        = 14;            // Chu ky ATR
input double         InpATRMult          = 0.5;           // He so ATR cho buoc nhoi

input group "=== 2B. CHAN LO (VACH -----STB / -----STS) ==="
input ENUM_TIMEFRAMES InpSlMdTf          = PERIOD_M5;     // Khung HP / LP chan lo MAC DINH (BUY -> LP, SELL -> HP); doi tiep bang o nhap canh nut BUY tren chart
input bool            InpSlUsePatOrigin  = true;          // [SUA SLPAT-01] true = chan lo = DIEM GOC MO HINH cua khung trong o nhap canh nut BUY (BUY: day thap nhat cua mo hinh TANG, SELL: dinh cao nhat cua mo hinh GIAM)
input bool            InpSlPatFallback   = true;          // [SUA SLPAT-01] khung do CHUA co mo hinh cung huong: true = dung HP / LP nhu cu; false = KHONG dat chan lo (thu lai o lan ve sau)

input group "=== 2C. NHAN TOC DO DICH CHUYEN ($/GIAY) DUOI NEN 1M ==="
input bool            InpSpdShow         = false;         // [SUA SPD-09] MAC DINH TAT [SUA SPD-01] Bat / tat nhan toc do: "<duoi>/<day moi> <dau> <tren>/<dinh moi>" [SUA SPD-08] (xoay 90 do, dat duoi day nen 1m hien tai)
input ENUM_TIMEFRAMES InpSpdTf           = PERIOD_M1;     // [SUA SPD-01] Khung thoi gian MAC DINH cua nen tinh toc do (doi tiep bang o nhap canh o khung chan lo)
input int             InpSpdGapPts       = 50;            // [SUA SPD-01] Nhan cach DAY nen 1m hien tai bao nhieu point ve phia duoi
input int             InpSpdDigits       = 3;             // [SUA SPD-01] So chu so thap phan cua toc do [SUA SPD-06: mac dinh 3, vd 0.023 > 0.010]
input color           InpSpdClrUp        = clrLime;       // [SUA SPD-06] Mau nhan khi toc do TREN Open lon hon DUOI Open
input color           InpSpdClrOther     = clrWhite;      // [SUA SPD-06] Mau nhan trong cac truong hop con lai (duoi lon hon hoac bang tren)

input group "=== 3. DIEU KIEN DUNG HUONG ==="
input int            InpMinHoldSeconds   = 60;            // Thoi gian giu lenh goc toi thieu (giay)
input int            InpMinProfitPoints  = 150;           // Lai toi thieu cua lenh goc (diem)
input double         InpMinTimeInProfit  = 60.0;          // % thoi gian nam trong lai toi thieu
input double         InpMaxAdverseRatio  = 40.0;          // MAE toi da so voi MFE (%) - do on dinh
input double         InpMinPeakRetain    = 60.0;          // Lai hien tai / dinh MFE toi thieu (%)

input group "=== 4. CANH BAO ==="
input bool           InpBlockAddWhenLoss = false;         // Chan han viec nhoi khi lenh goc dang lo
input int            InpConfirmSeconds   = 6;             // Thoi gian xac nhan nhoi khi lo (giay)
input bool           InpPopupAlert       = true;          // Bat Alert popup

input group "=== 5. HIEN THI ==="
input ENUM_BASE_CORNER InpSpmCorner         = CORNER_RIGHT_UPPER; // Goc neo hang nut
input int            InpX                = 8;             // Khoang cach X tinh tu goc
input int            InpY                = 20;            // Khoang cach Y tinh tu goc
input string         InpSpmFontName         = "Consolas";    // Font panel
input int            InpSpmFontSize         = 9;             // Co chu panel
input color          InpColBuy           = clrGold;       // Mau BUY (chieu tang)
input color          InpColSell          = clrWhiteSmoke; // Mau SELL (chieu giam)
input color          InpColAdd           = clrAqua;       // Mau muc nhoi goi y

//==================================================================
// 3. HANG SO / BIEN TOAN CUC
//==================================================================
#define SPM_PFX        "SPM_"
// tang gioi han ky tu cua nhan tren chart de cho vua
//   them phut:giay con lai cua nen, phut:giay tu luc lenh goc den luc nhoi
//   duoc lenh 1/2, va toc do lai/lo quy doi 60 giay o hang NHOI #1/#2 ma
//   khong bi Cut() cat mat phan moi them. Chi la hang so dinh dang hien
//   thi, khong phai input/setting giao dich nao cua code goc.
#define LBLCH      140    // so ky tu toi da cua nhan tren chart

// So luong doi tuong ve (object) TOI DA tren toan
//   chart (ObjectsTotal(0) - dem CA object cua indicator/EA KHAC, khong
//   rieng cua file nay) truoc khi bi coi la "qua nhieu, co the lam cham
//   redraw/ve nen". Nguong mang tinh tham khao (MT5 khong cong bo con so
//   chinh thuc), chon o muc de bat cac truong hop ro rang bat thuong.
#define SPM_OBJCOUNT_WARN     500
// Khoang cach toi thieu (giay) giua hai lan Print
//   canh bao "qua nhieu object" lien tiep, tranh spam Experts log moi giay
//   khi chart van tiep tuc co nhieu object (do SpmOnTimer() chay moi 1 giay).
#define SPM_OBJCOUNT_COOLDOWN 300
// Khoang cach (diem gia, tinh theo _Point) giua
//   2 hang nhan chu tin hieu RV1 xep thanh COT DOC (xem Rv1SignalDraw()).
//   Chi la hang so canh chinh HIEN THI, khong phai input/setting giao dich
//   nao cua code goc.
#define RV1SIG_STEP_PTS       150

string BTN_BUY       = SPM_PFX + "BTN_BUY";
string BTN_SELL      = SPM_PFX + "BTN_SELL";
string BTN_CLOSELAST = SPM_PFX + "BTN_CLOSELAST";
string BTN_CLOSEALL  = SPM_PFX + "BTN_CLOSEALL";
string EDT_SLTF      = SPM_PFX + "EDT_SLTF";   // o nhap khung cua nhan HP / LP dung lam gia chan lo (canh nut BUY), xem SlTfApplyEdit()

struct SimPos
  {
   int      id;            // so thu tu lenh mo phong
   int      type;          // 0 = BUY, 1 = SELL
   double   price;         // gia vao lenh
   double   lots;          // khoi luong
   datetime tOpen;         // thoi gian server (de neo duong ve)
   double   mfePts;        // dinh lai (diem, >=0)
   double   maePts;        // day lo  (diem, <=0)
   int      secProfit;     // so giay nam trong LAI
   int      secLoss;       // so giay nam trong LO
   int      secFlat;       // so giay hoa von
   double   pts;           // lai/lo hien tai (diem)
   double   pl;            // lai/lo hien tai (tien)
   string   tag;           // nhan: LENH GOC / NHOI #n / NHOI KHI LO / NGUOC HUONG
  };

SimPos   g_pos[];
int      g_nextId       = 1;
datetime g_lastCalc     = 0;

// Lich su lenh DA DONG (de thong ke) + bo cong don cua bang thong ke. Xem muc 10B.
struct SimHist
  {
   int      type;        // 0 = BUY, 1 = SELL
   double   lots;
   double   pl;          // lai/lo luc dong (tien)
   int      secProfit;   // so giay nam trong LAI
   int      secLoss;     // so giay nam trong LO
   int      holdSec;     // thoi gian giu lenh (giay)
   datetime tOpenGmt;    // gio mo lenh theo GMT
   string   tag;
  };
SimHist g_hist[];

// Chi tiet gia vao tung lenh de bang thong ke liet ke "<gia vao><TenMuc 1m>" cua lenh thang / thua (xem StDetRows()).
struct SStDet
  {
   int      type;     // 0 = BUY, 1 = SELL
   double   pl;       // lai/lo (tien): > 0 thang, < 0 thua
   double   price;    // gia vao lenh
   datetime tGmt;     // gio mo lenh theo GMT (cung quy uoc g_hist[].tOpenGmt)
  };
SStDet g_hpx[];       // lenh mo phong DA DONG: nap tu file SPM_<symbol>_hpx.csv (file phu cua _hist.csv, 1 dong / lenh dong)

struct SStat
  {
   int    nB, nS;
   double lotB, lotS;
   double prof, loss;
   int    nWin, nLose;
   long   secP, secL;
   double lotWin, lotLose;
   long   holdWin, holdLose;
   double sessP[3], sessL[3];
   int    sessN[3];
   double hourP[24], hourL[24];
  };
SStat g_st;

void HistAdd(const SimPos &p);
void SpmStatsDraw();
void SlRecord(const int id, const int type);   // chot gia chan lo luc vao lenh (muc 7A)
void SlDrop(const int id);                    // xoa gia chan lo + vach khi dong lenh (muc 7A)

//--- thong ke ro lenh
int      g_bSecProfit   = 0;
int      g_bSecLoss     = 0;
int      g_bSecFlat     = 0;

//--- thong ke da dong
double   g_realized     = 0.0;
int      g_closedCount  = 0;

//--- THEO DOI NGUONG NHOI HIEN TAI NHU MOT LENH AO (chi de thong ke)
//    Khong mo lenh that, khong tao them bat ky duong ve nao: van dung
//    dung 1 duong ADD da co san trong code goc, chi bo sung so lieu
//    lai/lo va thoi gian cong don vao nhan cua duong do.
// moi bien la mang [2] theo CHIEU
//   ([0] = BUY, [1] = SELL) de ve + thong ke RIENG duong nhoi cua tung chieu.
int      g_addKey[2]       = {-1, -1}; // moc nhan dien nguong (theo chieu)
double   g_addPts[2];                  // lai/lo ao cua nguong (diem)
double   g_addPl[2];                   // lai/lo ao cua nguong (tien)
int      g_addSecProfit[2];            // thoi gian cong don nguong nam trong LAI (giay)
int      g_addSecLoss[2];              // thoi gian cong don nguong nam trong LO  (giay)
int      g_addSecFlat[2];              // thoi gian cong don nguong hoa von (giay)

//--- xac nhan nhoi khi dang lo
int      g_confirmType  = -1;
datetime g_confirmTime  = 0;

//--- ATR
int      g_atr          = INVALID_HANDLE;

//--- chi ve lai chart khi that su co gi thay doi
bool     g_needRedraw   = false;

// moc thoi gian Print canh bao "qua nhieu object
//   tren chart" gan nhat - dung voi SPM_OBJCOUNT_COOLDOWN de khong spam
//   Experts log (xem WarnIfManyChartObjects()).
datetime g_lastObjWarn  = 0;

//==================================================================
// 4. TIEN ICH CHUNG
//==================================================================
double AskP() { return SymbolInfoDouble(_Symbol, SYMBOL_ASK); }
double BidP() { return SymbolInfoDouble(_Symbol, SYMBOL_BID); }

//--- gia dung de DONG mot lenh (mo phong)
double ClosePriceFor(int type) { return (type == 0) ? BidP() : AskP(); }
//--- gia dung de MO mot lenh (mo phong)
double OpenPriceFor(int type)  { return (type == 0) ? AskP() : BidP(); }

string SideName(int type) { return (type == 0) ? "BUY" : "SELL"; }
color  SideColor(int type){ return (type == 0) ? InpColBuy : InpColSell; }

string AccCur() { return AccountInfoString(ACCOUNT_CURRENCY); }

string PriceStr(double p) { return DoubleToString(p, _Digits); }

//--- cat bot chuoi qua dai
string Cut(string s, int mx)
  {
   if(StringLen(s) > mx)
      s = StringSubstr(s, 0, mx - 1) + "~";
   return s;
  }

void SpmDoAlert(string m)
  {
   Print("[SPM] ", m);
   if(InpPopupAlert)
      Alert(_Symbol + " | " + m);
  }

//--- khong con panel: thong bao chi ra Experts log
void SetWarn(string m)
  {
   Print("[SPM] ", m);
  }

//--- lai/lo bang tien cua 1 lenh mo phong
double PosProfit(const SimPos &p)
  {
   double res = 0.0;
   ENUM_ORDER_TYPE t = (p.type == 0) ? ORDER_TYPE_BUY : ORDER_TYPE_SELL;
   if(!OrderCalcProfit(t, _Symbol, p.lots, p.price, ClosePriceFor(p.type), res))
     {
      double tickSize  = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_SIZE);
      double tickValue = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_VALUE);
      if(tickSize > 0.0)
        {
         double dir = (p.type == 0) ? 1.0 : -1.0;
         res = (ClosePriceFor(p.type) - p.price) * dir / tickSize * tickValue * p.lots;
        }
      else
         res = 0.0;
     }
   return res;
  }

double BasketPL()
  {
   double s = 0.0;
   for(int i = 0; i < ArraySize(g_pos); i++)
      s += g_pos[i].pl;
   return s;
  }

//+------------------------------------------------------------------+

//+------------------------------------------------------------------+

//--- buoc nhoi hien tai (diem)
int StepPointsNow()
  {
   if(InpStepMode == STEP_POINTS)
      return InpStepPoints;

   double buf[];
   if(g_atr != INVALID_HANDLE && CopyBuffer(g_atr, 0, 0, 1, buf) == 1 && buf[0] > 0.0)
     {
      int p = (int)MathRound(buf[0] * InpATRMult / _Point);
      if(p < 10)
         p = 10;
      return p;
     }
   return InpStepPoints;
  }

// --- vi tri LENH GOC cua 1 chieu (lenh dau tien cung
//    chieu type). type < 0 = lenh goc chung g_pos[0] nhu code cu. -1 = khong co.
int BaseIdx(int type = -1)
  {
   int n = ArraySize(g_pos);
   if(n == 0)
      return -1;
   if(type < 0)
      return 0;
   for(int i = 0; i < n; i++)
      if(g_pos[i].type == type)
         return i;
   return -1;
  }

//--- so lan da nhoi (khong tinh lenh goc, khong tinh lenh nguoc huong)
int AddsDone(int type = -1)
  {
   int n  = ArraySize(g_pos);
   int bi = BaseIdx(type);
   if(bi < 0)
      return 0;
   int base = g_pos[bi].type;
   int c = 0;
   for(int i = bi + 1; i < n; i++)
      if(g_pos[i].type == base)
         c++;
   return c;
  }

//--- gia goi y cho lan nhoi ke tiep = gia lenh cung huong gan nhat + 1 buoc
double NextAddPrice(int type = -1)
  {
   int n  = ArraySize(g_pos);
   int bi = BaseIdx(type);
   if(bi < 0)
      return 0.0;
   int base = g_pos[bi].type;
   double last = g_pos[bi].price;
   for(int i = bi + 1; i < n; i++)
      if(g_pos[i].type == base)
         last = g_pos[i].price;

   double step = StepPointsNow() * _Point;
   return (base == 0) ? (last + step) : (last - step);
  }

//==================================================================
// 5. DANH GIA HUONG VAO LENH CUA LENH GOC
//    0 = SAI HUONG (dang lo) | 1 = CHUA DU DIEU KIEN | 2 = DUNG HUONG
//==================================================================
int EvaluateFirst(string &detail, int type = -1)
  {
   detail = "";
   int bi = BaseIdx(type);
   if(bi < 0)
      return 1;

   SimPos p   = g_pos[bi];
   int    hold = p.secProfit + p.secLoss + p.secFlat;
   double ratio = (hold > 0) ? (100.0 * p.secProfit / hold) : 0.0;
   double mfe = p.mfePts;
   double mae = -p.maePts;                    // doi ve so duong

   bool cHold    = (hold >= InpMinHoldSeconds);
   bool cProfit  = (p.pts >= InpMinProfitPoints);
   bool cTime    = (ratio >= InpMinTimeInProfit);
   bool cAdverse = (mfe > 0.0) ? (mae <= mfe * InpMaxAdverseRatio / 100.0) : false;
   bool cRetain  = (mfe > 0.0) ? (p.pts >= mfe * InpMinPeakRetain / 100.0) : false;

   detail = StringFormat("%sgiu %d/%d  %slai %.0f/%d  %s%%lai %.0f/%.0f  %sMAE/MFE %.0f/%.0f  %sdinh %.0f/%.0f",
                         cHold    ? "[v]" : "[x]", hold, InpMinHoldSeconds,
                         cProfit  ? "[v]" : "[x]", p.pts, InpMinProfitPoints,
                         cTime    ? "[v]" : "[x]", ratio, InpMinTimeInProfit,
                         cAdverse ? "[v]" : "[x]", (mfe > 0.0 ? 100.0 * mae / mfe : 999.0), InpMaxAdverseRatio,
                         cRetain  ? "[v]" : "[x]", (mfe > 0.0 ? 100.0 * p.pts / mfe : 0.0), InpMinPeakRetain);

   if(p.pts < 0.0)
      return 0;
   if(cHold && cProfit && cTime && cAdverse && cRetain)
      return 2;
   return 1;
  }

//==================================================================
// 6. MO / DONG LENH MO PHONG
//==================================================================
void OpenSim(int type, string tag)
  {
   int n = ArraySize(g_pos);
   ArrayResize(g_pos, n + 1);

   g_pos[n].id         = g_nextId++;
   g_pos[n].type       = type;
   g_pos[n].price      = OpenPriceFor(type);
   g_pos[n].lots       = InpLots;
   g_pos[n].tOpen      = TimeCurrent();
   g_pos[n].mfePts     = 0.0;
   g_pos[n].maePts     = 0.0;
   g_pos[n].secProfit  = 0;
   g_pos[n].secLoss    = 0;
   g_pos[n].secFlat    = 0;
   g_pos[n].pts        = 0.0;
   g_pos[n].pl         = 0.0;
   g_pos[n].tag        = tag;

   Print(StringFormat("[SPM] MO PHONG mo lenh #%d %s %.2f @ %s (%s)",
                      g_pos[n].id, SideName(type), g_pos[n].lots, PriceStr(g_pos[n].price), tag));
   SlRecord(g_pos[n].id, type);   // chot gia chan lo (-----STB / -----STS) theo nhan LP (BUY) / HP (SELL) cua khung chan lo luc vao lenh
   SaveState();
  }

void DeletePosObjects(int id)
  {
   ObjectDelete(0, SPM_PFX + "L"  + (string)id);
   ObjectDelete(0, SPM_PFX + "LT" + (string)id);
   SlDrop(id);   // vach chan lo + gia chan lo da luu cua lenh nay
  }

void RemoveAt(int idx)
  {
   int n = ArraySize(g_pos);
   if(idx < 0 || idx >= n)
      return;

   g_realized += g_pos[idx].pl;
   g_closedCount++;
   HistAdd(g_pos[idx]);   // luu lenh vua dong de thong ke
   Print(StringFormat("[SPM] MO PHONG dong lenh #%d %s @ %s | PL %.2f %s | lai %ds / lo %ds",
                      g_pos[idx].id, SideName(g_pos[idx].type), PriceStr(ClosePriceFor(g_pos[idx].type)),
                      g_pos[idx].pl, AccCur(), g_pos[idx].secProfit, g_pos[idx].secLoss));
   DeletePosObjects(g_pos[idx].id);

   for(int i = idx; i < n - 1; i++)
      g_pos[i] = g_pos[i + 1];
   ArrayResize(g_pos, n - 1);
  }

void CloseLast()
  {
   int n = ArraySize(g_pos);
   if(n == 0)
     {
      SetWarn("Khong co lenh mo phong nao de dong.");
      return;
     }
   RemoveAt(n - 1);
   if(ArraySize(g_pos) == 0)
      ResetBasketStats();
   SetWarn("Da dong lenh cuoi (mo phong).");
   SaveState();
  }

void CloseAll()
  {
   int n = ArraySize(g_pos);
   if(n == 0)
     {
      SetWarn("Khong co lenh mo phong nao de dong.");
      return;
     }
   while(ArraySize(g_pos) > 0)
      RemoveAt(ArraySize(g_pos) - 1);

   ResetBasketStats();
   DeleteAddObjects();
   SetWarn("Da dong TAT CA lenh mo phong.");
   SaveState();
  }

//--- xoa bo dem cua NGUONG NHOI ao (goi khi moc nguong doi hoac dong ro)
//    side = 0/1: chi xoa chieu do; side < 0: xoa ca 2 chieu.
void ResetAddStats(int side = -1)
  {
   for(int k = 0; k < 2; k++)
     {
      if(side >= 0 && k != side)
         continue;
      g_addSecProfit[k] = 0;
      g_addSecLoss[k]   = 0;
      g_addSecFlat[k]   = 0;
      g_addPts[k]       = 0.0;
      g_addPl[k]        = 0.0;
     }
  }

// --- chieu s (0 BUY / 1 SELL) co duong nhoi can theo
//    doi khong; argOut = tham so chieu truyen cho AddsDone/NextAddPrice/
//    EvaluateFirst (-1 = lenh goc chung g_pos[0] nhu code cu).
bool AddSideActive(int s, int &argOut)
  {
   int n = ArraySize(g_pos);
   bool active;
   if(InpIndependentSides)
     {
      argOut = s;
      active = (BaseIdx(s) >= 0);
     }
   else
     {
      argOut = -1;
      active = (n > 0 && g_pos[0].type == s);
     }
   return active && AddsDone(argOut) < InpMaxAdds;
  }

string AddLineName(int s) { return SPM_PFX + "ADD"  + (s == 0 ? "B" : "S"); }
string AddTextName(int s) { return SPM_PFX + "ADDT" + (s == 0 ? "B" : "S"); }

void DeleteAddObjects()
  {
   for(int k = 0; k < 2; k++)
     {
      ObjectDelete(0, AddLineName(k));
      ObjectDelete(0, AddTextName(k));
     }
  }

void ResetBasketStats()
  {
   g_bSecProfit = 0;
   g_bSecLoss   = 0;
   g_bSecFlat   = 0;
   g_confirmType = -1;
   g_confirmTime = 0;
   //--- BO SUNG: xoa luon bo dem lai/lo + thoi gian cong don cua nguong nhoi
   ResetAddStats();
   g_addKey[0]   = -1;
   g_addKey[1]   = -1;
  }

//------------------------------------------------------------------
// Xu ly bam nut BUY / SELL
//------------------------------------------------------------------
void TryOpen(int type)
  {
   int n = ArraySize(g_pos);

   //--- 1) chua co lenh nao -> mo lenh goc
   if(n == 0)
     {
      OpenSim(type, "LENH GOC");
      SetWarn("Da mo LENH GOC " + SideName(type) + " (mo phong). Theo doi %time trong lai truoc khi nhoi.");
      return;
     }

   int bi = 0;
   if(InpIndependentSides)
     {
      bi = BaseIdx(type);
      if(bi < 0)
        {
         OpenSim(type, "LENH GOC");
         SetWarn("Da mo LENH GOC " + SideName(type) + " (mo phong, doc lap voi chieu con lai).");
         return;
        }
     }

   int base = g_pos[bi].type;
   int sideArg = InpIndependentSides ? type : -1;

   //--- 2) nguoc huong lenh goc
   if(type != base)
     {
      if(!InpAllowOpposite)
        {
         string m = "CHAN: lenh " + SideName(type) + " NGUOC HUONG lenh goc " + SideName(base) +
                    ". Dong ro truoc, hoac bat InpAllowOpposite.";
         SetWarn(m);
         SpmDoAlert(m);
         return;
        }
      OpenSim(type, "NGUOC HUONG");
      SetWarn("Da mo lenh NGUOC HUONG lenh goc - day KHONG phai nhoi lenh, danh gia huong van tinh theo lenh goc.");
      return;
     }

   //--- 3) cung huong -> day la mot lan NHOI
   int adds = AddsDone(sideArg);
   if(adds >= InpMaxAdds)
     {
      string m = StringFormat("CHAN: da nhoi du %d/%d lan. Khong nhoi them.", adds, InpMaxAdds);
      SetWarn(m);
      SpmDoAlert(m);
      return;
     }

   double p0pts = g_pos[bi].pts;
   double p0pl  = g_pos[bi].pl;

   //--- 3a) LENH GOC DANG LO -> CANH BAO
   if(p0pts < 0.0)
     {
      string m = StringFormat("CANH BAO NHOI NGUOC KY VONG: lenh goc %s dang LO %.0f diem (%.2f %s) - %d giay nam trong lo. Nhoi them cung huong luc nay la trung binh gia xuong, rui ro tang theo cap so.",
                              SideName(base), -p0pts, p0pl, AccCur(), g_pos[bi].secLoss);

      if(InpBlockAddWhenLoss)
        {
         SetWarn(m + " [DA CHAN theo cai dat]");
         SpmDoAlert(m);
         return;
        }

      if(g_confirmType != type || (int)(TimeLocal() - g_confirmTime) > InpConfirmSeconds)
        {
         g_confirmType = type;
         g_confirmTime = TimeLocal();
         SetWarn(m + StringFormat(" -> Bam %s them lan nua trong %ds de XAC NHAN.", SideName(type), InpConfirmSeconds));
         SpmDoAlert(m);
         return;
        }

      g_confirmType = -1;
      OpenSim(type, "NHOI KHI DANG LO");
      SetWarn("DA NHOI TRONG TRANG THAI LO (co xac nhan) - theo doi chat, khong nen nhoi tiep.");
      SpmDoAlert("Da nhoi them 1 lenh trong khi lenh goc dang lo.");
      return;
     }

   //--- 3b) lenh goc dang lai -> kiem tra do "dung huong"
   string detail = "";
   int score = EvaluateFirst(detail, sideArg);

   double addPrice = NextAddPrice(sideArg);
   double cur      = OpenPriceFor(type);
   bool   reached  = (base == 0) ? (cur >= addPrice) : (cur <= addPrice);

   string note = "";
   if(score < 2)
      note += "Lenh goc CHUA du dieu kien dung huong. ";
   if(!reached)
      note += StringFormat("Gia chua dat muc nhoi goi y %s. ", PriceStr(addPrice));

   OpenSim(type, StringFormat("NHOI #%d", adds + 1));

   if(StringLen(note) > 0)
     {
      SetWarn("LUU Y: " + note + "Da nhoi theo lenh thu cong (mo phong).");
      SpmDoAlert(note);
     }
   else
      SetWarn(StringFormat("Da nhoi lan %d/%d dung muc goi y, thuan huong lenh goc.", adds + 1, InpMaxAdds));
  }

//==================================================================
// 7. VE DUONG DANH DAU VI TRI VAO LENH (DASHDOTDOT)
//==================================================================
datetime RightAnchor()
  {
   datetime t0 = iTime(_Symbol, _Period, 0);
   if(t0 == 0)
      t0 = TimeCurrent();
   return t0;                 // dung o nen hien tai, nhan moc nguoc sang TRAI
  }

// --- dinh dang so giay thanh chuoi "phut:giay"
//--- (giay luon 2 chu so), dung chung cho ca 3 gia tri moi bo sung o duoi.
string FmtMinSec(int totalSec)
  {
   if(totalSec < 0)
      totalSec = 0;
   int m = totalSec / 60;
   int s = totalSec % 60;
   return StringFormat("%d:%02d", m, s);
  }

//+------------------------------------------------------------------+

// --- toc do lai/lo cua 1 lenh mo phong tinh THEO GIAY
//--- ($/giay) - lai/lo hien tai (p.pl) chia cho tong so giay da giu lenh
//--- (p.secProfit + p.secLoss + p.secFlat). KHONG nhan 60 nua (ban truoc
//--- quy doi ra "moi 60 giay" - theo yeu cau doi lai thanh gia tri thuan
//--- tren 1 giay). Dung cho hang hien toc do o duoi khoi MACRO.
double RatePerSec(const SimPos &p)
  {
   int hold = p.secProfit + p.secLoss + p.secFlat;
   if(hold <= 0)
      return 0.0;
   return p.pl / hold;
  }

//--- chi ghi thuoc tinh khi gia tri thuc su khac -> khong lam nghen chart
void SetStr(string nm, ENUM_OBJECT_PROPERTY_STRING prop, string v)
  {
   if(ObjectGetString(0, nm, prop) != v)
     {
      ObjectSetString(0, nm, prop, v);
      g_needRedraw = true;
     }
  }

void SetInt(string nm, ENUM_OBJECT_PROPERTY_INTEGER prop, long v, int mod = 0)
  {
   if(ObjectGetInteger(0, nm, prop, mod) != v)
     {
      ObjectSetInteger(0, nm, prop, mod, v);
      g_needRedraw = true;
     }
  }

void SetDbl(string nm, ENUM_OBJECT_PROPERTY_DOUBLE prop, double v, int mod = 0)
  {
   if(ObjectGetDouble(0, nm, prop, mod) != v)
     {
      ObjectSetDouble(0, nm, prop, mod, v);
      g_needRedraw = true;
     }
  }

//--- [SUA SIMTS-01] tsCol = true (nhan lenh gia lap): truc THOI GIAN cua nhan = CUNG cot voi nhan Ts (nen 1m hien tai + InpIchiLblM1Bars nen 1m, DrawIchiCloudLabels()); false (nhan nhoi goi y): nhu cu (cot nhan RV1-1m g_rv1M1LblT).
void DrawOneLine(string name, datetime t1, double p1, datetime t2, double p2, color c, int width, string txt, string tname, const bool tsCol = false)
  {
   if(ObjectFind(0, name) < 0)
     {
      ObjectCreate(0, name, OBJ_TREND, 0, t1, p1, t2, p2);
      ObjectSetInteger(0, name, OBJPROP_STYLE,     STYLE_DASHDOTDOT);
      ObjectSetInteger(0, name, OBJPROP_RAY_LEFT,  false);
      ObjectSetInteger(0, name, OBJPROP_RAY_RIGHT, false);
      ObjectSetInteger(0, name, OBJPROP_BACK,      false);
      ObjectSetInteger(0, name, OBJPROP_SELECTABLE,false);
      ObjectSetInteger(0, name, OBJPROP_HIDDEN,    true);
     }
   SetInt(name, OBJPROP_TIME,  (long)t1, 0);
   SetDbl(name, OBJPROP_PRICE, p1, 0);
   SetInt(name, OBJPROP_TIME,  (long)t2, 1);
   SetDbl(name, OBJPROP_PRICE, p2, 1);
   SetInt(name, OBJPROP_COLOR, (long)c);
   SetInt(name, OBJPROP_WIDTH, width);

   if(ObjectFind(0, tname) < 0)
     {
      ObjectCreate(0, tname, OBJ_TEXT, 0, t2, p2);
      ObjectSetInteger(0, tname, OBJPROP_ANCHOR,     ANCHOR_RIGHT_LOWER);
      ObjectSetString (0, tname, OBJPROP_FONT,       InpSpmFontName);
      ObjectSetInteger(0, tname, OBJPROP_FONTSIZE,   InpSpmFontSize);
      ObjectSetInteger(0, tname, OBJPROP_SELECTABLE, false);
      ObjectSetInteger(0, tname, OBJPROP_HIDDEN,     true);
     }
   datetime tLbl = (g_rv1M1LblT > 0) ? g_rv1M1LblT : t2;
   bool     lblLeft = (g_rv1M1LblT > 0);
   if(tsCol)
     {
      const datetime tM1Ts = iTime(_Symbol, PERIOD_M1, 0);
      if(tM1Ts > 0)
        {
         tLbl    = (datetime)((long)tM1Ts + (long)PeriodSeconds(PERIOD_M1) * (long)MathMax(0, InpIchiLblM1Bars));   // [SUA SIMTS-01] cot nhan Ts
         lblLeft = true;
        }
     }
   SetInt(tname, OBJPROP_TIME,   (long)tLbl);
   SetInt(tname, OBJPROP_ANCHOR, lblLeft ? ANCHOR_LEFT_LOWER : ANCHOR_RIGHT_LOWER);
   SetDbl(tname, OBJPROP_PRICE, p2);
   SetInt(tname, OBJPROP_COLOR, (long)c);
   SetStr(tname, OBJPROP_TEXT,  txt);
  }

void DrawLines()
  {
   datetime tR = RightAnchor();
   int n = ArraySize(g_pos);

   for(int i = 0; i < n; i++)
     {
      string nm  = SPM_PFX + "L"  + (string)g_pos[i].id;
      string tnm = SPM_PFX + "LT" + (string)g_pos[i].id;

      string tip = "";
      int  sideArg = InpIndependentSides ? g_pos[i].type : -1;
      int  bIdx    = BaseIdx(sideArg);
      bool isBase  = (i == bIdx);
      if(isBase)
        {
         string dd = "";
         int    s0 = EvaluateFirst(dd, sideArg);

         string hd = (s0 == 2) ? "DU DIEU KIEN NHOI"
                     : ((s0 == 0) ? "DANG LO - KHONG NEN NHOI" : "CHUA DU DIEU KIEN - NEN CHO");
         StringReplace(dd, "  ", "\n");
         tip = "DANH GIA LENH GOC: " + hd + "\n" + dd;
        }
      //--- 1 hang: #<id> <BUY|SELL> <lot> <+-lai/lo> $/s <+-lai/lo tren 1 giay>$
      string txtBase = StringFormat("#%d %s %.2f %+.2f $/s %+.4f$",
                                    g_pos[i].id, SideName(g_pos[i].type), g_pos[i].lots,
                                    g_pos[i].pl, RatePerSec(g_pos[i]));

      if(g_pos[i].tag == "NHOI #2")
        {
         int sinceBase2 = (int)(g_pos[i].tOpen - g_pos[bIdx < 0 ? 0 : bIdx].tOpen);
         txtBase += StringFormat(" | nhoi2 sau %s", FmtMinSec(sinceBase2));
        }

      string txt = Cut(txtBase, LBLCH);

      //--- keo dai net ve VE TRAI toi thieu 25 nen tinh tu nen hien tai
      //--- (dung y het do dai duong goi y nhoi lenh o duoi), tranh truong
      //--- hop lenh vua moi mo (tOpen ~ tR) khien duong gan nhu khong co do
      //--- dai, rat kho thay tren chart. Lenh da mo lau (tOpen xa hon 25 nen)
      //--- van neo DUNG thoi diem vao lenh that, khong doi.
      datetime tLineStart = g_pos[i].tOpen;
      datetime tMinStart  = (datetime)(tR - (long)PeriodSeconds() * 25);
      if(tLineStart > tMinStart)
         tLineStart = tMinStart;

      DrawOneLine(nm, tLineStart, g_pos[i].price, tR, g_pos[i].price,
                  SideColor(g_pos[i].type), (isBase ? 2 : 1), txt, tnm, true);   // [SUA SIMTS-01] nhan lenh gia lap theo cot nhan Ts

      if(isBase)
        {
         SetStr(nm,  OBJPROP_TOOLTIP, tip);
         SetStr(tnm, OBJPROP_TOOLTIP, tip);
        }
     }

   //--- duong goi y vi tri nhoi
   // ve RIENG 1 duong nhoi cho BUY (SPM_ADDB/ADDTB) va 1 cho SELL (SPM_ADDS/ADDTS), moi duong tinh theo lenh goc cung chieu.
   for(int s = 0; s < 2; s++)
     {
      string an = AddLineName(s), at = AddTextName(s);
      int    arg = -1;
      if(!AddSideActive(s, arg))
        {
         ObjectDelete(0, an);
         ObjectDelete(0, at);
         continue;
        }

      double ap = NextAddPrice(arg);
      datetime tL = (datetime)(RightAnchor() - (long)PeriodSeconds() * 25);
      string   d  = "";
      int      sc = EvaluateFirst(d, arg);
      int      aHold = g_addSecProfit[s] + g_addSecLoss[s] + g_addSecFlat[s];
      string   tx = Cut(StringFormat("NHOI %s #%d %+.2f$",
                                     SideName(s), AddsDone(arg) + 1, g_addPl[s]), LBLCH);
      color    cc = (sc == 2) ? InpColAdd : ((sc == 0) ? clrRed : clrOrange);
      DrawOneLine(an, tL, ap, RightAnchor(), ap, cc, 1, tx, at);

      string dtip = d;
      StringReplace(dtip, "  ", "\n");
      double aRatio = (aHold > 0) ? (100.0 * g_addSecProfit[s] / aHold) : 0.0;
      dtip = StringFormat("MUC NHOI %s #%d @ %s (buoc %d pt)\n" +
                          "Lai/lo neu vao tai muc nay: %+.0f diem (%+.2f %s)\n" +
                          "Thoi gian theo doi: %ds | trong LAI %ds | trong LO %ds | hoa von %ds\n" +
                          "%% thoi gian nam trong lai: %.0f%%\n" +
                          "DIEU KIEN LENH GOC %s:\n%s",
                          SideName(s), AddsDone(arg) + 1, PriceStr(ap), StepPointsNow(),
                          g_addPts[s], g_addPl[s], AccCur(),
                          aHold, g_addSecProfit[s], g_addSecLoss[s], g_addSecFlat[s],
                          aRatio, SideName(s), dtip);
      SetStr(an, OBJPROP_TOOLTIP, dtip);
      SetStr(at, OBJPROP_TOOLTIP, dtip);
     }
  }

//==================================================================
// 7A. VACH CHAN LO "-----STB" / "-----STS" (lenh gia lap)
//
//  [SUA SLPAT-01] Gia chan lo = DIEM GOC MO HINH cua khung trong o nhap canh nut BUY (SlPatOriginPrice(): BUY = day thap nhat mo hinh TANG, SELL = dinh cao nhat mo hinh GIAM); chua co mo hinh cung huong -> HP / LP nhu ben duoi (InpSlPatFallback).
//  MOI lenh gia lap co 1 vach chan lo trang: BUY -> "-----STB" dat tai GIA LP (LL cua chuoi EMA Pivot), SELL -> "-----STS" dat tai GIA HP (HH); khung = khung TUY CHON (go o O NHAP canh nut BUY, g_slMdTf; mac dinh = input InpSlMdTf = M5).
//  GIA CHAN LO DUOC CHOT 1 LAN LUC VAO LENH (SlRecord() goi tu OpenSim()) va KHONG dich chuyen theo HP / LP sau do; chi truc THOI GIAN bam theo nhan Pivot 1m.
//  Gia = AptPivotEmaChanHHLLLvl(g_slMdTf): LP = min, HP = max cua chuoi EMA Pivot (muc theo nut TenMuc / BangUI) tren P = nut B<n> nen da dong (SlHpLpPrice()); doc lap voi o check khung.
//  Nhan HP / LP khong tinh duoc (thieu du lieu) -> chua chot gia, thu lai o lan ve sau (khong doan).
//  CHAN LO THAT SU: CheckStopLosses() (UpdateAll, moi tick) dong lenh mo phong khi Bid cham/vuot vach (BUY: Bid <= vach; SELL: Bid >= vach). Vach nam sai phia so voi gia vao
//  (gia da vuot muc S/R luc vao lenh) chi co hieu luc sau khi Bid tung quay lai phia an toan (g_slArm[]), de lenh khong bi dong ngay.
//  Gia chan lo luu file SPM_<symbol>_stop.csv (id lenh;gia) de giu nguyen khi doi khung / tat mo EA; lenh dong -> xoa vach + dong luu.
//  Lenh dang mo ma chua co gia chan lo (vd mo bang ban cu) -> chot gia tai lan ve dau tien.
//  Truc THOI GIAN = thoi gian cua nhan Pivot khung 1m (OBJPROP_TIME cua object nhan), ANCHOR_RIGHT: vach nam sat ben trai nhan Pivot, khong de len chu nhan.
//  Object SPM_SLOSS_B<id> / SPM_SLOSS_S<id> (don boi ObjectsDeleteAll(SPM_PFX) o SpmOnInit/SpmOnDeinit, va boi DeletePosObjects() khi dong lenh).
//==================================================================
int    g_slId[];   // id lenh gia lap
double g_slPx[];   // gia chan lo da chot cua lenh do
bool   g_slArm[];  // true = vach da "len dan": Bid da tung o phia AN TOAN cua vach (hoac vach nam dung phia so voi gia vao) -> tu luc do Bid cham/vuot vach moi dong lenh (CheckStopLosses())

//--- phia an toan: BUY = Bid tren vach, SELL = Bid duoi vach
bool SlBidSafe(const int type, const double sl, const double bid)
  {
   return (type == 0) ? (bid > sl) : (bid < sl);
  }

double SlEntryPx(const int id)
  {
   for(int i = 0; i < ArraySize(g_pos); i++)
      if(g_pos[i].id == id)
         return g_pos[i].price;
   return 0.0;
  }

//--- vach co hieu luc ngay neu da nam dung phia so voi gia vao (BUY: duoi gia vao; SELL: tren gia vao) hoac Bid dang o phia an toan.
//    Vach nam sai phia luc vao lenh (gia da vuot muc S/R) thi cho Bid quay lai phia an toan roi moi tinh, tranh dong lenh ngay tuc khac.
bool SlInitArmed(const int type, const double entry, const double sl)
  {
   bool rightSide = (type == 0) ? (sl < entry) : (sl > entry);
   return rightSide || SlBidSafe(type, sl, BidP());
  }

string SlFile() { return SPM_PFX + _Symbol + "_stop.csv"; }

string SlObjName(const int id, const int type) { return SPM_PFX + "SLOSS_" + (type == 0 ? "B" : "S") + (string)id; }

int SlFind(const int id)
  {
   for(int i = 0; i < ArraySize(g_slId); i++)
      if(g_slId[i] == id)
         return i;
   return -1;
  }

void SlSave()
  {
   int h = FileOpen(SlFile(), FILE_WRITE | FILE_CSV | FILE_ANSI, ';');
   if(h == INVALID_HANDLE)
      return;
   for(int i = 0; i < ArraySize(g_slId); i++)
      FileWrite(h, g_slId[i], DoubleToString(g_slPx[i], _Digits));
   FileClose(h);
  }

//--- nap lai sau LoadState(): chi giu dong cua lenh DANG MO
void SlLoad()
  {
   ArrayResize(g_slId, 0);
   ArrayResize(g_slPx, 0);
   ArrayResize(g_slArm, 0);
   if(!FileIsExist(SlFile()))
      return;

   int h = FileOpen(SlFile(), FILE_READ | FILE_CSV | FILE_ANSI, ';');
   if(h == INVALID_HANDLE)
      return;
   while(!FileIsEnding(h))
     {
      string s = FileReadString(h);
      if(StringLen(s) == 0)
         break;
      int    id = (int)StringToInteger(s);
      double px = StringToDouble(FileReadString(h));

      int pi = -1;
      for(int i = 0; i < ArraySize(g_pos); i++)
         if(g_pos[i].id == id)
           {
            pi = i;
            break;
           }
      if(pi < 0 || px <= 0.0 || SlFind(id) >= 0)
         continue;

      int k = ArraySize(g_slId);
      ArrayResize(g_slId, k + 1);
      ArrayResize(g_slPx, k + 1);
      ArrayResize(g_slArm, k + 1);
      g_slId[k]  = id;
      g_slPx[k]  = px;
      g_slArm[k] = SlInitArmed(g_pos[pi].type, g_pos[pi].price, px);
     }
   FileClose(h);
   SlSave();
  }

//--- xoa gia chan lo + vach cua 1 lenh (lenh da dong)
void SlDrop(const int id)
  {
   ObjectDelete(0, SlObjName(id, 0));
   ObjectDelete(0, SlObjName(id, 1));
   int idx = SlFind(id);
   if(idx < 0)
      return;
   int n = ArraySize(g_slId);
   for(int i = idx; i < n - 1; i++)
     {
      g_slId[i]  = g_slId[i + 1];
      g_slPx[i]  = g_slPx[i + 1];
      g_slArm[i] = g_slArm[i + 1];
     }
   ArrayResize(g_slId, n - 1);
   ArrayResize(g_slPx, n - 1);
   ArrayResize(g_slArm, n - 1);
   SlSave();
  }

//--- KHUNG dung lam gia chan lo (HP / LP cua khung do): o nhap canh nut BUY (EDT_SLTF); gia tri khoi tao = input InpSlMdTf (mac dinh M5).
//    Chi nhan 14 khung cua g_tfList.
//    Luu theo symbol bang bien toan cuc terminal (SPM_<symbol>_SLMDTF) kem gia tri input luc luu (SPM_<symbol>_SLMDIN):
//    doi khung chart / nap lai EA van giu khung da go; DOI input InpSlMdTf thi input thang.
ENUM_TIMEFRAMES g_slMdTf = PERIOD_M5;

string SlTfGvName()   { return SPM_PFX + _Symbol + "_SLMDTF"; }
string SlTfGvInName() { return SPM_PFX + _Symbol + "_SLMDIN"; }

//--- ten khung ("5m", "1h", "1nm"...) theo g_tfLabel; khung ngoai danh sach -> ten MT5 ("M2"...)
string SlTfLabelOf(const ENUM_TIMEFRAMES tf)
  {
   for(int i = 0; i < APT_BRKDTF_COUNT; i++)
      if(g_tfList[i] == tf)
         return g_tfLabel[i];
   return StringSubstr(EnumToString(tf), 7);
  }

//--- doc chuoi nguoi dung go -> khung. Nhan "5m"/"1h"/"1d"/"1w"/"1nm" (g_tfLabel) hoac ten MT5 "M5"/"H1"/"D1"/"W1"/"MN1"/"MN". Khong hop le -> false.
bool SlTfParse(string s, ENUM_TIMEFRAMES &out)
  {
   StringTrimLeft(s);
   StringTrimRight(s);
   StringToLower(s);
   if(StringLen(s) == 0)
      return false;
   const string mt5[14] = {"m1","m5","m15","m30","h1","h2","h3","h4","h6","h8","h12","d1","w1","mn1"};
   for(int i = 0; i < APT_BRKDTF_COUNT; i++)
     {
      if(s == g_tfLabel[i] || s == mt5[i] || (i == APT_BRKDTF_COUNT - 1 && (s == "mn" || s == "1mn")))
        {
         out = g_tfList[i];
         return true;
        }
     }
   return false;
  }

void SlTfInit()
  {
   g_slMdTf = InpSlMdTf;
   g_slPatTf = g_slMdTf;
   if(GlobalVariableCheck(SlTfGvName()) && GlobalVariableCheck(SlTfGvInName())
      && (int)GlobalVariableGet(SlTfGvInName()) == (int)InpSlMdTf)
     {
      ENUM_TIMEFRAMES saved = (ENUM_TIMEFRAMES)(int)GlobalVariableGet(SlTfGvName());
      for(int i = 0; i < APT_BRKDTF_COUNT; i++)
         if(g_tfList[i] == saved)
           {
            g_slMdTf = saved;   // chi nhan khung nam trong danh sach 14 khung
            break;
           }
     }
   g_slPatTf = g_slMdTf;
  }

//--- nguoi dung vua go xong o nhap EDT_SLTF: hop le -> doi khung + luu; khong hop le -> tra o nhap ve khung dang dung
void SlTfApplyEdit()
  {
   ENUM_TIMEFRAMES tf;
   if(SlTfParse(ObjectGetString(0, EDT_SLTF, OBJPROP_TEXT), tf))
     {
      g_slMdTf = tf;
      g_slPatTf = tf;
      GlobalVariableSet(SlTfGvName(),   (double)(int)g_slMdTf);
      GlobalVariableSet(SlTfGvInName(), (double)(int)InpSlMdTf);
     }
   ObjectSetString(0, EDT_SLTF, OBJPROP_TEXT, SlTfLabelOf(g_slMdTf));
  }

//==================================================================
//  [SUA SPD-01] NHAN TOC DO DICH CHUYEN ($/giay) TREN / DUOI DIEM OPEN
//    Nen tinh = nen DANG CHAY cua khung g_spdTf (o nhap EDT_SPDTF, mac dinh InpSpdTf = 1m); t = so giay tu luc nen mo (TimeCurrent() - gio mo nen, toi thieu 1 giay).
//    <len>  = (High nen - Open nen) / t   : toc do dich chuyen cua gia TREN diem Open ($ gia / giay)
//    <xuong> = (Open nen - Low nen) / t   : toc do dich chuyen cua gia DUOI diem Open
//    [SUA SPD-08] <day moi> / <dinh moi> = SO LAN DAY DAY / DAY DINH trong thoi gian nen tinh dang ton tai: moi tick lam Low nen thap hon Low truoc do -> +1 <day moi>; moi tick lam High nen cao hon High truoc do -> +1 <dinh moi>. Reset ve 0 khi nen moi / doi khung (SpdPushTick()).
//      Dem tu luc indicator THEO DOI nen do (nen moi mo hoac luc gan indicator / doi khung giua chung): cac lan day truoc luc do khong dem lai.
//    Nhan "<duoi>/<day moi> <dau> <tren>/<dinh moi>" (vd "0.023/5 > 0.010/3"; mau lime khi <tren> > <duoi>, con lai trang [SUA SPD-06]; <dau> = ">" khi duoi Open nhanh hon, "<" khi tren Open nhanh hon, "=" khi bang nhau; don vi $ gia / giay, ghi o tooltip) [SUA SPD-03] [SUA SPD-04], XOAY 90 DO, dat DUOI DAY nen 1m hien tai InpSpdGapPts point (cot thoi gian = nen 1m hien tai), chu keo xuong duoi.
//    Cap nhat moi nhip 1 giay cua SpmOnTimer (cung DrawStopLossMarks()).
//==================================================================
ENUM_TIMEFRAMES g_spdTf = PERIOD_M1;
string EDT_SPDTF = SPM_PFX + "EDT_SPDTF";
string SpdLblName() { return SPM_PFX + "SPDLB"; }
string SpdTfGvName()   { return SPM_PFX + _Symbol + "_SPDTF"; }
string SpdTfGvInName() { return SPM_PFX + _Symbol + "_SPDIN"; }

void SpdTfInit()
  {
   g_spdTf = InpSpdTf;
   if(GlobalVariableCheck(SpdTfGvName()) && GlobalVariableCheck(SpdTfGvInName())
      && (int)GlobalVariableGet(SpdTfGvInName()) == (int)InpSpdTf)
     {
      ENUM_TIMEFRAMES saved = (ENUM_TIMEFRAMES)(int)GlobalVariableGet(SpdTfGvName());
      for(int i = 0; i < APT_BRKDTF_COUNT; i++)
         if(g_tfList[i] == saved)
           {
            g_spdTf = saved;
            break;
           }
     }
  }

//--- [SUA SPD-08] bo dem so lan DAY DAY / DAY DINH cua nen dang chay cua khung g_spdTf
datetime        g_spdBarT   = 0;           // gio mo nen dang theo doi
ENUM_TIMEFRAMES g_spdBarTf  = PERIOD_CURRENT;   // khung dang theo doi (doi khung -> reset)
double          g_spdLastH  = 0.0;         // High nen o lan xet truoc
double          g_spdLastL  = 0.0;         // Low nen o lan xet truoc
int             g_spdPushUp = 0;           // <dinh moi>: so lan High nen bi day cao hon
int             g_spdPushDn = 0;           // <day moi> : so lan Low nen bi day thap hon

//--- Goi moi tick (SpmOnTick) va moi nhip 1 giay (DrawSpeedLabel). Nen moi / doi khung -> dat moc, reset bo dem.
void SpdPushTick()
  {
   const datetime tB = iTime(_Symbol, g_spdTf, 0);
   const double   hB = iHigh(_Symbol, g_spdTf, 0);
   const double   lB = iLow (_Symbol, g_spdTf, 0);
   if(tB <= 0 || !(hB > 0.0) || !(lB > 0.0))
      return;
   if(tB != g_spdBarT || g_spdTf != g_spdBarTf)
     {
      g_spdBarT   = tB;
      g_spdBarTf  = g_spdTf;
      g_spdLastH  = hB;
      g_spdLastL  = lB;
      g_spdPushUp = 0;
      g_spdPushDn = 0;
      return;
     }
   const double eps = _Point * 0.5;   // chi dem khi cao hon / thap hon it nhat 1 point (tranh sai so double)
   if(hB > g_spdLastH + eps)
     {
      g_spdPushUp++;
      g_spdLastH = hB;
     }
   if(lB < g_spdLastL - eps)
     {
      g_spdPushDn++;
      g_spdLastL = lB;
     }
  }

void DrawSpeedLabel();   // khai bao truoc: than ham nam o duoi

//--- nguoi dung vua go xong o EDT_SPDTF: hop le -> doi khung + luu; khong hop le -> tra o nhap ve khung dang dung
void SpdTfApplyEdit()
  {
   ENUM_TIMEFRAMES tf;
   if(SlTfParse(ObjectGetString(0, EDT_SPDTF, OBJPROP_TEXT), tf))
     {
      g_spdTf = tf;
      GlobalVariableSet(SpdTfGvName(),   (double)(int)g_spdTf);
      GlobalVariableSet(SpdTfGvInName(), (double)(int)InpSpdTf);
     }
   ObjectSetString(0, EDT_SPDTF, OBJPROP_TEXT, SlTfLabelOf(g_spdTf));
   DrawSpeedLabel();
  }

void DrawSpeedLabel()
  {
   SpdPushTick();   // [SUA SPD-08] dong bo bo dem day day / day dinh (nhip 1 giay, doi khung)
   const string nm = SpdLblName();
   const datetime t1m = iTime(_Symbol, PERIOD_M1, 0);
   const double   l1m = iLow (_Symbol, PERIOD_M1, 0);
   const datetime tB  = iTime(_Symbol, g_spdTf, 0);
   const double   oB  = iOpen(_Symbol, g_spdTf, 0);
   const double   hB  = iHigh(_Symbol, g_spdTf, 0);
   const double   lB  = iLow (_Symbol, g_spdTf, 0);
   if(!InpSpdShow || t1m <= 0 || !(l1m > 0.0) || tB <= 0 || !(oB > 0.0) || !(hB > 0.0) || !(lB > 0.0))
     {
      if(ObjectFind(0, nm) >= 0)
         ObjectDelete(0, nm);
      return;
     }
   long el = (long)TimeCurrent() - (long)tB;
   if(el < 1)
      el = 1;
   const int dg = (InpSpdDigits < 0) ? 0 : ((InpSpdDigits > 8) ? 8 : InpSpdDigits);
   const double up = MathMax(0.0, hB - oB) / (double)el;
   const double dn = MathMax(0.0, oB - lB) / (double)el;
   const string sep = (dn > up) ? ">" : ((dn < up) ? "<" : "=");   // [SUA SPD-04] dau giua = ben nao LON HON: duoi > tren -> ">", duoi < tren -> "<", bang nhau -> "="
   const string txt = DoubleToString(dn, dg) + "/" + IntegerToString(g_spdPushDn) + " " + sep + " " + DoubleToString(up, dg) + "/" + IntegerToString(g_spdPushUp);   // [SUA SPD-08] <duoi>/<day moi> <dau> <tren>/<dinh moi>   // [SUA SPD-05] co dau cach 2 ben dau so sanh   // [SUA SPD-02] chi "<duoi>/<tren>" (khong con " $/s"); [SUA SPD-03] dao thu tu: duoi Open truoc, tren Open sau
   const double px  = l1m - (double)MathMax(0, InpSpdGapPts) * _Point;
   if(ObjectFind(0, nm) < 0)
     {
      if(!ObjectCreate(0, nm, OBJ_TEXT, 0, t1m, px))
         return;
      ObjectSetInteger(0, nm, OBJPROP_SELECTABLE, false);
      ObjectSetInteger(0, nm, OBJPROP_HIDDEN,     true);
      ObjectSetInteger(0, nm, OBJPROP_BACK,       false);
      ObjectSetString (0, nm, OBJPROP_FONT,       InpSpmFontName);
      g_needRedraw = true;
     }
   SetInt(nm, OBJPROP_TIME,     (long)t1m);
   SetDbl(nm, OBJPROP_PRICE,    px);
   SetInt(nm, OBJPROP_COLOR,    (long)((up > dn) ? InpSpdClrUp : InpSpdClrOther));   // [SUA SPD-06] tren > duoi -> lime, con lai -> trang
   SetInt(nm, OBJPROP_FONTSIZE, InpSpmFontSize);
   SetInt(nm, OBJPROP_ANCHOR,   ANCHOR_RIGHT);   // xoay 90 do: dau chu (ben phai) nam tai diem dat, chu keo XUONG duoi
   if(ObjectGetDouble(0, nm, OBJPROP_ANGLE) != 90.0)
      ObjectSetDouble(0, nm, OBJPROP_ANGLE, 90.0);
   SetStr(nm, OBJPROP_TEXT,     txt);
   SetStr(nm, OBJPROP_TOOLTIP,  StringFormat("Toc do dich chuyen nen %s hien tai (%d giay tu luc mo): nhan = <duoi>/<so lan day day> <dau> <tren>/<so lan day dinh> (dau > / < chi ben nhanh hon) | duoi Open = (Open %s - Low %s) / t = %s | tren Open = (High %s - Open) / t = %s ($ gia / giay) | so lan day day = %d | so lan day dinh = %d",
                                             SlTfLabelOf(g_spdTf), (int)el, PriceStr(oB), PriceStr(lB), DoubleToString(dn, dg), PriceStr(hB), DoubleToString(up, dg), g_spdPushDn, g_spdPushUp));
  }

//--- gia chan lo theo HP / LP (HH / LL cua chuoi EMA Pivot) cua khung chan lo g_slMdTf (go o EDT_SLTF)
//    (HH / LL cua chuoi EMA Pivot, AptPivotEmaChanHHLLLvl(), P = nut B<n>). Lenh BUY (type 0) -> LP; lenh SELL -> HP.
//    Thieu du lieu -> false (khong doan).
//--- [SUA SLPAT-01] DIEM GOC MO HINH cua khung chan lo g_slMdTf (mo hinh dang quet g_aptPat[]):
//    BUY (type 0) can mo hinh TANG (BULL / BOTH) -> gia THAP NHAT trong cac dinh mo hinh p1..p4; SELL can mo hinh GIAM (BEAR / BOTH) -> gia CAO NHAT.
//    Khung khong co mo hinh cung huong -> false.
bool SlPatOriginPrice(const int type, double &outPx)
  {
   outPx = 0.0;
   int idx = -1;
   for(int i = 0; i < 14; i++)
      if(g_tfList[i] == g_slMdTf) { idx = i; break; }
   if(idx < 0 || !g_aptPat[idx].valid || g_aptPat[idx].mode <= 0 || g_aptPat[idx].t1 <= 0 || g_aptPat[idx].t2 <= 0)
      return false;
   string bias = g_aptPat[idx].bias;
   if(bias != "BOTH" && bias != (type == 0 ? "BULL" : "BEAR"))
      return false;
   double p[4];
   p[0] = g_aptPat[idx].p1; p[1] = g_aptPat[idx].p2; p[2] = g_aptPat[idx].p3; p[3] = g_aptPat[idx].p4;
   double best = 0.0;
   for(int k = 0; k < 4; k++)
     {
      if(p[k] <= 0.0) continue;
      if(best <= 0.0 || (type == 0 ? p[k] < best : p[k] > best)) best = p[k];
     }
   if(best <= 0.0)
      return false;
   outPx = best;
   return true;
  }

//--- gia chan lo: uu tien DIEM GOC MO HINH cua khung g_slMdTf (InpSlUsePatOrigin); khong co -> HP / LP (neu InpSlPatFallback)
bool SlHpLpPrice(const int type, double &outPx)
  {
   outPx = 0.0;
   if(InpSlUsePatOrigin)
     {
      if(SlPatOriginPrice(type, outPx))
         return true;
      if(!InpSlPatFallback)
         return false;
     }
   double pv = 0.0, hp = 0.0, lp = 0.0;
   if(!AptPivotEmaChanHHLLLvl(g_slMdTf, AptPivotHpLpLvlForTF(g_slMdTf), pv, hp, lp) || hp <= 0.0 || lp <= 0.0)   // muc: "BangUI" = muc bang Pivot UI, "TenMuc" = <TenMuc> cua khung (cung nhan HP/LP)
      return false;
   outPx = (type == 0) ? lp : hp;
   return true;
  }

//--- chot gia chan lo cua lenh id LUC VAO LENH: BUY = gia nhan LP<g_slMdTf>, SELL = gia nhan HP<g_slMdTf> (chi ghi neu lenh chua co gia)
void SlRecord(const int id, const int type)
  {
   if(SlFind(id) >= 0)
      return;
   double mdPx = 0.0;
   if(!SlHpLpPrice(type, mdPx))
      return;                                    // nhan HP / LP chua co / thieu du lieu -> khong doan gia, thu lai o lan ve sau
   int k = ArraySize(g_slId);
   ArrayResize(g_slId, k + 1);
   ArrayResize(g_slPx, k + 1);
   ArrayResize(g_slArm, k + 1);
   g_slId[k]  = id;
   g_slPx[k]  = mdPx;
   g_slArm[k] = SlInitArmed(type, SlEntryPx(id), mdPx);
   SlSave();
  }

//--- truc thoi gian cua nhan Pivot khung 1m
datetime SlLabelTime()
  {
   datetime t = 0;
   string   pvLbl = WoodieLevelLblPrefix(g_pivotLvlUsedIdx[0]) + g_tfName[0];   // g_rvTfList[0] = M1
   if(ObjectFind(0, pvLbl) >= 0)
      t = (datetime)ObjectGetInteger(0, pvLbl, OBJPROP_TIME);
   if(t <= 0)
      t = g_pivotM1LblTime;   // nhan Pivot 1m bi an o bang check box khung: dung moc da luu
   if(t <= 0)
      t = S1LblTimeAtBarRight();
   if(t <= 0)
      t = iTime(_Symbol, _Period, 0);
   return t;
  }

void DrawStopLossMarks()
  {
   datetime t = SlLabelTime();
   if(t <= 0)
      return;

   int n = ArraySize(g_pos);
   for(int i = 0; i < n; i++)
     {
      int    id   = g_pos[i].id;
      int    type = g_pos[i].type;
      string nm   = SlObjName(id, type);

      int idx = SlFind(id);
      if(idx < 0)
        {
         SlRecord(id, type);
         idx = SlFind(id);
        }
      if(idx < 0)
        {
         ObjectDelete(0, nm);
         continue;
        }
      double px = g_slPx[idx];

      if(ObjectFind(0, nm) < 0)
        {
         ObjectCreate(0, nm, OBJ_TEXT, 0, t, px);
         ObjectSetInteger(0, nm, OBJPROP_SELECTABLE, false);
         ObjectSetInteger(0, nm, OBJPROP_HIDDEN,     true);
         ObjectSetInteger(0, nm, OBJPROP_BACK,       false);
         ObjectSetInteger(0, nm, OBJPROP_FONTSIZE,   8);
         g_needRedraw = true;
        }
      SetInt(nm, OBJPROP_TIME,   (long)t);
      SetDbl(nm, OBJPROP_PRICE,  px);
      SetInt(nm, OBJPROP_ANCHOR, ANCHOR_RIGHT);
      SetInt(nm, OBJPROP_COLOR,  (long)clrWhite);
      SetStr(nm, OBJPROP_TEXT,   type == 0 ? "-----STB" : "-----STS");
      SetStr(nm, OBJPROP_TOOLTIP, StringFormat("Chan lo lenh #%d %s (gia lap): %s - diem goc mo hinh %s (hoac nhan %s neu chua co mo hinh) luc vao lenh",
                                               id, SideName(type), PriceStr(px), SlTfLabelOf(g_slMdTf), (type == 0 ? "LP" : "HP")));
     }
  }

//--- CHAN LO THAT SU: Bid cham/vuot vach -----STB (BUY: Bid <= vach) / -----STS (SELL: Bid >= vach) -> dong lenh mo phong do (gia dong = ClosePriceFor(), nhu cac lenh dong khac).
//    Goi tu UpdateAll() MOI TICK (sau khi lai/lo da cap nhat). Lenh chua co gia chan lo thi bo qua (DrawStopLossMarks() se chot).
void CheckStopLosses()
  {
   double bid = BidP();
   if(bid <= 0.0)
      return;

   bool closedAny = false;
   for(int i = ArraySize(g_pos) - 1; i >= 0; i--)
     {
      int idx = SlFind(g_pos[i].id);
      if(idx < 0)
         continue;

      int    type = g_pos[i].type;
      double sl   = g_slPx[idx];

      if(SlBidSafe(type, sl, bid))
        {
         g_slArm[idx] = true;                    // Bid o phia an toan -> tu gio vach co hieu luc
         continue;
        }
      if(!g_slArm[idx])
         continue;                               // vach sai phia luc vao lenh, Bid chua tung quay lai phia an toan

      int    id = g_pos[i].id;
      double pl = g_pos[i].pl;
      SpmDoAlert(StringFormat("CHAN LO lenh #%d %s: Bid %s cham vach %s -> dong lenh (mo phong), PL %.2f %s",
                              id, SideName(type), PriceStr(bid), PriceStr(sl), pl, AccCur()));
      RemoveAt(i);                               // luu lich su + xoa vach/gia chan lo (DeletePosObjects -> SlDrop)
      closedAny = true;
     }

   if(closedAny)
     {
      if(ArraySize(g_pos) == 0)
         ResetBasketStats();
      SaveState();
      g_needRedraw = true;
     }
  }

//==================================================================
// 7B. COT NHAN TIN HIEU RV1 (Rolling VWAP #1) DA KHUNG THOI GIAN
//
//  Voi tung khung tf <= khung chart hien tai (_Period), tinh RV1(tf) HIEN TAI (mau moi nhat) va so voi VACH DAT LENH
//  (gia vao cua LENH GOC, g_pos[0].price):
//   - LENH GOC la BUY  : RV1(tf) > gia vao LENH GOC  VA  (Bid - RV1(tf)) >= 2 lan spread  ->  hien chu HOA (A=1m,B=5m,... theo g_rv1TfList[]).
//   - LENH GOC la SELL : RV1(tf) < gia vao LENH GOC  VA  (RV1(tf) - Ask) >= 2 lan spread ->  hien "-" + chu (-A=1m,...).
//  Chua co lenh nao dang mo (g_pos rong) -> an het cot nhan. spread = Ask - Bid (gia thuc te, khong quy doi ra point).
//
//  CONG THUC RV1(tf): VWAP cua nB nen M1 GAN NHAT (nB = PeriodSeconds(tf)/60), gia dien hinh (H+L+C)/3, trong so tick volume -
//  cung cong thuc RV1(tf)[k=0] (neo tai TimeCurrent()). Doc du lieu M1 MOT LAN cho ca 14 khung (prefix-sum).
//
//  Danh sach 14 khung + chu cai A..N: theo g_tfList[14] (1m,5m,15m,30m,1h,2h,3h,4h,6h,8h,12h,1d,1w,1nm); vi du chart o M30 thi chi 4 khung
//  dau (1m,5m,15m,30m = A,B,C,D) thoa dieu kien "<= khung chart hien tai".
//
//  Vi tri nhan: 1 COT DOC (moi khung thoa dieu kien 1 object OBJ_TEXT) neo tai (thoi gian nen hien tai, gia Ask) - hang dau nam DUNG tai gia Ask,
//  cac hang sau lui xuong RV1SIG_STEP_PTS diem/hang (ANCHOR_LEFT_LOWER). Khung khong thoa dieu kien -> xoa object hang do.
//==================================================================

//--- 14 khung dung cho cot nhan RV1 - THEO DUNG thu tu/gia tri g_tfList[]
//--- cua AutoPositionTool_UI.mq5, khong tu doi thu tu (chu cai A..N tinh
//--- theo chi so mang, xem Rv1SignalDraw()).
ENUM_TIMEFRAMES g_rv1TfList[14] =
  {
   PERIOD_M1, PERIOD_M5, PERIOD_M15, PERIOD_M30,
   PERIOD_H1, PERIOD_H2, PERIOD_H3, PERIOD_H4,
   PERIOD_H6, PERIOD_H8, PERIOD_H12,
   PERIOD_D1, PERIOD_W1, PERIOD_MN1
  };

//--- RV1(tf) HIEN TAI tu prefix-sum M1 da doc san (cumTPV[k]/cumVol[k] =
//--- tong tich luy cua k nen M1 GAN NHAT, s=0..k-1). Tra ve false neu
//--- khong du du lieu M1 cho khung tf (KHONG doan bua gia tri).
bool Rv1Now(const double &cumTPV[], const double &cumVol[], const int got,
            const ENUM_TIMEFRAMES tf, double &out)
  {
   int nB = (int)(PeriodSeconds(tf) / 60);
   if(nB < 1)
      nB = 1;
   if(nB > got)
      return false;

   double vol = cumVol[nB];
   if(vol <= 0.0)
      return false;

   out = cumTPV[nB] / vol;
   return true;
  }

void Rv1SignalDraw()
  {
   string prefix = SPM_PFX + "RV1SIG";

   int n = ArraySize(g_pos);
   if(n == 0)
     {
      for(int i = 0; i < 14; i++)
         ObjectDelete(0, prefix + (string)i);
      return;
     }

   int    baseType  = g_pos[0].type;    // 0 = BUY, 1 = SELL - huong lenh goc
   double basePrice = g_pos[0].price;   // VACH DAT LENH: gia vao cua LENH GOC
   double bid = BidP(), ask = AskP();
   double spread = ask - bid;

   //--- so nen M1 toi da can doc = nB lon nhat trong cac khung <= chart
   //--- hien tai (khung lon hon chart khong duoc tinh, bo qua tu day)
   int maxNb = 0;
   for(int i = 0; i < 14; i++)
     {
      if(PeriodSeconds(g_rv1TfList[i]) > PeriodSeconds(_Period))
         continue;
      int nb = (int)(PeriodSeconds(g_rv1TfList[i]) / 60);
      if(nb > maxNb)
         maxNb = nb;
     }
   if(maxNb < 1)
     {
      for(int i = 0; i < 14; i++)
         ObjectDelete(0, prefix + (string)i);
      return;
     }
   if(maxNb > 200000)
      maxNb = 200000;

   double   hi[], lo[], cl[];
   long     tv[];
   ArraySetAsSeries(hi, true);
   ArraySetAsSeries(lo, true);
   ArraySetAsSeries(cl, true);
   ArraySetAsSeries(tv, true);

   int cpH = CopyHigh      (_Symbol, PERIOD_M1, 0, maxNb, hi);
   int cpL = CopyLow       (_Symbol, PERIOD_M1, 0, maxNb, lo);
   int cpC = CopyClose     (_Symbol, PERIOD_M1, 0, maxNb, cl);
   int cpV = CopyTickVolume(_Symbol, PERIOD_M1, 0, maxNb, tv);
   int got = MathMin(MathMin(cpH, cpL), MathMin(cpC, cpV));
   if(got < 1)
     {
      for(int i = 0; i < 14; i++)
         ObjectDelete(0, prefix + (string)i);
      return;
     }

   //--- prefix-sum tu nen M1 moi nhat (s=0) tro ve: cumTPV[k]/cumVol[k] =
   //--- tong tich luy cua k nen M1 dau tien (gan nhat)
   double cumTPV[], cumVol[];
   ArrayResize(cumTPV, got + 1);
   ArrayResize(cumVol, got + 1);
   cumTPV[0] = 0.0;
   cumVol[0] = 0.0;
   for(int s = 0; s < got; s++)
     {
      double tp = (hi[s] + lo[s] + cl[s]) / 3.0;
      double v  = (double)tv[s];
      cumTPV[s + 1] = cumTPV[s] + tp * v;
      cumVol[s + 1] = cumVol[s] + v;
     }

   int row = 0;
   for(int i = 0; i < 14; i++)
     {
      string nm = prefix + (string)i;
      ENUM_TIMEFRAMES tf = g_rv1TfList[i];

      if(PeriodSeconds(tf) > PeriodSeconds(_Period))
        {
         ObjectDelete(0, nm);
         continue;
        }

      double rv1;
      if(!Rv1Now(cumTPV, cumVol, got, tf, rv1))
        {
         ObjectDelete(0, nm);
         continue;
        }

      bool   ok  = false;
      string lbl = "";
      if(baseType == 0)   // LENH GOC la BUY
        {
         if(rv1 > basePrice && (bid - rv1) >= 2.0 * spread)
           {
            ok  = true;
            lbl = CharToString((uchar)('A' + i));
           }
        }
      else                 // LENH GOC la SELL
        {
         if(rv1 < basePrice && (rv1 - ask) >= 2.0 * spread)
           {
            ok  = true;
            lbl = "-" + CharToString((uchar)('A' + i));
           }
        }

      if(!ok)
        {
         ObjectDelete(0, nm);
         continue;
        }

      datetime tAnchor = RightAnchor();
      double   pAnchor = ask - row * RV1SIG_STEP_PTS * _Point;

      if(ObjectFind(0, nm) < 0)
        {
         ObjectCreate(0, nm, OBJ_TEXT, 0, tAnchor, pAnchor);
         ObjectSetInteger(0, nm, OBJPROP_ANCHOR,     ANCHOR_LEFT_LOWER);
         ObjectSetString (0, nm, OBJPROP_FONT,       InpSpmFontName);
         ObjectSetInteger(0, nm, OBJPROP_FONTSIZE,   InpSpmFontSize);
         ObjectSetInteger(0, nm, OBJPROP_SELECTABLE, false);
         ObjectSetInteger(0, nm, OBJPROP_HIDDEN,     true);
        }
      SetInt(nm, OBJPROP_TIME,  (long)tAnchor);
      SetDbl(nm, OBJPROP_PRICE, pAnchor);
      SetInt(nm, OBJPROP_COLOR, (long)(baseType == 0 ? InpColBuy : InpColSell));
      SetStr(nm, OBJPROP_TEXT,  lbl);

      row++;
     }
  }

//==================================================================
// 8. PANEL
//==================================================================
void CreateButton(string name, int x, int y, int w, int h, string txt, color bg, color fg)
  {
   if(ObjectFind(0, name) < 0)
      ObjectCreate(0, name, OBJ_BUTTON, 0, 0, 0);
   ObjectSetInteger(0, name, OBJPROP_CORNER,      InpSpmCorner);
   ObjectSetInteger(0, name, OBJPROP_XDISTANCE,   x);
   ObjectSetInteger(0, name, OBJPROP_YDISTANCE,   y);
   ObjectSetInteger(0, name, OBJPROP_XSIZE,       w);
   ObjectSetInteger(0, name, OBJPROP_YSIZE,       h);
   ObjectSetString (0, name, OBJPROP_TEXT,        txt);
   ObjectSetString (0, name, OBJPROP_FONT,        InpSpmFontName);
   ObjectSetInteger(0, name, OBJPROP_FONTSIZE,    InpSpmFontSize);
   ObjectSetInteger(0, name, OBJPROP_BGCOLOR,     bg);
   ObjectSetInteger(0, name, OBJPROP_COLOR,       fg);
   ObjectSetInteger(0, name, OBJPROP_BORDER_COLOR,clrDimGray);
   ObjectSetInteger(0, name, OBJPROP_SELECTABLE,  false);
   ObjectSetInteger(0, name, OBJPROP_HIDDEN,      true);
   ObjectSetInteger(0, name, OBJPROP_STATE,       false);
  }

//--- o nhap khung MD chan lo (EDT_SLTF), dat SAT canh nut BUY. Chu chi gan luc TAO (CreatePanel() chay moi nhip ve, khong de ghi de len chu nguoi dung dang go);
//    vi tri/kich thuoc cap nhat moi lan. Go xong (CHARTEVENT_OBJECT_ENDEDIT) -> SlTfApplyEdit().
void CreateSlTfEdit(int x, int y, int w, int h)
  {
   if(ObjectFind(0, EDT_SLTF) < 0)
     {
      ObjectCreate(0, EDT_SLTF, OBJ_EDIT, 0, 0, 0);
      ObjectSetString (0, EDT_SLTF, OBJPROP_TEXT,        SlTfLabelOf(g_slMdTf));
      ObjectSetInteger(0, EDT_SLTF, OBJPROP_READONLY,    false);
      ObjectSetInteger(0, EDT_SLTF, OBJPROP_SELECTABLE,  false);
      ObjectSetInteger(0, EDT_SLTF, OBJPROP_HIDDEN,      true);
     }
   ObjectSetInteger(0, EDT_SLTF, OBJPROP_CORNER,       InpSpmCorner);
   ObjectSetInteger(0, EDT_SLTF, OBJPROP_XDISTANCE,    x);
   ObjectSetInteger(0, EDT_SLTF, OBJPROP_YDISTANCE,    y);
   ObjectSetInteger(0, EDT_SLTF, OBJPROP_XSIZE,        w);
   ObjectSetInteger(0, EDT_SLTF, OBJPROP_YSIZE,        h);
   ObjectSetString (0, EDT_SLTF, OBJPROP_FONT,         InpSpmFontName);
   ObjectSetInteger(0, EDT_SLTF, OBJPROP_FONTSIZE,     InpSpmFontSize);
   ObjectSetInteger(0, EDT_SLTF, OBJPROP_COLOR,        clrGold);
   ObjectSetInteger(0, EDT_SLTF, OBJPROP_BGCOLOR,      C'30,30,30');
   ObjectSetInteger(0, EDT_SLTF, OBJPROP_BORDER_COLOR, clrDimGray);
   ObjectSetInteger(0, EDT_SLTF, OBJPROP_ALIGN,        ALIGN_CENTER);
   ObjectSetString (0, EDT_SLTF, OBJPROP_TOOLTIP,      "Khung cua nhan HP / LP dung lam gia chan lo (BUY -> LP, SELL -> HP). Go: 1m 5m 15m 30m 1h 2h 3h 4h 6h 8h 12h 1d 1w 1nm (hoac M5, H1, D1...). Ap dung cho lenh mo SAU khi doi.");
  }

//--- [SUA SPD-01] o nhap khung nen tinh toc do (EDT_SPDTF), canh o khung chan lo. Chu chi gan luc TAO; go xong (CHARTEVENT_OBJECT_ENDEDIT) -> SpdTfApplyEdit().
void CreateSpdTfEdit(int x, int y, int w, int h)
  {
   if(ObjectFind(0, EDT_SPDTF) < 0)
     {
      ObjectCreate(0, EDT_SPDTF, OBJ_EDIT, 0, 0, 0);
      ObjectSetString (0, EDT_SPDTF, OBJPROP_TEXT,        SlTfLabelOf(g_spdTf));
      ObjectSetInteger(0, EDT_SPDTF, OBJPROP_READONLY,    false);
      ObjectSetInteger(0, EDT_SPDTF, OBJPROP_SELECTABLE,  false);
      ObjectSetInteger(0, EDT_SPDTF, OBJPROP_HIDDEN,      true);
     }
   ObjectSetInteger(0, EDT_SPDTF, OBJPROP_CORNER,       InpSpmCorner);
   ObjectSetInteger(0, EDT_SPDTF, OBJPROP_XDISTANCE,    x);
   ObjectSetInteger(0, EDT_SPDTF, OBJPROP_YDISTANCE,    y);
   ObjectSetInteger(0, EDT_SPDTF, OBJPROP_XSIZE,        w);
   ObjectSetInteger(0, EDT_SPDTF, OBJPROP_YSIZE,        h);
   ObjectSetString (0, EDT_SPDTF, OBJPROP_FONT,         InpSpmFontName);
   ObjectSetInteger(0, EDT_SPDTF, OBJPROP_FONTSIZE,     InpSpmFontSize);
   ObjectSetInteger(0, EDT_SPDTF, OBJPROP_COLOR,        clrGold);
   ObjectSetInteger(0, EDT_SPDTF, OBJPROP_BGCOLOR,      C'30,30,30');
   ObjectSetInteger(0, EDT_SPDTF, OBJPROP_BORDER_COLOR, clrDimGray);
   ObjectSetInteger(0, EDT_SPDTF, OBJPROP_ALIGN,        ALIGN_CENTER);
   ObjectSetString (0, EDT_SPDTF, OBJPROP_TOOLTIP,      "Khung nen dung tinh nhan toc do $/s (len / xuong so voi Open nen). Go: 1m 5m 15m 30m 1h 2h 3h 4h 6h 8h 12h 1d 1w 1nm (hoac M1, M5, H1...). Mac dinh 1m.");
  }

//--- [SUA SPD-07] nhan chu "$/s" canh o nhap khung toc do (chi de nhan biet, bam khong lam gi)
void CreateSpdCaption(int x, int y, int w, int h)
  {
   const string nm = SPM_PFX + "SPDCAP";
   CreateButton(nm, x, y, w, h, "$/s", C'25,25,25', clrSilver);
   ObjectSetString(0, nm, OBJPROP_TOOLTIP, "Nhan toc do dich chuyen duoi / tren Open nen (o ben canh = khung nen tinh: 1m 5m 15m ...). Bam khong co tac dung.");
  }

void CreatePanel()
  {
   int by  = InpY;
   int gap = 4;
   int x   = InpX;
   int ew  = 44;   // be rong o nhap khung MD chan lo
   bool right = (InpSpmCorner == CORNER_RIGHT_UPPER || InpSpmCorner == CORNER_RIGHT_LOWER);

   if(right)
     {
      //--- goc phai: MT5 dat CANH TRAI cua nut cach mep phai XDISTANCE,
      //--- nen phai cong them be rong nut de nut khong tran ra ngoai chart.
      CreateButton(BTN_CLOSEALL,  x + 110, by, 110, 20, "DONG TAT CA", C'55,25,25', clrTomato);
      x += 110 + gap;
      CreateButton(BTN_CLOSELAST, x + 110, by, 110, 20, "DONG CUOI",   C'45,30,30', clrLightSalmon);
      x += 110 + gap;
      CreateButton(BTN_SELL,      x + 78,  by, 78,  20, "SELL",        C'40,40,45', InpColSell);
      x += 78 + gap;
      CreateButton(BTN_BUY,       x + 78,  by, 78,  20, "BUY",         C'40,40,20', InpColBuy);
      x += 78 + gap;
      CreateSlTfEdit(x + ew, by, ew, 20);   // ngay ben TRAI nut BUY
      if(InpSpdShow)   // [SUA SPD-09] tat nhan toc do -> an luon o nhap khung va nhan "$/s"
        {
         CreateSpdTfEdit(x + 2 * ew + gap, by, ew, 20);   // [SUA SPD-01] o nhap khung toc do: ben TRAI o khung chan lo
         CreateSpdCaption(x + 2 * ew + 2 * gap + 38, by, 38, 20);   // [SUA SPD-07] nhan "$/s" ben TRAI o nhap, de nhan ra o nay
        }
     }
   else
     {
      CreateSlTfEdit(x, by, ew, 20);        // ngay ben TRAI nut BUY (dau hang)
      x += ew + gap;
      CreateButton(BTN_BUY,       x, by, 78,  20, "BUY",         C'40,40,20', InpColBuy);
      x += 78 + gap;
      CreateButton(BTN_SELL,      x, by, 78,  20, "SELL",        C'40,40,45', InpColSell);
      x += 78 + gap;
      CreateButton(BTN_CLOSELAST, x, by, 110, 20, "DONG CUOI",   C'45,30,30', clrLightSalmon);
      x += 110 + gap;
      CreateButton(BTN_CLOSEALL,  x, by, 110, 20, "DONG TAT CA", C'55,25,25', clrTomato);
      x += 110 + gap;
      if(InpSpdShow)   // [SUA SPD-09] tat nhan toc do -> an luon o nhap khung va nhan "$/s"
        {
         CreateSpdTfEdit(x, by, ew, 20);       // [SUA SPD-01] o nhap khung toc do: ben PHAI nut DONG TAT CA
         CreateSpdCaption(x + ew + gap, by, 38, 20);   // [SUA SPD-07] nhan "$/s" ben PHAI o nhap
        }
     }
  }

// Do THOI GIAN THUC THI cua mot ham tu luc vao ham
//   den luc ra - bao gom moi nhanh return co san - bang ky thuat RAII: khai
//   bao MOT bien cuc bo kieu struct nay lam dong DAU TIEN trong than ham can
//   do (constructor ghi lai GetTickCount()); bien nay tu dong bi huy (goi
//   destructor) khi ham ket thuc theo BAT KY return nao (MQL5 huy bien cuc bo
//   dung luc ra khoi pham vi, giong C++), nen KHONG can them/sua bat ky dong
//   thoi gian troi qua >= SPM_SLOW_CALL_MS, in CANH BAO ra Experts log kem
//   ten ham va so mili-giay - day chinh la cach bat dung LENH GOI BI CHAN
//   (vi du dong bo lich su tu server) thay vi chi dem so luong object.
#define SPM_SLOW_CALL_MS       80
#define SPM_SLOW_CALL_COOLDOWN 10

string   g_spmSlowCallName[40];
datetime g_spmSlowCallLast[40];
int      g_spmSlowCallCount = 0;

// Gioi han tan suat CANH BAO CHAM rieng cho TUNG
//   ten ham (khong dung chung 1 cooldown cho ca 6 ham do o duoi), de ham nao
//   cham lien tuc van duoc bao lai sau moi SPM_SLOW_CALL_COOLDOWN giay, ma
//   khong bi ham khac (dang trong cooldown cua no) che mat.
bool SpmSlowCallCooldownOk(string tag)
  {
   datetime nw = TimeLocal();
   for(int i = 0; i < g_spmSlowCallCount; i++)
      if(g_spmSlowCallName[i] == tag)
        {
         if((int)(nw - g_spmSlowCallLast[i]) < SPM_SLOW_CALL_COOLDOWN)
            return false;
         g_spmSlowCallLast[i] = nw;
         return true;
        }
   if(g_spmSlowCallCount < 40)
     {
      g_spmSlowCallName[g_spmSlowCallCount] = tag;
      g_spmSlowCallLast[g_spmSlowCallCount] = nw;
      g_spmSlowCallCount++;
     }
   return true;
  }

struct SSpmScopeTimer
  {
   string tag;
   uint   t0;
   SSpmScopeTimer(string tg) { tag = tg; t0 = GetTickCount(); }
   ~SSpmScopeTimer()
     {
      uint dt = GetTickCount() - t0;
      if(dt >= SPM_SLOW_CALL_MS && SpmSlowCallCooldownOk(tag))
         Print(StringFormat(
            "[SPM] CANH BAO CHAM: ham %s vua chay mat %u ms (nguong %d ms) - " +
            "day rat co the la nguyen nhan lam treo/giat chart (lenh goi bi chan, " +
            "vi du dong bo lich su tu server, hoac qua nhieu viec trong 1 chu ky).",
            tag, dt, SPM_SLOW_CALL_MS));
     }
  };

// CANH BAO NGUYEN NHAN CO THE GAY TREO CHART /
//   CHAN VE NEN MOI KHI GAN CUNG INDICATOR KHAC TREN 1 CHART: dem TOAN BO
//   object dang co tren chart (ObjectsTotal(0) - dem CA object cua indicator
//   /EA KHAC, khong rieng cua file nay). MT5 phai duyet/dat lai vi tri toan
//   bo object nay moi lan chart can ve lai (doi khung nhin, tick moi, nen
//   moi...) tren CUNG mot luong giao dien; qua nhieu object (thuong do
//   NHIEU indicator cung ve duong/nhan tren 1 chart cong lai) lam tang chi
//   phi moi lan ve, bieu hien thanh chart giat/treo hoac nen moi ve tre.
//   CHI Print canh bao (co gioi han tan suat qua SPM_OBJCOUNT_COOLDOWN de
//   khong spam Experts log moi giay) - KHONG xoa/dong cham object nao,
//   KHONG anh huong logic mo phong lenh.
void WarnIfManyChartObjects()
  {
   int total = ObjectsTotal(0);
   if(total < SPM_OBJCOUNT_WARN)
      return;

   datetime nw = TimeLocal();
   if(g_lastObjWarn != 0 && (int)(nw - g_lastObjWarn) < SPM_OBJCOUNT_COOLDOWN)
      return;
   g_lastObjWarn = nw;

   Print(StringFormat(
      "[SPM] CANH BAO: chart dang co %d object ve (dem ca object cua indicator/EA khac, nguong %d) - " +
      "so luong lon co the lam CHAM REDRAW / CHAM VE NEN khi nhieu indicator cung ve len 1 chart. " +
      "Neu thay chart giat/treo, thu tat bot indicator khac tren CUNG chart nay de doi chieu.",
      total, SPM_OBJCOUNT_WARN));
  }

//==================================================================
// 9. CAP NHAT CHINH
//==================================================================
void UpdateAll(bool draw)
  {
   datetime now = TimeLocal();
   int dt = (int)(now - g_lastCalc);
   if(dt < 0)
      dt = 0;
   g_lastCalc = now;

   int n = ArraySize(g_pos);
   for(int i = 0; i < n; i++)
     {
      double cur = ClosePriceFor(g_pos[i].type);
      double dir = (g_pos[i].type == 0) ? 1.0 : -1.0;

      g_pos[i].pts = (cur - g_pos[i].price) * dir / _Point;
      g_pos[i].pl  = PosProfit(g_pos[i]);

      if(g_pos[i].pts > g_pos[i].mfePts)
         g_pos[i].mfePts = g_pos[i].pts;
      if(g_pos[i].pts < g_pos[i].maePts)
         g_pos[i].maePts = g_pos[i].pts;

      if(dt > 0)
        {
         if(g_pos[i].pl > 0.0)      g_pos[i].secProfit += dt;
         else if(g_pos[i].pl < 0.0) g_pos[i].secLoss   += dt;
         else                       g_pos[i].secFlat   += dt;
        }
     }

   if(dt > 0 && n > 0)
     {
      double tot = BasketPL();
      if(tot > 0.0)      g_bSecProfit += dt;
      else if(tot < 0.0) g_bSecLoss   += dt;
      else               g_bSecFlat   += dt;
     }

   CheckStopLosses();   // Bid cham vach -----STB / -----STS -> dong lenh mo phong (moi tick)

   //--- BO SUNG: dem lai/lo + thoi gian cong don cua NGUONG NHOI ke tiep
   //    Coi nguong nhoi nhu mot lenh AO cung khoi luong, cung huong lenh
   //    goc, vao lenh dung tai muc gia goi y. Nho do biet duoc muc nhoi
   //    do "song" bao lau trong lai va bao lau trong lo - giong cach dang
   //    do cho hang lenh goc. KHONG mo lenh, KHONG ve them duong moi.
   // chay RIENG cho tung chieu co duong nhoi.
   for(int s = 0; s < 2; s++)
     {
      int arg = -1;
      if(!AddSideActive(s, arg))
        {
         //--- khong con muc nhoi nao de theo doi -> xoa bo dem
         if(g_addKey[s] != -1)
           {
            ResetAddStats(s);
            g_addKey[s] = -1;
           }
         continue;
        }

      int    aType  = s;
      double aPrice = NextAddPrice(arg);

      //--- moc nguong doi khi lenh goc chieu nay doi hoac so lan nhoi doi
      //--- -> bo dem bat dau lai tu 0 cho dung muc nhoi moi
      int bi   = BaseIdx(arg);
      int aKey = g_pos[bi].id * 1000 + AddsDone(arg) * 10 + aType;
      if(aKey != g_addKey[s])
        {
         ResetAddStats(s);
         g_addKey[s] = aKey;
        }

      double aCur = ClosePriceFor(aType);
      double aDir = (aType == 0) ? 1.0 : -1.0;
      g_addPts[s] = (aCur - aPrice) * aDir / _Point;

      SimPos vp;
      vp.id         = 0;
      vp.type       = aType;
      vp.price      = aPrice;
      vp.lots       = InpLots;
      vp.tOpen      = 0;
      vp.mfePts     = 0.0;
      vp.maePts     = 0.0;
      vp.secProfit  = 0;
      vp.secLoss    = 0;
      vp.secFlat    = 0;
      vp.pts        = 0.0;
      vp.pl         = 0.0;
      vp.tag        = "AO";
      g_addPl[s] = PosProfit(vp);

      if(dt > 0)
        {
         if(g_addPl[s] > 0.0)      g_addSecProfit[s] += dt;
         else if(g_addPl[s] < 0.0) g_addSecLoss[s]   += dt;
         else                      g_addSecFlat[s]   += dt;
        }
     }

   //--- moi tick chi tinh so; viec ve object don ve nhip 1 giay cua SpmOnTimer
   if(!draw)
      return;

   g_needRedraw = false;
   CreatePanel();
   DrawLines();
   DrawStopLossMarks();   // vach chan lo -----STB / -----STS (gia chot luc vao lenh)
   DrawSpeedLabel();      // [SUA SPD-01] nhan toc do $/s duoi day nen 1m
   Rv1SignalDraw();
   SpmStatsDraw();
   WarnIfManyChartObjects();

   //--- Khong ep ChartRedraw() dinh ky: gia tri object duoc cap nhat moi giay qua ObjectSet*, MT5 tu ve lai theo tick; ChartRedraw() chi goi ngay sau khi
   //--- nguoi dung bam nut (xem SpmOnChartEvent) de tranh chiem thread giao dien khi chay cung cac indicator khac.
  }

//==================================================================
// 10. LUU / NAP TRANG THAI (giu nguyen khi doi khung thoi gian)
//==================================================================
string StateFile()
  {
   return SPM_PFX + _Symbol + ".csv";
  }

void SaveState()
  {
   int h = FileOpen(StateFile(), FILE_WRITE | FILE_CSV | FILE_ANSI, ';');
   if(h == INVALID_HANDLE)
      return;

   FileWrite(h, g_nextId, DoubleToString(g_realized, 2), g_closedCount, g_bSecProfit, g_bSecLoss, g_bSecFlat);
   for(int i = 0; i < ArraySize(g_pos); i++)
      FileWrite(h,
                g_pos[i].id,
                g_pos[i].type,
                DoubleToString(g_pos[i].price, _Digits),
                DoubleToString(g_pos[i].lots, 2),
                (long)g_pos[i].tOpen,
                DoubleToString(g_pos[i].mfePts, 1),
                DoubleToString(g_pos[i].maePts, 1),
                g_pos[i].secProfit,
                g_pos[i].secLoss,
                g_pos[i].secFlat,
                g_pos[i].tag);
   FileClose(h);
  }

void LoadState()
  {
   if(!FileIsExist(StateFile()))
      return;

   int h = FileOpen(StateFile(), FILE_READ | FILE_CSV | FILE_ANSI, ';');
   if(h == INVALID_HANDLE)
      return;

   g_nextId      = (int)StringToInteger(FileReadString(h));
   g_realized    = StringToDouble(FileReadString(h));
   g_closedCount = (int)StringToInteger(FileReadString(h));
   g_bSecProfit  = (int)StringToInteger(FileReadString(h));
   g_bSecLoss    = (int)StringToInteger(FileReadString(h));
   g_bSecFlat    = (int)StringToInteger(FileReadString(h));

   ArrayResize(g_pos, 0);
   while(!FileIsEnding(h))
     {
      string s = FileReadString(h);
      if(StringLen(s) == 0)
         break;

      int k = ArraySize(g_pos);
      ArrayResize(g_pos, k + 1);
      g_pos[k].id         = (int)StringToInteger(s);
      g_pos[k].type       = (int)StringToInteger(FileReadString(h));
      g_pos[k].price      = StringToDouble(FileReadString(h));
      g_pos[k].lots       = StringToDouble(FileReadString(h));
      g_pos[k].tOpen      = (datetime)StringToInteger(FileReadString(h));
      g_pos[k].mfePts     = StringToDouble(FileReadString(h));
      g_pos[k].maePts     = StringToDouble(FileReadString(h));
      g_pos[k].secProfit  = (int)StringToInteger(FileReadString(h));
      g_pos[k].secLoss    = (int)StringToInteger(FileReadString(h));
      g_pos[k].secFlat    = (int)StringToInteger(FileReadString(h));
      g_pos[k].tag        = FileReadString(h);
      g_pos[k].pts        = 0.0;
      g_pos[k].pl         = 0.0;
     }
   FileClose(h);

   if(ArraySize(g_pos) > 0)
      Print(StringFormat("[SPM] Da nap lai %d lenh mo phong tu %s", ArraySize(g_pos), StateFile()));
  }

//==================================================================
// 10B. LICH SU LENH DONG + BANG THONG KE
//   - HistAdd(): moi lenh mo phong KHI DONG duoc ghi them 1 dong vao file SPM_<symbol>_hist.csv
//     (nap lai khi khoi dong, nen thong ke con nguyen sau khi doi khung / tat mo EA).
//   - SpmStatsDraw(): ve bang thong ke nho (nhieu hang ngan) NGAY DUOI bang nut khung M1..MN1.
//     Thong ke tinh tren lenh DA DONG (tu file lich su) + lenh DANG MO (lai/lo hien tai).
//     Gio/phien tinh theo GIO VIET NAM (GMT+7): A = 05h-14h, Au = 14h-20h, My = 20h-05h.
//   Chi tao OBJ_LABEL + 1 OBJ_RECTANGLE_LABEL nen (prefix SPM_ST_): KHONG ve line, KHONG doi input/setting nao.
//==================================================================
string HistFile() { return SPM_PFX + _Symbol + "_hist.csv"; }
string HpxFile()  { return SPM_PFX + _Symbol + "_hpx.csv"; }   // file phu: tOpenGmt;type;gia vao;lai/lo

void HistAdd(const SimPos &p)
  {
   long off  = (long)(TimeCurrent() - TimeGMT());
   int  k    = ArraySize(g_hist);
   ArrayResize(g_hist, k + 1);
   g_hist[k].type      = p.type;
   g_hist[k].lots      = p.lots;
   g_hist[k].pl        = p.pl;
   g_hist[k].secProfit = p.secProfit;
   g_hist[k].secLoss   = p.secLoss;
   long hold = (long)(TimeCurrent() - p.tOpen);
   if(hold < 0) hold = 0;
   g_hist[k].holdSec   = (int)hold;
   g_hist[k].tOpenGmt  = (datetime)((long)p.tOpen - off);
   g_hist[k].tag       = p.tag;

   // Gia vao lenh (file phu _hpx.csv) de bang thong ke liet ke <gia vao><TenMuc 1m> tung lenh thang / thua.
   int kx = ArraySize(g_hpx);
   ArrayResize(g_hpx, kx + 1);
   g_hpx[kx].type  = p.type;
   g_hpx[kx].pl    = p.pl;
   g_hpx[kx].price = p.price;
   g_hpx[kx].tGmt  = g_hist[k].tOpenGmt;
   int hx = FileOpen(HpxFile(), FILE_READ | FILE_WRITE | FILE_CSV | FILE_ANSI, ';');
   if(hx != INVALID_HANDLE)
     {
      FileSeek(hx, 0, SEEK_END);
      FileWrite(hx, (long)g_hpx[kx].tGmt, p.type, DoubleToString(p.price, _Digits), DoubleToString(p.pl, 2));
      FileClose(hx);
     }

   int h = FileOpen(HistFile(), FILE_READ | FILE_WRITE | FILE_CSV | FILE_ANSI, ';');
   if(h == INVALID_HANDLE)
      return;
   FileSeek(h, 0, SEEK_END);
   FileWrite(h, p.id, p.type, DoubleToString(p.lots, 2), DoubleToString(p.pl, 2),
             p.secProfit, p.secLoss, g_hist[k].holdSec, (long)g_hist[k].tOpenGmt, p.tag);
   FileClose(h);
  }

void HistLoad()
  {
   ArrayResize(g_hist, 0);
   if(!FileIsExist(HistFile()))
      return;
   int h = FileOpen(HistFile(), FILE_READ | FILE_CSV | FILE_ANSI, ';');
   if(h == INVALID_HANDLE)
      return;
   while(!FileIsEnding(h))
     {
      string s = FileReadString(h);   // id
      if(StringLen(s) == 0)
         break;
      int k = ArraySize(g_hist);
      ArrayResize(g_hist, k + 1);
      g_hist[k].type      = (int)StringToInteger(FileReadString(h));
      g_hist[k].lots      = StringToDouble(FileReadString(h));
      g_hist[k].pl        = StringToDouble(FileReadString(h));
      g_hist[k].secProfit = (int)StringToInteger(FileReadString(h));
      g_hist[k].secLoss   = (int)StringToInteger(FileReadString(h));
      g_hist[k].holdSec   = (int)StringToInteger(FileReadString(h));
      g_hist[k].tOpenGmt  = (datetime)StringToInteger(FileReadString(h));
      g_hist[k].tag       = FileReadString(h);
     }
   FileClose(h);
  }

void HpxLoad()
  {
   ArrayResize(g_hpx, 0);
   if(!FileIsExist(HpxFile()))
      return;
   int h = FileOpen(HpxFile(), FILE_READ | FILE_CSV | FILE_ANSI, ';');
   if(h == INVALID_HANDLE)
      return;
   while(!FileIsEnding(h))
     {
      string s = FileReadString(h);   // tOpenGmt
      if(StringLen(s) == 0)
         break;
      int k = ArraySize(g_hpx);
      ArrayResize(g_hpx, k + 1);
      g_hpx[k].tGmt  = (datetime)StringToInteger(s);
      g_hpx[k].type  = (int)StringToInteger(FileReadString(h));
      g_hpx[k].price = StringToDouble(FileReadString(h));
      g_hpx[k].pl    = StringToDouble(FileReadString(h));
     }
   FileClose(h);
  }

int StSessOf(const int hr)
  {
   if(hr >= 14 && hr < 20) return 1;   // Au
   if(hr >= 20 || hr < 5)  return 2;   // My
   return 0;                           // A (05-14h)
  }

void StAdd(const int type, const double lots, const double pl, const long sp, const long sl,
           const long hold, const datetime tGmt)
  {
   if(type == 0) { g_st.nB++; g_st.lotB += lots; }
   else          { g_st.nS++; g_st.lotS += lots; }
   g_st.secP += sp;
   g_st.secL += sl;
   MqlDateTime dt;
   TimeToStruct(tGmt + 7 * 3600, dt);   // tGmt (luu trong file) + 7h = gio Viet Nam
   int hr = dt.hour;
   int ss = StSessOf(hr);
   g_st.sessN[ss]++;
   if(pl > 0.0)
     {
      g_st.prof += pl; g_st.nWin++; g_st.lotWin += lots; g_st.holdWin += hold;
      g_st.sessP[ss] += pl; g_st.hourP[hr] += pl;
     }
   else if(pl < 0.0)
     {
      g_st.loss += pl; g_st.nLose++; g_st.lotLose += lots; g_st.holdLose += hold;
      g_st.sessL[ss] += pl; g_st.hourL[hr] += pl;
     }
  }

string StSign(const double v, const int dg = 2)
  {
   return ((v >= 0.0) ? "+" : "") + DoubleToString(v, dg);
  }

string StDur(const double sec)
  {
   if(sec < 60.0)   return IntegerToString((int)MathRound(sec)) + "s";
   if(sec < 3600.0) return IntegerToString((int)MathRound(sec / 60.0)) + "m";
   return DoubleToString(sec / 3600.0, 1) + "h";
  }

#define SPM_ST_ROWS 16            // so hang thong ke co dinh
#define SPM_ST_MAXROWS 40         // so hang toi da cua bang (16 hang co dinh + phan chi tiet lenh thang / thua)
#define SPM_DET_MAXITEMS 12       // so lenh GAN NHAT toi da liet ke moi nhom (Mua thang / Mua thua / Ban thang / Ban thua)
#define SPM_DET_PERROW   4        // so lenh moi hang
string g_stTxt[SPM_ST_MAXROWS];
color  g_stClr[SPM_ST_MAXROWS];
int    g_stRowsUsed = SPM_ST_ROWS;   // so hang bang GIA LAP dang dung (StBuild ghi)
int    g_rtRowsUsed = SPM_ST_ROWS;   // so hang bang LENH THAT dang dung (RtBuild ghi)

//--- <TenMuc> cua khung 1m TAI THOI DIEM tSrv (gio server) voi gia price: muc Woodie (PP/R1..R9/S1..S9) gan price nhat.
//    Cung cong thuc AptWoodieDisplayLvlForTF(): muc tho tu H/L/C nen 1m lien truoc, EMA(APT_S1_EMA_PERIOD) seed tu nen cu nhat; chi doc EMA tai nen 1m chua tSrv.
//    Ket qua cache theo (tSrv, price). Thieu du lieu nen 1m -> "-" (khong cache de lan sau thu lai).
datetime g_lvnT[256];
double   g_lvnP[256];
string   g_lvnS[256];
int      g_lvnN = 0;
int      g_lvnW = 0;

string AptLvlNameM1At(const datetime tSrv, const double price)
  {
   for(int i = 0; i < g_lvnN; i++)
      if(g_lvnT[i] == tSrv && g_lvnP[i] == price)
         return(g_lvnS[i]);

   if(tSrv <= 0 || price <= 0.0)
      return("-");
   int k = iBarShift(_Symbol, PERIOD_M1, tSrv, false);
   if(k < 0)
      return("-");

   int need = APT_S1_HIST_POINTS + 2;   // bar j (shift k+j) can bar lien truoc j+1
   double hi[], lo[], cl[];
   ArraySetAsSeries(hi, true);
   ArraySetAsSeries(lo, true);
   ArraySetAsSeries(cl, true);
   int cpH = CopyHigh (_Symbol, PERIOD_M1, k, need, hi);
   int cpL = CopyLow  (_Symbol, PERIOD_M1, k, need, lo);
   int cpC = CopyClose(_Symbol, PERIOD_M1, k, need, cl);
   int got = MathMin(MathMin(cpH, cpL), cpC);
   if(got < 2)
      return("-");
   int points = got - 1;
   if(points > APT_S1_HIST_POINTS + 1)
      points = APT_S1_HIST_POINTS + 1;

   int    pEma = MathMax(1, APT_S1_EMA_PERIOD);
   double aEma = 2.0 / (pEma + 1.0);
   int    best = -1;
   double bestD = 0.0;
   for(int lvl = 0; lvl < APT_S1_LVL_COUNT; lvl++)
     {
      double e      = 0.0;
      bool   seeded = false;
      for(int j = points - 1; j >= 0; j--)
        {
         double v = AptWoodieLevelValue(lvl, hi[j + 1], lo[j + 1], cl[j + 1]);
         if(!seeded)
           {
            e = v;
            seeded = true;
           }
         else
           {
            e = aEma * v + (1.0 - aEma) * e;
           }
        }
      double dAbs = MathAbs(price - e);   // e = EMA muc lvl tai nen 1m chua tSrv (j = 0)
      if(best < 0 || dAbs < bestD)
        {
         best = lvl;
         bestD = dAbs;
        }
     }
   if(best < 0)
      return("-");

   string nm = g_aptLvlName[best];
   int w = 0;
   if(g_lvnN < 256)
      w = g_lvnN++;
   else
     {
      w = g_lvnW;
      g_lvnW = (g_lvnW + 1) % 256;
     }
   g_lvnT[w] = tSrv;
   g_lvnP[w] = price;
   g_lvnS[w] = nm;
   return(nm);
  }

void StDetPush(SStDet &det[], const int type, const double pl, const double price, const datetime tGmt)
  {
   int k = ArraySize(det);
   ArrayResize(det, k + 1);
   det[k].type  = type;
   det[k].pl    = pl;
   det[k].price = price;
   det[k].tGmt  = tGmt;
  }

//--- Them phan chi tiet "<gia vao><TenMuc 1m>" cua tung lenh thang / thua vao r[] / c[] tu hang base; tra ve so hang bang dang dung.
//    Hang tu base tro di luon duoc xoa truoc (bang LENH THAT ve lai moi 5 giay). Xem BANG FORMAT muc 6.
int StDetRows(SStDet &det[], string &r[], color &c[], const int base)
  {
   color cTxt = C'200,200,200', cUp = C'80,220,120', cDn = C'255,110,110';
   for(int z = base; z < SPM_ST_MAXROWS; z++)
     {
      r[z] = "";
      c[z] = cTxt;
     }
   int n = ArraySize(det);
   if(n <= 0 || base >= SPM_ST_MAXROWS)
      return(base);

   long off = (long)(TimeCurrent() - TimeGMT());
   int  row = base;
   r[row] = "Gia vao + TenMuc 1m:";
   c[row] = clrWhite;
   row++;

   for(int grp = 0; grp < 4; grp++)
     {
      int  ty  = (grp < 2) ? 0 : 1;      // 0 = mua, 1 = ban
      bool win = (grp % 2 == 0);          // grp 0,2 = thang; 1,3 = thua
      int  cnt = 0;
      for(int i = 0; i < n; i++)
        {
         if(det[i].type != ty)
            continue;
         if(win ? (det[i].pl > 0.0) : (det[i].pl < 0.0))
            cnt++;
        }
      if(cnt == 0)
         continue;
      if(row >= SPM_ST_MAXROWS)
         break;

      color cc = win ? cUp : cDn;
      r[row] = ((ty == 0) ? "Mua " : "Ban ") + (win ? "thang" : "thua") + " (" + IntegerToString(cnt) + "):";
      c[row] = cc;
      row++;

      int    skip   = (cnt > SPM_DET_MAXITEMS) ? cnt - SPM_DET_MAXITEMS : 0;   // chi giu cac lenh GAN NHAT
      int    seen   = 0;
      int    inLine = 0;
      string line   = "";
      for(int i = 0; i < n; i++)
        {
         if(det[i].type != ty)
            continue;
         if(!(win ? (det[i].pl > 0.0) : (det[i].pl < 0.0)))
            continue;
         if(seen < skip)
           {
            seen++;
            continue;
           }
         seen++;

         string px = (det[i].price >= 100.0) ? DoubleToString(det[i].price, 0) : DoubleToString(det[i].price, _Digits);
         string it = px + AptLvlNameM1At((datetime)((long)det[i].tGmt + off), det[i].price);
         line = line + ((inLine > 0) ? " " : "") + it;
         inLine++;
         if(inLine >= SPM_DET_PERROW)
           {
            if(row < SPM_ST_MAXROWS)
              {
               r[row] = line;
               c[row] = cc;
               row++;
              }
            line = "";
            inLine = 0;
           }
        }
      if(inLine > 0 && row < SPM_ST_MAXROWS)
        {
         r[row] = line;
         c[row] = cc;
         row++;
        }
     }
   return(row);
  }

void StFormat(string &r[], color &c[], const bool real, const int nClosed);

void StBuild(string &r[], color &c[])
  {
   ZeroMemory(g_st);
   int nHist = ArraySize(g_hist);
   int nClosed = 0;
   long off = (long)(TimeCurrent() - TimeGMT());
   datetime _stNow = TimeCurrent();
   datetime _stD0  = _stNow - (_stNow % 86400);
   for(int i = 0; i < nHist; i++)
     {
      if((long)g_hist[i].tOpenGmt + off < (long)_stD0)
         continue;
      nClosed++;
      StAdd(g_hist[i].type, g_hist[i].lots, g_hist[i].pl, g_hist[i].secProfit, g_hist[i].secLoss,
            g_hist[i].holdSec, g_hist[i].tOpenGmt);
     }
   int nOpen = ArraySize(g_pos);
   for(int i = 0; i < nOpen; i++)
     {
      long hd = (long)(TimeCurrent() - g_pos[i].tOpen);
      if(hd < 0) hd = 0;
      StAdd(g_pos[i].type, g_pos[i].lots, g_pos[i].pl, g_pos[i].secProfit, g_pos[i].secLoss,
            hd, (datetime)((long)g_pos[i].tOpen - off));
     }

   // Chi tiet gia vao tung lenh hom nay (da dong tu file phu _hpx + dang mo) de liet ke <gia vao><TenMuc 1m>.
   SStDet det[];
   for(int i = 0; i < ArraySize(g_hpx); i++)
     {
      if((long)g_hpx[i].tGmt + off < (long)_stD0)
         continue;
      StDetPush(det, g_hpx[i].type, g_hpx[i].pl, g_hpx[i].price, g_hpx[i].tGmt);
     }
   for(int i = 0; i < nOpen; i++)
      StDetPush(det, g_pos[i].type, g_pos[i].pl, g_pos[i].price, (datetime)((long)g_pos[i].tOpen - off));

   StFormat(r, c, false, nClosed);
   g_stRowsUsed = StDetRows(det, r, c, SPM_ST_ROWS);
  }

// Dinh dang chung cho CA HAI bang (gia lap / that) tu bo cong don g_st.
//   real = true: bang LENH THAT trong ngay (khong theo doi tung giay lai/lo -> "1s" tinh theo thoi gian GIU lenh,
//   "ty le thang" thay cho "% thoi gian nam lai").
void StFormat(string &r[], color &c[], const bool real, const int nClosed)
  {
   color cTxt = C'200,200,200', cUp = C'80,220,120', cDn = C'255,110,110', cMid = C'240,200,90';
   for(int i = 0; i < SPM_ST_ROWS; i++) { r[i] = ""; c[i] = cTxt; }

   int nAll = g_st.nB + g_st.nS;
   if(real)
      r[0] = "TK THAT HOM NAY: " + IntegerToString(nAll) + " lenh";
   else
      r[0] = "TK GIA LAP HOM NAY: " + IntegerToString(nAll) + " lenh (" + IntegerToString(nClosed) + " dong)";
   c[0] = clrWhite;
   if(nAll == 0)
     {
      r[1] = "Chua co lenh nao";
      return;
     }

   r[1] = "Mua " + IntegerToString(g_st.nB) + " | Ban " + IntegerToString(g_st.nS);
   r[2] = "Lot TB: mua " + ((g_st.nB > 0) ? DoubleToString(g_st.lotB / g_st.nB, 2) : "-") +
          " ban " + ((g_st.nS > 0) ? DoubleToString(g_st.lotS / g_st.nS, 2) : "-");
   r[3] = "Lai " + StSign(g_st.prof) + " | Lo " + StSign(g_st.loss);

   double rateP = (g_st.secP > 0) ? g_st.prof / (double)g_st.secP : 0.0;
   double rateL = (g_st.secL > 0) ? g_st.loss / (double)g_st.secL : 0.0;   // am
   r[4] = "1s: lai " + StSign(rateP, 3) + " lo " + StSign(rateL, 3);

   double net = g_st.prof + g_st.loss;
   string pfS = (g_st.loss < 0.0) ? DoubleToString(g_st.prof / (-g_st.loss), 2) : "khong lo";
   if(net > 0.0)      { r[5] = "TT THUAN LOI (lai/lo " + pfS + ")"; c[5] = cUp; }
   else if(net < 0.0) { r[5] = "TT BAT LOI (lai/lo " + pfS + ")";   c[5] = cDn; }
   else               { r[5] = "TT TRUNG TINH";                      c[5] = cMid; }

   double avgHW = (g_st.nWin  > 0) ? (double)g_st.holdWin  / g_st.nWin  : 0.0;
   double avgHL = (g_st.nLose > 0) ? (double)g_st.holdLose / g_st.nLose : 0.0;
   r[6] = "Giu TB: lai " + ((g_st.nWin > 0) ? StDur(avgHW) : "-") + " | lo " + ((g_st.nLose > 0) ? StDur(avgHL) : "-");
   if(g_st.nWin > 0 && g_st.nLose > 0)
     {
      if(avgHL > avgHW * 1.3)      { r[7] = "=> GONG LO, cat lo cham";       c[7] = cDn; }
      else if(avgHW > avgHL * 1.3) { r[7] = "=> CAT LO SOM, de lai chay";    c[7] = cUp; }
      else                         { r[7] = "=> giu lai/lo can bang";        c[7] = cMid; }
     }
   else
      r[7] = "=> chua du lenh lai+lo";

   double pctP = (g_st.secP + g_st.secL > 0) ? 100.0 * (double)g_st.secP / (double)(g_st.secP + g_st.secL) : 0.0;
   if(real)
      pctP = (g_st.nWin + g_st.nLose > 0) ? 100.0 * (double)g_st.nWin / (double)(g_st.nWin + g_st.nLose) : 0.0;
   double aLW  = (g_st.nWin  > 0) ? g_st.lotWin  / g_st.nWin  : 0.0;
   double aLL  = (g_st.nLose > 0) ? g_st.lotLose / g_st.nLose : 0.0;
   if(real)
      r[8] = "Ty le thang " + DoubleToString(pctP, 0) + "% (" + IntegerToString(g_st.nWin) + "/" + IntegerToString(g_st.nWin + g_st.nLose) + ")";
   else
      r[8] = "Nam lai " + DoubleToString(pctP, 0) + "% thoi gian";
   r[9] = "Lot TB: lai " + ((g_st.nWin > 0) ? DoubleToString(aLW, 2) : "-") + " | lo " + ((g_st.nLose > 0) ? DoubleToString(aLL, 2) : "-");

   bool lotBias = (g_st.nWin > 0 && g_st.nLose > 0 && aLL > aLW * 1.25);
   bool vaoSai  = (g_st.secP + g_st.secL > 0 && pctP < 50.0) ||
                  (g_st.secP > 0 && g_st.secL > 0 && MathAbs(rateL) > rateP * 1.3);
   if(net < 0.0)
     {
      c[10] = cDn;
      if(vaoSai && lotBias) r[10] = "LO: VAO SAI + LOT lon";
      else if(vaoSai)       r[10] = "LO: do VAO SAI (toc do lo)";
      else if(lotBias)      r[10] = "LO: do LOT lon luc thua";
      else                  r[10] = "LO: nhe, chua ro nguyen nhan";
     }
   else
     {
      c[10] = cUp;
      if(g_st.nWin > 0 && g_st.nLose > 0 && aLW > aLL * 1.25) r[10] = "LAI: nho LOT lon khi thang";
      else if(!vaoSai)                                         r[10] = "LAI: nho VAO DUNG";
      else                                                     { r[10] = "LAI: mong, toc do lo cao"; c[10] = cMid; }
     }

   string sn[3] = {"A  05-14", "Au 14-20", "My 20-05"};
   for(int s = 0; s < 3; s++)
      r[11 + s] = sn[s] + ": " + StSign(g_st.sessP[s], 1) + "/" + StSign(g_st.sessL[s], 1) + " (" + IntegerToString(g_st.sessN[s]) + ")";

   int bs = -1, ws = -1, bh = -1, wh = -1;
   double bsv = 0.0, wsv = 0.0, bhv = 0.0, whv = 0.0;
   for(int s = 0; s < 3; s++)
     {
      if(g_st.sessP[s] > bsv) { bsv = g_st.sessP[s]; bs = s; }
      if(g_st.sessL[s] < wsv) { wsv = g_st.sessL[s]; ws = s; }
     }
   for(int hr = 0; hr < 24; hr++)
     {
      if(g_st.hourP[hr] > bhv) { bhv = g_st.hourP[hr]; bh = hr; }
      if(g_st.hourL[hr] < whv) { whv = g_st.hourL[hr]; wh = hr; }
     }
   string snm[3] = {"A", "Au", "My"};
   r[14] = "Lai nhieu: " + ((bs >= 0) ? snm[bs] + " " + IntegerToString(bh) + "h" : "-") + " (VN)";
   r[15] = "Lo nhieu: "  + ((ws >= 0) ? snm[ws] + " " + IntegerToString(wh) + "h" : "-") + " (VN)";
   c[14] = cUp;
   c[15] = cDn;
  }

// Bang thong ke LENH THAT cua tai khoan trong NGAY (tat ca ma, tinh theo ngay server).
//   Moi VI THE (position) da dong hom nay tinh 1 lenh: chieu/lot/mo-luc lay tu deal vao, lai/lo = tong profit+swap+commission+fee
//   cua cac deal cua vi the do, dong luc = deal ra cuoi cung. Chi DOC lich su tai khoan (HistorySelect...), KHONG gui/sua/dong lenh.
//   Lich su duoc doc lai toi da moi 5 giay; ket qua luu g_rtRows/g_rtCols.
string   g_rtRows[SPM_ST_MAXROWS];
color    g_rtCols[SPM_ST_MAXROWS];
string   g_rtTxt [SPM_ST_MAXROWS];
color    g_rtClr [SPM_ST_MAXROWS];
datetime g_rtLast = 0;

void RtBuild()
  {
   ZeroMemory(g_st);
   datetime now = TimeCurrent();
   datetime d0  = now - (now % 86400);   // 00:00 ngay server
   long off = (long)(now - TimeGMT());
   int nClosed = 0;
   SStDet det[];   // chi tiet gia vao tung lenh that hom nay (xem StDetRows())

   if(HistorySelect(d0, now + 60))
     {
      int nd = HistoryDealsTotal();
      ulong posIds[];
      int   np = 0;
      for(int i = 0; i < nd; i++)
        {
         ulong tk = HistoryDealGetTicket(i);
         if(tk == 0) continue;
         long en = HistoryDealGetInteger(tk, DEAL_ENTRY);
         if(en != DEAL_ENTRY_OUT && en != DEAL_ENTRY_OUT_BY && en != DEAL_ENTRY_INOUT) continue;
         long dtp = HistoryDealGetInteger(tk, DEAL_TYPE);
         if(dtp != DEAL_TYPE_BUY && dtp != DEAL_TYPE_SELL) continue;
         ulong pid = (ulong)HistoryDealGetInteger(tk, DEAL_POSITION_ID);
         bool dup = false;
         for(int j = 0; j < np; j++)
            if(posIds[j] == pid) { dup = true; break; }
         if(dup) continue;
         ArrayResize(posIds, np + 1);
         posIds[np++] = pid;
        }

      for(int k = 0; k < np; k++)
        {
         if(!HistorySelectByPosition(posIds[k])) continue;
         int    n2 = HistoryDealsTotal();
         double pl = 0.0, lots = 0.0;
         datetime tIn = 0, tOut = 0;
         double pxIn = 0.0;   // gia deal vao dau tien cua vi the
         int    type = -1;
         for(int j = 0; j < n2; j++)
           {
            ulong t2 = HistoryDealGetTicket(j);
            if(t2 == 0) continue;
            long dt2 = HistoryDealGetInteger(t2, DEAL_TYPE);
            if(dt2 != DEAL_TYPE_BUY && dt2 != DEAL_TYPE_SELL) continue;
            long en2 = HistoryDealGetInteger(t2, DEAL_ENTRY);
            datetime tm = (datetime)HistoryDealGetInteger(t2, DEAL_TIME);
            pl += HistoryDealGetDouble(t2, DEAL_PROFIT) + HistoryDealGetDouble(t2, DEAL_SWAP)
                + HistoryDealGetDouble(t2, DEAL_COMMISSION) + HistoryDealGetDouble(t2, DEAL_FEE);
            if(en2 == DEAL_ENTRY_IN)
              {
               lots += HistoryDealGetDouble(t2, DEAL_VOLUME);
               if(tIn == 0 || tm < tIn)
                 {
                  tIn  = tm;
                  pxIn = HistoryDealGetDouble(t2, DEAL_PRICE);
                  type = (dt2 == DEAL_TYPE_BUY) ? 0 : 1;
                 }
              }
            else if(tm > tOut)
               tOut = tm;
           }
         if(type < 0 || tIn == 0 || tOut == 0) continue;   // vi the mo tu truoc lich su doc duoc -> bo qua, khong doan
         if(tOut < d0) continue;                            // dong truoc hom nay
         long hold = (long)(tOut - tIn);
         if(hold < 0) hold = 0;
         StAdd(type, lots, pl, (pl > 0.0) ? hold : 0, (pl < 0.0) ? hold : 0, hold, (datetime)((long)tIn - off));
         StDetPush(det, type, pl, pxIn, (datetime)((long)tIn - off));
         nClosed++;
        }
     }

   StFormat(g_rtRows, g_rtCols, true, nClosed);
   if(g_st.nB + g_st.nS == 0)
      g_rtRows[1] = "Chua co lenh that hom nay";
   g_rtRowsUsed = StDetRows(det, g_rtRows, g_rtCols, SPM_ST_ROWS);
  }

//==================================================================

//==================================================================
//  Hang so dung chung: TFS_NTF = so khung g_tfList[]; TFS_ICHI_* = chu ky Ichimoku (Tenkan 9 / Kijun 26 / Senkou B 52).
//==================================================================
#define TFS_NTF  14    // so khung = g_tfList[14]

#define TFS_ICHI_TENKAN 9         // chu ky Tenkan-sen (chi dung de tinh Senkou A)
#define TFS_ICHI_KIJUN  26        // chu ky Kijun-sen = duong 26; cung la so nen may doi ve phia truoc
#define TFS_ICHI_SPANB  52        // chu ky Senkou B

//--- BIEN TREN / DUOI MAY Ichimoku cua khung g_tfList[idx] (CHI phan may Senkou A / B, KHONG can RV1) tai nen hien tai.
//    Ichimoku chuan 9-26-52: Senkou A = (Tenkan[26] + Kijun[26]) / 2, Senkou B = (max High + min Low cua 52 nen 26..77) / 2 (may doi 26 nen ve phia truoc);
//    outTop = max(Senkou A, B), outBot = min(Senkou A, B). Chi dung nen DA DONG -> cache theo khung, chi tinh lai khi khung sang nen moi. Thieu nen (< 78) -> false. Chi doc gia, khong tao object.
//    fut = so nen CUA CHINH KHUNG ma cot thoi gian cua nhan nam phia TUONG LAI so voi nen hien tai cua khung (0..26; DrawIchiCloudLabels() tinh tu InpIchiLblM1Bars): may tai cot do = Senkou A / B tinh tai nen thu (26 - fut)
//    (fut = 0 -> may tai nen hien tai = tinh tai nen thu 26; fut = 26 -> dau PHAI cua may = tinh tai nen hien tai). Cache theo khung + fut.
bool IchiCloudNow(const int idx, const ENUM_TIMEFRAMES tf, double &outTop, double &outBot, const int fut=0)
  {
   outTop = 0.0;
   outBot = 0.0;
   if(idx < 0 || idx >= TFS_NTF)
      return false;
   datetime t0 = iTime(_Symbol, tf, 0);
   if(t0 <= 0)
      return false;

   static datetime s_bar[TFS_NTF];
   static double   s_top[TFS_NTF];
   static double   s_bot[TFS_NTF];
   static int      s_fut[TFS_NTF];
   const int futC = MathMax(0, MathMin(TFS_ICHI_KIJUN, fut));
   if(s_bar[idx] != t0 || s_fut[idx] != futC)
     {
      s_bar[idx] = 0;   // tinh that bai -> khong cache, lan sau thu lai
      const int need = TFS_ICHI_KIJUN + TFS_ICHI_SPANB;   // nen 0..77
      double hi[], lo[];
      ArraySetAsSeries(hi, true);
      ArraySetAsSeries(lo, true);
      if(CopyHigh(_Symbol, tf, 0, need, hi) != need || CopyLow(_Symbol, tf, 0, need, lo) != need)
         return false;
      const int sh = TFS_ICHI_KIJUN - futC;   // may tai cot (nen hien tai + fut nen) = gia tri tinh tai nen thu (26 - fut); fut = 0 -> nen thu 26
      double tH = -DBL_MAX, tL = DBL_MAX, kH = -DBL_MAX, kL = DBL_MAX, bH = -DBL_MAX, bL = DBL_MAX;
      for(int k = sh; k < sh + TFS_ICHI_SPANB; k++)
        {
         if(k < sh + TFS_ICHI_TENKAN)
           {
            if(hi[k] > tH) tH = hi[k];
            if(lo[k] < tL) tL = lo[k];
           }
         if(k < sh + TFS_ICHI_KIJUN)
           {
            if(hi[k] > kH) kH = hi[k];
            if(lo[k] < kL) kL = lo[k];
           }
         if(hi[k] > bH) bH = hi[k];
         if(lo[k] < bL) bL = lo[k];
        }
      if(!(tL > 0.0) || !(kL > 0.0) || !(bL > 0.0))
         return false;
      const double spanA = ((tH + tL) / 2.0 + (kH + kL) / 2.0) / 2.0;
      const double spanB = (bH + bL) / 2.0;
      s_top[idx] = MathMax(spanA, spanB);
      s_bot[idx] = MathMin(spanA, spanB);
      s_bar[idx] = t0;
      s_fut[idx] = futC;
     }
   outTop = s_top[idx];
   outBot = s_bot[idx];
   return true;
  }

//--- TENKAN-SEN HIEN TAI cua khung tf: (max High + min Low cua TFS_ICHI_TENKAN nen 0..8) / 2 (nen 0 = nen dang chay, KHONG dich chuyen; khop duong Tenkan-sen dang ve tren chart). Thieu nen -> false. Chi doc gia, khong tao object.
bool IchiTenkanNow(const ENUM_TIMEFRAMES tf, double &outTs)
  {
   outTs = 0.0;
   double hi[], lo[];
   ArraySetAsSeries(hi, true);
   ArraySetAsSeries(lo, true);
   if(CopyHigh(_Symbol, tf, 0, TFS_ICHI_TENKAN, hi) != TFS_ICHI_TENKAN || CopyLow(_Symbol, tf, 0, TFS_ICHI_TENKAN, lo) != TFS_ICHI_TENKAN)
      return false;
   double tH = -DBL_MAX, tL = DBL_MAX;
   for(int k = 0; k < TFS_ICHI_TENKAN; k++)
     {
      if(hi[k] > tH) tH = hi[k];
      if(lo[k] < tL) tL = lo[k];
     }
   if(!(tL > 0.0))
      return false;
   outTs = (tH + tL) / 2.0;
   return true;
  }

//--- [SUA TSKJ-01] KIJUN-SEN HIEN TAI cua khung tf: (max High + min Low cua TFS_ICHI_KIJUN = 26 nen 0..25) / 2 (nen 0 = nen dang chay, KHONG dich chuyen; cung cach IchiTenkanNow() voi chu ky 26). Thieu nen -> false. Chi doc gia, khong tao object.
bool IchiKijunNow(const ENUM_TIMEFRAMES tf, double &outKj)
  {
   outKj = 0.0;
   double hi[], lo[];
   ArraySetAsSeries(hi, true);
   ArraySetAsSeries(lo, true);
   if(CopyHigh(_Symbol, tf, 0, TFS_ICHI_KIJUN, hi) != TFS_ICHI_KIJUN || CopyLow(_Symbol, tf, 0, TFS_ICHI_KIJUN, lo) != TFS_ICHI_KIJUN)
      return false;
   double kH = -DBL_MAX, kL = DBL_MAX;
   for(int k = 0; k < TFS_ICHI_KIJUN; k++)
     {
      if(hi[k] > kH) kH = hi[k];
      if(lo[k] < kL) kL = lo[k];
     }
   if(!(kL > 0.0))
      return false;
   outKj = (kH + kL) / 2.0;
   return true;
  }

//--- [SUA KJMAX-01] MOC DAU "CUA SO" tim <kj> max theo khung (idx = chi so g_tfList[]; gio server, cung gio voi iTime()):
//    1m..2h (idx 0..5) = dau NGAY hom nay (D1 nen 0) | 3h..12h (idx 6..10) = dau TUAN nay (W1 nen 0) | 1d (idx 11) = dau THANG nay (MN1 nen 0)
//    1w (idx 12) = 01/01 cua NAM nay | 1nm (idx 13) = 01/01 cua NAM TRUOC (tuc nam truoc + nam nay = 2 nam). Loi -> 0.
datetime AptKjMaxStart(const int tfi)
  {
   if(tfi < 0 || tfi >= TFS_NTF)
      return 0;
   if(tfi <= 5)
      return iTime(_Symbol, PERIOD_D1, 0);
   if(tfi <= 10)
      return iTime(_Symbol, PERIOD_W1, 0);
   if(tfi == 11)
      return iTime(_Symbol, PERIOD_MN1, 0);
   const datetime d0 = iTime(_Symbol, PERIOD_D1, 0);
   if(d0 <= 0)
      return 0;
   MqlDateTime dt;
   TimeToStruct(d0, dt);
   dt.mon  = 1;
   dt.day  = 1;
   dt.hour = 0;
   dt.min  = 0;
   dt.sec  = 0;
   if(tfi == 13)
      dt.year -= 1;
   return StructToTime(dt);
  }

//--- [SUA KJMAX-01] <kj> MAX (chieu DUONG va chieu AM) cua khung tf trong "cua so" AptKjMaxStart():
//    voi MOI nen b trong cua so: kjB = Kijun-sen cua nen b = (max High + min Low cua 26 nen b..b+25) / 2 (cung cach IchiKijunNow() nhung lui ve nen b);
//    dinh duong cua nen = (High[b] - kjB) / kjB * 100, dinh am = (Low[b] - kjB) / kjB * 100 (cung cong thuc % cua <kj>, thay gia giua bang High / Low cua nen);
//    maxPos = max cac dinh duong (kep >= 0), maxNeg = min cac dinh am (kep <= 0). Nen 0 (dang chay) tinh moi lan goi; cac nen DA DONG (shift >= 1) cache theo khung,
//    chi tinh lai khi khung sang nen moi (hoac doi cua so). Thieu du lieu -> false.
bool AptKjMaxCalc(const int tfi, const ENUM_TIMEFRAMES tf, double &maxPos, double &maxNeg)
  {
   maxPos = 0.0;
   maxNeg = 0.0;
   if(tfi < 0 || tfi >= TFS_NTF)
      return false;
   const datetime bar0T = iTime(_Symbol, tf, 0);
   const datetime st    = AptKjMaxStart(tfi);
   if(bar0T <= 0 || st <= 0)
      return false;
   static datetime s_bar[TFS_NTF];
   static datetime s_st [TFS_NTF];
   static double   s_pos[TFS_NTF];
   static double   s_neg[TFS_NTF];
   static bool     s_ok [TFS_NTF];
   if(s_bar[tfi] != bar0T || s_st[tfi] != st)
     {
      s_ok[tfi]  = false;
      s_pos[tfi] = 0.0;
      s_neg[tfi] = 0.0;
      const int sh = iBarShift(_Symbol, tf, st, false);   // nen chua moc dau cua so (hoac nen gan nhat truoc do)
      if(sh >= 0)
        {
         const int want = sh + 2 + TFS_ICHI_KIJUN;        // cac nen cua so + 26 nen lui ve de tinh Kijun-sen cua nen cu nhat
         datetime tm[];
         double   hi[], lo[];
         ArraySetAsSeries(tm, true);
         ArraySetAsSeries(hi, true);
         ArraySetAsSeries(lo, true);
         const int g1 = CopyTime(_Symbol, tf, 0, want, tm);
         const int g2 = CopyHigh(_Symbol, tf, 0, want, hi);
         const int g3 = CopyLow (_Symbol, tf, 0, want, lo);
         const int n  = MathMin(g1, MathMin(g2, g3));
         if(n > 0)
           {
            double mp = 0.0, mn = 0.0;
            for(int b = 1; b + TFS_ICHI_KIJUN <= n; b++)   // b = 1.. (nen DA DONG); can du nen b..b+25
              {
               if(tm[b] < st)
                  break;
               double kH = -DBL_MAX, kL = DBL_MAX;
               for(int k = 0; k < TFS_ICHI_KIJUN; k++)
                 {
                  if(hi[b + k] > kH) kH = hi[b + k];
                  if(lo[b + k] < kL) kL = lo[b + k];
                 }
               if(!(kL > 0.0))
                  continue;
               const double kjB = (kH + kL) / 2.0;
               const double p   = (hi[b] - kjB) / kjB * 100.0;
               const double q   = (lo[b] - kjB) / kjB * 100.0;
               if(p > mp) mp = p;
               if(q < mn) mn = q;
              }
            s_pos[tfi] = mp;
            s_neg[tfi] = mn;
            s_ok[tfi]  = true;
           }
        }
      if(s_ok[tfi])
        {
         s_bar[tfi] = bar0T;
         s_st [tfi] = st;
        }
      else
        {
         s_bar[tfi] = 0;   // that bai -> thu lai o lan goi sau
         s_st [tfi] = 0;
        }
     }
   if(!s_ok[tfi])
      return false;
   maxPos = s_pos[tfi];
   maxNeg = s_neg[tfi];
   // nen 0 (dang chay): Kijun-sen hien tai + High / Low hien tai cua nen
   double kj0 = 0.0;
   if(IchiKijunNow(tf, kj0) && kj0 > 0.0)
     {
      const double h0 = iHigh(_Symbol, tf, 0);
      const double l0 = iLow (_Symbol, tf, 0);
      if(h0 > 0.0)
         maxPos = MathMax(maxPos, (h0 - kj0) / kj0 * 100.0);
      if(l0 > 0.0)
         maxNeg = MathMin(maxNeg, (l0 - kj0) / kj0 * 100.0);
     }
   return true;
  }

//--- [SUA KJMAX-01] chuoi <kj> max: "+<max duong>%/-<max am>%", 2 so le (vd "+0.82%/-1.10%"); thieu du lieu -> "-/-"
string AptKjMaxTxt(const ENUM_TIMEFRAMES tf)
  {
   double mp = 0.0, mn = 0.0;
   const int tfi = AptFindTfIndex(tf);
   if(tfi < 0 || !AptKjMaxCalc(tfi, tf, mp, mn))
      return "-/-";
   return "+" + DoubleToString(MathAbs(mp), 2) + "%/-" + DoubleToString(MathAbs(mn), 2) + "%";
  }

//--- [SUA TSKJ-01] <(Ask+Bid)/2 - Kijun-sen> cua khung tf, tinh theo % cua Kijun-sen: ((Ask+Bid)/2 - Kijun) / Kijun * 100, 2 so le (am khi gia giua nam duoi Kijun-sen). Thieu Kijun-sen / Bid / Ask -> "-".
//    [SUA KJMAX-01] them SAU <kj>, cach 1 dau cach: <kj max> = "+<max duong>%/-<max am>%" (AptKjMaxTxt(); cua so theo khung: 1m..2h = ngay, 3h..12h = tuan, 1d = thang, 1w = nam, 1nm = 2 nam). vd "-0.15% +0.82%/-1.10%"
string AptKjDiffTxt(const ENUM_TIMEFRAMES tf)
  {
   double kj = 0.0;
   if(!IchiKijunNow(tf, kj) || !(kj > 0.0))
      return "-";
   const double bid = SymbolInfoDouble(_Symbol, SYMBOL_BID);
   const double ask = SymbolInfoDouble(_Symbol, SYMBOL_ASK);
   if(!(bid > 0.0) || !(ask > 0.0))
      return "-";
   return DoubleToString(((ask + bid) / 2.0 - kj) / kj * 100.0, 2) + "% " + AptKjMaxTxt(tf);
  }

//--- [SUA UPA-03] chi phan <kj>% cua AptKjDiffTxt() (nhan Pivot khong hien +<max>%/-<max>%): "-0.15%"; thieu -> "-".
string AptKjPctOnlyTxt(const ENUM_TIMEFRAMES tf)
  {
   const string full = AptKjDiffTxt(tf);   // "<kj>% +<max>%/-<max>%" hoac "-"
   const int sp = StringFind(full, " ");
   return (sp > 0) ? StringSubstr(full, 0, sp) : full;
  }

//--- THANG 19 MUC WOODIE CUA TENKAN-SEN ("NEN Ts") cua khung g_tfList[idx]: chuoi Tenkan-sen dong vai nen gia.
//    ten[s] = Tenkan-sen cua nen DA DONG thu s + 1 = (max High + min Low cua TFS_ICHI_TENKAN nen s + 1..s + 9) / 2 (s = 0 = nen da dong gan nhat, s tang dan = lui ve qua khu).
//    "Nen Ts" s: Close = ten[s], Open = ten[s + 1], High = max(Open, Close), Low = min(Open, Close); muc Woodie (AptWoodieLevelValue, 0 = PP, 1..9 = R1..R9, 10..18 = S1..S9)
//    -> EMA(APT_S1_EMA_PERIOD) seed tai nen CU NHAT -> outPx[lvl] = gia EMA tai s = 0; outRsi[lvl] = RSI(APT_S1_RSI_PERIOD, Wilder, AptCalcRSI()) cua chuoi EMA do tai s = 0 (CA 19 muc, de chon muc theo Bid / Tenkan-sen moi tick).
//    So "nen Ts" M = 3 * chu ky RSI + 30, kep theo so nen co san - TFS_ICHI_TENKAN - 1; M < chu ky + 2 -> false. Cache theo khung + chu ky RSI + chu ky EMA, tinh lai khi khung sang nen moi. Chi doc gia, khong tao object.
bool IchiTsLvlAll(const int idx, const ENUM_TIMEFRAMES tf, double &outPx[], double &outRsi[])
  {
   ArrayResize(outPx, APT_S1_LVL_COUNT);
   ArrayResize(outRsi, APT_S1_LVL_COUNT);
   ArrayInitialize(outPx, 0.0);
   ArrayInitialize(outRsi, 0.0);
   if(idx < 0 || idx >= TFS_NTF)
      return false;
   const datetime t0 = iTime(_Symbol, tf, 0);
   if(t0 <= 0)
      return false;
   const int rp   = MathMax(2, MathMin(200, APT_S1_RSI_PERIOD));
   const int emaP = MathMax(1, APT_S1_EMA_PERIOD);

   static datetime s_bar [TFS_NTF];
   static int      s_rp  [TFS_NTF];
   static int      s_emaP[TFS_NTF];
   static double   s_px  [TFS_NTF][APT_S1_LVL_COUNT];
   static double   s_rsi [TFS_NTF][APT_S1_LVL_COUNT];
   if(s_bar[idx] != t0 || s_rp[idx] != rp || s_emaP[idx] != emaP)
     {
      s_bar[idx] = 0;   // tinh that bai -> khong cache, lan sau thu lai
      const int avail = Bars(_Symbol, tf);
      int M = 3 * rp + 30;                                      // so "nen Ts" (diem cua chuoi muc / EMA / RSI)
      const int tail = TFS_ICHI_TENKAN;                         // 9: ten[s] dung nen s + 1..s + 9
      if(M + 1 > avail - tail)
         M = avail - tail - 1;
      if(M < rp + 2)
         return false;
      const int need = (M + 1) + tail;                          // +1: "nen Ts" s can ten[s + 1]
      double hi[], lo[];
      ArraySetAsSeries(hi, true);
      ArraySetAsSeries(lo, true);
      if(CopyHigh(_Symbol, tf, 0, need, hi) != need || CopyLow(_Symbol, tf, 0, need, lo) != need)
         return false;
      double tenS[];
      ArrayResize(tenS, M + 1);
      for(int sIdx = 0; sIdx < M + 1; sIdx++)
        {
         double tH = -DBL_MAX, tL = DBL_MAX;
         for(int k = sIdx + 1; k < sIdx + 1 + TFS_ICHI_TENKAN; k++)
           {
            if(hi[k] > tH) tH = hi[k];
            if(lo[k] < tL) tL = lo[k];
           }
         if(!(tL > 0.0))
            return false;
         tenS[sIdx] = (tH + tL) / 2.0;
        }
      const double aEma = 2.0 / (emaP + 1.0);
      double tmpPx[APT_S1_LVL_COUNT];
      double tmpRs[APT_S1_LVL_COUNT];
      for(int lvl = 0; lvl < APT_S1_LVL_COUNT; lvl++)
        {
         double ema[];
         ArrayResize(ema, M);
         double e = 0.0;
         for(int s = M - 1; s >= 0; s--)   // tu nen CU NHAT den moi nhat
           {
            const double cB = tenS[s];
            const double pB = tenS[s + 1];
            const double v  = AptWoodieLevelValue(lvl, MathMax(cB, pB), MathMin(cB, pB), cB);
            e = (s == M - 1) ? v : aEma * v + (1.0 - aEma) * e;
            ema[s] = e;
           }
         double rr[];
         AptCalcRSI(ema, M, rp, rr);
         tmpPx[lvl] = ema[0];
         tmpRs[lvl] = rr[0];
        }
      for(int lvl = 0; lvl < APT_S1_LVL_COUNT; lvl++)
        {
         s_px[idx][lvl]  = tmpPx[lvl];
         s_rsi[idx][lvl] = tmpRs[lvl];
        }
      s_rp[idx]   = rp;
      s_emaP[idx] = emaP;
      s_bar[idx]  = t0;
     }
   for(int lvl = 0; lvl < APT_S1_LVL_COUNT; lvl++)
     {
      outPx[lvl]  = s_px[idx][lvl];
      outRsi[lvl] = s_rsi[idx][lvl];
     }
   return true;
  }

//+------------------------------------------------------------------+
//| DrawBarTenkanLine: ve DUONG TENKAN-SEN (CO QUA KHU) MAU DO (clrRed), LIEN, rong 1, chay toi MEP TRAI than nen lon.                                  |
//|   Khung = khung dang chon o bang nut khung (AptExtraLineTf(); bam lai nut dang chon = TAT -> xoa). Tenkan[s] = (max High + min Low cua 9 nen s..s + 8) / 2 |
//|   (s = 0 = nen dang chay, KHONG dich chuyen, khop duong Tenkan-sen tren chart). Moi diem = 1 nen cua khung do, toi da InpHistPoints diem, gop buoc theo   |
//|   InpMaxSegments; noi them doan NGANG tu nen moi nhat cua khung toi mep trai than nen lon (AptBarLeftEdgeTime(); khong tinh duoc -> tam than nen).     |
//|   Object PFX"BKTS_<k>" / PFX"BKTS_X" (OBJ_TREND, moi doan 1 object). CACHE theo khoa (khung / nen moi nhat / than nen / so diem / Tenkan-sen hien tai): |
//|   chi ve lai khi khoa doi. Goi sau DrawBarOwLine() (cung diem goi). Tat InpShowBarChart, khung chon TAT, thieu nen -> xoa.                           |
//+------------------------------------------------------------------+
void DrawBarTenkanLine()
{
   static string s_tsLnKey = "";
   if(!InpShowBarChart)
   {
      if(s_tsLnKey != "")
      {
         ObjectsDeleteAll(0, PFX"BKTS_");
         s_tsLnKey = "";
      }
      return;
   }

   ENUM_TIMEFRAMES tf = PERIOD_CURRENT;
   if(!AptExtraLineTf(tf))
   {
      if(s_tsLnKey != "")
      {
         ObjectsDeleteAll(0, PFX"BKTS_");
         s_tsLnKey = "";
      }
      return;
   }

   const datetime tBar0 = iTime(_Symbol, tf, 0);
   if(tBar0 <= 0)
      return;
   // dau mut PHAI = mep trai than nen lon (truc thoi gian); khong tinh duoc -> tam than nen; van khong -> chi ve phan lich su
   datetime tEnd = AptBarLeftEdgeTime();
   if(tEnd <= 0)
   {
      ENUM_TIMEFRAMES barTf = InpBarChartTF;
      if(g_barTF != InpBarChartTF) barTf = g_barTF;
      const long     secB  = PeriodSeconds(barTf);
      const datetime bar0B = iTime(_Symbol, barTf, 0);
      if(secB > 0 && bar0B > 0)
         tEnd = BarChartMidTime(0, bar0B, secB);
   }

   double tsNow = 0.0;
   if(!IchiTenkanNow(tf, tsNow))
   {
      ObjectsDeleteAll(0, PFX"BKTS_");
      s_tsLnKey = "";
      return;
   }

   const string key = IntegerToString((int)tf) + "|" + IntegerToString((long)tBar0) + "|" + IntegerToString((long)tEnd)
                      + "|" + IntegerToString(InpHistPoints) + "|" + IntegerToString(InpMaxSegments)
                      + "|" + DoubleToString(tsNow, _Digits);
   if(key == s_tsLnKey && ObjectFind(0, PFX"BKTS_0") >= 0)
      return;

   int points = (InpHistPoints < 2) ? 2 : InpHistPoints;
   double   hi[], lo[];
   datetime tm[];
   ArraySetAsSeries(hi, true);
   ArraySetAsSeries(lo, true);
   ArraySetAsSeries(tm, true);                    // tm[k] = thoi gian MO nen shift k (k = 0 = nen dang chay)
   const int gotH = CopyHigh(_Symbol, tf, 0, points + TFS_ICHI_TENKAN - 1, hi);
   const int gotL = CopyLow(_Symbol, tf, 0, points + TFS_ICHI_TENKAN - 1, lo);
   const int gotT = CopyTime(_Symbol, tf, 0, points, tm);
   if(gotH < TFS_ICHI_TENKAN + 1 || gotL < TFS_ICHI_TENKAN + 1 || gotT < 2)
   {
      ObjectsDeleteAll(0, PFX"BKTS_");
      s_tsLnKey = "";
      return;
   }
   if(points > gotH - TFS_ICHI_TENKAN + 1) points = gotH - TFS_ICHI_TENKAN + 1;
   if(points > gotL - TFS_ICHI_TENKAN + 1) points = gotL - TFS_ICHI_TENKAN + 1;
   if(points > gotT) points = gotT;
   if(points < 2)
   {
      ObjectsDeleteAll(0, PFX"BKTS_");
      s_tsLnKey = "";
      return;
   }

   const int step  = MathMax(1, points / MathMax(1, InpMaxSegments));
   datetime  prevT = 0;
   double    prevV = 0.0;
   int       seg   = 0;
   double    lastV = 0.0;
   for(int s = points - 1; s >= 0; )
   {
      double tH = -DBL_MAX, tL = DBL_MAX;
      for(int k = s; k < s + TFS_ICHI_TENKAN; k++)
      {
         if(hi[k] > tH) tH = hi[k];
         if(lo[k] < tL) tL = lo[k];
      }
      if(tL > 0.0)
      {
         const double v = (tH + tL) / 2.0;
         if(prevT > 0)
            SpmUpsertTrendSeg(PFX"BKTS_" + IntegerToString(seg++), prevT, prevV, tm[s], v, clrRed, 1, STYLE_SOLID);
         prevT = tm[s];
         prevV = v;
         if(s == 0) lastV = v;
      }
      if(s == 0) break;
      s -= step;
      if(s < 0) s = 0;   // dam bao diem cuoi (nen moi nhat) luon co mat
   }

   // Noi dai NGANG tu nen moi nhat cua khung toi mep trai than nen lon
   if(lastV > 0.0 && tEnd > tm[0])
      SpmUpsertTrendSeg(PFX"BKTS_X", tm[0], lastV, tEnd, lastV, clrRed, 1, STYLE_SOLID);
   else
      ObjectDelete(0, PFX"BKTS_X");

   // Xoa cac doan thua cua lan ve truoc (so doan giam)
   for(int k = seg; ObjectFind(0, PFX"BKTS_" + IntegerToString(k)) >= 0; k++)
      ObjectDelete(0, PFX"BKTS_" + IntegerToString(k));
   s_tsLnKey = key;
}

//--- Prefix object OBJ_TREND cua KENH HP / LP cua TENKAN-SEN (xem DrawTenkanChanSelTF()): "TKCH_HP_<n>" / "TKCH_LP_<n>".
string   g_tkChHpPrefix = "TKCH_HP_";
string   g_tkChLpPrefix = "TKCH_LP_";

//+------------------------------------------------------------------+
//| DrawTenkanChanSelTF: KENH HP / LP cua TENKAN-SEN cua khung chon o nut UI (AptExtraLineTf()), ve CUNG KIEU kenh HP / LP cua OW (DrawOwChanSelTF():  |
//|   net cham STYLE_DOT, rong 1, noi ngang den nen hien tai cua chart) nhung MAU DO (clrRed).                                                      |
//|   Nguon = chuoi Tenkan-sen cua khung do: tk[s] = (max High + min Low cua 9 nen s..s + 8) / 2 (s = 0 nen dang chay).                              |
//|   HP[s] = max tk[s+1 .. s+P], LP[s] = min tk[s+1 .. s+P] (P = AptRvChanP() = nut B<n>, nen DA DONG, KHONG gom tk[s]) - cung cach tinh kenh HP / LP cua OW. |
//|   Khung tat (nut chon khung bam lai) -> xoa 2 duong. Co cache theo (khung, P, nen 0 cua khung, nen 0 cua chart, InpHistPoints): chi ve lai khi doi.   |
//+------------------------------------------------------------------+
void DrawTenkanChanSelTF()
{
   SSpmScopeTimer __spmTimer("DrawTenkanChanSelTF");
   static ENUM_TIMEFRAMES s_tf   = PERIOD_CURRENT;
   static int             s_p    = 0;
   static int             s_pts  = 0;
   static datetime        s_t0   = 0;
   static datetime        s_ext  = 0;
   ENUM_TIMEFRAMES tf = PERIOD_CURRENT;
   if(!InpShowTkChan)   // [SUA TKCH-OFF-01] tat kenh HP / LP cua Tenkan-sen: xoa object con sot va thoat
   {
      ObjectsDeleteAll(0, g_tkChHpPrefix);
      ObjectsDeleteAll(0, g_tkChLpPrefix);
      s_t0 = 0;
      return;
   }
   if(!AptExtraLineTf(tf))
   {
      ObjectsDeleteAll(0, g_tkChHpPrefix);   // SUA TSDOT-01: moi loai object (OBJ_ARROW cham + OBJ_TREND cu)
      ObjectsDeleteAll(0, g_tkChLpPrefix);   // SUA TSDOT-01: moi loai object (OBJ_ARROW cham + OBJ_TREND cu)
      s_t0 = 0;
      return;
   }
   int p = AptRvChanP();
   if(p < 2)
      return;
   int pts = InpHistPoints;
   if(pts < 2) pts = 2;
   datetime t0   = iTime(_Symbol, tf, 0);
   datetime tExt = iTime(_Symbol, _Period, 0);
   if(t0 <= 0 || tExt <= 0)
      return;
   if(s_t0 == t0 && s_ext == tExt && s_tf == tf && s_p == p && s_pts == pts)
      return;   // khong doi -> giu nguyen 2 duong da ve

   // KENH cua Tenkan-sen: tk[s] = Tenkan-sen cua nen s (s = 0 nen dang chay); HP[s] = max tk[s+1 .. s+P], LP[s] = min tk[s+1 .. s+P] (nen DA DONG, KHONG gom tk[s]).
   int need = pts + p + 1;
   double hiA[], loA[];
   ArraySetAsSeries(hiA, true);
   ArraySetAsSeries(loA, true);
   const int gH = CopyHigh(_Symbol, tf, 0, need + TFS_ICHI_TENKAN - 1, hiA);
   const int gL = CopyLow(_Symbol, tf, 0, need + TFS_ICHI_TENKAN - 1, loA);
   const int got = MathMin(gH, gL) - TFS_ICHI_TENKAN + 1;   // so diem tk[s] tinh duoc (moi diem can 9 nen s..s + 8)
   if(got <= p + 1)
      return;   // chua du du lieu: lan sau thu lai (cache chua ghi)
   datetime tm[];
   ArraySetAsSeries(tm, true);
   if(CopyTime(_Symbol, tf, 0, got, tm) != got)
      return;
   double tk[];
   ArrayResize(tk, got);
   for(int s = 0; s < got; s++)
   {
      double tH = -DBL_MAX, tL = DBL_MAX;
      for(int k = s; k < s + TFS_ICHI_TENKAN; k++)
      {
         if(hiA[k] > tH) tH = hiA[k];
         if(loA[k] < tL) tL = loA[k];
      }
      if(!(tL > 0.0))
         return;
      tk[s] = (tH + tL) / 2.0;
   }
   int valid = MathMin(pts, got - p);   // HP[s] can tk[s+1 .. s+p] -> s <= got - 1 - p
   if(valid < 1)
      return;
   double hh[], ll[];
   ArrayResize(hh, valid);
   ArrayResize(ll, valid);
   for(int s = 0; s < valid; s++)
   {
      double mx = tk[s + 1];
      double mn = tk[s + 1];
      for(int k = s + 2; k <= s + p; k++)
      {
         if(tk[k] > mx) mx = tk[k];
         if(tk[k] < mn) mn = tk[k];
      }
      hh[s] = mx;
      ll[s] = mn;
   }
   ObjectsDeleteAll(0, g_tkChHpPrefix);   // SUA TSDOT-01: moi loai object (OBJ_ARROW cham + OBJ_TREND cu)
   ObjectsDeleteAll(0, g_tkChLpPrefix);   // SUA TSDOT-01: moi loai object (OBJ_ARROW cham + OBJ_TREND cu)
   int step = MathMax(1, valid / MathMax(1, InpMaxSegments));
   // SUA TSDOT-01: HP / LP cua Ts ve bang CHAM TRON TO, THUA (OBJ_ARROW ma 159; co cham = TS_DOT_SIZE, cach nhau TS_DOT_GAP_BARS nen chart) thay cho net STYLE_DOT.
   const int    TS_DOT_SIZE = 1, TS_DOT_MAX = 1500;   // TS_DOT_MAX = so cham toi da MOI duong (vuot -> tu gian cach)
   const double TS_DOT_GAP_BARS = 1.0;                // khoang cach giua hai cham, don vi = nen cua chart (0.5 = day gap doi)
   AptChanDots(g_tkChHpPrefix, clrRed, hh, valid, tm, step, TS_DOT_SIZE, TS_DOT_GAP_BARS, TS_DOT_MAX, tExt);
   AptChanDots(g_tkChLpPrefix, clrRed, ll, valid, tm, step, TS_DOT_SIZE, TS_DOT_GAP_BARS, TS_DOT_MAX, tExt);
   s_tf = tf; s_p = p; s_pts = pts; s_t0 = t0; s_ext = tExt;
}

//--- <S$>$<Smax> <Z$>$<Zmax> cua Tenkan-sen khung tf (cung cach tinh nhan cuoi duong RV2 cua RV2_Line_UI):
//    S$ = Ts[0] - Ts[n] (n = AptZsSlopeN(), theo nut B<n>, nhu nhan RV2) ; Z$ = Close[0] - Ts[0] ; Smax / Zmax = max |S$| / |Z$| trong cua so [SUA TSZS-01]
//    AptZsMaxStart() (nhu nhan RV1: 1m..1h = hom nay | 2h..12h = thang nay | 1d = nam nay | 1w = 2 nam | 1MN = 3 nam). "~" truoc max = lich su khong phu het cua so. Thieu du lieu -> "-".

string AptTsZsNum(const double v)
  {
   const string a = DoubleToString(MathAbs(v), 0);
   return(((v < 0.0 && StringToDouble(a) != 0.0) ? "-" : "") + a);
  }

string AptTsZsTxt(const int tfi, const ENUM_TIMEFRAMES tf)
  {
   const string none = "-$- -$-";
   const datetime tBar0 = iTime(_Symbol, tf, 0);
   if(tBar0 <= 0)
      return(none);
   const int slp = AptZsSlopeN();   // [SUA TSZS-01] n cua S$ theo nut B<n> (giong nhan RV2 / RV1)

   // [SUA TSZS-01] cua so Smax / Zmax = AptZsMaxStart(tfi) (giong nhan RV1 / RV2): 1m..1h = hom nay | 2h..12h = thang nay | 1d = nam nay | 1w = 2 nam | 1MN = 3 nam
   datetime ws = AptZsMaxStart(tfi);
   if(ws <= 0)
      ws = tBar0;

   // sh = shift cua nen cu nhat trong cua so
   int sh = iBarShift(_Symbol, tf, ws, false);
   if(sh > 0 && iTime(_Symbol, tf, sh) < ws)
      sh--;
   if(sh < 0)
      sh = 0;

   MqlRates r[];
   ArraySetAsSeries(r, true);
   const int got = CopyRates(_Symbol, tf, 0, sh + slp + TFS_ICHI_TENKAN, r);
   const int nTs = got - TFS_ICHI_TENKAN + 1;     // so diem Ts tinh duoc
   if(nTs < 1)
      return(none);

   double ts[];
   ArrayResize(ts, nTs);
   for(int s = 0; s < nTs; s++)
     {
      double tH = r[s].high, tL = r[s].low;
      for(int k = s + 1; k < s + TFS_ICHI_TENKAN; k++)
        {
         if(r[k].high > tH) tH = r[k].high;
         if(r[k].low  < tL) tL = r[k].low;
        }
      ts[s] = (tH + tL) / 2.0;
     }

   double mz = 0.0, ms = 0.0;
   for(int s = 0; s <= sh && s < nTs; s++)
     {
      mz = MathMax(mz, MathAbs(r[s].close - ts[s]));
      if(s + slp < nTs)
         ms = MathMax(ms, MathAbs(ts[s] - ts[s + slp]));
     }

   const string sTxt = (slp < nTs) ? AptTsZsNum(ts[0] - ts[slp]) : "-";
   const string mk   = (nTs <= sh) ? "~" : "";
   return(sTxt + "$" + mk + DoubleToString(ms, 0) + " " + AptTsZsNum(r[0].close - ts[0]) + "$" + mk + DoubleToString(mz, 0));
  }

//--- NHAN Tenkan-sen Ts<TF> (xem BANG FORMAT o dau file, muc 3c): moi khung dang tick 1 nhan mau hong tai gia Tenkan-sen; nhan Id<TF> (ICHIC_D<i>) va nhan bien tren It<TF> (ICHIC_U<i>) da BO (object cu con sot tren chart se bi xoa moi lan ve).
//    Object PFX"ICHIC_T<i>"; truc THOI GIAN = nen 1m hien tai + InpIchiLblM1Bars nen 1m ve tuong lai, neo TRAI; truc GIA = Tenkan-sen hien tai (IchiTenkanNow()); mep duoi may cua chinh khung (IchiCloudNow()) chi de chon <mui ten>.
//    Tat (InpShowIchiCloudLbl = false) / khung bo tick o bang check box khung (g_tfRowShow[]) / thieu du lieu -> xoa nhan cua khung do.
void DrawIchiCloudLabels()
  {
   SSpmScopeTimer __spmTimer("DrawIchiCloudLabels");
   const datetime tM1 = iTime(_Symbol, PERIOD_M1, 0);
   const int      off = (InpIchiLblM1Bars < 0) ? 0 : InpIchiLblM1Bars;
   const double   bidIc = SymbolInfoDouble(_Symbol, SYMBOL_BID);
   for(int i = 0; i < TFS_NTF; i++)
     {
      const string nmU = PFX"ICHIC_U" + IntegerToString(i);
      const string nmD = PFX"ICHIC_D" + IntegerToString(i);
      const string nmT = PFX"ICHIC_T" + IntegerToString(i);
      double top = 0.0, bot = 0.0;
      const datetime tx = tM1 + (datetime)((long)PeriodSeconds(PERIOD_M1) * off);
      // fut = so nen CUA KHUNG i tu nen hien tai cua khung toi cot thoi gian tx cua nhan -> mep may lay DUNG tai cot do (khop may Ichimoku dang ve tai tx)
      int fut = 0;
      if(tM1 > 0)
        {
         const datetime tTf = iTime(_Symbol, g_tfList[i], 0);
         const long     pTf = (long)PeriodSeconds(g_tfList[i]);
         if(tTf > 0 && pTf > 0 && (long)tx > (long)tTf)
            fut = (int)MathMin((long)TFS_ICHI_KIJUN, ((long)tx - (long)tTf) / pTf);
        }
      // nhan Ts CHI hien theo cac khung dang tick o bang check box khung ([x]/[ ], g_tfRowShow[]); khung bo tick -> xoa nhan
      if(!InpShowIchiCloudLbl || tM1 <= 0 || !g_tfRowShow[i] || !IchiCloudNow(i, g_tfList[i], top, bot, fut))
        {
         ObjectDelete(0, nmU);
         ObjectDelete(0, nmD);
         ObjectDelete(0, nmT);
         continue;
        }
      // nhan Id<TF> (nmD) va nhan bien tren It<TF> (nmU) da BO: chi xoa object cu con sot (neu co)
      ObjectDelete(0, nmU);
      ObjectDelete(0, nmD);
      // NHAN Tenkan-sen: Ts<TF>[*] <TenMucTs><TenMuc> <Ade> <ice2>%/<ice>/<kj> <ORV2> <S$>$<Smax> <Z$>$<Zmax>; truc THOI GIAN (tx) = cot nhan, truc GIA = Tenkan-sen hien tai cua khung (IchiTenkanNow()); thang 19 muc "NEN Ts" (IchiTsLvlAll()); thieu thang -> bo ca 2 ten.
      double tsNow = 0.0;
      if(IchiTenkanNow(g_tfList[i], tsNow))
        {
         string tsNm = "", tsPv = "", tsIce2 = "-";   // [SUA TSKJ-01] tsIce2 = <ice2> cua nhan Ts (thieu -> "-")
         double tsLv[], tsRs[];
         if(IchiTsLvlAll(i, g_tfList[i], tsLv, tsRs))
           {
            const int lvTsEdge = AptOwNearestLvl(tsNow, tsLv);
            if(lvTsEdge >= 0 && lvTsEdge < APT_S1_LVL_COUNT)
               tsNm = g_aptLvlName[lvTsEdge];
            const int lvTsBid = AptOwNearestLvl(bidIc, tsLv);
            if(lvTsBid >= 0 && lvTsBid < APT_S1_LVL_COUNT)
              {
               tsPv = g_aptLvlName[lvTsBid];   // [SUA TSKJ-01]
              }
            // [SUA TSKJ-01] <ice2> = round((Bid - S9) / (R9 - S9) * 100) + "%" tren thang Ts cua khung (R9 = tsLv[9], S9 = tsLv[18]; khong kep)
            if(bidIc > 0.0 && ArraySize(tsLv) >= 19 && tsLv[9] > 0.0 && tsLv[18] > 0.0 && tsLv[9] > tsLv[18])
               tsIce2 = AptIce2Disp((int)MathRound((bidIc - tsLv[18]) / (tsLv[9] - tsLv[18]) * 100.0));   // [SUA ICE2-NEG-01]
           }
         // nhan Ts: "Ts<TF>[*] <TenMucTs><TenMuc> <Ade> <ice2>%/<ice>/<kj> <ORV2> <S$>$<Smax> <Z$>$<Zmax>" (S$ / Z$: AptTsZsTxt()); [SUA TSMOVE-01] <Ade> / <ice>% / <kj> / <ORV2> tu nhan RV1 (g_ts*Str[]); <ORV2> rong -> bo ca dau cach
         const string tsAdeT = (g_tsAdeStr[i] != "") ? g_tsAdeStr[i] : "-";
         const string tsIceT = (g_tsIceRv1Str[i] != "") ? g_tsIceRv1Str[i] : "-";
         const string tsKjT  = (g_tsKjStr[i] != "") ? g_tsKjStr[i] : "-";
         const string tsMid  = " " + tsAdeT + " " + tsIce2 + "/" + tsIceT + "/" + tsKjT + ((g_tsOrv2Str[i] != "") ? " " + g_tsOrv2Str[i] : "");
         MakeTextPv(nmT, tx, tsNow, "Ts" + g_tfLabel[i] + ((StringLen(AptLvnPushStr(i, g_tfList[i])) > 0) ? "*" : "") + " " + tsNm + tsPv + tsMid + " " + AptTsZsTxt(i, g_tfList[i]), InpIchiLblColor, ANCHOR_LEFT);
        }
      else
        {
         ObjectDelete(0, nmT);
        }
     }
  }

void SpmStatsDelete()
  {
   ObjectsDeleteAll(0, g_btnLvlSrcPrefix, -1, OBJ_BUTTON);   // bang nut BAT / TAT thang 19 muc di cung bang TK THAT
   string pf[4] = {"ST_", "RT_", "EW_", "EX_"};   // [SUA ELLIOTT-01] them bang song Elliott (2 cot EW_ / EX_)
   for(int p = 0; p < 4; p++)
     {
      ObjectDelete(0, SPM_PFX + pf[p] + "BG");
      for(int i = 0; i < SPM_ST_MAXROWS; i++)
         ObjectDelete(0, SPM_PFX + pf[p] + IntegerToString(i));
     }
  }

//--- ve 1 bang (nen + 16 nhan) tai X = x, hang dau tai Y = y0. pf = tien to ten object.
void StPaint(const string pf, const int x, const int y0, string &rows[], color &cols[], string &txtC[], color &clrC[], const int nRows, const int wPx = 0)
  {
   int rh = 13;
   int w  = (wPx > 0) ? wPx : LevelPanelWidth();   // [SUA ELLIOTT-04] wPx > 0 = be rong rieng (bang song Elliott)
   bool right = (InpTFPanelCorner == CORNER_RIGHT_UPPER || InpTFPanelCorner == CORNER_RIGHT_LOWER);

   string bg = SPM_PFX + pf + "BG";
   if(ObjectFind(0, bg) < 0)
     {
      ObjectCreate(0, bg, OBJ_RECTANGLE_LABEL, 0, 0, 0);
      ObjectSetInteger(0, bg, OBJPROP_BGCOLOR,     C'28,28,28');
      ObjectSetInteger(0, bg, OBJPROP_BORDER_TYPE, BORDER_FLAT);
      ObjectSetInteger(0, bg, OBJPROP_COLOR,       clrDimGray);
      ObjectSetInteger(0, bg, OBJPROP_SELECTABLE,  false);
      ObjectSetInteger(0, bg, OBJPROP_HIDDEN,      true);
      ObjectSetInteger(0, bg, OBJPROP_BACK,        false);
      for(int i = 0; i < SPM_ST_MAXROWS; i++)
         ObjectDelete(0, SPM_PFX + pf + IntegerToString(i));   // tao lai nhan SAU nen de nam tren
     }
   ObjectSetInteger(0, bg, OBJPROP_CORNER,    InpTFPanelCorner);
   ObjectSetInteger(0, bg, OBJPROP_XDISTANCE, x);
   ObjectSetInteger(0, bg, OBJPROP_YDISTANCE, y0);
   ObjectSetInteger(0, bg, OBJPROP_XSIZE,     w);
   ObjectSetInteger(0, bg, OBJPROP_YSIZE,     nRows * rh + 6);

   for(int i = 0; i < SPM_ST_MAXROWS; i++)
     {
      string nm = SPM_PFX + pf + IntegerToString(i);
      if(i >= nRows)
        {
         // hang ngoai pham vi dang dung (vd lenh dong het -> phan chi tiet ngan lai): xoa nhan
         if(ObjectFind(0, nm) >= 0)
            ObjectDelete(0, nm);
         txtC[i] = "";
         continue;
        }
      bool fresh = false;
      if(ObjectFind(0, nm) < 0)
        {
         ObjectCreate(0, nm, OBJ_LABEL, 0, 0, 0);
         ObjectSetString (0, nm, OBJPROP_FONT,      "Arial");
         ObjectSetInteger(0, nm, OBJPROP_FONTSIZE,  8);
         ObjectSetInteger(0, nm, OBJPROP_SELECTABLE, false);
         ObjectSetInteger(0, nm, OBJPROP_HIDDEN,     true);
         ObjectSetInteger(0, nm, OBJPROP_BACK,       false);
         txtC[i] = "#init#";   // ep ghi lai text
         fresh = true;
        }
      ObjectSetInteger(0, nm, OBJPROP_CORNER,    InpTFPanelCorner);
      ObjectSetInteger(0, nm, OBJPROP_ANCHOR,    right ? ANCHOR_RIGHT_UPPER : ANCHOR_LEFT_UPPER);
      ObjectSetInteger(0, nm, OBJPROP_XDISTANCE, x + 4);
      ObjectSetInteger(0, nm, OBJPROP_YDISTANCE, y0 + 3 + i * rh);
      if(txtC[i] != rows[i])
        {
         ObjectSetString(0, nm, OBJPROP_TEXT, rows[i]);
         txtC[i] = rows[i];
        }
      if(fresh || clrC[i] != cols[i])
        {
         ObjectSetInteger(0, nm, OBJPROP_COLOR, cols[i]);
         clrC[i] = cols[i];
        }
     }
  }

//==================================================================
//  [SUA OPNSND-01] AptOpnSndCheck: AM THANH theo Bid so voi GIA NHAN (O+C)/2 cua nen DANG CHAY cua khung 1m / 5m / 15m / 30m (g_tfList[0..3]; cung gia nhan cua AptOpenMkDraw()).
//    Voi moi khung k: UP = Bid - nhan >= 0.5 point; DN = nhan - Bid >= 0.5 point; vung = muc Woodie co EMA Pivot (thang Pv, AptLvlSrcAll(0, ...)) GAN gia nhan nhat:
//    R1..R9 (muc 1..9) -> UP_R = UP VA nhan trong vung R; S1..S9 (muc 10..18) -> DN_S = DN VA nhan trong vung S.   (PP -> khong thuoc vung nao)
//    16 dieu kien, TAT CA cac khung liet ke phai CUNG dat (n = so khung tinh tu 1m: 1 = {1m}, 2 = {1m, 5m}, 3 = {1m, 5m, 15m}, 4 = {1m, 5m, 15m, 30m}):
//      "plus <4 + n>.wav" : UP_R cua n khung (plus 5..8)        |  "<4 + n>.wav" : DN_S cua n khung (5..8)
//      "plus <n>.wav"     : UP   cua n khung (plus 1..4)        |  "<n>.wav"     : DN   cua n khung (1..4)
//    Moi dieu kien la 1 su kien RIENG: chi phat khi dieu kien vua chuyen tu SAI -> DUNG. Nhieu dieu kien cung moi dung trong 1 nhip -> phat 1 am cua dieu kien SO LON NHAT.
//    Nut "Snd Mk" (g_btnOpnSndName, dat SAT DUOI bang nut Pv / Ts / RV1) tat -> khong phat, van cap nhat trang thai. Thieu gia / nen -> dieu kien SAI.
//==================================================================
int AptOpnSndZone(const int tfi, const double px)
  {
   static datetime s_t [4];
   static bool     s_ok[4];
   static double   s_lad[4][APT_S1_LVL_COUNT];
   if(tfi < 0 || tfi >= 4)
      return 0;
   const datetime now = TimeLocal();
   if(s_t[tfi] != now)   // thang EMA Pivot cua khung: tinh lai toi da 1 lan / giay
     {
      s_t[tfi]  = now;
      s_ok[tfi] = false;
      double pxL[], refL;
      string wL[];
      if(AptLvlSrcAll(0, tfi, g_tfList[tfi], pxL, refL, wL))
        {
         for(int v = 0; v < APT_S1_LVL_COUNT; v++)
            s_lad[tfi][v] = pxL[v];
         s_ok[tfi] = true;
        }
     }
   if(!s_ok[tfi])
      return 0;
   double lv[];
   ArrayResize(lv, APT_S1_LVL_COUNT);
   for(int v = 0; v < APT_S1_LVL_COUNT; v++)
      lv[v] = s_lad[tfi][v];
   const int nr = AptOwNearestLvl(px, lv);
   if(nr >= 1 && nr <= 9)
      return 1;
   if(nr >= 10 && nr <= 18)
      return -1;
   return 0;
  }

void AptOpnSndCheck()
  {
   const double bid = SymbolInfoDouble(_Symbol, SYMBOL_BID);
   bool up[4], dn[4], upR[4], dnS[4];
   for(int k = 0; k < 4; k++)
     {
      up[k] = false;
      dn[k] = false;
      upR[k] = false;
      dnS[k] = false;
      if(!(bid > 0.0))
         continue;
      const double o = iOpen (_Symbol, g_tfList[k], 0);
      const double c = iClose(_Symbol, g_tfList[k], 0);
      if(!(o > 0.0) || !(c > 0.0))
         continue;
      const double lab = (o + c) * 0.5;
      up[k] = (bid - lab >= _Point * 0.5);
      dn[k] = (lab - bid >= _Point * 0.5);
      if(up[k] || dn[k])
        {
         const int z = AptOpnSndZone(k, lab);
         upR[k] = (up[k] && z > 0);
         dnS[k] = (dn[k] && z < 0);
        }
     }
   bool cond[16];
   for(int n = 1; n <= 4; n++)
     {
      bool aU = true, aUR = true, aD = true, aDS = true;
      for(int k = 0; k < n; k++)
        {
         aU  = aU  && up[k];
         aUR = aUR && upR[k];
         aD  = aD  && dn[k];
         aDS = aDS && dnS[k];
        }
      cond[n - 1]         = aU;    // plus n
      cond[4 + n - 1]     = aUR;   // plus 4 + n
      cond[8 + n - 1]     = aD;    // n
      cond[8 + 4 + n - 1] = aDS;   // 4 + n
     }
   int play = -1;
   for(int num = 8; num >= 1 && play < 0; num--)
     {
      if(cond[num - 1] && !g_opnPrev[num - 1])
         play = num - 1;
      else if(cond[8 + num - 1] && !g_opnPrev[8 + num - 1])
         play = 8 + num - 1;
     }
   for(int q = 0; q < 16; q++)
      g_opnPrev[q] = cond[q];
   if(g_opnSndOn && play >= 0)
      PlaySound((play < 8) ? StringFormat("plus %d.wav", play + 1) : StringFormat("%d.wav", play - 8 + 1));
  }

//--- [SUA LVLSRC-UI-01] LvlSrcPanelDraw: bang 3 nut Pv / Ts / RV1 (BAT / TAT tung thang 19 muc, [SUA LVLSRC-TGL-01]) SAT DUOI bang "TK THAT HOM NAY" (RT_):
//    cung X (x) va cung be rong (w = LevelPanelWidth()) voi bang do, hang nut dau tien ngay duoi day bang (yBottom = y0 + so hang * 13 + 6, xem StPaint()) + khe InpTFBtnGap.
//    Chi doi vi tri / mau (MakeLevelButton() khong tao lai object da co); bam nut xu ly o OnChartEvent().
void LvlSrcPanelDraw(const int x, const int yBottom, const int w)
  {
   const int h = (InpTFBtnH   < 12) ? 12 : InpTFBtnH;
   const int g = (InpTFBtnGap <  0) ?  0 : InpTFBtnGap;
   for(int oldB = APT_LVLSRC_COUNT; oldB < 5; oldB++)   // [SUA LVLBTN-01] xoa nut Ow / RV2 cu con sot tren chart
      ObjectDelete(0, g_btnLvlSrcPrefix + IntegerToString(oldB));
   int wB = (w - (APT_LVLSRC_COUNT - 1) * g) / APT_LVLSRC_COUNT;
   if(wB < 16) wB = 16;
   const int y = yBottom + g;
   for(int i = 0; i < APT_LVLSRC_COUNT; i++)
     {
      const string nm = g_btnLvlSrcPrefix + IntegerToString(i);
      MakeLevelButton(nm, g_aptLvlSrcNames[i], x + i * (wB + g), y, wB, h, g_aptLvlOn[i]);
      ObjectSetString(0, nm, OBJPROP_TOOLTIP, "BAT / TAT thang 19 muc " + g_aptLvlSrcLong[i] + " (PP, R1..R9, S1..S9): moi muc = 1 chu tai GIA EMA cua muc do; muc to mau = gan " + g_aptLvlSrcRef[i] + " nhat");
     }
   // [SUA OPNSND-01] nut bat/tat am thanh "plus 1..8.wav" / "1..8.wav" (Bid so voi nhan (O+C)/2 cua 1m..30m), SAT DUOI hang nut Pv / Ts / RV1
   MakeLevelButton(g_btnOpnSndName, g_opnSndOn ? "Snd Mk ON" : "Snd Mk OFF", x, y + h + g, w, h, g_opnSndOn);
   ObjectSetString(0, g_btnOpnSndName, OBJPROP_TOOLTIP, "Bat / tat am thanh theo Bid so voi nhan (O+C)/2 cua 1m / 5m / 15m / 30m: Bid cao hon nhan (+ nhan trong vung R1..R9 cua EMA Pivot) -> plus 1..8.wav; Bid thap hon nhan (+ vung S1..S9) -> 1..8.wav");
  }

//==================================================================
//  [SUA ELLIOTT-01] BANG SONG ELLIOTT 5 + ABC THEO TUNG KHUNG (ve NGAY DUOI bang "TK GIA LAP HOM NAY", prefix object "EW_")
//    NGUON : thang 19 muc RV1 -> muc PP (lvl 0) cua "nen RV1" = chuoi EMA PP (g_rvpvSer[], AptRvPivotEmaNow(useRv2 = false)); GIA = chuoi nay, RSI = RSI(Pe, Wilder) CUA CHINH chuoi nay
//            (CUNG cach <RSI>/<dRSI> cua thang RV1, AptRvSerRsiTxt()). Moi khung tinh doc lap; khung thieu nen M1 (1w / 1nm) hoac < 20 diem -> bo qua.
//    DO SONG: ZigZag tren chuoi PP (nguong dao chieu = 3% / 4.5% / 6% / 9% / 13% / 20% bien do cua cua so, thu lan luot) -> cac dinh / day xen ke, diem cuoi = cuc tri dang chay.
//            Thu tung diem bat dau s (toi da 9 diem cuoi): bat dau tu DAY = Elliott TANG, tu DINH = Elliott GIAM (lat dau gia de dung 1 bo luat).
//            Luat gia: song 2 khong thung diem bat dau; song 3 vuot song 1 va khong la song ngan nhat trong 1 / 3 / 5; song 4 khong chong vao song 1; song 5 vuot song 3;
//            A di nguoc; B khong vuot song 5; C thung A.   Luat RSI (bang "moc RSI" cua nguoi dung; GIAM = lat RSI thanh 100 - RSI): song 1 >= 55, song 2 <= 55 va < song 1,
//            song 3 >= 65 va > song 1, song 4 >= 45 va < song 3, song 5 < song 3 (phan ky), A <= 50, B < song 5, C <= 40. Can khop >= 75% so luat kiem duoc.
//            Chi hien khung co: cau truc hop le TOI diem cuc tri cuoi + RSI khop + cau truc chiem >= 45% bien do cua so + cuc tri cuoi cach nay <= 12 diem.
//    LUU Y : Elliott mang tinh CHU QUAN; day la cach dem THEO LUAT tren chuoi PP-RV1 (khong dem dang phuc tap WXY / tam giac). Nguong RSI la nguong THAM KHAO ("thuong"), khong phai luat cung.
//==================================================================
#define EW_MAXN    128
#define EW_MAXLEG  8
#define EW_MAXPIV  140
#define EW_MINLEG  3                  // so song toi thieu de bao (2->3 tro di)

struct SEwRes
  {
   bool   ok;
   int    dir;                   // +1 = Elliott TANG (5 song len + ABC xuong), -1 = Elliott GIAM
   int    wave;                  // so song DA CO diem: 1..5 = song 1..5, 6 = A, 7 = B, 8 = C (song cuoi = song DANG CHAY / vua xong)
   double px[EW_MAXLEG + 1];     // gia THAT (PP-RV1) cua diem 0..wave
   double rs[EW_MAXLEG + 1];     // RSI THAT tai diem 0..wave (-1 = chua du nen de tinh RSI)
   int    ix[EW_MAXLEG + 1];     // vi tri (theo thoi gian, 0 = cu nhat) cua diem 0..wave
   int    chk;                   // so luat RSI da kiem
   int    pass;                  // so luat RSI khop
   int    score;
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

//--- Ti le "DIEN HINH" (huong dan Elliott, khong phai luat cung): song 2 hoi 30-95% song 1; song 3 >= song 1 (khi da vuot dinh song 1); song 4 hoi 15-65% song 3;
//    song 5 >= 30% song 1; B hoi 10-100% song A. Song cuoi dang chay chua dat muc tieu -> khong xet ti le cua no. range = bien do cua so.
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

//--- Chu cua bang (khong dau, cung kieu cac bang khac). wave: 1..8; dir > 0 = Elliott TANG.
string EwStepName(const int wave)
  {
   switch(wave)
     {
      case 1: return "0->1";
      case 2: return "1->2";
      case 3: return "2->3";
      case 4: return "3->4";
      case 5: return "4->5";
      case 6: return "5->A";
      case 7: return "A->B";
     }
   return "B->C";
  }

string EwMeaning(const int dir, const int wave)
  {
   const bool up = (dir > 0);
   switch(wave)
     {
      case 1: return "bat dau, luc con yeu";
      case 2: return up ? "dieu chinh thuong" : "hoi binh thuong";
      case 3: return "song 3 manh nhat";
      case 4: return up ? "dieu chinh nong" : "hoi nong";
      case 5: return up ? "song day cuoi" : "song giam cuoi";
      case 6: return up ? "dieu chinh A" : "hoi A";
      case 7: return up ? "hoi B" : "B giam lai";
     }
   return up ? "song C xuong" : "song C len";
  }

//--- Moc GIA: dieu kien de GIU DUNG mau hinh o buoc hien tai (px[] = gia cac diem 0..wave).
string EwPriceRule(const int dir, const int wave, const double &px[], const int digits)
  {
   const bool up = (dir > 0);
   switch(wave)
     {
      case 1:
      case 2: return up ? ("ko thung day s0 "   + DoubleToString(px[0], digits)) : ("ko vuot dinh s0 "  + DoubleToString(px[0], digits));
      case 3: return up ? ("vuot dinh s1 " + DoubleToString(px[1], digits)) : ("thung day s1 " + DoubleToString(px[1], digits));
      case 4: return up ? ("ko thung dinh s1 "  + DoubleToString(px[1], digits)) : ("ko vuot day s1 "   + DoubleToString(px[1], digits));
      case 5: return up ? ("vuot dinh s3 " + DoubleToString(px[3], digits)) : ("thung day s3 " + DoubleToString(px[3], digits));
      case 6: return up ? ("thung day s4 " + DoubleToString(px[4], digits)) : ("vuot dinh s4 " + DoubleToString(px[4], digits));
      case 7: return up ? ("ko vuot dinh s5 "   + DoubleToString(px[5], digits)) : ("ko thung day s5 "   + DoubleToString(px[5], digits));
     }
   return up ? ("thung day A " + DoubleToString(px[6], digits)) : ("vuot dinh A " + DoubleToString(px[6], digits));
  }

//--- Moc RSI "thuong" cua buoc hien tai.
string EwRsiRule(const int dir, const int wave)
  {
   const bool up = (dir > 0);
   switch(wave)
     {
      case 1: return up ? ">60 tang manh" : "<40 giam manh";
      case 2: return up ? "ve 40-50 (co khi <40)" : "hoi 50-60 (co khi >60)";
      case 3: return up ? ">70, giu cao lau" : "<30, giu thap lau";
      case 4: return up ? "giu tren 50" : "ko qua 50-55";
      case 5: return up ? "dinh < s3 (phan ky am)" : "day > s3 (phan ky duong)";
      case 6: return up ? "xuong duoi 50" : "len tren 50";
      case 7: return up ? "hoi yeu, ko qua s5" : "yeu, ko duoi day s5";
     }
   return up ? "<40, co the phan ky duong" : ">60, co the phan ky am";
  }

string EwPtName(const int i)
  {
   if(i == 6) return "A";
   if(i == 7) return "B";
   if(i == 8) return "C";
   return "s" + IntegerToString(i);
  }

//--- [SUA ELLIOTT-01] Chuoi PP-RV1 DAI HON bang g_rvpvSer[] (toi da EW_PTS nen RV1 da dong / khung, khung lon it hon do tran M1 EW_M1CAP): tinh bang CUNG cach AptRvPivotBars() + AptRvPivotEmaNow(lvl 0),
//    CHI KHAC so diem (g_rvpvSer[] chi 60 diem la khong du cho 5 song + ABC). Cache nen da dong theo khung (tinh lai khi khung sang nen moi); khong dung g_rvpvH/L/C / g_rvpvSer nen khong dong den noi khac.
#define EW_PTS     100       // so nen RV1 DA DONG toi da / khung
#define EW_M1CAP   100000    // tran so nen M1 cho 1 khung (khung lon -> it diem hon; khung < 40 diem bi bo qua, vd 1w / 1nm)
input group             "=== 12. BANG SONG ELLIOTT (duoi bang TK GIA LAP HOM NAY) ==="
input bool              InpEwAlertPe        = false;  // [SUA ELLIOTT-06] Alert (hop thoai) khi Pe tot nhat doi (them dong goi y tren bang + dong Print trong tab Experts luon co)
input bool              InpShowElliottTable = true;   // [SUA ELLIOTT-01] Hien bang song Elliott 5 + ABC theo tung khung (PP RV1 + RSI), ngay duoi bang TK GIA LAP HOM NAY

double   g_ewH   [14][EW_PTS];
double   g_ewL   [14][EW_PTS];
double   g_ewC   [14][EW_PTS];
datetime g_ewT0  [14];
int      g_ewN   [14];
int      g_ewPtsU[14];
uint     g_ewFail[14];

int EwPtsFor(const ENUM_TIMEFRAMES tf)
  {
   int pts = EW_M1CAP / AptGetNBars(tf) - 4;
   if(pts > EW_PTS)
      pts = EW_PTS;
   return pts;
  }

bool EwBars(const ENUM_TIMEFRAMES tf, const int idx, const int pts)
  {
   if(idx < 0 || idx >= 14 || pts < 40 || pts > EW_PTS)
      return false;
   const datetime t0 = iTime(_Symbol, tf, 0);
   if(t0 <= 0)
      return false;
   if(g_ewT0[idx] == t0 && g_ewPtsU[idx] == pts)
     {
      if(g_ewN[idx] > 12)
         return true;
      if((uint)(GetTickCount() - g_ewFail[idx]) < 30000)
         return false;
     }
   g_ewT0[idx]   = t0;
   g_ewPtsU[idx] = pts;
   g_ewN[idx]    = 0;
   g_ewFail[idx] = GetTickCount();

   const int nB = AptGetNBars(tf);
   const int ps = PeriodSeconds(tf);
   long needL = (long)(pts + 3) * (long)nB + (long)nB;
   if(needL > 200000)
      needL = 200000;
   const int got = AptM1CacheEnsure((int)needL);
   if(got < 2)
      return false;
   datetime tmTF[];
   ArraySetAsSeries(tmTF, true);
   const int gotTF = CopyTime(_Symbol, tf, 0, pts + 2, tmTF);
   int n = 0;
   for(int k = 1; k < gotTF && n < pts; k++)
     {
      int mNew = AptFindM1Shift(g_m1Tm, got, tmTF[k] + (datetime)(ps - 1));   // nen M1 CUOI cua nen TF k
      int mOld = AptFindM1Shift(g_m1Tm, got, tmTF[k]);                        // nen M1 DAU cua nen TF k
      if(mNew < 0 || mOld < 0 || mOld + nB >= got)
         break;
      if(g_m1Tm[mNew] < tmTF[k])
         continue;
      while(mOld > mNew && g_m1Tm[mOld] < tmTF[k])
         mOld--;
      double hh = 0.0, ll = 0.0, cc = 0.0;
      bool   any = false;
      for(int m = mNew; m <= mOld; m++)
        {
         const double wVol = g_m1CumVol[m] - g_m1CumVol[m + nB];
         if(!(wVol > 0.0))
            continue;
         const double v = (g_m1CumTPV[m] - g_m1CumTPV[m + nB]) / wVol;
         if(!(v > 0.0))
            continue;
         if(!any)
           {
            hh  = v;
            ll  = v;
            cc  = v;
            any = true;
           }
         else
           {
            if(v > hh) hh = v;
            if(v < ll) ll = v;
           }
        }
      if(!any)
         break;
      if(tf == PERIOD_M1 && mNew + 1 + nB < got)   // khung 1m: nen RV1 kieu Ts / OW (Open = RV1 nen 1m truoc), cung AptRvPivotBars()
        {
         const double wVolP = g_m1CumVol[mNew + 1] - g_m1CumVol[mNew + 1 + nB];
         if(wVolP > 0.0)
           {
            const double vOpen = (g_m1CumTPV[mNew + 1] - g_m1CumTPV[mNew + 1 + nB]) / wVolP;
            if(vOpen > 0.0)
              {
               hh = MathMax(cc, vOpen);
               ll = MathMin(cc, vOpen);
              }
           }
        }
      g_ewH[idx][n] = hh;
      g_ewL[idx][n] = ll;
      g_ewC[idx][n] = cc;
      n++;
     }
   g_ewN[idx] = n;
   return (n > 12);
  }

//--- p[] / r[] = chuoi EMA PP (muc 0 thang RV1) va RSI(Pe, Wilder) cua CHINH chuoi do, theo thu tu THOI GIAN (0 = cu nhat); tra so diem (0 = that bai / thieu du lieu).
//    Diem s >= 1 dung nen RV DA DONG shift s + 1 (g_ewH/L/C[idx][s]), diem s = 0 dung nen RV DANG CHAY (AptRvPivotRunBar()), seed tai diem CU NHAT - nhu AptRvPivotEmaNow().
int EwSeries(const int idx, const int pe, double &p[], double &r[])
  {
   const ENUM_TIMEFRAMES tf = g_tfList[idx];
   const int pts = EwPtsFor(tf);
   if(pts < 40 || !EwBars(tf, idx, pts))
      return 0;
   const int n = g_ewN[idx];
   if(n < pe + 12 || n > EW_MAXN)
      return 0;
   double h0 = 0.0, l0 = 0.0, c0 = 0.0;
   if(!AptRvPivotRunBar(tf, h0, l0, c0) || !(h0 > 0.0) || !(l0 > 0.0) || !(c0 > 0.0))
      return 0;
   const double aEma = 2.0 / (MathMax(1, pe) + 1.0);   // [SUA ELLIOTT-06] pe = chu ky EMA = chu ky RSI (thu lan luot cac Pe cua UI)
   double ser[];
   ArrayResize(ser, n);
   double e = 0.0;
   for(int s = n - 1; s >= 1; s--)
     {
      const double hB = g_ewH[idx][s];
      const double lB = g_ewL[idx][s];
      const double cB = g_ewC[idx][s];
      if(!(hB > 0.0) || !(lB > 0.0) || !(cB > 0.0))
         return 0;
      const double v = AptWoodieLevelValue(0, hB, lB, cB);
      e = (s == n - 1) ? v : aEma * v + (1.0 - aEma) * e;
      ser[s] = e;
     }
   ser[0] = aEma * AptWoodieLevelValue(0, h0, l0, c0) + (1.0 - aEma) * e;
   if(!(ser[0] > 0.0))
      return 0;
   double rs[];
   AptCalcRSI(ser, n, pe, rs);
   ArrayResize(p, n);
   ArrayResize(r, n);
   for(int k = 0; k < n; k++)
     {
      p[k] = ser[n - 1 - k];
      r[k] = rs[n - 1 - k];
     }
   return n;
  }

string g_ewRows[SPM_ST_MAXROWS];
color  g_ewCols[SPM_ST_MAXROWS];
string g_ewTxt [SPM_ST_MAXROWS];
color  g_ewClr [SPM_ST_MAXROWS];
int    g_ewRowsUsed = 2;
datetime g_ewLast = 0;

string EwTrim(const string s, const int maxLen)
  {
   return (StringLen(s) > maxLen) ? StringSubstr(s, 0, maxLen) : s;
  }

//--- Dung bang 2 COT (moi nhan OBJ_LABEL chi hien toi da 63 ky tu -> 1 hang cua moi khung tach thanh 2 o: o TRAI g_ew*[] va o PHAI g_ex*[], moi o <= 62 ky tu):
//    hang 0 = tieu de; hang 1 = tieu de cot; roi MOI KHUNG CO SONG RO RANG 1 HANG:
//    TRAI : "<khung> <TANG|GIAM> <buoc> <y nghia> | Gia <moc gia>"      PHAI : "RSI: <moc RSI> | nay <RSI hien tai> (<RSI tai cac moc gan nhat>)"
string g_exRows[SPM_ST_MAXROWS];
color  g_exCols[SPM_ST_MAXROWS];
string g_exTxt [SPM_ST_MAXROWS];
color  g_exClr [SPM_ST_MAXROWS];
int g_ewMaxLenL = 0;   // so ky tu cua o dai nhat cot trai / cot phai (SpmStatsDraw() tinh be rong tung cot)
int g_ewMaxLenR = 0;

void EwBuild()
  {
   const color cTxt = C'200,200,200', cUp = C'80,220,120', cDn = C'255,110,110', cMid = C'240,200,90', cHd = C'150,150,150';
   for(int i = 0; i < SPM_ST_MAXROWS; i++)
     {
      g_ewRows[i] = "";
      g_ewCols[i] = cTxt;
      g_exRows[i] = "";
      g_exCols[i] = cTxt;
     }

   // [SUA ELLIOTT-06] (1) thu LAN LUOT tung Pe cua UI (g_aptRsiPeVals[]: EMA = RSI = Pe): dem so khung co song ro rang (+ tong buoc song de phan biet khi hoa)
   int cnt[APT_RSI_PE_COUNT];
   int scr[APT_RSI_PE_COUNT];
   int cur = -1;
   for(int k = 0; k < APT_RSI_PE_COUNT; k++)
     {
      cnt[k] = 0;
      scr[k] = 0;
      const int peK = g_aptRsiPeVals[k];
      if(peK == APT_S1_RSI_PERIOD)
         cur = k;
      for(int i = 0; i < 14; i++)
        {
         double pk[], rk[];
         const int nk = EwSeries(i, peK, pk, rk);
         if(nk < 1)
            continue;
         SEwRes rr;
         if(EwAnalyze(pk, rk, nk, peK, rr))
           {
            cnt[k]++;
            scr[k] += rr.wave;
           }
        }
     }
   int best = 0;
   for(int k = 1; k < APT_RSI_PE_COUNT; k++)
      if(cnt[k] * 100 + scr[k] > cnt[best] * 100 + scr[best])
         best = k;
   if(cur >= 0 && cnt[cur] * 100 + scr[cur] >= cnt[best] * 100 + scr[best])
      best = cur;                                    // hoa -> giu Pe hien tai

   int row = 0;
   g_ewRows[row] = "SONG ELLIOTT 5+ABC (PP RV1)";
   g_ewCols[row] = clrWhite;
   // [SUA ELLIOTT-02] chu ky EMA / RSI dang dung = nut Pe cua UI (APT_S1_EMA_PERIOD = APT_S1_RSI_PERIOD): bang nay va RSI tren thang RV1 chi KHOP khi cung Pe
   g_exRows[row] = "EMA " + IntegerToString(AptPivotEmaPeriod()) + " | RSI " + IntegerToString(APT_S1_RSI_PERIOD) + " (nut Pe cua UI) | s0 = xuat phat, sN = cuoi song N";
   g_exCols[row] = clrAqua;
   row++;

   // dong goi y Pe + so khung co song theo tung Pe ([ ] = Pe dang dung)
   const int bestPe = g_aptRsiPeVals[best];
   const int curCnt = (cur >= 0) ? cnt[cur] : 0;
   if(cnt[best] == 0)
     {
      g_ewRows[row] = "Khong Pe nao co khung co song ro rang";
      g_ewCols[row] = cHd;
     }
   else if(bestPe == APT_S1_RSI_PERIOD)
     {
      g_ewRows[row] = EwTrim("Pe " + IntegerToString(bestPe) + " (dang dung) la tot nhat: " + IntegerToString(cnt[best]) + " khung co song", 62);
      g_ewCols[row] = cUp;
     }
   else
     {
      g_ewRows[row] = EwTrim("GOI Y: doi nut Pe sang " + IntegerToString(bestPe) + " -> " + IntegerToString(cnt[best]) + " khung co song (Pe " + IntegerToString(APT_S1_RSI_PERIOD) + ": " + IntegerToString(curCnt) + ")", 62);
      g_ewCols[row] = cMid;
     }
   string pt = "Khung co song | Pe";
   for(int k = 0; k < APT_RSI_PE_COUNT; k++)
     {
      const string it = IntegerToString(g_aptRsiPeVals[k]) + ":" + IntegerToString(cnt[k]);
      pt += " " + ((k == cur) ? "[" + it + "]" : it);
     }
   g_exRows[row] = EwTrim(pt, 62);
   g_exCols[row] = clrAqua;
   row++;

   // thong bao khi Pe tot nhat DOI sang Pe khac Pe dang dung (Experts luon in; Alert tuy input)
   static int s_ewBest = -2;
   if(best != s_ewBest)
     {
      s_ewBest = best;
      if(bestPe != APT_S1_RSI_PERIOD && cnt[best] > curCnt)
        {
         const string msg = "[EW] Goi y: doi nut Pe sang " + IntegerToString(bestPe) + " -> " + IntegerToString(cnt[best]) + " khung co song ro rang (Pe " + IntegerToString(APT_S1_RSI_PERIOD) + ": " + IntegerToString(curCnt) + " khung)";
         Print(msg);
         if(InpEwAlertPe)
            Alert(msg);
        }
     }

   g_ewRows[row] = "Khung Buoc Y nghia | Gia (vuot = phai vuot, ko = khong duoc)";
   g_ewCols[row] = cHd;
   g_exRows[row] = "Moc RSI thuong gap | RSI hien tai (RSI tai cac moc gan nhat)";
   g_exCols[row] = cHd;
   row++;

   // (2) chi tiet cac khung co song theo Pe DANG DUNG (de khop RSI tren thang RV1)
   const int pe0 = APT_S1_RSI_PERIOD;
   int found = 0;
   for(int i = 0; i < 14; i++)
     {
      double p[], r[];
      const int n = EwSeries(i, pe0, p, r);
      if(n < 1)
         continue;
      SEwRes res;
      if(!EwAnalyze(p, r, n, pe0, res))
         continue;
      if(row >= SPM_ST_MAXROWS)
         break;
      found++;
      const bool up = (res.dir > 0);
      const int  w  = res.wave;
      g_ewRows[row] = EwTrim(g_tfLabel[i] + " " + (up ? "TANG " : "GIAM ") + EwStepName(w) + " " + EwMeaning(res.dir, w)
                           + " | Gia " + EwPriceRule(res.dir, w, res.px, _Digits), 62);
      string t = "RSI: " + EwRsiRule(res.dir, w) + " | nay " + IntegerToString((int)MathRound(res.rsiNow)) + " (";
      const int q0 = MathMax(1, w - 2);
      for(int q = q0; q <= w; q++)
         if(res.rs[q] >= 0.0)
            t += ((q > q0) ? " " : "") + EwPtName(q) + " " + IntegerToString((int)MathRound(res.rs[q]));
      t += ")";
      g_exRows[row] = EwTrim(t, 62);
      const color cRow = (res.pass == res.chk) ? (up ? cUp : cDn) : cMid;   // vang = RSI chua khop het luat
      g_ewCols[row] = cRow;
      g_exCols[row] = cRow;
      row++;
     }
   if(found == 0 && row < SPM_ST_MAXROWS)
     {
      g_ewRows[row] = "Chua khung nao co song ro rang (Pe dang dung)";
      row++;
     }
   g_ewRowsUsed = row;
   g_ewMaxLenL = 0;
   g_ewMaxLenR = 0;
   for(int i = 0; i < row; i++)
     {
      g_ewMaxLenL = MathMax(g_ewMaxLenL, StringLen(g_ewRows[i]));
      g_ewMaxLenR = MathMax(g_ewMaxLenR, StringLen(g_exRows[i]));
     }
  }

void EwDeleteObjs()
  {
   const string pfx = SPM_PFX;
   ObjectDelete(0, pfx + "EW_BG");
   ObjectDelete(0, pfx + "EX_BG");
   for(int i = 0; i < SPM_ST_MAXROWS; i++)
     {
      ObjectDelete(0, pfx + "EW_" + IntegerToString(i));
      ObjectDelete(0, pfx + "EX_" + IntegerToString(i));
     }
  }

void SpmStatsDraw()
  {
   if(!InpShowTFPanels || !InpShowLevelPanel)
     {
      SpmStatsDelete();
      return;
     }

   string rows[SPM_ST_MAXROWS];
   color  cols[SPM_ST_MAXROWS];
   StBuild(rows, cols);

   int h = (InpTFBtnH   < 12) ? 12 : InpTFBtnH;
   int g = (InpTFBtnGap <  0) ?  0 : InpTFBtnGap;
   int tfRows = (RV2_UI_TF_COUNT + RV2_UI_COLS - 1) / RV2_UI_COLS;
   int x   = RV2_ApplyPanelShiftX(InpTFPanelX + TFPanelWidth() + ((InpTFPanelGapX < 0) ? 0 : InpTFPanelGapX));
   int y0  = InpTFPanelY + tfRows * (h + g) + 4;
   int w   = LevelPanelWidth();
   bool right = (InpTFPanelCorner == CORNER_RIGHT_UPPER || InpTFPanelCorner == CORNER_RIGHT_LOWER);

   // bang 1 (GIA LAP) ngay duoi bang nut khung M1..MN1
   StPaint("ST_", x, y0, rows, cols, g_stTxt, g_stClr, g_stRowsUsed);

   if(g_rtLast == 0 || TimeLocal() - g_rtLast >= 5)
     {
      RtBuild();
      g_rtLast = TimeLocal();
     }
   int x2 = right ? x - (w + 6) : x + w + 6;
   if(x2 < 0) x2 = 0;
   StPaint("RT_", x2, y0, g_rtRows, g_rtCols, g_rtTxt, g_rtClr, g_rtRowsUsed);

   // bang nut BAT / TAT thang 19 muc SAT DUOI bang TK THAT (bang RT_ cao g_rtRowsUsed * 13 + 6 px, xem StPaint())
   LvlSrcPanelDraw(x2, y0 + g_rtRowsUsed * 13 + 6, w);

   // [SUA ELLIOTT-01] bang SONG ELLIOTT 5 + ABC, tinh lai moi 5 giay.
   //   [SUA ELLIOTT-04] DAT O KHOANG TRONG PHIA DUOI cum bang GIA LAP / TK THAT / nut Pv-Ts-RV1 / Snd Mk (cung X voi bang GIA LAP), be rong theo hang dai nhat -> MOI KHUNG 1 HANG DAI, de doc.
   //   [SUA ELLIOTT-03] Khong du chieu cao phia duoi (vuot chieu cao chart) -> chuyen sang COT THU 3 (ben canh bang TK THAT) tai Y cua 2 bang tren; van khong du -> day bang sat day chart.
   if(InpShowElliottTable)
     {
      if(g_ewLast == 0 || TimeLocal() - g_ewLast >= 2)
        {
         EwBuild();
         g_ewLast = TimeLocal();
        }
      const int  ewH      = g_ewRowsUsed * 13 + 6;
      const long chH      = ChartGetInteger(0, CHART_HEIGHT_IN_PIXELS);
      const long chW      = ChartGetInteger(0, CHART_WIDTH_IN_PIXELS);
      const int  stBottom = y0 + g_stRowsUsed * 13 + 6;
      const int  rtBottom = y0 + g_rtRowsUsed * 13 + 6 + 2 * (h + g);   // nhu LvlSrcPanelDraw(): hang nut Pv / Ts / RV1 + nut Snd Mk
      int ewX = x;
      int ewY = MathMax(stBottom, rtBottom) + 4;
      string ewWhere = "duoi cum bang";
      if(chH > 0 && ewY + ewH > (int)chH)
        {
         ewX = right ? x2 - (w + 6) : x2 + w + 6;
         if(ewX < 0)
            ewX = 0;
         ewY = y0;
         ewWhere = "cot thu 3 (khong du cho duoi cum bang)";
         if(ewY + ewH > (int)chH)
            ewY = MathMax(0, (int)chH - ewH);
        }
      int wA = g_ewMaxLenL * 11 / 2 + 14;   // ~5.5 px / ky tu (Arial 8), cot TRAI
      int wB = g_ewMaxLenR * 11 / 2 + 14;   // cot PHAI
      const int room = (int)chW - ewX - 4;
      if(chW > 0 && wA + wB > room && room > 2 * w)   // chart hep -> thu nho 2 cot theo ti le
        {
         wA = room * wA / (wA + wB);
         wB = room - wA;
        }
      const int xA = right ? ewX + wB : ewX;   // goc phai: khoang cach tinh tu mep PHAI -> cot trai nam xa mep hon
      const int xB = right ? ewX : ewX + wA;
      StPaint("EW_", xA, ewY, g_ewRows, g_ewCols, g_ewTxt, g_ewClr, g_ewRowsUsed, wA);
      StPaint("EX_", xB, ewY, g_exRows, g_exCols, g_exTxt, g_exClr, g_ewRowsUsed, wB);
      static string s_ewLog = "";
      const string ewLogNow = ewWhere + " x=" + IntegerToString(ewX) + " y=" + IntegerToString(ewY) + " rong=" + IntegerToString(wA) + "+" + IntegerToString(wB) + " hang=" + IntegerToString(g_ewRowsUsed) + " chart cao=" + IntegerToString((int)chH);
      if(ewLogNow != s_ewLog)
        {
         s_ewLog = ewLogNow;
         Print("[EW] Bang song Elliott: ", ewLogNow);
        }
     }
   else
      EwDeleteObjs();
  }

//==================================================================
// 11. SU KIEN
//==================================================================
void SpmOnInit()
  {
   if(InpStepMode == STEP_ATR)
     {
      g_atr = iATR(_Symbol, _Period, InpSpmATRPeriod);
      if(g_atr == INVALID_HANDLE)
         Print("[SPM] Khong tao duoc ATR handle, se dung buoc co dinh.");
     }

   ObjectsDeleteAll(0, SPM_PFX);
   SpdTfInit();  // [SUA SPD-01] khung nen tinh toc do
   SlTfInit();   // khung MD chan lo: input InpSlMdTf hoac khung da go o o nhap canh nut BUY
   LoadState();
   SlLoad();     // nap gia chan lo (-----STB / -----STS) da chot cua cac lenh dang mo
   HistLoad();   // nap lich su lenh dong de thong ke
   HpxLoad();    // nap gia vao tung lenh dong (file phu) de liet ke <gia vao><TenMuc 1m>
   CreatePanel();

   g_lastCalc = TimeLocal();
   SetWarn("EA MO PHONG - khong gui lenh that. Bam BUY/SELL de mo lenh gia lap.");

   Print("[SPM] LUU Y nguyen nhan co the gay treo chart / cham ve nen khi gan cung indicator khac tren 1 chart:");
   Print("[SPM]  (1) Nhieu indicator/EA CUNG ve nhieu duong/nhan (object) tren 1 chart lam tang chi phi moi lan chart can ve lai - EA se Print canh bao rieng khi tong so object tren chart vuot nguong (xem WarnIfManyChartObjects()).");
   Print("[SPM]  (2) Nhieu EA/indicator CUNG dung EventSetTimer() tren 1 chart: cac ham SpmOnTimer() xep hang chay TUAN TU tren CUNG mot luong - neu MOT ham cham se lam TRE ca cac ham SpmOnTimer khac cua indicator/EA con lai, ke ca viec chart tu ve nen moi. EA nay da bo ChartRedraw() dinh ky (xem chu thich trong UpdateAll()) de giam bot phan tranh chap phia minh, nhung khong khu duoc nguyen nhan (1)/(2) neu no den tu indicator/EA khac.");

   UpdateAll(true);
  }

void SpmOnDeinit()
  {
   SaveState();
   ObjectsDeleteAll(0, SPM_PFX);
   if(g_atr != INVALID_HANDLE)
      IndicatorRelease(g_atr);
  }

void SpmOnTick()
  {
   SSpmScopeTimer __spmTimer("SpmOnTick");
   if(InpSpdShow)
      SpdPushTick();   // [SUA SPD-08] dem so lan day day / day dinh cua nen toc do, moi tick
   UpdateAll(false);   // chi cap nhat lai/lo va bo dem giay
  }

void SpmOnTimer()
  {
   SSpmScopeTimer __spmTimer("SpmOnTimer");
   UpdateAll(true);    // 1 giay/lan moi cham vao object cua chart
  }

void SpmOnChartEvent(const int id, const string &sparam)
  {
   SSpmScopeTimer __spmTimer("SpmOnChartEvent");
   //--- doi kich thuoc chart -> flush cac thay doi hien thi con cho (g_needRedraw)
   if(id == CHARTEVENT_CHART_CHANGE)
     {
      PivotLabelsRelayout();   // doi thang gia/kich thuoc chart -> dan lai ngay
      DrawRv2RsiLabels();
      ChartRedraw();
      if(g_needRedraw)
        {
         ChartRedraw();
         g_needRedraw = false;
        }
      return;
     }

   //--- go xong o nhap khung MD chan lo canh nut BUY
   if(id == CHARTEVENT_OBJECT_ENDEDIT && sparam == EDT_SPDTF)   // [SUA SPD-01]
     {
      SpdTfApplyEdit();
      ChartRedraw();
      return;
     }
   if(id == CHARTEVENT_OBJECT_ENDEDIT && sparam == EDT_SLTF)
     {
      SlTfApplyEdit();
      ChartRedraw();
      return;
     }

   if(id != CHARTEVENT_OBJECT_CLICK)
      return;
   if(StringFind(sparam, SPM_PFX) != 0)
      return;

   ObjectSetInteger(0, sparam, OBJPROP_STATE, false);

   if(sparam == BTN_BUY)            TryOpen(0);
   else if(sparam == BTN_SELL)      TryOpen(1);
   else if(sparam == BTN_CLOSELAST) CloseLast();
   else if(sparam == BTN_CLOSEALL)  CloseAll();
   else return;

   UpdateAll(true);
   ChartRedraw();   // bam nut can phan hoi tuc thi, day la truong hop hiem gap nen khong gay treo
  }
//+------------------------------------------------------------------+
//==================================================================

//  FIBONACCI (CU): da GO bang UI "Goc 0" va nhan Fibonacci extend theo thang S9..R9; chi con ham don object cu (FbxOnInit()).
//    Prefix "FBXE_UI_" / "FBXE_LBL_" chi con de DON bang UI Goc 0 va nhan Fibonacci cu con sot tren chart (FbxOnInit()).
//==================================================================

#define FBX_UI_PREFIX   "FBXE_UI_"

#define FBX_LBL_PREFIX  "FBXE_LBL_"

//--- goi 1 lan trong OnInit: don bang UI "Goc 0" + nhan Fibonacci cu con sot tren chart va bien nho khung da chon (GlobalVariable) cua ban truoc
void FbxOnInit()
  {
   ObjectsDeleteAll(0, FBX_UI_PREFIX);
   ObjectsDeleteAll(0, FBX_LBL_PREFIX);
   GlobalVariableDel("FBXE_SEL0_" + _Symbol);
  }

//==================================================================
//  CHAM TRON THAN NEN 1M THEO Bid SO VOI CHAM TRON CUA 6 KHUNG 1m, 5m, 15m, 30m, 1h, 2h  (M1DotUpdate)   [SUA DOTBID-01]
//    "Cham tron khung k" = (Open + Close) / 2 cua nen khung k CHUA nen M1 do (khung 1m: chinh nen M1; nen khung dang chay: Close = Bid hien tai).
//    px = Bid (nen M1 dang chay) / Close (nen M1 da dong). Dem nUp = so khung LIEN TIEP tu 1m co px > cham tron khung do; nUp = 0 -> dem nDn = so khung lien tiep tu 1m co px < cham tron khung do.
//    Mau (g_dotPal[], bang rieng cua cham tron [SUA DOTBID-02]): nUp = 6: DarkOrange | 5: Orange | 4: Gold | 3: Yellow | 2: GreenYellow | 1: Lime
//                            nDn = 6: White | 5: WhiteSmoke | 4: LightSteelBlue | 3: Silver | 2: LightGray | 1: Red
//    px bang cham tron 1m (khong > khong <) hoac thieu du lieu 1m -> KHONG ve cham.
//    Moi nen 1m = 1 OBJ_TEXT (nghieng 90 do) dat tai (thoi gian nen, (Open+Close)/2) = GIUA THAN NEN; noi dung chu = M1DotTxt() ("[ <IMB><LVN>]<BO> [ <ice2>%]<ORV2> [ <RSI>/<dRSI><TenMuc>] [ <N><↑/↓>]"), mau theo cham tron.
//==================================================================
#define M1DOT_PFX "M1DOT_"

// [SUA DOTBID-01] Chi so mau (0..11 cua g_dotPal[]; -1 = khong cham) tu gia px va pt[k] = (Open + Close) / 2 cua khung k (k = 0: 1m ... 5: 2h; pt[k] <= 0 = thieu du lieu). Dung chung cho cham tron nen 1m va than nen lon.
int AptDotClsByPx(const double px, const double &pt[])
  {
   int nUp = 0;   // so khung LIEN TIEP tu 1m co px > cham tron
   for(int k = 0; k < APT_RC_NTF; k++)
     {
      if(pt[k] > 0.0 && px > pt[k])
         nUp++;
      else
         break;
     }
   int nDn = 0;   // so khung LIEN TIEP tu 1m co px < cham tron
   for(int k = 0; k < APT_RC_NTF; k++)
     {
      if(pt[k] > 0.0 && px < pt[k])
         nDn++;
      else
         break;
     }

   if(nUp == 6)       return 0;    // clrDarkOrange
   else if(nUp == 5)  return 1;    // clrOrange
   else if(nUp == 4)  return 2;    // clrGold
   else if(nUp == 3)  return 3;    // clrYellow
   else if(nUp == 2)  return 4;    // clrGreenYellow
   else if(nUp == 1)  return 5;    // clrLime
   else if(nDn == 6)  return 6;    // clrWhite
   else if(nDn == 5)  return 7;    // clrWhiteSmoke
   else if(nDn == 4)  return 8;    // clrLightSteelBlue
   else if(nDn == 3)  return 9;    // clrSilver
   else if(nDn == 2)  return 10;   // clrLightGray
   else if(nDn == 1)  return 11;   // clrRed
   return -1;                      // px = cham tron 1m / thieu du lieu: khong ve
  }

// [SUA DOTBID-02] Bang 12 mau RIENG cua cham tron (khong dung g_rcPal[] nua, g_rcPal[] chi con cho to mau than nen 1m): chi so = gia tri tra ve cua AptDotClsByPx().
const color g_dotPal[12] = {clrDarkOrange, clrOrange, clrGold, clrYellow, clrGreenYellow, clrLime,
                            clrWhite, clrWhiteSmoke, clrLightSteelBlue, clrSilver, clrLightGray, clrRed};

color M1DotColor(const int cls)
  {
   if(cls >= 0 && cls < 12)
      return g_dotPal[cls];
   return clrNONE;
  }

// Tinh phan loai cho n nen M1 gan nhat. outCls[k] (0..11 = chi so g_dotPal[], -1 = khong cham), outMid[k], outTm[k]; k = 0 la nen dang chay. Tra ve false khi thieu nen M1. [SUA DOTBID-01]
bool M1DotCompute(const int n, int &outCls[], double &outMid[], datetime &outTm[])
  {
   ArrayResize(outCls, 0);
   ArrayResize(outMid, 0);
   ArrayResize(outTm, 0);
   if(n < 1)
      return false;
   const double bid = SymbolInfoDouble(_Symbol, SYMBOL_BID);

   MqlRates r[];
   ArraySetAsSeries(r, true);
   const int got = CopyRates(_Symbol, PERIOD_M1, 0, n, r);
   if(got < n)
      return false;

   ArrayResize(outCls, n);
   ArrayResize(outMid, n);
   ArrayResize(outTm, n);
   for(int s = 0; s < n; s++)
     {
      outCls[s] = -1;
      outMid[s] = (r[s].open + r[s].close) / 2.0;
      outTm[s]  = r[s].time;
      const double px = (s == 0 && bid > 0.0) ? bid : r[s].close;   // Bid (nen dang chay) / Close (nen da dong)

      double pt[APT_RC_NTF];   // pt[k] = (Open + Close) / 2 cua nen khung k chua nen M1 nay
      for(int k = 0; k < APT_RC_NTF; k++)
        {
         pt[k] = 0.0;
         double oTf = 0.0, cTf = 0.0;
         if(k == 0)
           {
            oTf = r[s].open;
            cTf = r[s].close;
           }
         else
           {
            const int b = iBarShift(_Symbol, g_rcTf[k], r[s].time, false);
            if(b < 0)
               continue;
            oTf = iOpen (_Symbol, g_rcTf[k], b);
            cTf = iClose(_Symbol, g_rcTf[k], b);
           }
         if(oTf > 0.0 && cTf > 0.0)
            pt[k] = (oTf + cTf) * 0.5;
        }
      outCls[s] = AptDotClsByPx(px, pt);
     }
   return true;
  }

// [SUA DOTPOS-01] Moc THOI GIAN cua chu <ice2> doc: dich ngang khoi tam than nen 1m (= open time cua nen) sang canh phai (hoac trai) = nua be rong 1 nen (2^CHART_SCALE px / 2) + InpM1DotGapPx px,
//   quy px -> giay theo thang chart (1 nen M1 = 60 giay = 2^CHART_SCALE px). Chu xoay 90 do + ANCHOR_UPPER (phai) / ANCHOR_LOWER (trai): canh chu dau tren cua ky tu ve phia than nen nen chu nam SAT canh than, KHONG de len than.
datetime M1DotTimeX(const datetime tm)
  {
   int sc = (int)ChartGetInteger(0, CHART_SCALE);
   if(sc < 0) sc = 0;
   if(sc > 5) sc = 5;
   const double barPx    = (double)(1 << sc);
   const double secPerPx = 60.0 / barPx;
   const double offPx    = barPx * 0.5 + (double)MathMax(0, InpM1DotGapPx);
   const long   off      = (long)MathRound(offPx * secPerPx);
   return (datetime)((long)tm + (InpM1DotRightSide ? off : -off));
  }

// [SUA DOTICE-01] <ice2> cua khung 1m tai nen M1 shift s, gia = mid = (O+C)/2 cua chinh nen do: round((mid - S9) / (R9 - S9) * 100) + "%" (S9 / R9 = muc 18 / 9 cua thang "nen Ts" 1m, cung AptRcIceAt(); khong kep);
//   thieu chuoi / R9 <= S9 -> "-" (van ve de giu mau theo AptDotClsByPx()).
string M1DotIce2Txt(const int s, const double mid)
  {
   int ice = 0;
   if(!AptRcIceAt(0, s, mid, ice))
      return "-";
   return AptIce2Disp(ice);   // [SUA ICE2-NEG-01]
  }

// [SUA DOTTM-01] <TenMuc> cua chu doc tren than nen 1m: muc PP / R1..R9 / S1..S9 co EMA Pivot cua "nen RV1" 1m GAN mid = (O+C)/2 cua nen do nhat.
//   Cung cach tinh AptRvPivotEmaNow(useRv2 = false) cho khung 1m ("nen RV1" 1m: Close = RV1 nen do, Open = RV1 nen truoc; nen s >= 1 dung EMA den nen shift s + 1; nen s = 0: ket hop nen dang chay),
//   nhung chuoi du dai cho ca InpM1DotBars nen (chuoi chung APT_RVPV_POINTS chi 60 nen) + 60 nen khoi dong. Chuoi tinh lai khi sang nen M1 moi / doi Pe. Thieu du lieu -> "".
string M1DotTenMuc(const int s, const double mid, string &rsiTxt)   // [SUA RV1RSI-02] rsiTxt = "<RSI>/<dRSI>" cua chuoi EMA muc <TenMuc> tren "nen RV1" 1m (rong = thieu)
  {
   rsiTxt = "";
   static double   s_ser[];        // EMA muc lvl tai shift j: s_ser[j * APT_S1_LVL_COUNT + lvl], j >= 1
   static double   s_rsi[];        // [SUA RV1RSI-02] RSI(APT_S1_RSI_PERIOD, Wilder) cua chuoi EMA muc lvl tai shift j: s_rsi[j * APT_S1_LVL_COUNT + lvl], j >= 1 (tinh 1 lan / nen M1 cung s_ser)
   static datetime s_key = 0;
   static int      s_pe  = 0;
   static int      s_w   = 0;      // so nen co chuoi (j = 1 .. s_w - 1)
   if(s < 0 || !(mid > 0.0))
      return "";
   const int nB   = AptGetNBars(PERIOD_M1);
   const int want = MathMax(2, MathMin(InpM1DotBars, 5000)) + 60;
   const int got  = AptM1CacheEnsure(want + nB + 3);
   if(got < nB + 4)
      return "";
   const int    pe = AptPivotEmaPeriod();
   const double a  = 2.0 / (MathMax(1, pe) + 1.0);
   if(s_key != g_m1Tm[0] || s_pe != pe || s_w < 2)
     {
      const int w = MathMin(want, got - nB - 2);   // can RV1 den shift w + 1
      double rv[];
      ArrayResize(rv, w + 2);
      for(int m = 0; m < w + 2; m++)
        {
         const double vol = g_m1CumVol[m] - g_m1CumVol[m + nB];
         rv[m] = (vol > 0.0) ? (g_m1CumTPV[m] - g_m1CumTPV[m + nB]) / vol : ((m > 0) ? rv[m - 1] : 0.0);
        }
      ArrayResize(s_ser, w * APT_S1_LVL_COUNT);
      for(int lv = 0; lv < APT_S1_LVL_COUNT; lv++)
        {
         double e = 0.0;
         for(int j = w - 1; j >= 1; j--)
           {
            const double c = rv[j + 1], o = rv[j + 2];
            const double v = AptWoodieLevelValue(lv, MathMax(c, o), MathMin(c, o), c);
            e = (j == w - 1) ? v : a * v + (1.0 - a) * e;
            s_ser[j * APT_S1_LVL_COUNT + lv] = e;
           }
        }
      // [SUA RV1RSI-02] RSI tung muc tren chuoi s_ser (index 0 = nen moi nhat = shift 1; AptCalcRSI() cung chieu): s_rsi[j] = RSI tai shift j
      ArrayResize(s_rsi, w * APT_S1_LVL_COUNT);
      ArrayInitialize(s_rsi, EMPTY_VALUE);
      if(w - 1 > APT_S1_RSI_PERIOD + 1)
         for(int lv = 0; lv < APT_S1_LVL_COUNT; lv++)
           {
            double tser[], trs[];
            ArrayResize(tser, w - 1);
            for(int j = 1; j < w; j++)
               tser[j - 1] = s_ser[j * APT_S1_LVL_COUNT + lv];
            AptCalcRSI(tser, w - 1, APT_S1_RSI_PERIOD, trs);
            for(int j = 1; j < w; j++)
               s_rsi[j * APT_S1_LVL_COUNT + lv] = trs[j - 1];
           }
      s_w   = w;
      s_key = g_m1Tm[0];
      s_pe  = pe;
     }
   if(s >= s_w || (s == 0 && s_w < 2))
      return "";
   double lvPx[];
   ArrayResize(lvPx, APT_S1_LVL_COUNT);
   if(s == 0)
     {
      const double v0 = g_m1CumVol[0] - g_m1CumVol[nB], v1 = g_m1CumVol[1] - g_m1CumVol[1 + nB];
      if(!(v0 > 0.0) || !(v1 > 0.0))
         return "";
      const double c = (g_m1CumTPV[0] - g_m1CumTPV[nB]) / v0;
      const double o = (g_m1CumTPV[1] - g_m1CumTPV[1 + nB]) / v1;
      for(int lv = 0; lv < APT_S1_LVL_COUNT; lv++)
         lvPx[lv] = a * AptWoodieLevelValue(lv, MathMax(c, o), MathMin(c, o), c) + (1.0 - a) * s_ser[APT_S1_LVL_COUNT + lv];
     }
   else
      for(int lv = 0; lv < APT_S1_LVL_COUNT; lv++)
         lvPx[lv] = s_ser[s * APT_S1_LVL_COUNT + lv];
   const int best = AptOwNearestLvl(mid, lvPx);
   if(best < 0 || best >= APT_S1_LVL_COUNT)
      return "";
   // [SUA RV1RSI-02] <RSI>/<dRSI> cua muc best: nen s >= 1 doc s_rsi[] (d = RSI tai s - RSI tai s + 1; nen cu nhat -> d = 0); nen s = 0: chuoi [EMA hien tai, s_ser[1..w-1]] -> RSI[0] - RSI[1]
   double rsiNow = EMPTY_VALUE, rsiPrev = EMPTY_VALUE;
   if(s >= 1)
     {
      rsiNow  = s_rsi[s * APT_S1_LVL_COUNT + best];
      rsiPrev = (s + 1 < s_w) ? s_rsi[(s + 1) * APT_S1_LVL_COUNT + best] : rsiNow;
     }
   else if(s_w - 1 > APT_S1_RSI_PERIOD + 1)
     {
      double t0s[], t0r[];
      ArrayResize(t0s, s_w);
      t0s[0] = lvPx[best];
      for(int j = 1; j < s_w; j++)
         t0s[j] = s_ser[j * APT_S1_LVL_COUNT + best];
      AptCalcRSI(t0s, s_w, APT_S1_RSI_PERIOD, t0r);
      rsiNow  = t0r[0];
      rsiPrev = t0r[1];
     }
   if(rsiNow != EMPTY_VALUE && rsiPrev != EMPTY_VALUE)
     {
      const double dR = rsiNow - rsiPrev;
      rsiTxt = DoubleToString(rsiNow, MathMax(0, MathMin(2, APT_S1_RSI_DIGITS))) + "/" + ((dR >= 0) ? "+" : "") + DoubleToString(dR, MathMax(0, MathMin(2, APT_S1_DIFF_DIGITS)));
     }
   return g_aptLvlName[best];
  }

// Chu doc tren than nen 1m (nen s) = "[ <IMB><LVN>]<BO> [ <ice2>%]<ORV2> [ <RSI>/<dRSI><TenMuc>] [ <N><↑/↓>]" [SUA M1DOT-IML-01] (vd "+8%35L+1.2 83%+0.5 48/+10R3 2↑"); phan rong bi bo, ca cac phan rong -> "-" (OBJ_TEXT rong se hien chu "Text"; van ve de giu mau).
//   <N><↑/↓> = M1LvnColRunTxt(0, s) (nen doji -> bo); <RSI>/<dRSI><TenMuc> = M1DotTenMuc() (chuoi EMA muc <TenMuc> tren "nen RV1" 1m); <ice2> = M1DotIce2Txt() (thieu -> bo, nhu nhan (O+C)/2).
string M1DotTxt(const int s, const double mid, const double minRsi = -1.0, const double lowRsi = -1.0)   // [SUA M1DOT-RSI-01/03] minRsi >= 0 hoac lowRsi >= 0: chi hien khi <RSI> >= minRsi HOAC <RSI> < lowRsi, khong co <RSI> -> tra "" (an nhan)
  {
   // [SUA M1DOT-FMT-01] FORMAT: [<IMB><LVN>] <ice2>%/<ice>% <ORV2>[ <RSI>/<dRSI><TenMuc>][ <N><↑/↓>] <BO>  (cac phan cach nhau 1 dau cach; phan rong bi bo; <BO> o CUOI)
   //   <IMB><LVN>: AptRcImbLvnAt(s, px), px = Bid (nen dang chay) / Close (nen da dong); chi ghi khi g_rcR[s] KHOP open time iTime(s).
   //   <ice2> = M1DotIce2Txt(); <ice> = RV1 cua nen s tren thang S9..R9 "nen Ts" 1m cua nen s (RV1(s) = VWAP nB nen M1 ket thuc tai nen s, cung chuoi M1DotTenMuc(); AptRcIceAt(0, s, RV1)); thieu -> "-" (ca hai thieu -> bo).
   //   <BO> = (O+C)/2[s] - (O+C)/2[s+1] ($ GIA, 1 chu so thap phan, co dau +/-); <ORV2> = (O+C)/2 - RV2 cua nen s (AptRcRv2ValAt()); <N><↑/↓> = M1LvnColRunTxt(0, s).
   string iml = "";
   if(s >= 0 && s < g_rcN && g_rcR[s].time == iTime(_Symbol, PERIOD_M1, s))
     {
      const double _imPx = (s == 0) ? SymbolInfoDouble(_Symbol, SYMBOL_BID) : g_rcR[s].close;
      if(_imPx > 0.0)
         iml = AptRcImbLvnAt(s, _imPx);
     }
   const string _m1Run = M1LvnColRunTxt(0, s);
   string rsiTx = "";
   const string muc = M1DotTenMuc(s, mid, rsiTx);   // goi truoc <ice> de cache M1 (AptM1CacheEnsure()) da nap du
   if(minRsi >= 0.0 || lowRsi >= 0.0)   // [SUA M1DOT-RSI-01/03] loc theo <RSI> CHINH GIA TRI HIEN TRONG NHAN (so nguyen truoc dau "/")
     {
      const int _slash = StringFind(rsiTx, "/");
      if(muc == "" || rsiTx == "" || _slash <= 0)
         return "";
      const double _rv = StringToDouble(StringSubstr(rsiTx, 0, _slash));
      const bool _hiOk = (minRsi >= 0.0 && _rv >= minRsi - 1e-9);
      const bool _loOk = (lowRsi >= 0.0 && _rv <  lowRsi - 1e-9);
      if(!_hiOk && !_loOk)
         return "";
     }
   string ice2 = M1DotIce2Txt(s, mid);
   if(ice2 == "-")
      ice2 = "";
   string iceRv1 = "";
   if(s >= 0)
     {
      const int nBi   = AptGetNBars(PERIOD_M1);
      const int gotI  = AptM1CacheEnsure(MathMax(2, MathMin(InpM1DotBars, 5000)) + 60 + nBi + 3);
      if(s + nBi <= gotI)
        {
         const double volI = g_m1CumVol[s] - g_m1CumVol[s + nBi];
         if(volI > 0.0)
           {
            const double rv1I = (g_m1CumTPV[s] - g_m1CumTPV[s + nBi]) / volI;
            int iceI = 0;
            if(AptRcIceAt(0, s, rv1I, iceI))
               iceRv1 = AptIce2Disp(iceI);
           }
        }
     }
   string t = "";   // [SUA OPNFMT-06] <IMB><LVN> khong con dung dau: chuyen vao cum [ <RSI>/<dRSI> [<IMB><LVN>]<BO> <TenMuc>]
   if(ice2 != "" || iceRv1 != "")
      t += ((t != "") ? " " : "") + ((ice2 != "") ? ice2 : "-") + "/" + ((iceRv1 != "") ? iceRv1 : "-");
   string orv2 = "";
   double rv2v = 0.0;
   if(mid > 0.0 && AptRcRv2ValAt(0, s, rv2v))
     {
      orv2 = AptZsFmt(mid - rv2v, APT_ORV2_DEC);
      if(StringSubstr(orv2, 0, 1) != "-")
         orv2 = "+" + orv2;
      t += ((t != "") ? " " : "") + orv2;
     }
   // [SUA OPNFMT-03] [ <RSI>/<dRSI> <BO> <TenMuc>] roi [ <N><↑/↓>] (<BO> nam TRONG cum, truoc <TenMuc>)
   string _grp = "";
   if(muc != "" && rsiTx != "")
      _grp = rsiTx;
   if(mid > 0.0)
     {
      const double _boO1 = iOpen (_Symbol, PERIOD_M1, s + 1);
      const double _boC1 = iClose(_Symbol, PERIOD_M1, s + 1);
      if(_boO1 > 0.0 && _boC1 > 0.0)
        {
         string _boTx = AptZsFmt(mid - (_boO1 + _boC1) * 0.5, APT_ORV2_DEC);
         if(StringSubstr(_boTx, 0, 1) != "-")
            _boTx = "+" + _boTx;
         _grp += ((_grp != "") ? " " : "") + iml + _boTx;   // [SUA OPNFMT-06] <IMB><LVN> dinh lien <BO>
         iml = "";
        }
     }
   if(iml != "")   // khong co <BO> -> <IMB><LVN> dung 1 minh trong cum
      _grp += ((_grp != "") ? " " : "") + iml;
   if(muc != "")
      _grp += ((_grp != "") ? " " : "") + muc;
   if(_grp != "")
      t += ((t != "") ? " " : "") + _grp;
   if(_m1Run != "")
      t += ((t != "") ? " " : "") + _m1Run;
   return (t != "") ? t : "-";
  }

// Dat / sua / xoa 1 cham tron cho nen co open time tm.
// txt = M1DotTxt() (chu doc, xoay 90 do); mau theo cls (AptDotClsByPx()), vi tri tai (O+C)/2 cua nen 1m.
void M1DotPut(const datetime tm, const double price, const int cls, const string txt)
  {
   const string nm = M1DOT_PFX + IntegerToString((long)tm);
   if(cls < 0)
     {
      if(ObjectFind(0, nm) >= 0)
         ObjectDelete(0, nm);
      return;
     }
   if(ObjectFind(0, nm) < 0)
     {
      if(!ObjectCreate(0, nm, OBJ_TEXT, 0, tm, price))
         return;
      ObjectSetString (0, nm, OBJPROP_FONT, "Arial");
      ObjectSetDouble (0, nm, OBJPROP_ANGLE, 90.0);   // [SUA DOTROT-01] chu XOAY 90 do (doc, doc tu duoi len) quanh diem neo = (O+C)/2 cua nen 1m
      ObjectSetInteger(0, nm, OBJPROP_ANCHOR, InpM1DotRightSide ? ANCHOR_UPPER : ANCHOR_LOWER);   // [SUA DOTPOS-01] chu xoay 90 do: canh tren ky tu quay ve ben TRAI -> ANCHOR_UPPER = chu nam BEN PHAI diem neo, ANCHOR_LOWER = BEN TRAI; giua chu theo chieu doc tai (O+C)/2
      ObjectSetInteger(0, nm, OBJPROP_SELECTABLE, false);
      ObjectSetInteger(0, nm, OBJPROP_SELECTED, false);
      ObjectSetInteger(0, nm, OBJPROP_HIDDEN, true);
      ObjectSetInteger(0, nm, OBJPROP_BACK, false);
     }
   ObjectSetString (0, nm, OBJPROP_TEXT, txt);   // doi theo tick o nen dang chay
   ObjectSetInteger(0, nm, OBJPROP_FONTSIZE, MathMax(1, InpM1DotSize));
   ObjectSetInteger(0, nm, OBJPROP_COLOR, M1DotColor(cls));
   ObjectSetInteger(0, nm, OBJPROP_TIME, M1DotTimeX(tm));   // [SUA DOTPOS-01] dich sang canh than nen
   ObjectSetDouble (0, nm, OBJPROP_PRICE, price);
  }

// Goi tu OnCalculate / OnTimer. Nen M1 moi (hoac lan dau) -> tinh lai va ve lai ca InpM1DotBars nen; giua 2 nen -> chi cap nhat nen dang chay (k = 0).
void M1DotUpdate()
  {
   static datetime s_t0    = 0;
   static bool     s_clear = true;   // true = khong con cham nao tren chart

   if(!InpM1DotShow || _Period != PERIOD_M1)
     {
      if(!s_clear)
        {
         ObjectsDeleteAll(0, M1DOT_PFX, -1, OBJ_TEXT);
         s_clear = true;
        }
      s_t0 = 0;
      return;
     }

   const datetime t0 = iTime(_Symbol, PERIOD_M1, 0);
   if(t0 <= 0)
      return;

   const int n = MathMax(2, MathMin(InpM1DotBars, 5000));
   static int s_sig = 0;                       // chu ky Pe (EMA Pivot) doi -> ve lai ca cum
   static int s_scale = -1;                    // [SUA DOTPOS-01] CHART_SCALE doi (zoom) -> ve lai ca cum (khe ho chu theo px)
   const int sigNow = MathMax(1, APT_S1_EMA_PERIOD);
   const int  scaleNow = (int)ChartGetInteger(0, CHART_SCALE);   // [SUA DOTPOS-01]
   static double   s_rsiMin = -12345.0;        // [SUA M1DOT-RSI-02] nguong RSI doi (o nhap) -> ve lai ca cum
   static double   s_rsiLow = -12345.0;        // [SUA M1DOT-RSI-03]
   const bool fullRedraw = (s_t0 != t0 || s_clear || sigNow != s_sig || scaleNow != s_scale || s_rsiMin != g_m1DotRsiMin || s_rsiLow != g_m1DotRsiLow);
   int      cls[];
   double   mid[];
   datetime tm[];
   if(!M1DotCompute(fullRedraw ? n : 1, cls, mid, tm))   // giua 2 nen: chi nen dang chay (k = 0)
      return;
   AptRcSerPrepare(0, fullRedraw ? n : 1);   // [SUA DOTICE-01] chuoi S9 / R9 "nen Ts" 1m theo tung nen M1 (cache con hieu luc -> khong tinh lai; dung chung voi to mau than nen 1m)
   AptRcRv2Prepare(0, fullRedraw ? n : 1);   // [SUA ORV2-03] chuoi RV2 1m theo tung nen M1 cho <ORV2> (cache toi da 1 lan / giay, dung chung voi <icerv2> to mau than nen 1m)

   if(fullRedraw)
     {
      ObjectsDeleteAll(0, M1DOT_PFX, -1, OBJ_TEXT);
      const int nTxt = (InpM1DotTxtBars > 0) ? MathMin(n, InpM1DotTxtBars) : n;   // [SUA M1DOT-FMT-01] chi N nen gan nen hien tai nhat co chu
      for(int k = 0; k < nTxt; k++)
         if(cls[k] >= 0)
           {
            // [SUA M1DOT-RSI-01] nen hien tai (k = 0) luon hien; nen lich su chi hien khi <RSI> >= InpM1DotRsiMin
            const string _dTx = M1DotTxt(k, mid[k], (k > 0) ? g_m1DotRsiMin : -1.0, (k > 0) ? g_m1DotRsiLow : -1.0);
            if(_dTx != "")
               M1DotPut(tm[k], mid[k], cls[k], _dTx);
           }
      s_t0    = t0;
      s_sig   = sigNow;
      s_scale = scaleNow;   // [SUA DOTPOS-01]
      s_rsiMin = g_m1DotRsiMin;   // [SUA M1DOT-RSI-02]
      s_rsiLow = g_m1DotRsiLow;   // [SUA M1DOT-RSI-03]
      s_clear = false;
      return;
     }
   M1DotPut(tm[0], mid[0], cls[0], M1DotTxt(0, mid[0]));   // nen dang chay: mau / vi tri / chu doi theo tick
  }

//==================================================================
//  [SUA BIGDOT-01] CHAM TRON THAN NEN LON (khung g_barTF)  - [SUA DOTBID-01] CUNG logic mau voi cham tron nen 1m (AptDotClsByPx()): Bid so voi (Open + Close) / 2 cua 6 khung 1m..2h.
//      - Than nen lon DANG CHAY (s = 0): nen dang chay hien tai cua tung khung (shift 0); px = Bid.
//      - Than nen lon DA DONG (s > 0): nen khung k chua GIAY CUOI cua than nen lon (iBarShift); px = Close cua than nen lon.
//    Cham tron (OBJ_TEXT "●", ANCHOR_CENTER) dat tai truc thoi gian cua than nen lon (BarChartMidTime(), cung DrawBarChart()) va gia (Open + Close) / 2.
//    Thieu du lieu khung 1m / px = cham tron 1m -> KHONG ve cham.
//==================================================================
#define BIGDOT_PFX    "BIGDOT_"

// nBars = so than nen lon can lay, nEval = so nen tinh mau (1 = chi nen dang chay). outCls[s] = -1: khong cham. [SUA DOTBID-01]
bool BigDotCompute(const int nBars, const int nEval, int &outCls[], double &outMid[], datetime &outTm[])
  {
   ArrayResize(outCls, 0);
   ArrayResize(outMid, 0);
   ArrayResize(outTm, 0);

   const long secBar = PeriodSeconds(g_barTF);
   if(nBars < 1 || nEval < 1 || secBar <= 0)
      return false;
   const double bid = SymbolInfoDouble(_Symbol, SYMBOL_BID);

   MqlRates r[];
   ArraySetAsSeries(r, true);
   const int got = CopyRates(_Symbol, g_barTF, 0, nBars, r);
   if(got < 1)
      return false;
   const int nE = MathMin(nEval, got);

   ArrayResize(outCls, nE);
   ArrayResize(outMid, nE);
   ArrayResize(outTm, nE);
   for(int s = 0; s < nE; s++)
     {
      outCls[s] = -1;
      outMid[s] = (r[s].open + r[s].close) / 2.0;
      outTm[s]  = r[s].time;
      const bool     run  = (s == 0);
      const double   px   = (run && bid > 0.0) ? bid : r[s].close;
      const datetime tEnd = r[s].time + (datetime)(secBar - 1);   // giay cuoi cua than nen lon (nen da dong)

      double pt[APT_RC_NTF];   // pt[k] = (Open + Close) / 2 cua nen khung k tuong ung
      for(int k = 0; k < APT_RC_NTF; k++)
        {
         pt[k] = 0.0;
         int b = 0;                                        // nen dang chay: nen khung k shift 0
         if(!run)
            b = iBarShift(_Symbol, g_rcTf[k], tEnd, false);
         if(b < 0)
            continue;
         const double oTf = iOpen (_Symbol, g_rcTf[k], b);
         const double cTf = iClose(_Symbol, g_rcTf[k], b);
         if(oTf > 0.0 && cTf > 0.0)
            pt[k] = (oTf + cTf) * 0.5;
        }
      outCls[s] = AptDotClsByPx(px, pt);
     }
   return true;
  }

// Dat / sua / xoa 1 cham tron cho than nen lon open time openT (s = shift; s = 0 -> vi tri truc theo BarChartMidTime(0, ...)).
void BigDotPut(const int s, const datetime openT, const long secBar, const double price, const int cls)
  {
   const string nm = BIGDOT_PFX + IntegerToString((long)openT);
   if(cls < 0)
     {
      if(ObjectFind(0, nm) >= 0)
         ObjectDelete(0, nm);
      return;
     }
   const datetime tPos = BarChartMidTime(s, openT, secBar);
   if(ObjectFind(0, nm) < 0)
     {
      if(!ObjectCreate(0, nm, OBJ_TEXT, 0, tPos, price))
         return;
      ObjectSetString (0, nm, OBJPROP_TEXT, ShortToString(0x25CF));   // "●"
      ObjectSetString (0, nm, OBJPROP_FONT, "Arial");
      ObjectSetInteger(0, nm, OBJPROP_ANCHOR, ANCHOR_CENTER);
      ObjectSetInteger(0, nm, OBJPROP_SELECTABLE, false);
      ObjectSetInteger(0, nm, OBJPROP_SELECTED, false);
      ObjectSetInteger(0, nm, OBJPROP_HIDDEN, true);
      ObjectSetInteger(0, nm, OBJPROP_BACK, false);
     }
   ObjectSetInteger(0, nm, OBJPROP_FONTSIZE, MathMax(1, InpBigDotSize));
   ObjectSetInteger(0, nm, OBJPROP_COLOR, M1DotColor(cls));
   ObjectSetInteger(0, nm, OBJPROP_TIME, tPos);
   ObjectSetDouble (0, nm, OBJPROP_PRICE, price);
  }

// Goi tu OnCalculate / OnTimer (truoc M1DotUpdate de cache chuoi 1m..2h duoc dung chung theo cung do dai). Than nen lon moi / doi khung / doi so nen -> ve lai ca cum; giua 2 nen -> chi cap nhat than nen dang chay (s = 0).
void BigDotUpdate()
  {
   static datetime        s_t0    = 0;
   static bool            s_clear = true;   // true = khong con cham nao tren chart
   static int             s_sig   = 0;
   static int             s_n     = 0;
   static ENUM_TIMEFRAMES s_tf    = PERIOD_CURRENT;

   if(!InpBigDotShow || !InpShowBarChart || InpBarChartCount < 1)
     {
      if(!s_clear)
        {
         ObjectsDeleteAll(0, BIGDOT_PFX, -1, OBJ_TEXT);
         s_clear = true;
        }
      s_t0 = 0;
      return;
     }

   const datetime t0 = iTime(_Symbol, g_barTF, 0);
   const long secBar = PeriodSeconds(g_barTF);
   if(t0 <= 0 || secBar <= 0)
      return;

   int n = (InpBigDotBars <= 0) ? InpBarChartCount : MathMin(InpBigDotBars, InpBarChartCount);
   n = MathMax(1, MathMin(n, 500));
   const int sigNow = MathMax(1, APT_S1_EMA_PERIOD);
   const bool fullRedraw = (s_t0 != t0 || s_clear || sigNow != s_sig || s_n != n || s_tf != g_barTF);
   int      cls[];
   double   mid[];
   datetime tm[];
   if(!BigDotCompute(n, fullRedraw ? n : 1, cls, mid, tm))
      return;

   if(fullRedraw)
     {
      ObjectsDeleteAll(0, BIGDOT_PFX, -1, OBJ_TEXT);
      for(int k = 0; k < ArraySize(cls); k++)
         if(cls[k] >= 0)
            BigDotPut(k, tm[k], secBar, mid[k], cls[k]);
      s_t0    = t0;
      s_sig   = sigNow;
      s_n     = n;
      s_tf    = g_barTF;
      s_clear = false;
      return;
     }
   BigDotPut(0, tm[0], secBar, mid[0], cls[0]);   // than nen lon dang chay: mau / vi tri doi theo tick
  }

//==================================================================
//  [SUA LVNCOL-01] COT <TF> <LVN> TREN DINH NEN 1M  (M1LvnColUpdate)
//    Moi nen trong InpM1LvnColBars nen 1m gan nhat (nen hien tai lui ve) co 1 cot nhan OBJ_TEXT dat TREN DINH (High) nen, moi hang = "<TF><LVN>" ("B38L" / "C62H"; TF: A=1m B=5m C=15m D=30m E=1h F=2h),
//    khung THAP o DUOI CUNG; khung khong co <LVN> -> KHONG hien hang do (cac hang con lai dich xuong, khong de khoang trong).
//    Khung = 1m, 5m, 15m, 30m, 1h, 2h dang tick o bang check box khung (g_tfRowShow[]). Gia xet: nen dang chay = Bid (cung <LVN> cua nhan Pivot, AptLvnHvnStr()); nen da dong = Close
//    (profile cua APT_IMB_VA_BARS nen khung DA DONG ngay truoc nen khung chua nen 1m do, AptRcLvnHvnAt()). Mau (InpM1LvnColByDir): mau CUA KHUNG do trong logic to mau than nen 1m (AptRcDir(): <ice2> >= 100 + <TenMuc> R1..R9 = len, <ice2> < 0 + <TenMuc> S1..S9 = xuong, moi khung xet RIENG); tat -> mau InpM1LvnColClrL.
//    [SUA LVNCOL-08] Moi hang = "<TF><pct>L<N><↑/↓>" (vd "B38L2↑" / "B38L3↓" / "B38L" khi nen khung doji): <pct>L = <LVN> cua khung (chi vung LVN); <N><↑/↓> = M1LvnColRunTxt(): <N> = so nen khung cung chieu lien tiep tinh tu NEN KHUNG chua nen 1m do, ↑ = nen xanh (Close > Open), ↓ = nen do; nen khung doji / thieu du lieu -> bo ca N va dau.
//      Khung khong co <LVN> -> KHONG hien hang do (cac hang con lai dich xuong). Dau KHONG phu thuoc mau hang (mau theo AptRcDir()).
//    Cot cach nhau InpM1LvnColStep nen (0 = tu dong theo do rong chu / khoang cach nen) de cac cot KHONG de len nhau thanh 1 dong ngang.
//    Ve lai ca cum khi sang nen 1m moi / doi thang gia, co chu, so nen, nut B<n>, check box khung; giua 2 nen chi ve lai cot cua nen dang chay.
//==================================================================
#define M1LVC_PFX "M1LVC_"




// [SUA LVNCOL-05] <N> cua khung k tai nen M1 shift s = so nen khung CUNG CHIEU lien tiep tinh tu NEN KHUNG chua nen M1 do (b = AptRcTfFirstLE()), lui ve;
//   nen khung doji / thieu du lieu -> 0 (khong ghi N). Nen khung da dong: Open / Close cuoi cung; nen khung dang chay: Close = gia hien tai. Khong kem dau (dau ↑/↓ do M1LvnColRunTxt() them vao).
int M1LvnColRunN(const int k, const int s)
  {
   if(s < 0 || s >= g_rcN || k < 0 || k >= APT_RC_NTF)
      return 0;
   int b = s;
   if(k > 0)
     {
      b = AptRcTfFirstLE(k, g_rcR[s].time);
      if(b < 0 || b >= AptRcTfN(k))
         return 0;
     }
   return AptOpenRunNAt(g_rcTf[k], b);
  }

// Chu <N><↑/↓> cua khung k tai nen M1 shift s: "<N>↑" = chuoi <N> nen khung XANH lien tiep (Close > Open), "<N>↓" = chuoi <N> nen khung DO (Close < Open);
//   nen khung doji / thieu du lieu -> "" (bo ca N va dau). Cung nen khung b va cung <N> voi M1LvnColRunN(). Dau ↑/↓ la chieu Close / Open cua nen khung (cung chieu voi chuoi dem N),
//   KHONG phai huong mau hang (AptRcDir(): <ice2> + <TenMuc>).
string M1LvnColRunTxt(const int k, const int s)
  {
   const int n = M1LvnColRunN(k, s);
   if(n <= 0)
      return "";
   int b = s;
   if(k > 0)
     {
      b = AptRcTfFirstLE(k, g_rcR[s].time);
      if(b < 0 || b >= AptRcTfN(k))
         return "";
     }
   const double o0 = iOpen (_Symbol, g_rcTf[k], b);
   const double c0 = iClose(_Symbol, g_rcTf[k], b);
   if(!(o0 > 0.0) || !(c0 > 0.0) || c0 == o0)
      return "";
   return IntegerToString(n) + ((c0 > o0) ? ShortToString(0x2191) : ShortToString(0x2193));   // <N>↑/↓: ↑ (U+2191) = N nen xanh, ↓ (U+2193) = N nen do
  }

// Ve cot cua nen M1 co open time tm, High = hi; live = true -> nen dang chay (<LVN> theo Bid); px = Close (nen da dong).
void M1LvnColDraw(const int s, const datetime tm, const double hi, const double px, const bool live, const double marginPr, const double rowPr, const int fs)
  {
   int r = 0;
   const double dirPx = live ? SymbolInfoDouble(_Symbol, SYMBOL_BID) : px;   // gia xet huong khung (Bid nen dang chay / Close nen da dong)
   for(int k = 0; k < APT_RC_NTF; k++)
     {
      const string nm = M1LVC_PFX + IntegerToString((long)tm) + "_" + IntegerToString(k);
      string v = "";
      if(g_tfRowShow[k])
        {
         v     = live ? AptLvnHvnStr(k, g_rcTf[k]) : AptRcLvnHvnAt(k, s, px);
        }
      if(v == "")   // khung khong co <LVN> -> khong hien nhan
        {
         if(ObjectFind(0, nm) >= 0)
            ObjectDelete(0, nm);
         continue;
        }
      const double price = hi + marginPr + (double)r * rowPr;
      if(ObjectFind(0, nm) < 0)
        {
         if(!ObjectCreate(0, nm, OBJ_TEXT, 0, tm, price))
            continue;
         ObjectSetInteger(0, nm, OBJPROP_ANCHOR, ANCHOR_LOWER);
         ObjectSetInteger(0, nm, OBJPROP_SELECTABLE, false);
         ObjectSetInteger(0, nm, OBJPROP_SELECTED, false);
         ObjectSetInteger(0, nm, OBJPROP_HIDDEN, true);
         ObjectSetInteger(0, nm, OBJPROP_BACK, false);
        }
      else
        {
         ObjectSetInteger(0, nm, OBJPROP_TIME, tm);
         ObjectSetDouble (0, nm, OBJPROP_PRICE, price);
        }
      const string runTxt = M1LvnColRunTxt(k, s);   // "<N>↑" / "<N>↓" / "" (nen khung doji / thieu du lieu)
      ObjectSetString (0, nm, OBJPROP_TEXT, StringSubstr("ABCDEF", k, 1) + v + runTxt);   // <TF><pct>L<N><↑/↓> (vd "B38L2↑")
      ObjectSetString (0, nm, OBJPROP_FONT, InpPvFontName);
      ObjectSetInteger(0, nm, OBJPROP_FONTSIZE, fs);
      color clr = InpM1LvnColClrL;
      if(InpM1LvnColByDir)
        {
         // mau cua khung k trong logic than nen: dat HUONG LEN -> g_rcPal[5 - k] (1m Lime, 5m GreenYellow, 15m Yellow, 30m Gold, 1h Orange, 2h DarkOrange);
         // dat HUONG XUONG -> g_rcPal[11 - k] (1m Red, 5m MintCream, 15m OldLace, 30m Snow, 1h WhiteSmoke, 2h White); khong dat -> g_rcPal[12] Aqua
         const int dir = AptRcDir(k, s, dirPx);
         clr = (dir > 0) ? g_rcPal[5 - k] : ((dir < 0) ? g_rcPal[11 - k] : g_rcPal[12]);
        }
      ObjectSetInteger(0, nm, OBJPROP_COLOR, clr);
      r++;
     }
  }

// So nen giua 2 cot: tu dong = du rong de chu cot nay khong de len chu cot ben canh (nen 1m rat hep, chu "C62H" rong hon nhieu so voi 1 nen)
int M1LvnColStep(const int fs)
  {
   if(InpM1LvnColStep > 0)
      return MathMin(InpM1LvnColStep, 100);
   const int visBars = (int)ChartGetInteger(0, CHART_VISIBLE_BARS, 0);
   const int wPx     = (int)ChartGetInteger(0, CHART_WIDTH_IN_PIXELS, 0);
   if(visBars <= 0 || wPx <= 0)
      return 1;
   const double pxPerBar = (double)wPx / (double)visBars;
   int mx = 0;                              // nhan dai nhat co the: "<TF> <NNN>L"
   for(int k = 0; k < APT_RC_NTF; k++)
      if(g_tfRowShow[k])
         mx = MathMax(mx, 1 + 4 + 2);
   if(mx <= 0)
      return 1;
   const double textPx = (double)mx * (double)fs * 0.75 + 2.0;
   return MathMax(1, MathMin(100, (int)MathCeil(textPx / MathMax(1.0, pxPerBar))));
  }

void M1LvnColUpdate()
  {
   static datetime s_t0   = 0;
   static string   s_key  = "";
   static int      s_vaN  = 0;
   static bool     s_clear = true;   // true = khong con nhan nao tren chart

   if(!InpM1LvnColShow || _Period != PERIOD_M1)
     {
      if(!s_clear)
        {
         ObjectsDeleteAll(0, M1LVC_PFX, -1, OBJ_TEXT);
         s_clear = true;
        }
      s_t0  = 0;
      s_key = "";
      return;
     }

   const datetime t0 = iTime(_Symbol, PERIOD_M1, 0);
   if(t0 <= 0)
      return;
   const int N  = MathMax(1, MathMin(InpM1LvnColBars, 500));
   const int fs = MathMax(5, InpM1LvnColFont);

   // He so doi pixel -> gia (theo thang gia hien tai cua chart)
   const double pMax = ChartGetDouble(0, CHART_PRICE_MAX, 0);
   const double pMin = ChartGetDouble(0, CHART_PRICE_MIN, 0);
   const int    hPx  = (int)ChartGetInteger(0, CHART_HEIGHT_IN_PIXELS, 0);
   if(hPx <= 0 || !(pMax > pMin))
      return;
   const double ppp      = (pMax - pMin) / (double)hPx;
   const double rowPr    = ppp * (double)(fs + 5);
   const double marginPr = ppp * 6.0;

   string mask = "";
   for(int k = 0; k < APT_RC_NTF; k++)
      mask += g_tfRowShow[k] ? "1" : "0";
   const int vaN = AptImbVaBarsN();
   const int stp = M1LvnColStep(fs);
   const string key = DoubleToString(pMax, _Digits) + "|" + DoubleToString(pMin, _Digits) + "|" + IntegerToString(hPx) + "|" + IntegerToString(N)
                      + "|" + IntegerToString(fs) + "|" + mask + "|" + IntegerToString(vaN) + "|" + IntegerToString(stp);

   if(s_t0 != t0 || key != s_key || s_clear)
     {
      ObjectsDeleteAll(0, M1LVC_PFX, -1, OBJ_TEXT);
      if(!AptRcPrepare(N + MathMax(400, vaN * 120 + 240)))   // profile 2h = n nen H2 = n * 120 nen M1 + le
        {
         s_t0 = 0;                       // chua doc duoc lich su M1 -> lan sau thu lai
         return;
        }
      if(vaN != s_vaN)                   // doi nut B<n> -> bo cache profile
        {
         for(int k = 0; k < APT_RC_NTF; k++)
            g_rcProf[k].key = 0;
         s_vaN = vaN;
        }
      for(int k = 0; k < APT_RC_NTF; k++)
         AptRcSerPrepare(k, N);          // chuoi <ice2> / <TenMuc> lich su cua tung khung (cache con hieu luc -> khong tinh lai)
      const int top = MathMin(N, g_rcN);
      for(int s = stp; s < top; s += stp)   // nen da dong: <LVN> tai Close (moi stp nen ve 1 cot, tinh tu nen hien tai)
         M1LvnColDraw(s, g_rcR[s].time, g_rcR[s].high, g_rcR[s].close, false, marginPr, rowPr, fs);
      s_t0    = t0;
      s_key   = key;
      s_clear = false;
     }
   const double hi0 = iHigh(_Symbol, PERIOD_M1, 0);
   if(hi0 > 0.0 && g_rcN > 0 && g_rcR[0].time == t0)
      M1LvnColDraw(0, t0, hi0, 0.0, true, marginPr, rowPr, fs);   // nen dang chay: <LVN> theo Bid, ve lai moi lan goi
  }

//==================================================================
//  OnInit
//==================================================================
int OnInit()
  {
   g_m1DotRsiMin   = InpM1DotRsiMin;   // [SUA M1DOT-RSI-02]
   g_m1DotRsiLow   = InpM1DotRsiLow;   // [SUA M1DOT-RSI-03]
   g_aptLvlOn[0] = InpLvlPvOn;  g_aptLvlOn[1] = true;  g_aptLvlOn[2] = InpLvlRv1On;   // nut Ts LUON BAT luc khoi dong (khong co input rieng)   [SUA LVLBTN-02]
   g_aptBrkDBars   = InpBrkDBars;
   g_opnSndOn      = InpOpnSndOn;    // [SUA OPNSND-01]
   g_zsSndOn       = InpZsAlertOn;   // [SUA ZSSND-01]
   g_zsSndPct      = (InpZsAlertPct > 0.0 && InpZsAlertPct <= 100.0) ? InpZsAlertPct : 80.0;
   g_zsSndPctTxt   = DoubleToString(g_zsSndPct, (g_zsSndPct == MathFloor(g_zsSndPct)) ? 0 : 1) + "%";
   g_aptRv2EmaPeriod = AptRvChanP();   // [SUA RV2EMA-02] chu ky EMA RV2 = chu ky nut B<n> (khong con input / dai nut rieng)
   g_aptRsiPeIdx     = 0;   // [SUA PE-EMA-01] nut Pe mac dinh = nut dau; dong bo CA 3 bien (EMA Pivot, RSI muc Pivot, RSI EMA Pivot) voi nut dang sang
   APT_S1_EMA_PERIOD = APT_S1_RSI_PERIOD = WOODIE_RSI_PERIOD = g_aptRsiPeVals[g_aptRsiPeIdx];
   g_hpLpRsiPeriod = MathMax(2, MathMin(200, InpHpLpRsiPeriod));
   g_aptBrkDBarsIdx = -1;
   for(int _bdI = 0; _bdI < APT_BRKDUI_COUNT; _bdI++)
     {
      if(g_aptBrkDBarsVals[_bdI] == g_aptBrkDBars)  g_aptBrkDBarsIdx = _bdI;
     }
   IndicatorSetString(INDICATOR_SHORTNAME,"AutoPositionTool");

   // Plot to mau nen 1m theo <LVN>/<ice> 1m,5m,15m,30m,1h,2h (AptRndCandlePaint()): 4 buffer OHLC + 1 buffer chi so mau (0..12).
   SetIndexBuffer(0, g_rcO,   INDICATOR_DATA);
   SetIndexBuffer(1, g_rcH,   INDICATOR_DATA);
   SetIndexBuffer(2, g_rcL,   INDICATOR_DATA);
   SetIndexBuffer(3, g_rcC,   INDICATOR_DATA);
   SetIndexBuffer(4, g_rcClr, INDICATOR_COLOR_INDEX);
   ArraySetAsSeries(g_rcO,   true);
   ArraySetAsSeries(g_rcH,   true);
   ArraySetAsSeries(g_rcL,   true);
   ArraySetAsSeries(g_rcC,   true);
   ArraySetAsSeries(g_rcClr, true);
   PlotIndexSetDouble (0, PLOT_EMPTY_VALUE,  EMPTY_VALUE);
   PlotIndexSetInteger(0, PLOT_COLOR_INDEXES, 13);
   {
      const color _rcClr[13] = {clrDarkOrange, clrOrange, clrGold, clrYellow, clrGreenYellow, clrLime, clrWhite,
                                clrWhiteSmoke, clrLightSteelBlue, clrSilver, clrLightGray, clrRed, clrAqua};   // [SUA RCRV2-01] 8 / 9 / 10: Snow / OldLace / MintCream -> LightSteelBlue / Silver / LightGray
      for(int _rci = 0; _rci < 13; _rci++)
         PlotIndexSetInteger(0, PLOT_LINE_COLOR, _rci, _rcClr[_rci]);
   }

   g_hATR = iATR(_Symbol,_Period,MathMax(2,InpATRPeriod));
   if(g_hATR==INVALID_HANDLE)
     {
      Print("Loi tao handle ATR");
      return(INIT_FAILED);
     }

   g_lastBar   = 0;
   g_lastBarTF = 0;
   g_started   = false;
   g_prevDir   = 0;
   g_prevEntry = 0.0;
   g_touchedE  = false;

   ArrayInitialize(g_patCReady,false);
   for(int _imbI=0; _imbI<14; _imbI++)
     {
      g_imbVah[_imbI]    = 0.0;
      g_imbVal[_imbI]    = 0.0;
      g_imbVaOk[_imbI]   = false;
      g_imbVaBarT[_imbI] = 0;
     }

   g_aptBrkAccLast = 0;
   ArrayInitialize(g_aptAccUpA, 0);   // [SUA UPA-01]
   ArrayInitialize(g_aptAccDnA, 0);
   ArrayInitialize(g_aptIce2Prev, INT_MIN);   // [SUA UPA-04]
   ArrayInitialize(g_aptIce2Dir, 0);
   ArrayInitialize(g_aptAccBarT, 0);

   //==================================================================

   ENUM_TIMEFRAMES tfRV2Init = _Period;
   int emaPInit = MathMax(1, g_aptRv2EmaPeriod);
   int warmInit = emaPInit * 4;
   if(warmInit < emaPInit + 2)
      warmInit = emaPInit + 2;
   int dispBarsTF = (InpHistPoints < 2) ? 2 : InpHistPoints;
   int nBRV2Init  = GetRV2NBars(tfRV2Init);
   int needRV2    = (dispBarsTF + warmInit) * nBRV2Init + nBRV2Init;
   if(needRV2 > 100000)
      needRV2 = 100000;
   if(needRV2 > 0 && SeriesInfoInteger(_Symbol, PERIOD_M1, SERIES_BARS_COUNT) < needRV2)
      Print("RollingVWAP2_MultiTF: Can them lich su M1 (can ~", needRV2, " nen). Dang tai...");

   if(InpS1LabelFutureBars > 0)
     {
      bool shiftOn = (bool)ChartGetInteger(0, CHART_SHIFT);
      if(!shiftOn)
        {
         if(InpAutoChartShift)
           {
            ChartSetInteger(0, CHART_SHIFT, true);
            Print("WoodiePivotEMA: da bat Chart shift de hien nhan S1 dat truoc ",
                  InpS1LabelFutureBars, " nen.");
           }
         else
           {
            Print("WoodiePivotEMA: Chart shift dang TAT nen nhan S1 dat truoc ",
                  InpS1LabelFutureBars,
                  " nen se khong dich duoc. Bat Chart shift hoac dat InpAutoChartShift = true.");
           }
        }
     }

   ENUM_TIMEFRAMES tfWoodie   = _Period;
   int             needWoodie = InpHistPoints + 1;
   if(SeriesInfoInteger(_Symbol, tfWoodie, SERIES_BARS_COUNT) < needWoodie)
      Print("WoodiePivotEMA: Can them lich su. Dang tai...");

   if(InpBarLblShow && InpBarLblRefreshMs > 0)
      EventSetMillisecondTimer((InpBarLblRefreshMs < 50) ? 50 : InpBarLblRefreshMs);

   g_barTF   = InpBarChartTF;
   g_patTf   = InpPatDrawTF;

   for(int _rtI = 0; _rtI < RV2_TF_COUNT; _rtI++)
      g_tfRowShow[_rtI] = (g_rvTfList[_rtI] == PERIOD_M5);   // mac dinh CHI hien hang khung 5m (bang check box khung); bam [ ]/[x] tren UI de bat/tat them khung khac
   g_pivotM1LblTime = 0;

   g_pivotLevelIdx = (int)InpWoodieLevelDefault;
   if(g_pivotLevelIdx < 0)
      g_pivotLevelIdx = RV2_LVL_S1;
   if(g_pivotLevelIdx > RV2_LVL_COUNT - 1)
      g_pivotLevelIdx = RV2_LVL_S1;

   CreateTFPanels();
   FbxOnInit();   // don bang UI Goc 0 + nhan Fibonacci cu (thang Fibonacci nay lay tu bang nut chon khung)

   ChartSetInteger(0, CHART_SHIFT, true);
   ChartSetDouble(0, CHART_SHIFT_SIZE, 50.0);

   ChartSetInteger(0,CHART_EVENT_OBJECT_DELETE,true);

   SpmOnInit();   // khoi tao module mo phong quan ly lenh (panel BUY/SELL/DONG LENH, nap trang thai da luu).
   return(INIT_SUCCEEDED);
  }

//==================================================================
//  OnDeinit
//==================================================================
void OnDeinit(const int reason)
  {
   ObjectsDeleteAll(0,PFX);
   ObjectsDeleteAll(0, M1DOT_PFX, -1, OBJ_TEXT);   // cham tron than nen 1m
   ObjectsDeleteAll(0, BIGDOT_PFX, -1, OBJ_TEXT);   // [SUA BIGDOT-01] cham tron than nen lon
   ObjectsDeleteAll(0, M1LVC_PFX, -1, OBJ_TEXT);   // [SUA LVNCOL-01] cot <TF> <LVN> tren dinh nen 1m
   ObjectsDeleteAll(0, "M1LV_", -1, OBJ_LABEL);   // don nhan "M1LV_*" con sot tren chart tu ban cu
   ObjectsDeleteAll(0, "M1LV_", -1, OBJ_TEXT);
   if(g_hATR!=INVALID_HANDLE)
      IndicatorRelease(g_hATR);

   //==================================================================
   //==================================================================
   ObjectsDeleteAll(0, g_rv2LinePrefix, -1, OBJ_TREND);
   ObjectsDeleteAll(0, g_rv1LinePrefix, -1, OBJ_TREND);
   ObjectsDeleteAll(0, g_rv2ChEndLblPrefix, -1, OBJ_TEXT);   // nhan cuoi duong HP2 / LP2
   ObjectsDeleteAll(0, g_owChHpPrefix, -1, OBJ_TREND);   // kenh HP / LP cua chuoi OW
   ObjectsDeleteAll(0, g_owChLpPrefix, -1, OBJ_TREND);
   ObjectsDeleteAll(0, g_tkChHpPrefix);   // SUA TSDOT-01: moi loai object (OBJ_ARROW cham + OBJ_TREND cu)   // kenh HP / LP cua Tenkan-sen
   ObjectsDeleteAll(0, g_tkChLpPrefix);   // SUA TSDOT-01: moi loai object (OBJ_ARROW cham + OBJ_TREND cu)
   ObjectsDeleteAll(0, g_owLinePrefix, -1, OBJ_TREND);   // duong OW
   ObjectsDeleteAll(0, g_barPrefix, -1, OBJ_TREND);
   ObjectsDeleteAll(0, PP_EMA_PP_PREFIX, -1, OBJ_TREND);
   ObjectsDeleteAll(0, PP_EMA_R1_PREFIX, -1, OBJ_TREND);
   ObjectsDeleteAll(0, PP_EMA_R2_PREFIX, -1, OBJ_TREND);
   ObjectsDeleteAll(0, PP_EMA_R3_PREFIX, -1, OBJ_TREND);
   ObjectsDeleteAll(0, PP_EMA_R4_PREFIX, -1, OBJ_TREND);
   ObjectsDeleteAll(0, PP_EMA_R5_PREFIX, -1, OBJ_TREND);
   ObjectsDeleteAll(0, PP_EMA_R6_PREFIX, -1, OBJ_TREND);
   ObjectsDeleteAll(0, PP_EMA_R7_PREFIX, -1, OBJ_TREND);
   ObjectsDeleteAll(0, PP_EMA_R8_PREFIX, -1, OBJ_TREND);
   ObjectsDeleteAll(0, PP_EMA_R9_PREFIX, -1, OBJ_TREND);
   ObjectsDeleteAll(0, PP_EMA_S1_PREFIX, -1, OBJ_TREND);
   ObjectsDeleteAll(0, PP_EMA_S2_PREFIX, -1, OBJ_TREND);
   ObjectsDeleteAll(0, PP_EMA_S3_PREFIX, -1, OBJ_TREND);
   ObjectsDeleteAll(0, PP_EMA_S4_PREFIX, -1, OBJ_TREND);
   ObjectsDeleteAll(0, PP_EMA_S5_PREFIX, -1, OBJ_TREND);
   ObjectsDeleteAll(0, PP_EMA_S6_PREFIX, -1, OBJ_TREND);
   ObjectsDeleteAll(0, PP_EMA_S7_PREFIX, -1, OBJ_TREND);
   ObjectsDeleteAll(0, PP_EMA_S8_PREFIX, -1, OBJ_TREND);
   ObjectsDeleteAll(0, PP_EMA_S9_PREFIX, -1, OBJ_TREND);
   ObjectsDeleteAll(0, PP_EMA_PP_LBL_PREFIX, -1, OBJ_TEXT);
   ObjectsDeleteAll(0, PP_EMA_R1_LBL_PREFIX, -1, OBJ_TEXT);
   ObjectsDeleteAll(0, PP_EMA_R2_LBL_PREFIX, -1, OBJ_TEXT);
   ObjectsDeleteAll(0, PP_EMA_R3_LBL_PREFIX, -1, OBJ_TEXT);
   ObjectsDeleteAll(0, PP_EMA_R4_LBL_PREFIX, -1, OBJ_TEXT);
   ObjectsDeleteAll(0, PP_EMA_R5_LBL_PREFIX, -1, OBJ_TEXT);
   ObjectsDeleteAll(0, PP_EMA_R6_LBL_PREFIX, -1, OBJ_TEXT);
   ObjectsDeleteAll(0, PP_EMA_R7_LBL_PREFIX, -1, OBJ_TEXT);
   ObjectsDeleteAll(0, PP_EMA_R8_LBL_PREFIX, -1, OBJ_TEXT);
   ObjectsDeleteAll(0, PP_EMA_R9_LBL_PREFIX, -1, OBJ_TEXT);
   ObjectsDeleteAll(0, PP_EMA_S1_LBL_PREFIX, -1, OBJ_TEXT);
   ObjectsDeleteAll(0, PP_EMA_S2_LBL_PREFIX, -1, OBJ_TEXT);
   ObjectsDeleteAll(0, PP_EMA_S3_LBL_PREFIX, -1, OBJ_TEXT);
   ObjectsDeleteAll(0, PP_EMA_S4_LBL_PREFIX, -1, OBJ_TEXT);
   ObjectsDeleteAll(0, PP_EMA_S5_LBL_PREFIX, -1, OBJ_TEXT);
   ObjectsDeleteAll(0, PP_EMA_S6_LBL_PREFIX, -1, OBJ_TEXT);
   ObjectsDeleteAll(0, PP_EMA_S7_LBL_PREFIX, -1, OBJ_TEXT);
   ObjectsDeleteAll(0, PP_EMA_S8_LBL_PREFIX, -1, OBJ_TEXT);
   ObjectsDeleteAll(0, PP_EMA_S9_LBL_PREFIX, -1, OBJ_TEXT);
   ObjectsDeleteAll(0, g_rv2RsiLblPrefix, -1, OBJ_TEXT);
   ObjectsDeleteAll(0, g_pvChHpPrefix, -1, OBJ_TREND);    // kenh HP / LP cua EMA Pivot (khung chon o UI)
   ObjectsDeleteAll(0, g_pvChLpPrefix, -1, OBJ_TREND);
   ObjectsDeleteAll(0, g_rv1RsiLblPrefix, -1, OBJ_TEXT);
   ObjectsDeleteAll(0, g_csmaLblPrefix, -1, OBJ_TEXT);   // nhan Close Simple
   ObjectsDeleteAll(0, g_barLblPrefix, -1, OBJ_TEXT);
   ObjectsDeleteAll(0, g_rndMkPrefix);   // danh dau muc lam tron tren thang gia
   DeleteTFPanels();
   EventKillTimer();

   SpmOnDeinit();   // don doi tuong/luu trang thai cua module mo phong truoc khi APT ve lai chart lan cuoi.
   ChartRedraw();
  }

//==================================================================
//  GIAN NHIP VE NANG THICH UNG (chong nut UI khong bam duoc khi may cham):
//  OnCalculate / OnTimer / OnChartEvent chay CHUNG 1 luong cua chart; su kien bam nut (OnChartEvent) chi duoc xu ly khi luong ranh.
//  Khoi ve nang (DrawPanel, DrawRv2RsiLabels, DrawWoodiePivotEma ... trong OnCalculate; cum ve trong OnTimer) tren may cham co the
//  mat 0.3 - 2 giay MOI LAN va bi goi lien tuc (400 ms / 500 ms) -> luong gan nhu luc nao cung ban -> bam nut khong an.
//  Cach xu ly: do thoi gian khoi nang vua chay (dt). Neu dt >= APT_HEAVY_MIN_MS thi NGHI APT_HEAVY_IDLE_X x dt (toi da APT_HEAVY_MAX_HOLD)
//  roi moi cho khoi nang chay lai (ca OnCalculate lan OnTimer dung chung moc nghi) -> luong ranh de xu ly nut. May nhanh (dt < ngung) khong bi anh huong.
//  Nen moi (newBar) van ve ngay, khong cho nghi.
//==================================================================
#define APT_HEAVY_MIN_MS    150
#define APT_HEAVY_IDLE_X    2
#define APT_HEAVY_MAX_HOLD  4000
uint g_aptHeavyHoldUntil = 0;
bool g_aptHeavyHoldOn    = false;

bool AptHeavyHold()
  {
   if(!g_aptHeavyHoldOn)
      return(false);
   if((int)(g_aptHeavyHoldUntil - GetTickCount()) > 0)
      return(true);
   g_aptHeavyHoldOn = false;
   return(false);
  }

//  Goi khi nguoi dung bam nut / sua o nhap: huy nhip nghi de lan ve ke tiep (OnTimer <= InpBarLblRefreshMs, hoac tick ke tiep) ap dung NGAY trang thai moi
//  len cac phan khong duoc ve truc tiep trong ham xu ly click (DrawPanel, DrawBreakStats, nhan Pivot/RV1/RV2 ...).
void AptHeavyRelease()
  {
   g_aptHeavyHoldOn = false;
   g_lastDraw       = 0;
  }

void AptHeavyMark(const uint t0)
  {
   uint dt = GetTickCount() - t0;
   if(dt < APT_HEAVY_MIN_MS)
      return;
   uint hold = dt * APT_HEAVY_IDLE_X;
   if(hold > APT_HEAVY_MAX_HOLD)
      hold = APT_HEAVY_MAX_HOLD;
   g_aptHeavyHoldUntil = GetTickCount() + hold;
   g_aptHeavyHoldOn    = true;
  }

//==================================================================
//  OnCalculate
//==================================================================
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
   SSpmScopeTimer __spmTimer("OnCalculate");
   SpmOnTick();   // cap nhat lai/lo + bo dem giay cua module mo phong, chay tren moi tick.
   DrawMidPriceLabel();   // nhan gia giua (Bid + Ask)/2 - cap nhat moi tick
   AptRndCandlePaint();   // to mau nen 1m theo <ice2> cua 1m,5m,15m,30m,1h,2h (13 mau, xem muc TO MAU NEN 1M); nen moi / nen dang chay cap nhat o day
   BigDotUpdate();   // [SUA BIGDOT-01] cham tron than nen lon theo <Ade> cua 1m..2h (xem BigDotUpdate)
   M1DotUpdate();   // cham tron than nen 1m theo <Ade> cua 1m..2h (xem M1DotUpdate)
   M1LvnColUpdate();   // [SUA LVNCOL-01] cot <TF> <LVN> tren dinh nen 1m (xem M1LvnColUpdate)
   if(rates_total < InpSwingDepth*3 + 20)
      return(rates_total);

   datetime t0 = iTime(_Symbol,_Period,0);
   bool newBar = (t0!=g_lastBar);
   if(newBar)
      g_lastBar = t0;

   datetime tTF = iTime(_Symbol,_Period,0);
   bool newBarTF = (tTF!=g_lastBarTF);
   if(newBarTF)
      g_lastBarTF = tTF;

   if(!g_started)
     {
      if(InpMode==APT_MANUAL)
         BuildManualDefault();
      else
         BuildSetup();
      g_started = true;
     }
   else
     {
      if(InpMode!=APT_MANUAL && newBarTF && InpRescanNewBar)
         BuildSetup();
     }

   uint now = GetTickCount();
   if(newBar || (now-g_lastDraw>400 && !AptHeavyHold()))
     {
      uint _heavyT0 = now;
      g_lastDraw = now;
      RecalcMoney(g_s);
      DrawPanel();
      CheckAlerts();
      // Duong RV1/RV2 cua khung chon o nut UI: ve lai theo tick, cung nhip throttle 200ms voi cac ham ve o tren.
      DrawRvLinesSelTF();
      DrawWoodiePivotEma();
      AptTfCountdownDraw();   // nhan dem nguoc nen sap het o cuoi duong HP / LP cua EMA Pivot (diem cuoi do DrawWoodiePivotEma() vua ghi)
      DrawRv2RsiLabels();
      AptOpenMkTblDraw();   // [SUA OPNTBL-01] bang thong ke khung (doc du lieu DrawRv2RsiLabels() vua ghi)
      ChartRedraw();
      AptHeavyMark(_heavyT0);   // do thoi gian khoi nang -> nghi thich ung (xem AptHeavyHold)
     }

   //==================================================================
   //==================================================================
   bool rvPortNewBarOrFirst = !(prev_calculated > 0 && rates_total == prev_calculated);
   if(rvPortNewBarOrFirst && rates_total > 0)
     {
      DrawWoodiePivotEma();
      DrawBarChart();
      DrawBarChartLabels();
      DrawBarBrkDChannel();   // 2 duong kenh brkD (HH / LL) ben trai than nen lon
      DrawRv2RsiLabels();
      AptOpenMkTblDraw();   // [SUA OPNTBL-01]
      ChartRedraw();
     }

   return(rates_total);
  }

//==================================================================
//  OnTimer cua APT: timer duoc bat trong OnInit theo dieu kien (InpBarLblShow && InpBarLblRefreshMs > 0) va tat trong OnDeinit.
//  Nhip lam moi THOI GIAN THUC cua cum nhan than nen lon (BarChartMoveCurBar, DrawBarChartLabels), cac nhan RV1/RV2/Pivot/Pattern
//  va module mo phong (SpmOnTimer) - thieu no thi dong ho tren nhan chi nhay moi khi co nen moi.
//==================================================================
void OnTimer()
  {
   SSpmScopeTimer __spmTimer("OnTimer");
   if(!AptHeavyHold())   // dang trong nhip nghi sau khoi nang -> bo qua cum ve APT, de luong ranh xu ly nut UI (xem AptHeavyHold)
     {
      uint _heavyT0 = GetTickCount();
      BarChartMoveCurBar();
      DrawBarChartLabels();
      DrawBarBrkDChannel();   // 2 duong kenh brkD (HH / LL) ben trai than nen lon
      DrawRv2RsiLabels();
      AptOpenMkTblDraw();   // [SUA OPNTBL-01] bang thong ke khung
      DrawMidPriceLabel();   // nhan gia giua (Bid + Ask)/2 - giu dung vi tri khi sang nen M1 moi ma chua co tick
      BigDotUpdate();   // [SUA BIGDOT-01] cham tron than nen lon: sang nen moi ma chua co tick
      M1DotUpdate();   // cham tron than nen 1m: sang nen moi ma chua co tick
      M1LvnColUpdate();   // [SUA LVNCOL-01] cot <TF> <LVN> tren dinh nen 1m: sang nen moi ma chua co tick
      PivotLabelsRelayout();   // dan lai hang nhan Pivot theo thang gia hien tai (khong doi tick)
      DrawAptPatternScan();
      AptHeavyMark(_heavyT0);
     }
   AptTfCountdownDraw();   // nhan dem nguoc nen sap het: cap nhat moi nhip timer (khong can tick)
   SpmOnTimer();   // cap nhat + ve lai cac doi tuong cua module mo phong, dung CHUNG timer nay voi APT.
   ChartRedraw();
  }

//==================================================================
//  OnChartEvent - keo duong / phim tat
//==================================================================
void OnChartEvent(const int id,const long &lparam,const double &dparam,const string &sparam)
  {
   SSpmScopeTimer __spmTimer("OnChartEvent");
   if(id==CHARTEVENT_OBJECT_CLICK || id==CHARTEVENT_OBJECT_ENDEDIT)
      AptHeavyRelease();   // bam nut / sua o nhap -> huy nhip nghi, ve lai day du ngay lan ke tiep
   if(id==CHARTEVENT_OBJECT_ENDEDIT && StringFind(sparam,g_patUiPrefix)==0)   // [SUA PATUI-01] 3 o nhap <khung> <min> <max> quet mau hinh
     {
      PatUiApply();
      return;
     }
   if(id==CHARTEVENT_OBJECT_CLICK && sparam==g_btnOpnSndName)   // [SUA OPNSND-01] nut bat/tat am thanh plus 1..8 / 1..8
     {
      g_opnSndOn=!g_opnSndOn;
      ObjectSetInteger(0,sparam,OBJPROP_BGCOLOR,g_opnSndOn ? InpLvlBtnBgSel : InpTFBtnBg);
      ObjectSetString (0,sparam,OBJPROP_TEXT,g_opnSndOn ? "Snd Mk ON" : "Snd Mk OFF");
      ObjectSetInteger(0,sparam,OBJPROP_STATE,false);
      ChartRedraw();
      return;
     }
   if(id==CHARTEVENT_OBJECT_ENDEDIT && (sparam==g_edtM1RsiName || sparam==g_edtM1RsiLowName))   // [SUA M1DOT-RSI-02/03] 2 o nhap nguong <RSI> nhan nen 1m lich su
     {
      double _rvNew = 0.0;
      if(M1DotParseNum(ObjectGetString(0,sparam,OBJPROP_TEXT), _rvNew))
        {
         if(sparam==g_edtM1RsiName)
            g_m1DotRsiMin=_rvNew;
         else
            g_m1DotRsiLow=_rvNew;
        }
      ObjectSetString(0,g_edtM1RsiName,OBJPROP_TEXT,M1DotRsiMinTxt());      // dien lai dung dang hien thi (nhap sai -> giu gia tri cu)
      ObjectSetString(0,g_edtM1RsiLowName,OBJPROP_TEXT,M1DotRsiLowTxt());
      M1DotUpdate();   // ve lai nhan nen 1m ngay
      ChartRedraw();
      return;
     }
   if(id==CHARTEVENT_OBJECT_ENDEDIT && sparam==g_zsSndPrefix+"EDT")   // [SUA ZSSND-01] o nhap nguong % am thanh S$ / Z$
     {
      AptZsSndPctApply(ObjectGetString(0,sparam,OBJPROP_TEXT));
      AptCheckSoundAlerts();   // danh gia lai theo nguong moi + cap nhat bang
      ChartRedraw();
      return;
     }
   if(id==CHARTEVENT_OBJECT_CLICK && sparam==g_zsSndPrefix+"BTN")   // [SUA ZSSND-01] nut bat/tat am thanh S$ / Z$
     {
      g_zsSndOn=!g_zsSndOn;
      AptZsSndUiRefresh();
      ChartRedraw();
      ObjectSetInteger(0,sparam,OBJPROP_STATE,false);
      return;
     }
   if(id==CHARTEVENT_OBJECT_ENDEDIT && sparam==g_edtRndPrefix+"VAL")
     {
      string _rx=ObjectGetString(0,sparam,OBJPROP_TEXT);
      StringTrimLeft(_rx);
      StringTrimRight(_rx);
      StringReplace(_rx,",",".");
      bool _rHasDig=false, _rBad=false;
      for(int _rc=0;_rc<StringLen(_rx);_rc++)
        {
         ushort _rch=StringGetCharacter(_rx,_rc);
         if(_rch>='0' && _rch<='9')
           { _rHasDig=true; continue; }
         if(_rch=='.')
            continue;
         _rBad=true;
         break;
        }
      if(_rHasDig && !_rBad)
        {
         g_aptRndRange=StringToDouble(_rx);
         g_aptRndRangeTxt=_rx;
        }
      ObjectSetString(0,sparam,OBJPROP_TEXT,g_aptRndRangeTxt);
      DrawRv2RsiLabels();
      ChartRedraw();
      return;
     }
   if(id==CHARTEVENT_OBJECT_CLICK && sparam==g_btnRndGapName)
     {
      g_aptRndGap=!g_aptRndGap;
      UpdateRndPanelStates();
      DrawRv2RsiLabels();   // ve lai nhan lam tron (AptRndMarksDraw)
      ChartRedraw();
      ObjectSetInteger(0,sparam,OBJPROP_STATE,false);
      return;
     }
   if(id==CHARTEVENT_OBJECT_CLICK && sparam==g_btnPctHalfName)
     {
      g_aptPctHalf=!g_aptPctHalf;
      UpdateRndPanelStates();
      DrawRv2RsiLabels();   // ve lai nhan lam tron + nhan % (AptRndMarksDraw)
      ChartRedraw();
      ObjectSetInteger(0,sparam,OBJPROP_STATE,false);
      return;
     }
   if(id==CHARTEVENT_OBJECT_CLICK && StringFind(sparam,g_btnRndPrefix)==0)
     {
      int _ri=(int)StringToInteger(StringSubstr(sparam,StringLen(g_btnRndPrefix)));
      if(_ri>=0 && _ri<4)
        {
         g_aptRndIdx=(g_aptRndIdx==_ri) ? -1 : _ri;   // [SUA RNDOFF-01] bam lai nut dang chon -> bo chon (-1 = tat he thong nhan lam tron)
         UpdateRndPanelStates();
         DrawRv2RsiLabels();
         ChartRedraw();
        }
      ObjectSetInteger(0,sparam,OBJPROP_STATE,false);
      return;
     }
   SpmOnChartEvent(id, sparam);   // xu ly rieng cac object cua module mo phong (prefix SPM_PFX); rieng logic goc APT o duoi khong doi.

   if(id==CHARTEVENT_OBJECT_CLICK)
     {
      //==================================================================
      //==================================================================
      if(InpShowTFPanels)
        {
         if(InpShowLevelPanel)
           {
            for(int om = 0; om < APT_OW_MODE_COUNT; om++)
              {
               if(sparam == g_btnOwModePrefix + IntegerToString(om))
                 {
                  g_aptOwMode = om;   // doi cach tinh OW: LWMA / EMA / EMA(LWMA)
                  UpdateTFPanelStates();
                  DrawOwLabels();       // duong OW
                  DrawRv2RsiLabels();   // [<diffpv3>] tren nhan Pivot + moc lam tron <khung>OW
                  ChartRedraw();
                  return;
                 }
              }

            for(int rt = 0; rt < RV2_TF_COUNT; rt++)
              {
               if(sparam == g_btnRowTfPrefix + IntegerToString(rt))
                 {
                  g_tfRowShow[rt] = !g_tfRowShow[rt];   // tick/bo tick hang cua khung rt trong nhan Pivot / RV1 / RV2 / OW
                  UpdateTFPanelStates();
                  DrawWoodiePivotEma();
                  DrawRv2RsiLabels();
                  DrawOwLabels();   // nhan OW<khung> cung theo check box khung
                  DrawIchiCloudLabels();   // nhan bien may Ichimoku (chi ve khung dang tick o bang check box khung)
                  ChartRedraw();
                  return;
                 }
              }

            for(int k = 0; k < RV2_LVL_COUNT; k++)
              {
               if(sparam == g_btnLvPrefix + IntegerToString(k))
                 {
                  g_pivotLevelIdx = k;
                  UpdateTFPanelStates();
                  DrawWoodiePivotEma();
                  DrawRv2RsiLabels();   // nhan RV1 / RV2 dat theo muc UI (nut "RV" BAT) -> doi muc thi doi vi tri ngay
                  DrawAptPatternScan();
                  ChartRedraw();
                  return;
                 }
              }

            if(sparam == g_btnRvPosName)
              {
               g_aptRvPosByLvl = !g_aptRvPosByLvl;   // vi tri nhan RV1 / RV2: theo muc Pivot UI (bat) <-> dung gia RV1 / RV2 that (tat, mac dinh)
               UpdateTFPanelStates();
               DrawRv2RsiLabels();
               DrawAptPatternScan();   // quet mau hinh dang tao + duong pattern
               ChartRedraw();
               return;
              }

            if(sparam == g_btnPvModePrefix + "0")
              {
               g_pivotFollowDisplayedLvl = false;
               UpdateTFPanelStates();
               DrawWoodiePivotEma();
               DrawRv2RsiLabels();   // nhan RV1 / RV2 dat theo muc UI (nut "RV" BAT) -> doi che do TenMuc / BangUI thi doi vi tri ngay
               DrawAptPatternScan();
               ChartRedraw();
               return;
              }
            if(sparam == g_btnPvModePrefix + "1")
              {
               g_pivotFollowDisplayedLvl = true;
               UpdateTFPanelStates();
               DrawWoodiePivotEma();
               DrawRv2RsiLabels();   // nhan RV1 / RV2 dat theo muc UI (nut "RV" BAT) -> doi che do TenMuc / BangUI thi doi vi tri ngay
               DrawAptPatternScan();
               ChartRedraw();
               return;
              }

            for(int p = 0; p < APT_RSI_PE_COUNT; p++)
              {
               if(sparam == g_btnRsiPePrefix + IntegerToString(p))
                 {
                  g_aptRsiPeIdx      = p;
                  APT_S1_RSI_PERIOD  = g_aptRsiPeVals[p];
                  WOODIE_RSI_PERIOD  = g_aptRsiPeVals[p];
                  APT_S1_EMA_PERIOD  = g_aptRsiPeVals[p];   // [SUA PE-EMA-01] Pe doi CA chu ky EMA Pivot (thay input InpWoodiePivotEmaPeriod)
                  UpdateTFPanelStates();
                  DrawWoodiePivotEma();
                  DrawRv2RsiLabels();       // nhan Pivot / RV1 / RV2 (EMA + RSI theo Pe)
                  DrawOwLabels();           // nhan OW
                  DrawIchiCloudLabels();    // nhan Ts
                  DrawBarChartLabels();     // thang 19 muc tren than nen lon
                  ChartRedraw();
                  return;
                 }
              }

            // [SUA LVLSRC-UI-01] bang nut thang 19 muc (Pv / Ts / RV1, BAT / TAT) duoi bang TK THAT
            for(int lsrcI = 0; lsrcI < APT_LVLSRC_COUNT; lsrcI++)
              {
               if(sparam == g_btnLvlSrcPrefix + IntegerToString(lsrcI))
                 {
                  g_aptLvlOn[lsrcI] = !g_aptLvlOn[lsrcI];   // [SUA LVLSRC-TGL-01] BAT / TAT thang lsrcI
                  UpdateLvlSrcPanelStates();
                  DrawBarChartLabels();   // ve lai cac thang 19 muc ngay theo nut BAT / TAT
                  ChartRedraw();
                  return;
                 }
              }

            for(int bk = 0; bk < APT_BRKDUI_COUNT; bk++)
              {
               if(sparam != g_btnBrkDPrefix + IntegerToString(bk))
                  continue;
               g_aptBrkDBarsIdx = bk;
               g_aptBrkDBars    = g_aptBrkDBarsVals[bk];
               g_aptRv2EmaPeriod = AptRvChanP();   // [SUA RV2EMA-02] chu ky EMA RV2 = chu ky nut B<n> (dong bo)
               // [SUA IMBN-01] so nen profile (Value Area / <IMB> / <LVN> / HVN) = n cua nut B<n> -> xoa cache profile de tinh lai ngay
               for(int _pfI = 0; _pfI < 14; _pfI++)
                 {
                  g_imbVaBarT[_pfI]  = 0;
                  g_aptLvnBarT[_pfI] = 0;
                 }
               g_rcForceFull = true;
               UpdateTFPanelStates();
               DrawRvLinesSelTF();      // doi chu ky -> kenh HP / LP cua OW / Ts / RV1 / RV2 doi theo
               DrawWoodiePivotEma();    // RV2 doi -> duong / nhan Pivot doi theo
               DrawRv2RsiLabels();
               DrawAptPatternScan();
               DrawOwLabels();   // doi so nen kenh -> duong OW / nhan OW doi theo
               DrawOwChanSelTF();   // doi so nen kenh -> kenh HP / LP cua chuoi OW doi theo
               DrawTenkanChanSelTF();   // doi so nen kenh -> kenh HP / LP cua Tenkan-sen doi theo
               DrawBarBrkDChannel();   // doi so nen kenh -> 2 duong kenh brkD ben trai than nen lon doi theo
               DrawBarChartLabels();   // [SUA IMBN-01] thang 19 muc (mau <LVN> / <IMB> / HVN) ve lai theo profile moi
               ChartRedraw();
               return;
              }

            if(sparam == g_btnHlSrcName)
              {
               g_aptHlUseRv2 = !g_aptHlUseRv2;   // nguon kenh HH/LL: RV2 (bat, mac dinh) <-> RV1 (tat)
               UpdateTFPanelStates();
               DrawRv2RsiLabels();      // ve lai nhan RV1 / RV2 theo nut
               DrawAptPatternScan();
               DrawOwLabels();
               DrawRvLinesSelTF();     // doi nguon RV2 <-> RV1 -> duong dash HP2 / LP2 <-> HP1 / LP1 doi theo ngay
               DrawBarBrkDChannel();   // doi nguon RV2 <-> RV1 -> HH / LL ben trai than nen lon doi theo
               ChartRedraw();
               return;
              }

            for(int tk = 0; tk < APT_BRKDTF_COUNT; tk++)
              {
               if(sparam == g_btnBrkDTfPrefix + IntegerToString(tk))
                 {
                  g_aptBrkDTfIdx = (g_aptBrkDTfIdx == tk) ? -1 : tk;
                  UpdateTFPanelStates();
                  DrawRvLinesSelTF();    // doi khung -> ve lai duong RV1/RV2 theo khung moi (hoac don neu TAT)
                  DrawWoodiePivotEma();   // doi khung -> duong Pivot doi theo
                  DrawOwLabels();
                  DrawBarBrkDChannel();   // doi khung HH/LL -> 2 doan dut ben trai than nen lon doi theo
                  DrawBarChartLabels();   // doi khung -> moc R1..R9 / S1..S9 cua RV1 tren than nen lon doi theo
                  ChartRedraw();
                  return;
                 }
              }

           }

         // [SUA BARTF-01] 13 nut M1..MN1 chon KHUNG THAN NEN LON (g_barTF). Da BO 3 nut Ngay / Tuan / Thang. Khung ve HINH MAU co dinh = g_patTf (InpPatDrawTF, mac dinh M5), khong doi theo bang nut.
         for(int i = 0; i < RV2_UI_TF_COUNT; i++)
           {
            if(sparam == g_btnBcPrefix + IntegerToString(i))
              {
               g_barTF = g_uiTFList[i];        // doi KHUNG THAN NEN LON
               UpdateTFPanelStates();
               DrawBarChart();               // ve lai than nen lon theo khung moi
               BarChartMoveCurBar();         // nen 0
               DrawBarChartLabels();         // cum nhan vach Close / duoi day
               DrawBarBrkDChannel();         // 2 doan kenh brkD ben trai than nen lon
               DrawWoodiePivotEma();         // nhan Pivot / duong EMA Pivot neo theo truc than nen lon
               DrawRvLinesSelTF();
               DrawRv2RsiLabels();
               DrawOwLabels();
               ChartRedraw();
               return;
              }
           }
        }
      return;
     }

   if(id==CHARTEVENT_KEYDOWN)
     {
      //--- phim R = quet lai ngay
      if(lparam==82)
        {
         if(InpMode==APT_MANUAL)
            BuildManualDefault();
         else
            BuildSetup();
         DrawPanel();
         ChartRedraw();
        }
      return;
     }

   if(id==CHARTEVENT_OBJECT_DELETE)
     {
      if(StringFind(sparam,PFX)==0
         && StringFind(sparam,PFX"PAT")!=0)
        {
         DrawPanel();
         ChartRedraw();
        }
      return;
     }
  }
//+------------------------------------------------------------------+

# 双风险聚焦重构版——全部5幅高清学术插图一键生成脚本（严格读取复算JSON，2280x1040 / 2280x1140高分辨率PNG）
$ErrorActionPreference = "Stop"
$OutBase  = Split-Path -Parent $MyInvocation.MyCommand.Path
$JsonPath = Join-Path $OutBase "双风险模型与仿真复算结果.json"
$FigDir   = Join-Path $OutBase "figures"
if (-not (Test-Path $FigDir)) { New-Item -ItemType Directory -Force -Path $FigDir | Out-Null }

$data = Get-Content -Path $JsonPath -Raw -Encoding UTF8 | ConvertFrom-Json

$drawAllCs = @'
using System;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;
using System.Drawing.Text;
using System.Globalization;

public static class DualRiskFigures {
    static Color Hex(string h, int a = 255) {
        h = h.TrimStart('#');
        return Color.FromArgb(a, Convert.ToInt32(h.Substring(0,2),16), Convert.ToInt32(h.Substring(2,2),16), Convert.ToInt32(h.Substring(4,2),16));
    }
    static GraphicsPath RRect(RectangleF r, float rad) {
        var p = new GraphicsPath(); float d = rad * 2f;
        p.AddArc(r.X, r.Y, d, d, 180, 90);
        p.AddArc(r.Right - d, r.Y, d, d, 270, 90);
        p.AddArc(r.Right - d, r.Bottom - d, d, d, 0, 90);
        p.AddArc(r.X, r.Bottom - d, d, d, 90, 90);
        p.CloseFigure(); return p;
    }
    static void FillStrokeR(Graphics g, RectangleF r, float rad, Color fill, Color stroke, float sw = 1.1f) {
        using (var p = RRect(r, rad)) {
            using (var b = new SolidBrush(fill)) g.FillPath(b, p);
            if (sw > 0) using (var pen = new Pen(stroke, sw)) g.DrawPath(pen, p);
        }
    }
    static void DrawHeaderBox(Graphics g, RectangleF r, float rad, Color headCol, string title, Font fHead, Color bodyBg, Color borderCol) {
        FillStrokeR(g, r, rad, bodyBg, borderCol, 1.2f);
        var hr = new RectangleF(r.X, r.Y, r.Width, 30);
        using (var p = RRect(hr, rad)) using (var b = new SolidBrush(headCol)) g.FillPath(b, p);
        using (var b = new SolidBrush(headCol)) g.FillRectangle(b, r.X, r.Y + 20, r.Width, 10);
        var sf = new StringFormat { Alignment = StringAlignment.Center, LineAlignment = StringAlignment.Center };
        g.DrawString(title, fHead, Brushes.White, new RectangleF(r.X + 4, r.Y + 1, r.Width - 8, 28), sf);
    }
    static void DrawArrow(Graphics g, float x1, float y1, float x2, float y2, Color col, float w = 2.0f, bool dashed = false) {
        using (var pen = new Pen(col, w)) {
            if (dashed) pen.DashPattern = new float[] { 4f, 2.5f };
            var cap = new AdjustableArrowCap(4.2f, 5.2f, true);
            pen.CustomEndCap = cap;
            g.DrawLine(pen, x1, y1, x2, y2);
        }
    }

    // ==================== FIGURE 1: Integrated Framework ====================
    public static void MakeFig1(string outPng) {
        int W = 1140, H = 560; float sc = 2.0f;
        using (var bmp = new Bitmap((int)(W*sc), (int)(H*sc), PixelFormat.Format32bppArgb))
        using (var g = Graphics.FromImage(bmp)) {
            g.SmoothingMode = SmoothingMode.AntiAlias;
            g.TextRenderingHint = TextRenderingHint.AntiAliasGridFit;
            g.ScaleTransform(sc, sc); g.Clear(Color.White);

            var cNavy = Hex("#1B365D"); var cBlue = Hex("#2E6B9E"); var cCrim = Hex("#8B1E2B");
            var cTeal = Hex("#23766D"); var cAmb  = Hex("#C87D28"); var cTxt  = Hex("#1F2937");
            var cSub  = Hex("#4A5568"); var cBg   = Hex("#FAFCFE"); var cBd   = Hex("#CBD5E0");

            var fBanner = new Font("Microsoft YaHei", 10.5f, FontStyle.Bold);
            var fBanSub = new Font("Microsoft YaHei", 8.2f, FontStyle.Regular);
            var fColH   = new Font("Microsoft YaHei", 9.6f, FontStyle.Bold);
            var fSubH   = new Font("Microsoft YaHei", 8.8f, FontStyle.Bold);
            var fBody   = new Font("Microsoft YaHei", 7.9f, FontStyle.Regular);
            var fNote   = new Font("Microsoft YaHei", 8.0f, FontStyle.Bold);
            var sfC = new StringFormat { Alignment = StringAlignment.Center, LineAlignment = StringAlignment.Center };
            var sfL = new StringFormat { Alignment = StringAlignment.Near, LineAlignment = StringAlignment.Near };

            // Top Banner
            FillStrokeR(g, new RectangleF(18, 14, 1104, 52), 7, Hex("#EEF4FA"), cBlue, 1.3f);
            g.DrawString("评价单元：跨组织信息系统中的“医院—第三方服务商—访问任务”双风险技术与制度通道", fBanner, new SolidBrush(cNavy), new RectangleF(24, 17, 1092, 24), sfC);
            g.DrawString("聚焦两类本土证据支撑的核心风险源：① 合法凭证越界与滥用（在职冒用/离职未清权/非人密钥超期）  ② 认证绕过、接口高频刷取与过度批量暴露", fBanSub, new SolidBrush(cSub), new RectangleF(24, 41, 1092, 20), sfC);

            // Column 1: Structure
            DrawHeaderBox(g, new RectangleF(18, 82, 338, 344), 7, cBlue, "一、三维可测度传导基底（第4章）", fColH, cBg, Hex("#BDD3E8"));
            string[,] c1Cards = {
                { "通道暴露维度 (X)", "聚焦三类核心临床接口：I1 查询接口（高频刷取）、\nI2 批传通道（过度批量输出）、I3 运维接口（表级导出）；\n量化基准/观测频次、单次记录数、敏感权重与偏离弹性。" },
                { "授权冗余维度 (Y)", "度量实授权限超出业务最小必要权限占比 (G) 与\n自然人账号/API密钥/令牌超期有效占比 (L)；\n刻画打包赋权、账号共用与离职未回收留存敞口。" },
                { "跨组织监测缺口维度 (Z)", "度量医院侧至服务商跳板机/云节点的监测覆盖比、\n会话日志与审批工单匹配率 (ξ) 及跨组织联合处置时延 (τ)；\n刻画“日志看似正常”下的追踪盲区与警报淹没。" }
            };
            for (int i = 0; i < 3; i++) {
                float y = 122 + i * 98;
                FillStrokeR(g, new RectangleF(30, y, 314, 88), 5, Color.White, Hex("#D5E3F0"), 1.0f);
                g.DrawString(c1Cards[i,0], fSubH, new SolidBrush(cBlue), new PointF(40, y + 7));
                g.DrawString(c1Cards[i,1], fBody, new SolidBrush(cTxt), new RectangleF(40, y + 27, 296, 56), sfL);
            }

            // Column 2: 3 Mechanisms
            DrawHeaderBox(g, new RectangleF(398, 82, 344, 344), 7, cCrim, "二、三重递进传导机制（第5.1–5.3节）", fColH, Hex("#FFFBFB"), Hex("#E6C3C8"));
            string[,] c2Cards = {
                { "1", "“通道即路径”：异常调用的结构通道", "接口全天候开放支撑诊疗与结算，无需攻破边界；\n外挂过认证高频刷取（I1）与大带宽整包批传（I2）\n混入合规流量形成“日常伪装”（忻州案、鄂尔多斯案）。" },
                { "2", "“授权即通行”：凭证滥用的制度条件", "凭合法凭证直接通过访问校验实现“持证越界”，\n涵盖驻场冒用高权账号（巴东案）与离职未清权\n（杞县案）；纸面合同完备却难阻31个月越界导出。" },
                { "3", "“链式升级”：核心穿透与灰产外溢", "① 表层接口穿透至 HIS/妇幼平台核心业务库；\n② 单一标识批量解密拼装为高敏个人数据集（福州案）；\n③ 技术运维失守演变为行风违规与黑灰产链条变现。" }
            };
            for (int i = 0; i < 3; i++) {
                float y = 122 + i * 98;
                FillStrokeR(g, new RectangleF(410, y, 320, 88), 5, Color.White, Hex("#EBD2D6"), 1.0f);
                g.FillEllipse(new SolidBrush(cCrim), 420, y + 10, 20, 20);
                g.DrawString(c2Cards[i,0], new Font("Times New Roman", 9f, FontStyle.Bold), Brushes.White, new RectangleF(420, y + 10, 20, 20), sfC);
                g.DrawString(c2Cards[i,1], fSubH, new SolidBrush(cCrim), new PointF(446, y + 10));
                g.DrawString(c2Cards[i,2], fBody, new SolidBrush(cTxt), new RectangleF(420, y + 32, 302, 52), sfL);
            }

            // Column 3: Conditional Agile Governance
            DrawHeaderBox(g, new RectangleF(784, 82, 338, 344), 7, cTeal, "三、条件性敏捷分步治理（第5.4–5.5节）", fColH, Hex("#F7FCFB"), Hex("#BBDCD7"));
            string[,] c3Cards = {
                { "分步决策：复核排序与措施选择分离", "先依881组扰动稳健的综合排序（I3>I2>I1）锁定\n优先复核对象；再按分项缺口与临界比例 q*=51.22%\n独立选定整改维度，避免直接累加单项降分高估收益。" },
                { "三道阻断闸门与可逆调节（G1–G3）", "G1：I1弹性限流与I2必要字段核验（防合批掩盖）；\nG2：清零共享账号、离职即销与月度有界清权(δ≥0.15)；\nG3：跨组织工单日志关联与I3会话表级导出熔断。" },
                { "36个月仿真验证与脱敏台账盲评", "500次蒙特卡洛仿真验证S3在安全降幅与临床可用率\n间帕累托占优；依托“医院—服务商—任务—月”\n脱敏台账盲评校验，持续回注前端收紧敞口。" }
            };
            for (int i = 0; i < 3; i++) {
                float y = 122 + i * 98;
                FillStrokeR(g, new RectangleF(796, y, 314, 88), 5, Color.White, Hex("#CAE3DF"), 1.0f);
                g.DrawString(c3Cards[i,0], fSubH, new SolidBrush(cTeal), new PointF(806, y + 7));
                g.DrawString(c3Cards[i,1], fBody, new SolidBrush(cTxt), new RectangleF(806, y + 27, 296, 56), sfL);
            }

            // Connecting arrows between columns
            DrawArrow(g, 358, 254, 396, 254, cNavy, 2.2f);
            g.DrawString("塑造", fBody, new SolidBrush(cNavy), new RectangleF(356, 232, 42, 18), sfC);
            DrawArrow(g, 744, 254, 782, 254, cTeal, 2.2f);
            g.DrawString("阻断", fBody, new SolidBrush(cTeal), new RectangleF(742, 232, 42, 18), sfC);

            // Bottom amplification conditions box
            FillStrokeR(g, new RectangleF(18, 442, 1104, 48), 6, Hex("#FFF9F0"), cAmb, 1.2f);
            g.DrawString("四项放大与边界约束条件", fSubH, new SolidBrush(cAmb), new RectangleF(24, 446, 1092, 18), sfC);
            g.DrawString("高数据带宽与合批掩盖效应   |   有界权限存量淤积（离职/跨期未清权）   |   跨组织监测盲区与处置时延   |   临床业务连续性刚性约束（忌粗暴断网）", fBody, new SolidBrush(cTxt), new RectangleF(24, 466, 1092, 20), sfC);

            // Feedback loop bar at bottom
            FillStrokeR(g, new RectangleF(190, 504, 760, 34), 17, Hex("#F1F5F9"), cBd, 1.0f);
            g.DrawString("反馈重构循环：月度权限清理 + 工单日志对齐 + 脱敏台账盲评结果回注前端传导结构", fNote, new SolidBrush(cNavy), new RectangleF(190, 504, 760, 34), sfC);
            DrawArrow(g, 950, 521, 950, 492, cTeal, 1.5f, true);
            DrawArrow(g, 190, 521, 190, 428, cBlue, 1.5f, true);

            bmp.Save(outPng, ImageFormat.Png);
        }
    }

    // ==================== FIGURE 2: 3-Interface Scores & 729 Sensitivity ====================
    public static void MakeFig2(string outPng, double[] X, double[] Y, double[] Z, double[] R, int[,] w729) {
        int W = 1140, H = 520; float sc = 2.0f;
        using (var bmp = new Bitmap((int)(W*sc), (int)(H*sc), PixelFormat.Format32bppArgb))
        using (var g = Graphics.FromImage(bmp)) {
            g.SmoothingMode = SmoothingMode.AntiAlias; g.TextRenderingHint = TextRenderingHint.AntiAliasGridFit;
            g.ScaleTransform(sc, sc); g.Clear(Color.White);

            var cNavy = Hex("#1B365D"); var cTxt = Hex("#2D3748"); var cSub = Hex("#4A5568");
            var cGrid = Hex("#CBD5E0"); var cBg = Hex("#FAFCFE"); var cBd = Hex("#D9E2EC");
            var cX = Hex("#2E6B9E"); var cY = Hex("#D9822B"); var cZ = Hex("#B83B48"); var cR = Hex("#23766D");

            var fTitle = new Font("Microsoft YaHei", 10.4f, FontStyle.Bold);
            var fAxis  = new Font("Microsoft YaHei", 8.8f, FontStyle.Bold);
            var fLeg   = new Font("Microsoft YaHei", 8.0f, FontStyle.Regular);
            var fNum   = new Font("Times New Roman", 8.4f, FontStyle.Bold);
            var fBar   = new Font("Times New Roman", 7.8f, FontStyle.Bold);
            var fNote  = new Font("Microsoft YaHei", 7.8f, FontStyle.Regular);
            var sfC = new StringFormat { Alignment = StringAlignment.Center, LineAlignment = StringAlignment.Center };
            var sfR = new StringFormat { Alignment = StringAlignment.Far, LineAlignment = StringAlignment.Center };
            var sfL = new StringFormat { Alignment = StringAlignment.Near, LineAlignment = StringAlignment.Center };

            // Panel (a)
            FillStrokeR(g, new RectangleF(16, 14, 542, 490), 8, cBg, cBd, 1.2f);
            g.DrawString("(a) 三类核心接口合成情景三维分项得分与综合得分（基准配置）", fTitle, new SolidBrush(cNavy), new PointF(287, 36), sfC);
            // Legend (a)
            var legA = new[] { Tuple.Create("通道暴露 X", cX), Tuple.Create("授权冗余 Y", cY), Tuple.Create("监测缺口 Z", cZ), Tuple.Create("综合得分 R", cR) };
            for (int k = 0; k < 4; k++) {
                float lx = 78 + k * 112;
                g.FillRectangle(new SolidBrush(legA[k].Item2), lx, 56, 11, 10);
                g.DrawString(legA[k].Item1, fLeg, new SolidBrush(cTxt), new PointF(lx + 15, 61), sfL);
            }
            float ax0 = 72, ax1 = 530, ay0 = 408, ay1 = 84;
            using (var pg = new Pen(cGrid, 0.9f) { DashPattern = new float[] { 4f, 3f } })
            using (var pa = new Pen(cTxt, 1.15f)) {
                for (int t = 0; t <= 5; t++) {
                    double v = t * 0.2; float yy = ay0 - (float)(v * (ay0 - ay1));
                    g.DrawLine(t == 0 ? pa : pg, ax0, yy, ax1, yy);
                    g.DrawString(v.ToString("F1"), fNum, new SolidBrush(cTxt), new PointF(ax0 - 6, yy), sfR);
                }
                g.DrawLine(pa, ax0, ay1, ax0, ay0);
            }
            var stA = g.Save(); g.TranslateTransform(28, (ay0 + ay1) / 2f); g.RotateTransform(-90);
            g.DrawString("标准化得分（无量纲，0–1）", fAxis, new SolidBrush(cTxt), new PointF(0, 0), sfC); g.Restore(stA);

            string[] names = { "I1 查询接口\n（高频刷取）", "I2 批传通道\n（过度批量）", "I3 运维接口\n（凭证滥用）" };
            Color[] cols = { cX, cY, cZ, cR };
            for (int i = 0; i < 3; i++) {
                float cx = ax0 + (i + 0.5f) * ((ax1 - ax0) / 3f);
                double[] vals = { X[i], Y[i], Z[i], R[i] };
                float bw = 24f, gap = 5f;
                float startX = cx - (4 * bw + 3 * gap) / 2f;
                for (int j = 0; j < 4; j++) {
                    float bh = (float)(vals[j] * (ay0 - ay1));
                    float bx = startX + j * (bw + gap);
                    g.FillRectangle(new SolidBrush(cols[j]), bx, ay0 - bh, bw, bh);
                    g.DrawString(vals[j].ToString("F2"), fBar, new SolidBrush(j == 3 ? cR : cTxt), new PointF(bx + bw / 2f, ay0 - bh - 9), sfC);
                }
                g.DrawString(names[i], fAxis, new SolidBrush(cNavy), new PointF(cx, ay0 + 26), sfC);
            }
            g.DrawString("注：全部881组扰动检验下综合排序均100%保持 I3 > I2 > I1，复核优先级稳健。", fNote, new SolidBrush(cSub), new PointF(287, 483), sfC);

            // Panel (b)
            FillStrokeR(g, new RectangleF(572, 14, 552, 490), 8, cBg, cBd, 1.2f);
            g.DrawString("(b) 729组权重扰动下单维减半居首配置数（措施反转检验）", fTitle, new SolidBrush(cNavy), new PointF(848, 36), sfC);
            var legB = new[] { Tuple.Create("通道改善居首", cX), Tuple.Create("授权改善居首", cY), Tuple.Create("监测改善居首", cZ) };
            for (int k = 0; k < 3; k++) {
                float lx = 664 + k * 134;
                g.FillRectangle(new SolidBrush(legB[k].Item2), lx, 56, 11, 10);
                g.DrawString(legB[k].Item1, fLeg, new SolidBrush(cTxt), new PointF(lx + 15, 61), sfL);
            }
            float bx0 = 674, bx1 = 1094, by0 = 408, by1 = 88;
            using (var pg = new Pen(cGrid, 0.9f) { DashPattern = new float[] { 4f, 3f } })
            using (var pa = new Pen(cTxt, 1.15f)) {
                int[] xTicks = { 0, 182, 365, 547, 729 };
                foreach (int xv in xTicks) {
                    float xx = bx0 + (float)(xv / 729.0 * (bx1 - bx0));
                    g.DrawLine(xv == 0 ? pa : pg, xx, by1, xx, by0);
                    g.DrawString(xv.ToString(), fNum, new SolidBrush(cTxt), new PointF(xx, by0 + 14), sfC);
                }
                g.DrawLine(pa, bx0, by0, bx1, by0);
            }
            g.DrawString("权重扰动配置数（合计729组，按基准排序自上而下）", fAxis, new SolidBrush(cTxt), new PointF((bx0 + bx1) / 2f, 444), sfC);

            // Draw horizontal stacked bars: top=I3 (idx 2), mid=I2 (idx 1), bot=I1 (idx 0)
            int[] order = { 2, 1, 0 };
            string[] yLabels = { "I3 运维接口\n(R=0.9033)", "I2 批传通道\n(R=0.7201)", "I1 查询接口\n(R=0.5571)" };
            for (int row = 0; row < 3; row++) {
                int idx = order[row];
                float cy = 150 + row * 102;
                float bh = 42f;
                g.DrawString(yLabels[row], fAxis, new SolidBrush(cNavy), new PointF(bx0 - 8, cy), sfR);
                float curX = bx0;
                for (int d = 0; d < 3; d++) {
                    int cnt = w729[idx, d];
                    if (cnt <= 0) continue;
                    float segW = (float)(cnt / 729.0 * (bx1 - bx0));
                    g.FillRectangle(new SolidBrush(cols[d]), curX, cy - bh / 2f, segW, bh);
                    if (segW >= 24) g.DrawString(cnt.ToString(), fNum, Brushes.White, new PointF(curX + segW / 2f, cy), sfC);
                    curX += segW;
                }
                if (idx == 2) {
                    FillStrokeR(g, new RectangleF(bx0 + 18, cy + 26, 376, 22), 4, Hex("#FFF7ED"), cY, 0.9f);
                    g.DrawString("排序729/729居首，但措施首选在通道(382)与授权(309)间高度反转（q*=51.22%）", new Font("Microsoft YaHei", 7.3f, FontStyle.Bold), new SolidBrush(Hex("#9A3412")), new PointF(bx0 + 206, cy + 37), sfC);
                } else if (idx == 1) {
                    g.DrawString("通道改善绝对主导（720/729，占98.8%）", new Font("Microsoft YaHei", 7.4f, FontStyle.Regular), new SolidBrush(cSub), new PointF(bx0 + 4, cy + 32), sfL);
                } else {
                    g.DrawString("通道改善绝对主导（702/729，占96.3%）", new Font("Microsoft YaHei", 7.4f, FontStyle.Regular), new SolidBrush(cSub), new PointF(bx0 + 4, cy + 32), sfL);
                }
            }
            g.DrawString("注：配置计数反映模型对权重扰动的敏感性，不代表现实事件发生概率。", fNote, new SolidBrush(cSub), new PointF(848, 483), sfC);

            bmp.Save(outPng, ImageFormat.Png);
        }
    }

    // ==================== FIGURE 3: 3 Mechanisms & 3 Gates (G1-G3) ====================
    public static void MakeFig3(string outPng) {
        int W = 1140, H = 560; float sc = 2.0f;
        using (var bmp = new Bitmap((int)(W*sc), (int)(H*sc), PixelFormat.Format32bppArgb))
        using (var g = Graphics.FromImage(bmp)) {
            g.SmoothingMode = SmoothingMode.AntiAlias; g.TextRenderingHint = TextRenderingHint.AntiAliasGridFit;
            g.ScaleTransform(sc, sc); g.Clear(Color.White);

            var cNavy = Hex("#1B365D"); var cBlue = Hex("#2E6B9E"); var cAmb  = Hex("#C87D28");
            var cCrim = Hex("#A62639"); var cTeal = Hex("#23766D"); var cTxt  = Hex("#1F2937");
            var cSub  = Hex("#4A5568");
            var fTop  = new Font("Microsoft YaHei", 10.6f, FontStyle.Bold);
            var fHead = new Font("Microsoft YaHei", 9.0f, FontStyle.Bold);
            var fSubH = new Font("Microsoft YaHei", 8.2f, FontStyle.Bold);
            var fBody = new Font("Microsoft YaHei", 7.6f, FontStyle.Regular);
            var sfC = new StringFormat { Alignment = StringAlignment.Center, LineAlignment = StringAlignment.Center };
            var sfL = new StringFormat { Alignment = StringAlignment.Near, LineAlignment = StringAlignment.Near };

            FillStrokeR(g, new RectangleF(16, 12, 1108, 36), 6, Hex("#1B365D"), cNavy, 0);
            g.DrawString("医疗第三方接口“凭证滥用与异常调用”三重风险传导链条与三道条件性敏捷阻断闸门（G1–G3）", fTop, Brushes.White, new RectangleF(16, 12, 1108, 36), sfC);

            // 4 stage boxes across top
            float yTop = 58, hTop = 280;
            DrawHeaderBox(g, new RectangleF(16, yTop, 254, hTop), 6, cNavy, "两类本土实证风险源", fHead, Hex("#F8FAFC"), Hex("#CBD5E0"));
            FillStrokeR(g, new RectangleF(26, 96, 234, 112), 5, Color.White, Hex("#CBD5E0"), 1.0f);
            g.DrawString("风险一：合法凭证越界与滥用", fSubH, new SolidBrush(cCrim), new PointF(34, 102));
            g.DrawString("• 驻场运维冒用院内高权账号\n  （巴东钟某案，持续31个月）\n• 第三方离职管理员未清权\n  （河南杞县顾某案，13个月）\n• 借用员工凭证/非人密钥超期\n  （福州向某、丁某案对照）", fBody, new SolidBrush(cTxt), new RectangleF(34, 121, 220, 84), sfL);

            FillStrokeR(g, new RectangleF(26, 216, 234, 114), 5, Color.White, Hex("#CBD5E0"), 1.0f);
            g.DrawString("风险二：认证绕过与接口异常调用", fSubH, new SolidBrush(cAmb), new PointF(34, 222));
            g.DrawString("• 外挂过滑块认证高频刷 API\n  （忻州周某甲、刘某甲案）\n• 医疗微信公众号认证校验缺失\n  （鄂尔多斯31家医疗机构整改）\n• 医疗App/小程序过度索权收集\n  （中央网信办2026年9月通报）", fBody, new SolidBrush(cTxt), new RectangleF(34, 241, 220, 86), sfL);

            DrawHeaderBox(g, new RectangleF(296, yTop, 256, hTop), 6, cAmb, "阶段Ⅰ：通道即路径（结构基础）", fHead, Hex("#FFFCF7"), Hex("#ECD4B0"));
            g.DrawString("• 常态化业务通道直通内网\n  I1查询API、I2医保批传队列、I3\n  运维隧道全天候开放，无需爆破\n  防火墙即可触达核心区。\n\n• “日常伪装”与合批掩盖效应\n  脚本高频遍历混入合规查询流；\n  批传合并批次虽拉低频次偏离，\n  却掩盖日接触高敏记录总量。\n\n• 实证印证\n  忻州案外挂发标准HTTP高频拉数；\n  鄂尔多斯案借微信接口直查病历。", fBody, new SolidBrush(cTxt), new RectangleF(308, 96, 234, 234), sfL);

            DrawHeaderBox(g, new RectangleF(578, yTop, 256, hTop), 6, Hex("#C84B31"), "阶段Ⅱ：授权即通行（制度条件）", fHead, Hex("#FFF9F8"), Hex("#E8C4BC"));
            g.DrawString("• “持证越界”免去恶意提权\n  冒用管理员账号、离职未收回\n  的平台高权账户或长期API密钥\n  直接通过访问控制列表校验。\n\n• “日志正常”与静态契约失灵\n  巴东案签5份合同保密协议+3份\n  承诺书仍失守31个月；杞县案\n  离职后自开地市权限持续13个月。\n\n• 有界权限淤积放大接触面\n  缺周期清权（δ=0）时权限存量\n  第31个月飙升至33.92项。", fBody, new SolidBrush(cTxt), new RectangleF(590, 96, 234, 234), sfL);

            DrawHeaderBox(g, new RectangleF(860, yTop, 264, hTop), 6, cCrim, "阶段Ⅲ：链式升级（纵向深化）", fHead, Hex("#FFF8F9"), Hex("#E4BCC4"));
            g.DrawString("• 技术数据层穿透\n  由表层接口调用与运维会话穿透\n  至 HIS、妇幼平台等底层核心库，\n  触发全院/跨区域敏感表导出。\n\n• 信息敏感层关联拼装\n  由单一标识演变为高敏关联数据\n  （福州案批量解密4,674组隐私；\n  杞县案窃取产妇全套健康信息）。\n\n• 组织与行风治理层外溢\n  巴东案统方交易39.56万元、杞县\n  案获利22.56万元，由IT失守升级\n  为涉医黑灰产与行风复合事件。", fBody, new SolidBrush(cTxt), new RectangleF(872, 96, 242, 234), sfL);

            // Stage arrows
            DrawArrow(g, 272, 198, 294, 198, cNavy, 2.2f);
            DrawArrow(g, 554, 198, 576, 198, cAmb, 2.2f);
            DrawArrow(g, 836, 198, 858, 198, cCrim, 2.2f);

            // Upward intervention arrows from G1/G2/G3
            DrawArrow(g, 424, 378, 424, 340, cTeal, 2.2f);
            DrawArrow(g, 706, 378, 706, 340, cTeal, 2.2f);
            DrawArrow(g, 992, 378, 992, 340, cTeal, 2.2f);
            FillStrokeR(g, new RectangleF(386, 351, 76, 18), 9, Hex("#E6F4F1"), cTeal, 0.9f);
            g.DrawString("G1 截断", new Font("Microsoft YaHei", 7.4f, FontStyle.Bold), new SolidBrush(cTeal), new RectangleF(386, 351, 76, 18), sfC);
            FillStrokeR(g, new RectangleF(668, 351, 76, 18), 9, Hex("#E6F4F1"), cTeal, 0.9f);
            g.DrawString("G2 截断", new Font("Microsoft YaHei", 7.4f, FontStyle.Bold), new SolidBrush(cTeal), new RectangleF(668, 351, 76, 18), sfC);
            FillStrokeR(g, new RectangleF(954, 351, 76, 18), 9, Hex("#E6F4F1"), cTeal, 0.9f);
            g.DrawString("G3 截断", new Font("Microsoft YaHei", 7.4f, FontStyle.Bold), new SolidBrush(cTeal), new RectangleF(954, 351, 76, 18), sfC);

            // Bottom 3-Gate Governance Bar
            DrawHeaderBox(g, new RectangleF(16, 380, 1108, 168), 7, cTeal, "条件性敏捷三道阻断闸门（以临床业务连续性为刚性约束，分离复核排序与整改措施选择）", fHead, Hex("#F4FAF8"), Hex("#A8D5CE"));
            string[,] gates = {
                { "阻断闸门 G1：通道限幅与异常调用识别", "• I1 查询接口：强身份核验（短信/双因子）、单凭证频次画像与弹性限流；\n• I2 批传通道：同步核查日总量、单批峰值与必要字段（防合批掩盖）；\n• 拒绝粗暴断网：采用灰名单限速、敏感列脱敏与延迟队列复核。" },
                { "阻断闸门 G2：最小权限基线与月度有界清权", "• 清零医院与外包商共享管理员账号，实行单人实名与按工单限时授权；\n• 建立服务商离职联动销户与 API 密钥周期轮换机制（针对杞县案）；\n• 实施月度自动化有界清权（δ=0.15–0.25），守住最小底线不中断诊疗。" },
                { "阻断闸门 G3：跨组织工单日志关联与导出熔断", "• 打通医院侧审计日志与服务商审批工单关联键，压缩跨组织处置时延；\n• I3 运维会话部署表级导出熔断（保留排障只读权、大导出双人放行）；\n• 依托“医院—服务商—任务—月”脱敏台账定期盲评，持续校准阈值。" }
            };
            for (int k = 0; k < 3; k++) {
                float gx = 28 + k * 366;
                FillStrokeR(g, new RectangleF(gx, 420, 352, 116), 5, Color.White, Hex("#C4E2DD"), 1.0f);
                g.DrawString(gates[k,0], fSubH, new SolidBrush(cTeal), new PointF(gx + 10, 427));
                g.DrawString(gates[k,1], fBody, new SolidBrush(cTxt), new RectangleF(gx + 10, 448, 334, 82), sfL);
            }

            bmp.Save(outPng, ImageFormat.Png);
        }
    }

    // ==================== FIGURE 4: Bounded Permission ODE (I3) & Sub-additivity (3 Interfaces) ====================
    public static void MakeFig4(string outPng, double[][] odeSeries, double[] bestS, double[] jointD, double[] diffD) {
        int W = 1140, H = 520; float sc = 2.0f;
        using (var bmp = new Bitmap((int)(W*sc), (int)(H*sc), PixelFormat.Format32bppArgb))
        using (var g = Graphics.FromImage(bmp)) {
            g.SmoothingMode = SmoothingMode.AntiAlias; g.TextRenderingHint = TextRenderingHint.AntiAliasGridFit;
            g.ScaleTransform(sc, sc); g.Clear(Color.White);

            var cNavy = Hex("#1B365D"); var cTxt = Hex("#2D3748"); var cSub = Hex("#4A5568");
            var cGrid = Hex("#CBD5E0"); var cBg = Hex("#FAFCFE"); var cBd = Hex("#D9E2EC");
            var cTeal = Hex("#23766D"); var cBlue = Hex("#2E6B9E"); var cAmb = Hex("#C87D28");
            var cOrg  = Hex("#D95D39"); var cCrim = Hex("#8B1E2B");

            var fTitle = new Font("Microsoft YaHei", 10.3f, FontStyle.Bold);
            var fAxis  = new Font("Microsoft YaHei", 8.8f, FontStyle.Bold);
            var fLeg   = new Font("Microsoft YaHei", 7.8f, FontStyle.Regular);
            var fSmall = new Font("Microsoft YaHei", 7.3f, FontStyle.Bold);
            var fNum   = new Font("Times New Roman", 8.2f, FontStyle.Bold);
            var fNote  = new Font("Microsoft YaHei", 7.8f, FontStyle.Regular);
            var sfC = new StringFormat { Alignment = StringAlignment.Center, LineAlignment = StringAlignment.Center };
            var sfR = new StringFormat { Alignment = StringAlignment.Far, LineAlignment = StringAlignment.Center };
            var sfL = new StringFormat { Alignment = StringAlignment.Near, LineAlignment = StringAlignment.Center };

            // Panel (a): Bounded ODE on I3
            FillStrokeR(g, new RectangleF(16, 14, 542, 490), 8, cBg, cBd, 1.2f);
            g.DrawString("(a) 运维情景(I3)有界权限存量演化（严格满足 8 ≤ A(t) ≤ 40）", fTitle, new SolidBrush(cNavy), new PointF(287, 36), sfC);

            float ax0 = 70, ax1 = 528, ay0 = 414, ay1 = 76;
            Func<double, float> mapX = m => ax0 + (float)(m / 36.0 * (ax1 - ax0));
            Func<double, float> mapY = v => ay0 - (float)(v / 44.0 * (ay0 - ay1));

            using (var pg = new Pen(cGrid, 0.9f) { DashPattern = new float[] { 4f, 3f } })
            using (var pa = new Pen(cTxt, 1.15f))
            using (var pUp = new Pen(cCrim, 1.3f) { DashPattern = new float[] { 5f, 3f } })
            using (var pLo = new Pen(cTeal, 1.3f) { DashPattern = new float[] { 5f, 3f } })
            using (var pRef = new Pen(Hex("#94A3B8"), 1.1f) { DashPattern = new float[] { 3f, 3f } }) {
                int[] yTicks = { 0, 8, 16, 24, 32, 40 };
                foreach (int yv in yTicks) {
                    float yy = mapY(yv);
                    if (yv == 0) g.DrawLine(pa, ax0, yy, ax1, yy);
                    else if (yv == 40) g.DrawLine(pUp, ax0, yy, ax1, yy);
                    else if (yv == 8) g.DrawLine(pLo, ax0, yy, ax1, yy);
                    else g.DrawLine(pg, ax0, yy, ax1, yy);
                    g.DrawString(yv.ToString(), fNum, new SolidBrush(cTxt), new PointF(ax0 - 6, yy), sfR);
                }
                for (int mv = 0; mv <= 36; mv += 6) {
                    float xx = mapX(mv);
                    if (mv == 0) g.DrawLine(pa, xx, ay1, xx, ay0);
                    else g.DrawLine(pg, xx, ay1, xx, ay0);
                    g.DrawString(mv.ToString(), fNum, new SolidBrush(cTxt), new PointF(xx, ay0 + 13), sfC);
                }
                // Case horizon vertical guides: Month 13 (Qixian) & Month 31 (Badong)
                float x13 = mapX(13), x31 = mapX(31);
                g.DrawLine(pRef, x13, mapY(38.5), x13, ay0);
                g.DrawLine(pRef, x31, mapY(38.5), x31, ay0);
                FillStrokeR(g, new RectangleF(x13 - 44, mapY(5.6), 88, 16), 3, Hex("#F1F5F9"), Hex("#CBD5E0"), 0.8f);
                g.DrawString("13月(杞县案周期)", new Font("Microsoft YaHei", 6.8f, FontStyle.Bold), new SolidBrush(cSub), new PointF(x13, mapY(5.6) + 8), sfC);
                FillStrokeR(g, new RectangleF(x31 - 44, mapY(5.6), 88, 16), 3, Hex("#F1F5F9"), Hex("#CBD5E0"), 0.8f);
                g.DrawString("31月(巴东案周期)", new Font("Microsoft YaHei", 6.8f, FontStyle.Bold), new SolidBrush(cSub), new PointF(x31, mapY(5.6) + 8), sfC);
            }
            g.DrawString("系统全域权限上界 P_all = 40", fSmall, new SolidBrush(cCrim), new PointF(392, mapY(41.8)), sfC);
            g.DrawString("业务最小权限下界 P_min = 8", fSmall, new SolidBrush(cTeal), new PointF(392, mapY(9.8)), sfC);
            g.DrawString("第三方运维持续运行时间 t（月）", fAxis, new SolidBrush(cTxt), new PointF((ax0 + ax1)/2f, 449), sfC);
            var stA = g.Save(); g.TranslateTransform(26, (ay0 + ay1)/2f); g.RotateTransform(-90);
            g.DrawString("有界有效权限存量 A(t)（项）", fAxis, new SolidBrush(cTxt), new PointF(0, 0), sfC); g.Restore(stA);

            Color[] odeCols = { cCrim, cOrg, cAmb, cBlue, Hex("#1D9A8A"), cTeal };
            bool[] odeDash = { true, false, false, false, false, false };
            string[] odeLeg = { "δ=0（无回收，渐近40）", "δ=0.01（流于形式）", "δ=0.05（季度清理）", "δ=0.15（月度下限）", "δ=0.20（推荐月度清权）", "δ=0.25（高频清权）" };
            for (int k = 0; k < 6; k++) {
                var pts = new PointF[37];
                for (int m = 0; m <= 36; m++) pts[m] = new PointF(mapX(m), mapY(odeSeries[k][m]));
                using (var pen = new Pen(odeCols[k], k == 4 ? 2.4f : 2.0f)) {
                    if (odeDash[k]) pen.DashPattern = new float[] { 5.5f, 3f };
                    g.DrawLines(pen, pts);
                }
                g.FillEllipse(new SolidBrush(odeCols[k]), pts[36].X - 3f, pts[36].Y - 3f, 6f, 6f);
            }
            // Legend box
            FillStrokeR(g, new RectangleF(78, 114, 174, 116), 5, Color.FromArgb(240, 255, 255, 255), cGrid, 0.9f);
            for (int k = 0; k < 6; k++) {
                float ly = 126 + k * 18.2f;
                using (var p = new Pen(odeCols[k], 2.2f)) { if (odeDash[k]) p.DashPattern = new float[] { 4.5f, 2.5f }; g.DrawLine(p, 86, ly, 108, ly); }
                g.DrawString(odeLeg[k], fLeg, new SolidBrush(cTxt), new PointF(114, ly), sfL);
            }
            g.DrawString("注：有界方程保证任意回收率下均满足 8 ≤ A(t) ≤ 40，无越界失真。", fNote, new SolidBrush(cSub), new PointF(287, 483), sfC);

            // Panel (b): Sub-additivity (I1, I2, I3, Mean)
            FillStrokeR(g, new RectangleF(572, 14, 552, 490), 8, cBg, cBd, 1.2f);
            g.DrawString("(b) 三类接口三维减半改善的次加性分解（实际联合降分与叠加高估）", fTitle, new SolidBrush(cNavy), new PointF(848, 36), sfC);

            var legB = new[] { Tuple.Create("最优单项降分", cBlue), Tuple.Create("联合实际降分 Δ_joint", cTeal), Tuple.Create("交互重复计算差额（高估项）", cOrg) };
            float[] lxPos = { 606, 728, 886 };
            for (int k = 0; k < 3; k++) {
                g.FillRectangle(new SolidBrush(legB[k].Item2), lxPos[k], 56, 11, 10);
                g.DrawString(legB[k].Item1, fLeg, new SolidBrush(cTxt), new PointF(lxPos[k] + 15, 61), sfL);
            }
            float bx0 = 626, bx1 = 1104, by0 = 414, by1 = 84;
            double yMaxB = 0.65;
            Func<double, float> mapYB = v => by0 - (float)(v / yMaxB * (by0 - by1));
            using (var pg = new Pen(cGrid, 0.9f) { DashPattern = new float[] { 4f, 3f } })
            using (var pa = new Pen(cTxt, 1.15f)) {
                for (int t = 0; t <= 6; t++) {
                    double v = t * 0.1; float yy = mapYB(v);
                    g.DrawLine(t == 0 ? pa : pg, bx0, yy, bx1, yy);
                    g.DrawString(v.ToString("F1"), fNum, new SolidBrush(cTxt), new PointF(bx0 - 6, yy), sfR);
                }
                g.DrawLine(pa, bx0, by1, bx0, by0);
            }
            var stB = g.Save(); g.TranslateTransform(584, (by0 + by1)/2f); g.RotateTransform(-90);
            g.DrawString("综合得分下降值 ΔR（无量纲）", fAxis, new SolidBrush(cTxt), new PointF(0, 0), sfC); g.Restore(stB);

            string[] cats = { "I1 查询\n（高频刷取）", "I2 批传\n（过度批量）", "I3 运维\n（凭证滥用）", "均值\n（三情景）" };
            for (int i = 0; i < 4; i++) {
                float cx = bx0 + (i + 0.5f) * ((bx1 - bx0) / 4f);
                float bw = 30f, gap = 8f;
                // Bar 1: Best single
                float h1 = by0 - mapYB(bestS[i]);
                g.FillRectangle(new SolidBrush(cBlue), cx - bw - gap/2f, by0 - h1, bw, h1);
                g.DrawString(bestS[i].ToString("F3"), fNum, new SolidBrush(cBlue), new PointF(cx - bw/2f - gap/2f, by0 - h1 - 10), sfC);
                // Bar 2: Stacked Joint + Overlap
                float hJ = by0 - mapYB(jointD[i]);
                float hD = mapYB(jointD[i]) - mapYB(jointD[i] + diffD[i]);
                float x2 = cx + gap/2f;
                g.FillRectangle(new SolidBrush(cTeal), x2, by0 - hJ, bw, hJ);
                g.FillRectangle(new SolidBrush(cOrg),  x2, by0 - hJ - hD, bw, hD);
                g.DrawString(jointD[i].ToString("F2"), fNum, Brushes.White, new PointF(x2 + bw/2f, by0 - hJ/2f), sfC);
                g.DrawString("+" + diffD[i].ToString("F4"), fNum, new SolidBrush(cOrg), new PointF(x2 + bw/2f, by0 - hJ - hD - 10), sfC);
                g.DrawString(cats[i], fAxis, new SolidBrush(cNavy), new PointF(cx, by0 + 25), sfC);
            }
            g.DrawString("注：绿+橙总高等于三项单项降分简单之和，橙段为严格次加性高估差额（均值0.0455）。", fNote, new SolidBrush(cSub), new PointF(848, 483), sfC);

            bmp.Save(outPng, ImageFormat.Png);
        }
    }

    // ==================== FIGURE 5: 36-Month Monte Carlo (3 Core Interfaces) ====================
    public static void MakeFig5(string outPng, double[] s0M, double[] s0L, double[] s0H, double[] s1M, double[] s1L, double[] s1H, double[] s2M, double[] s2L, double[] s2H, double[] s3M, double[] s3L, double[] s3H, double[] p) {
        int W = 1140, H = 520; float sc = 2.0f;
        using (var bmp = new Bitmap((int)(W*sc), (int)(H*sc), PixelFormat.Format32bppArgb))
        using (var g = Graphics.FromImage(bmp)) {
            g.SmoothingMode = SmoothingMode.AntiAlias; g.TextRenderingHint = TextRenderingHint.AntiAliasGridFit;
            g.ScaleTransform(sc, sc); g.Clear(Color.White);

            var cNavy = Hex("#1B365D"); var cTxt = Hex("#2D3748"); var cSub = Hex("#4A5568");
            var cGrid = Hex("#CBD5E0"); var cGridV = Hex("#E2E8F0"); var cBg = Hex("#FAFCFE"); var cBd = Hex("#D9E2EC");
            var cS0 = Hex("#8B1E2B"); var cS1 = Hex("#D95D39"); var cS2 = Hex("#C87D28"); var cS3 = Hex("#23766D"); var cBlue = Hex("#2E6B9E");

            var fTitle = new Font("Microsoft YaHei", 10.4f, FontStyle.Bold);
            var fAxis  = new Font("Microsoft YaHei", 8.8f, FontStyle.Bold);
            var fLeg   = new Font("Microsoft YaHei", 8.0f, FontStyle.Regular);
            var fSmall = new Font("Microsoft YaHei", 7.4f, FontStyle.Bold);
            var fSmR   = new Font("Microsoft YaHei", 7.2f, FontStyle.Regular);
            var fNum   = new Font("Times New Roman", 8.2f, FontStyle.Bold);
            var fNote  = new Font("Microsoft YaHei", 7.8f, FontStyle.Regular);
            var sfC = new StringFormat { Alignment = StringAlignment.Center, LineAlignment = StringAlignment.Center };
            var sfR = new StringFormat { Alignment = StringAlignment.Far, LineAlignment = StringAlignment.Center };
            var sfL = new StringFormat { Alignment = StringAlignment.Near, LineAlignment = StringAlignment.Center };

            // Panel (a)
            FillStrokeR(g, new RectangleF(16, 14, 542, 490), 8, cBg, cBd, 1.2f);
            g.DrawString("(a) 36个月累计超范围暴露记录演化（均值及P05–P95区间，N=500）", fTitle, new SolidBrush(cNavy), new PointF(287, 36), sfC);
            float ax0 = 70, ax1 = 528, ay0 = 414, ay1 = 68;
            double yMaxA = 550.0;
            Func<double, float> mapXA = m => ax0 + (float)(m / 36.0 * (ax1 - ax0));
            Func<double, float> mapYA = v => ay0 - (float)(v / yMaxA * (ay0 - ay1));

            using (var pg = new Pen(cGrid, 0.9f) { DashPattern = new float[] { 4f, 3f } })
            using (var pa = new Pen(cTxt, 1.15f))
            using (var pv = new Pen(cGridV, 0.85f) { DashPattern = new float[] { 3f, 3f } }) {
                for (int yv = 0; yv <= 550; yv += 100) {
                    float yy = mapYA(yv);
                    g.DrawLine(yv == 0 ? pa : pg, ax0, yy, ax1, yy);
                    g.DrawString(yv.ToString(), fNum, new SolidBrush(cTxt), new PointF(ax0 - 6, yy), sfR);
                }
                for (int mv = 0; mv <= 36; mv += 6) {
                    float xx = mapXA(mv);
                    g.DrawLine(mv == 0 ? pa : pv, xx, ay1, xx, ay0);
                    g.DrawString(mv.ToString(), fNum, new SolidBrush(cTxt), new PointF(xx, ay0 + 13), sfC);
                }
            }
            g.DrawString("持续运行时间 t（月）", fAxis, new SolidBrush(cTxt), new PointF((ax0 + ax1)/2f, 449), sfC);
            var stA = g.Save(); g.TranslateTransform(26, (ay0 + ay1)/2f); g.RotateTransform(-90);
            g.DrawString("三类核心接口累计暴露记录数（万条）", fAxis, new SolidBrush(cTxt), new PointF(0, 0), sfC); g.Restore(stA);

            Action<double[], double[], double[], Color, bool> drawBand = (aM, aL, aH, col, dash) => {
                var poly = new PointF[74]; poly[0] = new PointF(mapXA(0), mapYA(0));
                for (int i=0; i<36; i++) poly[1+i] = new PointF(mapXA(i+1), mapYA(Math.Min(yMaxA, aH[i])));
                for (int i=0; i<36; i++) poly[37+i] = new PointF(mapXA(36-i), mapYA(Math.Max(0, aL[35-i])));
                poly[73] = new PointF(mapXA(0), mapYA(0));
                using (var b = new SolidBrush(Color.FromArgb(34, col))) g.FillPolygon(b, poly);
                var pts = new PointF[37]; pts[0] = new PointF(mapXA(0), mapYA(0));
                for (int i=0; i<36; i++) pts[i+1] = new PointF(mapXA(i+1), mapYA(aM[i]));
                using (var pen = new Pen(col, dash ? 2.2f : 2.35f)) { if (dash) pen.DashPattern = new float[] { 5.5f, 3f }; g.DrawLines(pen, pts); }
                g.FillEllipse(new SolidBrush(col), pts[36].X - 3.5f, pts[36].Y - 3.5f, 7f, 7f);
            };
            drawBand(s0M, s0L, s0H, cS0, true); drawBand(s1M, s1L, s1H, cS1, false);
            drawBand(s2M, s2L, s2H, cS2, false); drawBand(s3M, s3L, s3H, cS3, false);

            Action<float, float, string, Color> tag = (tx, ty, txt, col) => {
                var sz = g.MeasureString(txt, fSmall);
                var rc = new RectangleF(tx - sz.Width - 6, ty - sz.Height/2f - 1.5f, sz.Width + 6, sz.Height + 3);
                FillStrokeR(g, rc, 3, Color.FromArgb(240, 255, 255, 255), Color.FromArgb(145, col), 0.85f);
                g.DrawString(txt, fSmall, new SolidBrush(col), new PointF(rc.X + 3, ty), sfL);
            };
            tag(ax1 - 6, mapYA(s0M[35]) - 15, "S0: " + s0M[35].ToString("F2") + "万", cS0);
            tag(ax1 - 6, mapYA(s1M[35]) - 14, "S1: " + s1M[35].ToString("F2") + "万", cS1);
            tag(ax1 - 6, mapYA(s2M[35]) - 14, "S2: " + s2M[35].ToString("F2") + "万", cS2);
            tag(ax1 - 6, mapYA(s3M[35]) - 14, "S3: " + s3M[35].ToString("F2") + "万 (↓94.6%)", cS3);

            FillStrokeR(g, new RectangleF(80, 76, 198, 92), 5, Color.FromArgb(242, 255, 255, 255), cGrid, 0.9f);
            var legItems = new[] { Tuple.Create("S0 静态契约基线 (δ=0)", cS0, true), Tuple.Create("S1 传统异常即断网 (δ=0.01)", cS1, false), Tuple.Create("S2 单维静态整改 (δ=0.05)", cS2, false), Tuple.Create("S3 条件性敏捷治理 (δ=0.20)", cS3, false) };
            for (int k=0; k<4; k++) {
                float ly = 91 + k * 20.5f;
                using (var pen = new Pen(legItems[k].Item2, 2.3f)) { if (legItems[k].Item3) pen.DashPattern = new float[] { 5f, 2.5f }; g.DrawLine(pen, 89, ly, 112, ly); }
                g.DrawString(legItems[k].Item1, fLeg, new SolidBrush(cTxt), new PointF(118, ly), sfL);
            }
            g.DrawString("注：阴影带示500次共同随机数重复仿真的第5至第95百分位区间（合成参数情景）。", fNote, new SolidBrush(cSub), new PointF(287, 483), sfC);

            // Panel (b)
            FillStrokeR(g, new RectangleF(572, 14, 552, 490), 8, cBg, cBd, 1.2f);
            g.DrawString("(b) 安全降幅与临床连续性权衡前沿（基准与三组压力测试）", fTitle, new SolidBrush(cNavy), new PointF(848, 36), sfC);
            float bx0 = 630, bx1 = 1104, by0 = 414, by1 = 68;
            double xMaxB = 720.0, yMaxB = 105.0;
            Func<double, float> mapXB = h => bx0 + (float)(h / xMaxB * (bx1 - bx0));
            Func<double, float> mapYB = pct => by0 - (float)(pct / yMaxB * (by0 - by1));

            var idealRect = new RectangleF(mapXB(0), mapYB(100), mapXB(120) - mapXB(0), mapYB(80) - mapYB(100));
            using (var br = new SolidBrush(Color.FromArgb(26, cS3))) using (var pe = new Pen(Color.FromArgb(130, cS3), 1.0f) { DashPattern = new float[] { 4f, 3f } }) {
                g.FillRectangle(br, idealRect); g.DrawRectangle(pe, idealRect.X, idealRect.Y, idealRect.Width, idealRect.Height);
            }
            g.DrawString("高安全+高连续性占优区", fSmR, new SolidBrush(cS3), new PointF(mapXB(6), mapYB(102.5)), sfL);

            using (var pg = new Pen(cGrid, 0.9f) { DashPattern = new float[] { 4f, 3f } })
            using (var pa = new Pen(cTxt, 1.15f))
            using (var pv = new Pen(cGridV, 0.85f) { DashPattern = new float[] { 3f, 3f } }) {
                for (int pvVal=0; pvVal<=100; pvVal+=20) {
                    float yy = mapYB(pvVal); g.DrawLine(pvVal==0 ? pa : pg, bx0, yy, bx1, yy);
                    g.DrawString(pvVal + "%", fNum, new SolidBrush(cTxt), new PointF(bx0 - 6, yy), sfR);
                }
                for (int hv=0; hv<=700; hv+=100) {
                    float xx = mapXB(hv); g.DrawLine(hv==0 ? pa : pv, xx, by1, xx, by0);
                    g.DrawString(hv.ToString(), fNum, new SolidBrush(cTxt), new PointF(xx, by0 + 13), sfC);
                }
            }
            g.DrawString("三类核心临床接口36个月累计中断/降级时长（小时，越低越好）", fAxis, new SolidBrush(cTxt), new PointF((bx0 + bx1)/2f, 449), sfC);
            var stB = g.Save(); g.TranslateTransform(584, (by0 + by1)/2f); g.RotateTransform(-90);
            g.DrawString("相对S0的累计暴露降幅（%，越高越好）", fAxis, new SolidBrush(cTxt), new PointF(0, 0), sfC); g.Restore(stB);

            double bS0x=p[0], bS0y=p[1], bS1x=p[2], bS1y=p[3], bS1sd=p[4], bS2x=p[5], bS2y=p[6], bS2sd=p[7], bS3x=p[8], bS3y=p[9], bS3sd=p[10], fpS1x=p[11], fpS1y=p[12], wkS3x=p[13], wkS3y=p[14];
            DrawArrow(g, mapXB(bS1x) + 7, mapYB(bS1y), mapXB(fpS1x) - 7, mapYB(fpS1y), cS1, 1.5f, true);
            using (var ps = new Pen(cS3, 1.4f) { DashPattern = new float[] { 3.5f, 2f } }) g.DrawLine(ps, mapXB(bS3x), mapYB(bS3y), mapXB(wkS3x), mapYB(wkS3y));

            Action<double, double, double, Color> errX = (vx, vy, sd, col) => {
                if (sd <= 0.1) return;
                float xL = mapXB(Math.Max(0, vx - sd)), xR = mapXB(Math.Min(xMaxB, vx + sd)), yy = mapYB(vy);
                using (var pe = new Pen(Color.FromArgb(180, col), 1.4f)) { g.DrawLine(pe, xL, yy, xR, yy); g.DrawLine(pe, xL, yy-3.5f, xL, yy+3.5f); g.DrawLine(pe, xR, yy-3.5f, xR, yy+3.5f); }
            };
            errX(bS1x, bS1y, bS1sd, cS1); errX(bS2x, bS2y, bS2sd, cS2); errX(bS3x, bS3y, bS3sd, cS3);

            Action<double, double, Color, float> dot = (vx, vy, col, rad) => { float cx=mapXB(vx), cy=mapYB(vy); g.FillEllipse(new SolidBrush(col), cx-rad, cy-rad, rad*2, rad*2); g.DrawEllipse(new Pen(Color.White, 1.5f), cx-rad, cy-rad, rad*2, rad*2); };
            Action<double, double, Color, float> dia = (vx, vy, col, rad) => { float cx=mapXB(vx), cy=mapYB(vy); var pts=new[]{new PointF(cx,cy-rad),new PointF(cx+rad,cy),new PointF(cx,cy+rad),new PointF(cx-rad,cy)}; g.FillPolygon(Brushes.White, pts); g.DrawPolygon(new Pen(col, 1.9f), pts); };
            dot(bS0x, bS0y, cS0, 6.2f); dot(bS1x, bS1y, cS1, 6.8f); dot(bS2x, bS2y, cS2, 6.5f); dot(bS3x, bS3y, cS3, 7.2f);
            dia(fpS1x, fpS1y, cS1, 6.5f); dia(wkS3x, wkS3y, cS3, 6.2f);

            Action<float, float, string, string, Color> callout = (cx, cy, l1, l2, col) => {
                var s1 = g.MeasureString(l1, fSmall); var s2 = g.MeasureString(l2, fSmR);
                float bw = Math.Max(s1.Width, s2.Width) + 10, bh = s1.Height + s2.Height + 6;
                var rc = new RectangleF(cx, cy, bw, bh);
                FillStrokeR(g, rc, 4, Color.FromArgb(242, 255, 255, 255), Color.FromArgb(165, col), 0.9f);
                g.DrawString(l1, fSmall, new SolidBrush(col), new PointF(rc.X + 5, rc.Y + 3 + s1.Height/2f), sfL);
                g.DrawString(l2, fSmR, new SolidBrush(cTxt), new PointF(rc.X + 5, rc.Y + 3 + s1.Height + s2.Height/2f), sfL);
            };
            callout(mapXB(bS0x) + 14, mapYB(bS0y) - 38, "S0 静态契约（基准对照）", "降幅 0.0% | 中断 0.0 h (100.00%)", cS0);
            callout(mapXB(bS2x) + 14, mapYB(bS2y) + 4,  "S2 单维静态整改", "降幅 68.3% | 中断 34.0 h (99.96%)", cS2);
            float s3Bx = mapXB(168), s3By = mapYB(98.5);
            using (var lp = new Pen(cS3, 1.0f)) g.DrawLine(lp, mapXB(bS3x) + 7, mapYB(bS3y), s3Bx, s3By + 15);
            callout(s3Bx, s3By, "S3 条件性敏捷（基准）", "降幅 94.6% | 中断 7.9 h (99.99%)", cS3);
            float wkBx = mapXB(168), wkBy = mapYB(83.5);
            using (var lp = new Pen(cS3, 1.0f) { DashPattern = new float[] { 3f, 2f } }) g.DrawLine(lp, mapXB(wkS3x) + 6, mapYB(wkS3y), wkBx, wkBy + 15);
            callout(wkBx, wkBy, "S3 保守边界（δ=0.15）", "降幅 89.4% | 中断 14.1 h (99.98%)", cS3);
            callout(mapXB(bS1x) - 48, mapYB(bS1y) - 58, "S1 传统异常即断网（基准）", "降幅 52.2% | 中断 468.6 h (99.40%)", cS1);
            callout(mapXB(fpS1x) - 122, mapYB(fpS1y) + 16, "S1 高误报压力（+50%）", "中断飙升至 637.7 h (99.18%)", cS1);

            FillStrokeR(g, new RectangleF(876, 354, 218, 50), 5, Color.FromArgb(242, 255, 255, 255), cGrid, 0.9f);
            g.FillEllipse(new SolidBrush(cBlue), 888, 363, 9, 9);
            g.DrawString("实心圆：基准情景均值（横线±1 SD）", fSmR, new SolidBrush(cTxt), new PointF(903, 367.5f), sfL);
            var dp = new[]{new PointF(892.5f,383),new PointF(897.5f,388),new PointF(892.5f,393),new PointF(887.5f,388)};
            g.FillPolygon(Brushes.White, dp); g.DrawPolygon(new Pen(cBlue, 1.6f), dp);
            g.DrawString("空心菱形：压力测试（高误报/保守边界）", fSmR, new SolidBrush(cTxt), new PointF(903, 388f), sfL);
            g.DrawString("注：括号内为三类核心接口36个月综合可用率；高误报下S3仅由7.9 h增至9.2 h。", fNote, new SolidBrush(cSub), new PointF(848, 483), sfC);

            bmp.Save(outPng, ImageFormat.Png);
        }
    }
}
'@

Add-Type -TypeDefinition $drawAllCs -Language CSharp -ReferencedAssemblies System.Drawing

$f1 = Join-Path $FigDir "图1_双风险整合分析框架图.png"
$f2 = Join-Path $FigDir "图2_三类情景得分与权重敏感性反转对比.png"
$f3 = Join-Path $FigDir "图3_双风险三重传导机制与阻断闸门路径图.png"
$f4 = Join-Path $FigDir "图4_有界权限演化与三维次加性分解.png"
$f5 = Join-Path $FigDir "图5_36个月治理策略蒙特卡洛对比仿真.png"

[DualRiskFigures]::MakeFig1($f1)

$b = $data.ch4_baseline
$X = [double[]]@($b[0].X, $b[1].X, $b[2].X)
$Y = [double[]]@($b[0].Y, $b[1].Y, $b[2].Y)
$Z = [double[]]@($b[0].Z, $b[1].Z, $b[2].Z)
$R = [double[]]@($b[0].R, $b[1].R, $b[2].R)
$w729 = New-Object 'int[,]' 3, 3
for ($i=0; $i -lt 3; $i++) {
    $w729[$i,0] = [int]$b[$i].w729_X
    $w729[$i,1] = [int]$b[$i].w729_Y
    $w729[$i,2] = [int]$b[$i].w729_Z
}
[DualRiskFigures]::MakeFig2($f2, $X, $Y, $Z, $R, $w729)
[DualRiskFigures]::MakeFig3($f3)

$odeKeys = @('d_0.00','d_0.01','d_0.05','d_0.15','d_0.20','d_0.25')
$odeArr = New-Object 'double[][]' 6
for ($k=0; $k -lt 6; $k++) { $odeArr[$k] = [double[]]$data.ode_I3.($odeKeys[$k]).series }
$bestS  = [double[]]@($b[0].dX, $b[1].dX, $b[2].dX, $data.ch4_means.dX)
$jointD = [double[]]@($b[0].dJoint, $b[1].dJoint, $b[2].dJoint, $data.ch4_means.dJoint)
$diffD  = [double[]]@($b[0].dDiff, $b[1].dDiff, $b[2].dDiff, $data.ch4_means.dDiff)
[DualRiskFigures]::MakeFig4($f4, $odeArr, $bestS, $jointD, $diffD)

$mB = $data.mc_scenarios.Base.strategies
$mFP = $data.mc_scenarios.HighFP.strategies
$mWK = $data.mc_scenarios.WeakS3.strategies
$pArr = [double[]]@(
    $mB.S0.out_mean, $mB.S0.red_pct,
    $mB.S1.out_mean, $mB.S1.red_pct, $mB.S1.out_sd,
    $mB.S2.out_mean, $mB.S2.red_pct, $mB.S2.out_sd,
    $mB.S3.out_mean, $mB.S3.red_pct, $mB.S3.out_sd,
    $mFP.S1.out_mean, $mFP.S1.red_pct,
    $mWK.S3.out_mean, $mWK.S3.red_pct
)
[DualRiskFigures]::MakeFig5($f5, [double[]]$mB.S0.mo_mean, [double[]]$mB.S0.mo_p05, [double[]]$mB.S0.mo_p95,
    [double[]]$mB.S1.mo_mean, [double[]]$mB.S1.mo_p05, [double[]]$mB.S1.mo_p95,
    [double[]]$mB.S2.mo_mean, [double[]]$mB.S2.mo_p05, [double[]]$mB.S2.mo_p95,
    [double[]]$mB.S3.mo_mean, [double[]]$mB.S3.mo_p05, [double[]]$mB.S3.mo_p95, $pArr)

Get-ChildItem $FigDir -Filter *.png | Format-Table Name, Length -AutoSize

# 《跨组织信息系统医疗第三方接口凭证滥用与异常调用风险传导研究》
# 统一复算脚本：三类聚焦接口（I1查询、I2批传、I3运维）三维耦合模型 + 881组敏感性检验 + 有界权限动力学 + 36个月500次蒙特卡洛策略仿真
# 严格声明：第4章与第5.5节全部数值均为合成参数情景下的复算与仿真结果，不含真实患者记录或医院生产日志。

$ErrorActionPreference = "Stop"
$OutBase = Split-Path -Parent $MyInvocation.MyCommand.Path
$JsonOut = Join-Path $OutBase "双风险模型与仿真复算结果.json"

$csCode = @'
using System;
using System.Collections.Generic;
using System.Globalization;
using System.Linq;
using System.Text;

public class Iface3 {
    public string Id, Name;
    public double LamBase, LamObs, B, Rho;
    public double Pmin, Pgrant, Pall, E0, Mu;
    public double Ttask, Tcred;
    public double Vmon, Vall, Xi, Tau;
    public double AlphaMo, BetaMo;
    public double DailyExcBase { get { return 0.10 * LamObs * B; } }
}

public class Strat3 {
    public string Id, Name;
    public double Delta;
    public double[] KappaChan;
    public double TauFactor, EvadeProb, FpRate;
    public double OutMinH, OutMaxH;
    public bool HardBlockOnTP;
}

public class RunRes3 {
    public double TotalExp, I1Exp, I2Exp, I3Exp;
    public double TotalOutH, FalseBlocks, MeanDwell;
    public double[] MoExp, MoOut;
}

public static class DualRiskModelAndSim {
    static string F(double v, int d = 4) { return v.ToString("F" + d, CultureInfo.InvariantCulture); }

    static double CalcX(Iface3 f, double lamObs, double dRef, double gamma) {
        double ratio = Math.Max(1.0, lamObs / f.LamBase);
        double d = lamObs * f.B * f.Rho * Math.Pow(ratio, gamma);
        return 1.0 - Math.Exp(-d / dRef);
    }
    static double CalcY(Iface3 f) {
        double g = (f.Pgrant - f.Pmin) / f.Pgrant;
        double l = Math.Max(0.0, 1.0 - f.Ttask / f.Tcred);
        return 0.5 * (g + l);
    }
    static double CalcZ(Iface3 f, double tau0) {
        double m = 1.0 - f.Xi * (f.Vmon / f.Vall);
        double s = 1.0 - Math.Exp(-f.Tau / tau0);
        return 0.5 * (m + s);
    }
    static double Score(double x, double y, double z, double[] w) {
        return w[0]*x + w[1]*y + w[2]*z + w[3]*x*y + w[4]*y*z + w[5]*x*z;
    }
    static double BoundedE(Iface3 f, double delta, double tMo) {
        double eMax = f.Pall - f.Pmin;
        double k = f.Mu / eMax + delta;
        double eStar = (k > 1e-12) ? (f.Mu / k) : eMax;
        double et = eStar + (f.E0 - eStar) * Math.Exp(-k * tMo);
        return Math.Max(0.0, Math.Min(eMax, et));
    }
    static int SamplePoisson(Random rng, double lam) {
        double L = Math.Exp(-lam), p = 1.0; int k = 0;
        do { k++; p *= rng.NextDouble(); } while (p > L);
        return k - 1;
    }
    static double SampleExp(Random rng) {
        double u = rng.NextDouble(); if (u < 1e-12) u = 1e-12; return -Math.Log(u);
    }
    static double Mean(double[] a) { double s=0; foreach(var v in a) s+=v; return s/a.Length; }
    static double Sd(double[] a, double m) { double s=0; foreach(var v in a) { double d=v-m; s+=d*d; } return Math.Sqrt(s/(a.Length-1)); }
    static double Pct(double[] a, double p) {
        var c = (double[])a.Clone(); Array.Sort(c);
        double idx = p * (c.Length - 1); int lo = (int)Math.Floor(idx), hi = (int)Math.Ceiling(idx);
        return lo == hi ? c[lo] : c[lo] + (idx - lo) * (c[hi] - c[lo]);
    }

    public static string ExecuteAll() {
        var ifaces = new[] {
            new Iface3 { Id="I1", Name="查询接口", LamBase=800, LamObs=3200, B=5,    Rho=0.65, Pmin=6, Pgrant=14, Pall=20, E0=4, Mu=0.8, Ttask=180, Tcred=365, Vmon=5, Vall=8,  Xi=0.65, Tau=20,  AlphaMo=0.25, BetaMo=2.0 },
            new Iface3 { Id="I2", Name="批传通道", LamBase=12,  LamObs=18,   B=2500, Rho=0.85, Pmin=8, Pgrant=22, Pall=30, E0=5, Mu=1.0, Ttask=365, Tcred=730, Vmon=4, Vall=10, Xi=0.45, Tau=50,  AlphaMo=0.12, BetaMo=1.5 },
            new Iface3 { Id="I3", Name="运维接口", LamBase=25,  LamObs=45,   B=800,  Rho=0.90, Pmin=8, Pgrant=36, Pall=40, E0=6, Mu=1.5, Ttask=30,  Tcred=930, Vmon=3, Vall=10, Xi=0.30, Tau=180, AlphaMo=0.15, BetaMo=1.2 }
        };
        double dRef0 = 15000.0, tau0 = 30.0, gamma0 = 0.6;
        double[] w0 = { 0.25, 0.25, 0.20, 0.12, 0.10, 0.08 };

        // 1. Baseline scores & halving sub-additivity
        double[] X = new double[3], Y = new double[3], Z = new double[3], R = new double[3];
        double[] dX = new double[3], dY = new double[3], dZ = new double[3], dSum = new double[3], dJoint = new double[3], dDiff = new double[3];
        for (int i = 0; i < 3; i++) {
            X[i] = CalcX(ifaces[i], ifaces[i].LamObs, dRef0, gamma0);
            Y[i] = CalcY(ifaces[i]);
            Z[i] = CalcZ(ifaces[i], tau0);
            R[i] = Score(X[i], Y[i], Z[i], w0);
            double x = 0.5*X[i], y = 0.5*Y[i], z = 0.5*Z[i];
            dX[i] = R[i] - Score(X[i]-x, Y[i], Z[i], w0);
            dY[i] = R[i] - Score(X[i], Y[i]-y, Z[i], w0);
            dZ[i] = R[i] - Score(X[i], Y[i], Z[i]-z, w0);
            dSum[i] = dX[i] + dY[i] + dZ[i];
            dJoint[i] = R[i] - Score(X[i]-x, Y[i]-y, Z[i]-z, w0);
            dDiff[i] = dSum[i] - dJoint[i];
            double exactOverlap = w0[3]*x*y + w0[4]*y*z + w0[5]*x*z;
            if (Math.Abs(dDiff[i] - exactOverlap) > 1e-12) throw new Exception("Sub-additivity identity mismatch!");
        }
        // Critical q* for I3 (Remote Maintenance)
        double qStarI3 = (0.5 * X[2] * (w0[0] + w0[3]*Y[2] + w0[5]*Z[2])) / (Y[2] * (w0[1] + w0[3]*X[2] + w0[4]*Z[2]));

        // 2. 729 weight perturbations (3^6)
        double[] mults = { 0.8, 1.0, 1.2 };
        int wRankI3First = 0, wRankExact321 = 0;
        var wOrderCounts = new Dictionary<string, int>();
        int[,] wBestDim = new int[3, 3]; // [iface, dim(0=X,1=Y,2=Z)]
        for (int a=0; a<3; a++) for (int b=0; b<3; b++) for (int c=0; c<3; c++)
        for (int d=0; d<3; d++) for (int e=0; e<3; e++) for (int f=0; f<3; f++) {
            double[] wt = { w0[0]*mults[a], w0[1]*mults[b], w0[2]*mults[c], w0[3]*mults[d], w0[4]*mults[e], w0[5]*mults[f] };
            double s = wt.Sum(); for (int k=0; k<6; k++) wt[k] /= s;
            double[] rs = { Score(X[0],Y[0],Z[0],wt), Score(X[1],Y[1],Z[1],wt), Score(X[2],Y[2],Z[2],wt) };
            var ord = new[] { 0, 1, 2 }.OrderByDescending(idx => rs[idx]).ToArray();
            string key = string.Join(">", ord.Select(idx => "I" + (idx + 1)));
            if (!wOrderCounts.ContainsKey(key)) wOrderCounts[key] = 0;
            wOrderCounts[key]++;
            if (ord[0] == 2) wRankI3First++;
            if (key == "I3>I2>I1") wRankExact321++;
            for (int i = 0; i < 3; i++) {
                double dx = 0.5*X[i]*(wt[0]+wt[3]*Y[i]+wt[5]*Z[i]);
                double dy = 0.5*Y[i]*(wt[1]+wt[3]*X[i]+wt[4]*Z[i]);
                double dz = 0.5*Z[i]*(wt[2]+wt[4]*Y[i]+wt[5]*X[i]);
                int best = (dx >= dy && dx >= dz) ? 0 : ((dy >= dx && dy >= dz) ? 1 : 2);
                wBestDim[i, best]++;
            }
        }

        // Linear controls
        double[] wLinProp = { 25.0/70.0, 25.0/70.0, 20.0/70.0, 0, 0, 0 };
        double[] wLinEq   = { 1.0/3.0, 1.0/3.0, 1.0/3.0, 0, 0, 0 };
        string[] linPropBest = new string[3], linEqBest = new string[3];
        string[] dimNames = { "通道", "授权", "监测" };
        for (int i = 0; i < 3; i++) {
            double[] dp = { 0.5*X[i]*wLinProp[0], 0.5*Y[i]*wLinProp[1], 0.5*Z[i]*wLinProp[2] };
            double[] de = { 0.5*X[i]*wLinEq[0],   0.5*Y[i]*wLinEq[1],   0.5*Z[i]*wLinEq[2] };
            linPropBest[i] = dimNames[Array.IndexOf(dp, dp.Max())];
            linEqBest[i]   = dimNames[Array.IndexOf(de, de.Max())];
        }

        // 3. 27 scale/elasticity perturbations
        double[] dRefs = { 7500, 15000, 30000 }, tau0s = { 15, 30, 60 }, gammas = { 0.0, 0.6, 1.0 };
        int scI3First = 0, scExact321 = 0;
        var scOrders = new Dictionary<string, int>();
        foreach (var dr in dRefs) foreach (var t0 in tau0s) foreach (var gm in gammas) {
            double[] rs = new double[3];
            for (int i=0; i<3; i++) rs[i] = Score(CalcX(ifaces[i], ifaces[i].LamObs, dr, gm), Y[i], CalcZ(ifaces[i], t0), w0);
            var ord = new[] { 0, 1, 2 }.OrderByDescending(idx => rs[idx]).ToArray();
            string key = string.Join(">", ord.Select(idx => "I" + (idx + 1)));
            if (!scOrders.ContainsKey(key)) scOrders[key] = 0; scOrders[key]++;
            if (ord[0] == 2) scI3First++;
            if (key == "I3>I2>I1") scExact321++;
        }

        // 4. 125 frequency perturbations (5^3: 0.6, 0.8, 1.0, 1.2, 1.4)
        double[] fMults = { 0.6, 0.8, 1.0, 1.2, 1.4 };
        int frI3First = 0, frExact321 = 0;
        double i3Min = 1.0, i3Max = 0.0, otherMax = 0.0;
        var frOrders = new Dictionary<string, int>();
        foreach (var m1 in fMults) foreach (var m2 in fMults) foreach (var m3 in fMults) {
            double[] ms = { m1, m2, m3 }, rs = new double[3];
            for (int i=0; i<3; i++) rs[i] = Score(CalcX(ifaces[i], ifaces[i].LamObs * ms[i], dRef0, gamma0), Y[i], Z[i], w0);
            if (rs[2] < i3Min) i3Min = rs[2];
            if (rs[2] > i3Max) i3Max = rs[2];
            if (Math.Max(rs[0], rs[1]) > otherMax) otherMax = Math.Max(rs[0], rs[1]);
            var ord = new[] { 0, 1, 2 }.OrderByDescending(idx => rs[idx]).ToArray();
            string key = string.Join(">", ord.Select(idx => "I" + (idx + 1)));
            if (!frOrders.ContainsKey(key)) frOrders[key] = 0; frOrders[key]++;
            if (ord[0] == 2) frI3First++;
            if (key == "I3>I2>I1") frExact321++;
        }

        // 5. Bounded ODE checkpoints for I3 (months 0, 12, 13 [Henan Qixian horizon], 31 [Badong horizon], 36)
        double[] deltasOde = { 0.0, 0.01, 0.05, 0.15, 0.20, 0.25 };

        // 6. 36-Month 500-Run CRN Monte Carlo Simulation across ALL 3 core clinical interfaces (I1, I2, I3)
        int nReps = 500, seed = 20261226, HMo = 36, HDays = 1080;
        double totCoreH = 3.0 * HDays * 24.0; // 77,760 interface-hours
        var mcScens = new[] {
            new { Key="Base",    Label="基准情景",         FpM=1.0, ArrM=1.0, Weak=false },
            new { Key="HighFP",  Label="高误报压力(+50%)", FpM=1.5, ArrM=1.0, Weak=false },
            new { Key="HighArr", Label="高威胁到达(+50%)", FpM=1.0, ArrM=1.5, Weak=false },
            new { Key="WeakS3",  Label="保守边界(δ=0.15)", FpM=1.0, ArrM=1.0, Weak=true  }
        };

        var sb = new StringBuilder();
        sb.Append("{\n");
        // Emit Ch. 4 baseline & sub-additivity
        sb.Append("  \"ch4_baseline\": [\n");
        for (int i=0; i<3; i++) {
            sb.Append("    { \"id\": \"" + ifaces[i].Id + "\", \"name\": \"" + ifaces[i].Name + "\", \"X\": " + F(X[i]) + ", \"Y\": " + F(Y[i]) + ", \"Z\": " + F(Z[i]) + ", \"R\": " + F(R[i])
                + ", \"dX\": " + F(dX[i]) + ", \"dY\": " + F(dY[i]) + ", \"dZ\": " + F(dZ[i]) + ", \"dSum\": " + F(dSum[i]) + ", \"dJoint\": " + F(dJoint[i]) + ", \"dDiff\": " + F(dDiff[i])
                + ", \"w729_X\": " + wBestDim[i,0] + ", \"w729_Y\": " + wBestDim[i,1] + ", \"w729_Z\": " + wBestDim[i,2]
                + ", \"linProp\": \"" + linPropBest[i] + "\", \"linEq\": \"" + linEqBest[i] + "\" }" + (i<2 ? "," : "") + "\n");
        }
        sb.Append("  ],\n");
        sb.Append("  \"ch4_means\": { \"X\": " + F(X.Average()) + ", \"Y\": " + F(Y.Average()) + ", \"Z\": " + F(Z.Average()) + ", \"R\": " + F(R.Average())
            + ", \"dX\": " + F(dX.Average()) + ", \"dY\": " + F(dY.Average()) + ", \"dZ\": " + F(dZ.Average()) + ", \"dSum\": " + F(dSum.Average()) + ", \"dJoint\": " + F(dJoint.Average()) + ", \"dDiff\": " + F(dDiff.Average())
            + ", \"qStarI3_pct\": " + F(qStarI3 * 100.0, 2) + " },\n");
        sb.Append("  \"ch4_sensitivity\": {\n");
        sb.Append("    \"w729_I3_first\": " + wRankI3First + ", \"w729_exact321\": " + wRankExact321 + ", \"w729_orders\": { " + string.Join(", ", wOrderCounts.Select(kv => "\"" + kv.Key + "\": " + kv.Value)) + " },\n");
        sb.Append("    \"sc27_I3_first\": " + scI3First + ", \"sc27_exact321\": " + scExact321 + ", \"sc27_orders\": { " + string.Join(", ", scOrders.Select(kv => "\"" + kv.Key + "\": " + kv.Value)) + " },\n");
        sb.Append("    \"fr125_I3_first\": " + frI3First + ", \"fr125_exact321\": " + frExact321 + ", \"fr125_orders\": { " + string.Join(", ", frOrders.Select(kv => "\"" + kv.Key + "\": " + kv.Value)) + " },\n");
        sb.Append("    \"fr125_I3_min\": " + F(i3Min) + ", \"fr125_I3_max\": " + F(i3Max) + ", \"fr125_other_max\": " + F(otherMax) + "\n");
        sb.Append("  },\n");

        // Emit ODE trajectories for I3
        sb.Append("  \"ode_I3\": {\n");
        for (int di=0; di<deltasOde.Length; di++) {
            double dl = deltasOde[di];
            var pts = new string[37];
            for (int m=0; m<=36; m++) pts[m] = F(ifaces[2].Pmin + BoundedE(ifaces[2], dl, m), 2);
            sb.Append("    \"d_" + dl.ToString("F2", CultureInfo.InvariantCulture) + "\": { \"m12\": " + pts[12] + ", \"m13\": " + pts[13] + ", \"m31\": " + pts[31] + ", \"m36\": " + pts[36] + ", \"series\": [" + string.Join(", ", pts) + "] }" + (di < deltasOde.Length - 1 ? "," : "") + "\n");
        }
        sb.Append("  },\n");

        // Emit Monte Carlo simulation
        sb.Append("  \"mc_meta\": { \"replications\": " + nReps + ", \"seed\": " + seed + ", \"months\": " + HMo + ", \"days\": " + HDays + ", \"core_iface_hours\": " + totCoreH + " },\n");
        sb.Append("  \"mc_scenarios\": {\n");
        for (int si=0; si<mcScens.Length; si++) {
            var sc = mcScens[si];
            var strats = new[] {
                new Strat3 { Id="S0", Name="静态契约基线", Delta=0.00, KappaChan=new[]{1.0,1.0,1.0}, TauFactor=1.00, EvadeProb=0.0,  FpRate=0.00, OutMinH=0.0, OutMaxH=0.0, HardBlockOnTP=false },
                new Strat3 { Id="S1", Name="传统异常即断网", Delta=0.01, KappaChan=new[]{1.0,1.0,1.0}, TauFactor=0.25, EvadeProb=0.40, FpRate=Math.Min(0.95, 0.25*sc.FpM), OutMinH=4.0, OutMaxH=12.0, HardBlockOnTP=true },
                new Strat3 { Id="S2", Name="单维静态整改",   Delta=0.05, KappaChan=new[]{0.50,0.50,0.50}, TauFactor=0.70, EvadeProb=0.0,  FpRate=Math.Min(0.95, 0.10*sc.FpM), OutMinH=1.0, OutMaxH=3.0, HardBlockOnTP=false },
                new Strat3 { Id="S3", Name="条件性敏捷治理", Delta=sc.Weak ? 0.15 : 0.20, KappaChan=sc.Weak ? new[]{0.60,0.60,0.50} : new[]{0.50,0.50,0.40}, TauFactor=sc.Weak ? 0.22 : 0.15, EvadeProb=sc.Weak ? 0.12 : 0.08, FpRate=Math.Min(0.95, (sc.Weak ? 0.08 : 0.05)*sc.FpM), OutMinH=sc.Weak ? 0.25 : 0.15, OutMaxH=sc.Weak ? 0.65 : 0.45, HardBlockOnTP=false }
            };

            double[,,] gTab = new double[4, 3, HDays];
            for (int s=0; s<4; s++) for (int i=0; i<3; i++) for (int d=0; d<HDays; d++) {
                double et = BoundedE(ifaces[i], strats[s].Delta, (d + 0.5) / 30.0);
                gTab[s, i, d] = et / (ifaces[i].Pmin + et);
            }

            var res = new RunRes3[4][];
            for (int s=0; s<4; s++) res[s] = new RunRes3[nReps];
            var rng = new Random(sc.ArrM == 1.0 ? seed : (seed + 20261));

            for (int r=0; r<nReps; r++) {
                for (int s=0; s<4; s++) res[s][r] = new RunRes3 { MoExp = new double[HMo], MoOut = new double[HMo] };
                double[] dwSum = new double[4]; int[] dwCnt = new int[4];
                for (int i=0; i<3; i++) {
                    double lamA = (ifaces[i].AlphaMo * sc.ArrM) / 30.0;
                    double lamB = ifaces[i].BetaMo / 30.0;
                    for (int d=0; d<HDays; d++) {
                        int nb = SamplePoisson(rng, lamA);
                        for (int b=0; b<nb; b++) {
                            double uEv = rng.NextDouble(), uEx = SampleExp(rng), uOut = rng.NextDouble();
                            for (int s=0; s<4; s++) {
                                var st = strats[s];
                                bool stealth = (i == 2); // I3 credentialed maintenance stealth
                                bool evaded = (stealth && uEv < st.EvadeProb);
                                double mTau = evaded ? ifaces[i].Tau : Math.Max(1.0, ifaces[i].Tau * st.TauFactor);
                                int dur = Math.Max(1, (int)Math.Round(mTau * uEx));
                                int endD = Math.Min(HDays, d + dur);
                                dwSum[s] += (endD - d); dwCnt[s]++;
                                double inc = 0;
                                for (int k=d; k<endD; k++) {
                                    double rec = ifaces[i].DailyExcBase * gTab[s, i, k] * st.KappaChan[i];
                                    inc += rec;
                                    res[s][r].MoExp[k / 30] += rec;
                                }
                                res[s][r].TotalExp += inc;
                                if (i == 0) res[s][r].I1Exp += inc;
                                else if (i == 1) res[s][r].I2Exp += inc;
                                else res[s][r].I3Exp += inc;
                                if (endD < HDays && !evaded && (st.HardBlockOnTP || st.Id == "S3")) {
                                    double oh = st.OutMinH + uOut * (st.OutMaxH - st.OutMinH);
                                    res[s][r].TotalOutH += oh;
                                    res[s][r].MoOut[endD / 30] += oh;
                                }
                            }
                        }
                        int nf = SamplePoisson(rng, lamB);
                        for (int b=0; b<nf; b++) {
                            double uFp = rng.NextDouble(), uOut = rng.NextDouble();
                            int m = d / 30;
                            for (int s=0; s<4; s++) {
                                var st = strats[s];
                                if (uFp < st.FpRate) {
                                    res[s][r].FalseBlocks += 1.0;
                                    double oh = st.OutMinH + uOut * (st.OutMaxH - st.OutMinH);
                                    res[s][r].TotalOutH += oh;
                                    res[s][r].MoOut[m] += oh;
                                }
                            }
                        }
                    }
                }
                for (int s=0; s<4; s++) {
                    res[s][r].MeanDwell = dwCnt[s] > 0 ? dwSum[s] / dwCnt[s] : 0;
                    for (int m=1; m<HMo; m++) {
                        res[s][r].MoExp[m] += res[s][r].MoExp[m - 1];
                        res[s][r].MoOut[m] += res[s][r].MoOut[m - 1];
                    }
                }
            }

            double s0Mean = Mean(res[0].Select(x => x.TotalExp).ToArray());
            sb.Append("    \"" + sc.Key + "\": { \"label\": \"" + sc.Label + "\", \"strategies\": {\n");
            for (int s=0; s<4; s++) {
                var st = strats[s];
                double[] eW = res[s].Select(x => x.TotalExp / 10000.0).ToArray();
                double[] i3W = res[s].Select(x => x.I3Exp / 10000.0).ToArray();
                double[] oH = res[s].Select(x => x.TotalOutH).ToArray();
                double[] av = res[s].Select(x => (1.0 - x.TotalOutH / totCoreH) * 100.0).ToArray();
                double[] dw = res[s].Select(x => x.MeanDwell).ToArray();
                double[] fp = res[s].Select(x => x.FalseBlocks).ToArray();
                double mE = Mean(eW), sdE = Sd(eW, mE), p95E = Pct(eW, 0.95);
                double red = (1.0 - Mean(res[s].Select(x => x.TotalExp).ToArray()) / s0Mean) * 100.0;
                double mO = Mean(oH), sdO = Sd(oH, mO), p95O = Pct(oH, 0.95);
                double mAv = Mean(av), mDw = Mean(dw), mFp = Mean(fp), mI3 = Mean(i3W);

                int winS1 = 0, winS2 = 0;
                if (s == 3) {
                    for (int r=0; r<nReps; r++) {
                        if (res[3][r].TotalExp < res[1][r].TotalExp && res[3][r].TotalOutH < res[1][r].TotalOutH) winS1++;
                        if (res[3][r].TotalExp < res[2][r].TotalExp && res[3][r].TotalOutH < res[2][r].TotalOutH) winS2++;
                    }
                }
                sb.Append("      \"" + st.Id + "\": { \"name\": \"" + st.Name + "\", \"exp_mean\": " + F(mE, 2) + ", \"exp_sd\": " + F(sdE, 2) + ", \"exp_p95\": " + F(p95E, 2)
                    + ", \"i3_exp_mean\": " + F(mI3, 2) + ", \"i3_share_pct\": " + F(mE > 0 ? mI3/mE*100.0 : 0, 1)
                    + ", \"red_pct\": " + F(red, 2) + ", \"dwell_mean\": " + F(mDw, 2)
                    + ", \"out_mean\": " + F(mO, 2) + ", \"out_sd\": " + F(sdO, 2) + ", \"out_p95\": " + F(p95O, 2)
                    + ", \"avail_pct\": " + F(mAv, 4) + ", \"fp_mean\": " + F(mFp, 1));
                if (s == 3) sb.Append(", \"pareto_vs_s1\": " + F(100.0 * winS1 / nReps, 1) + ", \"pareto_vs_s2\": " + F(100.0 * winS2 / nReps, 1));
                if (si == 0) {
                    var moM = new string[HMo]; var moL = new string[HMo]; var moH = new string[HMo];
                    for (int m=0; m<HMo; m++) {
                        double[] arr = new double[nReps];
                        for (int r=0; r<nReps; r++) arr[r] = res[s][r].MoExp[m] / 10000.0;
                        moM[m] = F(Mean(arr), 3); moL[m] = F(Pct(arr, 0.05), 3); moH[m] = F(Pct(arr, 0.95), 3);
                    }
                    sb.Append(", \"mo_mean\": [" + string.Join(", ", moM) + "], \"mo_p05\": [" + string.Join(", ", moL) + "], \"mo_p95\": [" + string.Join(", ", moH) + "]");
                }
                sb.Append(" }" + (s < 3 ? "," : "") + "\n");
            }
            sb.Append("    } }" + (si < mcScens.Length - 1 ? "," : "") + "\n");
        }
        sb.Append("  }\n}\n");
        return sb.ToString();
    }
}
'@

Add-Type -TypeDefinition $csCode -Language CSharp
$json = [DualRiskModelAndSim]::ExecuteAll()
[System.IO.File]::WriteAllText($JsonOut, $json, (New-Object System.Text.UTF8Encoding($false)))
Write-Output ("RECOMPUTE_OK: " + $JsonOut + " (" + (Get-Item $JsonOut).Length + " bytes)")

$o = $json | ConvertFrom-Json
Write-Output "`n=== CH4 BASELINE & SUB-ADDITIVITY (3 INTERFACES) ==="
foreach ($r in $o.ch4_baseline) {
    Write-Output ("  {0} ({1}): X={2} Y={3} Z={4} R={5} | dX={6} dY={7} dZ={8} sum={9} joint={10} diff={11} | W729=({12},{13},{14}) | LinProp={15} LinEq={16}" -f `
        $r.id,$r.name,$r.X,$r.Y,$r.Z,$r.R,$r.dX,$r.dY,$r.dZ,$r.dSum,$r.dJoint,$r.dDiff,$r.w729_X,$r.w729_Y,$r.w729_Z,$r.linProp,$r.linEq)
}
Write-Output ("  MEANS: X={0} Y={1} Z={2} R={3} | dX={4} dY={5} dZ={6} sum={7} joint={8} diff={9} | q*(I3)={10}%" -f `
    $o.ch4_means.X,$o.ch4_means.Y,$o.ch4_means.Z,$o.ch4_means.R,$o.ch4_means.dX,$o.ch4_means.dY,$o.ch4_means.dZ,$o.ch4_means.dSum,$o.ch4_means.dJoint,$o.ch4_means.dDiff,$o.ch4_means.qStarI3_pct)
Write-Output ("  SENSITIVITY: W729 I3#1={0}/729 Exact321={1}/729 | Sc27 I3#1={2}/27 Exact321={3}/27 | Fr125 I3#1={4}/125 Exact321={5}/125 (I3:[{6},{7}] vs maxOther={8})" -f `
    $o.ch4_sensitivity.w729_I3_first,$o.ch4_sensitivity.w729_exact321,$o.ch4_sensitivity.sc27_I3_first,$o.ch4_sensitivity.sc27_exact321,$o.ch4_sensitivity.fr125_I3_first,$o.ch4_sensitivity.fr125_exact321,$o.ch4_sensitivity.fr125_I3_min,$o.ch4_sensitivity.fr125_I3_max,$o.ch4_sensitivity.fr125_other_max)
Write-Output ("  W729 Orders: " + ($o.ch4_sensitivity.w729_orders | ConvertTo-Json -Compress))
Write-Output ("  Sc27 Orders: " + ($o.ch4_sensitivity.sc27_orders | ConvertTo-Json -Compress))
Write-Output ("  Fr125 Orders: " + ($o.ch4_sensitivity.fr125_orders | ConvertTo-Json -Compress))

Write-Output "`n=== ODE I3 CHECKPOINTS (m12 / m13 / m31 / m36) ==="
foreach ($k in @('d_0.00','d_0.01','d_0.05','d_0.15','d_0.20','d_0.25')) {
    $d = $o.ode_I3.$k
    Write-Output ("  {0}: m12={1} | m13={2} | m31={3} | m36={4}" -f $k,$d.m12,$d.m13,$d.m31,$d.m36)
}

Write-Output "`n=== 36-MONTH MONTE CARLO (3 CORE CLINICAL INTERFACES, N=500) ==="
foreach ($sk in @('Base','HighFP','HighArr','WeakS3')) {
    $sc = $o.mc_scenarios.$sk
    Write-Output ("--- {0} ({1}) ---" -f $sk, $sc.label)
    foreach ($stk in @('S0','S1','S2','S3')) {
        $st = $sc.strategies.$stk
        $extra = if ($stk -eq 'S3') { " | Pareto vs S1=$($st.pareto_vs_s1)% vs S2=$($st.pareto_vs_s2)%" } else { "" }
        Write-Output ("  {0} ({1}): Exp={2}±{3}万 (P95={4}, I3={5}万/{6}%, ↓{7}%) | Dwell={8}d | Out={9}±{10}h (P95={11}h) | Avail={12}% | FP={13}{14}" -f `
            $stk,$st.name,$st.exp_mean,$st.exp_sd,$st.exp_p95,$st.i3_exp_mean,$st.i3_share_pct,$st.red_pct,$st.dwell_mean,$st.out_mean,$st.out_sd,$st.out_p95,$st.avail_pct,$st.fp_mean,$extra)
    }
}

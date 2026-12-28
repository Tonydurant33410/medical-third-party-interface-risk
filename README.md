# 跨组织信息系统医疗第三方接口凭证滥用与异常调用风险传导研究 — 可复现代码与数据仓库

**Reproducibility Package for:**
*Risk Propagation Mechanisms of Credential Abuse and Abnormal Invocation in Medical Third-Party Interfaces of Inter-Organizational Information Systems*

> **重要声明 / Data Notice**: 本仓库中的三类核心接口评分参数与 36 个月蒙特卡洛仿真（种子 `20261226`，`N = 500` 次独立重复）均基于合成情景与公开案例机制假设构造，**不包含任何医院真实生产日志或患者原始隐私数据**。本土 6 项实证案例编码表全部源自中国裁判文书网、最高人民检察院及中央网信办公开发布的匿名化权威文书与通报。

---

## 仓库目录结构 / Repository Structure

```text
├── README.md                                  # 复现说明与关键指标核对表
├── LICENSE                                    # MIT 开源许可协议
├── scripts/
│   ├── model_and_sim_recompute.ps1            # 三维耦合模型、881组扰动检验、有界ODE与36个月500次蒙特卡洛仿真脚本
│   └── generate_all_5_figures.ps1             # 论文全部 5 张高清配图（2280px）一键重绘脚本
├── results/
│   └── dual_risk_model_and_sim_results.json   # 固定随机种子 20261226 下的完整数值输出
├── data/
│   ├── domestic_6_cases_summary.csv           # 中国本土 6 项司法与监管案例结构化编码表（UTF-8-BOM）
│   └── domestic_6_cases_summary.xlsx          # 配套 Excel 补充材料（含案例表与蒙特卡洛汇总表）
└── figures/
    ├── fig1_framework.png                     # 图1 双风险整合分析框架
    ├── fig2_scores_sensitivity.png            # 图2 三类情景得分与729组权重敏感性反转对比
    ├── fig3_mechanism_gates.png               # 图3 双风险三重传导机制与阻断闸门路径
    ├── fig4_ode_subadditivity.png             # 图4 有界权限演化与三维次加性分解
    └── fig5_montecarlo_frontier.png           # 图5 36个月四类治理策略蒙特卡洛对比仿真与权衡前沿
```

---

## 一键复现步骤 / Quick Reproduction (Windows PowerShell)

1. 运行数学模型、881 组敏感性检验、有界权限演化及 36 个月 500 次蒙特卡洛仿真：
   ```powershell
   powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\model_and_sim_recompute.ps1
   ```
   输出将与 `results/dual_risk_model_and_sim_results.json` 逐位一致（随机种子 `20261226`）。

2. 重绘论文全部 5 张高清配图：
   ```powershell
   powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\generate_all_5_figures.ps1
   ```

---

## 核心复算结果摘要 / Key Verification Metrics

| 核心模块 | 关键核验指标 | 复算结果 |
|---|---|---|
| 三类核心接口基准得分 | `I3 运维 > I2 批传 > I1 查询` | `0.9033 > 0.7201 > 0.5571`（均值 `0.7268`） |
| 881 组多维参数扰动 | 729 权重 + 27 尺度弹性 + 125 ±40% 频次 | `I3 > I2 > I1` 保持 **881/881（100.0%）** |
| I3 单项 50% 改善反转 | 729 组权重扰动下首选维度 | 通道 `382` 组 / 授权 `309` 组 / 监测 `38` 组（临界比例 $q^* = 51.22\%$） |
| 双线性次加性分解 | 三项简单相加均值 vs 联合减半均值 | `0.4543` vs `0.4089`（交互重叠高估 `0.0455`） |
| 36 个月蒙特卡洛基准 (`N=500`) | 静态契约 `S0` vs 断网 `S1` vs 条件性敏捷 `S3` | 暴露：`277.89` → `132.81`（↓52.21%）→ **`14.90` 万条（↓94.64%）**；临床可用率：`100.00%` → `99.40%` → **`99.99%`** |
| 三组压力测试帕累托占优 | 高误报(+50%) / 高到达(+50%) / 保守边界 | `S3` 对 `S1` 与 `S2` 均保持 **100.0%（500/500）** 配对占优 |
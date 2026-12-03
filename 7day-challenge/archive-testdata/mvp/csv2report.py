#!/usr/bin/env python3
"""
csv2report.py — 把量測／測試 CSV 一鍵轉成 Excel 品質報告（作品集 MVP）

功能：
  1. 讀取單一 CSV 或整個資料夾的 CSV（自動合併，記錄來源檔名）
  2. 依 limits.csv 的 LSL / USL 判定每筆量測 Pass / Fail
  3. 計算每個參數的 n、mean、std、min、max、Cp、Cpk、良率
  4. 輸出 Excel：Summary（含 Cpk 色階）、Data（超規儲存格標紅）、Failures、良率長條圖

用法：
  python csv2report.py --demo                       # 產生範例資料並輸出 demo_report.xlsx
  python csv2report.py data/ limits.csv -o report.xlsx
  python csv2report.py data.csv limits.csv --id-col SN

limits.csv 格式：parameter,lsl,usl,unit   （lsl 或 usl 可留空 = 單邊規格）
"""
import argparse
from pathlib import Path

import numpy as np
import pandas as pd
from openpyxl.chart import BarChart, Reference
from openpyxl.formatting.rule import CellIsRule
from openpyxl.styles import Alignment, Font, PatternFill
from openpyxl.utils import get_column_letter

RED = PatternFill("solid", fgColor="FFC7CE")
GREEN = PatternFill("solid", fgColor="C6EFCE")
YELLOW = PatternFill("solid", fgColor="FFEB9C")
HEADER = PatternFill("solid", fgColor="1F4E78")


# ---------- 讀檔 ----------
def load_data(src: Path) -> pd.DataFrame:
    """讀單檔或資料夾內所有 CSV，加上 source_file 欄位方便追溯。"""
    files = sorted(src.glob("*.csv")) if src.is_dir() else [src]
    if not files:
        raise SystemExit(f"找不到 CSV：{src}")
    frames = []
    for f in files:
        df = pd.read_csv(f, encoding="utf-8-sig")  # utf-8-sig 可吃 Excel 另存的 BOM
        df.insert(0, "source_file", f.name)
        frames.append(df)
    return pd.concat(frames, ignore_index=True)


def load_limits(path: Path) -> pd.DataFrame:
    lim = pd.read_csv(path, encoding="utf-8-sig")
    lim.columns = [c.strip().lower() for c in lim.columns]
    for col in ("lsl", "usl"):
        lim[col] = pd.to_numeric(lim.get(col), errors="coerce")
    if "unit" not in lim:
        lim["unit"] = ""
    return lim.set_index("parameter")


# ---------- 計算 ----------
def judge(df: pd.DataFrame, limits: pd.DataFrame) -> pd.DataFrame:
    """回傳與 df 同形的布林表：True = 超規。"""
    fail = pd.DataFrame(False, index=df.index, columns=limits.index)
    for p, row in limits.iterrows():
        if p not in df:
            continue
        v = pd.to_numeric(df[p], errors="coerce")
        bad = v.isna()  # 讀不到數值也視為 fail
        if not np.isnan(row.lsl):
            bad |= v < row.lsl
        if not np.isnan(row.usl):
            bad |= v > row.usl
        fail[p] = bad
    return fail


def summarize(df: pd.DataFrame, limits: pd.DataFrame, fail: pd.DataFrame) -> pd.DataFrame:
    rows = []
    for p, lim in limits.iterrows():
        if p not in df:
            rows.append({"parameter": p, "note": "資料中無此欄位"})
            continue
        v = pd.to_numeric(df[p], errors="coerce").dropna()
        mean, std = v.mean(), v.std(ddof=1)
        lsl, usl = lim.lsl, lim.usl
        # Cp 需雙邊規格；Cpk 取兩側較小者（單邊規格只算有的那側）
        cp = (usl - lsl) / (6 * std) if std > 0 and not (np.isnan(lsl) or np.isnan(usl)) else np.nan
        sides = []
        if not np.isnan(usl):
            sides.append((usl - mean) / (3 * std))
        if not np.isnan(lsl):
            sides.append((mean - lsl) / (3 * std))
        cpk = min(sides) if sides and std > 0 else np.nan
        n_fail = int(fail[p].sum())
        rows.append({
            "parameter": p, "unit": lim.unit, "LSL": lsl, "USL": usl,
            "n": len(v), "mean": mean, "std": std, "min": v.min(), "max": v.max(),
            "Cp": cp, "Cpk": cpk, "fail": n_fail,
            "yield_%": 100 * (1 - n_fail / len(df)) if len(df) else np.nan,
        })
    return pd.DataFrame(rows)


# ---------- 輸出 ----------
def style_header(ws):
    for c in ws[1]:
        if c.value is None:  # 只塗有內容的表頭格
            continue
        c.fill, c.font = HEADER, Font(color="FFFFFF", bold=True)
        c.alignment = Alignment(horizontal="center")
    for i, col in enumerate(ws.columns, 1):
        width = max(len(str(c.value)) if c.value is not None else 0 for c in col)
        ws.column_dimensions[get_column_letter(i)].width = min(max(10, width + 2), 40)
    ws.freeze_panes = "A2"


def write_report(df, limits, fail, summary, out: Path, id_col: str | None):
    unit_fail = fail.any(axis=1)
    df = df.copy()
    df.insert(1, "result", np.where(unit_fail, "FAIL", "PASS"))

    with pd.ExcelWriter(out, engine="openpyxl") as xw:
        # 總覽頁頂端放整體良率
        overall = pd.DataFrame({
            "項目": ["總筆數", "Pass", "Fail", "整體良率 %"],
            "值": [len(df), int((~unit_fail).sum()), int(unit_fail.sum()),
                   round(100 * (~unit_fail).mean(), 2) if len(df) else 0],
        })
        overall.to_excel(xw, sheet_name="Summary", index=False)
        start = len(overall) + 3
        summary.round(4).to_excel(xw, sheet_name="Summary", index=False, startrow=start)
        df.to_excel(xw, sheet_name="Data", index=False)
        cols = ["source_file"] + ([id_col] if id_col and id_col in df else [])
        fail_rows = []
        for p in fail.columns:
            for idx in fail.index[fail[p]]:
                rec = {c: df.at[idx, c] for c in cols}
                rec.update(parameter=p, value=df.at[idx, p] if p in df else None,
                           LSL=limits.at[p, "lsl"], USL=limits.at[p, "usl"])
                fail_rows.append(rec)
        pd.DataFrame(fail_rows or [{"說明": "無超規資料"}]).to_excel(xw, sheet_name="Failures", index=False)

        wb = xw.book
        # Summary：表頭樣式 + Cpk 色階（<1.0 紅、1.0~1.33 黃、>=1.33 綠）
        ws = wb["Summary"]
        style_header(ws)
        hdr_row = start + 1
        for c in ws[hdr_row]:
            if c.value is not None:
                c.fill, c.font = HEADER, Font(color="FFFFFF", bold=True)
                c.alignment = Alignment(horizontal="center")
        # 數字格式：統計值 4 位、Cp/Cpk 2 位、良率 1 位
        fmt = {"mean": "0.0000", "std": "0.0000", "min": "0.0000", "max": "0.0000",
               "Cp": "0.00", "Cpk": "0.00", "yield_%": "0.0"}
        for name, f in fmt.items():
            if name in summary:
                ci = list(summary.columns).index(name) + 1
                for r in range(hdr_row + 1, hdr_row + len(summary) + 1):
                    ws.cell(row=r, column=ci).number_format = f
        cpk_col = list(summary.columns).index("Cpk") + 1 if "Cpk" in summary else None
        if cpk_col:
            L = get_column_letter(cpk_col)
            rng = f"{L}{hdr_row + 1}:{L}{hdr_row + len(summary)}"
            ws.conditional_formatting.add(rng, CellIsRule(operator="lessThan", formula=["1"], fill=RED))
            ws.conditional_formatting.add(rng, CellIsRule(operator="between", formula=["1", "1.33"], fill=YELLOW))
            ws.conditional_formatting.add(rng, CellIsRule(operator="greaterThanOrEqual", formula=["1.33"], fill=GREEN))
        # 各參數 Fail 數長條圖（比良率 % 更容易一眼看出問題參數）
        if "fail" in summary:
            fc = list(summary.columns).index("fail") + 1
            chart = BarChart()
            chart.title, chart.y_axis.title = "各參數超規數量", "pcs"
            chart.legend = None
            chart.add_data(Reference(ws, min_col=fc, min_row=hdr_row, max_row=hdr_row + len(summary)), titles_from_data=True)
            chart.set_categories(Reference(ws, min_col=1, min_row=hdr_row + 1, max_row=hdr_row + len(summary)))
            chart.width, chart.height = 18, 8
            ws.add_chart(chart, f"B{hdr_row + len(summary) + 3}")

        # Data：超規儲存格標紅、result 欄著色
        ws = wb["Data"]
        style_header(ws)
        header = [c.value for c in ws[1]]
        for p in fail.columns:
            if p not in header:
                continue
            ci = header.index(p) + 1
            for idx in fail.index[fail[p]]:
                ws.cell(row=idx + 2, column=ci).fill = RED
        ri = header.index("result") + 1
        for r in range(2, len(df) + 2):
            ws.cell(row=r, column=ri).fill = RED if ws.cell(row=r, column=ri).value == "FAIL" else GREEN

        style_header(wb["Failures"])


# ---------- Demo ----------
def make_demo(folder: Path):
    """產生 3 天份、模擬電源產線測試的資料與規格。"""
    folder.mkdir(parents=True, exist_ok=True)
    rng = np.random.default_rng(42)
    for d in range(1, 4):
        n = 120
        pd.DataFrame({
            "SN": [f"PSU2612{d:02d}{i:04d}" for i in range(n)],
            "Vout_V": rng.normal(12.01, 0.02, n),          # Cpk ≈ 1.8（綠）
            "Ripple_mVpp": rng.gamma(9, 5, n),            # Cpk ≈ 1.2（黃），偶爾超過 100 mV
            "Efficiency_%": rng.normal(89.5, 0.8, n),       # Cpk ≈ 0.6（紅），主要問題
            "Standby_W": rng.normal(0.07, 0.009, n),        # Cpk ≈ 1.1（黃）
        }).round(4).to_csv(folder / f"line1_day{d}.csv", index=False)
    pd.DataFrame({
        "parameter": ["Vout_V", "Ripple_mVpp", "Efficiency_%", "Standby_W"],
        "lsl": [11.88, None, 88.0, None],
        "usl": [12.12, 100, None, 0.1],
        "unit": ["V", "mVpp", "%", "W"],
    }).to_csv(folder.parent / "demo_limits.csv", index=False)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("data", nargs="?", help="CSV 檔或資料夾")
    ap.add_argument("limits", nargs="?", help="limits.csv")
    ap.add_argument("-o", "--out", default="report.xlsx")
    ap.add_argument("--id-col", default="SN", help="序號欄位名稱（Failures 頁會帶出）")
    ap.add_argument("--demo", action="store_true", help="產生範例資料並輸出 demo_report.xlsx")
    a = ap.parse_args()

    if a.demo:
        base = Path(__file__).parent
        make_demo(base / "demo_data")
        a.data, a.limits = base / "demo_data", base / "demo_limits.csv"
        a.out = base / "demo_report.xlsx"
    elif not (a.data and a.limits):
        ap.error("需要 data 與 limits，或使用 --demo")

    df = load_data(Path(a.data))
    limits = load_limits(Path(a.limits))
    fail = judge(df, limits)
    summary = summarize(df, limits, fail)
    write_report(df, limits, fail, summary, Path(a.out), a.id_col)
    print(f"✅ 輸出 {a.out}：{len(df)} 筆，Fail {int(fail.any(axis=1).sum())} 筆")
    print(summary[["parameter", "n", "mean", "Cpk", "fail", "yield_%"]].round(3).to_string(index=False))


if __name__ == "__main__":
    main()

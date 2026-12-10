"""Load the Uber trip Excel files into SQLite, run the SQL files, and save an hourly-demand chart.

Usage:  python analysis.py <folder containing 'Uber Trip Details.xlsx' and 'Location Table.xlsx'>
Needs:  pandas, openpyxl, matplotlib
"""
import sqlite3, sys
from pathlib import Path
import pandas as pd
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt

data = Path(sys.argv[1]); here = Path(__file__).parent
t = pd.read_excel(data / "Uber Trip Details.xlsx"); l = pd.read_excel(data / "Location Table.xlsx")
t.columns = [c.strip().replace(" ", "_") for c in t.columns]
for c in ["Pickup_Time", "Drop_Off_Time"]:
    t[c] = t[c].dt.strftime("%Y-%m-%d %H:%M:%S")   # SQLite date functions need ISO text
con = sqlite3.connect(here / "uber.db")
t.to_sql("trips", con, if_exists="replace", index=False); l.to_sql("locations", con, if_exists="replace", index=False)

for f in sorted((here / "sql").glob("*.sql")):
    print(f"\n===== {f.name} =====")
    for stmt in [s.strip() for s in f.read_text().split(";") if s.strip()]:
        body = "\n".join(x for x in stmt.splitlines() if not x.strip().startswith("--"))
        if body.strip():
            print(pd.read_sql(body, con).to_string(index=False), "\n")

h = pd.read_sql("SELECT CAST(strftime('%H', Pickup_Time) AS INT) AS hour, COUNT(*) AS trips FROM trips GROUP BY hour", con)
ax = h.plot.bar(x="hour", y="trips", legend=False, figsize=(8, 4), color="#222")
ax.set_title("Uber trips by pickup hour, June 2024"); ax.set_xlabel("Hour of day"); ax.set_ylabel("Trips")
plt.tight_layout(); plt.savefig(here / "chart_hourly_demand.png", dpi=150)
print("\nSaved chart and uber.db")

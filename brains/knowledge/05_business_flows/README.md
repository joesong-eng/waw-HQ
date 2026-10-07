# 05_business_flows — 業務流程

業務流程文件按業務域分目錄存放，兩個域完全隔離。

## 目錄結構

```
05_business_flows/
├── kiosk_v0/     ← IOTkiosk_v0 業務域（紙鈔機兌幣）
│   ├── README.md
│   ├── kiosk_three_screen_ux_flow.md
│   ├── kiosk_member_exchange_flow.md
│   ├── kiosk_bill_acceptor_interaction_flow.md
│   ├── kiosk_ux_design.md
│   └── kiosk_engineering_dashboard_design.md
│
└── game_v0/      ← IOTwawS3 業務域（遊戲機開分）
    └── README.md（文件待建立）
```

## 使用規則

- 討論 `kiosk_v0` 業務時，只看 `kiosk_v0/` 目錄
- 討論 `game_v0` 業務時，只看 `game_v0/` 目錄
- 兩個域的業務邏輯不互相引用
- 跨域共用的技術標準在 `02_technical_standards/` 查詢

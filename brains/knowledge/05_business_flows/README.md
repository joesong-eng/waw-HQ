# 05_business_flows — 業務流程

業務流程文件按業務域分目錄存放，各域完全隔離。

## 目錄結構

```
05_business_flows/
├── kiosk_v3/     ← 【最新核心】kiosk_v3 業務域（連續塞鈔、純看板與手機主控架構）
│   ├── README.md
│   ├── KIOSK_V3_THREE_WAY_SYSTEM_DESIGN.md
│   └── kiosk_three_screen_ux_flow_v3.md
│
├── kiosk_v0/     ← 【歷史存檔】IOTkiosk_v0 業務域（舊版阻斷式兌幣流程）
│   ├── README.md
│   ├── kiosk_three_screen_ux_flow.md
│   ├── kiosk_member_exchange_flow.md
│   ├── kiosk_bill_acceptor_interaction_flow.md
│   ├── kiosk_ux_design.md
│   └── kiosk_engineering_dashboard_design.md
│
└── game_v0/      ← IOTwawS3 業務域（遊戲機開分）
    ├── README.md
    └── game_v0_v3/
```

## 使用規則

- 最新兌幣儲值業務**以 `kiosk_v3/` 為唯一權威（SSOT）**
- `kiosk_v0/` 保持歷史凍結，不作破壞性改動
- 討論 `game_v0` 業務時，只看 `game_v0/` 目錄
- 跨域共用的技術標準在 `02_technical_standards/` 查詢

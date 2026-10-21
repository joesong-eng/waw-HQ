#!/usr/bin/env python3
import urllib.request
import json
import sys
import os

token = ""
env_path = "/home/ubuntu/.config/shannie/service.env"
if os.path.exists(env_path):
    with open(env_path) as f:
        for line in f:
            if line.startswith("SHANNIE_TOKEN="):
                token = line.strip().split("=", 1)[1]

req = urllib.request.Request(
    'http://127.0.0.1:20130/api/v1/briefing',
    headers={
        'Authorization': f'Bearer {token}',
        'User-Agent': 'Mozilla/5.0 (Nana-Ops)'
    }
)
try:
    with urllib.request.urlopen(req, timeout=5) as res:
        data = json.loads(res.read().decode('utf-8'))
        ts = data.get('system_clock', '')
        freshness = data.get('data_freshness', {})
        fingerprint = data.get('verification_fingerprint', '')
        print(f"⏱️ 系統更新時間: {ts} (來源: shannie.tg25.win)")
        print(f"📄 最新工單檔案: {freshness.get('last_report_filename')}")
        print(f"🏷️ 動態驗證指紋: {fingerprint}\n")
        
        summary = data.get('executive_summary', '')
        print("🎯 【總裁執行摘要 (Executive Summary)】")
        print(f"   {summary}\n")
        
        print("🏢 【四大支柱當前戰線狀態】")
        pillars = data.get('pillars_progress', {})
        for p_key, p_val in pillars.items():
            owner = p_val.get('owner', '')
            status = p_val.get('status', '')
            biz = p_val.get('business_impact', '')
            print(f"   ▸ [{owner}] 狀態: {status}")
            print(f"     • 商業價值: {biz}")
            for m in p_val.get('milestones', []):
                print(f"     • 里程碑: {m}")
            print()
            
        print("⚠️ 【核心阻礙與風險判讀 (Blockers & Risks)】")
        risks = data.get('blockers_and_risks', [])
        for r in risks:
            lvl = r.get('level', '')
            domain = r.get('domain', '')
            desc = r.get('description', '')
            mit = r.get('mitigation', '')
            print(f"   [{lvl}] {domain}: {desc}")
            print(f"        👉 因應策略: {mit}")
        print()
        
        print("💡 【請 Joe 定奪之關鍵決策點 (Next Decision Points)】")
        decisions = data.get('next_decision_points_for_joe', [])
        for idx, d in enumerate(decisions, 1):
            print(f"   {idx}. {d}")
            
except Exception as e:
    print(f"⚠️ API 讀取異常: {e}")
    sys.exit(1)

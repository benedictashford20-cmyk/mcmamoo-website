#!/usr/bin/env python3
# 猫眼咨询（mcmamoo.com）独立化项目 —— 进度复算
# 所有结论都来自现场探测，不读记忆、不手填
import subprocess, json, re, sys, os, glob

REPO = "/Users/daiyan/mcmamoo-website"
REMOTES = ["origin", "github-seanlab", "github-daiyan007",
           "gitee-daiomega", "gitee-seanlab", "gitlab", "mirror"]
CF_TOKEN = os.environ.get("CF_TOKEN", "")
CF_ACCT = "caf49262c966e5a108d9bde2d0a7cd9f"
GH_TOKEN = os.environ.get("GH_TOKEN", "")

def sh(cmd, timeout=60):
    return subprocess.run(cmd, shell=True, capture_output=True, text=True, timeout=timeout)

def http_code(url):
    r = sh(f'curl -s -o /dev/null -w "%{{http_code}}" -L --max-time 20 "{url}"')
    return r.stdout.strip()

def headers(url):
    r = sh(f'curl -sI --max-time 20 "{url}"')
    return r.stdout

def cf_domains():
    r = sh(f'curl -s --max-time 25 "https://api.cloudflare.com/client/v4/accounts/{CF_ACCT}/pages/projects/mcmamoo-consulting/domains" '
           f'-H "Authorization: Bearer {CF_TOKEN}"')
    try:
        d = json.loads(r.stdout)
        return {x["name"]: x.get("status") for x in d.get("result", [])}
    except Exception:
        return {}

results = []

# A 域名独立生效（10）
# 用 url_effective 判落地域名；103 Early Hints 会让 -I 首行误判，故不用 headers
for probe in ("https://mcmamoo.com/", "http://mcmamoo.com/"):
    r = sh(f'curl -s -o /dev/null -L --max-time 25 -w "%{{http_code}} %{{url_effective}}" "{probe}"')
    code, _, eff = r.stdout.strip().partition(" ")
    a_ok = code == "200" and "dai-yan.me" not in eff
    a_note = f"{probe} → {code} 落地 {eff}"
    if a_ok:
        break
results.append(("A 域名脱离 Dai Ω 跳转", 10, 10 if a_ok else 0, a_note))

# B Pages 独立项目 + 域名绑定（10）
dms = cf_domains()
need = ["mcmamoo.com", "www.mcmamoo.com"]
b_ok = all(dms.get(x) == "active" for x in need)
results.append(("B Pages 项目 mcmamoo-consulting 绑域", 10, 10 if b_ok else 0,
                ", ".join(f"{k}={v}" for k, v in dms.items()) or "查询失败"))

# C 案例页可用（10）
slugs = ["xietaitai", "xiaoxiandun", "jiangzhong", "xiaoguancha", "pangge"]
codes = {s: http_code(f"https://www.mcmamoo.com/cases/{s}") for s in slugs}
c_ok = all(v == "200" for v in codes.values())
results.append(("C 五个创始人案例页在线", 10, 10 if c_ok else 0,
                " ".join(f"{k}:{v}" for k, v in codes.items())))

# D 七端一致（20）
shas = {}
for r in REMOTES:
    u = sh(f'cd {REPO} && git remote get-url {r}').stdout.strip()
    if not u:
        shas[r] = "noremote"; continue
    out = sh(f'cd {REPO} && git ls-remote "{u}" refs/heads/main').stdout.strip()
    shas[r] = out.split()[0][:7] if out else "none"
uniq = set(shas.values())
d_ok = len(uniq) == 1 and "none" not in uniq
results.append(("D 七端 main 同一 SHA", 20, 20 if d_ok else 0,
                " ".join(f"{k}={v}" for k, v in shas.items())))

# E daiyan-website 侧旧跳转已清除（远端权威 main）（10）
raw = sh(f'curl -s --max-time 25 -H "Authorization: Bearer {GH_TOKEN}" '
         f'https://raw.githubusercontent.com/benedictashford20-cmyk/daiyan-website/main/functions/_middleware.ts').stdout
e_ok = bool(raw) and ('"mcmamoo.com"' not in raw and "'mcmamoo.com'" not in raw
                      and '"www.mcmamoo.com"' not in raw)
e_note = "无法读取远端文件" if not raw else ("已无 mcmamoo 主域 301" if e_ok else "仍存在 mcmamoo 主域 301")
results.append(("E 旧库跳转清理（远端 main）", 10, 10 if e_ok else 0, e_note))

# F 同步机制落地（15）
f_items = {
    "脚本存在": os.path.exists(f"{REPO}/scripts/sync-seven-ends.sh"),
    "钩子存在": os.path.exists(f"{REPO}/.githooks/pre-commit"),
    "规范文档": os.path.exists(f"{REPO}/agent/git.md"),
    "hooksPath 生效": sh(f"cd {REPO} && git config core.hooksPath").stdout.strip() == ".githooks",
    "脚本语法通过": sh(f"bash -n {REPO}/scripts/sync-seven-ends.sh").returncode == 0,
    "钩子语法通过": sh(f"bash -n {REPO}/.githooks/pre-commit").returncode == 0,
}
f_hit = sum(1 for v in f_items.values() if v)
results.append(("F 真合并+门禁机制", 15, round(15 * f_hit / len(f_items)),
                f"{f_hit}/{len(f_items)} 项就绪"))

# G 真实素材补齐（20）：按"非占位文件占引用比例"给分；真人肖像与二维码仍待甲方供图
pending_kw = ("weiya", "lijiaqi", "xinba", "xiaoyangg", "charli", "tiktok_stars", "mao_qr_code")
js_files = sorted(glob.glob(f"{REPO}/assets/index-*.js"))
refs = set()
if js_files:
    src = open(js_files[0], encoding="utf-8", errors="replace").read()
    refs |= set(re.findall(r"\$\{(?:is|hd)\}[^A-Za-z0-9]+([A-Za-z0-9._-]+)", src))
    refs |= set(re.findall(r"/media/([A-Za-z0-9._-]+)", src))
done = 0
for n in refs:
    pth = f"{REPO}/media/{n}"
    if os.path.exists(pth) and os.path.getsize(pth) > 20000 and not any(k in n for k in pending_kw):
        done += 1
g_done = round(20 * done / len(refs)) if refs else 0
results.append(("G 真实素材补齐（49 处引用）", 20, g_done,
                f"{done}/{len(refs)} 处已是真实素材；待供：7 张达人肖像 + 微信二维码"))

# H 遗留收尾（5）：旧库命名 + 钥匙串旧令牌
h_items = {"旧库 seanlab007/mcmamoo-website 处置": False, "钥匙串旧 PAT 替换": False}
h_hit = sum(1 for v in h_items.values() if v)
results.append(("H 遗留收尾", 5, round(5 * h_hit / len(h_items)),
                "旧库命名未定；钥匙串仍存失效令牌"))

# 汇总
total_w = sum(w for _, w, _, _ in results)
total_g = sum(g for _, _, g, _ in results)
print(f"{'项目':<32}{'权重':>4}{'得分':>6}  证据")
print("-" * 100)
for name, w, g, note in results:
    print(f"{name:<32}{w:>4}{g:>6}  {note[:70]}")
print("-" * 100)
print(f"{'合计':<32}{total_w:>4}{total_g:>6}  → {total_g/total_w*100:.1f}%")
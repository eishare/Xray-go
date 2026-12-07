<div style="display: flex; align-items: center; gap: 24px; margin: 30px 0 20px 0;">
  <img src="https://github.com/yuyu58533-hue/Xray-go/blob/main/logo.png" alt="Xray-go Logo" width="100" style="display: block; border-radius: 14px; flex-shrink: 0; border: none;">
  <div style="font-size: 34px; font-weight: 900; line-height: 1.25; color: #24292e;">
  </div>
</div>
<br>

## Xray-go 极速/防QoS/抗封锁 部署方案 （VPS服务器版）
**NaïveProxy（H3直连）** / **XHTTP（H3直连）** / **XHTTP-Argo 双模UDP隧道** / **VLESS-TCP-REALITY Vision**
<br>

<p align="left" style="margin: 20px 0 16px 0;">
  <img src="https://img.shields.io/badge/Ubuntu-20.04%2B-E95420?style=flat-square&logo=ubuntu&logoColor=white" alt="Ubuntu">
  <img src="https://img.shields.io/badge/Debian-11%2B-A81D33?style=flat-square&logo=debian&logoColor=white" alt="Debian">
  <img src="https://img.shields.io/badge/CentOS-7%2F8%2F9-26252D?style=flat-square&logo=centos&logoColor=white" alt="CentOS">
  <img src="https://img.shields.io/badge/Alpine-Linux-0D5BE1?style=flat-square&logo=alpine&logoColor=white" alt="Alpine">
  <img src="https://img.shields.io/badge/License-MIT-yellow.svg?style=flat-square" alt="License">
</p>



---

## 🚀 核心特性

*   **⚡ NaïveProxy H3 直连**：谷歌网络栈，使用 HTTP/3 标准UDP传输，实现极低延迟与高并发吞吐。速度对标TUIC协议，但不易被运营商QoS。
*   **⚡ XHTTP H3 直连**：packet-up模式，使用 HTTP/3 标准UDP传输，实现极低延迟与高并发吞吐。速度对标TUIC协议，但不易被运营商QoS。
*   **☁️ Argo 双模UDP隧道**：隧道protocol选择quic，客户端设置H3，让Argo隧道全段跑UDP！服务器 IP 隐藏、Cloudflare CDN 加速及零端口暴露。
*   **🧩 Argo 六协议**：固定隧道下一次部署出 6 条 Argo 节点——VLESS-WS、VLESS-HTTPUpgrade、Trojan-WS、VLESS-XHTTP-H2、VLESS-XHTTP-H3、VLESS-Enc-WS（`xray vlessenc` 现场生成密钥），共用同一个 UUID，入口走 8001 端口的 TCP fallback 按路径分流。
*   **🔒 VLESS-TCP-REALITY Vision**：（最新封443端口提醒，建议备选或放弃！）“曾经” 是经典的抗封锁协议，完美伪装 TLS 流量，Vision流控，免疫主动探测。
*   **✅ IPv6支持**：已添加 Cloudflare 备选安全代理下载，完美支持IPv6机型。

---

## 📦 说明

| 协议组合 | 核心优势 | 适用场景 |
| :--- | :--- | :--- |
| **NaïveProxy + H3 (QUIC)** | ✅谷歌网络栈，HTTP/3 标准 UDP 传输，不易被QoS | 主力高速直连协议 |
| **XHTTP + H3 (QUIC)** | ✅HTTP/3 标准 UDP 传输，不易被QoS | 主力高速直连协议 |
| **XHTTP + Argo 双模UDP隧道** | ✅Argo隧道变身UDP协议！隐藏真实 IP，内网穿透，支持优选域名/ip | IP 被墙或极限封锁网络环境 |
| **Argo 六协议（固定隧道）** | ✅VLESS-WS / HTTPUpgrade / Trojan-WS / XHTTP-H2 / XHTTP-H3 / VLESS-Enc 一次全出 | 客户端按需选协议，VLESS-Enc 抗量子加密 |
| **VLESS + TCP + REALITY Vision** | ✅无域名要求 | 晚高峰易受TCP拥塞影响，建议备选 |

---
## 💻 系统支持


| 系统平台 | 版本要求 | 状态 / 备注 |
| :--- | :--- | :--- |
| **Ubuntu** | 20.04+ | ✅ 支持 |
| **Debian** | 11+ | ✅ 支持 |
| **CentOS** | 7 / 8 / 9 Stream | ✅ 支持（自动适配防火墙） |
| **Alpine** | 3.16+ | ✅ 支持（基于 musl 静态编译运行） |
<br>

**极简Ubuntu/Debian一键更新：**
```bash
apt update && apt install -y curl bash
```
<br>

**Alpine一键更新：**

```bash
apk update && apk add curl bash
```
<br>


## ⚙️ 快速安装

> 👉 **请优先使用快速一键部署功能：** [https://eishare.github.io/Xray-go/](https://eishare.github.io/Xray-go/)

或以 `root` 权限运行以下指令 **（如需设置变量，建议先复制到记事本中再修改）**：

```bash
bash <(curl -Ls https://raw.githubusercontent.com/yuyu58533-hue/Xray-go/main/xray-go.sh) naive-h2="" naive-h3="" naive-domain="" naive-api="" xhttp-h2="" xhttp-h3="" xhttp-domain="" xhttp-api="" argo-protocol="http2" argo-port="8001" argo-domain="" argo-token="" reality-dest="addons.mozilla.org" reality-port=""
 ```
<br>

💡 **末尾""双引号中 变量填写说明：**

<br>

**reality"n"** = 放弃部署 reality 协议
<br>

**h3"y"** = 部署 XHTTP H3 直连协议+随机端口； **h3"12345"** = XHTTP H3 部署在12345端口； **h3"n"** = 放弃部署 XHTTP H3 协议
<br>

**argo protocol"http2"** = 默认部署http2隧道+4条连接；可改成quic，默认1条连接 **（http2 还是 quic ？建议在实测后，择优选择）**
<br>

**port"8001"** = 8001 与Cloudflare Tunnel 服务URL末尾端口一致
<br>

**domain""** = Cloudflare Tunnel 路由设置的完整主机名
<br>

**token ""** = 固定隧道 Token
<br>

---

 ## 🗑️ 一键卸载

部署方案未达预期？请使用以下指令卸载：

```bash
bash <(curl -Ls https://raw.githubusercontent.com/yuyu58533-hue/Xray-go/main/uninstall.sh)
```

---

<details>
<summary><b>⚖️ 免责声明 / Disclaimer (点击展开)</b></summary>

1. **使用范围**：本项目仅供网络研究、技术交流与学习使用，**严禁用于任何商业用途或违法违规行为**。
2. **合规提醒**：使用者须严格遵守当地法律法规。因违规使用产生的法律责任与开发者无关。
3. **滥用风险**：请遵守各平台TOS，若因违规或滥用导致账号封禁、数据丢失等后果，由使用者自行承担。
4. **开源约束**：任何人或组织在使用、二次开发或分发本项目时，即代表已知晓并同意本声明的所有条款。

</details>


---

### 📈 Star History

[![Star History Chart](https://api.star-history.com/svg?repos=yuyu58533-hue/Xray-go&type=Date)](https://star-history.com/#yuyu58533-hue/Xray-go&Date)

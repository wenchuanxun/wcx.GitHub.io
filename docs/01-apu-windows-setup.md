# 01 · APU + Windows 环境准备

在跑任何 AI 任务之前，把这台机器"喂饱"了再说。本文档覆盖 4 件事：驱动、显存分配、NPU 确认、页面文件。

## 1. 显卡驱动（AMD Adrenalin）

核显跑 AI 依赖较新的 Adrenalin 驱动（Vulkan 后端、ROCm on Windows 组件都在里面）。

1. 到 [AMD 官网驱动下载页](https://www.amd.com/en/support) 选择 "Processors with graphics" → 你的 Ryzen 型号（**不要**按独立显卡找）。
2. 安装完重启，建议用 "Factory Reset" 选项做干净安装。
3. 验证：

```powershell
# check_env.ps1 也会做同样的事
Get-CimInstance Win32_VideoController | Select-Object Name, DriverVersion
```

也可以 `Win+R` → `dxdiag` → 显示选项卡，确认 Vulkan 支持正常。

## 2. 内存：核显时代的"显存"

核显的显存 = 一块专用的 UMA 分配 + 动态共享的系统内存。理解两层：

| 概念 | 位置 | 特点 |
|---|---|---|
| UMA Frame Buffer Size | BIOS 里划出的专用内存 | 模型权重优先住这里，性能最好 |
| GTT / 动态分配 | 剩余系统内存 | 系统自动借用，速度略降，容量更大 |

### BIOS 设置建议

开机按 `Del`/`F2` 进 BIOS → 找 **UMA Frame Buffer Size**（有的主板叫 iGPU Memory / Graphics Memory）：

- 只跑 7B 级 Q4 模型（约 4.5GB）：设 **8GB**
- 跑 13B 级 Q4（约 9GB）：设 **12–16GB**
- 内存 32GB 以上、想跑 30B MoE（如 Qwen3-30B-A3B 的 Q4 约 19GB）：设 **16GB 或以上**
- 没有该选项的机器（如部分整机和多数游戏本）走动态分配，也能跑，只是稍慢

> 新一代平台（如 Ryzen AI Max / Strix Halo，核显 Radeon 8060S）可以在 BIOS 里把专用显存开到很大（几十 GB），直接按"想跑的模型 + 6GB 余量"来设。

### 内存频率被严重低估

核显的推理带宽就是内存带宽。同样跑 7B Q4，DDR5-5600 双通道比 DDR4-3200 快近一倍。如果是台式机 APU，**务必插双通道、开 XMP/EXPO**。

## 3. 检查有没有 NPU

锐龙 7040 / 8040 / AI 300 / AI Max 系列内置 XDNA NPU。注意现状：

- **NPU 目前不适合跑主流 GGUF 大模型**（llama.cpp/Ollama 主要用核显，不支持 NPU）
- NPU 的用途在 AMD 官方 [Ryzen AI Software](https://ryzenai.docs.amd.com/)：ONNX 模型、Lemonade 推理服务，属于进阶玩法
- 确认方法：任务管理器 → 性能 → 看有没有 "NPU" 一项；或跑 `scripts\check_env.ps1`

## 4. 页面文件（最容易被忽略的坑）

Windows 有"提交内存上限"：物理内存 + 页面文件。跑超内存的模型（比如 32GB 内存跑 30B Q4）会直接报"系统提交不足"而不是慢慢跑。

`系统属性 → 高级 → 性能设置 → 高级 → 虚拟内存`，把页面文件改为自定义，设到 **物理内存的 1～1.5 倍**（放在最快的 SSD 上）。

> 页面文件不是拿来加速的——是防止 OOM 时直接崩溃的保险。真把模型交换到磁盘会慢到不可用，正确做法是换更小的量化。

## 5. 自检清单

跑一遍仓库脚本，五项全绿再开始跑模型：

```powershell
powershell -ExecutionPolicy Bypass -File scripts\check_env.ps1
```

- [ ] 能看到 Radeon 核显，驱动是近一年的版本
- [ ] 双通道内存（`wmic memorychip` 数出 2 根以上的条）
- [ ] BIOS UMA 分配 ≥ 8GB（能设的话）
- [ ] 页面文件足够大
- [ ] （可选）确认有没有 NPU

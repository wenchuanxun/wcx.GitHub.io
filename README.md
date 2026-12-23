# wcx.AMD-AI-Playbook

基于 **AMD 锐龙 APU（核显）+ Windows** 平台的 AI 开发起步手册，当前聚焦 **本地大模型（LLM）推理**，后续逐步扩展到 Python GPU 计算、ROCm 训练等方向。

> 硬件背景：AMD 锐龙 APU（Radeon 核显）/ 笔记本平台，操作系统 Windows。
> 核显的 AI 生态和独显差异很大：**没有完整 ROCm 支持、显存来自共享系统内存**，所以本文档的一切结论都围绕这两个事实展开。

## 目录

| 文档 | 内容 | 适合阶段 |
|---|---|---|
| [docs/01-apu-windows-setup.md](docs/01-apu-windows-setup.md) | 驱动、内存分配（UMA）、NPU 检查、页面文件 | 第 0 步，先做 |
| [docs/02-llm-inference.md](docs/02-llm-inference.md) | 本地跑大模型的三条路线：LM Studio / Ollama / llama.cpp | 第 1 步，立即可用 |
| [docs/03-model-guide.md](docs/03-model-guide.md) | 模型与量化选型，内存够不够怎么算 | 跑通后精读 |
| [docs/04-python-directml.md](docs/04-python-directml.md) | Python GPU 计算入门：torch-directml / ONNX Runtime | 想写代码时 |
| [docs/05-rocm-linux.md](docs/05-rocm-linux.md) | 进阶：Ubuntu + ROCm + PyTorch（核显适配技巧） | 未来扩展 |

## 快速开始（5 分钟）

```powershell
# 1. 检查本机硬件环境（核显型号 / 内存 / 是否有 NPU）
powershell -ExecutionPolicy Bypass -File scripts\check_env.ps1

# 2. 安装 Ollama 并拉取入门模型（详见 docs/02）
powershell -ExecutionPolicy Bypass -File scripts\setup_ollama.ps1

# 3. 用仓库自带的极简客户端对话
python examples\chat_cli.py
```

如果 Ollama 检测不到核显（老 APU 常见），走 LM Studio 或 llama.cpp Vulkan 路线，参见 [docs/02-llm-inference.md](docs/02-llm-inference.md) 的"路线 C"。

## 核心认知（读文档前先记住）

1. **核显没有独立显存**：模型和数据都放在系统内存里，内存容量 = 你的"显存"上限，内存带宽 = 推理速度上限。
2. **Windows 上核显最佳后端是 Vulkan**（llama.cpp 系工具），不是 ROCm——ROCm on Windows 目前只覆盖部分独显。
3. **量化是核显用户的基本功**：Q4_K_M 量化 ≈ 0.6 字节/参数，7B 模型约 4.5GB，32GB 内存的机器能跑 30B 级 MoE 模型。
4. **BIOS 里的 UMA 显存分配直接影响可用容量**，改到 8GB 以上再跑 13B 以上模型（详见 01 文档）。

## 路线图

- [x] LLM 本地推理（Ollama / LM Studio / llama.cpp）
- [ ] Python 小模型训练（torch-directml）
- [ ] NPU 加速尝试（Ryzen AI / Lemonade）
- [ ] Ubuntu 双系统 + ROCm + PyTorch（核显 override）
- [ ] 换独显（7900XTX / MI 系列）后的完整 ROCm 工作流

## License

[MIT](LICENSE)

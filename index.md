# AMD APU + Windows 本地 AI 开发起步手册

这是一个聚焦 **AMD 锐龙 APU（核显）+ Windows** 平台的知识库。第一站：不花钱把本地大模型跑起来。

## 从这里开始

1. **[环境准备](docs/01-apu-windows-setup.md)** — 驱动、内存分配（UMA）、NPU、页面文件
2. **[本地跑大模型](docs/02-llm-inference.md)** — LM Studio / Ollama / llama.cpp 三条路线
3. **[模型选型](docs/03-model-guide.md)** — 你的内存能装下什么，量化怎么选
4. **[Python GPU 入门](docs/04-python-directml.md)** — torch-directml / ONNX Runtime
5. **[进阶 ROCm](docs/05-rocm-linux.md)** — Ubuntu 双系统 + PyTorch（核显 override）

## 一句话入门

核显没有独立显存 → **内存就是显存，带宽就是速度** → Windows 上用 **Vulkan 后端**（llama.cpp / LM Studio）跑 **Q4 量化** 的 GGUF 模型，16GB 内存从 7B 级起步，32GB 可玩 30B MoE。

## 仓库结构

```
docs/       五篇递进式文档（上表）
scripts/    check_env.ps1 环境自检 · setup_ollama.ps1 一键装 Ollama
examples/   chat_cli.py 零依赖的 Ollama 聊天客户端
```

# 02 · Windows 上本地跑 LLM 的三条路线

核显 + Windows 的现实结论先摆出来：

- **首选 Vulkan 后端**（llama.cpp / LM Studio）：任何 AMD 显卡都能跑，零门槛
- **Ollama**：体验最好，但核显是否被识别取决于具体 APU 型号（新一代 Ryzen AI Max 系列官方支持，680M/780M 等老核显常被排除）
- **ROCm on Windows**：只覆盖部分独立显卡，核显用户不用考虑

三条路线对比：

| | LM Studio | Ollama | llama.cpp |
|---|---|---|---|
| 上手难度 | ★（图形界面） | ★★（命令行） | ★★★（命令行+参数） |
| 核显识别 | Vulkan，几乎必成 | 看型号 | Vulkan，几乎必成 |
| 提供 API | 有（OpenAI 兼容） | 有 | 有（llama-server） |
| 适合 | 想立刻用上 | 想要服务化、生态工具多 | 想懂底层、极致调参 |

## 路线 A · LM Studio（最推荐起步）

1. 下载：[lmstudio.ai](https://lmstudio.ai/)，安装。
2. 首次启动会下载运行时，保持默认（llama.cpp Vulkan）即可。
3. 左侧放大镜搜模型，如 `Qwen3 8B Q4_K_M`，下载。
4. 加载模型时：
   - **GPU Offload**：拉到满（核显用户全部层都放"显存"里，即系统内存）
   - **Context Length**：先 4096，够用再加
5. 对话即跑。如果明显在用 CPU（速度 <2 token/s），到设置里把硬件后端切到 Vulkan。

> 换模型很方便，建议先用它把"多大模型跑多快"的手感摸出来，再决定 Ollama 部署哪些模型。

## 路线 B · Ollama

```powershell
winget install Ollama.Ollama
# 或者: 官网下载 https://ollama.com/download/windows
```

安装后它会以服务常驻，提供 `http://localhost:11434` 的 REST API。

```powershell
ollama pull qwen2.5:7b-instruct-q4_K_M   # 拉模型
ollama run qwen2.5:7b-instruct-q4_K_M    # 对话
ollama ps                                 # 关键！看模型跑在 GPU 还是 CPU
```

`ollama ps` 的 PROCESSOR 列显示 `100% GPU` 才是核显生效；显示 CPU 就说明你的 APU 不在官方支持列表里，**退回路线 A 或 C**。也可以跑仓库里的 `scripts\setup_ollama.ps1` 一键完成。

常用环境变量（系统环境变量里设置后重启 Ollama）：

| 变量 | 作用 |
|---|---|
| `OLLAMA_MODELS` | 模型存放目录（默认在 C 盘用户目录，建议挪到大 SSD） |
| `OLLAMA_FLASH_ATTENTION` | 设 `1`，核显上对长上下文有帮助 |
| `OLLAMA_KEEP_ALIVE` | 模型驻留时间，如 `30m`，避免反复加载 |

## 路线 C · llama.cpp 原生（想深入必走这条路）

LM Studio 内部就是它。直接用它你会明白：模型怎么加载、层怎么卸载、KV cache 占多少。

1. 到 [llama.cpp Releases](https://github.com/ggml-org/llama.cpp/releases) 下载 `llama-bXXXX-bin-win-vulkan-x64.zip`（Vulkan 版）。
2. 解压后核心可执行文件：`llama-cli`（对话）、`llama-server`（Web 界面 + API）、`llama-bench`（测速）。
3. 从 Hugging Face 下载 GGUF 模型（如 [Qwen3-8B-GGUF](https://huggingface.co/Qwen/Qwen3-8B-GGUF) 的 Q4_K_M 文件）。
4. 跑起来：

```powershell
# 启动带 Web 界面的服务
.\llama-server.exe -m .\Qwen3-8B-Q4_K_M.gguf -ngl 99 -c 8192 --port 8080
# -ngl 99 : 把全部层放进 GPU(Vulkan)
# -c 8192 : 上下文长度

# 测速基准（做调参对比时用）
.\llama-bench.exe -m .\Qwen3-8B-Q4_K_M.gguf -ngl 99
```

进阶调参（都在 `-ngl`/`-c` 之间权衡）：

- `-ctk q8_0 -ctv q8_0`：KV cache 量化到 8bit，长上下文省约一半缓存内存
- `-t <物理核心数>`：核显混合计算时的 CPU 线程数
- 遇到内存不足：降上下文、降量化，或 `-ngl` 给个中间值让部分层走 CPU

## 验证"真的在用核显"

- LM Studio：对话时看 GPU 占用（任务管理器 → 性能 → GPU 核显有负载）
- Ollama：`ollama ps`
- llama.cpp：启动日志会打印 Vulkan device 名称，应显示你的 Radeon 核显

跑通之后，读 [03-model-guide.md](03-model-guide.md) 选配合适的模型。

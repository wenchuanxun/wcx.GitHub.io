# 03 · 模型与量化选型指南（核显特化版）

核显选模型只需要回答一个问题：**我的可用内存能装下什么**。

## 1. 容量速算

GGUF 量化的粗略公式：

```
模型体积 ≈ 参数量(B) × 每参数字节数
Q4_K_M ≈ 0.6 B/参数    Q8_0 ≈ 1.05 B/参数
实际运行还需 + 2~4GB（KV cache + 运行时），上下文越长加得越多
```

| 内存 | 能跑的上限（Q4_K_M） | 体感 |
|---|---|---|
| 16GB | 8B 级 | 流畅入门，7B/8B 是甜点 |
| 32GB | 30B MoE 级 / 14B Dense | 主力配置，可玩性很高 |
| 64GB+（AI Max 等大显存 APU） | 70B Q4 / 100B+ MoE | 接近独显用户体验 |

**速度预期**（双通道 DDR5，写文章/代码级别的可接受线是 10 token/s 以上）：

- 4B 级 Q4：25~40 token/s
- 8B 级 Q4：8~15 token/s
- Qwen3-30B-A3B（MoE，激活仅 3B）：15~25 token/s ← 32GB 机器的惊喜之选

## 2. 必知概念：MoE 是核显救星

传统 Dense 模型（Llama、Qwen Dense）每个 token 都要过全部参数；**MoE（混合专家）** 模型每个 token 只激活小部分专家。于是出现 `Qwen3-30B-A3B` 这种总参数 30B、激活仅 3B 的模型：

- 内存占用按 30B 算（约 19GB），**速度按 3B 算**（快）
- 代价：总参数必须全驻留在内存里，所以小内存机器装不下

规律：内存大（≥32GB）优先 MoE 以速度换智能；内存小（16GB）选 4B~8B Dense。

## 3. 推荐清单

| 模型 | 参数 | Q4 体积 | 中文 | 场景 |
|---|---|---|---|---|
| [Qwen3-4B](https://huggingface.co/Qwen/Qwen3-4B-GGUF) | 4B | ~2.5GB | ★★★ | 16GB 内存首选，快 |
| [Llama-3.2-3B](https://huggingface.co/bartowski/Llama-3.2-3B-Instruct-GGUF) | 3B | ~2.0GB | ★★ | 轻量任务 |
| [Phi-4-mini](https://huggingface.co/microsoft/Phi-4-mini-instruct-gguf) | 3.8B | ~2.5GB | ★★ | 逻辑/代码，微软出品 |
| [Gemma-3-12B](https://huggingface.co/ggml-org/gemma-3-12b-it-GGUF) | 12B | ~7.3GB | ★★ | 多模态（带视觉） |
| [Qwen3-30B-A3B](https://huggingface.co/Qwen/Qwen3-30B-A3B-GGUF) | 30B MoE | ~19GB | ★★★ | 32GB 内存的速度/智能双优解 |
| [DeepSeek-R1-Distill-Qwen-7B](https://huggingface.co/bartowski/DeepSeek-R1-Distill-Qwen-7B-GGUF) | 7B | ~4.7GB | ★★★ | 体验"思维链"推理 |

> 中文能力基本由底层模型决定：**Qwen 系列是中文首选**，Llama 系中文偏弱。GGUF 文件优先从模型官方仓库或 `bartowski` / `unsloth` 这类量化组织下载。

## 4. 量化等级怎么选

| 等级 | 每参数 | 结论 |
|---|---|---|
| Q4_K_M | 0.6B | **默认选择**，质量损失极小 |
| Q5_K_M | 0.7B | 内存富余时的小升级 |
| Q6_K | 0.8B | 接近无损 |
| Q8_0 | 1.05B | 近乎无损，体积翻倍 |
| IQ4_XS / IQ3 | 0.5/0.37B | 内存极限时的降级，3bit 以下慎用 |

经验法则：**同样内存预算下，更小的模型 + 更高量化 > 更大的模型 + 更低量化**。7B Q8 通常优于 14B Q4。

## 5. 实际跑前检查

1. 下载前看模型页的文件大小，**加上 3GB 余量**仍小于可用内存再下。
2. 跑起来后用任务管理器盯"内存"和"GPU"：内存顶满、且 GPU 占用忽高忽低 = 装不下了，换小一号。
3. 上下文别贪长：8B 模型从 4K 开到 32K 上下文，KV cache 能多吃 2~4GB。

选好模型后，可以开始在 Python 里调用 GPU 了 → [04-python-directml.md](04-python-directml.md)。

# 04 · Python 用上核显：DirectML 路线

> 先说定位：核显跑 **LLM 推理**走 02 文档的 llama.cpp 系工具；本文档面向想在 **PyTorch / ONNX** 里写代码的场景（小模型训练、 embedding、图像处理等）。
> 核显在 Windows 上没有 ROCm，PyTorch 官方 CUDA 包也不要装——用 **torch-directml**（AMD/微软维护，基于 DirectX 12，任何 AMD 显卡都行）。

## 1. 环境搭建

```powershell
# Python 3.10~3.12（3.13 支持可能滞后）
python -m venv .venv
.\.venv\Scripts\activate

pip install torch-directml numpy
```

> torch-directml 自带配套 torch 版本，**不要先单独装 pytorch 再装它**，直接 `pip install torch-directml` 一步到位。

## 2. 验证设备

```python
import torch
import torch_directml

print(torch_directml.device_count())          # 可用 DirectML 设备数
dml = torch_directml.default_device()          # 核显设备
print(torch_directml.device_name(0))           # 应显示你的 Radeon 核显

x = torch.rand(4, 4, device=dml)
y = x @ x
print(y.device)                                # privateuseone:0 = DirectML 在跑
```

把任何 tensor / model 用 `.to(dml)` 放上去即可，其余 PyTorch 代码照写。

## 3. 小型基准：核显能带来多少提升

```python
import time, torch, torch_directml

dml = torch_directml.default_device()

def bench(n, device, dtype=torch.float32):
    a = torch.randn(n, n, device=device, dtype=dtype)
    b = torch.randn(n, n, device=device, dtype=dtype)
    torch.matmul(a, b)  # 预热
    t0 = time.perf_counter()
    for _ in range(10):
        torch.matmul(a, b)
    dt = (time.perf_counter() - t0) / 10
    print(f"{device} {n}x{n}: {dt*1000:.1f} ms/次")

bench(2048, "cpu")
bench(2048, dml)
```

矩阵越大、模型越深，GPU 收益越明显；小张量来回搬运的开销反而可能更慢——这是 GPU 编程的第一课。

## 4. ONNX Runtime（推理部署的另一半地图）

很多现成模型（视觉、语音）以 ONNX 格式发布，Windows 上用 DirectML 执行提供程序跑：

```powershell
pip install onnxruntime-directml
```

```python
import onnxruntime as ort

sess = ort.InferenceSession(
    "model.onnx",
    providers=["DmlExecutionProvider", "CPUExecutionProvider"],
)
# providers 顺序即优先级，Dml 在前表示优先用核显
```

## 5. torch-directml 的边界（避免白忙）

| 能做 | 别做 |
|---|---|
| 小模型训练/微调、常见 CV/NLP 前后向算子 | 指望它是完整 CUDA 等价物——算子覆盖是子集 |
| torchvision 常用模型 | 新发布模型的冷门算子（遇到不支持的算子会回退或报错） |
| 自定义训练循环 | 复杂分布式/半精度特性（支持不完整） |

遇到算子缺失报错时，典型解法：回退 CPU 跑该层、换模型实现、或上 05 文档的 Linux + ROCm。

## 6. NPU 一句话

如果你的 APU 带 NPU（7040/AI 300 系列及以上），AMD 官方路线是 [Ryzen AI Software](https://ryzenai.docs.amd.com/)（ONNX + NPU 量化模型），与 torch-directml 是并行的两条线，进阶时再看。

下一步（想认真训练/追求 ROCm 生态）→ [05-rocm-linux.md](05-rocm-linux.md)。

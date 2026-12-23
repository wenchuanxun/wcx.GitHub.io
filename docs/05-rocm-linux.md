# 05 · 进阶：Linux + ROCm（核显适配）

Windows 路线走到头（DirectML 算子不够、想跑 PyTorch 完整生态、想编译 CUDA 风格的 HIP 代码）之后，才需要本文档。

## 1. 什么时候值得上 Linux + ROCm

- 要用 PyTorch 的完整特性（分布式、编译器、新算子）
- 要用 vLLM、transformers + accelerate 训练/高效推理栈
- 要写 HIP 内核（AMD 版 CUDA C++）

## 2. 核显用户三条路，优先级如下

| 路线 | 说明 | 推荐度 |
|---|---|---|
| 双系统 Ubuntu | 完整 ROCm 原生支持 | ★★★ 最省心 |
| WSL2 + ROCm | 官方文档存在，但**核显支持不完整**，社区成功案例有限 | ★★ 可试 |
| Packed JSON / 虚拟机 | GPU 直通对 APU 基本不可行 | ✗ 不建议 |

**首选双系统**：Ubuntu 24.04 LTS + ROCm 6.x。核显是直连内存的，虚拟化层反而添乱。

## 3. 安装 ROCm（双系统 / 支持 WSL 的机型）

```bash
# 以 Ubuntu 24.04 为例，完整步骤以官方文档为准：
# https://rocm.docs.amd.com/projects/install-on-linux/
wget https://repo.radeon.com/amdgpu-install/6.4.1/ubuntu/noble/amdgpu-install_6.4.60401-1_all.deb
sudo apt install ./amdgpu-install_6.4.60401-1_all.deb
sudo amdgpu-install --usecase=rocm

# 把自己加进 render/video 组，免 sudo 访问 GPU
sudo usermod -aG render,video $USER   # 注销重登生效

rocm-smi        # 能看到 GPU 即成功
rocminfo | grep gfx   # 记下核显的 gfx 代号，下面要用
```

## 4. 关键技能：HSA_OVERRIDE_GFX_VERSION（核显敲门砖）

很多核显的 gfx 代号不在官方支持矩阵里，ROCm 会拒绝启动。**伪装成同代架构的官方支持卡**即可解决：

```bash
export HSA_OVERRIDE_GFX_VERSION="11.0.0"   # 按你的核显查下表
```

| 核显 | gfx 代号 | override 建议 |
|---|---|---|
| Radeon 680M / 660M (Rembrandt) | gfx1035 | `10.3.0` |
| Radeon 780M (Phoenix) | gfx1103 | `11.0.0`（新 ROCm 已原生列出 780M，先不 override 试） |
| Radeon 890M (Strix Point) | gfx1150 | 新版 ROCm 支持中，查官方矩阵 |
| Radeon 8060S / 8050S (AI Max) | gfx1151 | 新版 ROCm 逐步官方支持 |

> 版本迭代很快，以 [官方兼容性矩阵](https://rocm.docs.amd.com/projects/install-on-linux/en/latest/reference/system-requirements.html) 为准。override 的代价是可能踩到未适配的指令集差异，个别算子会崩，遇到就换 ROCm 版本。

## 5. PyTorch ROCm 版

```bash
pip install torch torchvision --index-url https://download.pytorch.org/whl/rocm6.3
```

```python
import torch
print(torch.cuda.is_available())   # True 即 ROCm 后端在跑
print(torch.cuda.get_device_name(0))
x = torch.rand(4096, 4096, device="cuda")  # ROCm 下 "cuda" 即 AMD GPU
```

代码层面 PyTorch 把 HIP 抽象成了同一套 `"cuda"` API——你在网上学的 CUDA PyTorch 教程几乎都能原样套用，这是 ROCm 生态最大的优点。

## 6. 学到这一步后的路线

- PyTorch 完整生态训练小模型 → 无需额外配置
- 高效 LLM 服务：vLLM（核显支持有限，先 llama.cpp）/ SGLang
- 写内核：HIP 是 CUDA 的近似方言（`hipMalloc` ≈ `cudaMalloc`），[HIP 编程指南](https://rocm.docs.amd.com/projects/HIP/)
- 折回 Windows 时，模型与脚本通用，只是后端换回 Vulkan/DirectML

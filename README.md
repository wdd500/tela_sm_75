# tela sm_75 重构建版 / tela sm_75 Rebuilds

[中文](#中文) · [English](#english)

---

## 中文

### 这是什么

[tela](https://github.com/sfumato-ai/tela) 是 Sfumato AI 的本地图像 / 视频生成引擎。官方 Windows 安装包只发布 `sm_86` / `sm_89` / `sm_120` 的 fatbin，不含 Turing（`sm_75`）kernel，因此 RTX 20 系列、Tesla T4 等显卡无法直接运行。

本仓库提供在 **RTX 2080 Ti（sm_75）** 上从上游源码零改动重构建的 Windows x86_64 包，覆盖 `cu128`（CUDA 12.8 运行时）与 `cu134`（CUDA 13.4 运行时）两个官方变体，用于 RTX 2080 / 2080 Ti / 2070、Tesla T4 等 Turing 显卡，以及本地跑 [strata](https://github.com/strata) 等需要 sm_75 的 AI 工作流。

### 最新发布：v0.6.3

| 变体 | 下载 | 大小（字节） | SHA256 |
| :-- | :-- | --: | :-- |
| CUDA 12.8 | [tela-windows-x86_64-cu128-0.6.3-sm75.zip](https://github.com/wdd500/tela_sm_75/releases/download/0.6.3/tela-windows-x86_64-cu128-0.6.3-sm75.zip) | 545,279,367 | `210906D5A2882122F701593AC7BE4BE41175D0D873D972C6251D52F530CC9200` |
| CUDA 13.4 | [tela-windows-x86_64-cu134-0.6.3-sm75.zip](https://github.com/wdd500/tela_sm_75/releases/download/0.6.3/tela-windows-x86_64-cu134-0.6.3-sm75.zip) | 434,504,299 | `A50FA2B0F6D192A474EA6F3AD0BF770D211B1509C2E17A78E4CBFB30C078CF17` |

按版本号分开发布，每个版本一个 Release：

| 版本 | Release | 资产 |
| :-- | :-- | :-- |
| 0.6.3 | [0.6.3](https://github.com/wdd500/tela_sm_75/releases/tag/0.6.3) | cu128 + cu134 |
| 0.6.1 | [0.6.1](https://github.com/wdd500/tela_sm_75/releases/tag/0.6.1) | cu128 + cu134 |
| 0.5.26 | [0.5.26](https://github.com/wdd500/tela_sm_75/releases/tag/0.5.26) | cu128 + cu134 |
| 0.5.24 | [0.5.24](https://github.com/wdd500/tela_sm_75/releases/tag/0.5.24) | cu134 |
| 0.5.23 | [0.5.23](https://github.com/wdd500/tela_sm_75/releases/tag/0.5.23) | cu128 + cu134 |
| 0.5.22 | [0.5.22](https://github.com/wdd500/tela_sm_75/releases/tag/0.5.22) | cu128 + cu134 |
| 0.5.20 | [0.5.20](https://github.com/wdd500/tela_sm_75/releases/tag/0.5.20) | cu128 + cu134 |

### 快速开始

1. 解压任一 zip，运行 `bin\tela.exe doctor`，应显示 `supported` 与 `archs=75`。
2. 指定模型目录（示例）：`$env:TELA_MODELS = 'D:\Comfy-Desktop\ComfyUI-Shared\models'`。
3. 生图：

```powershell
bin\tela.exe render --checkpoint minimax-h3-image-int4.safetensors --quant dit=w4a8 `
  --frames 1 --size 704x704 --seed 42 --prompt "portrait of an elderly lighthouse keeper" -o out.png
```

4. 生视频：

```powershell
bin\tela.exe render --checkpoint minimax-h3-ref2va-int4.safetensors --quant dit=w4a8 `
  --frames 25 --size 0.5mp --seed 7 --prompt "a corgi running through tall grass" -o out.mp4
```

两个变体的 CUDA 运行时 DLL 分别来自各自官方包；驱动需支持对应 CUDA 版本（13.4 变体需驱动 13.4+，12.8 变体兼容 12.8+ 驱动）。运行 GPU 任务前用 `nvidia-smi` 确认显存空闲。

### 实测与校验（v0.6.3）

- 以对应官方解包树为底，27 个文件路径 1:1（0.6.3 起官方新增 `include\tela\version.h`）；仅替换 `bin\tela.exe`、`bin\tela.dll`、`lib\tela.lib`，其余 24 个文件（headers、assets、presets、许可证、CUDA 运行时 DLL）SHA256 与官方完全一致。
- `tela.dll` / `tela.exe` 各含 **61 个 sm_75 cubin + 61 个 sm_75 PTX**，0 个其它架构。
- `tela doctor`：`cu128` → `CUDA 12.8 | l2_hints=off | archs=75`；`cu134` → `CUDA 13.4 | l2_hints=on | archs=75`。
- 端到端 smoke 各 4 项，共 **8/8 exit=0**（704×704 int4/w4a8 生图、25f 0.5mp 6 步生视频）；两个变体输出的 PNG 与 MP4 SHA256 完全相同。
- 详细数据见 [docs/SM75-0.6.3-交付说明.md](docs/SM75-0.6.3-交付说明.md)；更早版本见同目录各交付说明；已知 sm_75 / Windows 下 ctest 限制见 [SM75-0.5.24-实测记录.md](SM75-0.5.24-实测记录.md) 第 5 节。
- 适用边界：仅 `sm_75`（Turing / T4），`sm_86`+ 请用官方包；`cu128` 关闭 `l2_hints`，需要该路径请选 `cu134`；本轮未重跑 ctest，smoke 只覆盖 H3 int4 `w4a8` 无 LoRA/无音频链路，`ideogram4` 与 `SeedVR2` checkpoint 在 sm_75 上未验证，不能从 H3 结果推断全模型可用。

### 从源码重构建

需要 Windows + Visual Studio 2022 BuildTools + CMake + Ninja + CUDA 12.8 / 13.4 工具链。上游源码 tag `v0.6.3`（`2fad9cd`），**零补丁**：

```powershell
git clone https://github.com/sfumato-ai/tela.git tela-063
git -C tela-063 checkout v0.6.3

# CUDA 13.4 变体（CUDA 12.8 换用 v12.8）
.\scripts\build-sm75.ps1 -Src .\tela-063 `
  -Build .\_stage\build-063-cu134 `
  -Prefix .\_stage\install-063-cu134 `
  -CudaHome 'C:\Program Files\NVIDIA GPU Computing Toolkit\CUDA\v13.4'

# 解压官方 zip 到 _stage\cu134-0.6.3 后组装并校验
.\scripts\assemble-sm75.ps1 -Version 0.6.3 -Variant cu134
```

校验脚本：`powershell -ExecutionPolicy Bypass -File .\verify\check-assembly.ps1 -Version 0.6.3 -Variant cu134 -Root <包含 _stage 的目录>`；`scripts\smoke-test.ps1` 可跑端到端 smoke。

### 仓库结构

- `scripts/`：编译、组装、自检与 smoke 脚本（`build-sm75.ps1` / `assemble-sm75.ps1` 通用，按 `-Version` 重构建任意版本）
- `verify/`：包完整性校验与失败样本
- `docs/`：0.5.23 / 0.5.24 / 0.5.26 / 0.6.1 / 0.6.3 实测与交付说明
- 上游源码与许可证：[sfumato-ai/tela](https://github.com/sfumato-ai/tela)（Business Source License 1.1）；本仓库只保存重构建脚本与文档，不转载上游源码。

---

## English

### What this is

[tela](https://github.com/sfumato-ai/tela) is a local image and video generation engine by Sfumato AI. Its official Windows installers ship only `sm_86` / `sm_89` / `sm_120` fatbins — no Turing (`sm_75`) kernels — so RTX 20-series and Tesla T4 GPUs cannot run them.

This repo provides Windows x86_64 rebuilds for **sm_75 (tested on RTX 2080 Ti)** compiled from unmodified upstream source. Both official runtime variants are included: `cu128` (CUDA 12.8) and `cu134` (CUDA 13.4). Useful for RTX 2080 / 2080 Ti / 2070, Tesla T4, and local sm_75 AI workflows such as [strata](https://github.com/strata).

### Latest release: v0.6.3

| Variant | Download | Size (bytes) | SHA256 |
| :-- | :-- | --: | :-- |
| CUDA 12.8 | [tela-windows-x86_64-cu128-0.6.3-sm75.zip](https://github.com/wdd500/tela_sm_75/releases/download/0.6.3/tela-windows-x86_64-cu128-0.6.3-sm75.zip) | 545,279,367 | `210906D5A2882122F701593AC7BE4BE41175D0D873D972C6251D52F530CC9200` |
| CUDA 13.4 | [tela-windows-x86_64-cu134-0.6.3-sm75.zip](https://github.com/wdd500/tela_sm_75/releases/download/0.6.3/tela-windows-x86_64-cu134-0.6.3-sm75.zip) | 434,504,299 | `A50FA2B0F6D192A474EA6F3AD0BF770D211B1509C2E17A78E4CBFB30C078CF17` |

Releases are split by version, one tag per version: [0.6.3](https://github.com/wdd500/tela_sm_75/releases/tag/0.6.3), [0.6.1](https://github.com/wdd500/tela_sm_75/releases/tag/0.6.1), [0.5.26](https://github.com/wdd500/tela_sm_75/releases/tag/0.5.26), [0.5.24](https://github.com/wdd500/tela_sm_75/releases/tag/0.5.24), [0.5.23](https://github.com/wdd500/tela_sm_75/releases/tag/0.5.23), [0.5.22](https://github.com/wdd500/tela_sm_75/releases/tag/0.5.22), [0.5.20](https://github.com/wdd500/tela_sm_75/releases/tag/0.5.20).

### Quick start

1. Unzip either archive and run `bin\tela.exe doctor` — expect `supported` and `archs=75`.
2. Set your model directory, e.g. `$env:TELA_MODELS = 'D:\Comfy-Desktop\ComfyUI-Shared\models'`.
3. Generate an image:

```powershell
bin\tela.exe render --checkpoint minimax-h3-image-int4.safetensors --quant dit=w4a8 `
  --frames 1 --size 704x704 --seed 42 --prompt "portrait of an elderly lighthouse keeper" -o out.png
```

4. Generate a video:

```powershell
bin\tela.exe render --checkpoint minimax-h3-ref2va-int4.safetensors --quant dit=w4a8 `
  --frames 25 --size 0.5mp --seed 7 --prompt "a corgi running through tall grass" -o out.mp4
```

Each variant keeps its own official CUDA runtime DLLs. Driver requirements follow the CUDA runtime (13.4 variant needs a 13.4+ driver; 12.8 variant needs 12.8+). Check free VRAM with `nvidia-smi` before rendering.

### Verification (v0.6.3)

- Exact 27-file official layout (0.6.3 adds `include\tela\version.h`); only `bin\tela.exe`, `bin\tela.dll`, `lib\tela.lib` are swapped. The other 24 files (headers, assets, presets, licenses, CUDA runtime DLLs) are SHA256-identical to the official package.
- `tela.dll` / `tela.exe` each contain **61 sm_75 cubins + 61 sm_75 PTX**, with zero other architectures.
- `tela doctor`: `cu128` → `CUDA 12.8 | l2_hints=off | archs=75`; `cu134` → `CUDA 13.4 | l2_hints=on | archs=75`.
- End-to-end smoke: 4 cases per variant, **8/8 exit=0** (704×704 int4/w4a8 image, 25-frame 0.5mp 6-step video). PNG and MP4 outputs are bit-identical between the two variants.
- Full numbers: [docs/SM75-0.6.3-交付说明.md](docs/SM75-0.6.3-交付说明.md) (delivery note; earlier notes in the same folder). Known sm_75 / Windows ctest limitations: [SM75-0.5.24-实测记录.md](SM75-0.5.24-实测记录.md), section 5.
- Scope: sm_75 only (use official archives on sm_86+); `cu128` disables `l2_hints` (choose `cu134` if that path matters); ctest was not rerun for 0.5.26, and smoke covers only H3 int4 `w4a8` without LoRA/audio, so `ideogram4` and `SeedVR2` checkpoints remain unverified on sm_75.

### Build from source

Requires Windows, Visual Studio 2022 BuildTools, CMake, Ninja, and CUDA 12.8 / 13.4. Upstream tag `v0.6.3` (`2fad9cd`), **no source patches**:

```powershell
git clone https://github.com/sfumato-ai/tela.git tela-063
git -C tela-063 checkout v0.6.3

# CUDA 13.4 variant (use v12.8 for the cu128 variant)
.\scripts\build-sm75.ps1 -Src .\tela-063 `
  -Build .\_stage\build-063-cu134 `
  -Prefix .\_stage\install-063-cu134 `
  -CudaHome 'C:\Program Files\NVIDIA GPU Computing Toolkit\CUDA\v13.4'

# Extract the official zip to _stage\cu134-0.6.3, then assemble and verify
.\scripts\assemble-sm75.ps1 -Version 0.6.3 -Variant cu134
```

Integrity check: `powershell -ExecutionPolicy Bypass -File .\verify\check-assembly.ps1 -Version 0.6.3 -Variant cu134 -Root <directory containing _stage>`. `scripts\smoke-test.ps1` runs the end-to-end smoke cases.

### Repository layout

- `scripts/`: build, assembly, verification and smoke scripts (`build-sm75.ps1` / `assemble-sm75.ps1` are version-generic via `-Version`)
- `verify/`: package integrity checker and a failing-run sample
- `docs/`: 0.5.23 / 0.5.24 / 0.5.26 / 0.6.1 / 0.6.3 build and test notes
- Upstream source and license: [sfumato-ai/tela](https://github.com/sfumato-ai/tela) (Business Source License 1.1). This repo contains rebuild scripts and notes only, not a copy of upstream source.

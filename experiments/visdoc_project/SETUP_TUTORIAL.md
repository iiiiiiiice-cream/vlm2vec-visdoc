# 从零到 4090 开跑：全流程复刻教程 + 踩坑实录

> 项目：VLM2Vec 视觉文档检索（个人简历项目）
> 记录时间：2026-11-25 ～ 2026-12-03
> 适合读者：未来的自己 / 任何从零复刻这个项目的人
> 每个坑按【现象 / 原因 / 解决】三段式记录，可直接照抄命令

## 相关链接

| 资源 | 链接 |
|---|---|
| **本项目仓库（我的）** | https://github.com/iiiiiiiice-cream/vlm2vec-visdoc |
| 原项目 VLM2Vec（TIGER-AI-Lab） | https://github.com/TIGER-AI-Lab/VLM2Vec |
| VLM2Vec 官网（含排行榜） | https://tiger-ai-lab.github.io/VLM2Vec/ |
| MMEB-V3 论文（arXiv 2604.23321） | https://arxiv.org/abs/2604.23321 |
| MMEB-V2 论文（arXiv 2507.04590） | https://arxiv.org/abs/2507.04590 |
| VLM2Vec V1 论文（arXiv 2410.05160） | https://arxiv.org/abs/2410.05160 |
| MMEB-V3 数据集（HuggingFace） | https://huggingface.co/datasets/VLM2Vec/MMEB-V3 |
| 训练数据 colpali_train_set | https://huggingface.co/datasets/vidore/colpali_train_set |
| 训练数据（国内镜像·魔搭） | https://www.modelscope.cn/datasets/vidore/colpali_train_set |

---

## 第一部分：本地准备（Windows 电脑）

### 第 1 步：获取项目代码

官方仓库下载 zip 解压，得到 `VLM2Vec-main` 文件夹（此时它只是个普通文件夹，没有版本记录）。

### 第 2 步：初始化 git 仓库（建立"起点存档"）

打开终端（在文件夹里右键 → Git Bash Here），依次执行：

```bash
git init
git add -A
git commit -m "Baseline: VLM2Vec (MMEB-V3) upstream code + reproduction docs"
```

> 为什么要这步：简历项目必须能证明"哪些代码是你写的"。这个 baseline 提交就是分界线，之后你的每一行改动都有记录。

### 第 3 步：创建 GitHub 仓库并推送

1. 浏览器打开 **github.com** → 登录 → 右上角 `+` → **New repository**
2. 仓库名 `vlm2vec-visdoc`，选 Private（做完再改 Public），**不要**勾选 README / license（本地已有，勾了会冲突）
3. 本地执行：

```bash
git remote add origin https://github.com/<你的用户名>/vlm2vec-visdoc.git
git branch -M main
git push -u origin main
```

#### 坑 1：推送时弹出浏览器授权窗口，完成不了
- **现象**：`git push` 卡住不动，屏幕上（或任务栏）有个 Git Credential Manager 的授权弹窗
- **原因**：Windows 的 git 默认用"凭据管理器"做 GitHub 登录，这个流程经常卡
- **解决**：改用 Personal Access Token（访问令牌）。github.com → Settings → Developer settings → Personal access tokens → Fine-grained tokens → Generate new token，**两个关键配置**：
  - Repository access → **Only select repositories** → 选中你的仓库（默认的 "Public repositories" 只能读公共库，推送必失败）
  - Permissions → Repository permissions → **Contents → Read and write**
  - 生成后复制 `github_pat_` 开头的串，推送时用它：

```bash
git remote set-url origin https://<用户名>:<令牌>@github.com/<用户名>/vlm2vec-visdoc.git
git push -u origin main
git remote set-url origin https://github.com/<用户名>/vlm2vec-visdoc.git   # 推完清掉令牌
printf "protocol=https\nhost=github.com\nusername=<用户名>\npassword=<令牌>\n" | git credential approve  # 存进 Windows 凭据管理器，以后免输
```

#### 坑 2：推送报 `Connection was reset`
- **现象**：`fatal: unable to access ... Recv failure: Connection was reset`
- **原因**：国内直连 GitHub 不通，必须走本地代理（Clash 类工具默认端口 7890）
- **解决**：让这个仓库的 git 固定走代理（只影响本仓库，不动全局配置）：

```bash
git config http.proxy http://127.0.0.1:7890
```

#### 坑 3：令牌 7 天后过期，推送突然失败
- **现象**：`could not read Username for 'https://github.com'`
- **原因**：令牌设了有效期，到期自动作废（这是安全设计，不是 bug）
- **解决**：重新生成一个，重复坑 1 的存储命令

---

## 第二部分：数据准备策略（结论先行，血泪在后）

### 最终结论（直接抄）

**训练/评测数据不要在本地下载，全部在租的服务器上下载**（服务器机房宽带不花你一分钱流量），本地只留 1 个样本分片用于开发调试。

### 为什么走到这个结论（三个坑）

#### 坑 4：HF 下载三连断
- **现象**：`hf download` 反复报 `getaddrinfo failed` / `WinError 10060` 超时
- **原因**：国内访问 HuggingFace 需要镜像站（hf-mirror），而 Python 会**自动拾取 Windows 系统代理**——镜像站直连本来是通的，一走代理反而死
- **解决**（本地实在要下时用）：

```bash
export HF_ENDPOINT=https://hf-mirror.com NO_PROXY="*" no_proxy="*" HF_HUB_DISABLE_XET=1
```

#### 坑 5：梯子流量 quota 用完，下载全断
- **现象**：代理一关所有外网全断，续传全部失败
- **原因**：付费代理有流量上限，47GB 的数据集轻易烧穿
- **解决**：发现两个数据集都在国内魔搭（ModelScope，阿里出品，直连免费）：`modelscope download --dataset vidore/colpali_train_set`；但更进一步的结论是——**连魔搭都不用本地下**，见下一行

#### 坑 6：本地下完还要上传服务器，双重浪费
- **现象**：算账发现本地下 70GB + 上传 70GB，流量双倍消耗，家宽上行还慢
- **解决**：服务器端一条命令搞定（见第四部分），`setup_server.sh` 已内置

---

## 第三部分：租卡（AutoDL）

### 第 1 步：注册充值
1. 打开 **autodl.com** 注册
2. 充值 ¥50 起步（第一次会话约 3–5 小时 ≈ ¥10 内）

### 第 2 步：选卡（对照表）

| 选项 | 选什么 | 原因 |
|---|---|---|
| GPU 型号 | RTX 4090 或 3090（都是 24GB） | 2B 模型 LoRA 训练的显存线就是 24GB |
| 避开 | 2080Ti / 3080 | 显存 11–12GB 不够 |
| 避开 | V100 | 架构老，不支持 bf16（本项目配置写死了 bf16） |
| GPU 数量 | 1 | 训练脚本是单卡版 |

### 第 3 步：选计费方式

| 方式 | 适合 |
|---|---|
| **按量计费（本项目选这个）** | 每天开机 < 20 小时；关机即停止算力费，数据盘保留（几分钱/GB/天） |
| 包日/包周 | 连续多天每天跑满 20 小时以上才划算 |

### 第 4 步：选镜像（系统环境）

选**基础镜像**，下拉框按：**PyTorch / 2.5.1 / Python 3.12 / CUDA 12.4**。

#### 坑 7：社区镜像看着热闹，一个都不能用
- **现象**：社区镜像列表全是 ComfyUI、YOLO、AI 翻唱这种"成品应用整合包"
- **原因**：社区镜像面向"开箱即用玩应用"的用户；我们是自己写训练代码，只需要干净的 PyTorch 环境
- **解决**：一律回基础镜像

---

## 第四部分：服务器初始化（坑最密集的一段）

### 第 1 步：打开终端（手把手）

1. 浏览器打开 **autodl.com**，登录
2. 页面顶部或左侧菜单找到**「容器实例」**（有的版本叫「我的实例」），点进去
3. 你会看到一个表格/卡片列表，里面有你刚租的那台机器（状态是「运行中」）
4. 在你这台实例那一行，找到**「JupyterLab」**按钮（通常和「SSH登录」「更多」「关机」这些按钮排在一起），点击它
5. 新标签页会打开一个网页版开发环境——左边是文件列表，中间是大片工作区。这就是 JupyterLab
6. 如果中间区域显示了方块图标（Notebook、Console、**Terminal**……）：点**黑色方块、写着 Terminal** 的图标（通常在最上面一行）
7. 如果没显示：顶部菜单 **File（文件） → New（新建） → Terminal（终端）**
8. 成功标志：出现黑底文字窗口，最后是类似 `root@autodl-container-xxxx:~#` 的提示符，光标闪烁

### 第 2 步：克隆仓库

```bash
git clone https://github.com/<你的用户名>/vlm2vec-visdoc
```

（仓库已改 Public 时这样最简单；还是 Private 时终端会问 Username / Password——用户名照输，密码处**粘贴令牌**，不回显是正常的）

#### 坑 8：长命令粘贴被"折断"
- **现象**：粘贴带令牌的长 URL 后报 `URL using bad/illegal format`，或者多行 python 命令报 `IndentationError` / `SyntaxError: unterminated string literal`
- **原因**：JupyterLab 网页终端在粘贴超长行时会把"视觉换行"变成"真实换行"，一行被拦腰斩断
- **解决**：① 长命令拆短；② 需要多行 Python 时用 echo 逐行写文件再运行：

```bash
echo 'import torch' > /tmp/t.py
echo 'from flash_attn import flash_attn_func as f' >> /tmp/t.py
echo 'q=torch.randn(1,128,8,64,dtype=torch.bfloat16,device="cuda")' >> /tmp/t.py
echo 'f(q,q,q,causal=True)' >> /tmp/t.py
echo 'print("kernel OK")' >> /tmp/t.py
python /tmp/t.py
```

#### 坑 9：克隆卡在 11% 不动
- **现象**：`Receiving objects: 11%` 长时间不动
- **原因**：机房直连 GitHub 不稳定
- **解决**：AutoDL 自带学术加速。Ctrl+C 中断，然后：

```bash
rm -rf vlm2vec-visdoc          # 清掉残件
source /etc/network_turbo      # 开启学术加速（只加速 github/huggingface 等学术站）
git clone https://github.com/<你的用户名>/vlm2vec-visdoc
unset http_proxy https_proxy   # 用完关掉，免得拖慢国内镜像
```

### 第 3 步：磁盘布局（不搞清楚必撑爆）

AutoDL 磁盘分两块：

| 位置 | 大小 | 放什么 |
|---|---|---|
| 系统盘 `/`（`~` 所在） | 30GB | 代码、环境、评测数据 |
| **数据盘 `/root/autodl-tmp`** | 50GB | **大训练数据（colpali 47GB）** |

#### 坑 10：脚本默认把数据下到系统盘，47GB 撑爆 30GB
- **解决**：启动脚本时显式指定 `DATA_ROOT=/root/autodl-tmp`（下述启动命令已带）

### 第 4 步：一键初始化

```bash
cd vlm2vec-visdoc
DATA_ROOT=/root/autodl-tmp bash experiments/visdoc_project/setup_server.sh
```

脚本依次做：环境检查 → 装依赖（含 flash-attn）→ 下训练数据（魔搭）→ 下评测数据（hf-mirror）→ 解压校验。全程 30–60 分钟，主要耗时在 47GB 数据下载。

### 第 5 步：flash-attn 专题（本项目最大的坑，四个连环）

背景：flash-attn 是高速注意力库，Qwen2-VL 训练路径强制要求它。它必须和镜像里的 **torch 版本、CUDA 版本、Python 版本、C++ ABI** 四样全部匹配，且要装**预编译包**（源码编译要 3 小时以上）。

#### 坑 11：pip 自动抓错版本
- **现象**：镜像里是 torch 2.5.1，pip 却下载了 `...torch2.4...` 的包
- **原因**：`pip install flash-attn -f <github链接>` 时，pip 不检查包名里编码的 torch 版本，随手挑了一个
- **解决**：精确锁定。包名规则 `flash_attn-<版本>+cu<CUDA大版本>torch<torch版本>cxx11abi<TRUE|FALSE>-<cp版本>-...whl`，从运行中的 torch 动态拼出来：

```bash
python -c "import torch; print(torch.__version__, torch.version.cuda, torch.compiled_with_cxx11_abi())"
# 本镜像输出: 2.5.1+cu124 12.4 False → 需要的包: flash_attn-2.8.3.post2+cu12torch2.5cxx11abiFALSE-cp312-cp312-linux_x86_64.whl
```

#### 坑 12：pip 又以"元数据不一致"为由弃用预编译包，退回源码编译
- **现象**：`Discarding ... has inconsistent version` 丢掉了已下好的 256MB 包，接着 `Building wheel for flash-attn (setup.py)`（一转就是几小时）
- **原因**：flash-attn 官方发布包的"文件名版本号"和"包内部元数据版本号"不一致，pip 的候选包校验过不去
- **解决**：**直接下载 wheel 文件、用本地文件安装**（绕过 pip 的候选校验）：

```bash
source /etc/network_turbo
wget -c -O /tmp/flash_attn-2.8.3.post2+cu12torch2.5cxx11abiFALSE-cp312-cp312-linux_x86_64.whl "https://github.com/Dao-AILab/flash-attention/releases/download/v2.8.3.post2/flash_attn-2.8.3.post2+cu12torch2.5cxx11abiFALSE-cp312-cp312-linux_x86_64.whl"
pip install /tmp/flash_attn-2.8.3.post2+cu12torch2.5cxx11abiFALSE-cp312-cp312-linux_x86_64.whl
unset http_proxy https_proxy
```

（`wget -c` 支持断点续传，中断了重跑同一条即可接着下）

#### 坑 13：下载的文件改了名，pip 拒收
- **现象**：`ERROR: flash_attn.whl is not a valid wheel filename.`
- **原因**：pip 要求 wheel 文件名保留完整版本信息，`wget -O flash_attn.whl` 改名丢了标签
- **解决**：保存文件名 = 原始包名（上面命令已改正）

#### 验证：装完必须做两层检查
```bash
python -c "import flash_attn; print(flash_attn.__version__)"      # 第 1 层：能导入
# 第 2 层：GPU 内核真能算（见坑 8 的 /tmp/t.py 六行命令），输出 kernel OK 才算过
```

### 第 6 步：其他依赖的一个小坑

#### 坑 14：decord 装不上
- **现象**：`pip install -r requirements.txt` 在 decord 处报错（无 Python 3.12 的预编译包）
- **原因**：decord 是视频解码库，本项目（文档检索）根本用不到
- **解决**：剔除后再装（setup 脚本已内置）：

```bash
sed '/^decord/d' requirements.txt > /tmp/req_nodecord.txt
pip install -r /tmp/req_nodecord.txt -i https://pypi.tuna.tsinghua.edu.cn/simple
```

### 第 7 步：跑通标志

看到以下输出即初始化完成：

```
flash_attn OK 2.8.3.post2
==> Step 5: sanity summary
（磁盘汇总）
Bootstrap done. Next: bash experiments/visdoc_project/eval_E0_zeroshot.sh
```

---

## 第五部分：踩坑速查表（一页版）

| # | 现象 | 一句话原因 | 一条命令解决 |
|---|---|---|---|
| 1 | push 弹窗卡住 | 凭据管理器流程卡 | 用 fine-grained PAT（仅选仓库+Contents 读写） |
| 2 | Connection reset | 国内直连 GitHub 不通 | `git config http.proxy http://127.0.0.1:7890` |
| 3 | 推送突然要密码 | PAT 过期（7天） | 重新生成+`git credential approve` 存储 |
| 4 | HF 下载超时 | Python 拾取系统代理反把镜像站弄死 | `NO_PROXY="*" HF_ENDPOINT=https://hf-mirror.com` |
| 5 | 下载全断 | 梯子流量用尽 | 数据改服务器下，本地零下载 |
| 6 | 上传还是耗流量 | 上行=下行流量 | 同上，服务器直接下 |
| 7 | 社区镜像不会选 | 都是应用整合包 | 回基础镜像 |
| 8 | 粘贴报缩进/断串错 | 网页终端折断长行 | 拆短行 / echo 写文件执行 |
| 9 | 克隆卡 11% | 机房到 GitHub 不稳 | `source /etc/network_turbo` 后重克隆 |
| 10 | 磁盘爆 | 47G 数据下了系统盘(30G) | `DATA_ROOT=/root/autodl-tmp` |
| 11 | flash-attn 抓错 torch 版 | pip 不读包名里的 torch 标签 | 按 torch 实况锁定包名 |
| 12 | 弃用预编译包转源码编译 | 包元数据和文件名版本不一致 | wget 直下 wheel + 本地安装 |
| 13 | not a valid wheel filename | 安装包文件被改名 | 文件名保留完整原始包名 |
| 14 | decord 装不上 | py3.12 无 wheel 且用不到 | `sed '/^decord/d'` 剔除 |

---

## 第六部分：当前进度与下一步

- [x] 本地 git + GitHub（仓库已 Public）
- [x] 实验计划 / 训练配置 / 评测配置（experiments/visdoc_project/）
- [x] 租卡（AutoDL 4090，按量计费）
- [x] 环境就绪（flash-attn 双层验证通过）
- [ ] 数据下载（setup_server.sh 运行中）
- [ ] E0-zeroshot 基线评测（数据就绪后执行）：

```bash
cd ~/vlm2vec-visdoc
bash experiments/visdoc_project/eval_E0_zeroshot.sh
```

- [ ] E1 训练（200 步冒烟 → 5000 步正式）：

```bash
cd ~/vlm2vec-visdoc
MAX_STEPS=200 VISDOC_DATA_DIR=/root/autodl-tmp OUTPUT_ROOT=/root/autodl-tmp/experiments bash experiments/visdoc_project/train_1x4090.sh   # 冒烟
VISDOC_DATA_DIR=/root/autodl-tmp OUTPUT_ROOT=/root/autodl-tmp/experiments bash experiments/visdoc_project/train_1x4090.sh               # 正式
```

> 省钱备忘：按量计费下**关机即停止算力费**，数据盘数据保留；训练中断用脚本的 `--resume_from auto` 断点续训。

# 从零到 4090 开跑：全流程复刻教程 + 踩坑实录

> 项目：VLM2Vec 视觉文档检索（个人简历项目）
> 记录时间：2026-11-25 ～ 2026-12-05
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

### 1.1 下载官方项目代码

1. 浏览器打开官方仓库：**https://github.com/TIGER-AI-Lab/VLM2Vec**
2. 点页面中部偏右的绿色 **`<> Code`** 按钮
3. 弹出小窗最下面点 **Download ZIP**
4. 得到 `VLM2Vec-main.zip`，解压到 `D:\git\`，得到文件夹 `D:\git\VLM2Vec-main`
5. （检查）文件夹里应有 `train.py`、`eval.py`、`src`、`experiments` 等

### 1.2 初始化 git 仓库（建立"起点存档"）

**打开终端的正确路径（跟着做）：**

1. 打开文件资源管理器，进入 `D:\git\VLM2Vec-main` 文件夹
2. 在文件夹**空白处右键**
3. 菜单里点 **「Open Git Bash Here」**（显示为 Git Bash Here；没有这个选项就先安装 Git for Windows：git-scm.com 下载安装，一路默认下一步）
4. 弹出黑色命令窗口，标题含 `Git Bash`，提示符类似 `user@PC MINGW64 /d/git/VLM2Vec-main`

**逐条输入以下命令（每条输入完按回车，等出现输出再输下一条）：**

```bash
git init
```

- 成功标志：输出 `Initialized empty Git repository in D:/git/VLM2Vec-main/.git/`

```bash
git add -A
```

- 无输出即成功（可能有 LF/CRLF 警告，无视）

```bash
git commit -m "Baseline: VLM2Vec (MMEB-V3) upstream code + reproduction docs"
```

- 成功标志：输出 `xxx files changed, xxxxxx insertions(+)`

> 为什么要这步：简历项目必须能证明"哪些代码是你写的"。这个 baseline 提交就是分界线。

### 1.3 在 GitHub 上创建空仓库

1. 浏览器打开 **github.com** 并登录（没账号先注册）
2. 点右上角**头像**旁的 **`+`** 号 → **New repository**
3. Repository name 填：`vlm2vec-visdoc`
4. 选 **Private**（做完项目后再改 Public，见 1.7）
5. 下面的 **Add a README file / .gitignore / license 三个框全部不勾**（本地已有内容，勾了会冲突）
6. 点绿色 **Create repository** 按钮
7. 创建后页面会显示一串命令，先不管，回 Git Bash 继续

### 1.4 首次推送

在 Git Bash 里逐条输入：

```bash
git remote add origin https://github.com/<你的用户名>/vlm2vec-visdoc.git
```

```bash
git branch -M main
```

```bash
git push -u origin main
```

- 成功标志：输出 `* [new branch] main -> main`

**推不下去就看下面两个坑。**

#### 坑 1：推送时弹出浏览器授权窗口，卡住不动
- **现象**：`git push` 没反应，屏幕/任务栏有个 Git Credential Manager 授权弹窗
- **原因**：Windows 的 git 默认用"凭据管理器"登录 GitHub，流程经常卡死
- **解决**：改用访问令牌（PAT）。**生成 PAT 的详细路径（跟着做）：**
  1. 打开 **https://github.com/settings/tokens?type=beta**（或：点右上角头像 → Settings → 左侧拉到最底 Developer settings → Personal access tokens → Fine-grained tokens）
  2. 点 **Generate new token**
  3. **Token name**：随便填（如 `push`）
  4. **Expiration**：选 7 days
  5. **Resource owner**：选你自己
  6. **Repository access**：选 **Only select repositories** → 点下方 **Select repositories** 下拉框 → 选中 `vlm2vec-visdoc`（⚠️ 默认的 "Public repositories" 只能读公共库，推送必失败，这是最常见的错）
  7. 往下滚到 **Permissions** → **Repository permissions** → 找到 **Contents** → 右侧下拉选 **Read and write**
  8. 拉到页面最底 → 点 **Generate token**
  9. 页面显示 `github_pat_` 开头的一串字符 → **立刻点旁边的复制按钮**（离开页面后看不到了）
- **用令牌推送（Git Bash 里逐条）：**

```bash
git remote set-url origin https://<用户名>:<令牌>@github.com/<用户名>/vlm2vec-visdoc.git
```

```bash
git push -u origin main
```

```bash
git remote set-url origin https://github.com/<用户名>/vlm2vec-visdoc.git
```

（最后一条是把令牌从配置里清掉，安全）

- **把令牌存进系统，以后推送免输：**

```bash
printf "protocol=https\nhost=github.com\nusername=<用户名>\npassword=<令牌>\n" | git credential approve
```

#### 坑 2：推送报 `Connection was reset`
- **现象**：`fatal: unable to access ... Recv failure: Connection was reset`
- **原因**：国内直连 GitHub 不通，必须走本地代理（Clash 类工具，默认端口 7890）
- **解决**（Git Bash 里输入，只对本仓库生效）：

```bash
git config http.proxy http://127.0.0.1:7890
```

- 然后重新 `git push`

#### 坑 3：几天后推送突然失败，提示要用户名
- **现象**：`could not read Username for 'https://github.com'`
- **原因**：令牌有有效期，到期自动作废（安全设计）
- **解决**：重新生成 PAT（重复坑 1 的步骤），再执行一次最后那条 `git credential approve` 存储命令

### 1.5 日常更新流程（以后每次改完代码）

在 Git Bash 里（`D:\git\VLM2Vec-main` 下）：

```bash
git add -A
```

```bash
git commit -m "一句话说明这次改了什么"
```

```bash
git push
```

### 1.6 把仓库改成 Public（服务器克隆需要）

正确路径（跟着做）：

1. 直接打开你的仓库：**https://github.com/iiiiiiiice-cream/vlm2vec-visdoc**
2. 仓库页面上方有一排标签：`<> Code · Issues · Pull requests · ... · Settings`
3. 点这个 **Settings**（仓库的，进去默认就是 General 页；⚠️ 如果左侧菜单是 Repositories/Codespaces 那些，说明你点的是头像里的个人 Settings，退回去重找）
4. 拉到**最底部**，找到 **Danger Zone** 区块
5. 点 **Change repository visibility** → **Change to public** → 按提示输入仓库名确认

- 检查：开一个**无痕窗口**访问仓库网址，能看到就是公开成功
- 备注：如果提示 `A previous visibility change is still in progress`，等 20–30 分钟再试（改正在生效中）

---

## 第二部分：数据准备策略（结论先行，血泪在后）

### 最终结论（直接抄）

**训练/评测数据不要在本地下载，全部在租的服务器上下载**（服务器机房宽带不花你一分钱流量）。本地只留 1 个样本分片（约 210MB）用于写代码调试。

### 为什么走到这个结论（三个坑）

#### 坑 4：HF 下载三连断
- **现象**：`hf download` 反复报 `getaddrinfo failed` / `WinError 10060` 超时
- **原因**：国内访问 HuggingFace 要走镜像站（hf-mirror），而 Python 会**自动拾取 Windows 系统代理**——镜像站直连本来是通的，一走代理反而死
- **解决**（本地实在要下时用）：

```bash
export HF_ENDPOINT=https://hf-mirror.com NO_PROXY="*" no_proxy="*" HF_HUB_DISABLE_XET=1
```

#### 坑 5：梯子流量 quota 用完，下载全断
- **现象**：代理一关所有外网全断，续传全部失败
- **原因**：付费代理有流量上限，47GB 的数据集轻易烧穿
- **解决**：两个数据集国内魔搭都有镜像（`modelscope download --dataset vidore/colpali_train_set`），但最终结论是连魔搭都不用本地下——见下一坑

#### 坑 6：本地下完还要上传服务器，双重浪费
- **现象**：算账发现本地下 70GB + 上传 70GB，流量双倍消耗，家宽上行还慢
- **解决**：服务器端一条命令搞定（第四部分的一键脚本已内置）

---

## 第三部分：租卡（AutoDL）

### 3.1 注册 + 充值（跟着做）

1. 浏览器打开 **https://www.autodl.com** → 右上角**注册**（手机号 + 验证码）
2. 登录后点右上角**头像/控制台** → 进入控制台
3. 控制台里找**「费用中心」或「充值」**入口（通常在右上角余额旁边）
4. 充值金额填 **50**，选微信或支付宝扫码支付
5. （检查）余额显示 ¥50

### 3.2 选卡（跟着做）

1. 控制台左侧或首页点 **「算力市场」**
2. 顶部筛选条件：
   - **计费方式**：按量计费
   - **GPU 型号**：RTX 4090（或 3090，两者都是 24GB 显存，配置通用）
   - **地区**：哪个区有卡选哪个（差别不大）
3. 找到目标卡那一行，点 **「1卡可租」/「立即租用」** 按钮
4. 弹出的配置页里选镜像（见 3.3）
5. **GPU 数量**：1
6. 点 **「立即租用」** → 等状态从「创建中」变**「运行中」**

选卡对照表（为什么这么选）：

| 选项 | 选什么 | 原因 |
|---|---|---|
| GPU 型号 | RTX 4090 或 3090（24GB） | 2B 模型 LoRA 训练的显存线就是 24GB |
| 避开 | 2080Ti / 3080 | 显存 11–12GB 不够 |
| 避开 | V100 | 架构老，不支持 bf16（配置写死了 bf16） |
| 计费 | 按量 | 每天开机 < 20 小时；关机即停止算力费，数据盘保留（几分钱/GB/天） |
| 包日/包周 | 不选 | 每天跑满 20 小时以上才划算，本项目用不到 |

### 3.3 选镜像（跟着做）

1. 配置页「镜像」处点 **「基础镜像」** 标签（⚠️ **不要**点旁边标着 hot 的「社区镜像」——里面全是 ComfyUI/YOLO 这类成品应用整合包，不适合自己写训练代码，这是坑 7）
2. 出现四个连续下拉框，依次选：
   - 框 1（框架名称）：**PyTorch**
   - 框 2（框架版本）：**2.5.1**
   - 框 3（Python 版本）：**3.12（ubuntu22.04）**
   - 框 4（CUDA 版本）：**12.4**
3. 数据盘保持默认（免费 50GB）
4. 确认租用

---

## 第四部分：服务器初始化（坑最密集的一段）

### 4.1 打开终端（手把手）

1. 浏览器打开 **autodl.com**，登录
2. 页面顶部或左侧菜单找到**「容器实例」**（有的版本叫「我的实例」），点进去
3. 你会看到一个表格/卡片列表，里面有你刚租的那台机器（状态是「运行中」）
4. 在你这台实例那一行，找到**「JupyterLab」**按钮（通常和「SSH登录」「更多」「关机」这些按钮排在一起），点击它
5. 新标签页会打开一个网页版开发环境——左边是文件列表，中间是大片工作区。这就是 JupyterLab
6. 如果中间区域显示了方块图标（Notebook、Console、**Terminal**……）：点**黑色方块、写着 Terminal** 的图标（通常在最上面一行）
7. 如果没显示：顶部菜单 **File（文件）→ New（新建）→ Terminal（终端）**
8. 成功标志：出现黑底文字窗口，最后是类似 `root@autodl-container-xxxx:~#` 的提示符，光标闪烁

> 补充：以后需要**同时开第二个终端**（比如一边下数据一边跑测试），重复第 7 步即可，新终端是新标签页。

### 4.2 克隆仓库（跟着做）

在第 4.1 打开的终端里，粘贴并回车：

```bash
git clone https://github.com/<你的用户名>/vlm2vec-visdoc
```

- 成功标志：`Receiving objects: 100%` 后回到 `root@...#` 提示符

（仓库已 Public 时这样最简单；还是 Private 时终端会依次问 Username / Password——用户名照输，密码处**粘贴 PAT 令牌**，屏幕不回显是正常保护）

#### 坑 8：长命令粘贴被"折断"
- **现象**：粘贴带令牌的长 URL 后报 `URL using bad/illegal format`；或多行 Python 报 `IndentationError` / `unterminated string literal`
- **原因**：JupyterLab 网页终端把超长行的"视觉换行"变成"真实换行"，一行被拦腰斩断
- **解决**：① 长命令拆短；② 多行 Python 用 echo 逐行写文件再运行：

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
- **解决**：AutoDL 自带学术加速。按 **Ctrl+C** 中断，然后逐条：

```bash
rm -rf vlm2vec-visdoc
```

```bash
source /etc/network_turbo
```

（输出「设置成功!」即可）

```bash
git clone https://github.com/<你的用户名>/vlm2vec-visdoc
```

（这次几十秒完成）

### 4.3 磁盘布局（不搞清楚必撑爆）

AutoDL 磁盘分两块：

| 位置 | 大小 | 放什么 |
|---|---|---|
| 系统盘 `/`（`~` 所在） | 30GB | 代码、环境、评测数据 |
| **数据盘 `/root/autodl-tmp`** | 50GB | **大训练数据（colpali 47GB）** |

#### 坑 10：脚本默认把数据下到系统盘，47GB 撑爆 30GB
- **解决**：启动脚本时显式指定 `DATA_ROOT=/root/autodl-tmp`（4.4 的启动命令已带）

### 4.4 一键初始化（跟着做）

```bash
cd vlm2vec-visdoc
```

```bash
DATA_ROOT=/root/autodl-tmp bash experiments/visdoc_project/setup_server.sh
```

脚本依次做（预计 30–60 分钟，主要是下 47GB）：

| 输出 | 意思 | 要不要管 |
|---|---|---|
| `==> Step 0` 显卡信息 | 环境检查 | 不用 |
| `==> Step 1` 装依赖 | 含最难的 flash-attn | 见 4.5 专题 |
| `==> Step 2` modelscope 进度条 | 下 47GB 训练数据 | 不用，放着 |
| `==> Step 3` hf-mirror 下载 | 下评测数据 | 不用 |
| `==> Step 4` 解压校验 | 物化评测目录 | 不用 |
| `==> Step 5` + `Bootstrap done` | 全部完成 | 贴输出找 Claude |

### 4.5 flash-attn 专题（本项目最大的坑，四连环）

背景：flash-attn 是高速注意力库，Qwen2-VL 训练路径强制要求。它必须和镜像的 **torch / CUDA / Python / C++ ABI 四样全部匹配**，且必须装**预编译包**（源码编译 3 小时起）。

#### 坑 11：pip 自动抓错版本
- **现象**：镜像里是 torch 2.5.1，pip 却下载了 `...torch2.4...` 的包
- **原因**：`pip install flash-attn -f <github链接>` 时 pip 不检查包名里编码的 torch 版本，随手挑了一个
- **解决**：先查清自己需要哪个包：

```bash
python -c "import torch; print(torch.__version__, torch.version.cuda, torch.compiled_with_cxx11_abi())"
```

- 本镜像输出 `2.5.1+cu124 12.4 False` → 需要的包名是：
  `flash_attn-2.8.3.post2+cu12torch2.5cxx11abiFALSE-cp312-cp312-linux_x86_64.whl`
- 包名拼法：`flash_attn-<版本>+cu<CUDA大版本>torch<torch版本>cxx11abi<True/False>-<python标记>-<python标记>-linux_x86_64.whl`

#### 坑 12：pip 弃用预编译包，退回源码编译
- **现象**：`Discarding ... has inconsistent version` 丢掉已下好的 256MB 包，接着 `Building wheel for flash-attn (setup.py)`（一转几小时）
- **原因**：官方包的"文件名版本号"和"包内元数据版本号"不一致，pip 校验过不去
- **解决**：**直接下载 wheel 文件、本地安装**，绕过 pip 候选校验。逐条：

```bash
source /etc/network_turbo
```

```bash
wget -c -O /tmp/flash_attn-2.8.3.post2+cu12torch2.5cxx11abiFALSE-cp312-cp312-linux_x86_64.whl "https://github.com/Dao-AILab/flash-attention/releases/download/v2.8.3.post2/flash_attn-2.8.3.post2+cu12torch2.5cxx11abiFALSE-cp312-cp312-linux_x86_64.whl"
```

（`wget -c` 断点续传，中断了重跑同一条接着下）

```bash
pip install /tmp/flash_attn-2.8.3.post2+cu12torch2.5cxx11abiFALSE-cp312-cp312-linux_x86_64.whl
```

```bash
unset http_proxy https_proxy
```

#### 坑 13：下载的文件改了名，pip 拒收
- **现象**：`ERROR: flash_attn.whl is not a valid wheel filename.`
- **原因**：pip 要求 wheel 文件名保留完整版本信息；`wget -O flash_attn.whl` 改名丢了标签
- **解决**：保存的文件名 = 原始包名（坑 12 的命令已正确）

#### 验证（装完必做两层）
```bash
python -c "import flash_attn; print(flash_attn.__version__)"
```
（输出 `2.8.3.post2` = 第一层通过）

再用坑 8 里的六行 echo 命令跑 GPU 内核测试，输出 `kernel OK` = 彻底通过。

### 4.6 其他依赖小坑

#### 坑 14：decord 装不上
- **现象**：`pip install -r requirements.txt` 在 decord 处报错（Python 3.12 无预编译包）
- **原因**：decord 是视频解码库，文档检索项目用不到
- **解决**：剔除后再装（一键脚本已内置）：

```bash
sed '/^decord/d' requirements.txt > /tmp/req_nodecord.txt
```

```bash
pip install -r /tmp/req_nodecord.txt -i https://pypi.tuna.tsinghua.edu.cn/simple
```

### 4.7 跑通标志

看到以下输出即初始化完成：

```
flash_attn OK 2.8.3.post2
==> Step 5: sanity summary
（磁盘汇总）
Bootstrap done. Next: bash experiments/visdoc_project/eval_E0_zeroshot.sh
```

---

## 第六部分：评测启动篇（12月4–5日实录，坑 15–25）

数据就绪后启动 E0 评测，两天连踩 11 个坑，集中在**存储布局**和**依赖版本**两类。

#### 坑 15：评测数据塞爆系统盘
- **现象**：hf 下载警告 `Not enough free disk space`（要下 23.1GB 文件，系统盘只剩 18GB）
- **原因**：visdoc 评测包压缩后共 **35GB+**（images 23.1GB + data 12.4GB），而系统盘只有 30GB——前期低估了体积
- **解决**：购买 AutoDL **文件存储**（¥0.01/GB/日，20GB 内免费，同地域自动挂载 `/root/autodl-fs`），`EVAL_ROOT` 指向它；已下的断点用 `mv` 搬过去可以续传

#### 坑 16：数据盘扩容库存为 0
- **现象**：扩容页面显示“可扩容的为 0，主机磁盘物理容量有限”
- **原因**：宿主机磁盘被其他用户占满，扩容不是想扩就能扩
- **解决**：改走文件存储（坑 15 的方案）；或换一台库存充足的主机重来

#### 坑 17：关机后 GPU 被租走
- **现象**：再次开机报“该主机空闲 GPU 不足：0 卡”，提供克隆实例/无卡模式/等待三个选项
- **原因**：按量计费实例**关机即释放 GPU** 给他人租用（数据盘和系统盘保留）
- **解决**：等待后重试开机（本次等到卡释放、直接开回原机，所有数据都在）；实在不行选“克隆实例”——系统盘完整复制、同地域文件存储自动挂载，**但数据盘（colpali 44GB）不随克隆，需要重下**
- **教训**：关机 ≠ 退租，数据都保留；但 GPU 不保证随时有，长时间不用考虑无卡模式（约 ¥0.1/时）

#### 坑 18：长命令粘贴折断（复发 ×3）
- **现象**：`bash` 被断成单独一行（误开子 shell、重放欢迎横幅）；`import torch` 被断成两行（SyntaxError）
- **原因**：网页终端把视觉换行变成真实换行
- **解决**：命令控制在约 70 字符内；长 URL 用变量中转；复杂 python 用 echo 逐行写文件再执行

#### 坑 19：numpy / pyarrow / datasets 三角依赖
- **现象**：镜像自带 pyarrow 26 报 `requires NumPy 2.0 or newer`；降到 pyarrow 16 后 datasets 5.0.1 又报 `module 'pyarrow' has no attribute 'json_'`
- **原因**：仓库锁 `numpy==1.26.4`，镜像的 datasets 5.x 要 pyarrow≥21，而 **pyarrow≥21 在互操作时硬性要求 numpy≥2**——两头堵
- **解决**：`pip install -U numpy "pyarrow>=21"`（torch 2.5.1 / transformers 4.52.3 均官方支持 numpy 2）
- **反面教材**：“保留 numpy 1.26.4 + 固定 pyarrow 21.0.0”的组合不可行——pyarrow 21 的 numpy≥2 是运行时硬检查，会在同一条报错上再摔一次

#### 坑 20：requirements.txt 相对 import 链不完整（四连缺包）
- **现象**：修完 torchaudio 报 soundfile → 修完报 decord → 修完报 lightning
- **原因**：eval.py 的 import 链把**全部 8 个模态**的数据集模块拉进来，音频/视频/文本模块在文件顶部 import 这些包；官方集群环境装了但清单没写
- **解决**：`pip install torchaudio==2.5.1 --no-deps`（配 cu124 官方源）+ `pip install soundfile lightning imageio`；decord 意外发现镜像自带 0.6.0 可用
- **方法论**：修缺包前先 `grep -rn "import xxx" src/` 扫整条 import 链，一次补齐，别挤牙膏

#### 坑 21：torch 被悄悄升级（最隐蔽的一个）
- **现象**：torchaudio 报 `undefined symbol: _ZNK5torch8autograd4Node4nameEv`
- **诊断**：`python -c "import torch; print(torch.__version__)"` → 竟是 **2.15.0+cu132**（应为 2.5.1+cu124）
- **原因**：某次批量 pip 安装（`-q` 静默模式）顺带把 torch 升级了；新 torch 的 C++ ABI 与按 torch 2.5 编译的 flash-attn/torchaudio 全部错位
- **解决**：三件套整体钉回——
  ```bash
  IDX=https://download.pytorch.org/whl/cu124
  pip install torch==2.5.1 torchvision==0.20.1 torchaudio==2.5.1 --index-url $IDX
  ```
- **铁律**：`undefined symbol` 类报错 = 二进制包与 torch 版本不匹配，第一反应查 `torch.__version__`；装完任何东西复测一次版本

#### 坑 22：accelerate 太新
- **现象**：`accelerate 1.16.0 requires torch>=2.6.0`
- **解决**：`pip install "accelerate==1.6.0"`（与 torch 2.5.1 同代）；训练（Trainer）依赖 accelerate，不修会在 E1 阶段炸

#### 坑 23：`| tee` 吞掉错误退出码
- **现象**：eval.py 已崩溃，脚本仍打印 `Scores written under ...`，造成成功假象
- **原因**：bash 管道默认取**最后一个命令**（tee）的退出码，tee 永远成功
- **解决**：脚本开头 `set -e` **加** `set -o pipefail`——只加 `set -e` 对管道无效

#### 坑 24：hf-mirror 慢 + xet 传输层报错
- **现象**：评测包 65KB/s（预计 97 小时）+ `OSError: I/O error: error decoding response body`
- **解决**：换通道——`source /etc/network_turbo` + `HF_ENDPOINT=https://huggingface.co` + `HF_HUB_DISABLE_XET=1`，速度回到 2–7MB/s（xet 是 HF 新传输层，其 CDN 与部分网络不合）

#### 坑 25：dataset_setup_v3 要求解压全部模态
- **现象**：`FileNotFoundError: image_tasks/mmeb_v1.tar.gz`
- **原因**：脚本的 main() 无条件准备 8 个模态的数据，而我们只下载了 visdoc
- **解决**：绕过 main，直接调用 visdoc 专用函数：
  ```python
  from dataset_setup_v3 import prepare_visdoc_tasks
  prepare_visdoc_tasks(root)
  ```

---

## 第七部分：踩坑速查表（一页版）

| # | 现象 | 一句话原因 | 一条命令解决 |
|---|---|---|---|
| 1 | push 弹窗卡住 | 凭据管理器流程卡 | 用 fine-grained PAT（仅选仓库 + Contents 读写） |
| 2 | Connection reset | 国内直连 GitHub 不通 | `git config http.proxy http://127.0.0.1:7890` |
| 3 | 推送突然要密码 | PAT 过期（7天） | 重新生成 + `git credential approve` 存储 |
| 4 | HF 下载超时 | Python 拾取系统代理弄死镜像站 | `NO_PROXY="*" HF_ENDPOINT=https://hf-mirror.com` |
| 5 | 下载全断 | 梯子流量用尽 | 数据改服务器下，本地零下载 |
| 6 | 上传还是耗流量 | 上行=下行流量 | 同上，服务器直接下 |
| 7 | 社区镜像不会选 | 都是应用整合包 | 回基础镜像 |
| 8 | 粘贴报缩进/断串错 | 网页终端折断长行 | 拆短行 / echo 写文件执行 |
| 9 | 克隆卡 11% | 机房到 GitHub 不稳 | `source /etc/network_turbo` 后重克隆 |
| 10 | 磁盘爆 | 47G 数据下了系统盘(30G) | `DATA_ROOT=/root/autodl-tmp` |
| 11 | flash-attn 抓错 torch 版 | pip 不读包名里的 torch 标签 | 按 torch 实况锁定包名 |
| 12 | 弃用预编译包转源码编译 | 包元数据和文件名版本不一致 | wget 直下 wheel + 本地安装 |
| 13 | not a valid wheel filename | 安装包文件被改名 | 文件名保留完整原始包名 |
| 14 | decord 装不上 | py3.12 无 wheel 且用不到 | `sed '/^decord/d'` 剔除（后证实镜像自带 0.6.0） |
| 15 | Not enough free disk space | 评测包 35G+ > 系统盘 30G | 文件存储挂 `/root/autodl-fs`，EVAL_ROOT 指过去 |
| 16 | 可扩容为 0 | 宿主机磁盘被占满 | 文件存储 / 换主机 |
| 17 | 空闲 GPU 不足 | 关机即释放 GPU | 等待重开；克隆实例(数据盘不随行) |
| 18 | 粘贴折断(复发) | 网页终端换行 | 命令≤70字符 / echo 写文件 |
| 19 | pyarrow/datasets 版本三角 | 仓库锁 numpy1.26 vs 新 pyarrow 要 numpy2 | `pip install -U numpy "pyarrow>=21"` |
| 20 | 缺包四连(torchaudio 等) | requirements 相对 import 链不完整 | grep 全链一次补齐 |
| 21 | undefined symbol | torch 被静默升级到 2.15+cu132 | 三件套钉回 2.5.1+cu124，复测版本 |
| 22 | accelerate 要 torch≥2.6 | 装太新 | `pip install "accelerate==1.6.0"` |
| 23 | 崩溃仍打印成功信息 | `\| tee` 吞退出码 | `set -e` + `set -o pipefail` |
| 24 | 下载 65KB/s + xet 报错 | 镜像慢 + xet 传输层不合 | turbo + 官方站 + `HF_HUB_DISABLE_XET=1` |
| 25 | 找不到 image_tasks 压缩包 | setup 脚本要全模态 | 直接调 `prepare_visdoc_tasks()` |

---

## 第八部分：当前进度与下一步

- [x] 本地 git + GitHub（仓库已 Public）
- [x] 实验计划 / 训练配置 / 评测配置（experiments/visdoc_project/）
- [x] 租卡（AutoDL 4090，按量计费，镜像 PyTorch2.5.1/3.12/cu124）
- [x] 环境就绪（flash-attn 双层验证通过）
- [x] 数据就绪（colpali 50G 数据盘 + visdoc 评测包 35G 文件存储）
- [x] 依赖地狱清零（坑 15–25 全部修复，torch 钉回 2.5.1+cu124）
- [ ] **E0-zeroshot 评测运行中**（2026-12-05 16:31 启动，10 个数据集）
- [ ] E0-zeroshot 基线评测（数据就绪后执行）：

```bash
cd ~/vlm2vec-visdoc
```

```bash
bash experiments/visdoc_project/eval_E0_zeroshot.sh
```

- [ ] E1 训练（先冒烟后正式）：

```bash
cd ~/vlm2vec-visdoc
```

```bash
MAX_STEPS=200 VISDOC_DATA_DIR=/root/autodl-tmp OUTPUT_ROOT=/root/autodl-tmp/experiments bash experiments/visdoc_project/train_1x4090.sh
```

（上面是 200 步冒烟测试，通过后去掉 `MAX_STEPS=200 ` 再跑一次即正式训练）

> 省钱备忘：按量计费下**关机即停止算力费**，数据盘数据保留；训练中断可断点续训（脚本内置 `--resume_from auto`，重开实例后在同目录重跑训练命令即可接着训）。

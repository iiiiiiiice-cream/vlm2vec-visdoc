# 视觉文档检索：个人训练项目实验计划

> 目标一句话：LoRA 微调 Qwen2-VL-2B 做视觉文档检索，验证"难负样本（hard negative）挖掘
> 能否比随机负样本带来提升"，并给出 CLIP / 未微调 VLM / 微调模型的系统对比。

- 起始日期：2026-11-25
- 基线 commit：`a1087ab`（官方代码 + 此前 MMEB 复现成果）
- 算力预算：租卡约 40–60 卡时（单张 4090），预算 ¥100–200

---

## 1. 实验设计（4 组）

| 编号 | 模型 | 训练？ | 负样本 | 说明 |
|---|---|---|---|---|
| E0-clip | CLIP（baseline） | 否 | — | 老牌图文模型，预期在文档任务上很差，作下限参照 |
| E0-zeroshot | Qwen2-VL-2B-Instruct | 否 | — | 不训练直接池化做向量，看"不训练有多差" |
| E1-random | Qwen2-VL-2B + LoRA | 是 | 批内随机 | 官方 VLM2Vec 默认做法（复现官方设置） |
| E2-hardneg | Qwen2-VL-2B + LoRA | 是 | 批内随机 + 难负样本 | **本项目核心增量**：自实现挖掘脚本 + loss 改造 |

另加一组小消融（E2 变体）：难负样本数量 k ∈ {2, 4, 8} 取一档对比，或温度 {0.02, 0.05}。

## 2. 评测数据集（10 个，从 `experiments/public/eval/visdoc.yaml` 中选取）

| 数据集 | 考察维度 | nDCG@5 | 备注 |
|---|---|---|---|
| ViDoRe_arxivqa | 论文页面 | | in-domain（colpali 训练分布） |
| ViDoRe_docvqa | 文档 QA | | in-domain |
| ViDoRe_infovqa | 信息图 | | in-domain |
| ViDoRe_tabfquad | 表格 | | in-domain |
| ViDoRe_esg_reports_v2 | ESG 报告 | | OOD，v2 更难 |
| ViDoRe_economics_reports_v2 | 经济报告 | | OOD，v2 更难 |
| VisRAG_ChartQA | 图表 | | in-domain（VisRAG 训练分布） |
| VisRAG_SlideVQA | 幻灯片 | | in-domain |
| ViDoSeek-page | 长文档检索 | | OOD |
| MMLongBench-page | 长文档 | | OOD |

指标：nDCG@5（主指标，VisDoc 类标准指标）+ Hit@1 辅助报告。

## 3. 主结果表（待填）

| 实验 | arxivqa | docvqa | infovqa | tabfquad | esg_v2 | econ_v2 | chartqa | slidevqa | vidoseek | mmlong | **平均** |
|---|---|---|---|---|---|---|---|---|---|---|---|
| E0-clip | | | | | | | | | | | |
| E0-zeroshot | 0.9 | 0.6 | 0.2 | 3.8 | 0.5 | 0.5 | 1.0 | 0.0 | 0.1 | 0.1 | **0.8** |

> E0-zeroshot（2026-12-05，AutoDL 4090）：未微调 Qwen2-VL-2B 直接池化作检索器，nDCG@5（%），平均 0.78% ≈ 随机水平。
> 完整指标（hit@1/recall 等）见服务器 `/root/experiments/E0_zeroshot/*_score.json`。SlideVQA 全线为 0。
| E1-random | | | | | | | | | | | |
| E2-hardneg | | | | | | | | | | | |

## 4. 实现要点（代码改动定位）

1. **难负样本挖掘脚本**（新增）：用 E0-zeroshot 模型对训练集候选池编码，
   每个查询取 top-k 非正确答案，写入训练数据的 neg 字段。
2. **collator 接线**：`src/data/collator/train_collator.py:199` 已读取 neg 字段但丢弃，
   改为同时交给模型。
3. **loss 改造**：`src/model/model.py:983` forward 的相似度矩阵拼接难负样本列
   （target 仍指向正确答案位置）。
4. 顺手修复 `src/loss.py:58` 未导入 `dist_utils` 的潜在 bug（作为独立小 commit）。

## 5. 训练配置草案（单卡 4090 24GB，由官方 8×H100 脚本折算）

| 参数 | 官方（8×H100） | 本项目（1×4090） |
|---|---|---|
| model | Qwen/Qwen2-VL-2B-Instruct | 同 |
| lora | r=16 | 同（可消融 r=8/32） |
| pooling / normalize / temperature | eos / True / 0.02 | 同 |
| per_device_train_batch_size | 128×8 卡 | 64（GradCache 兜底） |
| gc_q/gc_p_chunk_size | 8 / 8 | 4 / 4 |
| learning_rate | 5e-5 | 5e-5（loss 不收敛再调） |
| max_steps | 5000 | 先 5000，按曲线决定 |
| 数据 | train_visdoc.yaml（含 MMEB-V1 子集） | 精简版：colpali_train_set + VisRAG（见 data_config） |

## 6. 阶段 Checklist

- [x] 阶段 0.1：git 初始化 + GitHub 推送（`a1087ab`）
- [x] 阶段 0.2：代码主线走读（train.py / collator / model.py / loss / GradCache）
- [x] 阶段 0.3：实验计划（本文档）
- [x] 阶段 0.4（改版）：数据改为**服务器端下载**（省本地流量）：`setup_server.sh`（colpali 走 ModelScope + visdoc 评测集走 hf-mirror）；本地仅留 1 分片样本（可选）
- [x] 阶段 0.5：精简单卡训练配置（`train_data.yaml`（colpali-only）+ `train_1x4090.sh`）
- [x] 阶段 0.6：评测套件与 E0 脚本（`eval_visdoc10.yaml` + `eval_E0_zeroshot.sh`）
- [x] 阶段 1.1a：E0-zeroshot 基线评测 ✅（2026-12-05，平均 nDCG@5 = 0.78% ≈ 随机）
- [ ] 阶段 1.1b：E0-clip 基线（需自写脚本，框架不含 CLIP，优先级低）
- [ ] 阶段 1.2：租卡跑 200 步 LoRA 冒烟训练（E1 配置）
- [ ] 阶段 2.1：写难负样本挖掘脚本
- [ ] 阶段 2.2：collator + loss 改造（本地 CPU 单测）
- [ ] 阶段 2.3：E1-random 正式训练 + 评测
- [ ] 阶段 2.4：E2-hardneg 正式训练 + 评测
- [ ] 阶段 2.5：消融实验
- [ ] 阶段 3.1：README / 技术报告
- [ ] 阶段 3.2：简历 bullet 定稿

## 7. 预算表（估）

| 项目 | 卡时 | 费用（4090 @¥2/h） |
|---|---|---|
| E0 两组评测 | ~4 h | ¥8 |
| E1 训练+评测 | ~15 h | ¥30 |
| E2 训练+评测 ×2（含消融） | ~30 h | ¥60 |
| 挖掘脚本编码候选池 | ~4 h | ¥8 |
| 冒烟/重跑余量 | ~10 h | ¥20 |
| **合计** | **~63 h** | **~¥126** |

## 8. 风险与对策

- 4090 显存不够 64 批次 → 降 per_device 到 32，GradCache chunk 降 2。
- 难负样本包含"假负例"（其实也是正确答案）→ 挖掘时按数据集分组，排除同源正例。
- E2 提升不显著 → 也是有效结论，报告里如实写，并给分析（可能是文档任务本身批内负样本已足够难）。

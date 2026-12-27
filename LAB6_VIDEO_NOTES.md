# Lab 6 — Video notes and measurements

## Part 1 — Laptop serving

- CPU only, no NVIDIA GPU detected. The selection script reported 8 GB of memory.
- Model: `qwen2.5:3b`. Downloaded model size shown by Ollama: 1.9 GB.
- The model answered the greeting request. Response usage: 36 prompt tokens, 10 completion tokens, 46 total.
- Initial Ollama Docker image pull showed 268.1 seconds. This is image download time, not model inference time.

| Concurrent requests | Median TTFT (s) | Worst TTFT (s) | Aggregate tokens/s |
|---:|---:|---:|---:|
| 1 | 0.07 | 0.38 | 15.7 |
| 4 | 11.18 | 13.17 | 16.9 |

Command: `python -m llm.benchmark` (default: 8 requests per level, max 128 tokens).

## Part 2 — Published image and cloud-size local run

- Workflow run 51964676861: first attempt failed after 3m31s at registry push; successful rerun image job took 4m12s.
- Image: `ghcr.io/shathaarar/ai381-lab3-llm:55752bf`.
- Container limits: 2 vCPU, 4 GiB memory.
- Startup elapsed: 74.629 seconds until `/v1/models` responded. This measures endpoint readiness, not time to first generated token.
- Reference price used in lab: USD 0.216/hour for Azure Container Apps, 2 vCPU and 4 GiB running. Local run itself incurred no Azure charge.
- Cloud-size benchmark completed after the initial warm-up was interrupted. Four requests per level, maximum 32 tokens.

| Concurrency | Median TTFT (s) | Worst TTFT (s) | Tokens/s | USD / 1M tokens |
|---:|---:|---:|---:|---:|
| 1 | 0.72 | 0.80 | 2.0 | 30.32 |
| 4 | 18.59 | 29.75 | 2.5 | 23.56 |

- Minikube was running during this test. A preceding snapshot showed 3.673 GiB / 4 GiB and 93.03% CPU. The two runs used different request and token limits, so resource contention may affect the comparison.
- Cost per million tokens = hourly price / (aggregate tokens per second × 3600) × 1,000,000.

## Tests

- Local LLM unit tests: 17 passed in 22.03 seconds. These use a fake LLM.

## Suggested narration

شغّلت الموديل على المعالج لأن أداة الاختيار لم تجد بطاقة إنفيديا. عند طلب واحد كانت السرعة ١٥٫٧ توكن في الثانية، ووقت ظهور أول توكن ٠٫٠٧ ثانية بالوسيط. عند أربعة طلبات صارت السرعة الإجمالية ١٦٫٩، وارتفع وقت أول توكن إلى ١١٫١٨ ثانية. هذا يوضح أثر التزامن على الانتظار.

بنيت الصورة ونشرتها عبر سير العمل. بعد إصلاح صلاحية النشر نجحت إعادة التشغيل. شغّلت الصورة محليًا بمعالجين وذاكرة ٤ جيجابايت، واستغرق وصول نقطة عرض الموديلات حوالي ٧٤٫٦٣ ثانية.

في القياس الثاني، كان وسيط وقت أول توكن ٠٫٧٢ ثانية لطلب واحد، والسرعة الإجمالية ٢ توكن في الثانية. عند أربعة طلبات صارت السرعة ٢٫٥، وارتفع وسيط الانتظار إلى ١٨٫٥٩ ثانية. التكلفة التقديرية كانت ٣٠٫٣٢ و٢٣٫٥٦ دولارًا لكل مليون توكن على الترتيب. كان ميني كيوب يعمل أيضًا، واختلفت إعدادات القياسين.

## Remaining evidence

- Cloud-size benchmark and cost estimates recorded above
- Agent tool call and MLflow trace with token counts
- Golden evaluation, CI pass/fail, guardrails
- Grafana token and latency panels, reflection

## Verified completion evidence on 27 December 2026

- Evaluation run 52134071854 passed at threshold 0.70. Both the exact-keyword rate and the judge score were 23/24, or 95.83%. Arabic was 7/7 and English 16/17. CI excluded the two tool questions. The English DSL price answer failed. These scores do not establish general language accuracy or citation correctness.
- Run 52135849901 failed at the evaluation step with the manually selected threshold 0.99. The normal release threshold remains 0.70.
- The final live agent demonstration used qwen2.5:1.5b from the project deployment to limit resource use. The earlier serving benchmarks and the CI evaluation used qwen2.5:3b. Explain this difference in the video.
- Trace 9b0dd2dc succeeded in 90.864 seconds with 1,294 total tokens across two LLM calls, 595 and 699. Retrieval took about 0.19 seconds and the predict_churn tool span about 3.84 seconds. The actual tool returned probability 0.827 from model version 73e9b48. The answer's file.md citation is a placeholder and is not a verified source.
- All three live refusal demonstrations succeeded, including the additional Arabic injection pattern.
- Both Grafana charts were visually verified after moving the gateway into the monitoring namespace. Generated-token throughput showed a peak around 0.66 tokens/second during the demonstration, and the p95 latency chart was around 4.8–4.9 seconds. These are approximate dashboard readings for the short greeting requests, not the agent trace duration or a repeat of the earlier benchmark. No recent requests can produce zero throughput while historical data remains visible.
- Save the trace and dashboard screenshots, then record the required identity, face, voice and reflection and submit the video plus repo.txt on Teams.

## Part 3 — Agent observations

- English Fiber 100 price question unexpectedly called `predict_churn` with invented customer details and answered the wrong question. This is a tool-selection failure.
- Arabic price question answered 25 dinars, with no tool call; source list included `01_plans.md` and `07_cancellation_ar.md`.
- Explicit churn question called `predict_churn` with 5 months, 89.9 monthly charges, month-to-month, fiber, 3 support calls. The API returned probability 0.827 and model version `73e9b48`.
- The model's answer said 82.7%; the stated 90-day horizon was not verified by the API response.
- Observed log timestamps are not a controlled latency measurement.

لاحظت أن سؤال السعر بالإنجليزية استدعى أداة التنبؤ بالخطأ. السؤال بالعربية أعطى السعر، والسؤال الصريح عن التنبؤ أعاد احتمال ٨٢٫٧٪ من خدمة النموذج. هذا مثال على أهمية تقييم اختيار الأداة ودقة الإجابة.

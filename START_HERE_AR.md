# AI381 - Lab 3: خطوات تشغيل المشروع على Mac (بالترتيب)

**مهم:** هذا مشروع مبني على **Lab 3 Starter الخاص بالدكتور** وليس على Lab 2 الشخصي. اذكري ذلك في الفيديو. استخدمي ملف التعليمات الأحدث الموجود على e-learning لتحديد خيار النشر. النص المرفق الأحدث يسمح بخيار Docker المحلي وبنفس العلامة؛ ملف PDF الأقدم يطلب Azure فقط. الخيار المستخدم هنا هو **Local Docker (Option B)**.

## فكرة اللاب بسطرين
نجرّب 3 نماذج تتنبأ إذا الزبون رح يترك الشركة. MLflow يخزن معلومات كل تجربة. Gate يوافق على نموذج جديد فقط إذا تحسّن الـF1 وكان سريعًا بما يكفي. بعدها Docker يشغّل الـChampion كـ API. GitHub Actions يتحقق من هالخطوات عند الـPull Request.

## الخطوة 0 - فتح الملفات والتأكد من الأدوات
بعد فك الضغط، افتحي Terminal داخل مجلد `AI381_Lab3_Completed`، أو استخدمي:

```bash
cd ~/Downloads/AI381_Lab3_Completed
pwd
python3.12 --version
brew --version
docker --version
docker info --format '{{.ServerVersion}}'
git --version
```

- `pwd`: يتأكد إننا داخل مجلد المشروع (مش داخل Downloads فقط).
- `python3.12 --version`: الدكتور طالب Python 3.12.
- `docker --version`: يتأكد من برنامج Docker CLI.
- `docker info`: يتأكد من اتصال Docker Engine فعليًا؛ مجرد طباعة رقم الإصدار من CLI لا تكفي.
- إذا `docker info` أعطى خطأ: `open -a Docker`، افتحي Docker Desktop حتى يبدأ الـEngine، ثم أعيدي الأمر.

## قبل التدريب: أنشئي GitHub repo وفرع lab3 مرة واحدة

حتى نسجّل Commit SHA حقيقي في MLflow، لازم يكون عندك Git repo قبل تشغيل تجارب Lab 3.
إذا كان عندك Lab 2 repo شغّال، استخدميه واعملي branch `lab3` بدل إنشاء repo جديد.
بما أنك استخدمتي Starter مستقل، هذا الأسهل لمشروع جديد:

```bash
brew install gh           # إذا gh غير مثبت
gh auth login             # سجّلي دخولك لحساب GitHub
git init -b main
git add -A
git commit -m "Start from AI381 Lab 3 starter"
gh repo create ai381-lab3 --public --source=. --remote=origin --push
git checkout -b lab3
```

لا ترفعي بيانات دخول أو tokens في ملفات المشروع. يمكنك إنشاء الريبو بالمتصفح بدل `gh`،
لكن لازم يكون عندك `origin` مربوط و`main` منشورة حتى تعملي Pull Request بعدين.
ملفات `artifacts/champion.json` و`model.joblib` لسه مش موجودة بهالمرحلة، وهذا مقصود حتى تكون مقارنة أول PR مع عدم وجود Champion.

## الخطوة 1 - Git وPython والاختبارات (Part 0)

```bash
python3.12 -m venv .venv
source .venv/bin/activate
pip install -r requirements-dev.txt
python -m src.train.train
pytest -q
```

- `venv`: بيئة منفصلة لمكتبات المشروع؛ لا نخلطها مع برامج الجهاز.
- `activate`: يجعل أوامر `python` و`pip` تستخدم هذه البيئة.
- `pip install`: يثبت FastAPI وscikit-learn وMLflow وباقي المكتبات من ملفات الدكتور.
- `src.train.train`: يشغّل تدريب Lab 2 الأساسي ويفحص `AUC >= 0.70`.
- `pytest`: يتأكد من البيانات، وثبات الموديل، وواجهة `/health` و`/predict`.

**نتيجة متوقعة:** JSON يحتوي `auc` و`f1` وبعده اختبارات ناجحة. إذا ظهرت مشكلة بتثبيت الحزم، أرسلي الخطأ كاملًا بدل حذف إصدارات الحزم بدون سبب.

## الخطوة 2 - MLflow (Part 1)

```bash
docker compose -f docker-compose.mlflow.yml up -d --wait
docker compose -f docker-compose.mlflow.yml ps
export MLFLOW_TRACKING_URI=http://localhost:5000
open http://localhost:5000
```

- `docker compose up`: يشغّل MLflow بكونتينر. `-d` يعمل بالخلفية و`--wait` ينتظر حالة healthy.
- `ps`: يعرض حالة الكونتينر.
- `export`: يوجه كود التدريب لنفس عنوان MLflow.
- افتحي MLflow من المتصفح. **Checkpoint 1** يحتاج إظهار التجارب بعد التدريب.

## الخطوة 3 - تدريب 3 Candidates (Part 2)

```bash
export GIT_SHA="$(git rev-parse HEAD)"
python -m src.train.train_mlflow
python scripts/update_model_selection.py
cat MODEL_SELECTION.md
```

سيتم تجربة: `logreg` و`random_forest` و`gradient_boosting`. لكل نموذج نسجل:

- **Parameters:** نوع الموديل وإعداداته.
- **AUC:** هل يميز بين اللي رح يتركوا الشركة واللي رح يبقوا؟
- **F1:** يجمع Precision وRecall في مقياس واحد؛ هذا معيار الاختيار الرئيسي هنا.
- **F1 slices:** نحسب F1 لكل نوع عقد `contract` حتى لا نخفي ضعف مجموعة.
- **p95 latency:** 95% من التنبؤات المفردة استغرقت زمنًا لا يتجاوز هذا تقريبًا.
- **Model size:** حجم ملف الموديل بالـKB.
- **data_sha256:** بصمة ملف البيانات التي تكشف إن تغيرت نسخته.
- **Signature:** أنواع وأسماء المدخلات والمخرجات المتوقعة.
- **Run ID:** رقم التجربة للرجوع إليها لاحقًا.

`GIT_SHA` هنا يمثل **الكومِت الذي يحتوي كود التدريب**. بعد ما نعمل commit جديد للـChampion، سيصبح عندنا أيضًا SHA مختلف للـdeployment. نحفظ الاثنين للـlineage بدل ما ندعي أنهم نفس الشيء.

**مهم:** ملف `MODEL_SELECTION.md` داخل ZIP يحتوي مقارنة أولية قمنا بقياسها، لكن ليس فيها Run IDs حقيقية. الأمر الثاني يستبدلها بجدول أرقام **MLflow الحقيقية من جهازك**. اقرئي القرار بعد تحديثه وتحققي أنه مطابق لما يظهر في المتصفح (Checkpoint 2).

## الخطوة 4 - اختيار الـChampion (Part 4)

```bash
python scripts/promote.py
cat artifacts/champion.json
ls -lh artifacts/
```

الـGate يأخذ أفضل نموذج بحسب F1 بشرط أن `p95 <= 25 ms`. إذا لا يوجد Champion سابق يرفعه كأول Champion. لاحقًا لا يستبدله إلا إذا تحسّن F1 بمقدار **0.010** أو أكثر. إذا وافق، تظهـر `PROMOTED` وينتج:

- `artifacts/champion.json`: قرار الاختيار وأرقامه.
- `artifacts/metadata.json`: المعلومات التي ستظهر في `/health`.
- `artifacts/model.joblib`: الموديل الذي سيدخل صورة Docker.

افتحي MLflow > Models > `churn-model` وتحققي أن الـalias اسمه `champion`.

**تنبيه:** لو سبق وشغّلتِ الـGate، قد يظهر `BLOCKED` لأنك تقارنين الموديل بنفسه. هذا طبيعي حسب قاعدة الـMinimum Gain. لا تحذفي Champion قديمًا فقط لإخفاء نتيجة فشل.

## الخطوة 5 - GitHub Actions وPull Request (Part 5)

بما أننا أنشأنا الريبو وفرع `lab3` قبل التدريب، الآن نرفع التعديلات التي نتجت بعد MLflow وPromotion. تأكدي أن `artifacts/champion.json` و`artifacts/metadata.json` و`artifacts/model.joblib` موجودين. محتوياتها حقيقية من جهازك، مش ملفات شكلية.

بعد نجاح التدريب والترقية داخل فرع `lab3`:

```bash
git add -A
git commit -m "Lab 3: log experiments and promote champion"
git push -u origin lab3
gh pr create --fill
```

افتحي GitHub > Actions > `train-and-gate`. لازم يكون أخضر إذا لا يوجد Champion على base وكان اختيارك ضمن الحد. يدرّب 3 نماذج، يتحقق من الـGate، يبني Docker image، ويعمل smoke test. بعد النجاح ادمجي الـPR لـ`main`، وأضيفي `train and gate` إلى Required Checks من إعدادات حماية `main` إذا الإعدادات متاحة لحسابك.

## الخطوة 6 - تشغيل الخدمة محليًا (Part 6 - Option B)

بعد دمج PR:

```bash
git checkout main
git pull
export GIT_SHA="$(git rev-parse HEAD)"
docker build --build-arg GIT_SHA="$GIT_SHA" -t churn-api:local .
docker tag churn-api:local "churn-api:$(git rev-parse --short HEAD)"
IMAGE="churn-api:$(git rev-parse --short HEAD)" docker compose -f docker-compose.deploy.yml up -d
docker compose -f docker-compose.deploy.yml ps
bash scripts/smoke_test.sh http://localhost:8000
```

- Docker image فيها `artifacts/model.joblib` الذي وافق عليه الـGate، لا تعيد تدريب موديل عشوائي داخل الخدمة.
- `restart: unless-stopped` يعيد تشغيل الخدمة إذا توقفت، ما لم يتم إيقافها عمدًا.
- `smoke_test.sh` يختبر `/health` و`/predict` ويتأكد أن `mlflow_run_id` موجود.
- **Checkpoint 4:** نحتاج `healthy` ثم `PASS: smoke test ok` فعلًا، لا صورة مكتوبة يدويًا.

## الخطوة 7 - إثبات مصدر الـModel (Part 7)

```bash
curl -s http://localhost:8000/health
git rev-parse --short HEAD
docker images churn-api
```

ارفعي للكاميرا القيم: `image tag` = أول 7 حروف من **release commit SHA**، و`/health` يطبع نفس النسخة بالإضافة إلى `mlflow_run_id` و`train_git_sha`. ارجعي لـ MLflow وابحثي عن هذا الـRun ID: الـTag الخاص بالتدريب يكون `train_git_sha` (قد يختلف عن release SHA لأننا عملنا commit آخر لإضافة artifacts). هذه هي **lineage** (Checkpoint 5).

## الخطوة 8 - إظهار الـGate وهو يمنع نموذجًا أسوأ (Part 8)

اعملي فرعًا جديدًا **بعد الدمج على main**:

```bash
git checkout main
git pull
git checkout -b worse-model
```

افتحي `src/train/train_mlflow.py` وفي المتغير `CANDIDATES` بدّلي القاموس كله مؤقتًا بهذا المثال (مع إبقاء import `LogisticRegression`):

```python
CANDIDATES = {
    "weak": LogisticRegression(C=0.00001, max_iter=1000),
}
```

بعدها:

```bash
git add src/train/train_mlflow.py
git commit -m "Try a much weaker model"
git push -u origin worse-model
gh pr create --fill
```

المفروض `train-and-gate` يصير أحمر ويطبع `BLOCKED` لأن F1 أقل من الـChampion. صوّري الـRun الأحمر وسبب الرفض (Checkpoint 3). **لا تدمجي هذا الفرع.** إذا فشل التدريب بسبب خطأ برمجي وليس `BLOCKED` فهذا لا يحقق المطلوب.

## الخطوة 9 - تحضير رابط التسليم والفيديو

```bash
git checkout main
bash scripts/make_repo_txt.sh
cat repo.txt
```

هذا يولد `repo.txt` برابط GitHub الفعلي (لا يخمّن اسم الحساب). سلّمي على Microsoft Teams:

1. فيديو واحد **5–8 دقائق** مع وجهك وصوتك والشاشة، 720p على الأقل.
2. اسم الفيديو: `StudentID_FirstName_LastName_Lab3.mp4` باستخدام بياناتك الفعلية.
3. ملف `repo.txt` الذي يحتوي رابط الريبو الصحيح.

**Checkpoint 0 ضروري:** افتحي صفحة Profile على e-learning، اظهري الاسم والرقم الجامعي 5 ثوانٍ، ثم وجهك وصوتك، وقولي رقم اللاب والتاريخ، واكتبي:

```bash
echo "AI381 YOUR_STUDENT_ID $(date)"
```

## قائمة عرض الفيديو (5–8 دقائق)

- 0:00–0:30: Checkpoint 0، إثبات الهوية والوجه والصوت.
- 0:30–1:40: Checkpoint 1، افتحي MLflow > Experiments، Parameters وMetrics وModel signature وdata hash.
- 1:40–2:40: Checkpoint 2، جدول المرشحين ولماذا اخترت الـChampion وما هو الـtrade-off.
- 2:40–3:55: Checkpoint 3، GitHub Actions الأحمر (`BLOCKED`) وسبب الفشل.
- 3:55–5:00: Checkpoint 4، Docker compose و`PASS: smoke test ok`.
- 5:00–6:10: Checkpoint 5، SHA وimage tag وRun ID من `/health`.
- 6:10–7:00: Checkpoint 6، فكرتك وأهم خطر، مثل ضعف مجموعة من العقود أو حدود السرعة.

للنص المقترح والشرح التفصيلي للملفات، افتحي `VIDEO_SCRIPT_AR.md`.

## مشاكل شائعة

- `cannot connect to docker.sock`: افتحي Docker Desktop وشغّلي Engine، ثم `docker info`.
- `port 5000 is already allocated`: غيّري في `docker-compose.mlflow.yml` إلى `"5001:5000"` ثم `export MLFLOW_TRACKING_URI=http://localhost:5001` وافتحي المنفذ الجديد.
- `No runs found for batch`: تأكدي أن `MLFLOW_TRACKING_URI` و`BATCH` متطابقان عند التدريب والترقية.
- `BLOCKED` من أول مرة: قد يكون عندك Champion في `artifacts/champion.json` أو تجاوزتِ حد السرعة؛ اقرئي الـlog أولًا.
- `port 8000 is already allocated`: أوقفي خدمة `uvicorn` القديمة أو الكونتينر الذي يستخدم المنفذ.
- `import mlflow` أو `ModuleNotFoundError`: فعّلي `.venv` وأعيدي `pip install -r requirements-dev.txt`.
- فرق أرقام F1 بين هذه الورقة وبين MLflow: اعتمدي **نتائج جهازك في MLflow** وجددي `MODEL_SELECTION.md`.

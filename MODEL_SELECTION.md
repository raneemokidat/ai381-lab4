# AI381 Lab 3 - Model Selection

## What am I predicting?
The model predicts customer churn, which means whether a customer may leave the company. If a customer is likely to leave but the model says no, the company may miss the chance to help them. If it says yes by mistake, support time can be wasted.

## Three candidates
I compared three different model types on `data/churn_v1.csv`. I used an 80/20 stratified train/test split with `random_state=42` for all three, so the comparison is fair.

| Candidate | Why I tried it | AUC | F1 overall | Weakest contract slice F1 | p95 latency (ms) | Model size (KB) |
|---|---|---:|---:|---|---:|---:|
| Logistic Regression (`C=1.0`) | A simple, fast starting model | 0.7982 | **0.4948** | one-year/two-year: 0.2500 | ~2.0 | 3.6 |
| Random Forest (150 trees, depth 8) | To check if trees improve the score | 0.7575 | 0.4646 | one-year: 0.0000 | ~8.6 | 2130.5 |
| Gradient Boosting (100 trees, rate 0.08) | To test another tree method | 0.7558 | 0.4255 | two-year: 0.3636 | ~2.6 | 142.1 |

**Measurement note:** These are preliminary actual local measurements of the same dataset and candidate settings, made before running Docker/MLflow, using scikit-learn 1.8.0 and Python 3.13. They are **not** an MLflow export. Latency depends on computer speed. On my Mac, I will run `python -m src.train.train_mlflow` followed by `python scripts/update_model_selection.py` to replace this table with actual MLflow metrics and run IDs. This document must be updated before submission.

## Which model would I select?
I would select **Logistic Regression** for the champion because its overall F1 (0.4948) was the highest. It is also much smaller than Random Forest and fast enough for the 25 ms limit.

I understand there is a trade-off: Gradient Boosting had a higher F1 for the weakest contract group, even though its overall F1 was lower. My choice might miss more churn customers in that group, so I would look at this slice and its sample size before using the model in a real company.

## My promotion rules
- **Latency budget: 25 ms p95.** A prediction should be quick; I leave extra room because GitHub Actions may be slower than the laptop.
- **Minimum F1 improvement: 0.010.** I do not want to replace a working model for a very small improvement that could be noise.
- If no champion exists, promote the best candidate inside the latency budget. Otherwise, promote only if its F1 improves by at least 0.010; else print `BLOCKED`.

## Reproducibility
The training program logs its parameters, F1/AUC, F1 by contract type, model size, p95 latency, a SHA-256 fingerprint of the data, the model signature, the Git commit and the saved model to MLflow. The fingerprint helps us recognize when the data file is different.

## What I would test next
I would collect more examples for the small contract groups and check if the model still works when new customer data arrives. One fixed train/test split does not guarantee future results.

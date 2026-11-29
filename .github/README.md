# Coco Banana Pudding

IT3107 Assignments 6 and 7 use Walmart M5 data. Assignment 6 preprocesses daily item-store sales, and Assignment 7 uses that output to cluster item-store series.

The runnable notebooks are in [work/](../work/). The [original notebooks](../notebooks/) and [assignment brief](../assignment/Assignment7_Data_Mining_Workflow_5_Members.pdf) are included for reference.

## Run locally

1. Create and activate a Python virtual environment in the repository root.
2. Place the original bundle inputs `calendar.csv`, `sales_train_evaluation.csv.zip`, and `sell_prices.csv.zip` in `data/raw/`.
3. Run the commands below in order. The runner saves the executed notebooks and results in `outputs/`.

```sh
python -m pip install -r requirements.txt psutil
python scripts/verify_inputs.py
python scripts/run_verified.py 6
python scripts/run_verified.py 7
```


## Q-MDF final run, checkpoint_900000 (2026-12-22)
First eval (4342870, P100 16 GB, max_batch=100000 from confs/normal.conf) hit RESOURCE_EXHAUSTED in DCUDF mesh_extraction_iter.py:587; the sbatch ended in ls so it reported COMPLETED and the finish job (4342941) converted the stale checkpoint-100k mesh. Those outputs (md5-identical to test_ckpt100000) were moved to qmdf/stale_ckpt100k_duplicate/ and are not results.
Fix (scripts only, no Q-MDF source change): eval sbatch sets max_batch=20000 in the conf copy (the conf comment names it as the memory knob; chunks are independent), moves any old mesh aside, and fails if evaluate.py fails or writes no mesh. Resubmitted as 4343871 (eval) and 4343872 (finish).

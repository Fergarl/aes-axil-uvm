# Verification Plan

| ID  | Feature         | Test idea                                           | Type     | Source        | Test        | Status                 |
|-----|-----------------|-----------------------------------------------------|----------|---------------|-------------|------------------------|
| T01 | Configuration   | Change KEYLEN after INIT without re-INIT, then NEXT | Negative | Operation, Q1 | -           | Planned                |
| T02 | Configuration   | Change ENCDEC between INIT and NEXT (same key)      | Positive | Operation, Q1 | -           | Planned                |
| T03 | Result latching | Change ENCDEC after VALID, read RESULT              | Finding  | F1            | aes_f1_test | Planned                |
| T04 | Register access | Write CONFIG, read it back                          | Finding  | F2            | aes_f2_test | Fails as expected (F2) |
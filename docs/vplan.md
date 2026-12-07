# Verification Plan

| ID  | Feature         | Test idea                                           | Type     | Source        |
|-----|-----------------|-----------------------------------------------------|----------|---------------|
| T01 | Configuration   | Change KEYLEN after INIT without re-INIT, then NEXT | Negative | Operation, Q1 |
| T02 | Configuration   | Change ENCDEC between INIT and NEXT (same key)      | Positive | Operation, Q1 |
| T03 | Result latching | Change ENCDEC after VALID, read RESULT              | Finding  | F1            |
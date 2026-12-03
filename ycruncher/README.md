## Corrected hardware errors

Check after long runs.

```shell
journalctl -k | grep -i -E "mce|hardware error"
```

## Cpu Cores

| CPU | CORE | CPU |
| --- | --- | --- |
| 0   | 0   | 6   |
| 1   | 1   | 7   |
| 2   | 2   | 8   |
| 3   | 3   | 9   |
| 4   | 4   | 10  |
| 5   | 5   | 11  |

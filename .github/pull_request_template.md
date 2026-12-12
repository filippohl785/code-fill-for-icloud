## What does this change?



## Checklist

- [ ] `./build.sh && scripts/test.sh` passes
- [ ] No polling or timers that run while idle; it only reacts to system events
- [ ] No new network access (only the update check), no screenshots, no clipboard
- [ ] Still reads only Apple-signed processes, and never logs or prints a code
- [ ] Still types only digits, only while Firefox is in front

# Concept-to-Feature Map (viva prep)

Which COAL syllabus topic is used where in `MiniATM.asm`, so either member can point to a real line of code for any question.

| Syllabus topic | Where it is used | What to say in the viva |
|---|---|---|
| Program structure, `INCLUDE Irvine32.inc`, `.data` / `.code`, `main PROC`, `END main`, `exit` | Top of file, `main` | `END main` tells the linker where execution starts. `exit` is an Irvine32 macro that calls `ExitProcess`. |
| Symbolic constants (`=`) | `MAX_ATTEMPTS`, `MAX_TX`, `NOTE_UNIT`, `MAX_WITHDRAW`, `ACTIVE_FLAG` ... | One place to change a limit; no "magic numbers" in the code. |
| Initialized data `BYTE`, `WORD`, `DWORD` | `accStatus` (BYTE), `atmId` (WORD), `accNumbers` / `accPins` / `accBalance` / `noteValues` (DWORD) | Size chosen to fit the data: a flag needs 1 byte, a balance needs 4. |
| Signed data `SDWORD` | `netChange` | Net change can be negative, so it is declared signed. |
| Uninitialized data `?` and `DUP` | `curIdx DWORD ?`, `txType BYTE MAX_TX DUP(?)`, `txAmount DWORD MAX_TX DUP(?)` | Space reserved, value filled at run time. |
| Little Endian | `atmId WORD 0207h` (comment), shown in `ShowBanner` | Stored in memory as `07 02`: low byte at the lower address. Visible in the VS Memory window. |
| `OFFSET` | Every `mov edx, OFFSET msg...` before `WriteString`; pointers in `ShowBanner` | OFFSET gives the address of a variable, not its value. |
| `TYPE` | `add esi, TYPE accNumbers`, `accNumbers[ebx * TYPE accNumbers]`, `txAmount[esi * TYPE txAmount]` | TYPE of a DWORD array is 4, of a BYTE array is 1. |
| `LENGTHOF` | `mov ecx, LENGTHOF accNumbers` (`ShowBanner`, `FindAccount`), `LENGTHOF noteValues` (`ShowDenominations`) | Number of elements, so loops adapt if accounts are added. |
| 32-bit registers | Throughout: EAX return value, EDX string pointer, ECX loop counter, ESI/EDI index and pointers, EBX saved values | Each procedure documents which registers it receives and returns. |
| 8/16-bit sub-registers | `AL` from `ReadChar` (`MenuLoop`, `SessionSummary`), `mov al, accStatus[ebx]` (`Login`), `mov ax, atmId` (`ShowBanner`) | Byte data goes in AL, word data in AX. |
| Flags ZF, CF, SF, OF | ZF: `je` / `jz` after `cmp`, `and`, `xor`, `dec`. CF: `jb` in `MenuLoop` and `Deposit`. SF/OF: signed `jl` / `jg` / `jle`. OF: `jo` after `ReadInt` (invalid number) | `cmp` is a subtraction that only sets flags. PF and AF are also set by `cmp`/`add`/`sub` and can be shown in the VS Registers window, but no jump in this program depends on them. |
| Direct addressing | `mov curIdx, ebx`, `mov eax, totalDep`, `inc txCount` | Operand is a named memory variable. |
| Indirect addressing `[reg]` | `mov eax, [esi]`, `mov al, [edi]` in `ShowBanner` | ESI/EDI hold an address (pointer); `[ ]` reads the value there. |
| Indexed addressing `array[reg]` | `accBalance[esi]`, `accPins[esi]`, `accStatus[ebx]`, `txType[esi]`, `noteValues[esi]` | Base address + index register. |
| Scaled indexed `array[reg * 4]` | `accNumbers[ebx * TYPE accNumbers]` (`FindAccount`), `txAmount[esi * TYPE txAmount]` (`LogTransaction`, `ShowTxLine`) | CPU multiplies the index by the element size for you. |
| Pointers | `mov esi, OFFSET accNumbers` / `mov edi, OFFSET accStatus` in `ShowBanner` | A register holding an address, moved forward with `add esi, TYPE ...`. |
| `MOV` | Everywhere | Copy data; both operands cannot be memory. |
| `XCHG` | `xchg ebx, accPins[esi]` in `ChangePin` | Stores the new PIN and gets the old one back in one instruction. |
| `ADD` | `Deposit` (balance), `totalDep`, `totalWdr`, pointer steps | |
| `SUB` | `sub accBalance[esi], eax` in `Withdraw`; `sub al, '0'` in `MenuLoop`; net change in `SessionSummary` | `sub al,'0'` converts an ASCII digit to its number. |
| `INC` / `DEC` | `inc txCount`, `inc ebx` (`FindAccount`, `SessionSummary`), `dec ecx` (PIN attempts in `Login`) | `dec` sets ZF when the counter reaches 0. |
| `NEG` | `neg eax` in `SessionSummary` | Turns a negative net change into its positive size (two's complement) to print as "-Rs. N". |
| `MUL` | `mul noteValues[esi]` in `ShowDenominations` | EDX:EAX = EAX x operand, so EDX is saved with PUSH first. |
| `DIV` and remainder in EDX | `Withdraw` (multiple of 500 check), `ShowDenominations` (note count + remainder) | EDX must be 0 before DIV; quotient goes to EAX, remainder to EDX. |
| `SHL` | `GetCurOffset`, `Login`: `shl esi, 2` | Shift left by 2 = multiply by 4 = DWORD offset. |
| `AND` | `and al, ACTIVE_FLAG` (status test), `and accStatus[ebx], al` (lock) | Keep or clear chosen bits. |
| `OR` | `or al, 00100000b` in `SessionSummary` | Sets bit 5 so 'L' and 'l' are treated the same. |
| `XOR` | `xor eax, eax` (`ShowBanner`), `xor eax, accPins[esi]` (`ChangePin`) | XOR of equal values is 0 (ZF=1), used to detect "new PIN = old PIN". |
| `NOT` | `not al` in `Login` (LockAccount) | Builds the mask 11111110b to clear the ACTIVE bit. |
| `JMP` | Every "back to menu / back to prompt" | Unconditional jump. |
| `LOOP` | `ShowBanner`, `ShowDenominations`, `SessionSummary` | ECX is decremented, jumps while ECX != 0. |
| Conditional loop `LOOPNE` | `FindAccount` | Stops early when a match is found (ZF=1) or when ECX hits 0. |
| `JE`/`JZ`, `JNE`/`JNZ` | Menu dispatch, PIN checks, `FindAccount`, `Withdraw` remainder check | |
| `JG`, `JL`, `JGE`/`JLE` (signed) | `Withdraw`, `Deposit` (`jle` rejects 0 and negatives), `ChangePin` range, `SessionSummary` net change | Signed because the user can type a negative number. |
| `JA`, `JB` (unsigned) | `MenuLoop` range check, `Withdraw` balance check, `Deposit` carry check | Balances and menu codes are never negative. |
| `JECXZ` | `SessionSummary` | Skips the loop when there are no transactions (avoids LOOP running 2^32 times). |
| Structured branches / loops | `MenuLoop` (menu loop until exit), `Login` (re-prompt loop), PIN attempt loop | Equivalent of while / if-else / switch in a high-level language. |
| `PROC` / `ENDP`, `CALL` / `RET` | 17 procedures | Each has a header comment: what it does, what it receives, what it returns. |
| `PUSH` / `POP` (stack) | Start and end of every procedure; `push edx` / `pop edx` around `MUL` | Registers are popped in the reverse order they were pushed (LIFO). |
| Irvine32 procedures | `Clrscr`, `WriteString`, `WriteDec`, `WriteHex`, `WriteChar`, `Crlf`, `ReadInt`, `ReadChar`, `WaitMsg` | `ReadInt` sets OF=1 when the input is not a valid number. |

## Feature to procedure quick list

| ATM feature | Procedures |
|---|---|
| Start screen | `main`, `ShowBanner` |
| Account and PIN login, 3 tries then lock | `Login`, `FindAccount` |
| Main menu | `MenuLoop`, `ShowMenu` |
| 1. Balance Inquiry | `BalanceInquiry`, `ShowBalance`, `GetCurOffset` |
| 2. Cash Withdrawal and notes | `Withdraw`, `ShowDenominations`, `LogTransaction` |
| 3. Cash Deposit | `Deposit`, `LogTransaction` |
| 4. Change PIN | `ChangePin`, `LogTransaction` |
| 5. Session Summary / Switch Account | `SessionSummary`, `ShowTxLine`, `ResetSession` |
| 6. Exit | `MenuLoop` returns 0, `main` prints goodbye and calls `exit` |

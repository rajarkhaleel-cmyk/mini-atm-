# Mini ATM System (x86 Assembly, MASM + Irvine32)

A menu-driven ATM simulation written in 32-bit x86 Assembly for the **Computer Organization & Assembly Language (COAL)** course. It runs in the Windows console from Visual Studio using MASM and Kip Irvine's **Irvine32** library.

**Repository:** https://github.com/rajarkhaleel-cmyk/mini-atm-.git

**Project page:** https://mini-atm-khaki.vercel.app

## Group members

| # | Name |
|---|---|
| Member 1 | Khaleel Ahmed |
| Member 2 | Abdullah Khan |

## Features

1. **Account and PIN authentication**
   - Three sample accounts stored in **parallel arrays** (account number, PIN, balance, status flag).
   - Enter an account number (or `0` to exit), then a 4-digit PIN.
   - **3 PIN attempts**; after the third wrong PIN the account is **locked for the session** (its ACTIVE bit is cleared with `NOT` + `AND`).
2. **Main menu**, repeated until exit or log out:
   1. **Balance Inquiry**: shows account number and balance.
   2. **Cash Withdrawal**: amount must be positive, at most Rs. 50,000, a multiple of Rs. 500, and not more than the balance. The balance is reduced with `SUB`, then the notes dispensed (5000 / 1000 / 500) are worked out with `DIV` and the remainder in `EDX`.
   3. **Cash Deposit**: amount must be positive and at most Rs. 100,000; added with `ADD`, with a carry (overflow) check.
   4. **Change PIN**: current PIN must match; the new PIN must be 4 digits (1000 to 9999), different from the old one, and typed twice.
   5. **Session Summary / Switch Account**: lists every transaction of this session with a loop over two arrays, shows total deposited, total withdrawn and the signed net change, then lets the user press **L** to log out and use another card.
   6. **Exit**: closes the program cleanly.
3. **Input validation**: non-numeric input, zero or negative amounts, amounts over the limit or the balance, and invalid menu keys are all rejected with a clear message.

### Demo accounts

| Account No. | PIN | Opening balance |
|---|---|---|
| 1001 | 1234 | Rs. 50,000 |
| 1002 | 4321 | Rs. 25,000 |
| 1003 | 1111 | Rs. 100,000 |

Data lives in memory only, so balances and PINs reset every time the program starts.

## Syllabus concepts used

- Program structure: `INCLUDE Irvine32.inc`, `.data`, `.code`, `PROC`/`ENDP`, `END main`
- Data: `BYTE`, `WORD`, `DWORD`, `SDWORD`, `DUP`, uninitialized `?`, symbolic constants, Little Endian (`atmId WORD 0207h` is stored as `07 02`)
- Operators: `OFFSET`, `TYPE`, `LENGTHOF`
- Registers: EAX, EBX, ECX, EDX, ESI, EDI (+ AL, AX), flags ZF, CF, SF, OF
- Addressing: direct, indirect `[esi]`, indexed `accBalance[esi]`, scaled `accNumbers[ebx * TYPE accNumbers]`, pointers
- Instructions: `MOV`, `XCHG`, `ADD`, `SUB`, `INC`, `DEC`, `NEG`, `MUL`, `DIV`, `SHL`, `AND`, `OR`, `XOR`, `NOT`
- Control flow: `JMP`, `LOOP`, `LOOPNE`, `JE/JZ`, `JNE`, `JG`, `JL`, `JLE`, `JA`, `JB`, `JECXZ`, `JO`
- Procedures and stack: `CALL`/`RET`, `PUSH`/`POP` to save and restore registers in every procedure
- Irvine32: `Clrscr`, `WriteString`, `WriteDec`, `WriteHex`, `WriteChar`, `Crlf`, `ReadInt`, `ReadChar`, `WaitMsg`

No FPU, SIMD or Win32 API calls are used. See **[CONCEPT_MAP.md](CONCEPT_MAP.md)** for exactly where each concept appears.

## Program structure

| Procedure | Purpose |
|---|---|
| `main` | Entry point: banner, login, menu, repeat on account switch |
| `ShowBanner` | Title, ATM ID, list of accounts with Active/Locked status |
| `Login` | Account number + PIN with 3 attempts and locking |
| `FindAccount` | Searches the account array with `LOOPNE` |
| `GetCurOffset` | Turns the current account index into a DWORD offset (`SHL 2`) |
| `ResetSession` | Clears the session log and totals |
| `ShowMenu` / `MenuLoop` | Prints the menu, reads a key, dispatches |
| `ShowBalance` / `BalanceInquiry` | Option 1 |
| `Withdraw` / `ShowDenominations` | Option 2 |
| `Deposit` | Option 3 |
| `ChangePin` | Option 4 |
| `LogTransaction` / `ShowTxLine` / `SessionSummary` | Option 5 |

## Division of work

Both members understand and can present the whole program; each owns one half for writing and first-line viva answers.

| Khaleel Ahmed | Abdullah Khan |
|---|---|
| Data section design (parallel arrays, constants, strings) | Menu system: `ShowMenu`, `MenuLoop` |
| `main`, `ShowBanner` | `Withdraw`, `ShowDenominations` (DIV / MUL) |
| `Login` (PIN attempts, account locking with NOT/AND) | `Deposit` (ADD with carry check) |
| `FindAccount` (LOOPNE, scaled indexing) | `LogTransaction`, `ShowTxLine` |
| `ChangePin` (XOR, XCHG) | `SessionSummary` (LOOP, JECXZ, NEG), `ResetSession` |
| `GetCurOffset`, `ShowBalance`, `BalanceInquiry` | Testing every menu path and edge case |
| README and Concept-to-Feature Map | Sample run and Git repository setup |

## How to run in Visual Studio (Irvine32)

1. Install **Visual Studio 2022** with the **Desktop development with C++** workload (this includes MASM).
2. Install the **Irvine32 library** from the textbook site (asmirvine.com) so that the files are in `C:\Irvine` (`Irvine32.inc`, `Irvine32.lib`, `SmallWin.inc`, `Kernel32.lib`, `User32.lib`).
3. Easiest route: open Irvine's ready-made **Project32_VS2022** sample project, then replace the contents of its `.asm` file with `MiniATM.asm` (or remove that file and add `MiniATM.asm`).
4. If you make a new empty C++ project instead:
   - Right-click the project, **Build Dependencies > Build Customizations**, tick **masm**.
   - Add `MiniATM.asm` to Source Files.
   - **Properties > Microsoft Macro Assembler > General > Include Paths**: `C:\Irvine`
   - **Properties > Linker > General > Additional Library Directories**: `C:\Irvine`
   - **Properties > Linker > Input > Additional Dependencies**: add `Irvine32.lib;kernel32.lib;user32.lib;`
   - **Properties > Linker > System > SubSystem**: Console
   - **Properties > Linker > Advanced > Image Has Safe Exception Handlers**: No
5. Set the platform to **x86** (Win32), not x64.
6. Press **Ctrl + F5** to build and run (or **F5** to debug, with breakpoints and the Registers / Memory windows).

A sample console session is in [sample-run.txt](sample-run.txt).

## Known limits

- PINs must be 1000 to 9999, so a PIN that starts with 0 is not accepted (`ReadInt` reads numbers, not text).
- The session log holds 10 entries; later transactions still update the balance and totals but are not listed.
- A locked account stays locked until the program is restarted.
